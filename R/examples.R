#' Example Chest CT Phantoms and Thoracic Anatomy
#'
#' `thoraximagR` ships two synthetic chest CTs for teaching and examples,
#' drawn from geometric shapes (no patient data, no third-party images) on a
#' 3 x 3 x 6 mm grid, and a label map of real thoracic anatomy:
#'
#' | Name | Findings |
#' |---|---|
#' | `chest_normal` | normal chest: lungs, heart, spine, sternum, ribs 2-11 |
#' | `thorax_anatomy` | label map of 38 structures of a real adult thorax (lung lobes, ribs 1-12 on both sides, sternum, clavicles, scapulae, thoracic spine, heart, aorta, trachea) at 3 mm, see [thx_labels()] `"anatomy"` |
#' | `chest_trauma` | right anterior pneumothorax; left haemothorax; left lower lobe contusion with a laceration; fractures of left ribs 5-7, each broken laterally (displaced) and anteriorly (a flail segment); pneumomediastinum; subcutaneous emphysema |
#'
#' Every phantom comes with an injury label map (`"mask"`, see
#' [thx_labels()]) and a lung mask (`"lungs"`: 1 right, 2 left lung; contused
#' lung counts as lung, pneumothorax and pleural fluid do not).
#' `thx_example_truth()` gives the ground truth: volumes, the fracture table
#' as a reader would record it, and the expected scores. The script that
#' builds the phantoms is in the package source
#' (`data-raw/make_chest_phantom.R`).
#'
#' The anatomy example holds segmentation masks only (no CT intensities) of
#' case s0511 of the TotalSegmentator v2 small subset (Wasserthal et al.
#' 2023), licensed CC BY 4.0, merged and resampled to 3 mm by
#' `data-raw/make_thorax_anatomy.R`. It is meant for the 3D and anatomy
#' figures, e.g. with [injury_mesh()].
#'
#' @param name Character. `"chest_trauma"`, `"chest_normal"` or
#'   `"thorax_anatomy"`.
#' @param what Character. `"image"` (the CT in HU), `"mask"` (injury labels)
#'   or `"lungs"` (lung mask). Only `"image"` for `"thorax_anatomy"`.
#' @param table Character. `"volumes"`, `"fractures"` or `"scores"`.
#' @references Wasserthal J, Breit HC, Meyer MT, et al. (2023).
#'   TotalSegmentator: robust segmentation of 104 anatomic structures in CT
#'   images. *Radiology: Artificial Intelligence* 5(5):e230024.
#'   \doi{10.1148/ryai.230024}. Data: \doi{10.5281/zenodo.10047263}.
#' @return `thx_example()`: path to a NIfTI file. `thx_example_truth()`: a
#'   tibble.
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' read_image(ct)
#' thx_example_truth("volumes")
#' thx_example_truth("fractures")
thx_example <- function(name = c("chest_trauma", "chest_normal",
                                 "thorax_anatomy"),
                        what = c("image", "mask", "lungs")) {
  name <- rlang::arg_match(name)
  what <- rlang::arg_match(what)
  if (name == "thorax_anatomy") {
    if (what != "image") {
      cli::cli_abort(c(
        "The anatomy example is a single label map.",
        "i" = "Use {.code thx_example(\"thorax_anatomy\")}; its labels are {.code thx_labels(\"anatomy\")}."
      ), class = "thoraximagR_error_input")
    }
    return(system.file("extdata", "anatomy", "thorax_anatomy.nii.gz",
                       package = "thoraximagR", mustWork = TRUE))
  }
  file <- paste0(name, if (what != "image") paste0("_", what), ".nii.gz")
  system.file("extdata", "phantom", file, package = "thoraximagR",
              mustWork = TRUE)
}

#' @rdname thx_example
#' @export
thx_example_truth <- function(table = c("volumes", "fractures", "scores")) {
  table <- rlang::arg_match(table)
  file <- system.file("extdata", "phantom", paste0("truth_", table, ".csv"),
                      package = "thoraximagR", mustWork = TRUE)
  readr::read_csv(file, show_col_types = FALSE)
}
