# Package index

## Images

- [`read_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md)
  [`as_thx_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md)
  [`write_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md)
  : Read, Create and Write Images
- [`reorient_ras()`](https://cttir.github.io/thoraximagR/reference/reorient_ras.md)
  : Reorient an Image to RAS Storage
- [`voxel_to_world()`](https://cttir.github.io/thoraximagR/reference/voxel_to_world.md)
  [`world_to_voxel()`](https://cttir.github.io/thoraximagR/reference/voxel_to_world.md)
  : Convert Between Voxel and World Coordinates

## Lung CT

- [`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md)
  : Lung Aeration Compartments on CT
- [`lung_density()`](https://cttir.github.io/thoraximagR/reference/lung_density.md)
  : Lung Attenuation Summary
- [`thoracic_summary()`](https://cttir.github.io/thoraximagR/reference/thoracic_summary.md)
  : One-Scan Thoracic Imaging Summary
- [`mask_area()`](https://cttir.github.io/thoraximagR/reference/mask_area.md)
  : Area of a Two-Dimensional Mask
- [`contusion_percent()`](https://cttir.github.io/thoraximagR/reference/contusion_percent.md)
  : Pulmonary Contusion Volume in Percent of Lung Volume
- [`lung_label_map()`](https://cttir.github.io/thoraximagR/reference/lung_label_map.md)
  : Build a Lung or Lobe Label Map from TotalSegmentator Masks

## Injury volumes

- [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)
  : Label Schemes
- [`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md)
  : Lesion Volumes from a Label Map
- [`label_components()`](https://cttir.github.io/thoraximagR/reference/label_components.md)
  : Label Connected Components
- [`clean_lesion_mask()`](https://cttir.github.io/thoraximagR/reference/clean_lesion_mask.md)
  : Clean a Lesion Mask
- [`segmentation_agreement()`](https://cttir.github.io/thoraximagR/reference/segmentation_agreement.md)
  : Agreement Between Two Segmentations

## Rib fractures

- [`rib_summary()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md)
  [`flail_segment()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md)
  [`ribscore()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md)
  : Rib Fracture Summary, Flail Segments and RibScore
- [`cwis_displacement()`](https://cttir.github.io/thoraximagR/reference/cwis_displacement.md)
  : Rib Fracture Displacement by the CWIS Taxonomy

## Scores and formulas

- [`contusion_grade_wagner()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md)
  [`contusion_severe_miller()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md)
  : Pulmonary Contusion Grade from CT Volume
- [`chest_trauma_score()`](https://cttir.github.io/thoraximagR/reference/chest_trauma_score.md)
  : Chest Trauma Score
- [`iss()`](https://cttir.github.io/thoraximagR/reference/iss.md)
  [`niss()`](https://cttir.github.io/thoraximagR/reference/iss.md) :
  Injury Severity Score and New Injury Severity Score
- [`rts()`](https://cttir.github.io/thoraximagR/reference/rts.md)
  [`triss()`](https://cttir.github.io/thoraximagR/reference/rts.md) :
  Revised Trauma Score and TRISS
- [`ptx_light_index()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md)
  [`ptx_size_bts()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md)
  [`ptx_size_accp()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md)
  [`htx_volume_mergo()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md)
  : Pleural Space: Size Rules and Volume Formulas
- [`ptx_size_collins()`](https://cttir.github.io/thoraximagR/reference/ptx_size_collins.md)
  : Pneumothorax Size by the Collins Formula
- [`pf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md)
  [`sf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md)
  : Oxygenation Indices
- [`ards_berlin()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md)
  [`ards_global()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md)
  : ARDS Severity: Berlin and Global Definitions
- [`murray_lis()`](https://cttir.github.io/thoraximagR/reference/murray_lis.md)
  : Murray Lung Injury Score
- [`sofa_respiratory()`](https://cttir.github.io/thoraximagR/reference/sofa_respiratory.md)
  : Respiratory Component of the SOFA and SOFA-2 Scores
- [`blast_lung_severity()`](https://cttir.github.io/thoraximagR/reference/blast_lung_severity.md)
  : Blast Lung Injury Severity (Pizov Classification)

## DICOM

- [`read_dicom_header()`](https://cttir.github.io/thoraximagR/reference/read_dicom_header.md)
  [`dicom_value()`](https://cttir.github.io/thoraximagR/reference/read_dicom_header.md)
  : Read a DICOM Header in R
- [`extract_dicom_metadata()`](https://cttir.github.io/thoraximagR/reference/extract_dicom_metadata.md)
  : Extract DICOM Header Metadata
- [`anonymize_dicom()`](https://cttir.github.io/thoraximagR/reference/anonymize_dicom.md)
  : Anonymise DICOM Files
- [`convert_batch()`](https://cttir.github.io/thoraximagR/reference/convert_batch.md)
  : Batch Convert DICOM to NIfTI
- [`convert_dcm2niix()`](https://cttir.github.io/thoraximagR/reference/convert_dcm2niix.md)
  : Convert DICOM to NIfTI

## Quality control

- [`create_qc_log()`](https://cttir.github.io/thoraximagR/reference/create_qc_log.md)
  : Create a QC Segmentation Log
- [`update_qc_log()`](https://cttir.github.io/thoraximagR/reference/update_qc_log.md)
  : Update a QC Log
- [`validate_qc_log()`](https://cttir.github.io/thoraximagR/reference/validate_qc_log.md)
  : Validate a QC Log
- [`integrity_summary()`](https://cttir.github.io/thoraximagR/reference/integrity_summary.md)
  : Print Data Integrity Summary

## Plots

- [`plot_slice()`](https://cttir.github.io/thoraximagR/reference/plot_slice.md)
  : Plot an Image Slice with an Optional Lesion Mask
- [`plot_projection()`](https://cttir.github.io/thoraximagR/reference/plot_projection.md)
  : Projection Images: MinIP, MIP and Mean
- [`plot_aeration_map()`](https://cttir.github.io/thoraximagR/reference/plot_aeration_map.md)
  : Aeration Map of a CT Slice
- [`plot_hu_histogram()`](https://cttir.github.io/thoraximagR/reference/plot_hu_histogram.md)
  : Attenuation Histogram of the Lungs
- [`plot_rib_chart()`](https://cttir.github.io/thoraximagR/reference/plot_rib_chart.md)
  : Rib Fracture Chart
- [`plot_lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/plot_lesion_volumes.md)
  : Plot Lesion Volumes
- [`pal_lesion()`](https://cttir.github.io/thoraximagR/reference/pal_lesion.md)
  [`scale_colour_lesion()`](https://cttir.github.io/thoraximagR/reference/pal_lesion.md)
  [`scale_fill_lesion()`](https://cttir.github.io/thoraximagR/reference/pal_lesion.md)
  : Lesion Colour Palette and Scales
- [`theme_thx()`](https://cttir.github.io/thoraximagR/reference/theme_thx.md)
  : Publication Theme

## 3D and interactive

- [`injury_mesh()`](https://cttir.github.io/thoraximagR/reference/injury_mesh.md)
  : Surface Meshes of Injuries and Thoracic Structures
- [`plot_injury_3d()`](https://cttir.github.io/thoraximagR/reference/plot_injury_3d.md)
  : Draw a Shaded Static View of Surface Meshes
- [`view_3d()`](https://cttir.github.io/thoraximagR/reference/view_3d.md)
  : Rotate Surface Meshes Interactively
- [`view_thorax()`](https://cttir.github.io/thoraximagR/reference/view_thorax.md)
  : Explore Linked Slices and 3D Surfaces Offline

## Teaching and data

- [`thx_example()`](https://cttir.github.io/thoraximagR/reference/thx_example.md)
  [`thx_example_truth()`](https://cttir.github.io/thoraximagR/reference/thx_example.md)
  : Example Chest CT Phantoms and Thoracic Anatomy
- [`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md)
  : Chest Imaging Datasets for Research and Teaching
- [`download_dataset()`](https://cttir.github.io/thoraximagR/reference/download_dataset.md)
  : Download an Open Dataset
- [`thx_cache_dir()`](https://cttir.github.io/thoraximagR/reference/thx_cache_dir.md)
  : Cache Folder of thoraximagR

## Tools

- [`totalseg_chest()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md)
  [`totalseg_effusion()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md)
  [`lungmask_segment()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md)
  : Segment the Chest with TotalSegmentator or lungmask
- [`check_totalseg()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)
  [`check_lungmask()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)
  [`check_dcm2niix()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)
  [`check_pydicom()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)
  [`thx_tools()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)
  : Check Whether the External Tools Are Installed
- [`thx_python()`](https://cttir.github.io/thoraximagR/reference/thx_python.md)
  : Optional Python Packages

## Package

- [`thoraximagR`](https://cttir.github.io/thoraximagR/reference/thoraximagR-package.md)
  [`thoraximagR-package`](https://cttir.github.io/thoraximagR/reference/thoraximagR-package.md)
  : thoraximagR: Thoracic Injury Analysis: Chest CT Measures, Scores and
  Formulas
