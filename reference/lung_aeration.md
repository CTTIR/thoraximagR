# Lung Aeration Compartments on CT

Splits the voxels inside a lung mask into the four aeration compartments
of quantitative lung CT by their attenuation and reports the volume and
share of each, plus the lung's total volume, gas volume and tissue mass.
The default bands are the conventional ones of quantitative lung CT
(Gattinoni et al. 2001): hyperinflated -1000 to -900 HU, normally
aerated -900 to -500 HU, poorly aerated -500 to -100 HU, non-aerated
-100 to +100 HU. Poorly and non-aerated lung after blunt chest trauma is
the CT substrate of pulmonary contusion, together with atelectasis and
aspiration, which attenuation alone cannot tell apart.

## Usage

``` r
lung_aeration(
  ct,
  lung_mask,
  bands = c(-1000, -900, -500, -100, 100),
  by_label = FALSE,
  pixdim = NULL
)
```

## Arguments

- ct:

  CT image in HU: a `thx_image`, a NIfTI path, or an array (then
  `pixdim` is needed).

- lung_mask:

  Lung mask on the same grid; every non-zero voxel counts as lung. With
  `by_label = TRUE` each label is reported separately (e.g. 1 = right, 2
  = left lung).

- bands:

  Numeric vector of 5 increasing HU limits. Default
  `c(-1000, -900, -500, -100, 100)`.

- by_label:

  Logical. Report each label of `lung_mask` separately. Default `FALSE`.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per compartment (and label): `label`, `compartment`,
`hu_from`, `hu_to`, `volume_ml`, `percent` (of the lung volume), plus
the attributes `lung_ml`, `gas_ml` and `tissue_g`. Voxels outside all
bands (below -1000 or above +100 HU) are counted in the lung volume but
in no compartment.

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
#> # A tibble: 4 × 9
#>   label compartment      hu_from hu_to volume_ml percent lung_ml gas_ml tissue_g
#>   <int> <chr>              <dbl> <dbl>     <dbl>   <dbl>   <dbl>  <dbl>    <dbl>
#> 1     1 hyperinflated      -1000  -900   200.    6.61e+0   3027.  2158.     869.
#> 2     1 normally aerated    -900  -500  2136.    7.06e+1   3027.  2158.     869.
#> 3     1 poorly aerated      -500  -100   690.    2.28e+1   3027.  2158.     869.
#> 4     1 non-aerated         -100   100     0.054 1.78e-3   3027.  2158.     869.
```
