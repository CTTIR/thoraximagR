# Check Whether the External Tools Are Installed

Each `check_*()` function looks for one tool and reports whether it is
available, its version and its path. `thx_tools()` checks all of them at
once. None of the tools is needed for the scores, formulas, metrics, QC
and plotting functions, which all run in R.

## Usage

``` r
check_totalseg(verbose = TRUE)

check_lungmask(verbose = TRUE)

check_dcm2niix(verbose = TRUE)

check_pydicom(python = Sys.getenv("PYTHON_BIN", "python3"), verbose = TRUE)

thx_tools(verbose = TRUE)
```

## Arguments

- verbose:

  Logical. Print a status message. Default `TRUE`.

- python:

  Character. Python executable. Default: the `PYTHON_BIN` environment
  variable or `"python3"`.

## Value

Named list with `available` (logical), `version` (character or `NA`) and
`path` (character or `NA`). `check_totalseg()` also has `licence_set`
(logical; whether a TotalSegmentator licence number is configured,
needed only for its licensed tasks). `thx_tools()` returns a tibble with
one row per tool.

## Details

|  |  |  |
|----|----|----|
| Function | Tool | Used for |
| `check_totalseg()` | `TotalSegmentator` (Wasserthal et al. 2023) | lungs and lobes, ribs, sternum, pleural effusion |
| `check_lungmask()` | `lungmask` (Hofmanninger et al. 2020) | left and right lung, lobes |
| `check_dcm2niix()` | `dcm2niix` | [`convert_dcm2niix()`](https://cttir.github.io/thoraximagR/reference/convert_dcm2niix.md) |
| `check_pydicom()` | Python 3 with 'pydicom' | optional engine of [`extract_dicom_metadata()`](https://cttir.github.io/thoraximagR/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/thoraximagR/reference/anonymize_dicom.md) |

## Examples

``` r
# Reports availability; returns `available = FALSE` when not installed.
check_totalseg(verbose = FALSE)$available
#> [1] FALSE
thx_tools(verbose = FALSE)
#> # A tibble: 4 × 5
#>   tool             available version path  used_for                             
#>   <chr>            <lgl>     <chr>   <chr> <chr>                                
#> 1 TotalSegmentator FALSE     NA      NA    Lungs, lobes, ribs, sternum, pleural…
#> 2 lungmask         FALSE     NA      NA    Left and right lung, lobes (CT)      
#> 3 dcm2niix         FALSE     NA      NA    DICOM to NIfTI (convert_dcm2niix)    
#> 4 pydicom          FALSE     NA      NA    DICOM metadata and anonymisation (op…
```
