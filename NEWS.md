# thoraximagR 0.1.0

First version.

* Lung CT: `lung_aeration()` (aeration compartments, gas volume, tissue mass) and `contusion_percent()` (by mask or by attenuation, with the Wagner and Miller grades).
* Rib fractures: `rib_summary()`, `flail_segment()` and `ribscore()` (Chapman et al. 2016) from a table of fracture sites.
* Scores and formulas: `chest_trauma_score()` (Pressley et al. 2012, as in the original abstract), `murray_lis()`, `sofa_respiratory()` (SOFA 1996 and SOFA-2 2025), `rts()`, `triss()` (MTOS 1990 and revised 1995 coefficients), `ptx_size_collins()`, `cwis_displacement()`, `contusion_grade_wagner()`, `contusion_severe_miller()`, `iss()`, `niss()`, `ptx_light_index()`, `ptx_size_bts()`, `ptx_size_accp()`, `htx_volume_mergo()`, `pf_ratio()`, `sf_ratio()`, `ards_berlin()`, `ards_global()` (2024 global definition) and `blast_lung_severity()` (Pizov et al. 1999).
* Injury label scheme `thx_labels()` and `lesion_volumes()` for pneumothorax, haemothorax, contusion, laceration, rib fracture, pneumomediastinum and subcutaneous emphysema.
* Two synthetic chest CT phantoms (`thx_example()`) with ground truth (`thx_example_truth()`).
* Catalogue of open chest datasets (`thx_datasets()`, `download_dataset()`).
* NIfTI and DICOM input in pure R, slice plots in lung, mediastinal and bone windows, QC log, and checks for optional tools, adapted from tbimagR.
