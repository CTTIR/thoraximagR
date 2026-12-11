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

- contusion:

  Contusion mask or label map (for `method = "mask"`) on the grid of
  `ct`.

- method:

  Character. `"mask"` or `"hu"`.

- hu_range:

  Numeric of length 2. HU range for `method = "hu"`. Default
  `c(-500, 100)`.

- label:

  Integer: the contusion label in `contusion`. Needed when `contusion`
  holds more than one non-zero value.

- by_label:

  Logical. Report each lung of `lung_mask` separately (the percent of
  that lung), plus both lungs together. Default `FALSE`.

- labels:

  Tibble with `label` and `name` used to name the lungs with
  `by_label = TRUE`. Default
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)
  scheme `"lungs"` (1 right, 2 left).

- pixdim:

  Numeric vector of length 3 (mm), for a plain array `ct`.

## Value

Tibble with `lung` (`"both"` or the lung name), `method`, `hu_from`,
`hu_to`, `lung_ml`, `contusion_ml`, `percent`, `missing_ml`,
`grade_wagner` and `severe_miller`. `contusion_ml` is the observed
positive volume. If attenuation (HU method) or contusion labels (mask
method) are missing inside the lung, `percent` and grades are `NA`,
rather than treating unknown voxels as uninjured. The grades are defined
for both lungs together.

## Details

- `method = "mask"`: from a contusion mask (manual or automatic), the
  voxels of `label` in `contusion`. A mask with a single non-zero value
  needs no `label`; a label map with several classes (such as
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md),
  where contusion is 3) needs it.

- `method = "hu"`: from attenuation, the voxels inside the lung mask
  whose HU lies in `hu_range` (default -500 to +100 HU, the poorly and
  non-aerated compartments). This is a crude surrogate: it also counts
  atelectasis, aspiration and pre-existing disease, and it depends on
  the lung mask including consolidated lung. There is no published
  standard threshold, so the range must be reported with the result.

The lung mask must include the contused, dense lung; masks from tools
trained on healthy lungs may leave it out. With `method = "mask"`,
contusion voxels outside the lung mask are added to the lung volume. The
lung volume excludes pneumothorax and pleural fluid.

## See also

[`contusion_grade_wagner()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md),
[`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md)

## Examples

``` r
ct <- thx_example("chest_trauma")
lungs <- thx_example("chest_trauma", "lungs")
mask <- thx_example("chest_trauma", "mask")
contusion_percent(ct, lungs, mask, label = 3)
#> # A tibble: 1 × 10
#>   lung  method hu_from hu_to lung_ml contusion_ml percent missing_ml
#>   <chr> <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl>      <dbl>
#> 1 both  mask        NA    NA   3027.         690.    22.8          0
#> # ℹ 2 more variables: grade_wagner <ord>, severe_miller <lgl>
contusion_percent(ct, lungs, mask, label = 3, by_label = TRUE)
#> # A tibble: 3 × 10
#>   lung       method hu_from hu_to lung_ml contusion_ml percent missing_ml
#>   <chr>      <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl>      <dbl>
#> 1 both       mask        NA    NA   3027.         690.    22.8          0
#> 2 right lung mask        NA    NA   1539.           0      0            0
#> 3 left lung  mask        NA    NA   1488.         690.    46.4          0
#> # ℹ 2 more variables: grade_wagner <ord>, severe_miller <lgl>
contusion_percent(ct, lungs, method = "hu")
#> # A tibble: 1 × 10
#>   lung  method hu_from hu_to lung_ml contusion_ml percent missing_ml
#>   <chr> <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl>      <dbl>
#> 1 both  hu        -500   100   3027.         690.    22.8          0
#> # ℹ 2 more variables: grade_wagner <ord>, severe_miller <lgl>
```
