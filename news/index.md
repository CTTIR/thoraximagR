# Changelog

## thoraximagR 0.1.0

First version.

- Lung CT:
  [`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md)
  (aeration compartments, gas volume, tissue mass) and
  [`contusion_percent()`](https://cttir.github.io/thoraximagR/reference/contusion_percent.md)
  (by mask or by attenuation, with the Wagner and Miller grades).
- Rib fractures:
  [`rib_summary()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md),
  [`flail_segment()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md)
  and
  [`ribscore()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md)
  (Chapman et al. 2016) from a table of fracture sites.
- Scores and formulas:
  [`chest_trauma_score()`](https://cttir.github.io/thoraximagR/reference/chest_trauma_score.md)
  (Pressley et al. 2012, as in the original abstract),
  [`murray_lis()`](https://cttir.github.io/thoraximagR/reference/murray_lis.md),
  [`sofa_respiratory()`](https://cttir.github.io/thoraximagR/reference/sofa_respiratory.md)
  (SOFA 1996 and SOFA-2 2025),
  [`rts()`](https://cttir.github.io/thoraximagR/reference/rts.md),
  [`triss()`](https://cttir.github.io/thoraximagR/reference/rts.md)
  (MTOS 1990 and revised 1995 coefficients),
  [`ptx_size_collins()`](https://cttir.github.io/thoraximagR/reference/ptx_size_collins.md),
  [`cwis_displacement()`](https://cttir.github.io/thoraximagR/reference/cwis_displacement.md),
  [`contusion_grade_wagner()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md),
  [`contusion_severe_miller()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md),
  [`iss()`](https://cttir.github.io/thoraximagR/reference/iss.md),
  [`niss()`](https://cttir.github.io/thoraximagR/reference/iss.md),
  [`ptx_light_index()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md),
  [`ptx_size_bts()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md),
  [`ptx_size_accp()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md),
  [`htx_volume_mergo()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md),
  [`pf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md),
  [`sf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md),
  [`ards_berlin()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md),
  [`ards_global()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md)
  (2024 global definition) and
  [`blast_lung_severity()`](https://cttir.github.io/thoraximagR/reference/blast_lung_severity.md)
  (Pizov et al. 1999).
- Injury label scheme
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)
  and
  [`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md)
  for pneumothorax, haemothorax, contusion, laceration, rib fracture,
  pneumomediastinum and subcutaneous emphysema.
- Two synthetic chest CT phantoms
  ([`thx_example()`](https://cttir.github.io/thoraximagR/reference/thx_example.md))
  with ground truth
  ([`thx_example_truth()`](https://cttir.github.io/thoraximagR/reference/thx_example.md)).
- Catalogue of open chest datasets
  ([`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md),
  [`download_dataset()`](https://cttir.github.io/thoraximagR/reference/download_dataset.md)).
- NIfTI and DICOM input in pure R, slice plots in lung, mediastinal and
  bone windows, QC log, and checks for optional tools, adapted from
  tbimagR.
