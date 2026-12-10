# Cache Folder of thoraximagR

The folder where
[`download_dataset()`](https://cttir.github.io/thoraximagR/reference/download_dataset.md)
puts downloads by default: `tools::R_user_dir("thoraximagR", "cache")`.

## Usage

``` r
thx_cache_dir()
```

## Value

Character. Path of the folder (it may not exist yet).

## Examples

``` r
thx_cache_dir()
#> [1] "/home/runner/.cache/R/thoraximagR"
```
