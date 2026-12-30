"""Compare projection coordinates, bitmap values and window membership."""
import csv
import io
from pathlib import Path
import subprocess
import tempfile

import eccodes as ec
import numpy as np

from verify_scan import CLI


def build(template, south=False, tangent=False, trailing=False):
    sample = "regular_gg_sfc_grib2" if template == 41 else "regular_ll_sfc_grib2"
    h = ec.codes_grib_new_from_samples(sample)
    try:
        ec.codes_set(h, "gridDefinitionTemplateNumber", template)
        if template in (4, 5):
            ec.codes_set(h, "scanningMode", 0)
        sign = -1 if south else 1
        if template == 140:
            keys = dict(latitudeOfFirstGridPointInDegrees=45 * sign,
                        longitudeOfFirstGridPointInDegrees=177,
                        standardParallelInDegrees=50 * sign, centralLongitudeInDegrees=170,
                        xDirectionGridLengthInMetres=32000, yDirectionGridLengthInMetres=27000,
                        scanningMode=0 if south else 64)
        elif template == 4:
            keys = {}
        elif template in (1, 5, 41):
            keys = dict(latitudeOfSouthernPoleInDegrees=-37,
                        longitudeOfSouthernPoleInDegrees=165, angleOfRotationInDegrees=0)
        else:
            keys = dict(latitudeOfFirstGridPointInDegrees=45 * sign,
                        longitudeOfFirstGridPointInDegrees=177,
                        LaDInDegrees=30 * sign, DxInMetres=32000, DyInMetres=27000,
                        scanningMode=64)
            if template == 30:
                keys.update(LoVInDegrees=170, Latin1InDegrees=30 * sign,
                            Latin2InDegrees=(30 if tangent else 60) * sign,
                            projectionCentreFlag=128 if south else 0)
            elif template == 20:
                keys.update(orientationOfTheGridInDegrees=170,
                            projectionCentreFlag=128 if south else 0,
                            LaDInDegrees=60 * sign)
            elif template == 10:
                keys.update(latitudeOfLastGridPointInDegrees=51,
                            longitudeOfLastGridPointInDegrees=182)
        for key, value in keys.items():
            ec.codes_set(h, key, value)
        ec.codes_set(h, "bitmapPresent", 1)
        ec.codes_set(h, "missingValue", 9999.0)
        n = ec.codes_get(h, "Ni") * ec.codes_get(h, "Nj")
        values = np.arange(n, dtype=float) / 8
        values[::9] = 9999
        ec.codes_set_values(h, values)
        if template in (4, 5):
            start = ec.codes_get(h, "offsetSection3") + (48 if template == 4 else 60)
            msg = bytearray(ec.codes_get_message(h))
            # ecCodes can emit the pole after the vectors. Construct WMO v37
            # octets 49..60 explicitly, independent of that implementation.
            if template == 5:
                msg[start-12:start] = bytes.fromhex("82349340 09d5b340 00000000")
            xs = [170 + i * i / 8 for i in range(16)]
            ys = [45 - j * j / 8 for j in range(31)]
            if trailing:
                ec.codes_set_array(h, "longitude", [round(x * 1e6) for x in xs])
                ec.codes_set_array(h, "latitude", [round(y * 1e6) for y in ys])
                return ec.codes_get_message(h)
            for i, v in enumerate(xs + ys):
                raw = round(abs(v) * 1e6) | (0x80000000 if v < 0 else 0)
                msg[start + 4*i:start + 4*i + 4] = raw.to_bytes(4, "big")
            return bytes(msg)
        return ec.codes_get_message(h)
    finally:
        ec.codes_release(h)


