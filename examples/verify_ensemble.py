"""Check short and wide member and derived fields against ecCodes."""
import subprocess

import eccodes as ec

from verify_matrix import EDITOR

TEMPLATES = (1, 2, 11, 12, 33, 34, 41, 43, 45, 47, 49, 54, 58, 59, 60, 61,
             63, 68, 71, 73, 77, 79, 81, 83, 84, 85, 92, 94, 96, 98, 100, 102,
             104, 109, 111, 125, 127, 129)


WIDE = (115,116,117,118,140,142,143,145,148,149,152,153,154,155,157,159,205,206)
NO_NUMBER = (119,120,121,122,123,136,162,163,188,189,190,191,192,193,194,195,196,197,198,201,202)
TEMPLATES += (106,) + WIDE + NO_NUMBER


def verify():
    stream = bytearray()
    expected = []
    for pdt in TEMPLATES:
        h = ec.codes_grib_new_from_samples("regular_ll_sfc_grib2")
        try:
            ec.codes_set(h, "productDefinitionTemplateNumber", pdt)
            if pdt in (58, 68):
                ec.codes_set(h, "numberOfDistributionFunctionParameters", 6)
            if pdt in (33, 34, 205, 206):
                ec.codes_set(h, "numberOfContributingSpectralBands", 2)
            if pdt in (2, 12):
                ec.codes_set(h, "derivedForecast", 4)
                row = "D,4"
            else:
                ec.codes_set(h, "typeOfEnsembleForecast", 3)
                if pdt in NO_NUMBER:
                    row = "L,3,-1"
                elif pdt in WIDE:
                    ec.codes_set(h, "perturbationNumber", 70001)
                    row = "L,3,70001"
                else:
                    ec.codes_set(h, "perturbationNumber", 7)
                    row = "M,3,7"
            size = 1234567 if row.startswith("L") else 51
            ec.codes_set(h, "numberOfForecastsInEnsemble", size)
            stream.extend(ec.codes_get_message(h))
            expected.append(f"{row},{size}")
        finally:
            ec.codes_release(h)
    result = subprocess.check_output(["node", EDITOR, "--ensemble"], input=stream)
    for pdt, row, target in zip(TEMPLATES, result.decode().splitlines(), expected, strict=True):
        assert row == target, (pdt, row, target)
    print(f"{len(expected)} ensemble products verified")


if __name__ == "__main__":
    verify()
