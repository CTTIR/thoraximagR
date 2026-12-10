# Read a DICOM Header in R

Reads the top-level header elements of a DICOM file without Python or
any other software. Supports the common little-endian transfer syntaxes
(implicit and explicit VR, uncompressed and encapsulated pixel data);
sequences are skipped (listed with `vr = "SQ"` and no value). Big-endian
and deflated files give an error.

## Usage

``` r
read_dicom_header(file, pixels = FALSE)

dicom_value(header, keyword)
```

## Arguments

- file:

  Character. Path to a DICOM file (with or without the 128-byte
  preamble).

- pixels:

  Logical. Include the pixel data element in the result (as a row
  without value). Default `FALSE`.

- header:

  A tibble from `read_dicom_header()`.

- keyword:

  Character. A keyword such as `"PatientID"`.

## Value

A tibble with one row per element: `tag` (e.g. `"(0010,0020)"`),
`keyword` (from a built-in dictionary of common tags, `NA` for others),
`vr`, `length` (bytes) and `value` (character; multiple values separated
by `\`; `NA` for binary data and sequences).

`dicom_value()`: the value as character, or `NA` if absent.

## Details

This is the R engine behind
[`extract_dicom_metadata()`](https://cttir.github.io/thoraximagR/reference/extract_dicom_metadata.md)
and
[`anonymize_dicom()`](https://cttir.github.io/thoraximagR/reference/anonymize_dicom.md);
'pydicom' can be used instead with `engine = "pydicom"`.

## See also

`dicom_value()` to get one value.

## Examples

``` r
f <- system.file("extdata", "dicom", "THX001", "ses-01", "IM0001.dcm",
                 package = "thoraximagR")
hdr <- read_dicom_header(f)
hdr[hdr$keyword %in% c("Modality", "StudyDate", "Rows"), ]
#> # A tibble: 3 × 5
#>   tag         keyword   vr    length value   
#>   <chr>       <chr>     <chr>  <dbl> <chr>   
#> 1 (0008,0020) StudyDate DA         8 20240120
#> 2 (0008,0060) Modality  CS         2 MR      
#> 3 (0028,0010) Rows      US         2 8       
dicom_value(hdr, "StudyDate")
#> [1] "20240120"
```