def check(path, template, south=False, tangent=False, trailing=False):
    from pyproj import Transformer

    command = "window-eccodes" if trailing else "window"
    path.write_bytes(build(template, south, tangent, trailing))
    with path.open("rb") as f:
        h = ec.codes_grib_new_from_file(f)
        try:
            width = ec.codes_get(h, "Ni")
            if template == 140:
                sign = -1 if south else 1
                proj = Transformer.from_pipeline(
                    f"+proj=laea +lat_0={50*sign} +lon_0=170 +R=6371229")
                x, y = proj.transform(177, sign * 45)
                offsets = np.arange(width * ec.codes_get(h, "Nj"))
                lon, lat = proj.transform(x + (offsets % width) * 32000,
                                          y + sign * (offsets // width) * 27000,
                                          direction="INVERSE")
            elif template in (4, 5):
                lon = np.tile(170 + np.arange(16)**2 / 8, 31)
                lat = np.repeat(45 - np.arange(31)**2 / 8, 16)
                lon = (lon + 180) % 360 - 180
            else:
                lat = ec.codes_get_array(h, "latitudes")
                lon = (ec.codes_get_array(h, "longitudes") + 180) % 360 - 180
            values = ec.codes_get_values(h)
            start = ec.codes_get(h, "offsetSection3")
        finally:
            ec.codes_release(h)
    if template in (5, 41):
        # Use the unrotated Gaussian axes and PROJ's independent inverse rotation.
        base = ec.codes_grib_new_from_samples("regular_gg_sfc_grib2")
        try:
            transform = Transformer.from_pipeline(
                "+proj=pipeline +step +proj=unitconvert +xy_in=deg +xy_out=rad "
                "+step +inv +proj=ob_tran +o_proj=longlat +o_lon_p=0 +o_lat_p=37 +lon_0=165 "
                "+step +proj=unitconvert +xy_in=rad +xy_out=deg")
            if template == 41:
                lon = ec.codes_get_array(base, "longitudes")
                lat = ec.codes_get_array(base, "latitudes")
            lon, lat = transform.transform(lon, lat)
        finally:
            ec.codes_release(base)
    for bounds in [(-180, -90, 180, 90), (178.1, -88, -179.2, 88)]:
        w, s, e, n = bounds
        idx = ((lon >= w) | (lon <= e)) if w > e else ((lon >= w) & (lon <= e))
        indices = np.flatnonzero(idx & (lat >= s) & (lat <= n))
        out = subprocess.check_output(["node", CLI, command, path, "0", *map(str, bounds)], text=True)
        for row, i in zip(csv.DictReader(io.StringIO(out)), indices, strict=True):
            assert (int(row["row"]), int(row["column"])) == divmod(i, width)
            diff = abs((float(row["longitude"]) - lon[i] + 180) % 360 - 180)
            assert diff < 2e-5 and abs(float(row["latitude"]) - lat[i]) < 2e-5, (
                template, south, i, row, lat[i], lon[i])
            assert (float(row["value"]) if row["value"] else 9999) == values[i]
    bad = bytearray(path.read_bytes())
    if template in (4, 5):
        last = start + (48 if template == 4 or trailing else 60) + 47 * 4
        bad[last - 4:last] = bytes([255]) * 4
    else:
        bad[start + 30:start + 34] = bytes(4)
    path.write_bytes(bad)
    p = subprocess.run(["node", CLI, command, path, "0", "-180", "-90", "180", "90"],
                       capture_output=True)
    assert p.returncode == 2 and not p.stdout
    print(f"3.{template} trailing={trailing} south={south} tangent={tangent}: {len(values)} points")


def ellipsoid(path, template, south, tangent=False):
    from pyproj import Proj
    h = ec.codes_new_from_message(build(template, south, tangent))
    try:
        ec.codes_set(h, "shapeOfTheEarth", 5)
        path.write_bytes(ec.codes_get_message(h))
        width = ec.codes_get(h, "Ni")
        values = ec.codes_get_values(h)
    finally:
        ec.codes_release(h)
    sign = -1 if south else 1
    if template == 10:
        proj = Proj(proj="merc", lat_ts=30*sign, lon_0=177, ellps="WGS84")
    elif template == 20:
        proj = Proj(proj="stere", lat_0=90*sign,lat_ts=60*sign,lon_0=170,ellps="WGS84")
    else:
        proj = Proj(proj="lcc",lat_1=30*sign,lat_2=(30 if tangent else 60)*sign,
                    lon_0=170,ellps="WGS84")
    x,y = proj(177,45*sign)
    r,c = np.divmod(np.arange(len(values)),width)
    lon,lat = proj(x+c*32000,y+r*27000,inverse=True)
    out = subprocess.check_output(["node",CLI,"window",path,"0","-180","-90","180","90"],text=True)
    for rec,i in zip(csv.DictReader(io.StringIO(out)),range(len(values)),strict=True):
        assert (int(rec["row"]),int(rec["column"])) == (r[i],c[i])
        assert abs(float(rec["latitude"])-lat[i]) < 2e-6, (template,i,rec,lat[i])
        assert abs((float(rec["longitude"])-lon[i]+180)%360-180) < 2e-6
        assert (float(rec["value"]) if rec["value"] else 9999) == values[i]
    print("WGS84",template,south,tangent,len(values))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "projection.grib2"
        for south in (False, True):
            for template in (10,20,30):
                ellipsoid(path, template, south)
            ellipsoid(path, 30, south, True)
        check(path, 140)
        check(path, 140, south=True)
        check(path, 4)
        check(path, 5)
        check(path, 5, trailing=True)
        for number in (1, 41, 10, 20, 30):
            check(path, number)
        check(path, 20, south=True)
        check(path, 30, south=True)
        check(path, 30, tangent=True)
