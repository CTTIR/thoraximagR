# Pneumothorax Size by the Collins Formula

Percentage size of a pneumothorax from three interpleural distances on
an erect posteroanterior chest radiograph (Collins et al. 1995): \\4.2 +
4.7 (A + B + C)\\, with A the distance at the apex and B and C the
distances at the midpoints of the upper and lower halves of the
collapsed lung, all in cm. The formula was derived from 20
pneumothoraces; results above 100 % mean the distances are outside its
range.

## Usage

``` r
ptx_size_collins(a_cm, b_cm, c_cm)
```

## Arguments

- a_cm, b_cm, c_cm:

  Numeric. Interpleural distances in cm.

## Value

Numeric vector, pneumothorax size in percent of the hemithorax.

## References

Collins CD, Lopez A, Mathie A, Wood V, Jackson JE, Roddie ME (1995).
Quantification of pneumothorax size on chest radiographs using
interpleural distances: regression analysis based on volume measurements
from helical CT. *American Journal of Roentgenology* 165(5):1127-1130.
[doi:10.2214/ajr.165.5.7572489](https://doi.org/10.2214/ajr.165.5.7572489)

## Examples

``` r
ptx_size_collins(a_cm = 3, b_cm = 2, c_cm = 1)
#> [1] 32.4
```
