"""Exercise template 5.41 beyond the ecCodes-produced fixtures."""

import csv
import io
import json
from pathlib import Path
import struct
import subprocess
import tempfile
import zlib

import eccodes
import numpy as np

from verify_eccodes import CLI, invoke, source
from verify_encoded import ENCODER
from verify_level_runs import section


SIDE = 24
PASSES = [(0, 0, 8, 8), (4, 0, 8, 8), (0, 4, 4, 8), (2, 0, 4, 4),
          (0, 2, 2, 4), (1, 0, 2, 2), (0, 1, 1, 2)]


def chunk(kind, payload):
    body = kind + payload
    return struct.pack(">I", len(payload)) + body + struct.pack(">I", zlib.crc32(body))


def pack_row(samples, width):
    if width >= 8:
        return b"".join(value.to_bytes(width // 8, "big") for value in samples)
    packed = bytearray((len(samples) * width + 7) // 8)
    for i, value in enumerate(samples):
        offset = i * width
        packed[offset // 8] |= value << (8 - width - offset % 8)
    return bytes(packed)


def filter_row(row, prior, stride, mode):
    def paeth(a, b, c):
        estimate = a + b - c
        return min((a, b, c), key=lambda candidate: abs(estimate - candidate))

    output = bytearray([mode])
    for i, byte in enumerate(row):
        left = row[i - stride] if i >= stride else 0
        above = prior[i]
        diagonal = prior[i - stride] if i >= stride else 0
        predictions = (0, left, above, (left + above) // 2, paeth(left, above, diagonal))
        output.append((byte - predictions[mode]) % 256)
    return bytes(output)


def png(values, width, interlace, mutate=None):
    depth, color = (width, 0) if width <= 16 else (8, 2 if width == 24 else 6)
    dimensions = SIDE - 1 if mutate == "dimensions" else SIDE
    header = struct.pack(">IIBBBBB", dimensions, SIDE, depth, color, 0, 0, interlace)
    raw = bytearray()
    for x, y, dx, dy in (PASSES if interlace else [(0, 0, 1, 1)]):
        prior = None
        for index, row in enumerate(range(y, SIDE, dy)):
            samples = [values[row * SIDE + col] for col in range(x, SIDE, dx)]
            packed = pack_row(samples, width)
            raw.extend(filter_row(packed, prior or bytes(len(packed)),
                                  (width + 7) // 8, index % 5))
            prior = packed
    if mutate == "short":
        raw.pop()
    elif mutate == "oversize":
        raw.extend(b"\x00" * 1024)
    elif mutate == "filter":
        raw[0] = 5
    compressed = zlib.compress(raw)
    if mutate == "adler":
        compressed = compressed[:-1] + bytes([compressed[-1] ^ 1])
    half = len(compressed) // 2
    image = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
    image += chunk(b"IDAT", compressed[:half])
    if mutate == "ordering":
        image += chunk(b"tEXt", b"test\x00split")
    image += chunk(b"IDAT", compressed[half:])
    image += chunk(b"IEND", b"")
    if mutate == "crc":
        image = image[:-1] + bytes([image[-1] ^ 1])
    elif mutate == "trailing":
        image += b"\x00"
    return image


def replace_packing(base, width, image, reference=0):
    count = SIDE * SIDE
    representation = struct.pack(">IHfhhBB", count, 41, reference, 0, 0, width, 0)
    content = bytearray()
    at = 16
    while at < len(base) - 4:
        size, kind = struct.unpack_from(">IB", base, at)
        if kind == 5:
            content.extend(section(5, representation))
        elif kind == 7:
            content.extend(section(7, image))
        else:
            content.extend(base[at:at + size])
        at += size
    return base[:8] + struct.pack(">Q", 20 + len(content)) + content + b"7777"


def check_precision(path):
    # ecCodes uses byte-aligned pixel storage, even for one-bit fields.
    for bits in range(1, 32):
        source(path, SIDE, True, "grid_png", depth=bits)
        with path.open("rb") as handle:
            gid = eccodes.codes_grib_new_from_file(handle)
        try:
            assert eccodes.codes_get(gid, "bitsPerValue") == bits
            expected = eccodes.codes_get_values(gid)
            valid = eccodes.codes_get_array(gid, "bitmap") != 0
            rows = list(csv.DictReader(io.StringIO(invoke("window", path, 0, 100, 37.7, 102.3, 40))))
            np.testing.assert_array_equal([r["value"] != "" for r in rows], valid)
            np.testing.assert_array_equal([float(r["value"]) for r in rows if r["value"]], expected[valid])
        finally:
            eccodes.codes_release(gid)
    stream = subprocess.check_output(["node", str(ENCODER), "--png-widths"])
    for bits in range(1, 33):
        length = int.from_bytes(stream[8:16], "big")
        gid = eccodes.codes_new_from_message(stream[:length])
        stream = stream[length:]
        try:
            high = 1 << (bits - 1)
            assert eccodes.codes_get(gid, "bitsPerValue") == bits
            np.testing.assert_array_equal(eccodes.codes_get_array(gid, "bitmap"), [1, 0, 1, 1, 1, 1])
            values = eccodes.codes_get_values(gid)
            np.testing.assert_array_equal(values[[0, 2, 3, 4, 5]], [0, 1, high, high-1, high | 1])
        finally:
            eccodes.codes_release(gid)
    assert not stream
    print("GRIB2 5.41: ecCodes inputs 1-31 bits and MoonGRIB outputs 1-32 bits")


def main():
    widths = (1, 2, 4, 8, 16, 24, 32)
    malformed = {"dimensions": "dimensions", "short": "length",
                 "oversize": "length", "filter": "filter", "adler": "zlib",
                 "ordering": "nonconsecutive", "crc": "CRC", "trailing": "end chunk"}
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "png.grib2"
        check_precision(path)
        source(path, SIDE, False, "grid_simple")
        base = path.read_bytes()
        path.write_bytes(replace_packing(base, 7, png([128] * SIDE**2, 8, 0)))
        result = subprocess.run(["node", str(CLI), "verify", str(path)], capture_output=True)
        assert result.returncode == 2 and "precision" in json.loads(result.stdout)["reason"]
        for width in widths:
            values = [(i * 0x01234567) & ((1 << width) - 1) for i in range(SIDE * SIDE)]
            for interlace in (0, 1):
                path.write_bytes(replace_packing(base, width, png(values, width, interlace)))
                csv_data = invoke("window", path, 0, 100, 37.7, 102.3, 40)
                assert [int(float(row["value"])) for row in csv.DictReader(io.StringIO(csv_data))] == values
        for mutate, reason in malformed.items():
            path.write_bytes(replace_packing(base, 8, png([0] * SIDE**2, 8, 0, mutate)))
            result = subprocess.run(["node", str(CLI), "verify", str(path)],
                                    capture_output=True, text=True)
            assert result.returncode == 2
            diagnostic = json.loads(result.stdout)
            assert diagnostic["status"] == "malformed" and reason in diagnostic["reason"]
        path.write_bytes(replace_packing(base, 0, b"", reference=273.5))
        assert float(next(csv.DictReader(io.StringIO(invoke(
            "window", path, 0, 100, 37.7, 102.3, 40))))["value"]) == 273.5
    print("GRIB2 5.41: 14 layouts, 1 constant field, 8 malformed fixtures")


if __name__ == "__main__":
    main()
