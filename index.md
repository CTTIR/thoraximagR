# thoraximagR ![thoraximagR logo](reference/figures/logo-with-name.png)

Building blocks for the analysis of thoracic injuries in research and
teaching, whatever the mechanism: blunt, penetrating or blast. The
package turns chest CT masks into the measures that thoracic trauma
studies report (pulmonary contusion in percent of lung volume, lung
aeration compartments, pneumothorax and haemothorax volume, rib fracture
patterns with flail segments), and implements the published scores and
formulas exactly and vectorised: RibScore, the Chest Trauma Score, CT
contusion grades, pneumothorax size rules and the Collins formula, the
haemothorax volume formula, the Berlin and global ARDS definitions, the
Murray lung injury score, SOFA and SOFA-2 respiratory points, the blast
lung injury classification, ISS, NISS, RTS and TRISS. Two synthetic
chest CT phantoms with known injuries let every example run without
external tools or patient data.

Everything runs in R. External segmentation tools are optional
connections, never requirements.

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

fx <- thx_example_truth("fractures")      # one row per fracture site
ribscore(fx)
flail_segment(fx)

ards_global(pf = 180)
blast_lung_severity(pf = 150, infiltrates = "diffuse")
```

## Modules

| Module | Key functions | Description |
|----|----|----|
| **Images** | [`read_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md), [`write_image()`](https://cttir.github.io/thoraximagR/reference/thx_image.md), [`voxel_to_world()`](https://cttir.github.io/thoraximagR/reference/voxel_to_world.md), [`reorient_ras()`](https://cttir.github.io/thoraximagR/reference/reorient_ras.md) | NIfTI input and output with world coordinates |
| **Lung CT** | [`lung_aeration()`](https://cttir.github.io/thoraximagR/reference/lung_aeration.md), [`contusion_percent()`](https://cttir.github.io/thoraximagR/reference/contusion_percent.md) | Aeration compartments, gas and tissue; contusion volume by mask or attenuation |
| **Injury volumes** | [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md), [`lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/lesion_volumes.md), [`clean_lesion_mask()`](https://cttir.github.io/thoraximagR/reference/clean_lesion_mask.md), [`segmentation_agreement()`](https://cttir.github.io/thoraximagR/reference/segmentation_agreement.md) | Volumes of pneumothorax, haemothorax, contusion and more; agreement between masks |
| **Rib fractures** | [`rib_summary()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md), [`flail_segment()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md), [`ribscore()`](https://cttir.github.io/thoraximagR/reference/rib_summary.md), [`cwis_displacement()`](https://cttir.github.io/thoraximagR/reference/cwis_displacement.md) | Fracture pattern per patient, radiographic flail segment, RibScore, CWIS displacement |
| **Scores** | [`chest_trauma_score()`](https://cttir.github.io/thoraximagR/reference/chest_trauma_score.md), [`contusion_grade_wagner()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md), [`contusion_severe_miller()`](https://cttir.github.io/thoraximagR/reference/contusion_grade_wagner.md), [`iss()`](https://cttir.github.io/thoraximagR/reference/iss.md), [`niss()`](https://cttir.github.io/thoraximagR/reference/iss.md), [`rts()`](https://cttir.github.io/thoraximagR/reference/rts.md), [`triss()`](https://cttir.github.io/thoraximagR/reference/rts.md) | Chest Trauma Score, contusion grades, injury severity, Revised Trauma Score and TRISS survival probability |
| **Pleura** | [`ptx_light_index()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md), [`ptx_size_collins()`](https://cttir.github.io/thoraximagR/reference/ptx_size_collins.md), [`ptx_size_bts()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md), [`ptx_size_accp()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md), [`htx_volume_mergo()`](https://cttir.github.io/thoraximagR/reference/ptx_light_index.md) | Bedside size rules and volume formulas |
| **Respiratory failure** | [`pf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md), [`sf_ratio()`](https://cttir.github.io/thoraximagR/reference/pf_ratio.md), [`ards_berlin()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md), [`ards_global()`](https://cttir.github.io/thoraximagR/reference/ards_berlin.md), [`murray_lis()`](https://cttir.github.io/thoraximagR/reference/murray_lis.md), [`sofa_respiratory()`](https://cttir.github.io/thoraximagR/reference/sofa_respiratory.md), [`blast_lung_severity()`](https://cttir.github.io/thoraximagR/reference/blast_lung_severity.md) | Oxygenation indices, ARDS definitions, Murray score, SOFA and SOFA-2 respiratory points, blast lung injury grade |
| **DICOM** | [`read_dicom_header()`](https://cttir.github.io/thoraximagR/reference/read_dicom_header.md), [`extract_dicom_metadata()`](https://cttir.github.io/thoraximagR/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/thoraximagR/reference/anonymize_dicom.md), [`convert_batch()`](https://cttir.github.io/thoraximagR/reference/convert_batch.md) | Header reading, metadata and anonymisation in R; conversion |
| **Plots** | [`plot_slice()`](https://cttir.github.io/thoraximagR/reference/plot_slice.md), [`plot_lesion_volumes()`](https://cttir.github.io/thoraximagR/reference/plot_lesion_volumes.md), [`theme_thx()`](https://cttir.github.io/thoraximagR/reference/theme_thx.md) | Slices with masks in lung, mediastinal or bone window |
| **Teaching and data** | [`thx_example()`](https://cttir.github.io/thoraximagR/reference/thx_example.md), [`thx_example_truth()`](https://cttir.github.io/thoraximagR/reference/thx_example.md), [`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md), [`download_dataset()`](https://cttir.github.io/thoraximagR/reference/download_dataset.md) | Phantoms with ground truth, catalogue of open chest datasets |
| **Tools** | [`thx_tools()`](https://cttir.github.io/thoraximagR/reference/check_tools.md), [`thx_python()`](https://cttir.github.io/thoraximagR/reference/thx_python.md) | Optional TotalSegmentator, lungmask, dcm2niix, pydicom |

## Data

The phantoms are drawn from geometric shapes; the package contains no
patient data and no third-party images.
[`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md)
lists open chest CT and X-ray datasets with their licences. Only CC0 and
CC BY data are marked as redistributable; datasets with non-commercial
or restricted licences are listed with their access route and never
bundled. As of December 2026 no open CT dataset with masks of
pneumothorax, haemothorax or pulmonary contusion exists.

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
