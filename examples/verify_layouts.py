"""Check WMO 3.x and 5.x header offsets, independently of grid geometry."""
import csv
import io
import subprocess
import tempfile
from pathlib import Path

import eccodes as ec

from verify_products import CLI, MATRIX


def verify(path, section, number, count):
    sample = "regular_ll_sfc_grib2"
    if section == 5 and number in (50, 51):
        sample = "sh_sfc_grib2"
    if section == 5 and number == 53:
        sample = "lambert_bf_grib2"
    h = ec.codes_grib_new_from_samples(sample)
    key = {3: "gridDefinitionTemplateNumber", 5: "dataRepresentationTemplateNumber"}[section]
    try:
        ec.codes_set(h, key, number)
        assert ec.codes_get(h, key) == number
        start = ec.codes_get(h, f"offsetSection{section}")
        size = ec.codes_get(h, f"section{section}Length")
        message = ec.codes_get_message(h)
    finally:
        ec.codes_release(h)
    path.write_bytes(message)
    args = [str(path), "0", str(section)]
    csv_text = subprocess.check_output(["node", CLI, "scalars", *args], text=True)
    fields = list(csv.DictReader(io.StringIO(csv_text)))
    assert len(fields) == count and count > 0, (section, number)
    occupied = set()
    for field in fields:
        pos, width, raw = map(int, (field["octet"], field["width"], field["raw"]))
        slots = set(range(pos, pos + width))
        assert not occupied.intersection(slots)
        occupied.update(slots)
        assert {3: 15, 5: 12}[section] <= pos <= pos + width - 1 <= size
        i = start + pos - 1
        assert int.from_bytes(message[i:i + width], "big") == raw
    item = fields[-1]
    result = subprocess.check_output(["node", CLI, "set-scalar", *args, item["octet"], item["raw"]])
    assert result == message, (section, number, item)
    return count


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder, MATRIX.open(encoding="utf8") as source:
        totals = {3: 0, 5: 0}
        checked = 0
        for row in csv.DictReader(source):
            section = int(row["section"])
            if section in totals:
                number = int(row["template"])
                checked += verify(Path(folder) / "header.grib2", section, number, int(row["fixed_fields"]))
                totals[section] += 1
        assert totals == {3: 32, 5: 11}
        print(f"32 grid and 11 representation headers, {checked} fixed scalars, 43 identity edits")
