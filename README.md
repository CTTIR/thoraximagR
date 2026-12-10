# thoraximagR <picture class="cttir-readme-logo"><source class="cttir-logo-dark-source" media="(prefers-color-scheme: dark)" srcset="man/figures/logo-with-name-dark.png" /><img src="man/figures/logo-with-name.png" align="right" alt="thoraximagR logo" width="120" height="139" /></picture>

<!-- badges: start -->
[![R-CMD-check](https://github.com/CTTIR/thoraximagR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/CTTIR/thoraximagR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/CTTIR/thoraximagR/actions/workflows/pkgdown.yaml/badge.svg)](https://cttir.github.io/thoraximagR/)
[![Licence: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

Building blocks for the analysis of thoracic injuries in research and
teaching, whatever the mechanism: blunt, penetrating or blast. The package
turns chest CT masks into the measures that thoracic trauma studies report
(pulmonary contusion in percent of lung volume, lung aeration compartments,
pneumothorax and haemothorax volume, rib fracture patterns with flail
segments), and implements the published scores and formulas exactly and
vectorised: RibScore, the Chest Trauma Score, CT contusion grades,
pneumothorax size rules and the Collins formula, the haemothorax volume
formula, the Berlin and global ARDS definitions, the Murray lung injury
score, SOFA and SOFA-2 respiratory points, the blast lung injury
classification, ISS, NISS, RTS and TRISS. Two synthetic chest CT
phantoms with known injuries let every example run without external tools
or patient data.

Everything runs in R. External segmentation tools are optional
connections, never requirements.

## Installation

```r
# install.packages("pak")
pak::pak("cttir/thoraximagR")
```

## Quick start

```r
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
|--------|---------------|-------------|
| **Images** | `read_image()`, `write_image()`, `voxel_to_world()`, `reorient_ras()` | NIfTI input and output with world coordinates |
| **Lung CT** | `lung_aeration()`, `contusion_percent()` | Aeration compartments, gas and tissue; contusion volume by mask or attenuation |
| **Injury volumes** | `thx_labels()`, `lesion_volumes()`, `clean_lesion_mask()`, `segmentation_agreement()` | Volumes of pneumothorax, haemothorax, contusion and more; agreement between masks |
| **Rib fractures** | `rib_summary()`, `flail_segment()`, `ribscore()`, `cwis_displacement()` | Fracture pattern per patient, radiographic flail segment, RibScore, CWIS displacement |
| **Scores** | `chest_trauma_score()`, `contusion_grade_wagner()`, `contusion_severe_miller()`, `iss()`, `niss()`, `rts()`, `triss()` | Chest Trauma Score, contusion grades, injury severity, Revised Trauma Score and TRISS survival probability |
| **Pleura** | `ptx_light_index()`, `ptx_size_collins()`, `ptx_size_bts()`, `ptx_size_accp()`, `htx_volume_mergo()` | Bedside size rules and volume formulas |
| **Respiratory failure** | `pf_ratio()`, `sf_ratio()`, `ards_berlin()`, `ards_global()`, `murray_lis()`, `sofa_respiratory()`, `blast_lung_severity()` | Oxygenation indices, ARDS definitions, Murray score, SOFA and SOFA-2 respiratory points, blast lung injury grade |
| **DICOM** | `read_dicom_header()`, `extract_dicom_metadata()`, `anonymize_dicom()`, `convert_batch()` | Header reading, metadata and anonymisation in R; conversion |
| **Plots** | `plot_slice()`, `plot_lesion_volumes()`, `theme_thx()` | Slices with masks in lung, mediastinal or bone window |
| **Teaching and data** | `thx_example()`, `thx_example_truth()`, `thx_datasets()`, `download_dataset()` | Phantoms with ground truth, catalogue of open chest datasets |
| **Tools** | `thx_tools()`, `thx_python()` | Optional TotalSegmentator, lungmask, dcm2niix, pydicom |

## Data

The phantoms are drawn from geometric shapes; the package contains no
patient data and no third-party images. `thx_datasets()` lists open chest
CT and X-ray datasets with their licences. Only CC0 and CC BY data are
marked as redistributable; datasets with non-commercial or restricted
licences are listed with their access route and never bundled. As of
December 2026 no open CT dataset with masks of pneumothorax, haemothorax or
pulmonary contusion exists.

## Citation

```r
citation("thoraximagR")
```

## Licence

MIT

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined, non-authorial tasks:
copyediting, prose refinement, Markdown/LaTeX formatting, boilerplate scaffolding
(such as CI configurations and build scripts), and code refactoring. Tools included
[Chat AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)** served through
a local **vLLM architecture** on an Ubuntu Linux workstation with Intel
processors and NVIDIA GPUs. Self-hosted use also includes models that were
further trained (fine-tuned) or weight-edited in-house for specific tasks.
All self-hosted models ran locally, with no data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations and
conclusions remain the authors' own. Where applicable, LLM-generated material
must be reviewed and revised before inclusion, and references must be verified
against their DOI, arXiv ID or ISBN.

Local software setup: vLLM with Python/PyTorch, plus R and RStudio.

## Branding

Editable R artwork and regeneration instructions are in [tools/branding](https://github.com/CTTIR/thoraximagR/blob/main/tools/branding/README.md).
