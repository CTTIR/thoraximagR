# Aeration Map of a CT Slice

Colours each lung voxel of one slice by its aeration compartment (see
[`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md))
on top of the CT: hyperinflated, normally aerated, poorly aerated and
non-aerated lung. The legend gives each compartment's share of the whole
lung volume.

## Usage

``` r
plot_aeration_map(
  ct,
  lung_mask,
  slice = NULL,
  plane = c("axial", "coronal", "sagittal"),
  bands = c(-Inf, -900, -500, -100, 100),
  alpha = 0.65,
  show_normal = FALSE,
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

- slice:

  Integer. Slice index along the plane's axis of the image in RAS order
  (see
  [`reorient_ras()`](https://cttir.github.io/thoraximagR/reference/reorient_ras.md);
  for RAS files the same as the file's index). Default: the slice with
  the largest lesion area if `mask` is given, else the middle slice.

- plane:

  Character. `"axial"` (default), `"coronal"` or `"sagittal"`. Images in
  any storage orientation are first put in RAS order with
  [`reorient_ras()`](https://cttir.github.io/thoraximagR/reference/reorient_ras.md),
  so the patient's right is always on the left of the picture; letters
  at the edges show the orientation.

- bands:

  Numeric vector of 5 increasing HU limits; the first may be `-Inf`.
  Default `c(-Inf, -900, -500, -100, 100)`.

- alpha:

  Opacity of the colour overlay. Default `0.65`.

- show_normal:

  Logical. Colour normally aerated lung too. Default `FALSE`, so the
  abnormal compartments stand out.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot object.

## Examples

``` r
plot_aeration_map(thx_example("chest_trauma"), thx_example("chest_trauma", "lungs"))
```
