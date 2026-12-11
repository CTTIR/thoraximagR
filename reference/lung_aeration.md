# Lung Aeration Compartments on CT

Splits the voxels inside a lung mask into the four aeration compartments
of quantitative lung CT by their attenuation and reports the volume and
share of each, with the lung's total volume, gas volume and tissue mass.
The default bands are the conventional ones of quantitative lung CT
(Gattinoni et al. 2001): hyperinflated up to -900 HU, normally aerated
-900 to -500 HU, poorly aerated -500 to -100 HU, non-aerated -100 to
+100 HU. Voxels below -1000 HU (air and noise; CT air reads down to
about -1024 HU) count as hyperinflated. Poorly and non-aerated lung
after blunt chest trauma is the CT substrate of pulmonary contusion,
together with atelectasis and aspiration, which attenuation alone cannot
tell apart.

## Usage

``` r
lung_aeration(
  ct,
  lung_mask,
  bands = c(-Inf, -900, -500, -100, 100),
  by_label = FALSE,
  labels = thx_labels("lungs"),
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

- bands:

  Numeric vector of 5 increasing HU limits; the first may be `-Inf`.
  Default `c(-Inf, -900, -500, -100, 100)`.

- by_label:

  Logical. Report each label of `lung_mask` separately. Default `FALSE`.

- labels:

  Tibble with `label` and `name` used to name the lungs with
  `by_label = TRUE`. Default
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)
  scheme `"lungs"` (1 right, 2 left).

- pixdim:

  Numeric vector of length 3 (mm), for a plain array `ct`.

## Value

Tibble with one row per compartment (and lung): `label` (`NA` for both
lungs together), `lung` (`"both"` or the label name), `compartment`,
`hu_from`, `hu_to`, `volume_ml`, `percent` (of the lung volume), and the
per-lung totals `lung_ml`, `gas_ml`, `tissue_g` and `outside_ml` (finite
voxels outside the requested bands), `measured_ml` (finite CT values)
and `missing_ml` (non-finite CT values). The denominator `lung_ml`
includes every labelled voxel, including missing attenuation.
Compartments, outside and missing volumes sum to lung volume.

## Details

Gas volume and tissue mass use the usual approximation that a voxel of
attenuation HU holds a gas fraction of -HU/1000 (clipped to 0-1) and
tissue of density 1 g/mL.

## References

Gattinoni L, Caironi P, Pelosi P, Goodman LR (2001). What has computed
tomography taught us about the acute respiratory distress syndrome?
*American Journal of Respiratory and Critical Care Medicine*
164(9):1701-1711.
[doi:10.1164/ajrccm.164.9.2103121](https://doi.org/10.1164/ajrccm.164.9.2103121)

## Examples

``` r
ct <- thx_example("chest_trauma")
lungs <- thx_example("chest_trauma", "lungs")
lung_aeration(ct, lungs)
#> # A tibble: 4 × 13
#>   label lung  compartment      hu_from hu_to volume_ml percent lung_ml gas_ml
#>   <int> <chr> <chr>              <dbl> <dbl>     <dbl>   <dbl>   <dbl>  <dbl>
#> 1    NA both  hyperinflated       -Inf  -900     200.    6.62    3027.  2185.
#> 2    NA both  normally aerated    -900  -500    2137.   70.6     3027.  2185.
#> 3    NA both  poorly aerated      -500  -100     662.   21.9     3027.  2185.
#> 4    NA both  non-aerated         -100   100      27.5   0.910   3027.  2185.
#> # ℹ 4 more variables: tissue_g <dbl>, outside_ml <dbl>, measured_ml <dbl>,
#> #   missing_ml <dbl>
lung_aeration(ct, lungs, by_label = TRUE)
#> # A tibble: 8 × 13
#>   label lung       compartment    hu_from hu_to volume_ml percent lung_ml gas_ml
#>   <int> <chr>      <chr>            <dbl> <dbl>     <dbl>   <dbl>   <dbl>  <dbl>
#> 1     1 right lung hyperinflated     -Inf  -900     128.     8.29   1539.  1308.
#> 2     1 right lung normally aera…    -900  -500    1412.    91.7    1539.  1308.
#> 3     1 right lung poorly aerated    -500  -100       0      0      1539.  1308.
#> 4     1 right lung non-aerated       -100   100       0      0      1539.  1308.
#> 5     2 left lung  hyperinflated     -Inf  -900      72.8    4.90   1488.   877.
#> 6     2 left lung  normally aera…    -900  -500     725.    48.7    1488.   877.
#> 7     2 left lung  poorly aerated    -500  -100     662.    44.5    1488.   877.
#> 8     2 left lung  non-aerated       -100   100      27.5    1.85   1488.   877.
#> # ℹ 4 more variables: tissue_g <dbl>, outside_ml <dbl>, measured_ml <dbl>,
#> #   missing_ml <dbl>
```
