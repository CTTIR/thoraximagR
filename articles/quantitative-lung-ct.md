# Quantitative lung CT: from a scan to a cohort

The Zenodo DOI `10.5281/zenodo.25522742` is reserved for `thoraximagR`
and will resolve after publication.

Quantitative CT measurements depend on the mask, the image grid and the
denominator used for analysis. This example uses the **synthetic trauma
phantom**: its injury labels are known, and its results are reproducible
without a model or a network connection. For real scans, inspect the
segmentation before calculating measurements.

``` r

ct <- thx_example("chest_trauma")
lungs <- thx_example("chest_trauma", "lungs")
injuries <- thx_example("chest_trauma", "mask")
```

## Describe the distribution, not just its mean

The injured left lung has a broad distribution of attenuation. A density
histogram and an aeration map expose this information more clearly than
a single contusion percentage.

``` r

plot_hu_histogram(ct, lungs, by_label = TRUE)
```

![Lung attenuation histograms of the synthetic right and left lungs,
with aeration
bands.](quantitative-lung-ct_files/figure-html/histogram-1.png)

``` r

plot_aeration_map(ct, lungs)
```

![Axial synthetic CT with hyperinflated, poorly aerated and non-aerated
voxels overlaid.](quantitative-lung-ct_files/figure-html/aeration-1.png)

``` r

lung_density(ct, lungs, by_label = TRUE)
#> # A tibble: 2 × 9
#>   label lung    lung_ml measured_ml missing_ml mean_hu sd_hu median_hu perc15_hu
#>   <int> <chr>     <dbl>       <dbl>      <dbl>   <dbl> <dbl>     <dbl>     <dbl>
#> 1     1 right …   1539.       1539.          0   -850.  36.8      -850      -888
#> 2     2 left l…   1488.       1488.          0   -590. 289.       -794      -872
```

`perc15_hu` is the 15th percentile of attenuation. It is descriptive,
not a diagnosis. Inspiratory effort, contrast, reconstruction and
acquisition parameters can all affect comparisons between scans.

## Keep the denominator visible

``` r

aeration <- lung_aeration(ct, lungs, by_label = TRUE)
knitr::kable(aeration[, c("lung", "compartment", "volume_ml", "percent")], digits = 1)
```

| lung       | compartment      | volume_ml | percent |
|:-----------|:-----------------|----------:|--------:|
| right lung | hyperinflated    |     127.5 |     8.3 |
| right lung | normally aerated |    1411.9 |    91.7 |
| right lung | poorly aerated   |       0.0 |     0.0 |
| right lung | non-aerated      |       0.0 |     0.0 |
| left lung  | hyperinflated    |      72.8 |     4.9 |
| left lung  | normally aerated |     725.0 |    48.7 |
| left lung  | poorly aerated   |     662.4 |    44.5 |
| left lung  | non-aerated      |      27.5 |     1.9 |

The four compartment volumes plus `outside_ml` and `missing_ml` equal
the labelled lung volume. Non-finite CT values remain in the geometric
denominator and are reported as missing. Gas volume and tissue mass are
calculated only from measured voxels. A finite custom lower HU boundary
excludes lower values into `outside_ml`.

For lobe segmentations, supply the matching label dictionary:

``` r

lobes <- lung_label_map("segmentation-directory", scheme = "lobes")
lung_aeration(ct, lobes, by_label = TRUE, labels = thx_labels("lobes"))
lung_density(ct, lobes, by_label = TRUE, labels = thx_labels("lobes"))
```

## A contusion mask and a dense-lung surrogate answer different questions

``` r

contusion_percent(ct, lungs, injuries, label = 3, by_label = TRUE)
#> # A tibble: 3 × 10
#>   lung       method hu_from hu_to lung_ml contusion_ml percent missing_ml
#>   <chr>      <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl>      <dbl>
#> 1 both       mask        NA    NA   3027.         690.    22.8          0
#> 2 right lung mask        NA    NA   1539.           0      0            0
#> 3 left lung  mask        NA    NA   1488.         690.    46.4          0
#> # ℹ 2 more variables: grade_wagner <ord>, severe_miller <lgl>
contusion_percent(ct, lungs, method = "hu")
#> # A tibble: 1 × 10
#>   lung  method hu_from hu_to lung_ml contusion_ml percent missing_ml
#>   <chr> <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl>      <dbl>
#> 1 both  hu        -500   100   3027.         690.    22.8          0
#> # ℹ 2 more variables: grade_wagner <ord>, severe_miller <lgl>
```

The HU surrogate also includes atelectasis, aspiration and pre-existing
opacity. It cannot identify the cause of dense lung. A label map needs
an explicit contusion label; counting every injury as contusion would
include pleural air and fluid in the numerator.

## One row per scan

``` r

report <- thoracic_summary(ct, lungs, injuries, pat_id = "example")
knitr::kable(t(report[, c("lung_ml", "normally_aerated_pct", "ptx_ml",
                          "pleural_fluid_ml", "contusion_percent")]), digits = 1,
              col.names = "Synthetic example")
```

|                      | Synthetic example |
|:---------------------|------------------:|
| lung_ml              |            3027.2 |
| normally_aerated_pct |              70.6 |
| ptx_ml               |             464.3 |
| pleural_fluid_ml     |             525.4 |
| contusion_percent    |              22.8 |

An omitted fracture table produces missing fracture measures, not zero.
An explicitly supplied empty table records an observed absence of
fractures. Combine the one-row summaries using
[`dplyr::bind_rows()`](https://dplyr.tidyverse.org/reference/bind_rows.html).
Retain the patient/scan IDs, acquisition protocol, segmentation method
and software version with the summaries.

## Two-dimensional radiographs

[`mask_area()`](https://cttir.github.io/thoraximagR/reference/mask_area.md)
counts pixels without inventing CT volume or a slice thickness. Provide
`pixel_spacing` only when a reliable calibration exists. The fraction of
the **whole image** occupied by a mask is not the fraction of the
hemithorax occupied by pleural air.

``` r

mask_area(matrix(c(0, 0, 1, 1, 1, 0), nrow = 2))
#> # A tibble: 1 × 5
#>   n_pixels image_pixels missing_pixels image_fraction area_mm2
#>      <int>        <int>          <int>          <dbl>    <dbl>
#> 1        3            6              0            0.5       NA
```

The website’s open-data validation article documents exhaustive software
checks on CT and radiograph datasets, and separates those checks from
clinical or model-performance validation.
