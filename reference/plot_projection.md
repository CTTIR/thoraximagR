# Projection Images: MinIP, MIP and Mean

Projects a CT through a slab or the whole volume. Minimum intensity
projection (MinIP) in the lung window shows air: pneumothorax,
pneumomediastinum, emphysema and the airways. Maximum intensity
projection (MIP) in the bone window shows the ribs, sternum and spine,
the usual overview of rib fractures. The mean gives a radiograph-like
view.

## Usage

``` r
plot_projection(
  img,
  type = c("mip", "minip", "mean"),
  plane = c("coronal", "axial", "sagittal"),
  window = c("bone", "lung", "mediastinum", "none"),
  region = NULL,
  slab_mm = NULL,
  centre = NULL,
  pixdim = NULL
)
```

## Arguments

- img:

  The image: a `thx_image`, a NIfTI path, or an array (then `pixdim` is
  needed).

- type:

  Character. `"minip"`, `"mip"` (default) or `"mean"`.

- plane:

  Character. `"coronal"` (default), `"axial"` or `"sagittal"`.

- window:

  Character. CT window: `"lung"`, `"mediastinum"`, `"bone"`, or `"none"`
  for the full intensity range.

- region:

  Optional mask on the grid of `img`; only voxels inside (non-zero) are
  projected.

- slab_mm:

  Optional slab thickness in mm, centred on `centre`; `NULL` (default)
  projects the whole volume.

- centre:

  Slice index at the centre of the slab. Default: the middle.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot object.

## Details

Outside a `region` mask voxels are ignored, so a MinIP of the chest is
not dominated by the air around the patient: pass the lung mask (or a
thoracic cavity mask) for MinIP.

## Examples

``` r
ct <- thx_example("chest_trauma")
plot_projection(ct, "mip", window = "bone")

plot_projection(ct, "minip", region = thx_example("chest_trauma", "lungs"))
```
