# Murray Lung Injury Score

The lung injury score of Murray et al. (1988): the mean of the points of
the components that are available. Points per component:

## Usage

``` r
murray_lis(
  quadrants = NA_real_,
  pf = NA_real_,
  peep = NA_real_,
  compliance = NA_real_
)
```

## Arguments

- quadrants:

  Numeric. Quadrants with alveolar consolidation on the chest X-ray
  (0-4).

- pf:

  Numeric. PaO2/FiO2 in mmHg.

- peep:

  Numeric. PEEP in cmH2O.

- compliance:

  Numeric. Respiratory system compliance in mL/cmH2O.

## Value

Numeric vector, 0 to 4; `NA` where no component is available.

## Details

|  |  |  |  |  |
|----|----|----|----|----|
| Points | Chest X-ray: quadrants with consolidation | PaO2/FiO2 (mmHg) | PEEP (cmH2O) | Compliance (mL/cmH2O) |
| 0 | 0 | \>= 300 | \<= 5 | \>= 80 |
| 1 | 1 | 225-299 | 6-8 | 60-79 |
| 2 | 2 | 175-224 | 9-11 | 40-59 |
| 3 | 3 | 100-174 | 12-14 | 20-39 |
| 4 | 4 | \< 100 | \>= 15 | \<= 19 |

PEEP is scored in ventilated patients and compliance when it is
available; leave them `NA` otherwise. Values between the integer bands
are assigned to the band below the next cut-off (e.g. PEEP 5.5 scores
1).

## References

Murray JF, Matthay MA, Luce JM, Flick MR (1988). An expanded definition
of the adult respiratory distress syndrome. *American Review of
Respiratory Disease* 138(3):720-723.
[doi:10.1164/ajrccm/138.3.720](https://doi.org/10.1164/ajrccm/138.3.720)

## Examples

``` r
murray_lis(quadrants = 2, pf = 180, peep = 10, compliance = 35)
#> [1] 2.25
murray_lis(quadrants = c(4, 1), pf = c(90, 320))
#> [1] 4.0 0.5
```
