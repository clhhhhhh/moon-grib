"""Cross-check product layouts against independent ecCodes raster reads.

These are structural combinations, not claims about physical applicability.
Run after building the JS examples. No external data downloads required.
"""
import csv
import io
import subprocess

import eccodes as ec
import numpy as np

from verify_encoded import ENCODER
from verify_products import PRODUCTS

EDITOR = ENCODER.parents[1] / "edit_products/edit_products.js"


def messages(*options):
    stream = subprocess.check_output(["node", ENCODER, *options])
    while stream:
        size = int.from_bytes(stream[8:16], "big")
        assert 20 <= size <= len(stream)
        yield stream[:size]
        stream = stream[size:]


def product_sections():
    for pdt in PRODUCTS:
        h = ec.codes_grib_new_from_samples("regular_ll_sfc_grib2")
        try:
            ec.codes_set(h, "productDefinitionTemplateNumber", pdt)
            if pdt in (57, 58, 67, 68):
                ec.codes_set(h, "numberOfDistributionFunctionParameters", 6)
            start = ec.codes_get(h, "offsetSection4")
            end = ec.codes_get(h, "offsetSection5")
            yield pdt, ec.codes_get_message(h)[start:end]
        finally:
            ec.codes_release(h)


def check(base, products):
    h = ec.codes_new_from_message(base)
    try:
        start = ec.codes_get(h, "offsetSection4")
        end = ec.codes_get(h, "offsetSection5")
        drt = ec.codes_get(h, "dataRepresentationTemplateNumber")
        order = ec.codes_get(h, "orderOfSpatialDifferencing") if drt == 3 else 0
        width = ec.codes_get(h, "Ni")
    finally:
        ec.codes_release(h)
    batch = bytearray()
    expected = []
    for pdt, section in products:
        msg = bytearray(base[:start] + section + base[end:])
        msg[8:16] = len(msg).to_bytes(8, "big")
        h = ec.codes_new_from_message(bytes(msg))
        try:
            assert ec.codes_get(h, "productDefinitionTemplateNumber") == pdt
            assert ec.codes_get(h, "dataRepresentationTemplateNumber") == drt
            values = ec.codes_get_values(h)
            values[values == ec.codes_get(h, "missingValue")] = np.nan
            expected.append(values)
        finally:
            ec.codes_release(h)
        batch.extend(msg)

    converted = subprocess.check_output(["node", EDITOR, "--ieee"], input=batch)
    offset = 0
    for (pdt, section), values in zip(products, expected, strict=True):
        size = int.from_bytes(converted[offset+8:offset+16], "big")
        msg = converted[offset:offset+size]
        assert size == len(msg) and msg.endswith(b"7777")
        offset += size
        h = ec.codes_new_from_message(msg)
        try:
            assert ec.codes_get(h,"dataRepresentationTemplateNumber") == 4
            assert msg[ec.codes_get(h,"offsetSection4"):ec.codes_get(h,"offsetSection5")] == section
            assert msg[ec.codes_get(h,"offsetSection3"):ec.codes_get(h,"offsetSection4")] == base[ec.codes_get(h,"offsetSection3"):start]
            actual = ec.codes_get_values(h)
            if ec.codes_get(h,"bitmapPresent"):
                actual[ec.codes_get_array(h,"bitmap")==0] = np.nan
            np.testing.assert_array_equal(actual,values,err_msg=f"4.{pdt} / 5.{drt} to IEEE")
        finally:
            ec.codes_release(h)
    assert offset == len(converted)
    output = subprocess.check_output(["node", EDITOR, "--windows"], input=batch)
    lines = csv.reader(io.StringIO(output.decode()))
    rows = (row for row in lines if row)
    for (pdt, _), values in zip(products, expected, strict=True):
        assert next(rows) == [str(pdt), str(drt), str(len(values))]
        header = next(rows)
        actual = []
        for i in range(len(values)):
            row = dict(zip(header, next(rows), strict=True))
            assert (int(row["row"]), int(row["column"])) == divmod(i, width)
            actual.append(float(row["value"]) if row["value"] else np.nan)
        np.testing.assert_allclose(actual, values, rtol=0, atol=0, equal_nan=True,
                                   err_msg=f"4.{pdt} / 5.{drt} order={order}")
    assert next(rows, None) is None
    print(f"5.{drt} order={order}: {len(products)} products passed", flush=True)
    return drt, order, sum(map(len, expected))


if __name__ == "__main__":
    products = list(product_sections())
    assert len({p for p, _ in products}) == len(products) == 181
    cases = [check(base, products) for args in [(), ("--grouped",), ("--jpeg",)]
             for base in messages(*args)]
    assert {(d, o) for d, o, _ in cases} == {
        (0, 0), (2, 0), (3, 1), (3, 2), (4, 0), (40, 0), (41, 0), (42, 0), (200, 0)}
    print(f"{len(products)*len(cases)} combinations, {sum(n for _, _, n in cases)} points")
