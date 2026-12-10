# Respiratory Component of the SOFA and SOFA-2 Scores

Points of the respiratory component of the Sequential Organ Failure
Assessment score.

## Usage

``` r
sofa_respiratory(
  pf = NA_real_,
  support = FALSE,
  version = c("sofa", "sofa2"),
  sf = NA_real_,
  spo2 = NA_real_,
  ecmo = FALSE,
  ceiling = FALSE
)
```

## Arguments

- pf:

  Numeric. PaO2/FiO2 in mmHg.

- support:

  Logical (or 0/1). Respiratory support (SOFA) or advanced ventilatory
  support (SOFA-2).

- version:

  Character. `"sofa"` (default) or `"sofa2"`.

- sf:

  Numeric. SpO2/FiO2, used by SOFA-2 when `pf` is missing.

- spo2:

  Numeric. SpO2 in percent, needed with `sf`.

- ecmo:

  Logical. ECMO for respiratory failure (SOFA-2).

- ceiling:

  Logical. Advanced support unavailable or withheld because of a ceiling
  of treatment (SOFA-2).

## Value

Integer vector, 0 to 4.

## Details

- `version = "sofa"` (Vincent et al. 1996): P/F \>= 400 0 points, \< 400
  1, \< 300 2, \< 200 with respiratory support 3, \< 100 with
  respiratory support 4. Without respiratory support the component is at
  most 2. The original table writes "\> 400" for 0 points and leaves
  exactly 400 open; it scores 0 here, as in most reprints.

- `version = "sofa2"` (Ranzani et al. 2025, Table 2): P/F \> 300 0
  points, \<= 300 1, \<= 225 2, \<= 150 with advanced ventilatory
  support 3, \<= 75 with advanced ventilatory support or ECMO 4. ECMO
  for respiratory failure scores 4 whatever the ratio. Without advanced
  support the component is at most 2, unless such support is unavailable
  or withheld because of a ceiling of treatment (`ceiling = TRUE`); then
  the ratio alone decides. When P/F is missing, S/F may be used if SpO2
  is below 98 %: \> 300 0, \<= 300 1, \<= 250 2, \<= 200 with support 3,
  \<= 120 with support or ECMO 4. Advanced ventilatory support means
  high-flow nasal oxygen, CPAP, BiPAP, non-invasive or invasive
  ventilation.

The SOFA-2 rules for S/F, ECMO and the treatment ceiling are taken from
the footnotes of Table 2 of the paper; check them against the
publication before relying on them in a study.

## References

Vincent JL, Moreno R, Takala J, et al. (1996). The SOFA (Sepsis-related
Organ Failure Assessment) score to describe organ dysfunction/failure.
*Intensive Care Medicine* 22(7):707-710.
[doi:10.1007/BF01709751](https://doi.org/10.1007/BF01709751)

Ranzani OT, Singer M, Salluh JIF, et al. (2025). Development and
validation of the Sequential Organ Failure Assessment (SOFA)-2 score.
*JAMA* 334(23):2090-2103.
[doi:10.1001/jama.2025.20516](https://doi.org/10.1001/jama.2025.20516)

## Examples

``` r
sofa_respiratory(pf = c(420, 350, 250, 150, 80), support = TRUE)
#> [1] 0 1 2 3 4
sofa_respiratory(pf = 150, support = FALSE)
#> [1] 2
sofa_respiratory(pf = c(320, 200, 140, 70), support = TRUE,
                 version = "sofa2")
#> [1] 0 2 3 4
sofa_respiratory(sf = 180, spo2 = 94, support = TRUE, version = "sofa2")
#> [1] 3
```
