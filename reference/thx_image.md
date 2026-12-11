# Read, Create and Write Images

`thoraximagR` keeps an image as a small list of class `thx_image`: the
voxel array, the voxel size in mm and the 4 x 4 voxel-to-world matrix.
The metric functions accept this object or a plain array with a voxel
size, so images read with any NIfTI reader can be used.

## Usage

``` r
read_image(path, volume = NULL, unknown_units = c("mm", "error"))

as_thx_image(x, pixdim = c(1, 1, 1), affine = NULL)

write_image(img, path)
```

## Arguments

- path:

  Character. Path to a NIfTI file.

- volume:

  Integer or `NULL`. For a 4D file, the volume to read.

- unknown_units:

  Policy for a file with unspecified spatial units: `"mm"` (compatible
  assumption) or `"error"` (strict input validation).

- x:

  A numeric or integer array with 2 or 3 dimensions.

- pixdim:

  Numeric vector of length 3. Voxel size in mm.

- affine:

  4 x 4 numeric matrix mapping 0-based voxel indices to world mm. `NULL`
  (the default) gives a diagonal matrix from `pixdim`.

- img:

  A `thx_image`.

## Value

`read_image()` and `as_thx_image()` return a `thx_image`: a list with
`data` (array), `pixdim` (numeric, length 3), `affine` (4 x 4 matrix)
and `path` (character or `NA`). `write_image()` returns `path`
invisibly.

## Details

- `read_image()` reads a NIfTI file (`.nii` or `.nii.gz`) with 'RNifti'.

- `as_thx_image()` wraps an array.

- `write_image()` writes a `thx_image` to a NIfTI file.

World coordinates follow the NIfTI convention: millimetres in RAS
orientation, so x increases towards the patient's right, y towards
anterior and z towards superior. The array itself may be stored in any
orientation (e.g. LAS); the affine says how. The plots use the affine to
show every image in radiological orientation.

`read_image()` takes the sform when it is set and the qform otherwise
(as nibabel and FSL do), derives the voxel size from that matrix, drops
trailing dimensions of length 1 and pads 2D images to 3D. A true 4D
image (several volumes) is refused unless `volume` picks one. Metre and
micrometre spatial units, including affine translations, are converted
to mm. For legacy files with unspecified units the default assumes mm
and records `spatial_units_source = "unknown_assumed_mm"`; use
`unknown_units = "error"` when that assumption is not justified.

## Examples

``` r
img <- as_thx_image(array(0, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5))
img
#> <thx_image> 10 x 10 x 4 voxels of 0.5 x 0.5 x 5.0 mm; values 0 to 0

f <- tempfile(fileext = ".nii.gz")
write_image(img, f)
read_image(f)$pixdim
#> [1] 0.5 0.5 5.0
unlink(f)
```
