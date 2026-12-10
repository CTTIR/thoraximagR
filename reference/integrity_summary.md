# Print Data Integrity Summary

Reports dimensions, missing values per column, and duplicate count for a
data frame. Returns the data frame invisibly for piping.

## Usage

``` r
integrity_summary(df, id_cols = NULL)
```

## Arguments

- df:

  Data frame to summarise.

- id_cols:

  Character vector. Columns to check for duplicates. Default `NULL`
  (skip duplicate check).

## Value

Invisibly returns `df`.

## Examples

``` r
fx <- thx_example_truth("fractures")
integrity_summary(fx, id_cols = c("pat_id", "side", "rib", "area"))
#> 
#> ── Data Integrity Summary ──
#> 
#> Dimensions: 6 rows x 5 columns
#> ✔ No missing values.
#> ✔ No duplicates on pat_id x side x rib x area.
```
