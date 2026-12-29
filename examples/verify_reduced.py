"""Check reduced-row geographic selection against ecCodes coordinates."""
import csv
import io
from pathlib import Path
import subprocess
import struct
from pyproj import Transformer
import tempfile

import eccodes as ec
import numpy as np

from verify_scan import CLI


def check(path, sample, rotated=False):
    h = ec.codes_grib_new_from_samples(sample)
    try:
        size = ec.codes_get(h, "numberOfDataPoints")
        ec.codes_set(h, "packingType", "grid_simple")
        ec.codes_set(h, "bitmapPresent", 1)
        ec.codes_set(h, "missingValue", 9999)
        values = (np.arange(size, dtype=float) % 991) / 8
        values[::11] = 9999
        ec.codes_set_values(h, values)
        message = ec.codes_get_message(h)
        at = ec.codes_get(h, "offsetSection3")
        pl = ec.codes_get_array(h, "pl").astype(int)
        lat = ec.codes_get_array(h, "latitudes")
        lon = (ec.codes_get_array(h, "longitudes") + 180) % 360 - 180
        expected = ec.codes_get_values(h)
    finally:
        ec.codes_release(h)
    if rotated:
        # Keep the original PL, bitmap and coded values. The rotation goes
        # immediately before the first PL entry in 3.1 and 3.41.
        msg = bytearray(message)
        msg[at+13] += 1
        msg[at+72:at+72] = struct.pack(">IIf", 0x80000000 | 37000000, 165000000, 0)
        struct.pack_into(">I", msg, at, int.from_bytes(msg[at:at+4], "big")+12)
        struct.pack_into(">Q", msg, 8, len(msg))
        message = bytes(msg)
        inverse = Transformer.from_pipeline(
            "+proj=pipeline +step +proj=unitconvert +xy_in=deg +xy_out=rad "
            "+step +inv +proj=ob_tran +o_proj=longlat +o_lon_p=0 +o_lat_p=37 +lon_0=165 "
            "+step +proj=unitconvert +xy_in=rad +xy_out=deg")
        lon, lat = inverse.transform(lon, lat)
    path.write_bytes(message)
    subprocess.run(["node", CLI, "verify", path], check=True, capture_output=True)
    starts = np.cumsum(pl) - pl
    checked = 0
    for w, s, e, n in [(170, -30, -170, 30), (-2, -90, 2, 90), (-180, 70, 180, 90)]:
        left, right = lon >= w - 1e-9, lon <= e + 1e-9
        x = (left & right) if w <= e else (left | right)
        indices = np.flatnonzero(x & (lat >= s) & (lat <= n))
        output = subprocess.check_output(["node", CLI, "window", path, "0", *map(str, (w, s, e, n))], text=True)
        for record, i in zip(csv.DictReader(io.StringIO(output)), indices, strict=True):
            row, col = int(record["row"]), int(record["column"])
            assert 0 <= col < pl[row] and starts[row] + col == i
            assert abs(float(record["latitude"]) - lat[i]) < 1e-6
            # Compare angular distance so +180 and -180 agree.
            delta = (float(record["longitude"]) - lon[i] + 180) % 360 - 180
            assert abs(delta) < 1e-6, (record, lon[i])
            assert (float(record["value"]) if record["value"] else 9999) == expected[i]
        checked += len(indices)
    for pos, value in [(84 if rotated else 72, 255), (71, 32), (11, 0)]:
        broken = bytearray(message)
        broken[at + pos] = value
        path.write_bytes(broken)
        proc = subprocess.run(["node", CLI, "window", path, "0", "-1", "-1", "1", "1"], capture_output=True)
        assert proc.returncode == 2 and not proc.stdout, proc.stderr
    print(f"{sample} rotated={rotated}: {checked} selected points, three malformed or unsupported grids rejected")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        for sample in ("reduced_gg_pl_32_grib2", "reduced_ll_sfc_grib2"):
            check(Path(directory) / "reduced.grib2", sample)
            check(Path(directory) / "reduced.grib2", sample, rotated=True)
