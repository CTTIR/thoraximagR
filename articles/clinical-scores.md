# Clinical scores: oxygenation, ARDS and survival

The Zenodo DOI `10.5281/zenodo.25522742` is reserved for `thoraximagR`
and will resolve after publication.

``` r

library(thoraximagR)
library(ggplot2)
```

The scores used in thoracic trauma research are derived from several
sources: blood gases, ventilator settings, injury coding and vital
signs. Every function here is vectorised, checks its input, and cites
its definition in the help page. Values that are impossible (a negative
PaO2, an SpO2 written as a fraction) are refused rather than silently
scored.

## Oxygenation

``` r

pf <- pf_ratio(pao2 = c(95, 70, 55, 9.5), fio2 = c(0.4, 50, 0.8, 0.4),
               unit = c("mmHg"))
pf
#> [1] 237.50 140.00  68.75  23.75
sf_ratio(spo2 = c(94, 90), fio2 = c(0.4, 0.6))
#> [1] 235 150
```

FiO2 may be a fraction or a percentage.

## ARDS: Berlin and global definitions

The global definition of Matthay et al. (2024) grades intubated patients
by P/F or S/F, and recognises ARDS without grading in patients on
high-flow oxygen or non-invasive ventilation, and in resource-limited
settings from S/F alone. Without the required support, the definition
does not apply and the result is `NA`:

``` r

ards_berlin(pf = c(320, 250, 150, 80))
#> [1] none     mild     moderate severe  
#> Levels: none < mild < moderate < severe

ards_global(
  pf = c(150, 150, 150, NA),
  sf = c(NA, NA, NA, 280), spo2 = c(NA, NA, NA, 94),
  setting = c("intubated", "non_intubated", "non_intubated", "resource_limited"),
  flow = c(NA, 40, NA, NA)
)
#> [1] moderate ARDS     <NA>     ARDS    
#> Levels: none mild moderate severe ARDS
```

The third patient is not on high-flow oxygen or CPAP, so no statement is
made.

## Murray score and SOFA

``` r

murray_lis(quadrants = 3, pf = 120, peep = 12, compliance = 25)
#> [1] 3
sofa_respiratory(pf = c(350, 250, 180, 90), support = c(FALSE, FALSE, TRUE, TRUE))
#> [1] 1 2 3 4
sofa_respiratory(pf = c(350, 250, 180, 90), support = c(FALSE, FALSE, TRUE, TRUE),
                 version = "sofa2")
#> [1] 0 1 2 3
```

## Blast lung injury

Blast is one mechanism of thoracic injury. The classification of Pizov
et al. (1999) grades primary blast lung injury from P/F, the
radiographic pattern and air leak:

``` r

blast_lung_severity(pf = c(250, 150, 150, 50),
                    infiltrates = c("localised", "diffuse", "bilateral_diffuse", NA),
                    bronchopleural_fistula = c("no", "no", "yes", "no"))
#> [1] mild     moderate severe   severe  
#> Levels: mild < moderate < severe
```

## Injury severity and survival

ISS and NISS are based on AIS severities (the digit following the point
in an AIS code). The AIS dictionary itself is not included in the
package. The Revised Trauma Score and TRISS add physiology and age:

``` r

pts <- data.frame(id = c("P1", "P2", "P3"),
                  head_neck = c(0, 3, 2), face = c(1, 0, 0), chest = c(4, 3, 5),
                  abdomen = c(2, 0, 3), extremities = c(3, 2, 2), external = c(1, 1, 0))
pts$iss <- iss(pts)
pts$rts <- rts(gcs = c(15, 9, 6), sbp = c(120, 85, 70), rr = c(18, 28, 8))
pts$ps <- triss(pts$rts, pts$iss, age = c(34, 61, 72), mechanism = "blunt")
pts[, c("id", "iss", "rts", "ps")]
#>   id iss    rts         ps
#> 1 P1  29 7.8408 0.98217311
#> 2 P2  22 6.1714 0.74042606
#> 3 P3  38 3.9204 0.08875191
```

``` r

grid <- expand.grid(iss = seq(1, 75, 1), rts = c(4, 6, 7.84))
grid$ps <- triss(grid$rts, grid$iss, age = 40)
ggplot(grid, aes(iss, ps, colour = factor(rts))) +
  geom_line(linewidth = 1) +
  labs(x = "Injury Severity Score", y = "Probability of survival (TRISS)",
       colour = "RTS") +
  theme_thx()
```

![](clinical-scores_files/figure-html/triss-plot-1.png)

The MTOS coefficients (Champion et al. 1990) are the default; the
revised coefficients or a named vector of local coefficients can be
passed through `coefficients`.
