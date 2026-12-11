# Blast Lung Injury Severity (Pizov Classification)

Clinical severity of blast lung injury after Pizov et al. (1999), from
the oxygenation index, the chest radiograph and air leak:

## Usage

``` r
blast_lung_severity(
  pf,
  infiltrates = NA_character_,
  bronchopleural_fistula = FALSE
)
```

## Arguments

- pf:

  Numeric. PaO2/FiO2 in mmHg.

- infiltrates:

  Character or `NA`. `"localised"`, `"diffuse"` (unilateral or
  bilateral) or `"bilateral_diffuse"`. Optional; `"localized"` is
  accepted.

- bronchopleural_fistula:

  Logical, 0/1 or yes/no. Optional, default `FALSE`.

## Value

Ordered factor with levels `"mild"`, `"moderate"`, `"severe"`.

## Details

|  |  |  |  |
|----|----|----|----|
| Grade | PaO2/FiO2 | Chest radiograph | Air leak |
| mild | \> 200 | localised infiltrates | no pneumothorax |
| moderate | 60-200 | bilateral or unilateral diffuse infiltrates | pneumothorax possible |
| severe | \< 60 | bilateral diffuse infiltrates | bronchopleural fistula possible |

The grade is taken from P/F; the radiographic pattern is used to raise
the grade when it is worse than P/F suggests (diffuse infiltrates at
least moderate, bilateral diffuse infiltrates with a bronchopleural
fistula severe). Blast is one mechanism of thoracic injury; the grading
applies to primary blast lung injury.

## References

Pizov R, Oppenheim-Eden A, Matot I, et al. (1999). Blast lung injury
from an explosion on a civilian bus. *Chest* 115(1):165-172.
[doi:10.1378/chest.115.1.165](https://doi.org/10.1378/chest.115.1.165)

## Examples

``` r
blast_lung_severity(pf = c(250, 150, 50))
#> [1] mild     moderate severe  
#> Levels: mild < moderate < severe
blast_lung_severity(pf = 220, infiltrates = "diffuse")
#> [1] moderate
#> Levels: mild < moderate < severe
```
