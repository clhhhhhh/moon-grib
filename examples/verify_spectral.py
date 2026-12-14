"""Cross-check GRIB2 3.50 / 5.50 spectral coefficients in both directions."""

import csv
import io
import json
from pathlib import Path
import subprocess
import tempfile

import eccodes
import numpy as np

from verify_eccodes import CLI, invoke
from verify_encoded import ENCODER


def main():
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "spectral.grib2"
        gid = eccodes.codes_grib_new_from_samples("sh_sfc_grib2")
        try:
            size = eccodes.codes_get(gid, "numberOfDataPoints")
            source = np.arange(size, dtype=float) / 16 - 100
            source[0] = 42.125
            eccodes.codes_set(gid, "packingType", "spectral_simple")
            eccodes.codes_set(gid, "bitsPerValue", 16)
            eccodes.codes_set_values(gid, source)
            fixture = eccodes.codes_get_message(gid)
            path.write_bytes(fixture)
            expected = eccodes.codes_get_values(gid)
            np.testing.assert_array_equal(expected, source)
            rows = list(csv.DictReader(io.StringIO(invoke("spectral", path, 0))))
            assert [int(row["index"]) for row in rows] == list(range(size))
            np.testing.assert_array_equal([float(row["coefficient"]) for row in rows], expected)
            assert json.loads(invoke("verify", path))["status"] == "ready"
        finally:
            eccodes.codes_release(gid)

        invalid = bytearray(fixture)
        at = 16
        while invalid[at + 4] != 5:
            at += int.from_bytes(invalid[at:at + 4], "big")
        invalid[at + 19] = 15
        path.write_bytes(invalid)
        result = subprocess.run(["node", str(CLI), "verify", str(path)], capture_output=True)
        assert result.returncode == 2
        assert "payload length" in json.loads(result.stdout)["reason"]

    message = subprocess.check_output(["node", str(ENCODER), "--spectral"])
    gid = eccodes.codes_new_from_message(message)
    try:
        assert eccodes.codes_get(gid, "gridDefinitionTemplateNumber") == 50
        assert eccodes.codes_get(gid, "dataRepresentationTemplateNumber") == 50
        assert [eccodes.codes_get(gid, key) for key in ("J", "K", "M")] == [1, 1, 1]
        np.testing.assert_array_equal(eccodes.codes_get_values(gid),
                                      [42.125, 0, 0.5, 7.5, 0, 10.5])
    finally:
        eccodes.codes_release(gid)
    print(f"GRIB2 5.50: {size} coefficients read, 6 written, invalid width rejected")


if __name__ == "__main__":
    main()
