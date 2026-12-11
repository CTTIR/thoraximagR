# Injury Severity Score and New Injury Severity Score

`iss()` computes the Injury Severity Score (Baker et al. 1974) from the
highest Abbreviated Injury Scale (AIS) severity in each of the six ISS
body regions: the sum of the squares of the three highest regional
maxima. `niss()` computes the New Injury Severity Score (Osler et al.
1997) from the severities of all injuries regardless of region: the sum
of the squares of the three highest. An AIS of 6 sets either score to
75.

## Usage

``` r
iss(
  data,
  regions = c("head_neck", "face", "chest", "abdomen", "extremities", "external"),
  unknown = c("na", "ignore")
)

niss(data, injuries = NULL, unknown = c("na", "ignore"))
```

## Arguments

- data:

  Data frame with one row per patient. For `iss()` it holds six columns
  with the highest AIS severity per ISS region (0 or `NA` for an
  uninjured region). For `niss()` it holds any number of columns with
  the severities of individual injuries (`NA` for unused slots).

- regions:

  Character. The six region columns of `data` for `iss()`. Default
  `c("head_neck", "face", "chest", "abdomen", "extremities", "external")`.

- unknown:

  How to treat AIS 9 (severity unknown): `"na"` (default) gives `NA` for
  the patient, `"ignore"` scores the known injuries only, which can
  underestimate the score. A known AIS 6 always gives 75, including when
  another injury has unknown severity.

- injuries:

  Character. Injury columns for `niss()`. Default `NULL`: all numeric
  columns of `data`, so an identifier column in text form is left out.
  Recognisable numeric identifier columns cause an error; explicitly
  select injury columns in clinical tables that contain other numeric
  variables. The function cannot infer the meaning of arbitrary names.

## Value

Integer vector, one value per row. A row with no injury coded (all `NA`)
gives `NA`, not 0.

## Details

AIS codes and their dictionary are copyrighted by the Association for
the Advancement of Automotive Medicine and are not part of this package;
the functions take severities (the digit after the point), which the
user codes or derives, for example with the 'icdpicr2' package. AIS 9
(unknown severity) gives `NA`.

## References

Baker SP, O'Neill B, Haddon W Jr, Long WB (1974). The injury severity
score: a method for describing patients with multiple injuries and
evaluating emergency care. *Journal of Trauma* 14(3):187-196.

Osler T, Baker SP, Long W (1997). A modification of the injury severity
score that both improves accuracy and simplifies scoring. *Journal of
Trauma* 43(6):922-926.
[doi:10.1097/00005373-199712000-00009](https://doi.org/10.1097/00005373-199712000-00009)

## Examples

``` r
pts <- data.frame(head_neck = c(0, 3), face = c(1, 0), chest = c(4, 3),
                  abdomen = c(2, 0), extremities = c(3, 2),
                  external = c(1, 1))
iss(pts)
#> [1] 29 22

inj <- data.frame(a1 = c(4, 3), a2 = c(3, 3), a3 = c(2, 2), a4 = c(1, NA))
niss(inj)
#> [1] 29 22
niss(data.frame(id = c("A", "B"), inj))
#> [1] 29 22
```
