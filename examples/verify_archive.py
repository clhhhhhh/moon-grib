"""Regression on pinned ECMWF cfgrib sample archives. No data redistributed."""
import csv
import io
import json
import tempfile
import numpy as np
from verify_scan import CLI
import hashlib
import subprocess
import zipfile
from pathlib import Path

import eccodes as ec
from verify_matrix import check, EDITOR

REV = "6614be6f651c4dd6fd22c7d80decdc2208a19ce0"
FILES = {
    "cfrzr_and_cprat.grib": "063265315ecbb03067e6d9754be18865fdc4b52ee74e91c767e6d1ef8da9e5a9",
    "cfrzr_and_cprat_0s.grib": "684ac46f4d2eccfe5e1fbb22a4a8d91bfb8b3be8397719306c7213a5e1c38734",
    "hpa_and_pa.grib": "3aa09d4b1c87a7c40b00d06c13e26b65b4ffabfd942a15a6ff187183187c635b",
    "regular_gg_ml.grib": "eb9b78ab142e96aa38d5b0e33bc968c5e08fce4b78010215127dcf73a83e030c",
    "regular_gg_ml_g2.grib": "57197ac364c4e867e2d3ced5039ec4c5741cf1ce0e96851ed4f99bacf98ef187",
    "regular_ll_msl.grib": "8694b13fe396b791c433f777ff0d353cc4cb0b2ab04c738a413ef73aec49d38a",
    "step_60m.grib": "9a2e4aa9f6cd098e954040a60c720a5409f4afaaa61d17ad68cfed0b7e2ffadd"
}

def read(name, digest):
    relative = name if name.startswith("nam.") else "tests/sample-data/" + name
    archive = Path("_build/cfgrib.zip")
    if archive.exists():
        with zipfile.ZipFile(archive) as z:
            data = z.read("cfgrib-master/" + relative)
    else:
        url = f"https://raw.githubusercontent.com/ecmwf/cfgrib/{REV}/{relative}"
        data = subprocess.check_output(["curl", "--retry", "3", "-fsSL", url])
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(name)
    return data


def inventory(path, data):
    path.write_bytes(data)
    def parse(command):
        out = subprocess.check_output(["node", CLI, command, path])
        return [json.loads(line) for line in out.splitlines()]
    rows = parse("inventory")
    assert rows == parse("range-inventory")
    return rows


def verify(name, digest, path):
    data = read(name, digest)
    rows = inventory(path, data)
    length0 = len(data)
    points = fields = 0
    while data:
        length = int.from_bytes(data[8:16], "big")
        assert data[:4] == b"GRIB" and 20 <= length <= len(data)
        assert (rows[fields]["offset"], rows[fields]["length"]) == (length0-len(data), length)
        msg, data = data[:length], data[length:].lstrip(b"\x00")
        h = ec.codes_new_from_message(msg)
        try:
            pdt = ec.codes_get(h,"productDefinitionTemplateNumber")
            section = msg[ec.codes_get(h,"offsetSection4"):ec.codes_get(h,"offsetSection5")]
            assert ec.codes_get(h,"scanningMode") == 0
        finally:
            ec.codes_release(h)
        points += check(msg, [(pdt, section)])[2]
        fields += 1
    assert len(rows) == fields
    print(name, fields, points, flush=True)
    return fields, points


def verify_alternating(path, name, digest, windows):
    data = read(name, digest)
    info, = inventory(path, data)
    h = ec.codes_new_from_message(data[:info["length"]])
    try:
        width = ec.codes_get(h,"Ni")
        assert ec.codes_get(h,"scanningMode") in (16,80)
        values = ec.codes_get_values(h).reshape(-1, width)
        if info["grid_template"] == 10:
            from pyproj import Transformer
            proj = Transformer.from_pipeline(
                f"+proj=merc +R={ec.codes_get(h,'radius')} +lat_ts={ec.codes_get(h,'LaDInDegrees')} +over")
            x,y = proj.transform(ec.codes_get(h,"longitudeOfFirstGridPointInDegrees"),
                                 ec.codes_get(h,"latitudeOfFirstGridPointInDegrees"))
            xs = x + np.arange(width)*ec.codes_get(h,"DiInMetres")
            ys = y + np.arange(len(values))*ec.codes_get(h,"DjInMetres")
            lon,_ = proj.transform(xs, np.zeros_like(xs), direction="INVERSE")
            _,lat = proj.transform(np.zeros_like(ys), ys, direction="INVERSE")
            lon = (lon+180)%360-180
        values[values == ec.codes_get(h,"missingValue")] = np.nan
        values[1::2] = values[1::2,::-1].copy()
    finally:
        ec.codes_release(h)
    total = 0
    for bounds in windows:
        out = subprocess.check_output(["node", CLI, "window", path, "0", *map(str,bounds)])
        rows = list(csv.DictReader(io.StringIO(out.decode())))
        indices = [(int(r["row"]),int(r["column"])) for r in rows]
        assert indices and indices == sorted(set(indices))
        if bounds == (-180,-90,180,90):
            assert len(indices) == values.size
        else:
            west,south,east,north = bounds
            keep = ((lon>=west) | (lon<=east)) if west>east else ((lon>=west) & (lon<=east))
            expected = [(i,j) for i in np.flatnonzero((lat>=south)&(lat<=north))
                        for j in np.flatnonzero(keep)]
            assert indices == expected
            for rec,(i,j) in zip(rows,indices,strict=True):
                assert abs(float(rec["latitude"])-lat[i]) < 1e-7
                assert abs(float(rec["longitude"])-lon[j]) < 1e-7
        actual = [float(r["value"]) if r["value"] else np.nan for r in rows]
        np.testing.assert_allclose(actual, [values[i,j] for i,j in indices],
                                   rtol=1e-12, atol=1e-12, equal_nan=True)
        total += len(rows)
    print(name, values.size, "field points,", total, "window values verified")


