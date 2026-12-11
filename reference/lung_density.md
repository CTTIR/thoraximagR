# Lung Attenuation Summary

Descriptive lung density measures on the original CT grid. These are
measurements, not diagnoses of emphysema or contusion. Missing CT values
are counted explicitly. With a five-lobe mask, use `by_label = TRUE` and
`labels = thx_labels("lobes")` for one row per lobe.

## Usage

``` r
lung_density(
  ct,
  lung_mask,
  by_label = FALSE,
  labels = thx_labels("lungs"),
  pixdim = NULL
)
```

## Arguments

- ct:

  CT image in HU: a `thx_image`, a NIfTI path, or an array (then
  `pixdim` is needed).

- lung_mask:

  Lung mask on the same physical grid (dimensions and voxel-to-world
  matrix) as `ct`; a plain array takes the grid of `ct`. Integer values;
  every non-zero voxel counts as lung. With `by_label = TRUE` each label
  is reported separately.

- by_label:

  Logical. Report each label of `lung_mask` separately. Default `FALSE`.

- labels:

  Tibble with `label` and `name` used to name the lungs with
  `by_label = TRUE`. Default
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)
  scheme `"lungs"` (1 right, 2 left).

- pixdim:

  Numeric vector of length 3 (mm), for a plain array `ct`.

## Value

Tibble with `label`, `lung`, `lung_ml`, `measured_ml`, `missing_ml`,
`mean_hu`, `sd_hu`, `median_hu` and `perc15_hu`. Quantiles use R's
type-7 definition. All density summaries are `NA` when no finite
attenuation is available.

## Examples

``` r
lung_density(thx_example(), thx_example(what = "lungs"), by_label = TRUE)
#> # A tibble: 2 × 9
#>   label lung    lung_ml measured_ml missing_ml mean_hu sd_hu median_hu perc15_hu
#>   <int> <chr>     <dbl>       <dbl>      <dbl>   <dbl> <dbl>     <dbl>     <dbl>
#> 1     1 right …   1539.       1539.          0   -850.  36.8      -850      -888
#> 2     2 left l…   1488.       1488.          0   -590. 289.       -794      -872
```
