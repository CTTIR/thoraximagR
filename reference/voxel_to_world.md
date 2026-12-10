# Convert Between Voxel and World Coordinates

Voxel indices are 1-based (R array indices); world coordinates are in mm
(RAS), from the image's voxel-to-world matrix.

## Usage

``` r
voxel_to_world(img, ijk)

world_to_voxel(img, xyz)
```

## Arguments

- img:

  A `thx_image` (see
  [`as_thx_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md)).

- ijk, xyz:

  Numeric vector of length 3 or a matrix with 3 columns.

## Value

A matrix with 3 columns (`x`, `y`, `z` or `i`, `j`, `k`) and one row per
point. `world_to_voxel()` returns fractional indices; round them to
index the array.

## Examples

``` r
img <- as_thx_image(array(0, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5))
voxel_to_world(img, c(1, 1, 1))
#>      x y z
#> [1,] 0 0 0
voxel_to_world(img, c(3, 1, 2))
#>      x y z
#> [1,] 1 0 5
world_to_voxel(img, c(1, 0, 5))
#>      i j k
#> [1,] 3 1 2
```
