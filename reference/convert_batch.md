# Batch Convert DICOM to NIfTI

Iterates over a registry and converts all sessions from DICOM to NIfTI.

## Usage

``` r
convert_batch(
  registry,
  dicom_root,
  nifti_root,
  compress = TRUE,
  verbose = TRUE
)
```

## Arguments

- registry:

  Data frame with `pat_id` and `session` columns.

- dicom_root:

  Character. Root DICOM directory.

- nifti_root:

  Character. Root NIfTI output directory.

- compress:

  Logical. Gzip output. Default `TRUE`.

- verbose:

  Logical. Print progress. Default `TRUE`.

## Value

Tibble with columns: `pat_id`, `session`, `status`, `n_files`.

## Examples

``` r
reg <- data.frame(pat_id = c("THX001", "THX001"),
                  session = c("ses-01", "ses-02"))
# A session that cannot be converted (here: its DICOM folder is missing)
# gets status "error" and a warning; the batch carries on.
convert_batch(reg[1, ],
  dicom_root = file.path(tempdir(), "dicom"),
  nifti_root = file.path(tempdir(), "nifti")
)
#> Warning: Conversion failed for THX001/ses-01: DICOM directory not found:
#> /tmp/Rtmp6bPNZF/dicom/THX001/ses-01
#> Batch conversion: 0 succeeded, 1 failed.
#> # A tibble: 1 × 4
#>   pat_id session status n_files
#>   <chr>  <chr>   <chr>    <int>
#> 1 THX001 ses-01  error        0

# \donttest{
# Needs the external 'dcm2niix' converter: both sessions of the bundled
# synthetic DICOM files.
if (check_dcm2niix(verbose = FALSE)$available) {
  convert_batch(reg[1:2, ],
    dicom_root = system.file("extdata", "dicom", package = "thoraximagR"),
    nifti_root = file.path(tempdir(), "nifti")
  )
}
# }
```
