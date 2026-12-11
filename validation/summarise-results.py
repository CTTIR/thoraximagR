#!/usr/bin/env python3
"""Summarise the complete independent and package audit receipts.

Run from the package root after inventory_raw.py and validate-raw.R.
Only the standard library is needed. This checks completeness as well as
agreement; a filtered or failed run cannot produce a passing summary.
"""

import csv
import hashlib
import json
import subprocess
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "validation" / "results"
EXPECTED = {"effusion": 600, "anatomy": 102, "chestpath": 87, "ptx498": 498}


def read(name):
    with (OUT / name).open(newline="") as handle:
        return list(csv.DictReader(handle))


def truth(value):
    return value.lower() == "true"


def key(row):
    return row["dataset"], row["id"]


def main():
    raw = read("raw-case-status.csv")
    status = read("package-case-status.csv")
    archives = read("raw-archives.csv")
    reference = read("independent-reference.csv")
    assert Counter(row["dataset"] for row in status) == EXPECTED
    assert len({key(row) for row in status}) == sum(EXPECTED.values())
    assert {key(row) for row in raw} == {key(row) for row in status}
    assert all(row["status"] == "passed" for row in status)
    assert all(row["status"] == "ok" for row in raw)
    assert len(archives) == 8 and all(row["crc"] == "passed" for row in archives)
    assert json.loads((OUT / "raw-errors.json").read_text()) == []

    effusion = read("package-effusion.csv")
    anatomy = read("package-anatomy.csv")
    chestpath = read("package-chestpath.csv")
    ptx = read("package-ptx498.csv")
    lobar = read("package-lobar-aeration.csv")
    assert len(effusion) == 600 and len(chestpath) == 87 and len(ptx) == 498
    assert len(anatomy) == 11934
    assert all(n == 117 for n in Counter(row["id"] for row in anatomy).values())
    assert all(truth(row["agrees"]) for row in anatomy)
    assert all(truth(row["png_nifti_equivalent"]) for row in ptx)

    eff_ref = {row["id"]: row for row in reference if row["dataset"] == "effusion"}
    ptx_ref = {row["id"]: row for row in reference if row["dataset"] == "ptx498"}
    eff_delta = max(abs(float(row[field]) - float(eff_ref[row["id"]][ref]))
                    for row in effusion
                    for field, ref in [("lung_ml", "label_1_ml"),
                                       ("pleural_ml", "label_2_ml"),
                                       ("pericardial_ml", "label_3_ml")])
    ptx_delta = max(abs(int(row["n_pixels"]) - int(ptx_ref[row["id"]]["mask_pixels"]))
                    for row in ptx)
    assert ptx_delta == 0
    bad_grids = [row for row in anatomy if not truth(row["grid_matches"])]
    extra_labels = [row for row in anatomy if not truth(row["binary_source"])]
    lobe_names = {"lung_upper_lobe_left", "lung_lower_lobe_left",
                  "lung_upper_lobe_right", "lung_middle_lobe_right", "lung_lower_lobe_right"}
    lungs = Counter()
    for row in anatomy:
        if row["structure"] in lobe_names:
            lungs[row["id"]] += float(row["volume_ml"])
    unit_counts = {}
    for dataset in EXPECTED:
        per_image = {row["id"]: row["spatial_units"] for row in reference
                     if row["dataset"] == dataset}
        unit_counts[dataset] = dict(Counter(per_image.values()))

    summary = {
        "generated_utc": datetime.now(timezone.utc).isoformat(),
        "scope": "Software and data consistency, not clinical or segmentation accuracy",
        "cases": EXPECTED,
        "total_cases": len(status),
        "case_status": dict(Counter(row["status"] for row in status)),
        "case_level_checks": sum(int(row["checks"]) for row in status),
        "archive_count": len(archives),
        "archive_crc": "all passed",
        "spatial_units_in_source_headers": unit_counts,
        "effusion": {
            "positive_pleural_masks": sum(float(row["pleural_ml"]) > 0 for row in effusion),
            "zero_pleural_masks": sum(float(row["pleural_ml"]) == 0 for row in effusion),
            "nonempty_lung_cases": sum(float(row["lung_ml"]) > 0 for row in effusion),
            "empty_lung_cases": [row["id"] for row in effusion if float(row["lung_ml"]) == 0],
            "max_absolute_volume_delta_ml": eff_delta,
        },
        "anatomy": {
            "structure_masks": len(anatomy),
            "max_absolute_volume_delta_ml": max(abs(float(row["reference_delta_ml"])) for row in anatomy),
            "expected_grid_rejections": len(bad_grids),
            "grid_rejection_cases": sorted({row["id"] for row in bad_grids}),
            "nonbinary_masks": [{field: row[field] for field in ["id", "structure", "foreground_labels"]}
                                for row in extra_labels],
            "empty_lung_cases": sorted(case for case, volume in lungs.items() if volume == 0),
            "cases_with_lobar_aeration": len({row["id"] for row in lobar}),
        },
        "chestpath": {"image_and_plot_checks_passed": len(chestpath)},
        "ptx498": {"png_nifti_equivalent": len(ptx), "max_pixel_count_delta": ptx_delta,
                   "physical_area_assumed": False},
    }
    (OUT / "raw-data-summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    with (OUT / "dataset-summary.csv").open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["dataset", "cases", "passed", "failed"])
        writer.writeheader()
        for dataset, count in EXPECTED.items():
            writer.writerow(dict(dataset=dataset, cases=count, passed=count, failed=0))

    # Include source, tests, documentation, bundled data and figures, but not
    # generated receipts (which would make the fingerprint self-referential).
    names = subprocess.check_output(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"], cwd=ROOT
    ).decode().split("\0")
    with (OUT / "source-fingerprint.csv").open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["path", "bytes", "sha256"])
        writer.writeheader()
        for name in sorted(set(names)):
            path = ROOT / name
            if not name or name.startswith("validation/results/") or not path.is_file():
                continue
            data = path.read_bytes()
            writer.writerow(dict(path=name, bytes=len(data), sha256=hashlib.sha256(data).hexdigest()))
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
