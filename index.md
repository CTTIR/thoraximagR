# thoraximagR ![thoraximagR logo](reference/figures/logo-with-name.png)

The Zenodo DOI `10.5281/zenodo.25522742` is reserved for `thoraximagR`
and will resolve after publication.

Building blocks for the analysis of thoracic injuries in research and
teaching, whatever the mechanism: blunt, penetrating or blast. The
package turns chest CT masks into the measures that thoracic trauma
studies report (pulmonary contusion in percent of lung volume, lung
aeration compartments, pneumothorax and haemothorax volume, rib fracture
patterns with flail segments), and implements the published scores and
formulas, vectorised and with every definition cited: RibScore, the
Chest Trauma Score, CT contusion grades, pneumothorax size rules and the
Collins formula, the haemothorax volume formula, the Berlin and global
ARDS definitions, the Murray lung injury score, SOFA and SOFA-2
respiratory points, the blast lung injury classification, ISS, NISS, RTS
and TRISS. Results are shown as 3D surfaces, interactive viewers,
aeration maps and rib fracture charts. Two synthetic chest CT phantoms
with known injuries and a label map of real thoracic anatomy let every
example run without external tools or patient data.

![Three rendered 3D views of actual TotalSegmentator anatomy: the bony
thorax, lung lobes and central organs, and a posterior oblique
view.](reference/figures/anatomy-atlas.png)

Three rendered 3D views of actual TotalSegmentator anatomy: the bony
thorax, lung lobes and central organs, and a posterior oblique view.

Real segmented anatomy, rendered from the bundled masks. Surface
smoothing changes the picture; volumes are always measured on the
original voxel grid. Source: Wasserthal et al., TotalSegmentator v2, CC
BY 4.0.

Everything runs in R. External segmentation tools (TotalSegmentator,
lungmask) are optional connections, never requirements.

## Installation

``` r

# install.packages("pak")
pak::pak("cttir/thoraximagR")
```

## Quick start

``` r

library(thoraximagR)

ct <- thx_example("chest_trauma")
mask <- thx_example("chest_trauma", "mask")
lungs <- thx_example("chest_trauma", "lungs")
plot_slice(ct, mask, window = "lung")

lesion_volumes(mask)                      # pneumothorax, haemothorax, ...
contusion_percent(ct, lungs, mask, label = 3)
lung_aeration(ct, lungs)
lung_density(ct, lungs, by_label = TRUE)
thoracic_summary(ct, lungs, mask)         # one row per scan

fx <- thx_example_truth("fractures")      # one row per fracture site
ribscore(fx)
flail_segment(fx)

ards_global(pf = 180)
blast_lung_severity(pf = 150, infiltrates = "diffuse")
```

![Axial and coronal lung-window slices of the trauma phantom with injury
masks](reference/figures/readme-slices.png)

Axial and coronal lung-window slices of the trauma phantom with injury
masks

## From real scans to measurements

![Real CT with pleural and pericardial fluid surfaces and matched axial
CT windows.](reference/figures/real-effusion.png)

Real CT with pleural and pericardial fluid surfaces and matched axial CT
windows.

