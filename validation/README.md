# Open-data audit

This audit checks image reading, geometry, quantitative measurements and
visualisation against all four locally available open chest datasets.
It does **not** evaluate a segmentation model or establish clinical accuracy.
The source archives remain unchanged. Only derived figures, measurements,
case identifiers and verification receipts are kept in this repository.

## Corpus and denominators

| Dataset | Images examined | Reference information | What can be checked |
|---|---:|---|---|
| TotalSegmentator effusion training set | 600 CTs | Lung, pleural and pericardial fluid label maps | Label volumes, attenuation, aeration and conservation |
| TotalSegmentator v2 small | 102 CTs | 117 structure files per case: 11,934 masks | Each mask's foreground volume, grid compatibility and eligible lobe measurements |
| ChestPathCT5 | 87 CTs | Case-level findings only | Image loading, intensity ranges, geometry and plotting |
| PTX-498 | 498 radiographs | PNG and NIfTI pneumothorax masks | Pixel counts and representation consistency; no CT volumetry |
| **Total** | **1,287 images** | Eight input ZIP archives | Every eligible image is included |

ChestPathCT5 contributes 16 fluid, 17 mass, 20 pulmonary embolism,
20 pneumothorax and 14 rib-fracture scans. A macOS `._...nii.gz` metadata
sidecar is not an additional CT. It and other macOS metadata are inventoried
in `results/excluded-archive-members.csv`.

The effusion cohort contains **216 positive pleural masks and 384 zero-volume
pleural masks**. One scan (`eUVGwNvMsnCZCLUQ`) has an empty lung mask, so
lung percentages are undefined: the aeration association plot has 599 scans,
while the volume inventory retains all 600. No minimum effusion size is used.

## Independent checks

The completed replay passed all **1,287 cases**, comprising 8,835 case-level
checks and all 11,934 anatomy-mask comparisons. The maximum absolute volume
differences from the independent reader were `9.1e-13` mL for effusion
labels and `1.5e-14` mL for anatomy masks, within floating-point rounding.
Radiograph foreground counts agreed exactly. Expected grid rejections are
counted as correct software behaviour, with source issues listed below.

`inventory_raw.py` verifies ZIP CRCs, hashes every archive with SHA-256,
reads images with Nibabel, and counts labelled pixels/voxels with NumPy.
`validate-raw.R` reads the same files through thoraximagR/RNifti and compares:

- Dimensions, finite-value counts and intensity extrema for every image.
- Labelled volumes using the absolute affine determinant, with a tolerance
  of `1e-5 + 1e-6 * abs(reference)` mL.
- All four lung-aeration compartments and mean lung HU for effusion CTs.
- The conservation identity: compartments + outside-band + missing = labelled lung.
- All 11,934 anatomy foreground volumes, including every positive label.
- Grid acceptance/rejection against the independent affine comparison.
- All 498 radiograph mask areas, without assuming physical calibration.

PNG and NIfTI masks in PTX-498 are compared after the possible in-plane
rotations/reflections. All 498 pairs have identical foreground pixels under
one of those transforms. This verifies the two representations, not the
accuracy of the masks against a separate clinical reference.

The per-case test results are in `results/package-case-status.csv`; per-mask
measurements and grid decisions are in `results/package-anatomy.csv`.
`results/software-summary.csv` and `results/unit-tests.csv` record unit-test
and coverage results. `results/raw-data-summary.json` and
`results/dataset-summary.csv` consolidate the complete corpus; the summary
script refuses incomplete or failed runs. SHA-256 fingerprints of source,
tests, documentation, bundled data and figures are in
`results/source-fingerprint.csv`, separately from archive hashes so that
data and software versions remain distinguishable.

## Source issues preserved, not repaired silently

- **Spatial units:** effusion and anatomy NIfTI headers do not specify spatial
  units. Physical CT measurements assume millimetres, recorded by
  `read_image()` as `unknown_assumed_mm`. Two independent readers agreeing
  does not establish that the source calibration is correct. Use
  `read_image(path, unknown_units = "error")` when an assumption is unacceptable.
  PTX-498 also omits units; its audit reports pixels only. ChestPathCT5 declares mm.
- **Grid mismatch:** 67 masks in anatomy case `s1389` differ from its CT affine
  by up to 0.000261 per matrix entry. They retain valid standalone mask
  volumetry but are rejected for paired CT analysis at the package's
  `1e-5` affine tolerance. No automatic header replacement or resampling
  is performed. This case is excluded from paired lobe aeration, leaving
  101 grid-compatible anatomy CTs. Seven of those have no lung foreground,
  leaving 94 CTs with a measurable lobar aeration result.
- **Unexpected labels:** the costal-cartilage files in `s0726` and `s0928`
  contain labels 0, 1 and 4. Their foreground volume includes both positive
  labels and the original values are recorded. The label-4 meaning is not
  inferred or relabelled.
