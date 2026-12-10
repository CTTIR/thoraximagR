# Thoracic Injury Label Scheme

Label values and names of the injury classes used by `thoraximagR`: the
scheme of the example phantoms and of manual segmentations made for the
package. 1 PTX (pneumothorax), 2 HTX (haemothorax or other pleural
fluid), 3 contusion (pulmonary contusion), 4 laceration (pulmonary
laceration, including pneumatocele and haematoma within it), 5 rib
fracture (fracture site), 6 PM (pneumomediastinum), 7 SCE (subcutaneous
emphysema).

## Usage

``` r
thx_labels(scheme = "thoraximagR")
```

## Arguments

- scheme:

  Character. Only `"thoraximagR"` at present.

## Value

Tibble with `label` (integer), `name` (short name) and `description`.

## Details

Segmentations from other tools use their own values: pass a matching
tibble with columns `label` and `name` to
[`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md)
instead.

## Examples

``` r
thx_labels()
#> # A tibble: 7 × 3
#>   label name         description                       
#>   <int> <chr>        <chr>                             
#> 1     1 PTX          Pneumothorax                      
#> 2     2 HTX          Haemothorax or other pleural fluid
#> 3     3 contusion    Pulmonary contusion               
#> 4     4 laceration   Pulmonary laceration              
#> 5     5 rib fracture Rib fracture site                 
#> 6     6 PM           Pneumomediastinum                 
#> 7     7 SCE          Subcutaneous emphysema            
```
