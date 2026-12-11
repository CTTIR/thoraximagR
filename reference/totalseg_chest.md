# Segment the Chest with TotalSegmentator or lungmask

Thin wrappers around two openly available segmentation tools, run on a
chest CT in NIfTI format. Neither tool is needed by the rest of the
package; both are found on the `PATH` after
`pip install TotalSegmentator` or `pip install lungmask` (see
[`check_tools()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)).

## Usage

``` r
totalseg_chest(
  input,
  output_dir = NULL,
  structures = c("lungs", "ribs", "sternum", "shoulder_girdle", "spine", "mediastinum"),
  device = "cpu",
  fast = FALSE,
  overwrite = FALSE,
  verbose = TRUE
)

totalseg_effusion(
  input,
  output_dir = NULL,
  device = "cpu",
  overwrite = FALSE,
  verbose = TRUE
)

lungmask_segment(
  input,
  output = NULL,
  model = c("R231", "LTRCLobes", "R231CovidWeb"),
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input:

  Character. Path to the chest CT (`.nii` or `.nii.gz`).

- output_dir:

  Character. Folder for the TotalSegmentator output. Default:
  `<input>_totalseg_<task>` next to the input.

- structures:

  Character. Groups of thoracic structures for `totalseg_chest()`: any
  of `"lungs"`, `"ribs"`, `"sternum"`, `"shoulder_girdle"`, `"spine"`,
  `"mediastinum"`. Default all.

- device:

  Character. `"cpu"`, `"gpu"` or `"gpu:X"`.

- fast:

  Logical. Use TotalSegmentator's faster 3 mm model. Default `FALSE`.

- overwrite:

  Logical. Run again even if the output exists. Default `FALSE`.

- verbose:

  Logical. Print the command and the tool's output. Default `TRUE`.

- output:

  Character. Output file of `lungmask_segment()`. Default:
  `<input>_lungmask.nii.gz` next to the input.

- model:

  Character. lungmask model: `"R231"` (lungs, default), `"LTRCLobes"`
  (lobes) or `"R231CovidWeb"`.

## Value

`totalseg_chest()` and `totalseg_effusion()`: path of the output folder
with attribute `files` (one mask per structure). `lungmask_segment()`:
path of the label map. `NA` with a warning if the tool fails.

## Details

- `totalseg_chest()` runs the openly licensed `total` task of
  TotalSegmentator restricted (`--roi_subset`) to the thoracic
  structures chosen in `structures`: the five lung lobes, ribs 1-12 on
  both sides, sternum, costal cartilages, clavicles and scapulae,
  thoracic vertebrae, heart, aorta and trachea. One mask file per
  structure is written.

- `totalseg_effusion()` runs the `pleural_pericard_effusion` task,
  trained on the CC BY 4.0 effusion data set listed in
  [`thx_datasets()`](https://cttir.github.io/thoraximagR/reference/thx_datasets.md).

- `lungmask_segment()` runs lungmask (Hofmanninger et al. 2020), whose
  `R231` model labels the right lung 1 and the left lung 2, the scheme
  of
  [`thx_labels()`](https://cttir.github.io/thoraximagR/reference/thx_labels.md)
  `"lungs"`. Its `LTRCLobes` model labels left upper 1, left lower 2,
  right upper 3, right middle 4 and right lower lobe 5, which differs
  from the `"lobes"` scheme;
  [`lung_label_map()`](https://cttir.github.io/thoraximagR/reference/lung_label_map.md)
  builds that scheme from TotalSegmentator lobe masks.

Outputs are written next to the input unless a folder or file is given.
An existing output made from the same input and arguments is reused,
unless `overwrite = TRUE`; a receipt with checksums records what was
run. Automatic masks are a starting point: check them (for instance with
[`plot_slice()`](https://cttir.github.io/thoraximagR/reference/plot_slice.md))
before measuring, and note that models trained on normal lungs may leave
out dense, contused lung.

## References

Wasserthal J, Breit HC, Meyer MT, et al. (2023). TotalSegmentator:
robust segmentation of 104 anatomic structures in CT images. *Radiology:
Artificial Intelligence* 5(5):e230024.
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024)

Hofmanninger J, Prayer F, Pan J, et al. (2020). Automatic lung
segmentation in routine imaging is primarily a data diversity problem,
not a methodology problem. *European Radiology Experimental* 4:50.
[doi:10.1186/s41747-020-00173-2](https://doi.org/10.1186/s41747-020-00173-2)

## See also

[`lung_label_map()`](https://cttir.github.io/thoraximagR/reference/lung_label_map.md),
[`check_tools()`](https://cttir.github.io/thoraximagR/reference/check_tools.md)

## Examples

``` r
if (FALSE) { # \dontrun{
out <- totalseg_chest("chest_ct.nii.gz", structures = c("lungs", "ribs"))
lungs <- lung_label_map(out, scheme = "lungs")
totalseg_effusion("chest_ct.nii.gz")
lungmask_segment("chest_ct.nii.gz")
} # }
```
