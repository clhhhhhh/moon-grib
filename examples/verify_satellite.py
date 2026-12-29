"""Independent PROJ checks for GRIB 3.90 finite-distance views."""
import csv
import io
import struct
import subprocess
import tempfile
from pathlib import Path

import eccodes as ec
import numpy as np
from pyproj import Transformer

from verify_scan import CLI


def fixture():
    h = ec.codes_grib_new_from_samples("regular_ll_sfc_grib2")
    try:
        ec.codes_set(h, "gridDefinitionTemplateNumber", 90)
        ec.codes_set(h, "bitmapPresent", 1)
        ec.codes_set(h, "missingValue", 9999)
        values = np.arange(21 * 17, dtype=float)
        values[::11] = 9999
        ec.codes_set_values(h, values)
        start = ec.codes_get(h, "offsetSection3")
        return bytearray(ec.codes_get_message(h)), start, values
    finally:
        ec.codes_release(h)


def verify(path, shape, scan, a, b):
    msg, at, values = fixture()
    msg[at+14] = shape
    if shape in (3, 7):
        scale = 3 if shape == 3 else 0
        struct.pack_into(">BIBI", msg, at+20, scale, int(a), scale, int(b))
    struct.pack_into(">IIII", msg, at+30, 21, 17, 0, 172000000)
    x0 = 5 if scan & 128 == 0 else 25
    y0 = 3 if scan & 64 else 19
    struct.pack_into(">IIIIBIIII", msg, at+47, 18, 14, 15250, 11250,
                     scan, 0, 6610000, x0, y0)
    path.write_bytes(msg)
    height = 5.61 * a
    proj = Transformer.from_pipeline(
        f"+proj=geos +sweep=y +a={a} +b={b} +lon_0=172 +h={height}")
    row, col = np.divmod(np.arange(len(values)), 21)
    diameter = 2 * np.arcsin(1 / 6.61) * height
    x = (x0 + (-col if scan & 128 else col) - 15.25) * diameter / 18
    y = (y0 + (row if scan & 64 else -row) - 11.25) * diameter / 14
    lon, lat = proj.transform(x, y, direction="INVERSE")
    visible = np.isfinite(lat) & np.isfinite(lon)
    assert 0 < visible.sum() < len(values)
    for bounds in [(-180,-90,180,90), (165,-40,-155,50)]:
        w,s,e,n = bounds
        keep = visible & (lat >= s) & (lat <= n)
        if w > e:
            keep &= (lon >= w) | (lon <= e)
        output = subprocess.check_output(
            ["node", CLI, "window", path, "0", *map(str,bounds)], text=True)
        rows = csv.DictReader(io.StringIO(output))
        for rec, i in zip(rows, np.flatnonzero(keep), strict=True):
            assert (int(rec["row"]),int(rec["column"])) == (row[i],col[i])
            assert abs(float(rec["latitude"]) - lat[i]) < 2e-6
            assert abs((float(rec["longitude"]) - lon[i]+180)%360-180) < 2e-6
            assert (float(rec["value"]) if rec["value"] else 9999) == values[i]
    print(shape, scan, int(visible.sum()), "visible samples")
    for offset, raw in [(68,1000000), (55,0xffffffff), (47,0), (64,1)]:
        bad = msg.copy()
        struct.pack_into(">I", bad, at+offset, raw)
        path.write_bytes(bad)
        r = subprocess.run(["node",CLI,"window",path,"0","-180","-90","180","90"],
                           capture_output=True)
        assert r.returncode == 2 and not r.stdout


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        for args in [(6,64,6371229,6371229), (2,128,6378160,6356775),
                     (3,0,6378137,6356752), (4,192,6378137,6356752.314),
                     (5,64,6378137,6356752.314245179), (7,128,6378137,6356752)]:
            verify(Path(directory)/"geos.grib2", *args)
