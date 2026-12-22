# Open data: measurements, checks and limits

The Zenodo DOI `10.5281/zenodo.25522742` is reserved for `thoraximagR`
and will resolve after publication.

The audit is based on **1,287 images from eight source archives**: 600
effusion CTs, 102 anatomy CTs, 87 ChestPathCT5 CTs and 498 radiographs.
Nibabel/NumPy and thoraximagR/RNifti read the images independently.
Every eligible image is retained; exclusions and source anomalies are
recorded explicitly.

## A real scan, a mask and its measurement

![Real CT example with labelled pleural and pericardial fluid surfaces
beside lung- and mediastinal-window
slices.](../reference/figures/real-effusion.png)

The example is selected reproducibly as the positive pleural mask
closest to the cohort median volume. Its original label map supplies the
volume; the smoothed mesh supplies the picture. The displayed classes
retain the source dataset’s labels, without independent clinical
adjudication. General effusion labels do not establish haemothorax.

## Full denominators change the interpretation

![Distribution of all 600 pleural volumes and the association with
normally aerated lung in the 599 scans with nonempty lung
masks.](../reference/figures/effusion-cohort.png)

There are **216 positive pleural masks and 384 zero-volume masks**. One
CT has an empty lung mask, making its lung percentages undefined.
Therefore, the volume distribution uses 600 cases and the aeration
association uses 599. The scatter plot is descriptive: it is not an
adjusted causal or prognostic model.

An earlier exploratory Mergo comparison used a 50-voxel minimum per side
and retained 215 cases. Its geometric proxy is not a validation of
clinical formula measurement or triage. Those original results remain
available with their limitations in the repository.

## What the anatomy corpus exposes

The 102 anatomy CTs contain **11,934 structure files**. Foreground
volume can be checked for every file independently of its compatibility
with the CT. However, paired attenuation measurements require the same
physical grid.

In case `s1389`, 67 masks differ slightly from the CT affine; the
package rejects them for paired CT analysis. This behaviour is preserved
in the audit. Headers are not silently replaced. Five of those masks are
lung lobes, so **101 CTs have compatible grids**. Seven of those have no
lung foreground, leaving **94 CTs with measurable lobar aeration**. A
general anatomy scan need not cover the lungs; no lung percentage is
invented for an empty mask.

The cartilage files in `s0726` and `s0928` contain an additional
positive label (4). Their recorded foreground counts include both 1 and
4; the original labels are neither changed nor given an invented
meaning.

## Radiographs stay two-dimensional

![Three native chest radiographs, one per PTX-498 site, with supplied
pneumothorax masks overlaid in cyan and pixel counts
below.](../reference/figures/radiograph-masks.png)

Each example is closest to its site’s median mask fraction. Original PNG
orientation is preserved. No patient-side marker is inferred from the
NIfTI wrapper, and the denominator is the whole image.

All 498 PTX-498 PNG and NIfTI mask pairs agree after allowing in-plane
rotations and reflections.
[`mask_area()`](https://cttir.github.io/thoraximagR/reference/mask_area.md)
counts foreground pixels. It returns physical area only when reliable
pixel spacing is explicitly supplied. An image-area fraction is not a
hemithorax fraction or a pneumothorax volume.

## Reading the verification results

Passing comparisons establish numerical consistency between two readers,
not the clinical quality of the annotations. The tests cover dimensions,
intensity extrema, finite-value counts, affine geometry, label counts,
aeration, volume conservation and explicit rejection of grid mismatches.

The effusion and anatomy headers omit spatial units. Reported CT volumes
assume mm; the reader records this assumption. When units must be
explicit, use `read_image(path, unknown_units = "error")`. No physical
area is inferred for the uncalibrated radiographs.

The [audit
report](https://github.com/CTTIR/thoraximagR/blob/main/validation/README.md)
contains reproduction commands, archive hashes, denominators, failures,
source issues and the distinction between software, data and clinical
validation. The `validation/results` directory contains the per-case and
per-mask receipts.

## Sources and attribution

- Wasserthal (2026), [effusion training
  set](https://doi.org/10.5281/zenodo.20272295).
- Wasserthal et al. (2023), [TotalSegmentator v2
  small](https://doi.org/10.5281/zenodo.10047263).
- Jesionowski et al. (2026),
  [ChestPathCT5](https://doi.org/10.5281/zenodo.18256797).
- Wang et al. (2021), [PTX-498](https://doi.org/10.5281/zenodo.8266529).

The CT illustration and cohort plots derive from the effusion dataset;
its Zenodo record specifies CC BY 4.0. The archive’s conflicting Apache
2.0 metadata is recorded in the audit. No source archive is bundled with
the package.
