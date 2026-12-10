# Plot an Image Slice with an Optional Lesion Mask

Draws one slice of a CT or MRI with ggplot2, optionally with a lesion
label map on top. CT is shown in a standard window: `"lung"` (width
1500, level -600 HU), `"mediastinum"` (width 350, level 40 HU) or
`"bone"` (width 2800, level 600 HU). Images are shown in radiological
convention: the patient's right on the left of the picture, anterior at
the top (axial) and superior at the top (coronal, sagittal).

## Usage

``` r
plot_slice(
  img,
  mask = NULL,
  slice = NULL,
  plane = c("axial", "coronal", "sagittal"),
  window = c("lung", "mediastinum", "bone", "none"),
  labels = thx_labels("thoraximagR"),
  alpha = 0.5,
  pixdim = NULL
)
```

## Arguments

- img:

  The image: a `thx_image`, a NIfTI path, or an array (then `pixdim` is
  needed).

- mask:

  Optional label map of the same size (same forms as `img`).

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

- window:

  Character. CT window: `"lung"`, `"mediastinum"`, `"bone"`, or `"none"`
  for the full intensity range (e.g. MRI).

- labels:

  Tibble with `label` and `name` for the mask legend. Default
  `thx_labels("thoraximagR")`.

- alpha:

  Numeric. Opacity of the mask. Default 0.5.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot object.

## Examples

``` r
ct <- thx_example("chest_trauma")
mask <- thx_example("chest_trauma", "mask")
plot_slice(ct)

plot_slice(ct, mask, window = "lung")
```
