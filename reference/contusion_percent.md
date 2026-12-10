# Pulmonary Contusion Volume in Percent of Lung Volume

The measure behind the CT contusion grades of Wagner et al. (1988) and
Miller et al. (2001): contusion volume divided by total lung volume. Two
ways are offered, and the result records which one was used:

## Usage

``` r
contusion_percent(
  ct,
  lung_mask,
  contusion = NULL,
  method = c("mask", "hu"),
  hu_range = c(-500, 100),
  label = NULL,
  pixdim = NULL
)
```

## Arguments

- ct:

  CT image in HU: a `thx_image`, a NIfTI path, or an array (then
  `pixdim` is needed).

- lung_mask:

  Lung mask on the same grid; every non-zero voxel counts as lung. With
  `by_label = TRUE` each label is reported separately (e.g. 1 = right, 2
  = left lung).

- contusion:

  Contusion mask (for `method = "mask"`): every non-zero voxel counts,
  or only `label` if given.

- method:

  Character. `"mask"` or `"hu"`.

- hu_range:

  Numeric of length 2. HU range for `method = "hu"`. Default
  `c(-500, 100)`.

- label:

  Optional integer: the contusion label in `contusion`, e.g. 3 for
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md).

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with `method`, `hu_from`, `hu_to`, `lung_ml`, `contusion_ml`,
`percent`, `grade_wagner` and `severe_miller`.

## Details

- `method = "mask"`: from a contusion mask (manual or automatic), the
  voxels of `contusion` inside the lung mask.

- `method = "hu"`: from attenuation, the voxels inside the lung mask
  whose HU lies in `hu_range` (default -500 to +100 HU, the poorly and
  non-aerated compartments). This is a crude surrogate: it also counts
  atelectasis, aspiration and pre-existing disease, and it depends on
  the lung mask including consolidated lung. There is no published
  standard threshold, so the range must be reported with the result.

The lung mask must include the contused, dense lung; masks from tools
trained on healthy lungs may leave it out. The lung volume excludes
pneumothorax and pleural fluid.

## See also

[`contusion_grade_wagner()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md),
[`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md)

## Examples

``` r
ct <- thx_example("chest_trauma")
lungs <- thx_example("chest_trauma", "lungs")
mask <- thx_example("chest_trauma", "mask")
contusion_percent(ct, lungs, mask, method = "mask", label = 3)
#> # A tibble: 1 × 8
#>   method hu_from hu_to lung_ml contusion_ml percent grade_wagner severe_miller
#>   <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl> <ord>        <lgl>        
#> 1 mask        NA    NA   3027.         690.    22.8 II           TRUE         
contusion_percent(ct, lungs, method = "hu")
#> # A tibble: 1 × 8
#>   method hu_from hu_to lung_ml contusion_ml percent grade_wagner severe_miller
#>   <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl> <ord>        <lgl>        
#> 1 hu        -500   100   3027.         690.    22.8 II           TRUE         
```
