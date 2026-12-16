"""Check MoonGRIB-generated messages with the independent ecCodes decoder."""

import json
import subprocess
import tempfile
from pathlib import Path

import eccodes
import numpy as np

from verify_eccodes import CLI


ENCODER = Path("_build/js/debug/build/examples/encode/encode.js")


def verify_grouped():
    stream = subprocess.check_output(["node", str(ENCODER), "--grouped"])
    indices = np.arange(146)
    mask = indices % 17 != 1
    expected = np.where(indices < 70, 550, 500 + indices ** 2 % 91) / 2
    for order in (0, 1, 2):
        size = int.from_bytes(stream[8:16], "big")
        gid = eccodes.codes_new_from_message(stream[:size])
        stream = stream[size:]
        try:
            assert eccodes.codes_get(gid, "dataRepresentationTemplateNumber") == (3 if order else 2)
            if order:
                assert eccodes.codes_get(gid, "orderOfSpatialDifferencing") == order
            np.testing.assert_array_equal(eccodes.codes_get_array(gid, "bitmap"), mask)
            np.testing.assert_array_equal(eccodes.codes_get_values(gid)[mask], expected[mask])
        finally:
            eccodes.codes_release(gid)
    assert not stream
    print("5.2 and 5.3 (both orders): 3 x 146 points, bitmap and partial final group checked")


def main():
    verify_grouped()
    encoded = subprocess.check_output(["node", str(ENCODER)])
    start = 0
    results = []
    for template in (0, 4, 200, 41, 42):
        length = int.from_bytes(encoded[start + 8:start + 16], "big")
        message = encoded[start:start + length]
        assert message.startswith(b"GRIB") and message.endswith(b"7777")
        gid = eccodes.codes_new_from_message(message)
        try:
            expected = {
                "dataRepresentationTemplateNumber": template, "Ni": 3, "Nj": 2,
                "paramId": 167, "forecastTime": 2, "validityDate": 20240229,
                "validityTime": 100,
            }
            for key, value in expected.items():
                actual = eccodes.codes_get(gid, key)
                assert actual == value, (key, actual, value)
            values = eccodes.codes_get_values(gid)
            if template == 4:
                # Keep every section length valid. Only a full decode will
                # notice that the last IEEE64 sample is not finite.
                with tempfile.TemporaryDirectory() as directory:
                    path = Path(directory) / "nonfinite.grib2"
                    path.write_bytes(message[:-12] + bytes.fromhex("7ff0000000000000") + message[-4:])
                    result = subprocess.run(["node", str(CLI), "verify", str(path)], capture_output=True)
                    assert result.returncode == 2
                    assert "nonfinite IEEE" in json.loads(result.stdout)["reason"]
            if template == 200:
                mask = values != eccodes.codes_get(gid, "missingValue")
                expected_values = [20, 30, 30, 30, 20]
            else:
                mask = eccodes.codes_get_array(gid, "bitmap")
                expected_values = [275, 276, 277, 278, 279]
            np.testing.assert_array_equal(mask, [1, 0, 1, 1, 1, 1])
            np.testing.assert_array_equal(values[mask != 0], expected_values)
            np.testing.assert_array_equal(eccodes.codes_get_array(gid, "latitudes"),
                                          [40, 40, 40, 39, 39, 39])
            np.testing.assert_array_equal(eccodes.codes_get_array(gid, "longitudes"),
                                          [100, 101, 102, 100, 101, 102])
            results.append(f"5.{template}: 6 coordinates, 5 values and 1 missing point")
        finally:
            eccodes.codes_release(gid)
        start += length
    assert start == len(encoded)
    print("\n".join(results))


if __name__ == "__main__":
    main()
