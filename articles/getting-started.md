# Getting started: measuring thoracic injuries on CT

The Zenodo DOI `10.5281/zenodo.25522742` is reserved for `thoraximagR`
and will resolve after publication.

``` r

library(thoraximagR)
library(ggplot2)
```

The quantitative assessment of thoracic trauma is illustrated using a
single synthetic chest CT with several injuries. Everything runs in R;
no external tool and no patient data is needed.

## The phantom

`thx_example("chest_trauma")` is a CT drawn from geometric shapes with a
right anterior pneumothorax, a left haemothorax, a contusion of the left
lower lobe (consolidated at its core, ground glass at its rim) with a
laceration, fractures of left ribs 5 to 7 and right rib 9,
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
#> 5     5 rib fracture      316     17.1             7       2.81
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
#> 5 chest_trauma rib fracture     17.1 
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
aer[, c("lung", "compartment", "volume_ml", "percent")]
#> # A tibble: 8 × 4
#>   lung       compartment      volume_ml percent
#>   <chr>      <chr>                <dbl>   <dbl>
#> 1 right lung hyperinflated        128.     8.29
#> 2 right lung normally aerated    1412.    91.7 
#> 3 right lung poorly aerated         0      0   
#> 4 right lung non-aerated            0      0   
#> 5 left lung  hyperinflated         72.8    4.90
#> 6 left lung  normally aerated     725.    48.7 
#> 7 left lung  poorly aerated       662.    44.5 
#> 8 left lung  non-aerated           27.5    1.85
ggplot(aer, aes(lung, percent, fill = compartment)) +
  geom_col() +
  scale_fill_manual(values = c("hyperinflated" = "#4DABF7",
                               "normally aerated" = "#69DB7C",
                               "poorly aerated" = "#FFA94D",
                               "non-aerated" = "#F03E3E")) +
  labs(x = NULL, y = "Share of lung volume (%)", fill = NULL) +
  theme_thx()
```

![](getting-started_files/figure-html/aeration-1.png)

The aeration map shows where the compartments lie, and the attenuation
histogram how the left lung’s contusion shifts its distribution towards
0 HU:

``` r

plot_aeration_map(ct, lungs)
```

![](getting-started_files/figure-html/aeration-map-1.png)

``` r

plot_hu_histogram(ct, lungs, by_label = TRUE)
```

![](getting-started_files/figure-html/histogram-1.png)

The left lung’s poorly and non-aerated share is the contusion. Contusion
volume in percent of total lung volume is the measure behind the CT
grades of Wagner et al. (1988) and the severity threshold of Miller et
al. (2001). With a contusion mask:

``` r

contusion_percent(ct, lungs, mask, label = 3, by_label = TRUE)
#> # A tibble: 3 × 10
#>   lung       method hu_from hu_to lung_ml contusion_ml percent missing_ml
#>   <chr>      <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl>      <dbl>
#> 1 both       mask        NA    NA   3027.         690.    22.8          0
#> 2 right lung mask        NA    NA   1539.           0      0            0
#> 3 left lung  mask        NA    NA   1488.         690.    46.4          0
#> # ℹ 2 more variables: grade_wagner <ord>, severe_miller <lgl>
```

The mask holds several classes, so the contusion label (3) is named; the
grades apply to both lungs together.

Without a mask, attenuation gives a crude surrogate. The selected HU
range must be reported, as it also includes atelectasis and aspiration:

``` r

contusion_percent(ct, lungs, method = "hu", hu_range = c(-500, 100))
#> # A tibble: 1 × 10
#>   lung  method hu_from hu_to lung_ml contusion_ml percent missing_ml
#>   <chr> <chr>    <dbl> <dbl>   <dbl>        <dbl>   <dbl>      <dbl>
#> 1 both  hu        -500   100   3027.         690.    22.8          0
#> # ℹ 2 more variables: grade_wagner <ord>, severe_miller <lgl>
```

## Rib fractures

Rib fractures are recorded as one row per fracture site, by a reader or
from fracture masks. The phantom’s table:

``` r

fx <- thx_example_truth("fractures")
fx
#> # A tibble: 7 × 5
#>   pat_id       side    rib area      displaced
#>   <chr>        <chr> <dbl> <chr>     <lgl>    
#> 1 chest_trauma left      5 lateral   TRUE     
#> 2 chest_trauma left      5 anterior  FALSE    
#> 3 chest_trauma left      6 lateral   TRUE     
#> 4 chest_trauma left      6 anterior  FALSE    
#> 5 chest_trauma left      7 lateral   TRUE     
#> 6 chest_trauma left      7 anterior  FALSE    
#> 7 chest_trauma right     9 posterior FALSE
rib_summary(fx)
#> # A tibble: 1 × 11
#>   pat_id       n_fractures n_ribs n_ribs_left n_ribs_right n_segmental bilateral
#>   <chr>              <int>  <int>       <int>        <int>       <int> <lgl>    
#> 1 chest_trauma           7      4           3            1           3 TRUE     
#> # ℹ 4 more variables: first_rib <lgl>, all_areas <lgl>, n_displaced <int>,
#> #   n_displaced_min <int>
flail_segment(fx)
#> # A tibble: 1 × 4
#>   pat_id       flail_left flail_right flail
#>   <chr>        <lgl>      <lgl>       <lgl>
#> 1 chest_trauma TRUE       FALSE       TRUE
ribscore(fx)
#> # A tibble: 1 × 8
#>   pat_id       six_or_more bilateral flail three_displaced first_rib all_areas
#>   <chr>        <lgl>       <lgl>     <lgl> <lgl>           <lgl>     <lgl>    
#> 1 chest_trauma FALSE       TRUE      TRUE  TRUE            FALSE     TRUE     
#> # ℹ 1 more variable: ribscore <int>
```

Three adjacent ribs broken in two places make a flail segment. With the
fracture of right rib 9 the fractures are bilateral and lie in all three
areas. Four of the six RibScore criteria are met: only four distinct
ribs are fractured, and rib 1 is intact. Seven fracture sites do not
satisfy the six-fractured-ribs criterion. The chart shows the pattern at
a glance:

``` r

plot_rib_chart(fx)
```

![](getting-started_files/figure-html/rib-chart-1.png)

See
[`vignette("rib-fractures")`](https://cttir.github.io/thoraximagR/articles/rib-fractures.md)
for displacement, flail segments and the link to the Chest Trauma Score.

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
#> Levels: none mild moderate severe ARDS
blast_lung_severity(pf, infiltrates = c("localised", "diffuse", "bilateral_diffuse"))
#> [1] mild     moderate moderate
#> Levels: mild < moderate < severe
```

## Injury severity

The Injury Severity Score uses the highest AIS severity in each body
region. The New Injury Severity Score uses the three most severe
injuries irrespective of body region:

``` r

pts <- data.frame(head_neck = 0, face = 0, chest = 4, abdomen = 2,
                  extremities = 3, external = 1)
iss(pts)
#> [1] 29
niss(data.frame(a1 = 4, a2 = 3, a3 = 3, a4 = 2))
#> [1] 34
```

## Further reading

- [`vignette("rib-fractures")`](https://cttir.github.io/thoraximagR/articles/rib-fractures.md):
  fracture tables, displacement and rib scores.
- [`vignette("clinical-scores")`](https://cttir.github.io/thoraximagR/articles/clinical-scores.md):
  oxygenation, ARDS, SOFA, Murray, RTS and TRISS.
- The article *3D and interactive figures* on the package website shows
  surfaces, rotatable scenes and the offline slice viewer.
