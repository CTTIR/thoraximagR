# Rib Fracture Chart

Draws the fracture table of one patient on an unfolded diagram of both
hemithoraces: ribs 1-12 from top to bottom, each divided into its
posterior, lateral and anterior thirds, the right side on the left as on
a radiograph. Fractures are marked in their area, coloured by
displacement; ribs that form a radiographic flail segment are
highlighted, and the RibScore criteria are summarised in the subtitle.

## Usage

``` r
plot_rib_chart(fractures, pat_id = NULL, title = NULL)
```

## Arguments

- fractures:

  Data frame with one row per fracture site and columns `pat_id`, `side`
  (`"left"` / `"right"`), `rib` (1-12), `area` (`"anterior"`,
  `"lateral"` or `"posterior"`) and, for
  [`ribscore()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md),
  `displaced`: bicortically displaced, as logical, 0/1, yes/no, or the
  CWIS categories of
  [`cwis_displacement()`](https://cttir.github.io/thoraximagR/reference/cwis_displacement.md)
  (only `"displaced"`, no contact between the fragments, counts).
  Missing values in `pat_id`, `side`, `rib` or `area` are an error; a
  missing `displaced` makes the displacement criterion `NA` unless three
  displaced fractures are known anyway.

- pat_id:

  Patient to draw. Default: the only patient in `fractures`.

- title:

  Plot title. Default: the patient ID.

## Value

A ggplot object.

## See also

[`rib_summary()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md),
[`ribscore()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md)

## Examples

``` r
plot_rib_chart(thx_example_truth("fractures"))
```
