#' Example Chest CT Phantoms
#'
#' `thoraximagR` ships two synthetic chest CTs for teaching and examples,
#' drawn from geometric shapes (no patient data, no third-party images) on a
#' 3 x 3 x 6 mm grid:
#'
#' | Name | Findings |
#' |---|---|
#' | `chest_normal` | normal chest: lungs, heart, spine, sternum, ribs 2-11 |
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
#' @param name Character. `"chest_trauma"` or `"chest_normal"`.
#' @param what Character. `"image"` (the CT in HU), `"mask"` (injury labels)
#'   or `"lungs"` (lung mask).
#' @param table Character. `"volumes"`, `"fractures"` or `"scores"`.
#' @return `thx_example()`: path to a NIfTI file. `thx_example_truth()`: a
#'   tibble.
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' read_image(ct)
#' thx_example_truth("volumes")
#' thx_example_truth("fractures")
thx_example <- function(name = c("chest_trauma", "chest_normal"),
                        what = c("image", "mask", "lungs")) {
  name <- rlang::arg_match(name)
  what <- rlang::arg_match(what)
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
