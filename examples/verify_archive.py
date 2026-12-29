"""Regression on pinned ECMWF cfgrib sample archives. No data redistributed."""
import hashlib
import subprocess
import zipfile
from pathlib import Path

import eccodes as ec
from verify_matrix import check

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
    archive = Path("_build/cfgrib.zip")
    if archive.exists():
        with zipfile.ZipFile(archive) as z:
            data = z.read("cfgrib-master/tests/sample-data/" + name)
    else:
        url = f"https://raw.githubusercontent.com/ecmwf/cfgrib/{REV}/tests/sample-data/{name}"
        data = subprocess.check_output(["curl", "--retry", "3", "-fsSL", url])
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(name)
    return data


def verify(name, digest):
    data = read(name, digest)
    points = fields = 0
    while data:
        length = int.from_bytes(data[8:16], "big")
        assert data[:4] == b"GRIB" and 20 <= length <= len(data)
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
    print(name, fields, points, flush=True)
    return fields, points


if __name__ == "__main__":
    totals = [verify(k, v) for k, v in FILES.items()]
    print("archive totals", sum(f for f, _ in totals), sum(n for _, n in totals))
