# thoraximagR 0.2.0

## Figures, 3D and interactive views

* `injury_mesh()` turns label maps into surfaces in world coordinates: the exact voxel boundary, or a smoothed isosurface (marching cubes with Taubin smoothing, via 'rmarchingcubes').
* `plot_injury_3d()` draws shaded 3D views with ggplot2; `view_3d()` gives rotatable 'plotly' scenes; `view_thorax()` an offline viewer of linked slices and surfaces.
* `plot_projection()` (MIP, MinIP, mean; slabs and region masks), `plot_aeration_map()`, `plot_hu_histogram()` and `plot_rib_chart()`.
* New example `thx_example("thorax_anatomy")`: label map of 38 structures of a real thorax (TotalSegmentator, CC BY 4.0), with the scheme `thx_labels("anatomy")`; also `thx_labels("lungs")` and `thx_labels("lobes")`.
* Wrappers for TotalSegmentator (`totalseg_chest()`, `totalseg_effusion()`) and lungmask (`lungmask_segment()`), with run receipts; `lung_label_map()` builds lung or lobe maps from TotalSegmentator output.
* New vignettes on rib fractures and clinical scores; a website article on 3D and interactive figures; README figures built by `data-raw/make_readme_figures.R`.

## Quantitative summaries and validation

* `lung_density()` reports measured and missing lung volume, mean, median, standard deviation and 15th-percentile HU, optionally per lobe.
* `thoracic_summary()` combines scan measurements with optional injury masks and fracture tables; omitted inputs remain missing.
* `mask_area()` handles 2D radiograph masks without assuming a slice thickness or pixel calibration.
* `lesion_volumes(components = FALSE)` provides exact volume-only processing without connected-component analysis.
* Reproducible open-data inventory and comparison scripts record archive hashes, all case denominators, independent Nibabel measurements and per-case failures. New quantitative CT and open-data articles accompany real-data figures and anatomical renderings.

## Breaking changes and fixes

* RibScore's six-or-more criterion counts distinct fractured ribs, not fracture sites. The bundled phantom score is corrected from 5 to 4.
* `lung_aeration()` honours a custom lower HU boundary and records missing attenuation without shrinking the mask denominator. `contusion_percent()` returns missing percentages and grades for incomplete contusion measurements.
* `niss()` refuses automatic numeric identifier selection and gives AIS 6 precedence over unknown AIS 9. Empty injury cohorts and fracture cohorts return typed empty results.
* TRISS coefficient sets distinguish early MTOS (`mtos1987`) from `champion1990`; the old `mtos1990` alias warns and preserves its previous numerical weights.
* The historical BTS 2010 large-pneumothorax boundary is strictly greater than 2 cm. It is not a current treatment rule.
* Slice overlays use the supplied label colours, validate the dictionary and refuse fractional slice indices.


* `contusion_percent()` refuses a label map with several classes unless `label` is given (before, every class counted as contusion); new `by_label` reports each lung.
* Masks must share the physical grid (dimensions and affine) of the CT; mirrored or rescaled masks were accepted before. Plain arrays take the grid of the CT.
* `ards_global()` takes `niv_cpap` and `flow` for non-intubated patients and gives `NA` without support (before, the default PEEP of 5 counted as support); `setting` may differ per patient; the result is a factor with levels `none`, `mild`, `moderate`, `severe`, `ARDS`.
* Rib functions refuse missing patient, side, rib or area, and read `displaced` from logical, 0/1, yes/no or `cwis_displacement()` categories. `rib_summary()` adds counts per side, segmental ribs and `n_displaced_min`.
* `niss()` uses numeric columns only by default; `iss()` and `niss()` gain `unknown` for AIS 9 and give `NA` for rows without any coded injury.
* `lung_aeration()` counts voxels below -1000 HU as hyperinflated, refuses interpolated masks, adds `lung` and `outside_ml` columns, and returns an empty table of the right shape for empty masks.
* Range checks for SpO2 given as a fraction, negative pressures and sizes, RTS above 7.8408 and ISS above 75; `sofa_respiratory()` warns when SOFA-2 inputs are given to the original SOFA.
* `blast_lung_severity()` reads its flag safely and accepts "localized".
* NIfTI images with one slice or one row keep their grid when written and read.
* DICOM, NIfTI, agreement and mask-cleaning modules re-synchronised with tbimagR (atomic anonymisation with reports, units, HD95, region clipping accounting).
* The trauma phantom's contusion now runs from a consolidated core to a ground-glass rim, and a right rib 9 fracture makes the fractures bilateral (RibScore 4: seven sites on four distinct ribs).

# thoraximagR 0.1.0

First version.

* Lung CT: `lung_aeration()` (aeration compartments, gas volume, tissue mass) and `contusion_percent()` (by mask or by attenuation, with the Wagner and Miller grades).
* Rib fractures: `rib_summary()`, `flail_segment()` and `ribscore()` (Chapman et al. 2016) from a table of fracture sites.
* Scores and formulas: `chest_trauma_score()` (Pressley et al. 2012, as in the original abstract), `murray_lis()`, `sofa_respiratory()` (SOFA 1996 and SOFA-2 2025), `rts()`, `triss()` (MTOS 1990 and revised 1995 coefficients), `ptx_size_collins()`, `cwis_displacement()`, `contusion_grade_wagner()`, `contusion_severe_miller()`, `iss()`, `niss()`, `ptx_light_index()`, `ptx_size_bts()`, `ptx_size_accp()`, `htx_volume_mergo()`, `pf_ratio()`, `sf_ratio()`, `ards_berlin()`, `ards_global()` (2024 global definition) and `blast_lung_severity()` (Pizov et al. 1999).
* Injury label scheme `thx_labels()` and `lesion_volumes()` for pneumothorax, haemothorax, contusion, laceration, rib fracture, pneumomediastinum and subcutaneous emphysema.
* Two synthetic chest CT phantoms (`thx_example()`) with ground truth (`thx_example_truth()`).
* Catalogue of open chest datasets (`thx_datasets()`, `download_dataset()`).
* NIfTI and DICOM input in pure R, slice plots in lung, mediastinal and bone windows, QC log, and checks for optional tools, adapted from tbimagR.
