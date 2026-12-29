"""Check independent GRIB2 5.53 vectors and 5.40 codestream handling."""
import csv
import io
import json
from pathlib import Path
import struct
import subprocess
import tempfile

import eccodes as ec
import numpy as np

from verify_eccodes import CLI, invoke, source
from verify_encoded import ENCODER


def reject(path, message):
    path.write_bytes(message)
    result = subprocess.run(["node", str(CLI), "verify", str(path)], capture_output=True)
    assert result.returncode == 2 and json.loads(result.stdout)["status"] != "ready"


def section(message, number):
    offset = 16
    while offset < len(message) - 4:
        length = int.from_bytes(message[offset:offset+4], "big")
        assert length >= 5
        if message[offset+4] == number:
            return offset
        offset += length
    raise AssertionError(number)


def compare(path, message, expected=None):
    gid = ec.codes_new_from_message(message)
    try:
        reference = ec.codes_get_values(gid)
        if expected is not None:
            np.testing.assert_allclose(reference, expected, atol=1e-10, rtol=1e-10)
        path.write_bytes(message)
        rows = list(csv.DictReader(io.StringIO(invoke("spectral", path, 0))))
        np.testing.assert_allclose([float(r["coefficient"]) for r in rows], reference,
                                   atol=1e-10, rtol=1e-10)
        assert json.loads(invoke("verify", path))["status"] == "ready"
    finally:
        ec.codes_release(gid)


def bifourier(path):
    # Independent row lengths for equal N and M of 3. Each wave has four parts.
    for template, shape, lengths in [(61, 77, [4, 4, 4, 4]),
                                     (62, 88, [4, 3, 3, 1]),
                                     (63, 99, [4, 3, 2, 1])]:
        gid = ec.codes_grib_new_from_samples("GRIB2")
        try:
            ec.codes_set(gid, "gridDefinitionTemplateNumber", template)
            base = ec.codes_get_message(gid)
        finally:
            ec.codes_release(gid)
        grid = section(base, 3)
        start = section(base, 5)
        count = sum(lengths) * 4
        header = bytearray(base[:start])
        struct.pack_into(">I", header, grid+6, count)
        struct.pack_into(">IIB", header, grid+15, 3, 3, shape)
        if template == 61:
            rectangle = header[grid:section(base, 4)]
            struct.pack_into(">I", rectangle, 6, 48)
            struct.pack_into(">I", rectangle, 19, 2)
            encoded = subprocess.check_output(["node", str(ENCODER), "--bifourier"], input=rectangle)
            compare(path, encoded, (np.arange(48)-24)/4)
            # ecCodes 2.50.1 may abort on 5.53 binary64. Check the prefix
            # byte-for-byte, then verify all decoded values against the input.
            wide = subprocess.check_output(["node", ENCODER, "--bifourier64"], input=rectangle)
            values = (np.arange(48)-24)/4
            raw = [v for i, v in enumerate(values)
                   if (i//4)%4 == 0 or i//16 == 0 or ((i//4)%4 == 1 and i//16 == 1)]
            start5 = section(wide, 5)
            assert wide[start5+34] == 2
            assert int.from_bytes(wide[start5+30:start5+34], "big") == len(raw)
            start7 = section(wide, 7)+5
            assert wide[start7:start7+8*len(raw)] == np.array(raw, dtype=">f8").tobytes()
            path.write_bytes(wide)
            rows = csv.DictReader(io.StringIO(invoke("spectral", path, 0)))
            np.testing.assert_allclose([float(row["coefficient"]) for row in rows], values, atol=1e-10)
            if struct.calcsize("@l") == 8:
                compare(path, wide, values)
                gid = ec.codes_new_from_message(wide)
                try:
                    ec.codes_set_values(gid, np.sin(np.arange(48) / 5))
                    repacked = ec.codes_get_message(gid)
                    assert repacked != wide and repacked[section(repacked, 5)+34] == 2
                finally:
                    ec.codes_release(gid)
                compare(path, repacked)
                print("5.53 IEEE64: ecCodes read and repack verified")
            # Ask ecCodes to choose scaling and repack different data.
            gid = ec.codes_new_from_message(encoded)
            try:
                ec.codes_set_values(gid, np.sin(np.arange(48) / 5))
                external = ec.codes_get_message(gid)
                assert external != encoded
                assert ec.codes_get(gid, "dataRepresentationTemplateNumber") == 53
            finally:
                ec.codes_release(gid)
            compare(path, external)
        for axes in (0, 1):
            plain, packed, expected = [], [], []
            for y, length in enumerate(lengths):
                for x in range(length):
                    for _ in range(4):
                        if (x <= 1 and y <= 1 and (shape == 77 or x+y <= 1)) or (axes and x*y == 0):
                            plain.append(len(plain) + 0.25)
                            expected.append(plain[-1])
                        else:
                            packed.append(100 + len(packed))
                            expected.append(packed[-1] / (x*x + y*y))
            definition = struct.pack(">IBIHfHHBBBihhIB", 35, 5, count, 53, 0, 0, 0, 8,
                                     shape, axes, 1000000, 1, 1, len(plain), 1)
            payload = np.array(plain, dtype=">f4").tobytes() + bytes(packed)
            message = header + definition + bytes.fromhex("0000000606ff")
            message += struct.pack(">IB", len(payload)+5, 7) + payload + b"7777"
            struct.pack_into(">Q", message, 8, len(message))
            compare(path, bytes(message), expected)
            # ecCodes 2.50.1 can assert on double-precision subsets. Check
            # these separately against the analytic coefficients above.
            double = bytearray(message[:start+41])
            double[start+34] = 2
            body = np.array(plain, dtype=">f8").tobytes() + bytes(packed)
            double += struct.pack(">IB", len(body)+5, 7) + body + b"7777"
            struct.pack_into(">Q", double, 8, len(double))
            if struct.calcsize("@l") == 8:
                compare(path, bytes(double), expected)
            path.write_bytes(double)
            rows = list(csv.DictReader(io.StringIO(invoke("spectral", path, 0))))
            np.testing.assert_allclose([float(r["coefficient"]) for r in rows], expected,
                                       rtol=1e-10, atol=1e-10)
    for offset in (20, 21, 33, 34):
        damaged = message.copy()
        damaged[start+offset] = 255
        reject(path, damaged)
    print("5.53: ecCodes repack, six comparisons, six IEEE64 vectors, two output precisions, four invalid cases")


def jpeg(path):
    encoded = subprocess.check_output(["node", str(ENCODER), "--jpeg"])
    gid = ec.codes_new_from_message(encoded)
    try:
        assert ec.codes_get(gid, "dataRepresentationTemplateNumber") == 40
        np.testing.assert_array_equal(ec.codes_get_array(gid, "bitmap"), [1, 0, 1, 1, 1, 1])
        np.testing.assert_array_equal(ec.codes_get_values(gid)[[0, 2, 3, 4, 5]], np.arange(275, 280))
    finally:
        ec.codes_release(gid)
    source(path, 24, False, "grid_jpeg")
    message = path.read_bytes()
    assert json.loads(invoke("verify", path))["status"] == "ready"
    start = section(message, 7) + 5
    for offset in (start, start+11, start+41, start+42, len(message)-5):
        damaged = bytearray(message)
        damaged[offset] ^= 1
        reject(path, damaged)
    print("5.40: ecCodes readback, rectangular field and five invalid headers/markers")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        fixture = Path(directory) / "field.grib2"
        bifourier(fixture)
        jpeg(fixture)