def verify_nam(path):
    name = "nam.t00z.awp21100.tm00.grib2"
    data = read(name, "986ee0edfb54dd33a5216f147635edb0b9ca2a6aab58cb29dbba152fa75f7e98")
    rows = inventory(path, data)
    assert len(rows) == 181 and len({r["offset"] for r in rows}) == 154
    ec.codes_grib_multi_support_on()
    try:
        with path.open("rb") as stream:
            compare_nam(stream, path, rows, name)
            assert ec.codes_grib_new_from_file(stream) is None
    finally:
        ec.codes_grib_multi_support_off()


def compare_nam(stream, path, rows, name):
    total = 0
    converted = subprocess.check_output(["node", EDITOR, "--ieee"], input=path.read_bytes())
    offset = 0
    for index in range(len(rows)):
        h = ec.codes_grib_new_from_file(stream)
        assert h is not None
        try:
            assert ec.codes_get(h,"scanningMode") == 64
            width = ec.codes_get(h,"Nx")
            values = ec.codes_get_values(h)
            if ec.codes_get(h,"numberOfMissing"):
                values[values == ec.codes_get(h,"missingValue")] = np.nan
            size = int.from_bytes(converted[offset+8:offset+16],"big")
            assert size >= 20 and offset+size <= len(converted)
            decoded = ec.codes_new_from_message(converted[offset:offset+size])
            offset += size
            try:
                assert ec.codes_get(decoded,"dataRepresentationTemplateNumber") == 4
                for key in ("gridDefinitionTemplateNumber","productDefinitionTemplateNumber",
                            "parameterCategory","parameterNumber","scanningMode"):
                    assert ec.codes_get(decoded,key) == ec.codes_get(h,key)
                actual = ec.codes_get_values(decoded)
                if ec.codes_get(decoded,"bitmapPresent"):
                    actual[ec.codes_get_array(decoded,"bitmap")==0] = np.nan
                np.testing.assert_allclose(actual,values,rtol=0,atol=1e-10,equal_nan=True)
            finally:
                ec.codes_release(decoded)
            lat = ec.codes_get_array(h,"latitudes")
            lon = (ec.codes_get_array(h,"longitudes")+180)%360-180
        finally:
            ec.codes_release(h)
        out = subprocess.check_output(["node",CLI,"window",path,str(index),"-180","-90","180","90"],text=True)
        samples = list(csv.DictReader(io.StringIO(out)))
        assert len(samples) == values.size == 6045
        for i,r in enumerate(samples):
            assert (int(r["row"]),int(r["column"])) == divmod(i,width)
        for key,expected,tol in (("latitude",lat,2e-5),("longitude",lon,2e-5),("value",values,1e-10)):
            actual = [float(r[key]) if r[key] else np.nan for r in samples]
            np.testing.assert_allclose(actual,expected,rtol=0,atol=tol,equal_nan=True,err_msg=f"{index} {key}")
        total += len(samples)
    assert offset == len(converted)
    print(name,len(rows),total)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "archive.grib2"
        verify_nam(path)
        totals = [verify(k, v, path) for k, v in FILES.items()]
        verify_alternating(path, "alternate-scanning.grib",
                           "448c77b8fd070fa508337a28b5e5cb0878343fe2422de9c0cb4e409aa556e3a4",
                           [(-180,-90,180,90)])
        verify_alternating(path, "ds.waveh.5.grib",
                           "488bc02f893fa0900081d161d8a74c1d333815140d89c701634ed8966695e553",
                           [(169,4,172,7),(178,-10,-178,-7),(-160,18,-155,21)])
    print("archive totals", sum(f for f, _ in totals), sum(n for _, n in totals))
