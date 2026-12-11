# Build a Lung or Lobe Label Map from TotalSegmentator Masks

Combines the five lobe masks written by
[`totalseg_chest()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md)
into one label map in the `"lungs"` scheme (1 right, 2 left lung) or the
`"lobes"` scheme (1-5, see
[`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)),
ready for
[`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md)
and
[`contusion_percent()`](https://cttir.github.io/thoraximagR/reference/contusion_percent.md).

## Usage

``` r
lung_label_map(x, scheme = c("lungs", "lobes"), output = NULL)
```

## Arguments

- x:

  Folder with the TotalSegmentator output (the result of
  [`totalseg_chest()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md)).

- scheme:

  Character. `"lungs"` (default) or `"lobes"`.

- output:

  Character. Optional path to write the map as NIfTI.

## Value

A `thx_image` label map (invisibly if written to `output`).

## Examples

``` r
# Five lobe masks on a 4 x 1 x 1 grid
dir <- tempfile()
dir.create(dir)
lobes <- c("lung_upper_lobe_right", "lung_middle_lobe_right",
           "lung_lower_lobe_right", "lung_upper_lobe_left",
           "lung_lower_lobe_left")
for (i in seq_along(lobes)) {
  a <- array(0L, c(5, 1, 1))
  a[i] <- 1L
  write_image(as_thx_image(a), file.path(dir, paste0(lobes[i], ".nii.gz")))
}
lung_label_map(dir)$data[, 1, 1]
#> [1] 1 1 1 2 2
lung_label_map(dir, scheme = "lobes")$data[, 1, 1]
#> [1] 1 2 3 4 5
```
