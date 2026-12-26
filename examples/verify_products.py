"""Verify common PDT fields against independently encoded ecCodes messages."""
import csv
import json
import subprocess
import tempfile
from pathlib import Path

import eccodes as ec

CLI = Path("_build/js/debug/build/cmd/main/main.js").resolve()
MATRIX = Path(__file__).resolve().parents[1] / "template-layouts.csv"
with MATRIX.open(encoding="utf8") as source:
    PRODUCTS = [int(r["template"]) for r in csv.DictReader(source) if r["section"] == "4"]
assert len(set(PRODUCTS)) == len(PRODUCTS) == 181


def verify(directory):
    path = directory / "products.grib2"
    forecasts, surfaces, intervals = set(), set(), set()
    expected = bytearray()
    with path.open("wb") as stream:
        for pdt in PRODUCTS:
            handle = ec.codes_grib_new_from_samples("regular_ll_sfc_grib2")
            try:
                ec.codes_set(handle, "productDefinitionTemplateNumber", pdt)
                ec.codes_set(handle, "parameterNumber", 0)
                if pdt in (57, 58, 67, 68):
                    ec.codes_set(handle, "numberOfDistributionFunctionParameters", 6)
                if ec.codes_is_defined(handle, "forecastTime"):
                    forecasts.add(pdt)
                    ec.codes_set(handle, "indicatorOfUnitOfTimeRange", 1)
                    ec.codes_set(handle, "forecastTime", 6)
                if ec.codes_is_defined(handle, "typeOfFirstFixedSurface"):
                    surfaces.add(pdt)
                    ec.codes_set(handle, "typeOfFirstFixedSurface", 103)
                    ec.codes_set(handle, "scaleFactorOfFirstFixedSurface", 1)
                    ec.codes_set(handle, "scaledValueOfFirstFixedSurface", 125)
                    ec.codes_set(handle, "typeOfSecondFixedSurface", 103)
                    ec.codes_set(handle, "scaleFactorOfSecondFixedSurface", 0)
                    ec.codes_set(handle, "scaledValueOfSecondFixedSurface", 123456)
                if ec.codes_is_defined(handle, "yearOfEndOfOverallTimeInterval"):
                    intervals.add(pdt)
                    ec.codes_set(handle, "dataDate", 20240229)
                    ec.codes_set(handle, "dataTime", 1200)
                    ec.codes_set(handle, "typeOfStatisticalProcessing", 1)
                    ec.codes_set(handle, "indicatorOfUnitForTimeRange", 1)
                    ec.codes_set(handle, "lengthOfTimeRange", 6)
                    for part, value in zip(("year", "month", "day", "hour", "minute", "second"),
                                           (2024, 3, 1, 0, 0, 0), strict=True):
                        ec.codes_set(handle, part + "OfEndOfOverallTimeInterval", value)
                ec.codes_write(handle, stream)
                raw = bytearray(ec.codes_get_message(handle))
                raw[ec.codes_get(handle, "offsetSection4") + 10] = 1
                expected.extend(raw)
            finally:
                ec.codes_release(handle)
    output = subprocess.check_output(["node", CLI, "inventory", path], text=True)
    assert output == subprocess.check_output(["node", CLI, "range-inventory", path], text=True)
    times = subprocess.check_output(["node", CLI, "interval", path, "all"], text=True)
    for pdt, line, time in zip(PRODUCTS, output.splitlines(), times.splitlines(), strict=True):
        item = json.loads(line)
        assert item["product_template"] == pdt, item
        forecast = (1, 6) if pdt in forecasts else (None, None)
        assert (item.get("forecast_unit"), item.get("forecast_offset")) == forecast, item
        surface = {"kind": 103, "value": 12.5} if pdt in surfaces else None
        assert item.get("first_surface") == surface, item
        second = {"kind": 103, "value": 123456} if pdt in surfaces else None
        assert item.get("second_surface") == second, item
        interval = json.loads(time)
        if pdt in intervals:
            assert interval is not None, pdt
            assert interval["start"].startswith("2024-02-29T18:00:00"), interval
            assert interval["end"].startswith("2024-03-01T00:00:00"), interval
            descriptor, = interval["ranges"]
            assert (descriptor["process"], descriptor["range_unit"], descriptor["range_length"]) == (1, 1, 6)
        else:
            assert interval is None, pdt
    editor = CLI.parents[2] / "examples/edit_products/edit_products.js"
    changed = subprocess.check_output(["node", editor], input=path.read_bytes())
    assert changed == expected, "bytes outside the parameter number changed"
    result = directory / "edited.grib2"
    result.write_bytes(changed)
    with result.open("rb") as stream:
        for pdt in PRODUCTS:
            h = ec.codes_grib_new_from_file(stream)
            try:
                assert ec.codes_get(h, "productDefinitionTemplateNumber") == pdt
                assert ec.codes_get(h, "parameterNumber") == 1
                assert ec.codes_get(h, "numberOfValues") == len(ec.codes_get_values(h))
            finally:
                ec.codes_release(h)
        assert ec.codes_grib_new_from_file(stream) is None
    print(f"ecCodes -> MoonGRIB -> ecCodes: {len(PRODUCTS)} layouts, "
          f"{len(forecasts)} forecasts, {len(surfaces)} surfaces, {len(intervals)} intervals")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        verify(Path(tmp))
