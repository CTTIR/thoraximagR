#!/usr/bin/env python3
"""Anonymize DICOM files by replacing identifying header fields.

Usage:
    python anonymize_dicom.py <dicom_root> <mapping_csv> [prefix]

WARNING: This modifies DICOM files IN-PLACE. Create a backup first!
The mapping CSV should be stored in a SECURE location outside the project.

Requires: pydicom (pip install pydicom)
"""

import argparse
from io import BytesIO
import struct
import csv
import os
import sys
import tempfile
from pathlib import Path

try:
    import pydicom
except ImportError:
    print("Error: pydicom is required. Install with: pip install pydicom", file=sys.stderr)
    sys.exit(1)


# Same action list as the R engine (thoraximagR:::dicom_anon_actions), after the
# Basic Application Level Confidentiality Profile (DICOM PS3.15 Table E.1-1):
# Z = keep empty, X = remove. Dates, sex, age and UIDs are kept.
EMPTY = [
    "AccessionNumber", "ReferringPhysicianName", "PatientName",
    "PatientBirthDate", "StudyID",
]
REMOVE = [
    "InstitutionName", "InstitutionAddress", "ReferringPhysicianAddress",
    "ReferringPhysicianTelephoneNumbers", "StationName",
    "InstitutionalDepartmentName", "PhysiciansOfRecord",
    "PerformingPhysicianName", "NameOfPhysiciansReadingStudy",
    "OperatorsName", "ReferencedPatientSequence", "PatientBirthTime",
    "OtherPatientIDs", "OtherPatientNames", "OtherPatientIDsSequence",
    "PatientBirthName", "PatientAddress", "PatientMotherBirthName",
    "MilitaryRank", "BranchOfService", "MedicalRecordLocator",
    "PatientTelephoneNumbers", "EthnicGroup", "PatientComments",
    "AdditionalPatientHistory", "ImageComments", "StudyComments",
    "DeviceSerialNumber", "RequestingPhysician", "RequestingService",
    "AdmissionID", "ScheduledPerformingPhysicianName",
    "RequestAttributesSequence", "RequestedProcedureID",
    "PlacerOrderNumberImagingServiceRequest",
    "FillerOrderNumberImagingServiceRequest", "PersonName",
]


METHOD = "thoraximagR PS3.15 subset; dates and UIDs retained"


def _clean(ds, anon_id):
    """Apply the action list to one data set and, recursively, its items."""
    for name in REMOVE:
        if name in ds:
            delattr(ds, name)
    for name in EMPTY:
        if name in ds:
            setattr(ds, name, "")
    if "PatientID" in ds:
        ds.PatientID = anon_id
    for elem in list(ds):
        if elem.VR == "UN" and isinstance(elem.value, bytes) and \
                elem.value.startswith(b"\xfe\xff\x00\xe0"):
            raise ValueError("Unknown sequence encoding cannot be safely de-identified")
        if elem.tag.element == 0 and elem.tag.group != 2:
            del ds[elem.tag]          # group lengths
        elif elem.VR == "SQ":
            for item in elem.value:
                _clean(item, anon_id)


def _validate_raw_elements(ds):
    """Reject truncated defined lengths before permissive decoding hides them."""
    for tag in list(ds.keys()):
        raw = ds.get_item(tag)
        if getattr(raw, "is_raw", False) and isinstance(raw.value, bytes):
            if raw.length != 0xFFFFFFFF and raw.length != len(raw.value):
                raise ValueError(f"Truncated value for {tag}")
            vr = raw.VR
            if vr is None:
                try:
                    vr = pydicom.datadict.dictionary_VR(tag)
                except KeyError:
                    vr = "UN"
            if tag != 0x7FE00010 and (vr == "SQ" or
                    (vr == "UN" and raw.value.startswith(b"\xfe\xff\x00\xe0"))):
                implicit = raw.is_implicit_VR or vr == "UN"
                little = raw.is_little_endian or vr == "UN"
                _validate_sequence(raw.value, implicit, little)
        elif getattr(raw, "VR", None) == "SQ":
            for item in raw.value:
                _validate_raw_elements(item)


def _validate_sequence(value, implicit, little):
    stream = BytesIO(value)
    order = "<" if little else ">"
    while stream.tell() < len(value):
        head = stream.read(8)
        if len(head) != 8:
            raise ValueError("Truncated sequence item")
        group, element, length = struct.unpack(order + "HHI", head)
        if (group, element) == (0xFFFE, 0xE0DD) and length == 0:
            if stream.tell() != len(value):
                raise ValueError("Data after sequence delimiter")
            return
        if (group, element) != (0xFFFE, 0xE000):
            raise ValueError("Invalid sequence item tag")
        if length == 0xFFFFFFFF:
            item = pydicom.filereader.read_dataset(stream, implicit, little)
            if stream.tell() < 8 or value[stream.tell() - 8:stream.tell()] != \
                    struct.pack(order + "HHI", 0xFFFE, 0xE00D, 0):
                raise ValueError("Missing item delimiter")
        else:
            if length > len(value) - stream.tell():
                raise ValueError("Item length extends beyond its containing sequence")
            payload = stream.read(length)
            inner = BytesIO(payload)
            item = pydicom.filereader.read_dataset(inner, implicit, little, bytelength=length)
            if inner.tell() != length:
                raise ValueError("Item was not read completely")
        _validate_raw_elements(item)


