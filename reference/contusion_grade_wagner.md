# Pulmonary Contusion Grade from CT Volume

Grades pulmonary contusion from its CT volume as a percentage of total
lung volume (see
[`contusion_percent()`](https://cttir.github.io/thoraximagR/reference/contusion_percent.md)):

## Usage

``` r
contusion_grade_wagner(percent)

contusion_severe_miller(percent)
```

## Arguments

- percent:

  Numeric. Contusion volume in percent of lung volume.

## Value

`contusion_grade_wagner()`: ordered factor `"I"`, `"II"`, `"III"`.
`contusion_severe_miller()`: logical.

## Details

- `contusion_grade_wagner()`: grade I \< 18 %, grade II 18-28 %, grade
  III \> 28 % of lung volume (Wagner et al. 1988; ventilation was never,
  sometimes and always needed).

- `contusion_severe_miller()`: severe contusion at 20 % or more (Miller
  et al. 2001), the threshold for a high risk of ARDS.

## References

Wagner RB, Crawford WO, Schimpf PP, Jamieson PM, Rao KC (1988).
Quantitation and pattern of parenchymal lung injury in blunt chest
trauma: diagnostic and therapeutic implications. *Journal of Computed
Tomography* 12(4):270-281.
[doi:10.1016/0149-936X(88)90084-7](https://doi.org/10.1016/0149-936X%2888%2990084-7)

Miller PR, Croce MA, Bee TK, et al. (2001). ARDS after pulmonary
contusion: accurate measurement of contusion volume identifies high-risk
patients. *Journal of Trauma* 51(2):223-230.
[doi:10.1097/00005373-200108000-00003](https://doi.org/10.1097/00005373-200108000-00003)

## Examples

``` r
contusion_grade_wagner(c(5, 18, 28, 35))
#> [1] I   II  II  III
#> Levels: I < II < III
contusion_severe_miller(c(12, 20, 31))
#> [1] FALSE  TRUE  TRUE
```