The open-data audit covers the locally available 600 effusion CTs, 102
TotalSegmentator anatomy CTs with 117 masks each, 87 ChestPathCT5 scans
and 498 PTX-498 radiographs. Counts, grids and measurements are checked
against an independent Nibabel implementation. These are software and
data consistency checks; they do not establish clinical accuracy or
segmentation performance. The [validation
report](https://github.com/CTTIR/thoraximagR/blob/main/validation/README.md)
records the results, assumptions and exclusions.

## Figures in 3D and interactive

``` r

# exact voxel surfaces of the injuries, inside the lungs
inj <- injury_mesh(mask)
plot_injury_3d(inj, context = injury_mesh(lungs, labels = thx_labels("lungs")))

# smooth surfaces of real anatomy (needs 'rmarchingcubes')
anat <- thx_example("thorax_anatomy")
bones <- injury_mesh(anat, thx_labels("anatomy"), select = c(9, 21:32, 41:52),
                     method = "smooth")
view_3d(bones)                            # rotate, zoom, toggle structures

view_thorax(ct, mask)                     # linked slices and 3D, offline

plot_aeration_map(ct, lungs)
plot_hu_histogram(ct, lungs, by_label = TRUE)
plot_rib_chart(fx)
plot_projection(ct, "minip", window = "lung", region = lungs)
```

![Attenuation histogram of the right and left lung of the trauma phantom
with the aeration compartments
shaded](reference/figures/readme-histogram.png)

Attenuation histogram of the right and left lung of the trauma phantom
with the aeration compartments shaded

![Synthetic trauma phantom: injury surfaces, lung aeration and a rib
fracture chart with the corrected
RibScore.](reference/figures/readme-hero.png)

Synthetic trauma phantom: injury surfaces, lung aeration and a rib
fracture chart with the corrected RibScore.

The [quantitative CT
vignette](https://cttir.github.io/thoraximagR/articles/quantitative-lung-ct.html)
explains per-lobe analysis, density summaries, missing measurements and
cohort tables. The [3D
gallery](https://cttir.github.io/thoraximagR/articles/three-d.html)
contains rotatable anatomy and an offline viewer with linked CT planes.

## Modules

| Module | Key functions | Description |
|----|----|----|
| **Images** | [`read_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md), [`write_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md), [`voxel_to_world()`](https://cttir.github.io/thoraximagR/reference/voxel_to_world.md), [`reorient_ras()`](https://cttir.github.io/thoraximagR/reference/reorient_ras.md) | NIfTI input and output with world coordinates |
| **Lung CT** | [`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md), [`lung_density()`](https://cttir.github.io/thoraximagR/reference/lung_density.md), [`thoracic_summary()`](https://cttir.github.io/thoraximagR/reference/thoracic_summary.md), [`contusion_percent()`](https://cttir.github.io/thoraximagR/reference/contusion_percent.md), [`lung_label_map()`](https://cttir.github.io/thoraximagR/reference/lung_label_map.md) | Aeration, gas and tissue per lung or lobe; attenuation summaries; scan-level measurements |
| **Radiographs** | [`mask_area()`](https://cttir.github.io/thoraximagR/reference/mask_area.md) | Pixel area; physical area only with explicit calibration |
| **Injury volumes** | [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md), [`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md), [`clean_lesion_mask()`](https://cttir.github.io/thoraximagR/reference/clean_lesion_mask.md), [`segmentation_agreement()`](https://cttir.github.io/thoraximagR/reference/segmentation_agreement.md) | Volumes of pneumothorax, haemothorax, contusion and more; agreement between masks |
| **Rib fractures** | [`rib_summary()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md), [`flail_segment()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md), [`ribscore()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md), [`cwis_displacement()`](https://cttir.github.io/thoraximagR/reference/cwis_displacement.md) | Fracture pattern per patient, radiographic flail segment, RibScore, CWIS displacement |
| **Scores** | [`chest_trauma_score()`](https://cttir.github.io/thoraximagR/reference/chest_trauma_score.md), [`contusion_grade_wagner()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md), [`contusion_severe_miller()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md), [`iss()`](https://cttir.github.io/thoraximagR/reference/iss.md), [`niss()`](https://cttir.github.io/thoraximagR/reference/iss.md), [`rts()`](https://cttir.github.io/thoraximagR/reference/rts.md), [`triss()`](https://cttir.github.io/thoraximagR/reference/rts.md) | Chest Trauma Score, contusion grades, injury severity, Revised Trauma Score and TRISS survival probability |
| **Pleura** | [`ptx_light_index()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md), [`ptx_size_collins()`](https://cttir.github.io/thoraximagR/reference/ptx_size_collins.md), [`ptx_size_bts()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md), [`ptx_size_accp()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md), [`htx_volume_mergo()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md) | Bedside size rules and volume formulas |
| **Respiratory failure** | [`pf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md), [`sf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md), [`ards_berlin()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md), [`ards_global()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md), [`murray_lis()`](https://cttir.github.io/thoraximagR/reference/murray_lis.md), [`sofa_respiratory()`](https://cttir.github.io/thoraximagR/reference/sofa_respiratory.md), [`blast_lung_severity()`](https://cttir.github.io/thoraximagR/reference/blast_lung_severity.md) | Oxygenation indices, ARDS definitions, Murray score, SOFA and SOFA-2 respiratory points, blast lung injury grade |
| **DICOM** | [`read_dicom_header()`](https://cttir.github.io/thoraximagR/reference/read_dicom_header.md), [`extract_dicom_metadata()`](https://cttir.github.io/thoraximagR/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/thoraximagR/reference/anonymize_dicom.md), [`convert_batch()`](https://cttir.github.io/thoraximagR/reference/convert_batch.md) | Header reading, metadata and anonymisation in R; conversion |
| **Plots** | [`plot_slice()`](https://cttir.github.io/thoraximagR/reference/plot_slice.md), [`plot_projection()`](https://cttir.github.io/thoraximagR/reference/plot_projection.md), [`plot_aeration_map()`](https://cttir.github.io/thoraximagR/reference/plot_aeration_map.md), [`plot_hu_histogram()`](https://cttir.github.io/thoraximagR/reference/plot_hu_histogram.md), [`plot_rib_chart()`](https://cttir.github.io/thoraximagR/reference/plot_rib_chart.md), [`plot_lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/plot_lesion_volumes.md), [`theme_thx()`](https://cttir.github.io/thoraximagR/reference/theme_thx.md) | Slices with masks, MIP and MinIP, aeration maps, attenuation histograms, rib fracture charts |
| **3D and interactive** | [`injury_mesh()`](https://cttir.github.io/thoraximagR/reference/injury_mesh.md), [`plot_injury_3d()`](https://cttir.github.io/thoraximagR/reference/plot_injury_3d.md), [`view_3d()`](https://cttir.github.io/thoraximagR/reference/view_3d.md), [`view_thorax()`](https://cttir.github.io/thoraximagR/reference/view_thorax.md) | Exact or smooth surfaces in world coordinates, static 3D images, rotatable scenes, an offline viewer of linked slices |
| **Teaching and data** | [`thx_example()`](https://cttir.github.io/thoraximagR/reference/thx_example.md), [`thx_example_truth()`](https://cttir.github.io/thoraximagR/reference/thx_example.md), [`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md), [`download_dataset()`](https://cttir.github.io/thoraximagR/reference/download_dataset.md) | Phantoms with ground truth, real thoracic anatomy, catalogue of open chest datasets |
| **Tools** | [`totalseg_chest()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md), [`totalseg_effusion()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md), [`lungmask_segment()`](https://cttir.github.io/thoraximagR/reference/totalseg_chest.md), [`thx_tools()`](https://cttir.github.io/thoraximagR/reference/check_tools.md) | Optional TotalSegmentator and lungmask segmentation, with receipts; dcm2niix, pydicom |

## Data

The phantoms are drawn from geometric shapes. The anatomy example holds
only segmentation masks (no CT intensities) of one case of the
TotalSegmentator dataset (Wasserthal et al. 2023,
[doi:10.5281/zenodo.10047263](https://doi.org/10.5281/zenodo.10047263)),
licensed CC BY 4.0 and credited in `inst/COPYRIGHTS`.
[`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md)
lists open chest CT and X-ray datasets with their licences. Only CC0 and
CC BY data are marked as redistributable; datasets with non-commercial
or restricted licences are listed with their access route and never
bundled. The audited local collection has general effusion masks and
anatomical masks; it does not supply trauma-specific ground truth for
pneumothorax, haemothorax or pulmonary contusion. General pleural fluid
is not a label for haemothorax. PTX-498 provides two-dimensional masks,
not CT volumes. Missing spatial units in the effusion NIfTI headers are
recorded explicitly; the reported physical volumes assume millimetres.

## Citation

``` r

citation("thoraximagR")
```

## Licence

MIT

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined,
non-authorial tasks: copyediting, prose refinement, Markdown/LaTeX
formatting, boilerplate scaffolding (such as CI configurations and build
scripts), and code refactoring. Tools included [Chat
AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)**
served through a local **vLLM architecture** on an Ubuntu Linux
workstation with Intel processors and NVIDIA GPUs. Self-hosted use also
includes models that were further trained (fine-tuned) or weight-edited
in-house for specific tasks. All self-hosted models ran locally, with no
data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations
and conclusions remain the authors’ own. Where applicable, LLM-generated
material must be reviewed and revised before inclusion, and references
must be verified against their DOI, arXiv ID or ISBN.

Local software setup: vLLM with Python/PyTorch, plus R and RStudio.

## Branding

Editable R artwork and regeneration instructions are in
[tools/branding](https://github.com/CTTIR/thoraximagR/blob/main/tools/branding/README.md).
