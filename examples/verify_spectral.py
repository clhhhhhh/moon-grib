"""Cross-check GRIB2 3.50 / 5.50 and 5.51 in both directions."""

import csv
import io
import json
import struct
from pathlib import Path
import subprocess
import tempfile

import eccodes
import numpy as np

from verify_eccodes import CLI, invoke
from verify_encoded import ENCODER


def check_bases(path, fixture, expected):
    for grid in (51, 52, 53):
        h = eccodes.codes_new_from_message(fixture)
        try:
            eccodes.codes_set(h, "gridDefinitionTemplateNumber", grid)
            message = bytearray(eccodes.codes_get_message(h))
            start = eccodes.codes_get(h, "offsetSection3")
        finally:
            eccodes.codes_release(h)
        if grid in (51, 53):
            struct.pack_into(">IIf", message, start+28, 0x80000000 | 37000000, 165000000, 0.)
        if grid in (52, 53):
            offset = start + (40 if grid == 53 else 28)
            struct.pack_into(">III", message, offset, 45000000, 30000000, 1500000)
        h = eccodes.codes_new_from_message(bytes(message))
        try:
            assert eccodes.codes_get(h, "gridDefinitionTemplateNumber") == grid
            np.testing.assert_array_equal(eccodes.codes_get_values(h), expected)
        finally:
            eccodes.codes_release(h)
        path.write_bytes(message)
        rows = csv.DictReader(io.StringIO(invoke("spectral", path, 0)))
        np.testing.assert_allclose([float(r["coefficient"]) for r in rows], expected,
                                   rtol=1e-11, atol=1e-11)
        struct.pack_into(">I", message, start+28, 91000000)
        path.write_bytes(message)
        result = subprocess.run(["node", CLI, "verify", path], capture_output=True)
        assert result.returncode == 2 and "pole latitude" in json.loads(result.stdout)["reason"]


def verify_complex(path):
    for precision in (0, 1, 2):
        gid = eccodes.codes_grib_new_from_samples("sh_sfc_grib2")
        try:
            size = eccodes.codes_get(gid, "numberOfDataPoints")
            if precision:
                eccodes.codes_set(gid, "unpackedSubsetPrecision", precision)
                eccodes.codes_set(gid, "bitsPerValue", 12)
                source = np.sin(np.arange(size))
                source[1:2 * (eccodes.codes_get(gid, "J") + 1):2] = 0
                eccodes.codes_set_values(gid, source)
            fixture = eccodes.codes_get_message(gid)
            path.write_bytes(fixture)
            assert eccodes.codes_get(gid, "dataRepresentationTemplateNumber") == 51
            expected = eccodes.codes_get_values(gid)
            rows = list(csv.DictReader(io.StringIO(invoke("spectral", path, 0))))
            np.testing.assert_allclose([float(row["coefficient"]) for row in rows],
                                       expected, rtol=1e-11, atol=1e-11)
            assert json.loads(invoke("verify", path))["status"] == "ready"
            check_bases(path, fixture, expected)
        finally:
            eccodes.codes_release(gid)

    sections = {}
    at = 16
    while at < len(fixture) - 4:
        sections[fixture[at + 4]] = at
        at += int.from_bytes(fixture[at:at + 4], "big")
    for section, offset, value in [(3, 13, 0), (5, 33, 0), (5, 34, 3), (5, 19, 8)]:
        invalid = bytearray(fixture)
        invalid[sections[section] + offset] = value
        path.write_bytes(invalid)
        result = subprocess.run(["node", str(CLI), "verify", str(path)], capture_output=True)
        assert result.returncode == 2 and json.loads(result.stdout)["status"] != "ready"

    for precision, command in [(1, "--complex-spectral"), (2, "--complex-spectral64")]:
        message = subprocess.check_output(["node", str(ENCODER), command])
        if precision == 2:
            # ecCodes can assert on small binary64 subsets. Independently
            # verify the complete plain triangle and the decoded outer ring.
            pos = 16
            while pos < len(message) - 4:
                length, kind = struct.unpack_from(">IB", message, pos)
                assert length >= 5
                sections[kind] = pos
                pos += length
            assert pos == len(message) - 4
            assert message[sections[5]+34] == 2
            start = sections[7]+5
            assert message[start:start+48] == struct.pack(">6d", 42.125, 0, -1.5, 0, 1.25, 0.5)
            path.write_bytes(message)
            rows = csv.DictReader(io.StringIO(invoke("spectral", path, 0)))
            np.testing.assert_allclose([float(row["coefficient"]) for row in rows],
                [42.125, 0, -1.5, 0, 3.5, 0, 1.25, 0.5, -4, 2, 6, -1.5],
                rtol=1e-12, atol=1e-12)
            if struct.calcsize("@l") < 8:
                continue
        gid = eccodes.codes_new_from_message(message)
        try:
            assert eccodes.codes_get(gid, "dataRepresentationTemplateNumber") == 51
            assert eccodes.codes_get(gid, "unpackedSubsetPrecision") == precision
            np.testing.assert_allclose(eccodes.codes_get_values(gid),
                                       [42.125, 0, -1.5, 0, 3.5, 0, 1.25, 0.5, -4, 2, 6, -1.5],
                                       rtol=1e-12, atol=1e-12)
        finally:
            eccodes.codes_release(gid)
    print(f"GRIB2 5.51: 3 x {size} coefficients read, 2 x 12 written, 4 invalid inputs rejected")


def main():
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "spectral.grib2"
        verify_complex(path)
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
            check_bases(path, fixture, expected)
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
