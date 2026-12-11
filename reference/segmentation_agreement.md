# Agreement Between Two Segmentations

Compares two lesion masks on the same grid, e.g. a tool's segmentation
against a reader's, or two readers. Following Metrics Reloaded
(Maier-Hein et al. 2024), an overlap measure is paired with boundary
measures and with the volume difference, because Dice alone hides both
boundary errors and small missed lesions:

## Usage

``` r
segmentation_agreement(
  a,
  b,
  label = NULL,
  tolerance_mm = 2,
  max_points = 20000L,
  pixdim = NULL
)
```

## Arguments

- a, b:

  Masks (label maps) on the same grid: `thx_image`, NIfTI path or array.
  `a` is the reference.

- label:

  Integer or `NULL`. Compare this label only; `NULL` (default) compares
  all non-zero voxels.

- tolerance_mm:

  Numeric. Tolerance for `nsd`, in mm. Default 2.

- max_points:

  Integer. Largest number of surface points per mask used for the
  distances. Default 20000; `Inf` disables subsampling.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A one-row tibble with the columns described above, plus
`surface_method`, `surface_approximate`, `surface_points_a/b` (used) and
`surface_total_a/b` (available before subsampling). Empty-mask
conventions apply to boundary metrics even when both masks are empty.

## Details

- `dice` and `jaccard`: overlap of the two masks.

- `volume_a_ml`, `volume_b_ml`, `volume_diff_ml` (`b - a`) and
  `volume_diff_pct` (relative to `a`).

- `hd95_mm`: type-7 95th percentile of the pooled directed surface
  distances, and `hd_mm`, the maximum (Hausdorff distance).

- `assd_mm`: average symmetric surface distance.

- `nsd`: normalised surface Dice, the share of surface points of either
  mask that lie within `tolerance_mm` of the other mask's surface.

Distances are measured in mm between the centres of surface voxels
(voxels of the mask with a 6-neighbour outside it), in world space, so
anisotropic, oblique and sheared voxels are handled. Every surface voxel
has equal weight: these are voxel-centre metrics, not area-weighted
surfel metrics. Distances use exact Euclidean nearest neighbours. With
more than `max_points` surface voxels, an evenly spaced subset is used
for each surface. The result then sets `surface_approximate = TRUE`; no
accuracy bound is implied. Use `max_points = Inf` for all points. When
one mask is empty, the boundary measures are `NA` and Dice is 0 (1 when
both are empty).

## References

Maier-Hein L, Reinke A, Godau P, et al. (2024). Metrics Reloaded:
recommendations for image analysis validation. *Nature Methods*
21(2):195–212.
[doi:10.1038/s41592-023-02151-z](https://doi.org/10.1038/s41592-023-02151-z)

## Examples

``` r
a <- array(0L, c(30, 30, 10))
a[10:20, 10:20, 3:7] <- 1L
b <- a
b[21:22, 10:20, 3:7] <- 1L        # the second reader drew 2 mm wider
segmentation_agreement(a, b, pixdim = c(1, 1, 1))
#> # A tibble: 1 × 17
#>    dice jaccard volume_a_ml volume_b_ml volume_diff_ml volume_diff_pct hd95_mm
#>   <dbl>   <dbl>       <dbl>       <dbl>          <dbl>           <dbl>   <dbl>
#> 1 0.917   0.846       0.605       0.715           0.11            18.2       2
#> # ℹ 10 more variables: hd_mm <dbl>, assd_mm <dbl>, nsd <dbl>,
#> #   tolerance_mm <dbl>, surface_method <chr>, surface_approximate <lgl>,
#> #   surface_points_a <int>, surface_points_b <int>, surface_total_a <int>,
#> #   surface_total_b <int>
```
