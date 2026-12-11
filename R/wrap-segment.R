#' Segment the Chest with TotalSegmentator or lungmask
#'
#' Thin wrappers around two openly available segmentation tools, run on a
#' chest CT in NIfTI format. Neither tool is needed by the rest of the
#' package; both are found on the `PATH` after `pip install
#' TotalSegmentator` or `pip install lungmask` (see [check_tools()]).
#'
#' - `totalseg_chest()` runs the openly licensed `total` task of
#'   TotalSegmentator restricted (`--roi_subset`) to the thoracic
#'   structures chosen in `structures`: the five lung lobes, ribs 1-12 on
#'   both sides, sternum, costal cartilages, clavicles and scapulae,
#'   thoracic vertebrae, heart, aorta and trachea. One mask file per
#'   structure is written.
#' - `totalseg_effusion()` runs the `pleural_pericard_effusion` task,
#'   trained on the CC BY 4.0 effusion data set listed in [thx_datasets()].
#' - `lungmask_segment()` runs lungmask (Hofmanninger et al. 2020), whose
#'   `R231` model labels the right lung 1 and the left lung 2, the scheme
#'   of [thx_labels()] `"lungs"`. Its `LTRCLobes` model labels left upper
#'   1, left lower 2, right upper 3, right middle 4 and right lower lobe 5,
#'   which differs from the `"lobes"` scheme; [lung_label_map()] builds
#'   that scheme from TotalSegmentator lobe masks.
#'
#' Outputs are written next to the input unless a folder or file is given.
#' An existing output made from the same input and arguments is reused,
#' unless `overwrite = TRUE`; a receipt with checksums records what was
#' run. Automatic masks are a starting point: check them (for instance
#' with [plot_slice()]) before measuring, and note that models trained on
#' normal lungs may leave out dense, contused lung.
#'
#' @param input Character. Path to the chest CT (`.nii` or `.nii.gz`).
#' @param output_dir Character. Folder for the TotalSegmentator output.
#'   Default: `<input>_totalseg_<task>` next to the input.
#' @param output Character. Output file of `lungmask_segment()`. Default:
#'   `<input>_lungmask.nii.gz` next to the input.
#' @param structures Character. Groups of thoracic structures for
#'   `totalseg_chest()`: any of `"lungs"`, `"ribs"`, `"sternum"`,
#'   `"shoulder_girdle"`, `"spine"`, `"mediastinum"`. Default all.
#' @param model Character. lungmask model: `"R231"` (lungs, default),
#'   `"LTRCLobes"` (lobes) or `"R231CovidWeb"`.
#' @param device Character. `"cpu"`, `"gpu"` or `"gpu:X"`.
#' @param fast Logical. Use TotalSegmentator's faster 3 mm model. Default
#'   `FALSE`.
#' @param overwrite Logical. Run again even if the output exists. Default
#'   `FALSE`.
#' @param verbose Logical. Print the command and the tool's output.
#'   Default `TRUE`.
#' @return `totalseg_chest()` and `totalseg_effusion()`: path of the output
#'   folder with attribute `files` (one mask per structure).
#'   `lungmask_segment()`: path of the label map. `NA` with a warning if the
#'   tool fails.
#' @references Wasserthal J, Breit HC, Meyer MT, et al. (2023).
#'   TotalSegmentator: robust segmentation of 104 anatomic structures in CT
#'   images. *Radiology: Artificial Intelligence* 5(5):e230024.
#'   \doi{10.1148/ryai.230024}
#'
#'   Hofmanninger J, Prayer F, Pan J, et al. (2020). Automatic lung
#'   segmentation in routine imaging is primarily a data diversity problem,
#'   not a methodology problem. *European Radiology Experimental* 4:50.
#'   \doi{10.1186/s41747-020-00173-2}
#' @seealso [lung_label_map()], [check_tools()]
#' @export
#' @examples
#' \dontrun{
#' out <- totalseg_chest("chest_ct.nii.gz", structures = c("lungs", "ribs"))
#' lungs <- lung_label_map(out, scheme = "lungs")
#' totalseg_effusion("chest_ct.nii.gz")
#' lungmask_segment("chest_ct.nii.gz")
#' }
totalseg_chest <- function(input, output_dir = NULL,
                           structures = c("lungs", "ribs", "sternum",
                                          "shoulder_girdle", "spine",
                                          "mediastinum"),
                           device = "cpu", fast = FALSE, overwrite = FALSE,
                           verbose = TRUE) {
  check_nifti_input(input)
  structures <- rlang::arg_match(structures, multiple = TRUE)
  rois <- unlist(thoracic_rois()[structures], use.names = FALSE)
  output_dir <- output_dir %||% paste0(nii_stem(input), "_totalseg_chest")
  expected <- file.path(output_dir, paste0(rois, ".nii.gz"))
  args <- c("-i", input, "-o", output_dir, "--roi_subset", rois,
            "--device", device)
  if (isTRUE(fast)) args <- c(args, "--fast")
  run_totalseg(input, output_dir, expected, args, overwrite, verbose)
}

