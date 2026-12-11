# Extract DICOM Header Metadata

Walks a DICOM directory tree and extracts key header fields (StudyDate,
Modality, SeriesDescription, MagneticFieldStrength, etc.) from every
DICOM series. A session with multiple series requires explicit
selection. By default this is done in R with
[`read_dicom_header()`](https://cttir.github.io/thoraximagR/reference/read_dicom_header.md);
`engine = "pydicom"` uses the bundled Python script and 'pydicom'
instead, with the same result.

## Usage

``` r
extract_dicom_metadata(
  dicom_dir,
  output_csv,
  engine = c("r", "pydicom"),
  python = Sys.getenv("PYTHON_BIN", "python3"),
  granularity = c("session", "series"),
  series_uid = NULL
)
```

## Arguments

- dicom_dir:

  Character. Root DICOM directory (expects `<pat_id>/<session>/`
  structure).

- output_csv:

  Character. Path for output CSV.

- engine:

  Character. `"r"` (default, no external software) or `"pydicom"`
  (Python 3 with 'pydicom').

- python:

  Character. Python executable for `engine = "pydicom"`. Default uses
  `PYTHON_BIN` environment variable or `"python3"`.

- granularity:

  Character. `"session"` (default) requires exactly one selected series
  per session. `"series"` writes a row for every series.

- series_uid:

  Character vector or `NULL`. Select these exact SeriesInstanceUID
  values before checking session ambiguity. Unknown requested UIDs are
  errors; unselected sessions are omitted.

## Value

Character. Path to output CSV (invisible). The CSV has one row per
selected series with the columns `pat_id`, `session`, `dcm_path`,
`study_date`, `modality`, `series_description`, `field_strength`,
`manufacturer`, `scanner_model`, `slice_thickness`, `pixel_spacing`,
`rows`, `columns`, `institution`, `kernel`, `gantry_tilt`, `kvp` and
`contrast_agent`, plus `study_instance_uid`, `series_instance_uid`,
`series_number`, `series_key`, `n_files`, `n_frames`, `multiframe`,
`metadata_scope`, `metadata_consistent` and `varying_fields`.

## Details

The `pat_id` and `session` columns are taken from the folder names
(`<dicom_dir>/<pat_id>/<session>/`), so that they match the paths that
[`convert_batch()`](https://cttir.github.io/thoraximagR/reference/convert_batch.md)
builds from the registry. The `PatientID` header, which may hold an
identifying hospital number, is not exported. `modality` holds the DICOM
code (`"MR"`, `"CT"`).

Files are grouped by SeriesInstanceUID. A file without that UID remains
a separate, explicitly named `file:` group; it is never assumed to
belong to another series. The representative header is the first file in
byte-sorted path order within each series. `varying_fields` lists
metadata columns that differ within it; inspect these before treating
the representative values as series-wide constants.

Only top-level fields are extracted. Enhanced multiframe objects are
counted using NumberOfFrames, but shared/per-frame functional-group
geometry is not flattened or interpreted. `metadata_scope` records
`"top-level-only"` for every row and `multiframe` flags these objects.
Unreadable candidate files are errors, so a failed scan cannot silently
disappear from the inventory. DICOMDIR is excluded.

## Examples

``` r
# The bundled DICOM files are synthetic 8 x 8 pixel slices of one
# made-up patient with two sessions.
dicom_root <- system.file("extdata", "dicom", package = "thoraximagR")
csv <- extract_dicom_metadata(dicom_root,
                              file.path(tempdir(), "dicom_metadata.csv"))
#> ✔ DICOM metadata saved: /tmp/RtmpU6NBcg/dicom_metadata.csv
meta <- utils::read.csv(csv)
meta[, c("pat_id", "session", "study_date", "modality")]
#>   pat_id session study_date modality
#> 1 THX001  ses-01 2024-01-20       MR
#> 2 THX001  ses-02 2024-03-15       MR
unlink(csv)
```
