"""Generate the v37 code classification index from the pinned WMO archive."""
from collections import defaultdict
import hashlib
import re
import sys
import zipfile
from pathlib import Path

from generate_layouts import ROOT, SHA, records


def classify(row):
    meaning = row["MeaningParameterDescription_en"].strip().lower()
    if "reserved for local" in meaning:
        return "LocalUse"
    if meaning.startswith("reserved"):
        return "Reserved"
    if meaning.startswith("missing"):
        return "MissingCode"
    if row["Status"].strip().lower() in ("deprecated", "experimental"):
        return row["Status"].strip().title()
    return "Assigned"


def generate(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != SHA:
        raise ValueError("unexpected WMO v37 archive digest")
    tables = defaultdict(list)
    with zipfile.ZipFile(path) as archive:
        for name in sorted(archive.namelist()):
            match = re.fullmatch(r"GRIB2-37/GRIB2_CodeFlag_([0-9_]+)_(Code|Flag)Table_en.csv", name)
            if not match:
                continue
            for row in records(archive, name):
                key = match[1].replace("_", ".")
                if key == "4.1":
                    key += "." + re.search(r"discipline (\d+)", row["SubTitle_en"])[1]
                if match[2] == "Flag":
                    key = "flag." + key + "." + (row["Value"] or "*")
                code = row["CodeFlag"].strip()
                if not code:
                    if key not in ("4.225", "4.230", "4.233"):
                        raise ValueError(key)
                    continue
                lo, dash, hi = code.partition("-")
                if dash and not hi:
                    assert key == "4.243" and lo == "32768"
                    hi = "65534"
                tables[key].append((int(lo), int(hi or lo), classify(row)))
    lines = ["// Generated from WMO v37 by examples/generate_codes.py. See WMO-LICENSE.md.",
             "///|", "fn lookup_v37(key : String, code : Int32) -> CodeStatus? {",
             "  match key {"]
    for key, entries in sorted(tables.items()):
        ranges = []
        for lo, hi, status in sorted(entries, key=lambda item: (item[0],item[1])):
            if ranges and ranges[-1][1] + 1 == lo and ranges[-1][2] == status:
                ranges[-1] = (ranges[-1][0], hi, status)
            else:
                ranges.append((lo, hi, status))
        lines.append(f'    "{key}" => {{')
        for lo, hi, status in sorted(ranges, key=lambda item: item[1]-item[0]):
            condition = f"code == {lo}" if lo == hi else f"code >= {lo} && code <= {hi}"
            lines.append(f"      if {condition} {{ return Some({status}) }}")
        lines.extend(["      None", "    }"])
    lines.extend(["    _ => None", "  }", "}"])
    (ROOT / "wmo_codes.mbt").write_text("\n".join(lines)+"\n", encoding="utf8")
    print(len(tables), "keys,", sum(map(len, tables.values())), "numeric entries")


if __name__ == "__main__":
    generate(Path(sys.argv[1]))
