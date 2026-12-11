# Example Chest CT Phantoms and Thoracic Anatomy

`thoraximagR` ships two synthetic chest CTs for teaching and examples,
drawn from geometric shapes (no patient data, no third-party images) on
a 3 x 3 x 6 mm grid, and a label map of real thoracic anatomy:

## Usage

``` r
thx_example(
  name = c("chest_trauma", "chest_normal", "thorax_anatomy"),
  what = c("image", "mask", "lungs")
)

thx_example_truth(table = c("volumes", "fractures", "scores"))
```

## Arguments

- name:

  Character. `"chest_trauma"`, `"chest_normal"` or `"thorax_anatomy"`.

- what:

  Character. `"image"` (the CT in HU), `"mask"` (injury labels) or
  `"lungs"` (lung mask). Only `"image"` for `"thorax_anatomy"`.

- table:

  Character. `"volumes"`, `"fractures"` or `"scores"`.

## Value

`thx_example()`: path to a NIfTI file. `thx_example_truth()`: a tibble.

## Details

|  |  |
|----|----|
| Name | Findings |
| `chest_normal` | normal chest: lungs, heart, spine, sternum, ribs 2-11 |
| `thorax_anatomy` | label map of 38 structures of a real adult thorax (lung lobes, ribs 1-12 on both sides, sternum, clavicles, scapulae, thoracic spine, heart, aorta, trachea) at 3 mm, see [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md) `"anatomy"` |
| `chest_trauma` | right anterior pneumothorax; left haemothorax; left lower lobe contusion with a laceration; fractures of left ribs 5-7, each broken laterally (displaced) and anteriorly (a flail segment); pneumomediastinum; subcutaneous emphysema |

Every phantom comes with an injury label map (`"mask"`, see
[`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md))
and a lung mask (`"lungs"`: 1 right, 2 left lung; contused lung counts
as lung, pneumothorax and pleural fluid do not). `thx_example_truth()`
gives the ground truth: volumes, the fracture table as a reader would
record it, and the expected scores. The script that builds the phantoms
is in the package source (`data-raw/make_chest_phantom.R`).

The anatomy example holds segmentation masks only (no CT intensities) of
case s0511 of the TotalSegmentator v2 small subset (Wasserthal et al.
2023), licensed CC BY 4.0, merged and resampled to 3 mm by
`data-raw/make_thorax_anatomy.R`. It is meant for the 3D and anatomy
figures, e.g. with
[`injury_mesh()`](https://cttir.github.io/thoraximagR/reference/injury_mesh.md).

## References

Wasserthal J, Breit HC, Meyer MT, et al. (2023). TotalSegmentator:
robust segmentation of 104 anatomic structures in CT images. *Radiology:
Artificial Intelligence* 5(5):e230024.
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024) . Data:
[doi:10.5281/zenodo.10047263](https://doi.org/10.5281/zenodo.10047263) .

## Examples

``` r
ct <- thx_example("chest_trauma")
read_image(ct)
#> <thx_image> 128 x 96 x 48 voxels of 3 x 3 x 6 mm; values -1024 to 647
#> File:
#> /home/runner/work/_temp/Library/thoraximagR/extdata/phantom/chest_trauma.nii.gz
thx_example_truth("volumes")
#> # A tibble: 18 × 3
#>    phantom      structure    volume_ml
#>    <chr>        <chr>            <dbl>
#>  1 chest_normal PTX               0   
#>  2 chest_normal HTX               0   
#>  3 chest_normal contusion         0   
#>  4 chest_normal laceration        0   
#>  5 chest_normal rib fracture      0   
#>  6 chest_normal PM                0   
#>  7 chest_normal SCE               0   
#>  8 chest_normal right lung     2004.  
#>  9 chest_normal left lung      1642.  
#> 10 chest_trauma PTX             464.  
#> 11 chest_trauma HTX             525.  
#> 12 chest_trauma contusion       690.  
#> 13 chest_trauma laceration        4.21
#> 14 chest_trauma rib fracture     17.1 
#> 15 chest_trauma PM                2.81
#> 16 chest_trauma SCE              46.3 
#> 17 chest_trauma right lung     1539.  
#> 18 chest_trauma left lung      1488.  
thx_example_truth("fractures")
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
```
