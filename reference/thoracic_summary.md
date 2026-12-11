# One-Scan Thoracic Imaging Summary

Combines quantitative lung CT, labelled injury volumes and an optional
fracture table into one row per scan. Use
[`dplyr::bind_rows()`](https://dplyr.tidyverse.org/reference/bind_rows.html)
on a list of scan summaries for a cohort. Missing inputs remain missing:
an omitted injury mask or fracture table does not mean no injury.

## Usage

``` r
thoracic_summary(
  ct,
  lung_mask,
  injury_mask = NULL,
  fractures = NULL,
  pat_id = "scan",
  pixdim = NULL
)
```

## Arguments

- ct:

  CT image in HU: a `thx_image`, a NIfTI path, or an array (then
  `pixdim` is needed).

- lung_mask:

  Lung mask on the same physical grid (dimensions and voxel-to-world
  matrix) as `ct`; a plain array takes the grid of `ct`. Integer values;
  every non-zero voxel counts as lung. With `by_label = TRUE` each label
  is reported separately.

- injury_mask:

  Optional label map on the CT grid, using
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)
  (PTX 1, pleural fluid 2, contusion 3, laceration 4, fracture site 5,
  pneumomediastinum 6, subcutaneous emphysema 7).

- fractures:

  Optional fracture table for this patient; see
  [`rib_summary()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md).

- pat_id:

  One nonempty scan/patient identifier. Default `"scan"`. If a fracture
  table is supplied, its identifiers must match this value.

- pixdim:

  Numeric vector of length 3 (mm), for a plain array `ct`.

## Value

One-row tibble of labelled volumes in mL, aeration percentages, lung
density in HU, contusion percentage and fracture measures. RibScore is
`NA` if displacement was not recorded. No clinical prognostic score is
inferred from imaging alone.

## Details

A mask describes the labels supplied by the reader or segmenter; the
summary does not detect or diagnose injuries. Segmented pleural fluid is
not necessarily haemothorax. A generic effusion dataset must not be
interpreted using the default injury label scheme.

## Examples

``` r
thoracic_summary(thx_example(), thx_example(what = "lungs"),
                 thx_example(what = "mask"))
#> # A tibble: 1 × 25
#>   pat_id lung_ml measured_lung_ml missing_lung_ml hyperinflated_pct
#>   <chr>    <dbl>            <dbl>           <dbl>             <dbl>
#> 1 scan     3027.            3027.               0              6.62
#> # ℹ 20 more variables: normally_aerated_pct <dbl>, poorly_aerated_pct <dbl>,
#> #   non_aerated_pct <dbl>, outside_aeration_ml <dbl>, gas_ml <dbl>,
#> #   tissue_g <dbl>, mean_lung_hu <dbl>, perc15_lung_hu <dbl>, ptx_ml <dbl>,
#> #   pleural_fluid_ml <dbl>, contusion_ml <dbl>, laceration_ml <dbl>,
#> #   fracture_site_ml <dbl>, pneumomediastinum_ml <dbl>,
#> #   subcutaneous_emphysema_ml <dbl>, contusion_percent <dbl>, ribscore <int>,
#> #   n_fractured_ribs <int>, n_fracture_sites <int>, flail <lgl>
```
