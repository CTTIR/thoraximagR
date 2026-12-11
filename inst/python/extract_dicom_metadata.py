#!/usr/bin/env python3
"""Extract DICOM header metadata from a directory tree.

Usage:
    python extract_dicom_metadata.py <dicom_root> <output_csv>

Expects directory structure: <dicom_root>/<pat_id>/<session>/<*.dcm>
Inventories every series; ambiguous sessions require explicit selection.
Only top-level metadata are interpreted, including for multiframe objects.

Requires: pydicom (pip install pydicom)
"""

import argparse
import csv
import tempfile
import os
import sys
from pathlib import Path

try:
    import pydicom
except ImportError:
    print("Error: pydicom is required. Install with: pip install pydicom", file=sys.stderr)
    sys.exit(1)


# The patient and session IDs come from the folder names
# (<dicom_root>/<pat_id>/<session>/), not from the PatientID header, which
# may hold an identifying hospital number before anonymization.
FIELDS = [
    ("StudyDate", "study_date"),
    ("StudyTime", "study_time"),
    ("Modality", "modality"),
    ("SeriesDescription", "series_description"),
    ("MagneticFieldStrength", "field_strength"),
    ("Manufacturer", "manufacturer"),
    ("ManufacturerModelName", "scanner_model"),
    ("SliceThickness", "slice_thickness"),
    ("PixelSpacing", "pixel_spacing"),
    ("Rows", "rows"),
    ("Columns", "columns"),
    ("InstitutionName", "institution"),
    ("ConvolutionKernel", "kernel"),
    ("GantryDetectorTilt", "gantry_tilt"),
    ("KVP", "kvp"),
    ("ContrastBolusAgent", "contrast_agent"),
    ("StudyInstanceUID", "study_instance_uid"),
    ("SeriesInstanceUID", "series_instance_uid"),
    ("SeriesNumber", "series_number"),
]


def extract_metadata(dcm_path, pat_id, session, relative_path):
    """Extract metadata fields from a DICOM file."""
    ds = pydicom.dcmread(dcm_path, stop_before_pixels=True)
    row = {"pat_id": pat_id, "session": session, "dcm_path": dcm_path}

    for dcm_field, csv_field in FIELDS:
        value = getattr(ds, dcm_field, None)
        if value is not None:
            if dcm_field == "PixelSpacing" and hasattr(value, "__iter__"):
                value = "x".join(str(v) for v in value)
            elif dcm_field == "StudyDate" and len(str(value)) == 8:
                d = str(value)
                value = f"{d[:4]}-{d[4:6]}-{d[6:8]}"
            elif dcm_field == "StudyTime" and len(str(value)) >= 4:
                t = str(value).split(".")[0].ljust(6, "0")
                value = f"{t[:2]}:{t[2:4]}:{t[4:6]}"
            elif dcm_field == "ConvolutionKernel" and not isinstance(value, str):
                value = "\\".join(str(v) for v in value)
            row[csv_field] = str(value)
        else:
            row[csv_field] = ""

    frames = getattr(ds, "NumberOfFrames", 1)
    frames = 1 if frames in (None, "") else float(frames)
    if (isinstance(frames, float) and not frames.is_integer()) or frames < 1:
        raise ValueError(f"Invalid NumberOfFrames in {dcm_path}")
    row["frames"] = int(frames)
    uid = row["series_instance_uid"]
    row["series_key"] = f"uid:{uid}" if uid else f"file:{relative_path}"
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dicom_root", type=Path)
    parser.add_argument("output_csv", type=Path)
    parser.add_argument("--granularity", choices=("session", "series"), default="session")
    parser.add_argument("--series-uid", action="append")
    args = parser.parse_args()
    root = args.dicom_root
    if not root.is_dir():
        parser.error(f"Directory not found: {root}")
    rows = []
    try:
        for patient in sorted(p for p in root.iterdir() if p.is_dir()):
            for session in sorted(p for p in patient.iterdir() if p.is_dir()):
                files = sorted(p for p in session.rglob("*") if p.is_file()
                               and (p.suffix.lower() == ".dcm" or not p.suffix)
                               and p.name.upper() != "DICOMDIR")
                for path in files:
                    rows.append(extract_metadata(str(path), patient.name, session.name,
                                                 path.relative_to(session).as_posix()))
        if not rows:
            raise ValueError("No DICOM metadata extracted; no output was written")
        if args.series_uid:
            missing = set(args.series_uid) - {row["series_instance_uid"] for row in rows}
            if missing:
                raise ValueError(f"Requested series UID not found: {sorted(missing)}")
            rows = [row for row in rows if row["series_instance_uid"] in args.series_uid]
        groups = {}
        for row in rows:
            key = row["pat_id"], row["session"], row["series_key"]
            groups.setdefault(key, []).append(row)
        sessions = [key[:2] for key in groups]
        if args.granularity == "session" and len(set(sessions)) != len(sessions):
            raise ValueError("Multiple DICOM series in a session; use granularity=series or select exact series UIDs")
        output = []
        for key in sorted(groups):
            entries = groups[key]
            varying = [field for _keyword, field in FIELDS
                       if len({entry[field] for entry in entries}) > 1]
            if any(field in varying for field in ("study_instance_uid", "modality", "series_number")):
                raise ValueError("Conflicting study/modality/series-number headers for one SeriesInstanceUID")
            row = entries[0].copy()
            row.pop("frames")
            row.update(n_files=len(entries), n_frames=sum(entry["frames"] for entry in entries),
                       multiframe="TRUE" if any(entry["frames"] > 1 for entry in entries) else "FALSE",
                       metadata_scope="top-level-only", metadata_consistent="FALSE" if varying else "TRUE",
                       varying_fields=";".join(varying))
            output.append(row)
        columns = ["pat_id", "session", "dcm_path"] + [field for _key, field in FIELDS] + [
            "series_key", "n_files", "n_frames", "multiframe", "metadata_scope",
            "metadata_consistent", "varying_fields"]
        args.output_csv.parent.mkdir(parents=True, exist_ok=True)
        fd, temporary = tempfile.mkstemp(prefix=".thoraximagr-", suffix=".csv", dir=args.output_csv.parent)
        try:
            with os.fdopen(fd, "w", newline="", encoding="utf-8") as stream:
                writer = csv.DictWriter(stream, fieldnames=columns)
                writer.writeheader()
                writer.writerows(output)
            os.replace(temporary, args.output_csv)
        finally:
            if os.path.exists(temporary):
                os.unlink(temporary)
        print(f"Metadata saved to {args.output_csv} ({len(output)} series)")
        return 0
    except Exception as error:
        print(f"Metadata extraction failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