def anonymize_file(dcm_path, anon_id, output=None, dry_run=False):
    """Validate and rewrite one file, replacing it only after a complete save."""
    ds = pydicom.dcmread(dcm_path)
    _validate_raw_elements(ds)
    ds.remove_private_tags()
    _clean(ds, anon_id)
    ds.PatientIdentityRemoved = "YES"
    ds.DeidentificationMethod = METHOD
    if dry_run:
        return
    destination = Path(output or dcm_path)
    destination.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".thoraximagr-", suffix=".dcm",
                                     dir=destination.parent)
    os.close(fd)
    try:
        ds.save_as(temporary)
        os.replace(temporary, destination)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def atomic_csv(path, columns, rows):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".thoraximagr-", suffix=".csv", dir=path.parent)
    try:
        with os.fdopen(fd, "w", newline="", encoding="utf-8") as stream:
            writer = csv.DictWriter(stream, fieldnames=columns)
            writer.writeheader()
            writer.writerows(rows)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dicom_root", type=Path)
    parser.add_argument("mapping_csv", type=Path)
    parser.add_argument("prefix", nargs="?", default="THX")
    parser.add_argument("--report", type=Path)
    parser.add_argument("--output-dir", type=Path)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--overwrite", action="store_true")
    args = parser.parse_args()
    root = args.dicom_root.resolve()
    mapping = args.mapping_csv.resolve()
    receipt = args.report or Path(str(mapping) + ".files.csv")
    receipt = receipt.resolve()
    output = args.output_dir.resolve() if args.output_dir else None
    if not root.is_dir():
        parser.error(f"Directory not found: {root}")
    if output and (output == root or output in root.parents or root in output.parents):
        parser.error("Input and output DICOM directories must not overlap")
    if mapping == receipt:
        parser.error("Mapping and receipt must be different files")
    if not args.prefix or any(c in args.prefix for c in "\r\n"):
        parser.error("The ID prefix must be nonempty and contain no newline")
    if not args.dry_run and not args.overwrite and (mapping.exists() or receipt.exists()):
        parser.error("Mapping or report already exists; choose new paths or --overwrite")
    columns = ["input", "output", "anon_id", "status", "message"]
    rows = []
    id_mapping = []
    for index, pat in enumerate(sorted(p for p in root.iterdir() if p.is_dir()), 1):
        anon_id = f"{args.prefix}{index:03d}"
        id_mapping.append(dict(original_id=pat.name, anon_id=anon_id))
        for path in sorted(p for p in pat.rglob("*") if p.is_file()):
            destination = output / path.relative_to(root) if output else path
            if output and (output not in destination.resolve().parents or
                           root == destination.resolve() or root in destination.resolve().parents):
                parser.error("An output path resolves outside the separate output directory or into the input tree")
            if path.resolve() in (mapping, receipt) or destination.resolve() in (mapping, receipt):
                parser.error("Mapping/report must not overwrite an input file")
            if output and destination.exists() and not args.overwrite:
                parser.error(f"Output file already exists: {destination}")
            rows.append(dict(input=str(path), output=str(destination),
                             anon_id=anon_id, status="pending", message=""))
    for path in sorted(p for p in root.iterdir() if p.is_file()):
        if path.resolve() not in (mapping, receipt):
            rows.append(dict(input=str(path), output="", anon_id="", status="skipped",
                             message="File is outside a patient folder."))
    if not args.dry_run:
        atomic_csv(mapping, ["original_id", "anon_id"], id_mapping)
        atomic_csv(receipt, columns, rows)
    for row in rows:
        if row["status"] != "pending":
            continue
        path = Path(row["input"])
        if path.name.upper() == "DICOMDIR":
            row.update(status="skipped", message="DICOMDIR retains patient names; delete and regenerate it.")
        else:
            try:
                if root not in path.resolve().parents:
                    raise ValueError("Input symlink resolves outside the DICOM directory")
                destination = Path(row["output"]).resolve()
                if output and (output not in destination.parents or
                               root == destination or root in destination.parents):
                    raise ValueError("An output path resolves outside the separate output directory or into the input tree")
                anonymize_file(path, row["anon_id"], row["output"], args.dry_run)
                row["status"] = "ready" if args.dry_run else "completed"
            except Exception as error:
                row.update(status="failed", message=str(error))
        if not args.dry_run:
            atomic_csv(receipt, columns, rows)
    # The wrapper supplies a temporary receipt during dry runs. No mapping
    # or DICOM output is produced; the wrapper removes this temporary file.
    if args.dry_run and args.report:
        atomic_csv(receipt, columns, rows)
    failed = sum(row["status"] not in ("completed", "ready") for row in rows)
    if failed:
        print(f"Anonymization incomplete: {failed} files failed or were skipped.", file=sys.stderr)
        return 2
    print(f"{'Dry run' if args.dry_run else 'Anonymization'} complete: {len(rows)} files.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
