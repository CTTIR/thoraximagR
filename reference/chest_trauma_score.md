# Chest Trauma Score

The Chest Trauma Score of Pressley et al. (2012) for patients with rib
fractures, as given in the abstract of the original paper: age \< 45
years 1 point, 45-65 years 2, \> 65 years 3; fewer than 3 rib fractures
1 point, 3-5 fractures 2, more than 5 fractures 3; pulmonary contusion
none 0, mild 1, severe 2, bilateral 3; bilateral rib fractures 2 points.
The total ranges from 2 to 11. Note that fewer than three fractures
scores 1 point also when there is none, as in the original.

## Usage

``` r
chest_trauma_score(age, n_rib_fractures, contusion, bilateral_ribs)
```

## Arguments

- age:

  Numeric. Age in years.

- n_rib_fractures:

  Numeric. Number of rib fractures.

- contusion:

  Character. `"none"`, `"mild"`, `"severe"` or `"bilateral"`.

- bilateral_ribs:

  Logical (or 0/1). Rib fractures on both sides.

## Value

Integer vector, 2 to 11; `NA` where an input is missing.

## Details

Some later papers reprint the score with a five-level contusion item
(unilateral or bilateral, minor or major; 0-4 points) and a range of 2
to 12. This function follows the original abstract; the severity of a
contusion (mild or severe) is not defined numerically there and stays
the reader's call.

## References

Pressley CM, Fry WR, Philp AS, Berry SD, Smith RS (2012). Predicting
outcome of patients with chest wall injury. *American Journal of
Surgery* 204(6):910-913.
[doi:10.1016/j.amjsurg.2012.05.015](https://doi.org/10.1016/j.amjsurg.2012.05.015)

## Examples

``` r
chest_trauma_score(age = c(30, 70), n_rib_fractures = c(2, 6),
                   contusion = c("none", "bilateral"),
                   bilateral_ribs = c(FALSE, TRUE))
#> [1]  2 11
```
