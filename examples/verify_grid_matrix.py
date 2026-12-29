"""Repack identical bitmap fields, check windows and lossless metadata edits."""
import subprocess

import eccodes as ec
import numpy as np

from verify_matrix import EDITOR, check
from verify_projected import build

PACKINGS = {0: "grid_simple", 4: "grid_ieee", 41: "grid_png", 42: "grid_ccsds"}


def verify(grid, source):
    h = ec.codes_new_from_message(source)
    try:
        original = ec.codes_get_values(h)
        section = source[ec.codes_get(h, "offsetSection4"):ec.codes_get(h, "offsetSection5")]
        product = ec.codes_get(h, "productDefinitionTemplateNumber")
        total = 0
        for drt, packing in PACKINGS.items():
            g = ec.codes_clone(h)
            try:
                ec.codes_set(g, "packingType", packing)
                if drt != 4:
                    ec.codes_set(g, "bitsPerValue", 16)
                ec.codes_set_values(g, original)
                message = ec.codes_get_message(g)
                assert ec.codes_get(g, "dataRepresentationTemplateNumber") == drt
                np.testing.assert_array_equal(ec.codes_get_values(g), original)
                _, _, count = check(message, [(product, section)])
                assert count == len(original)
                edited = subprocess.check_output(["node", EDITOR], input=message)
                expected = bytearray(message)
                expected[ec.codes_get(g, "offsetSection4") + 10] = 1
                assert edited == expected
                out = ec.codes_new_from_message(edited)
                try:
                    assert ec.codes_get(out, "gridDefinitionTemplateNumber") == grid
                    assert ec.codes_get(out, "parameterNumber") == 1
                    np.testing.assert_array_equal(ec.codes_get_values(out), original)
                finally:
                    ec.codes_release(out)
                total += count
            finally:
                ec.codes_release(g)
        return total
    finally:
        ec.codes_release(h)


if __name__ == "__main__":
    grids = [1, 4, 5, 10, 20, 30, 41, 140]
    total = 0
    for grid in grids:
        print(f"grid 3.{grid}", flush=True)
        total += verify(grid, build(grid))
    print(f"{len(grids)*len(PACKINGS)} combinations, {total} points")
