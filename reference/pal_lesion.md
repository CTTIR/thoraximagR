# Lesion Colour Palette and Scales

A colour for each lesion class of
[`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md),
chosen to be told apart on a grey CT and by readers with colour-vision
deficiency (based on the Okabe-Ito palette). Also `lung`, `right lung`
and `left lung` for lung masks.

## Usage

``` r
pal_lesion()

scale_colour_lesion(...)

scale_fill_lesion(...)
```

## Arguments

- ...:

  Passed to
  [`ggplot2::scale_colour_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html)
  or
  [`ggplot2::scale_fill_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html).

## Value

`pal_lesion()`: named character vector of colours. The scales return
ggplot2 scales.

## Examples

``` r
pal_lesion()
#>          PTX          HTX    contusion   laceration rib fracture           PM 
#>    "#56B4E9"    "#D55E00"    "#E69F00"    "#CC79A7"    "#F0E442"    "#0072B2" 
#>          SCE         lung   right lung    left lung 
#>    "#009E73"    "#999999"    "#B8B8B8"    "#7A7A7A" 
library(ggplot2)
vols <- data.frame(name = c("PTX", "HTX", "contusion"), volume_ml = c(120, 350, 410))
ggplot(vols, aes(name, volume_ml, fill = name)) +
  geom_col() +
  scale_fill_lesion()
```
