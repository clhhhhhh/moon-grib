"""Compare physical order including bitmap holes, without assuming a projection."""
import csv
import io
import subprocess
import tempfile
from pathlib import Path

import eccodes as ec
import numpy as np

CLI = Path("_build/js/debug/build/cmd/main/main.js").resolve()
SAMPLES = {
    "regular_ll_sfc_grib2": 0, "rotated_ll_sfc_grib2": 1,
    "polar_stereographic_sfc_grib2": 20, "regular_gg_sfc_grib2": 40,
    "reduced_gg_pl_32_grib2": 40, "reduced_rotated_gg_pl_32_grib2": 41,
}


def check(path, sample, template, packing):
    h = ec.codes_grib_new_from_samples(sample)
    try:
        assert ec.codes_get(h, "gridDefinitionTemplateNumber") == template
        count = ec.codes_get(h, "numberOfDataPoints")
        ec.codes_set(h, "packingType", packing)
        ec.codes_set(h, "bitmapPresent", 1)
        ec.codes_set(h, "missingValue", 9999.0)
        values = (np.arange(count, dtype=float) % 997) / 8
        values[::17] = 9999
        ec.codes_set_values(h, values)
        path.write_bytes(ec.codes_get_message(h))
    finally:
        ec.codes_release(h)
    with path.open("rb") as stream:
        h = ec.codes_grib_new_from_file(stream)
        try:
            assert ec.codes_get(h, "packingType") == packing
            expected = ec.codes_get_values(h)
            missing = ec.codes_get(h, "missingValue")
        finally:
            ec.codes_release(h)
    out = subprocess.check_output(["node", CLI, "scan-values", path, "0"], text=True)
    for i, (record, reference) in enumerate(zip(csv.DictReader(io.StringIO(out)), expected, strict=True)):
        assert int(record["index"]) == i
        actual = float(record["value"]) if record["value"] else missing
        assert actual == reference, (sample, packing, i, actual, reference)
    return len(expected)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        total = 0
        for sample, template in SAMPLES.items():
            for packing in ("grid_simple", "grid_ieee"):
                total += check(Path(folder) / "scan.grib2", sample, template, packing)
        print(f"Verified {2 * len(SAMPLES)} scan sequences, {total} positions including missing values")
