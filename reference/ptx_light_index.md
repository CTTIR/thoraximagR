# Pleural Space: Size Rules and Volume Formulas

Bedside estimates of pneumothorax size and pleural fluid volume, for
comparison with the volume measured from a mask
([`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md)):

## Usage

``` r
ptx_light_index(lung_diameter, hemithorax_diameter)

ptx_size_bts(rim_cm)

ptx_size_accp(apex_cm)

htx_volume_mergo(depth_cm, length_cm)
```

## Arguments

- lung_diameter, hemithorax_diameter:

  Numeric. Diameters (any unit, the same for both) for the Light index.

- rim_cm:

  Numeric. Rim at the hilum level in cm.

- apex_cm:

  Numeric. Apex-to-cupola distance in cm.

- depth_cm, length_cm:

  Numeric. Greatest depth and length of the pleural collection in cm.

## Value

`ptx_light_index()`, `htx_volume_mergo()`: numeric (percent, mL).
`ptx_size_bts()`, `ptx_size_accp()`: factor `"small"` / `"large"`.

## Details

- `ptx_light_index()`: Light index from a chest radiograph, 100 x (1 -
  L^3 / H^3), with L the diameter of the collapsed lung and H the
  diameter of the hemithorax (Light, *Pleural Diseases*).

- `ptx_size_bts()`: British Thoracic Society 2010 rule: large if the
  visible rim between lung margin and chest wall at the level of the
  hilum is greater than 2 cm. This is the historical 2010 size rule, not
  a current treatment recommendation.

- `ptx_size_accp()`: American College of Chest Physicians 2001 rule:
  large if the distance from the apex of the lung to the cupola is at
  least 3 cm.

- `htx_volume_mergo()`: Mergo et al. (1999) CT formula for pleural
  fluid, V = d^2 x l, with d the greatest depth of the collection on an
  axial slice and l its greatest craniocaudal length (cm in, mL out). In
  traumatic haemothorax the formula agrees poorly with volumetry (limits
  of agreement of several hundred mL); prefer the mask volume where one
  is available.

## References

Light RW (2013). *Pleural Diseases*, 6th ed. Lippincott Williams &
Wilkins.

MacDuff A, Arnold A, Harvey J (2010). Management of spontaneous
pneumothorax: British Thoracic Society pleural disease guideline 2010.
*Thorax* 65(Suppl 2):ii18-ii31.
[doi:10.1136/thx.2010.136986](https://doi.org/10.1136/thx.2010.136986)

Baumann MH, Strange C, Heffner JE, et al. (2001). Management of
spontaneous pneumothorax: an American College of Chest Physicians Delphi
consensus statement. *Chest* 119(2):590-602.
[doi:10.1378/chest.119.2.590](https://doi.org/10.1378/chest.119.2.590)

Mergo PJ, Helmberger T, Didovic J, et al. (1999). New formula for
quantification of pleural effusions from computed tomography. *Journal
of Thoracic Imaging* 14(2):122-125.
[doi:10.1097/00005382-199904000-00011](https://doi.org/10.1097/00005382-199904000-00011)

## Examples

``` r
ptx_light_index(lung_diameter = 8, hemithorax_diameter = 10)
#> [1] 48.8
ptx_size_bts(rim_cm = c(1.2, 2.5))
#> [1] small large
#> Levels: small large
ptx_size_accp(apex_cm = c(2, 4))
#> [1] small large
#> Levels: small large
htx_volume_mergo(depth_cm = 6, length_cm = 15)
#> [1] 540
```
