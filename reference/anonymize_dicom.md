# Anonymise DICOM Files

Replaces identifying header fields and removes private tags in every
file below `dicom_dir`. By default this is done in R;
`engine = "pydicom"` uses the bundled Python script and 'pydicom'
instead. Each patient folder (`<dicom_dir>/<folder>/`) gets a new ID
`<prefix>001`, `<prefix>002`, ... in alphabetical folder order; the
mapping from folder name to new ID is saved to `mapping_csv`.

## Usage

``` r
anonymize_dicom(
  dicom_dir,
  mapping_csv,
  prefix = "THX",
  engine = c("r", "pydicom"),
  python = Sys.getenv("PYTHON_BIN", "python3"),
  output_dir = NULL,
  dry_run = FALSE,
  report = FALSE,
  report_csv = paste0(mapping_csv, ".files.csv"),
  overwrite = FALSE
)
```

## Arguments

- dicom_dir:

  Character. Root DICOM directory.

- mapping_csv:

  Character. Path for ID mapping output. **Store securely!**

- prefix:

  Character. Anonymised ID prefix. Default `"THX"`.

- engine:

  Character. `"r"` (default, no external software) or `"pydicom"`
  (Python 3 with 'pydicom').

- python:

  Character. Python executable for `engine = "pydicom"`. Default uses
  `PYTHON_BIN` environment variable or `"python3"`.

- output_dir:

  Character or `NULL`. Write a separate tree here, keeping
  patient/session folder names; `NULL` retains the in-place behavior.
  Input and output directories must not overlap. Existing output files
  require `overwrite = TRUE`.

- dry_run:

  Logical. Parse and validate every input without writing DICOM files,
  the mapping or the report. Does not certify that files already on disk
  have been de-identified.

- report:

  Logical. Return the per-file data frame instead of the integer exit
  code. Its `exit_code` attribute is 0 for a complete run and 1 if any
  file failed or was skipped.

- report_csv:

  Character. Per-file receipt, by default beside the mapping. It
  contains original paths and must also be stored securely.

- overwrite:

  Logical. Permit replacement of existing separate outputs and existing
  mapping/report files. In-place DICOM replacement is the documented
  default and does not require this flag.

## Value

Invisibly, integer 0 only when all inventoried files completed (or
passed validation in a dry run), otherwise 1 with a warning. With
`report = TRUE`, a data frame of input/output paths, anonymous IDs,
statuses and messages. Failures never receive a completion marker.

## Details

**WARNING:** With `output_dir = NULL`, this modifies files in-place.
Create a backup first. Each file is fully rewritten in a sibling
temporary file, then replaced by rename; a failed write preserves the
original. The CSV receipt is updated after each file; a `pending` entry
indicates an interrupted run. No whole-batch transaction is promised.
The mapping CSV must NOT be stored in the project directory.

What is changed (both engines), following the Basic Application Level
Confidentiality Profile of DICOM PS3.15 for people and places:
`PatientID` is set to the new ID; `PatientName`, `PatientBirthDate`,
`ReferringPhysicianName`, `AccessionNumber` and `StudyID` are emptied;
other patient identifiers (`OtherPatientIDs`, `OtherPatientNames`,
`OtherPatientIDsSequence`, `PatientBirthName`, `PatientMotherBirthName`,
`PatientBirthTime`, `PatientAddress`, `PatientTelephoneNumbers`,
`MedicalRecordLocator`, `MilitaryRank`, `BranchOfService`,
`EthnicGroup`, `PatientComments`, `AdmissionID`), the names of
physicians and operators, institution, department, station and device
serial number, request and order attributes
(`RequestAttributesSequence`, `ReferencedPatientSequence`, ...) are
removed, as are all private tags and group lengths, as are patient,
study and image comments. Sequences are processed at every depth.
`PatientIdentityRemoved` is set to `YES` and `DeidentificationMethod`
names this function. Kept are the dates and times of the study (needed
for the time since injury), UIDs (needed to link series and follow-up
scans; they can encode the date and site, so replace them before sharing
data outside the institution), `PatientSex`, `PatientAge`, free-text
descriptions such as `SeriesDescription`, and burned-in annotations in
the pixel data. Folder names are not changed, so rename folders that
carry names or hospital numbers yourself. DICOMDIR files are not changed
but reported (delete and regenerate them). Check the result against your
data protection requirements before sharing data.

## Examples

``` r
# Works on a copy of the bundled synthetic DICOM files, because the
# files are changed in place.
work <- file.path(tempdir(), "anon-example")
dir.create(work, showWarnings = FALSE)
file.copy(system.file("extdata", "dicom", package = "thoraximagR"), work,
          recursive = TRUE)
#> [1] TRUE
mapping <- file.path(tempdir(), "secure", "id_mapping.csv")
anonymize_dicom(file.path(work, "dicom"), mapping)
#> ! This will modify DICOM files in-place. Ensure you have a backup!
#> ✔ DICOM anonymisation complete. Mapping: /tmp/RtmpU6NBcg/secure/id_mapping.csv
utils::read.csv(mapping)
#>   original_id anon_id
#> 1      THX001  THX001
f <- file.path(work, "dicom", "THX001", "ses-01", "IM0001.dcm")
dicom_value(read_dicom_header(f), "PatientID")
#> [1] "THX001"
unlink(c(work, dirname(mapping)), recursive = TRUE)
```
