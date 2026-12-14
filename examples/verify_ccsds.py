"""Check all CCSDS block modes with ecCodes and independently built codewords."""

import csv
import io
import json
from pathlib import Path
import struct
import subprocess
import tempfile

import eccodes
import numpy as np

from verify_eccodes import CLI, invoke, source
from verify_level_runs import section


def unary(value):
    return "0" * value + "1"


def replace_payload(message, bits):
    packed = bits + "0" * (-len(bits) % 8)
    payload = bytes(int(packed[i:i + 8], 2) for i in range(0, len(packed), 8))
    body = bytearray()
    at = 16
    while at < len(message) - 4:
        length, kind = struct.unpack_from(">IB", message, at)
        if kind == 5:
            body.extend(section(5, struct.pack(">IHfhhBBBBH", 64, 42, 0, 0, 0, 4, 0, 4, 8, 128)))
        elif kind == 7:
            body.extend(section(7, payload))
        else:
            body.extend(message[at:at + length])
        at += length
    return message[:8] + struct.pack(">Q", 20 + len(body)) + body + b"7777"


def main():
    raw = [15, 0, 12, 2, 11, 15, 3, 8]
    rice = [0, 2, 1, 7, 3, 0, 2, 1]
    paired = [0, 1, 3, 0, 1, 1, 0, 2]
    bits = "111" + "".join(f"{value:04b}" for value in raw)
    bits += "010" + "".join(unary(value // 2) for value in rice)
    bits += "".join(str(value % 2) for value in rice)
    bits += "0001"
    for first, second in zip(paired[::2], paired[1::2]):
        total = first + second
        bits += unary(total * (total + 1) // 2 + second)
    bits += "0000" + unary(5)
    expected = raw + rice + paired + [0] * 40
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "ccsds.grib2"
        source(path, 8, False, "grid_simple")
        base = path.read_bytes()
        path.write_bytes(replace_payload(base, bits))
        message = eccodes.codes_new_from_message(path.read_bytes())
        try:
            np.testing.assert_array_equal(eccodes.codes_get_values(message), expected)
        finally:
            eccodes.codes_release(message)
        rows = csv.DictReader(io.StringIO(invoke("window", path, 0, 100, 39.3, 100.7, 40)))
        assert [float(row["value"]) for row in rows] == expected

        for invalid, reason in ((bits[:37], "truncated"),
                                 (bits + "1" * 8, "trailing"),
                                 ("0000" + unary(6), "run")):
            path.write_bytes(replace_payload(base, invalid))
            result = subprocess.run(["node", str(CLI), "verify", str(path)], capture_output=True)
            assert result.returncode == 2
            assert reason in json.loads(result.stdout)["reason"]
    print("GRIB2 5.42: all four block modes, 64 values and 3 malformed cases")


if __name__ == "__main__":
    main()
