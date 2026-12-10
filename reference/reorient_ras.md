# Reorient an Image to RAS Storage

Permutes and flips the voxel array so that array axis 1 runs towards the
patient's right, axis 2 towards anterior and axis 3 towards superior,
and updates the affine so that every voxel keeps its world position.
Images stored in other orientations (e.g. LAS, as written by FSL) then
display and slice the same way as RAS images. Oblique images are
assigned to the nearest axes; nothing is resampled.

## Usage

``` r
reorient_ras(img, pixdim = NULL)
```

## Arguments

- img:

  A `thx_image`, NIfTI path, or array (with `pixdim`).

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A `thx_image` in RAS storage order.

## Details

The plot functions call this themselves, so slice numbers in plots refer
to the RAS-ordered array.

## Examples

``` r
las <- as_thx_image(array(1:24, c(2, 3, 4)), affine = diag(c(-1, 1, 1, 1)))
ras <- reorient_ras(las)
ras$affine
#>      [,1] [,2] [,3] [,4]
#> [1,]    1    0    0   -1
#> [2,]    0    1    0    0
#> [3,]    0    0    1    0
#> [4,]    0    0    0    1
# the same voxel has the same world position
voxel_to_world(las, c(1, 1, 1))
#>      x y z
#> [1,] 0 0 0
voxel_to_world(ras, c(2, 1, 1))
#>      x y z
#> [1,] 0 0 0
```
