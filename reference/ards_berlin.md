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
  setting = "intubated",
  niv_cpap = NA_real_,
  flow = NA_real_
)
```

## Arguments

- pf:

  Numeric. PaO2/FiO2 in mmHg (see
  [`pf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md)).

- peep:

  Numeric. PEEP (or, for `ards_berlin()`, CPAP) in cmH2O, for intubated
  patients. Values below 5 give `NA`, because the definitions do not
  apply (`ards_berlin()` warns). Default `5`.

- sf:

  Numeric. SpO2/FiO2 (see
  [`sf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md)).
  Optional.

- spo2:

  Numeric. SpO2 in percent; needed with `sf` to apply the 97 % rule.

- setting:

  Character, one value or one per patient: `"intubated"` (default),
  `"non_intubated"` or `"resource_limited"`.

- niv_cpap:

  Numeric. Non-invasive ventilation or CPAP pressure (EPAP/PEEP) in
  cmH2O, for non-intubated patients. Default `NA`.

- flow:

  Numeric. High-flow nasal oxygen in L/min, for non-intubated patients.
  Default `NA`.

## Value

Factor. `ards_berlin()`: ordered, `"none"` \< `"mild"` \< `"moderate"`
\< `"severe"`. `ards_global()`: levels `"none"`, `"mild"`, `"moderate"`,
`"severe"` (intubated) and `"ARDS"` (criteria met, ungraded:
non-intubated and resource-limited settings); not ordered, because
`"ARDS"` has no rank among the grades. `NA` where the definition does
not apply or an input is missing.

## Details

- `ards_berlin()`: Berlin definition (ARDS Definition Task Force 2012).
  With PEEP or CPAP of at least 5 cmH2O: mild 200 \< P/F \<= 300,
  moderate 100 \< P/F \<= 200, severe P/F \<= 100.

- `ards_global()`: Global definition (Matthay et al. 2024). Intubated
  patients (PEEP \>= 5): mild 200 \< P/F \<= 300 or 235 \< S/F \<= 315,
  moderate 100 \< P/F \<= 200 or 148 \< S/F \<= 235, severe P/F \<= 100
  or S/F \<= 148. Non-intubated patients on high-flow oxygen (\>= 30
  L/min, `flow`) or non-invasive ventilation / CPAP (\>= 5 cmH2O,
  `niv_cpap`): P/F \<= 300 or S/F \<= 315, without grading; without that
  support the result is `NA` (the definition does not apply), never
  `"none"`. In resource-limited settings S/F \<= 315 alone, with no
  support minimum. S/F is used only when SpO2 is at most 97 %. When P/F
  and S/F are both given, P/F decides.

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
#> Levels: none mild moderate severe ARDS
ards_global(pf = 250, setting = "non_intubated", flow = 40)
#> [1] ARDS
#> Levels: none mild moderate severe ARDS
ards_global(pf = c(250, 250), setting = c("intubated", "non_intubated"),
            niv_cpap = c(NA, 8))
#> [1] mild ARDS
#> Levels: none mild moderate severe ARDS
```
