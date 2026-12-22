# Rib fractures: patterns, displacement and scores

The Zenodo DOI `10.5281/zenodo.25522742` is reserved for `thoraximagR`
and will resolve after publication.

``` r

library(thoraximagR)
```

Rib fractures are the most common injury of the chest wall, and their
number, distribution and displacement predict pneumonia, respiratory
failure and the need for surgical stabilisation. `thoraximagR` uses a
fracture table in which each fracture site identified by the reader on
CT is recorded in a separate row.

## The fracture table

Four columns are required: `pat_id`, `side` (`"left"`, `"right"`), `rib`
(1-12) and `area` (`"anterior"`, `"lateral"`, `"posterior"`). A fifth,
`displaced`, is needed for the RibScore. Missing values in the required
columns are refused, because a fracture without a patient or rib cannot
be counted honestly.

``` r

fx <- data.frame(
  pat_id = rep(c("A", "B", "C"), c(7, 3, 9)),
  side = c(rep("left", 6), "right",
           "right", "right", "right",
           rep("left", 6), rep("right", 3)),
  rib = c(4, 4, 5, 5, 6, 6, 1,
          8, 9, 10,
          3, 3, 4, 4, 5, 5, 6, 7, 8),
  area = c("lateral", "anterior", "lateral", "anterior", "lateral", "anterior", "posterior",
           "lateral", "lateral", "lateral",
           "posterior", "lateral", "posterior", "lateral", "posterior", "lateral",
           "anterior", "anterior", "anterior"),
  displaced = c("yes", "no", "yes", "no", "yes", "no", "no",
                "no", "no", "no",
                "yes", "yes", "yes", "no", "yes", NA, "no", "no", "no")
)
rib_summary(fx)
#> # A tibble: 3 × 11
#>   pat_id n_fractures n_ribs n_ribs_left n_ribs_right n_segmental bilateral
#>   <chr>        <int>  <int>       <int>        <int>       <int> <lgl>    
#> 1 A                7      4           3            1           3 TRUE     
#> 2 B                3      3           0            3           0 FALSE    
#> 3 C                9      6           3            3           3 TRUE     
#> # ℹ 4 more variables: first_rib <lgl>, all_areas <lgl>, n_displaced <int>,
#> #   n_displaced_min <int>
```

`displaced` may be logical, 0/1 or yes/no. An unknown displacement makes
`n_displaced` unknown (`NA`); `n_displaced_min` counts the ones known.

## Displacement after CWIS

The Chest Wall Injury Society (CWIS) taxonomy grades displacement by the
remaining contact between the fragments.
[`cwis_displacement()`](https://cttir.github.io/thoraximagR/reference/cwis_displacement.md)
turns a measured contact into the three categories, and the RibScore
counts the `"displaced"` category (no contact) as bicortically
displaced:

``` r

contact <- c(100, 95, 60, 10, 0)
cwis_displacement(contact)
#> [1] undisplaced undisplaced offset      offset      displaced  
#> Levels: undisplaced < offset < displaced
```

## Flail segments and RibScore

A radiographic flail segment is three or more adjacent ribs on one side,
each broken in two or more places. The RibScore of Chapman et al. (2016)
adds one point for each of six criteria:

``` r

flail_segment(fx)
#> # A tibble: 3 × 4
#>   pat_id flail_left flail_right flail
#>   <chr>  <lgl>      <lgl>       <lgl>
#> 1 A      TRUE       FALSE       TRUE 
#> 2 B      FALSE      FALSE       FALSE
#> 3 C      TRUE       FALSE       TRUE
ribscore(fx)
#> # A tibble: 3 × 8
#>   pat_id six_or_more bilateral flail three_displaced first_rib all_areas
#>   <chr>  <lgl>       <lgl>     <lgl> <lgl>           <lgl>     <lgl>    
#> 1 A      FALSE       TRUE      TRUE  TRUE            TRUE      TRUE     
#> 2 B      FALSE       FALSE     FALSE FALSE           FALSE     FALSE    
#> 3 C      TRUE        TRUE      TRUE  TRUE            FALSE     TRUE     
#> # ℹ 1 more variable: ribscore <int>
```

For patient C, displacement is unknown for one fracture. As three
fractures are already known to be displaced, the criterion is met
irrespective of the missing value.

## The rib chart

[`plot_rib_chart()`](https://cttir.github.io/thoraximagR/reference/plot_rib_chart.md)
draws one patient on an unfolded diagram of both hemithoraces, as seen
from the front: the right side on the left.

``` r

plot_rib_chart(fx, pat_id = "A")
```

![](rib-fractures_files/figure-html/chart-a-1.png)

``` r

plot_rib_chart(fx, pat_id = "C")
```

![](rib-fractures_files/figure-html/chart-c-1.png)

## From the fracture table to the Chest Trauma Score

The Chest Trauma Score of Pressley et al. (2012) combines age, the
number of rib fractures, contusion and bilateral fractures. The rib part
comes from
[`rib_summary()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md).
This example uses `n_ribs`, the count of distinct fractured ribs;
`n_fractures` counts sites. The contusion grade comes from the CT or
radiograph:

``` r

s <- rib_summary(fx)
chest_trauma_score(
  age = c(72, 45, 58),
  n_rib_fractures = s$n_ribs,
  contusion = c("mild", "none", "severe"),
  bilateral_ribs = s$bilateral
)
#> [1] 8 4 9
```

## References

Chapman BC, Herbert B, Rodil M, et al. (2016). RibScore: a novel
radiographic score based on fracture pattern that predicts pneumonia,
respiratory failure, and tracheostomy. *Journal of Trauma and Acute Care
Surgery* 80(1):95-101.

Pressley CM, Fry WR, Philp AS, Berry SD, Smith RS (2012). Predicting
outcome of patients with chest wall injury. *American Journal of
Surgery* 204(6):910-914.
