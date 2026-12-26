"""Verify common PDT fields against independently encoded ecCodes messages."""
import json
import subprocess
import tempfile
from pathlib import Path

import eccodes as ec

CLI = Path("_build/js/debug/build/cmd/main/main.js").resolve()
PRODUCTS = (3, 4, 7, 15, 40, 41, 42, 43, 45, 46, 47, 48, 49, 60, 61)


def verify(directory):
    path = directory / "products.grib2"
    with path.open("wb") as stream:
        for pdt in PRODUCTS:
            handle = ec.codes_grib_new_from_samples("regular_ll_sfc_grib2")
            try:
                for key, value in (("productDefinitionTemplateNumber", pdt),
                                   ("indicatorOfUnitOfTimeRange", 1),
                                   ("forecastTime", 6),
                                   ("typeOfFirstFixedSurface", 103),
                                   ("scaleFactorOfFirstFixedSurface", 1),
                                   ("scaledValueOfFirstFixedSurface", 125)):
                    ec.codes_set(handle, key, value)
                ec.codes_write(handle, stream)
            finally:
                ec.codes_release(handle)
    output = subprocess.check_output(["node", CLI, "inventory", path], text=True)
    for pdt, line in zip(PRODUCTS, output.splitlines(), strict=True):
        item = json.loads(line)
        assert item["product_template"] == pdt, item
        assert (item["forecast_unit"], item["forecast_offset"]) == (1, 6), item
        assert item["first_surface"] == {"kind": 103, "value": 12.5}, item
    print(f"ecCodes -> MoonGRIB: {len(PRODUCTS)} product layouts passed")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        verify(Path(tmp))
