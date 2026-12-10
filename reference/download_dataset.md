# Download an Open Dataset

Downloads a dataset of
[`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md)
that can be fetched without registration, into a cache folder. For
datasets that need registration, an agreement or an application, it
prints how to get access and returns `NA`: `thoraximagR` never downloads
data on the user's behalf that requires accepting terms.

## Usage

``` r
download_dataset(id, dest = thx_cache_dir(), overwrite = FALSE)
```

## Arguments

- id:

  Character. Dataset `id` from
  [`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md).

- dest:

  Character. Folder to download into. Default
  [`thx_cache_dir()`](https://cttir.github.io/thoraximagR/reference/thx_cache_dir.md).

- overwrite:

  Logical. Download again if the file exists. Default `FALSE`.

## Value

The path of the downloaded file, or `NA` (invisibly) when the dataset
cannot be downloaded directly.

## Details

Imaging Data Commons collections are many DICOM series;
`download_dataset()` prints the command to fetch a selection with the
`idc-index` Python package instead of downloading them itself.

Downloads can be large (see `download_size_mb`); for patient data, store
them where your institution's data protection rules allow.

## Examples

``` r
# Datasets with an application process only print how to get access:
download_dataset("vindr-cxr")
#> ℹ VinDr-CXR cannot be downloaded directly.
#>   Access: credentialed access (PhysioNet).
#>   Licence: PhysioNet Credentialed Health Data License 1.5.0.
#>   See <https://physionet.org/content/vindr-cxr/>.

if (FALSE) { # \dontrun{
# About 1 GB: chest X-rays with pneumothorax masks (CC BY 4.0)
download_dataset("ptx-498")
} # }
```
