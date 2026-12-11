# Revised Trauma Score and TRISS

`rts()` gives the Revised Trauma Score of Champion et al. (1989), the
weighted sum 0.9368 GCS + 0.7326 SBP + 0.2908 RR of the coded values
below (range 0 to 7.8408), or with `coded = TRUE` the coded values
themselves.

## Usage

``` r
rts(gcs, sbp, rr, coded = FALSE)

triss(
  rts_value,
  iss_value,
  age,
  mechanism = "blunt",
  coefficients = "mtos1987"
)
```

## Arguments

- gcs:

  Numeric. Glasgow Coma Scale, 3-15.

- sbp:

  Numeric. Systolic blood pressure in mmHg.

- rr:

  Numeric. Respiratory rate per minute.

- coded:

  Logical. Return the coded values (a tibble) instead of the score.
  Default `FALSE`.

- rts_value:

  Numeric. Revised Trauma Score (see `rts()`).

- iss_value:

  Numeric. Injury Severity Score (see
  [`iss()`](https://cttir.github.io/thoraximagR/reference/iss.md)).

- age:

  Numeric. Age in years.

- mechanism:

  Character. `"blunt"` or `"penetrating"`.

- coefficients:

  `"mtos1987"`, `"champion1990"`, `"revised1995"` or a named numeric
  vector with `b0`, `b1`, `b2`, `b3`.

## Value

`rts()`: numeric vector (or a tibble of codes). `triss()`: numeric
vector of survival probabilities.

## Details

|      |       |                    |                         |
|------|-------|--------------------|-------------------------|
| Code | GCS   | Systolic BP (mmHg) | Respiratory rate (/min) |
| 4    | 13-15 | \> 89              | 10-29                   |
| 3    | 9-12  | 76-89              | \> 29                   |
| 2    | 6-8   | 50-75              | 6-9                     |
| 1    | 4-5   | 1-49               | 1-5                     |
| 0    | 3     | 0                  | 0                       |

`triss()` gives the probability of survival of the TRISS method (Boyd et
al. 1987), \\P_s = 1 / (1 + e^{-b})\\ with \\b = b_0 + b_1
\mathrm{RTS} + b_2 \mathrm{ISS} + b_3 \mathrm{AgeIndex}\\, where the age
index is 1 from 55 years on. Coefficient sets are named explicitly: the
early MTOS weights (`"mtos1987"`, default), Champion 1990
(`"champion1990"`) and the revised 1995 set (`"revised1995"`). The
former name `"mtos1990"` is a deprecated alias for the early weights; it
does not select the distinct Champion 1990 coefficients.

|              |             |         |        |         |         |
|--------------|-------------|---------|--------|---------|---------|
| Set          | Mechanism   | b0      | b1     | b2      | b3      |
| mtos1987     | blunt       | -1.2470 | 0.9544 | -0.0768 | -1.9052 |
| mtos1987     | penetrating | -0.6029 | 1.1430 | -0.1516 | -2.6676 |
| champion1990 | blunt       | -1.3054 | 0.9756 | -0.0807 | -1.9829 |
| champion1990 | penetrating | -1.8973 | 1.0069 | -0.0885 | -1.1422 |
| revised1995  | blunt       | -0.4499 | 0.8085 | -0.0835 | -1.7430 |
| revised1995  | penetrating | -2.5355 | 0.9934 | -0.0651 | -1.1360 |

Patients younger than 15 years get the blunt coefficients whatever the
mechanism. The coefficients were taken from reprints of the original
tables; other sets (such as the 2010 NTDB revision) can be given as a
named vector `c(b0 =, b1 =, b2 =, b3 =)`.

## References

Champion HR, Sacco WJ, Copes WS, et al. (1989). A revision of the Trauma
Score. *Journal of Trauma* 29(5):623-629.
[doi:10.1097/00005373-198905000-00017](https://doi.org/10.1097/00005373-198905000-00017)

Boyd CR, Tolson MA, Copes WS (1987). Evaluating trauma care: the TRISS
method. *Journal of Trauma* 27(4):370-378.

Champion HR, Copes WS, Sacco WJ, et al. (1990). The Major Trauma Outcome
Study: establishing national norms for trauma care. *Journal of Trauma*
30(11):1356-1365. (Coefficients `"champion1990"`.)

Champion HR, Sacco WJ, Copes WS (1995). Injury severity scoring again.
*Journal of Trauma* 38(1):94-95.
[doi:10.1097/00005373-199501000-00024](https://doi.org/10.1097/00005373-199501000-00024)
(Coefficients `"revised1995"`.)

## Examples

``` r
r <- rts(gcs = c(15, 8), sbp = c(120, 70), rr = c(16, 32))
r
#> [1] 7.8408 4.2112
rts(gcs = 8, sbp = 70, rr = 32, coded = TRUE)
#> # A tibble: 1 × 3
#>     gcs   sbp    rr
#>   <int> <int> <int>
#> 1     2     2     3
triss(r, iss_value = c(9, 34), age = c(30, 70))
#> [1] 0.9961085 0.1487764
triss(r, iss_value = c(9, 34), age = c(30, 70),
      mechanism = "penetrating", coefficients = "revised1995")
#> [1] 0.9906931 0.1542703
```
