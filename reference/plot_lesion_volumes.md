# Plot Lesion Volumes

Bar chart of lesion volumes per class, from
[`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md),
with one panel per patient and session when the table has those columns.

## Usage

``` r
plot_lesion_volumes(volumes, drop_empty = TRUE)
```

## Arguments

- volumes:

  Data frame with columns `name` and `volume_ml`, and optionally
  `pat_id` and `session`.

- drop_empty:

  Logical. Leave out classes with volume 0. Default `TRUE`.

## Value

A ggplot object.

## Examples

``` r
vols <- lesion_volumes(thx_example("chest_trauma", "mask"))
plot_lesion_volumes(vols)
```
