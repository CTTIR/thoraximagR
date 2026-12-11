# Clean a Lesion Mask

Removes small connected parts of each label and, optionally, everything
outside a region mask. Automatic segmentations (e.g. from
TotalSegmentator or a network trained on another data set) often contain
specks of a few voxels, which inflate the lesion count and the number of
components and hardly change the volume. Removing components below a
size is a common post-processing step in lesion segmentation; the
threshold is a choice and should be reported with the results.

## Usage

``` r
clean_lesion_mask(
  mask,
  min_ml = 0.01,
  region_mask = NULL,
  labels = thx_labels("thoraximagR"),
  connectivity = 26L,
  pixdim = NULL
)
```

## Arguments

- mask:

  Label map: `thx_image`, NIfTI path or array.

- min_ml:

  Numeric. Components smaller than this volume (mL) are removed. A
  single number for all labels, or a named vector by label name or
  number (labels not named keep all components). Default 0.01 (10 mm^3).

- region_mask:

  Optional mask on the same grid, e.g. of the lungs or the thoracic
  cavity; voxels outside it are set to 0 first.

- labels:

  Tibble with `label` and `name`, used to match names in `min_ml`.
  Default `thx_labels("thoraximagR")`.

- connectivity:

  Integer. 6, 18 or 26 (default), see
  [`label_components()`](https://cttir.github.io/thoraximagR/reference/label_components.md).

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A `thx_image` with the cleaned label map. Its attribute `removed` is a
tibble with, per label, the number of components and the volume removed.
`volume_clipped_ml` records region-mask clipping; `volume_filtered_ml`
and `components_removed` describe subsequent small-component filtering.
`volume_removed_ml` is their sum, including labels removed entirely by
clipping.

## Examples

``` r
m <- array(0L, c(30, 30, 10))
m[5:15, 5:15, 3:6] <- 3L          # a contusion
m[25, 25, 8] <- 3L                # a speck
m[20:21, 2:3, 2] <- 5L            # a small rib fracture focus
out <- clean_lesion_mask(m, min_ml = c(contusion = 0.05), pixdim = c(1, 1, 1))
attr(out, "removed")
#> # A tibble: 2 × 9
#>   label name         min_ml components_removed volume_before_ml volume_after_ml
#>   <int> <chr>         <dbl>              <int>            <dbl>           <dbl>
#> 1     3 contusion      0.05                  1            0.485           0.484
#> 2     5 rib fracture   0                     0            0.004           0.004
#> # ℹ 3 more variables: volume_clipped_ml <dbl>, volume_filtered_ml <dbl>,
#> #   volume_removed_ml <dbl>
```
