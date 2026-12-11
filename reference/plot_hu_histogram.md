# Attenuation Histogram of the Lungs

Distribution of CT attenuation inside the lung mask, per lung or for
both, with the aeration compartments of
[`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md)
shaded behind it. A normal lung peaks near -850 HU; contusion,
atelectasis and haemorrhage add a tail towards 0 HU.

## Usage

``` r
plot_hu_histogram(
  ct,
  lung_mask,
  by_label = FALSE,
  labels = thx_labels("lungs"),
  bands = c(-Inf, -900, -500, -100, 100),
  binwidth = 10,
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

- bands:

  Numeric vector of 5 increasing HU limits; the first may be `-Inf`.
  Default `c(-Inf, -900, -500, -100, 100)`.

- binwidth:

  Bin width in HU. Default `10`.

- pixdim:

  Numeric vector of length 3 (mm), for a plain array `ct`.

## Value

A ggplot object.

## Examples

``` r
plot_hu_histogram(thx_example("chest_trauma"), thx_example("chest_trauma", "lungs"),
                  by_label = TRUE)
```
