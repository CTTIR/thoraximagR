# Optional Python Packages

thoraximagR runs completely in R. Some steps can optionally use Python
software instead, which is never required and is only called as a
separate process (no embedded Python). This table lists the Python
packages thoraximagR connects to, and further packages that are relevant
for chest image analysis in Python, with what they are for.

## Usage

``` r
thx_python(check = FALSE, python = Sys.getenv("PYTHON_BIN", "python3"))
```

## Arguments

- check:

  Logical. Test which packages can be imported (starts Python once per
  package). Default `FALSE`.

- python:

  Character. Python executable.

## Value

Tibble with `package` (pip name), `module` (import name), `purpose`,
`thoraximagR` (the thoraximagR functions that use it, or
`"reference only"`), `r_alternative` (what does the job in R), `url`
and, with `check = TRUE`, `installed`.

## Details

Python is found through the `PYTHON_BIN` environment variable (default
`python3`), e.g. a virtual environment:
`Sys.setenv(PYTHON_BIN = "~/venvs/chest/bin/python")`. Command-line
tools installed with pip (`TotalSegmentator`, `lungmask`) are found on
the `PATH`.

## See also

[`thx_tools()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)

## Examples

``` r
thx_python()[, c("package", "thoraximagR", "r_alternative")]
#> # A tibble: 8 × 3
#>   package          thoraximagR                                     r_alternative
#>   <chr>            <chr>                                           <chr>        
#> 1 pydicom          "extract_dicom_metadata(engine = \"pydicom\"),… read_dicom_h…
#> 2 TotalSegmentator "check_totalseg(); masks read with read_image(… manual masks…
#> 3 lungmask         "check_lungmask(); masks read with read_image(… manual masks 
#> 4 nibabel          "reference only"                                read_image()…
#> 5 SimpleITK        "reference only"                                none yet     
#> 6 dicom2nifti      "reference only"                                convert_dcm2…
#> 7 nnunetv2         "reference only"                                none (train …
#> 8 monai            "reference only"                                none         
```
