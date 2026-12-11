# Area of a Two-Dimensional Mask

Counts foreground pixels in a radiograph or single-slice label map.
Unlike CT volumetry, this does not invent a slice thickness. Physical
area is returned only with an explicitly supplied pixel calibration.
Projected mask area is not pneumothorax volume or the Collins estimate.

## Usage

``` r
mask_area(mask, label = NULL, pixel_spacing = NULL)
```

## Arguments

- mask:

  Numeric/logical matrix, single-slice `thx_image`, or NIfTI path.

- label:

  Positive integer label, or `NULL` for all nonzero pixels.

- pixel_spacing:

  Optional two positive pixel spacings in mm. If omitted, `area_mm2` is
  `NA`; the pixel count and image fraction remain available even for
  uncalibrated radiographs.

## Value

One-row tibble: `n_pixels`, `image_pixels`, `missing_pixels`,
`image_fraction` (foreground / all image pixels), `area_mm2`.

## Examples

``` r
mask_area(matrix(c(0, 1, 1, 0), 2), pixel_spacing = c(0.2, 0.2))
#> # A tibble: 1 × 5
#>   n_pixels image_pixels missing_pixels image_fraction area_mm2
#>      <int>        <int>          <int>          <dbl>    <dbl>
#> 1        2            4              0            0.5     0.08
```
