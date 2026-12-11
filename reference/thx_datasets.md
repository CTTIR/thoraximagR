# Chest Imaging Datasets for Research and Teaching

A catalogue of chest CT, chest X-ray and tabular datasets that are
useful for developing, validating and teaching the analysis of thoracic
injuries: pneumothorax, pleural effusion and rib fracture sets,
normal-anatomy CT with organ masks and DICOM sources. No open CT dataset
with masks of pneumothorax, haemothorax or pulmonary contusion exists
(December 2026); the synthetic phantoms of the package fill that gap for
teaching. It records for each dataset the modality, size, labels,
clinical variables, how to get access and the licence.

## Usage

``` r
thx_datasets(modality = NULL, open_only = FALSE)
```

## Arguments

- modality:

  Character or `NULL`. Keep datasets whose `modality` contains this text
  (case-insensitive), e.g. `"CT"` or `"pneumothorax"`.

- open_only:

  Logical. Keep only datasets that can be downloaded without
  registration. Default `FALSE`.

## Value

Tibble with columns `id`, `name`, `modality`, `n`, `labels`, `clinical`,
`access`, `licence`, `use_academic`, `redistributable`, `url`, `doi`,
`download_url`, `download_size_mb` and `notes`.

## Details

Two columns help to decide what a dataset can be used for:
`use_academic` (research and teaching at an academic institution is
allowed, possibly after registration or an agreement) and
`redistributable` (the licence allows sharing copies, e.g. in course
material; `TRUE` only for CC0 and CC BY). Always read the licence on the
dataset's page: the catalogue summarises it as of December 2026.

## See also

[`download_dataset()`](https://cttir.github.io/thoraximagR/reference/download_dataset.md)

## Examples

``` r
thx_datasets()
#> # A tibble: 19 × 15
#>    id           name  modality n     labels clinical access licence use_academic
#>    <chr>        <chr> <chr>    <chr> <chr>  <chr>    <chr>  <chr>   <lgl>       
#>  1 chestpathct… Ches… CT       20 s… case-… none     open   CC0     TRUE        
#>  2 chestpathct… Ches… CT       14 s… case-… none     open   CC0     TRUE        
#>  3 chestpathct… Ches… CT       16 s… case-… none     open   CC0     TRUE        
#>  4 totalseg-ef… Tota… CT       600 … voxel… none     open   CC BY … TRUE        
#>  5 totalseg-v2… Tota… CT       102 … voxel… age, se… open   CC BY … TRUE        
#>  6 totalseg-v2  Tota… CT       1228… voxel… age, sex open   CC BY … TRUE        
#>  7 ptx-498      PTX-… CXR      498 … pixel… none     open   CC BY … TRUE        
#>  8 chestx-det   Ches… CXR      3578… polyg… none     open   Apache… TRUE        
#>  9 idc-nlst-to… NLST… CT (DIC… 2619… autom… limited  open … CC BY … TRUE        
#> 10 plethora     PleT… CT (DIC… 402 … effus… clinica… open … CC BY-… TRUE        
#> 11 ribfrac      RibF… CT       660 … insta… none     open   CC BY-… TRUE        
#> 12 ribseg       RibS… CT       660 … voxel… none     open   CC BY-… TRUE        
#> 13 siim-acr-ptx SIIM… CXR (DI… abou… pneum… none     accou… compet… TRUE        
#> 14 vindr-cxr    VinD… CXR (DI… 1800… boxes… age, sex crede… Physio… TRUE        
#> 15 candid-ptx   CAND… CXR (DI… 1923… masks… none     ethic… data u… TRUE        
#> 16 rsna-ratic   RSNA… CT (DIC… more… abdom… none     reque… non-co… TRUE        
#> 17 ct-rate      CT-R… CT       2569… repor… age, sex accou… CC BY-… TRUE        
#> 18 lidc-idri    LIDC… CT (DIC… 1010… nodul… none     open … CC BY … TRUE        
#> 19 nexus-chest… NEXU… tabular  blun… chest… yes      open … CC0     TRUE        
#> # ℹ 6 more variables: redistributable <lgl>, url <chr>, doi <chr>,
#> #   download_url <chr>, download_size_mb <dbl>, notes <chr>
thx_datasets(modality = "CXR")[, c("id", "n", "licence")]
#> # A tibble: 5 × 3
#>   id           n                  licence                                       
#>   <chr>        <chr>              <chr>                                         
#> 1 ptx-498      498 images         CC BY 4.0                                     
#> 2 chestx-det   3578 images        Apache-2.0 (annotations); NIH terms (images)  
#> 3 siim-acr-ptx about 12000 images competition terms                             
#> 4 vindr-cxr    18000 images       PhysioNet Credentialed Health Data License 1.…
#> 5 candid-ptx   19237 images       data use agreement                            
thx_datasets(open_only = TRUE)$id
#>  [1] "chestpathct5-ptx"   "chestpathct5-rib"   "chestpathct5-fluid"
#>  [4] "totalseg-effusion"  "totalseg-v2-small"  "totalseg-v2"       
#>  [7] "ptx-498"            "chestx-det"         "idc-nlst-totalseg" 
#> [10] "plethora"           "ribfrac"            "ribseg"            
#> [13] "lidc-idri"          "nexus-chest-ct"    
```
