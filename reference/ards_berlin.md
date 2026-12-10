# ARDS Severity: Berlin and Global Definitions

Severity grades of the acute respiratory distress syndrome from the
oxygenation index, for patients who already meet the other criteria
(timing within one week, bilateral opacities, not fully explained by
cardiac failure or fluid overload). Those criteria cannot be derived
from numbers and stay the clinician's or reader's call.

## Usage

``` r
ards_berlin(pf, peep = 5)

ards_global(
  pf = NA_real_,
  sf = NA_real_,
  spo2 = NA_real_,
  peep = 5,
  setting = c("intubated", "non_intubated", "resource_limited"),
  flow = NA_real_
)
```

## Arguments

- pf:

  Numeric. PaO2/FiO2 in mmHg (see
  [`pf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md)).

- peep:

  Numeric. PEEP or CPAP in cmH2O. For `ards_berlin()` values below 5
  give `NA` with a warning, because the definition does not apply.
  Default `5`.

- sf:

  Numeric. SpO2/FiO2 (see
  [`sf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md)).
  Optional.

- spo2:

  Numeric. SpO2 in percent; needed with `sf` to apply the 97 % rule.

- setting:

  Character. `"intubated"` (default), `"non_intubated"` or
  `"resource_limited"`.

- flow:

  Numeric. High-flow oxygen in L/min (non-intubated only).

## Value

Ordered factor. `ards_berlin()`: `"none"`, `"mild"`, `"moderate"`,
`"severe"`. `ards_global()`: the same levels for intubated patients,
`"none"` or `"ARDS"` otherwise.

## Details

- `ards_berlin()`: Berlin definition (ARDS Definition Task Force 2012).
  With PEEP or CPAP of at least 5 cmH2O: mild 200 \< P/F \<= 300,
  moderate 100 \< P/F \<= 200, severe P/F \<= 100.

- `ards_global()`: Global definition (Matthay et al. 2024). Intubated
  patients (PEEP \>= 5): mild 200 \< P/F \<= 300 or 235 \< S/F \<= 315,
  moderate 100 \< P/F \<= 200 or 148 \< S/F \<= 235, severe P/F \<= 100
  or S/F \<= 148. Non-intubated patients on high-flow oxygen (\>= 30
  L/min) or non-invasive ventilation / CPAP (\>= 5 cmH2O): P/F \<= 300
  or S/F \<= 315 without grading. In resource-limited settings S/F \<=
  315 alone, with no PEEP or flow minimum. S/F is used only when SpO2 is
  at most 97 %. When P/F and S/F are both given, P/F decides.

## References

ARDS Definition Task Force (2012). Acute respiratory distress syndrome:
the Berlin Definition. *JAMA* 307(23):2526-2533.
[doi:10.1001/jama.2012.5669](https://doi.org/10.1001/jama.2012.5669)

Matthay MA, Arabi Y, Arroliga AC, et al. (2024). A new global definition
of acute respiratory distress syndrome. *American Journal of Respiratory
and Critical Care Medicine* 209(1):37-47.
[doi:10.1164/rccm.202303-0558WS](https://doi.org/10.1164/rccm.202303-0558WS)

## Examples

``` r
ards_berlin(pf = c(350, 250, 150, 80))
#> [1] none     mild     moderate severe  
#> Levels: none < mild < moderate < severe
ards_global(sf = c(300, 200, 120), spo2 = c(95, 93, 90))
#> [1] mild     moderate severe  
#> Levels: none < mild < moderate < severe
ards_global(pf = 250, setting = "non_intubated", flow = 40)
#> [1] ARDS
#> Levels: none < ARDS
```