#' @rdname totalseg_chest
#' @export
totalseg_effusion <- function(input, output_dir = NULL, device = "cpu",
                              overwrite = FALSE, verbose = TRUE) {
  check_nifti_input(input)
  output_dir <- output_dir %||%
    paste0(nii_stem(input), "_totalseg_pleural_pericard_effusion")
  expected <- file.path(output_dir, c("pleural_effusion.nii.gz",
                                      "pericardial_effusion.nii.gz"))
  args <- c("-i", input, "-o", output_dir, "-ta", "pleural_pericard_effusion",
            "--device", device)
  run_totalseg(input, output_dir, expected, args, overwrite, verbose)
}

#' @rdname totalseg_chest
#' @export
lungmask_segment <- function(input, output = NULL,
                             model = c("R231", "LTRCLobes", "R231CovidWeb"),
                             overwrite = FALSE, verbose = TRUE) {
  check_nifti_input(input)
  model <- rlang::arg_match(model)
  output <- output %||% paste0(nii_stem(input), "_lungmask.nii.gz")
  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  args <- c(input, output, "--modelname", model)
  request <- tool_request("lungmask", args, input, NULL)
  if (reuse_output(output, overwrite, verbose, request)) {
    return(output)
  }
  transaction <- begin_tool_outputs(output, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("lungmask", args, verbose = verbose)
  tool_result(res, output, "lungmask", request, transaction)
}

#' Build a Lung or Lobe Label Map from TotalSegmentator Masks
#'
#' Combines the five lobe masks written by [totalseg_chest()] into one
#' label map in the `"lungs"` scheme (1 right, 2 left lung) or the
#' `"lobes"` scheme (1-5, see [thx_labels()]), ready for
#' [lung_aeration()] and [contusion_percent()].
#'
#' @param x Folder with the TotalSegmentator output (the result of
#'   [totalseg_chest()]).
#' @param scheme Character. `"lungs"` (default) or `"lobes"`.
#' @param output Character. Optional path to write the map as NIfTI.
#' @return A `thx_image` label map (invisibly if written to `output`).
#' @export
#' @examples
#' # Five lobe masks on a 4 x 1 x 1 grid
#' dir <- tempfile()
#' dir.create(dir)
#' lobes <- c("lung_upper_lobe_right", "lung_middle_lobe_right",
#'            "lung_lower_lobe_right", "lung_upper_lobe_left",
#'            "lung_lower_lobe_left")
#' for (i in seq_along(lobes)) {
#'   a <- array(0L, c(5, 1, 1))
#'   a[i] <- 1L
#'   write_image(as_thx_image(a), file.path(dir, paste0(lobes[i], ".nii.gz")))
#' }
#' lung_label_map(dir)$data[, 1, 1]
#' lung_label_map(dir, scheme = "lobes")$data[, 1, 1]
lung_label_map <- function(x, scheme = c("lungs", "lobes"), output = NULL) {
  scheme <- rlang::arg_match(scheme)
  check_string(x)
  lobes <- c("lung_upper_lobe_right", "lung_middle_lobe_right",
             "lung_lower_lobe_right", "lung_upper_lobe_left",
             "lung_lower_lobe_left")
  files <- file.path(x, paste0(lobes, ".nii.gz"))
  if (!all(file.exists(files))) {
    cli::cli_abort(c(
      "{.arg x} must hold the five TotalSegmentator lobe masks.",
      "x" = "Missing: {.file {basename(files[!file.exists(files)])}}."
    ), class = "thoraximagR_error_input")
  }
  ref <- read_image(files[1])
  values <- if (scheme == "lungs") c(1L, 1L, 1L, 2L, 2L) else 1:5
  out <- array(0L, dim(ref$data))
  for (i in seq_along(files)) {
    m <- resolve_paired_image(files[i], ref, arg = basename(files[i]))
    out[!is.na(m$data) & m$data != 0] <- values[i]
  }
  img <- new_thx_image(out, ref$pixdim, ref$affine, NA_character_)
  if (!is.null(output)) {
    write_image(img, output)
    return(invisible(img))
  }
  img
}

# Internal ----------------------------------------------------------------

thoracic_rois <- function() {
  list(
    lungs = c("lung_upper_lobe_left", "lung_lower_lobe_left",
              "lung_upper_lobe_right", "lung_middle_lobe_right",
              "lung_lower_lobe_right"),
    ribs = c(paste0("rib_left_", 1:12), paste0("rib_right_", 1:12)),
    sternum = c("sternum", "costal_cartilages"),
    shoulder_girdle = c("clavicula_left", "clavicula_right",
                        "scapula_left", "scapula_right"),
    spine = paste0("vertebrae_T", 1:12),
    mediastinum = c("heart", "aorta", "trachea", "esophagus")
  )
}

run_totalseg <- function(input, output_dir, expected, args, overwrite,
                         verbose) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  request <- tool_request("TotalSegmentator", args, input, NULL)
  if (reuse_output(expected, overwrite, verbose, request)) {
    return(structure(output_dir, files = expected))
  }
  transaction <- begin_tool_outputs(expected, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("TotalSegmentator", args, verbose = verbose)
  out <- tool_result(res, expected, "TotalSegmentator", request, transaction)
  if (all(is.na(out))) {
    return(NA_character_)
  }
  structure(output_dir, files = expected)
}
