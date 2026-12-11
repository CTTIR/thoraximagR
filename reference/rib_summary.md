# Rib Fracture Summary, Flail Segments and RibScore

Works from a table with one row per fracture site, as a reader records
it on CT or as derived from fracture masks. `rib_summary()` gives the
counts per patient, `flail_segment()` flags a radiographic flail segment
and `ribscore()` computes the RibScore of Chapman et al. (2016): one
point for each of six CT criteria, range 0-6:

## Usage

``` r
rib_summary(fractures, patients = NULL)

flail_segment(fractures, patients = NULL)

ribscore(fractures, flail = NULL, patients = NULL)
```

## Arguments

- fractures:

  Data frame with one row per fracture site and columns `pat_id`, `side`
  (`"left"` / `"right"`), `rib` (1-12), `area` (`"anterior"`,
  `"lateral"` or `"posterior"`) and, for `ribscore()`, `displaced`:
  bicortically displaced, as logical, 0/1, yes/no, or the CWIS
  categories of
  [`cwis_displacement()`](https://cttir.github.io/thoraximagR/reference/cwis_displacement.md)
  (only `"displaced"`, no contact between the fragments, counts).
  Missing values in `pat_id`, `side`, `rib` or `area` are an error; a
  missing `displaced` makes the displacement criterion `NA` unless three
  displaced fractures are known anyway.

- patients:

  Optional character vector of all patient IDs, so that patients without
  fractures get a row with zeros.

- flail:

  Optional. Named logical vector by `pat_id` with a clinical flail
  chest; if `NULL` (default) the radiographic definition of
  `flail_segment()` is used.

## Value

Tibble with one row per patient. `rib_summary()`: `pat_id`,
`n_fractures` (fracture sites), `n_ribs` (fractured ribs),
`n_ribs_left`, `n_ribs_right`, `n_segmental` (ribs broken in two or more
places), `bilateral`, `first_rib`, `all_areas`, `n_displaced` (`NA` if
any displacement is unknown) and `n_displaced_min` (the known displaced
fractures). `flail_segment()`: `pat_id`, `flail_left`, `flail_right`,
`flail`. `ribscore()`: `pat_id`, the six criteria (logical) and
`ribscore`.

## Details

1.  six or more distinct fractured ribs (side and rib number),

2.  bilateral rib fractures,

3.  flail chest,

4.  three or more bicortically displaced fractures,

5.  a fracture of the first rib,

6.  at least one fracture in each of the anterior, lateral and posterior
    areas.

A radiographic flail segment is taken as three or more adjacent ribs on
one side each broken in two or more places. A clinical flail chest
(paradoxical movement) can be passed instead through `flail`.

## References

Chapman BC, Herbert B, Rodil M, et al. (2016). RibScore: a novel
radiographic score based on fracture pattern that predicts pneumonia,
respiratory failure, and tracheostomy. *Journal of Trauma and Acute Care
Surgery* 80(1):95-101.
[doi:10.1097/TA.0000000000000867](https://doi.org/10.1097/TA.0000000000000867)

## Examples

``` r
fx <- data.frame(
  pat_id = "P1", side = "left", rib = c(4, 4, 5, 5, 6, 6, 1),
  area = c("lateral", "anterior", "lateral", "anterior", "lateral",
           "anterior", "posterior"),
  displaced = c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE, FALSE)
)
rib_summary(fx)
#> # A tibble: 1 × 11
#>   pat_id n_fractures n_ribs n_ribs_left n_ribs_right n_segmental bilateral
#>   <chr>        <int>  <int>       <int>        <int>       <int> <lgl>    
#> 1 P1               7      4           4            0           3 FALSE    
#> # ℹ 4 more variables: first_rib <lgl>, all_areas <lgl>, n_displaced <int>,
#> #   n_displaced_min <int>
flail_segment(fx)
#> # A tibble: 1 × 4
#>   pat_id flail_left flail_right flail
#>   <chr>  <lgl>      <lgl>       <lgl>
#> 1 P1     TRUE       FALSE       TRUE 
ribscore(fx)
#> # A tibble: 1 × 8
#>   pat_id six_or_more bilateral flail three_displaced first_rib all_areas
#>   <chr>  <lgl>       <lgl>     <lgl> <lgl>           <lgl>     <lgl>    
#> 1 P1     FALSE       FALSE     TRUE  TRUE            TRUE      TRUE     
#> # ℹ 1 more variable: ribscore <int>
```
