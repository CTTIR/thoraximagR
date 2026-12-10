# Getting started: measuring thoracic injuries on CT

``` r

library(thoraximagR)
library(ggplot2)
```

This vignette walks through one synthetic chest CT with several injuries
and turns it into the numbers a thoracic trauma study reports.
Everything runs in R; no external tool and no patient data is needed.

## The phantom

`thx_example("chest_trauma")` is a CT drawn from geometric shapes with a
right anterior pneumothorax, a left haemothorax, a contusion of the left
lower lobe with a laceration, fractures of left ribs 5 to 7,
pneumomediastinum and subcutaneous emphysema. Each injury is labelled in
a mask (see
[`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)),
and a lung mask holds the right (1) and left (2) lung.

``` r

ct <- thx_example("chest_trauma")
mask <- thx_example("chest_trauma", "mask")
lungs <- thx_example("chest_trauma", "lungs")

if (requireNamespace("patchwork", quietly = TRUE)) {
  patchwork::wrap_plots(
    plot_slice(ct, slice = 18, window = "lung"),
    plot_slice(ct, mask, slice = 18, window = "lung"),
    ncol = 2
  )
} else {
  plot_slice(ct, mask, slice = 18, window = "lung")
}
```

![](getting-started_files/figure-html/slices-1.png)

The same slice in the mediastinal window shows the haemothorax as fluid
and the contusion as a dense area within the lung:

``` r

plot_slice(ct, slice = 18, window = "mediastinum")
```

![](getting-started_files/figure-html/mediastinum-1.png)

## Injury volumes

[`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md)
counts the voxels of each label and converts them to millilitres with
the voxel size of the image:

``` r

vols <- lesion_volumes(mask)
vols
#> # A tibble: 7 × 6
#>   label name         n_voxels volume_ml n_components largest_ml
#>   <int> <chr>           <int>     <dbl>        <int>      <dbl>
#> 1     1 PTX              8598    464.              1     464.  
#> 2     2 HTX              9730    525.              1     525.  
#> 3     3 contusion       12785    690.              1     690.  
#> 4     4 laceration         78      4.21            1       4.21
#> 5     5 rib fracture      264     14.3             6       2.7 
#> 6     6 PM                 52      2.81            1       2.81
#> 7     7 SCE               858     46.3             1      46.3
plot_lesion_volumes(vols)
```

![](getting-started_files/figure-html/volumes-1.png)

The phantom’s ground truth is in
[`thx_example_truth()`](https://cttir.github.io/thoraximagR/reference/thx_example.md),
so the measurement can be checked:

``` r

truth <- thx_example_truth("volumes")
truth[truth$phantom == "chest_trauma", ]
#> # A tibble: 9 × 3
#>   phantom      structure    volume_ml
#>   <chr>        <chr>            <dbl>
#> 1 chest_trauma PTX             464.  
#> 2 chest_trauma HTX             525.  
#> 3 chest_trauma contusion       690.  
#> 4 chest_trauma laceration        4.21
#> 5 chest_trauma rib fracture     14.3 
#> 6 chest_trauma PM                2.81
#> 7 chest_trauma SCE              46.3 
#> 8 chest_trauma right lung     1539.  
#> 9 chest_trauma left lung      1488.
```

## Lung aeration and contusion

Quantitative lung CT splits the lung by attenuation into hyperinflated,
normally aerated, poorly aerated and non-aerated compartments:

``` r

aer <- lung_aeration(ct, lungs, by_label = TRUE)
aer$side <- c("1" = "right lung", "2" = "left lung")[as.character(aer$label)]
ggplot(aer, aes(side, percent, fill = compartment)) +
  geom_col() +
  labs(x = NULL, y = "Share of lung volume (%)", fill = NULL) +
  theme_thx()
```

![](getting-started_files/figure-html/aeration-1.png)

The left lung’s poorly aerated share is the contusion. Contusion volume
in percent of total lung volume is the measure behind the CT grades of
Wagner et al. (1988) and the severity threshold of Miller et al. (2001).
With a contusion mask:

``` r

contusion_percent(ct, lungs, mask, method = "mask", label = 3)
#> # A tibble: 1 × 8
#>   method hu_from hu_to lung_ml contusion_ml percent grade_wagner severe_miller
#>   <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl> <ord>        <lgl>        
#> 1 mask        NA    NA   3027.         690.    22.8 II           TRUE
```

Without a mask, attenuation gives a crude surrogate. The HU range is a
choice that must be reported, because it also counts atelectasis and
aspiration:

``` r

contusion_percent(ct, lungs, method = "hu", hu_range = c(-500, 100))
#> # A tibble: 1 × 8
#>   method hu_from hu_to lung_ml contusion_ml percent grade_wagner severe_miller
#>   <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl> <ord>        <lgl>        
#> 1 hu        -500   100   3027.         690.    22.8 II           TRUE
```

## Rib fractures

Rib fractures are recorded as one row per fracture site, by a reader or
from fracture masks. The phantom’s table:

``` r

fx <- thx_example_truth("fractures")
fx
#> # A tibble: 6 × 5
#>   pat_id       side    rib area     displaced
#>   <chr>        <chr> <dbl> <chr>    <lgl>    
#> 1 chest_trauma left      5 lateral  TRUE     
#> 2 chest_trauma left      5 anterior FALSE    
#> 3 chest_trauma left      6 lateral  TRUE     
#> 4 chest_trauma left      6 anterior FALSE    
#> 5 chest_trauma left      7 lateral  TRUE     
#> 6 chest_trauma left      7 anterior FALSE
rib_summary(fx)
#> # A tibble: 1 × 7
#>   pat_id       n_fractures n_ribs bilateral first_rib all_areas n_displaced
#>   <chr>              <int>  <int> <lgl>     <lgl>     <lgl>           <int>
#> 1 chest_trauma           6      3 FALSE     FALSE     FALSE               3
flail_segment(fx)
#> # A tibble: 1 × 4
#>   pat_id       flail_left flail_right flail
#>   <chr>        <lgl>      <lgl>       <lgl>
#> 1 chest_trauma TRUE       FALSE       TRUE
ribscore(fx)
#> # A tibble: 1 × 8
#>   pat_id       six_or_more bilateral flail three_displaced first_rib all_areas
#>   <chr>        <lgl>       <lgl>     <lgl> <lgl>           <lgl>     <lgl>    
#> 1 chest_trauma TRUE        FALSE     TRUE  TRUE            FALSE     FALSE    
#> # ℹ 1 more variable: ribscore <int>
```

Three adjacent ribs broken in two places make a flail segment, so three
criteria of the RibScore are met: six or more fractures, flail chest and
three or more displaced fractures.

## Pleural space

Bedside formulas can be compared with the volume measured from the mask.
The Mergo formula for pleural fluid on CT uses the greatest depth and
length of the collection:

``` r

htx_ml <- vols$volume_ml[vols$name == "HTX"]
c(mask = htx_ml, mergo = htx_volume_mergo(depth_cm = 5, length_cm = 21))
#>   mask  mergo 
#> 525.42 525.00
ptx_size_bts(rim_cm = 2.5)
#> [1] large
#> Levels: small large
```

## Respiratory failure and blast lung injury

Oxygenation indices feed the ARDS definitions and the blast lung injury
classification of Pizov et al. (1999):

``` r

pf <- pf_ratio(pao2 = c(95, 70, 55), fio2 = c(0.4, 0.5, 0.8))
pf
#> [1] 237.50 140.00  68.75
ards_berlin(pf)
#> [1] mild     moderate severe  
#> Levels: none < mild < moderate < severe
ards_global(pf = pf)
#> [1] mild     moderate severe  
#> Levels: none < mild < moderate < severe
blast_lung_severity(pf, infiltrates = c("localised", "diffuse", "bilateral_diffuse"))
#> [1] mild     moderate moderate
#> Levels: mild < moderate < severe
```

## Injury severity

The Injury Severity Score takes the highest AIS severity per body
region; the New Injury Severity Score the three most severe injuries
anywhere:

``` r

pts <- data.frame(head_neck = 0, face = 0, chest = 4, abdomen = 2,
                  extremities = 3, external = 1)
iss(pts)
#> [1] 29
niss(data.frame(a1 = 4, a2 = 3, a3 = 3, a4 = 2))
#> [1] 34
```
