"""Check payloads independently of the MoonBit bit reader."""
import csv
import io
from pathlib import Path
import struct
import subprocess
import tempfile

import eccodes as ec
import numpy as np

from verify_encoded import ENCODER
from verify_eccodes import invoke


def million_runs(path, msg):
    # Keep the original product, replace dimensions, increments and sections
    # 5 and 7 without using the MoonBit encoder for the long sequence.
    data = bytearray(msg)
    pos = 16
    while data[pos+4] != 7:
        size, kind = struct.unpack_from(">IB", data, pos)
        if kind == 3:
            struct.pack_into(">I", data, pos+6, 1001000)
            struct.pack_into(">II", data, pos+30, 1001, 1000)
            struct.pack_into(">IIII", data, pos+55, 39001000, 101000000, 1000, 1000)
        if kind == 5:
            struct.pack_into(">I", data, pos+5, 1001000)
        pos += size
    data[pos:] = struct.pack(">IB", 1001005, 7) + bytes([1, 2])*500500 + b"7777"
    struct.pack_into(">Q", data, 8, len(data))
    path.write_bytes(data)
    out = invoke("window", path, 0, 100.999, 39.001, 101, 39.001)
    assert invoke("range-window", path, 0, 100.999, 39.001, 101, 39.001) == out
    rows = list(csv.DictReader(io.StringIO(out)))
    assert [(int(r["row"]), int(r["column"]), float(r["value"])) for r in rows] == [
        (999, 999, 1.5), (999, 1000, 4.0)]
    print("1,001,000 alternating level runs: last two points verified")


def verify():
    data = subprocess.check_output(["node", ENCODER, "--precision"])
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "packed.grib2"
        for width in [0, *range(2, 33)]:
            size = int.from_bytes(data[8:16], "big")
            msg, data = data[:size], data[size:]
            pos, sections = 16, {}
            while pos < size - 4:
                n, kind = struct.unpack_from(">IB", msg, pos)
                assert n >= 5
                sections[kind] = msg[pos+5:pos+n]
                pos += n
            assert msg[pos:] == b"7777"
            if not width:
                assert sections[5][-1] == 1
                assert sections[7] == struct.pack(">5f", -2.25, 0.1, 0, 12.75, 1e-40)
                expected = [-2.25, None, float(np.float32(0.1)), 0, 12.75, float(np.float32(1e-40))]
            else:
                assert sections[5][6] == width
                codes = [1, 1, 0, 2, 2, 2] if width == 2 else [1, 4, 0, 2, 5]
                bits = "".join(format(c, f"0{width}b") for c in codes)
                payload = int(bits + "0" * (-len(bits) % 8), 2)
                assert sections[7] == payload.to_bytes((len(bits)+7)//8, "big"), width
                expected = [1.5, 1.5, None, 4, 4, 4]
            if width in (0, 8):
                h = ec.codes_new_from_message(msg)
                try:
                    missing = ec.codes_get(h, "missingValue")
                    np.testing.assert_array_equal(ec.codes_get_values(h),
                        [missing if v is None else v for v in expected])
                finally:
                    ec.codes_release(h)
            if width == 8:
                million_runs(path, msg)
            path.write_bytes(msg)
            args = (path, 0, 99, 38, 103, 41)
            full = invoke("window", *args)
            assert invoke("range-window", *args) == full
            rows = csv.DictReader(io.StringIO(full))
            assert [float(r["value"]) if r["value"] else None for r in rows] == expected, width
    assert not data
    print("IEEE32 and 31 level widths passed")


if __name__ == "__main__":
    verify()