- **No lung foreground:** one effusion mask and seven anatomy cases have no
  labelled lung. They remain in the audit and cannot yield a lung percentage.
  In the general anatomy corpus this may reflect the scan field of view;
  an empty label alone does not establish an annotation error.
- **Licensing metadata:** the effusion Zenodo record specifies CC BY 4.0,
  whereas its internal `dataset.json` says Apache 2.0. Both statements are
  retained; figures credit the dataset under the record's CC BY 4.0 terms.

A passed software comparison can therefore coexist with a documented source
quality issue. Passing does not imply that a scan or its annotation is
clinically acceptable.

## Figures

`data-raw/render_anatomy.R` prepares 3D views of the bundled real anatomy;
`data-raw/render_anatomy.cjs` renders them with Plotly and headless Chromium.
`data-raw/assemble_anatomy_atlas.R` creates its labelled plate.
`data-raw/make_validation_figures.R` selects the positive effusion case
closest to the cohort's median labelled pleural volume, draws matched CT
windows and a 3D surface, and plots the entire cohort.
The selection and slice are recorded in `results/figure-provenance.csv`.
Volumes always use the source masks, never smoothed or simplified surfaces.
`data-raw/make_radiograph_figure.R` selects one PNG example per site closest
to the site's median mask fraction and preserves the native image orientation.
The selection is recorded in `results/radiograph-figure-provenance.csv`.

## Reproduction

Use a private working directory with sufficient disk space. Python needs
NumPy, Nibabel and Pillow; R needs the package and its suggested packages.
External segmenters are not used. Limit worker counts for shared machines.

```sh
python3 validation/inventory_raw.py \
  --source /path/to/Radiology_DICOM \
  --scratch /path/to/work/raw \
  --output validation/results --workers 4

THORAXIMAGR_CASE_MANIFEST=/path/to/work/raw/cases.csv \
THORAXIMAGR_WORKERS=4 Rscript validation/validate-raw.R

THORAXIMAGR_CASE_MANIFEST=/path/to/work/raw/cases.csv \
  Rscript data-raw/make_validation_figures.R

python3 validation/summarise-results.py
```

The high-resolution anatomy plate uses a development-only Playwright and
Chromium installation; these are not package runtime requirements:

```sh
THORAXIMAGR_RENDER_WORK=/path/to/work/anatomy \
  Rscript data-raw/render_anatomy.R
THORAXIMAGR_RENDER_WORK=/path/to/work/anatomy \
  node data-raw/render_anatomy.cjs
Rscript data-raw/assemble_anatomy_atlas.R
```

Set `CHROMIUM_PATH` if using a system Chromium executable, and
`PLAYWRIGHT_LIBRARY` if the Node module is outside the normal module path.
Run the summary script again after changing source files or regenerating
figures to refresh their fingerprints.

The inventory recognises the source folders `EXT_Wasserthal2026*`,
`EXT_Wasserthal2023*`, `EXT_Jesionowski*` and `EXT_Wang*`. Case checkpoints
support interruption and resume. R checkpoints are reused only when the
source fingerprint, reference measurements and prior passing status match.
Archive names, byte counts and hashes are in `results/raw-archives.csv`.

## Earlier Mergo experiment (V1)

The 10 December experiment and its original outputs remain in
`v1-effusion-lung.R`, `results/v1-effusion-summary.csv` and
`results/v1-effusion-per-side.csv` for provenance. It retained 326 sides in
215 scans using a minimum of 50 mask voxels per side; its error handling
could skip a case without a complete exclusion receipt. These are **filtered
historical denominators**, not the full dataset counts.

The reported median ratio of automatically measured depth-squared-times-length
to mask volume was 2.25. That is an exploratory comparison of an automated
geometric proxy with voxel counting. It does not validate the clinical Mergo
measurement protocol, trauma-specific haemothorax assessment, triage or
patient outcomes. The earlier recommendation to use it for triage was not
supported and has been removed. The current exhaustive audit validates
software measurements, not that formula's clinical performance.

## Sources

- Wasserthal, effusion training data: <https://doi.org/10.5281/zenodo.20272295>.
- Wasserthal et al., TotalSegmentator v2 small: <https://doi.org/10.5281/zenodo.10047263>.
- Jesionowski et al., ChestPathCT5: <https://doi.org/10.5281/zenodo.18256797>.
- Wang et al., PTX-498: <https://doi.org/10.5281/zenodo.8266529>.

General pleural effusion is not haemothorax. Anatomical masks are not injury
masks. Case-level diagnoses cannot validate lesion segmentation. Radiograph
areas are not CT volumes. No trauma outcomes, calibration study or external
prognostic validation is provided by this audit.
