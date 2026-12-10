# Oxygenation Indices

`pf_ratio()` is the ratio of arterial oxygen partial pressure to the
inspired oxygen fraction (Horovitz index), `sf_ratio()` the ratio of
pulse-oximetric saturation to the inspired oxygen fraction. Both accept
`fio2` as a fraction (0.21-1) or as a percentage (21-100); values above
1 are read as percentages.

## Usage

``` r
pf_ratio(pao2, fio2, unit = c("mmHg", "kPa"))

sf_ratio(spo2, fio2)
```

## Arguments

- pao2:

  Numeric. Arterial oxygen partial pressure in mmHg (or kPa with
  `unit = "kPa"`).

- fio2:

  Numeric. Inspired oxygen fraction (0.21-1) or percentage.

- unit:

  Character. Unit of `pao2`: `"mmHg"` (default) or `"kPa"` (converted
  with 1 kPa = 7.50062 mmHg). The ratio is always returned in mmHg.

- spo2:

  Numeric. Pulse-oximetric oxygen saturation in percent.

## Value

Numeric vector; `NA` where an input is missing.

## Examples

``` r
pf_ratio(pao2 = c(80, 65), fio2 = c(0.4, 60))
#> [1] 200.0000 108.3333
sf_ratio(spo2 = 94, fio2 = 0.4)
#> [1] 235
```
