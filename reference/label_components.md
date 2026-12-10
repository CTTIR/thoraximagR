# Label Connected Components

Finds the separate objects (connected components) of a binary 3D mask,
e.g. to count fracture sites or separate air collections.

## Usage

``` r
label_components(x, connectivity = 26L)
```

## Arguments

- x:

  Logical or numeric array (non-zero = foreground), 2D or 3D.

- connectivity:

  Integer. Voxels touching by a face (6), a face or an edge (18), or a
  face, edge or corner (26, the default).

## Value

Integer array of the same dimensions: 0 for background, 1, 2, ... for
the components, numbered by their first voxel in array order.

## Examples

``` r
x <- array(FALSE, c(5, 5, 1))
x[1:2, 1:2, 1] <- TRUE
x[4:5, 4:5, 1] <- TRUE
label_components(x)[, , 1]
#>      [,1] [,2] [,3] [,4] [,5]
#> [1,]    1    1    0    0    0
#> [2,]    1    1    0    0    0
#> [3,]    0    0    0    0    0
#> [4,]    0    0    0    2    2
#> [5,]    0    0    0    2    2
max(label_components(x))
#> [1] 2
```
