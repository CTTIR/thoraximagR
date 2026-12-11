# Label Schemes

Label values and names used by `thoraximagR`.

## Usage

``` r
thx_labels(scheme = c("thoraximagR", "lungs", "lobes", "anatomy"))
```

## Arguments

- scheme:

  Character. `"thoraximagR"` (default), `"lungs"`, `"lobes"` or
  `"anatomy"`.

## Value

Tibble with `label` (integer), `name` (short name) and `description`
(`"anatomy"` also `group`, `colour` and `source`).

## Details

- `"thoraximagR"`: injury classes of the example phantoms and of manual
  segmentations made for the package. 1 PTX (pneumothorax), 2 HTX
  (haemothorax or other pleural fluid), 3 contusion (pulmonary
  contusion), 4 laceration (pulmonary laceration, including pneumatocele
  and haematoma within it), 5 rib fracture (fracture site), 6 PM
  (pneumomediastinum), 7 SCE (subcutaneous emphysema).

- `"lungs"`: 1 right lung, 2 left lung (the lung masks of the phantoms).

- `"lobes"`: 1 right upper, 2 right middle, 3 right lower, 4 left upper,
  5 left lower lobe.

- `"anatomy"`: the structures of the anatomy example
  ([`thx_example()`](https://cttir.github.io/thoraximagR/reference/thx_example.md)
  `"thorax_anatomy"`): 1-5 lung lobes as above, 6 heart, 7 aorta, 8
  trachea, 9 sternum, 10/11 right/left clavicle, 12/13 right/left
  scapula, 14 thoracic spine (T1-T12), 21-32 right ribs 1-12, 41-52 left
  ribs 1-12. Column `source` names the TotalSegmentator masks each label
  is built from, `group` the structure group and `colour` a display
  colour.

Segmentations from other tools use their own values: pass a matching
tibble with columns `label` and `name` instead.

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
thx_labels("lungs")
#> # A tibble: 2 × 3
#>   label name       description
#>   <int> <chr>      <chr>      
#> 1     1 right lung Right lung 
#> 2     2 left lung  Left lung  
head(thx_labels("anatomy"), 15)
#> # A tibble: 15 × 6
#>    label name           description               group           colour  source
#>    <int> <chr>          <chr>                     <chr>           <chr>   <chr> 
#>  1     1 RUL            Right upper lobe          lung            #9CC9E8 lung_…
#>  2     2 RML            Right middle lobe         lung            #B9DAF0 lung_…
#>  3     3 RLL            Right lower lobe          lung            #7DB4DC lung_…
#>  4     4 LUL            Left upper lobe           lung            #A8C8EE lung_…
#>  5     5 LLL            Left lower lobe           lung            #86AEE0 lung_…
#>  6     6 heart          Heart                     mediastinum     #C8463C heart 
#>  7     7 aorta          Aorta                     mediastinum     #E06A4E aorta 
#>  8     8 trachea        Trachea                   mediastinum     #6FA8C8 trach…
#>  9     9 sternum        Sternum                   sternum         #EFE6D2 stern…
#> 10    10 clavicle R     Right clavicle            shoulder girdle #E6DAC0 clavi…
#> 11    11 clavicle L     Left clavicle             shoulder girdle #E6DAC0 clavi…
#> 12    12 scapula R      Right scapula             shoulder girdle #D8C9A8 scapu…
#> 13    13 scapula L      Left scapula              shoulder girdle #D8C9A8 scapu…
#> 14    14 thoracic spine Thoracic vertebrae T1-T12 spine           #CDBD9C verte…
#> 15    21 rib R1         Right rib 1               rib             #F2EAD8 rib_r…
```
