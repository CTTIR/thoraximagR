#' Convert DICOM to NIfTI
#'
#' Converts a single session's DICOM files to NIfTI format using dcm2niix.
#'
#' @param dicom_dir Character. Path to session DICOM directory.
#' @param output_dir Character. Path for NIfTI output.
#' @param compress Logical. Gzip output. Default `TRUE`.
#' @param verbose Logical. Print progress. Default `TRUE`.
#' @return Character vector of the NIfTI paths in `output_dir`. An error is
#'   raised if 'dcm2niix' exits with a non-zero status.
#' @export
#' @examples
#' \donttest{
#' # Needs the external 'dcm2niix' converter. Converts one session of the
#' # bundled synthetic DICOM files.
#' if (check_dcm2niix(verbose = FALSE)$available) {
#'   session <- system.file("extdata", "dicom", "THX001", "ses-01",
#'                          package = "thoraximagR")
#'   convert_dcm2niix(session, file.path(tempdir(), "nifti", "ses-01"))
#' }
#' }
convert_dcm2niix <- function(dicom_dir,
                             output_dir,
                             compress = TRUE,
                             verbose = TRUE) {
  rlang::check_required(dicom_dir)
  rlang::check_required(output_dir)

  if (!dir.exists(dicom_dir)) {
    cli::cli_abort("DICOM directory not found: {.path {dicom_dir}}",
                   class = "thoraximagR_error_input")
  }

  dcm2niix_check <- check_dcm2niix(verbose = FALSE)
  if (!dcm2niix_check$available) {
    cli::cli_abort(c(
      "dcm2niix is required for DICOM conversion.",
      "i" = "Install from {.url https://github.com/rordenlab/dcm2niix}"
    ), class = "thoraximagR_error_tool")
  }

  if (!dir.exists(output_dir)) {
    dir.create(output_dir, recursive = TRUE)
  }

  compress_flag <- if (compress) "y" else "n"
  args <- c("-z", compress_flag, "-o", shQuote(output_dir), shQuote(dicom_dir))

  if (verbose) cli::cli_inform("Converting: {.path {dicom_dir}}")

  log <- suppressWarnings(
    system2(dcm2niix_check$path, args = args, stdout = TRUE, stderr = TRUE)
  )
  status <- attr(log, "status")
  if (!is.null(status) && status != 0L) {
    cli::cli_abort(c(
      "dcm2niix failed with exit code {status} for {.path {dicom_dir}}.",
      "i" = "{utils::tail(log, 3)}"
    ), class = "thoraximagR_error_tool")
  }

  ext <- if (compress) "\\.nii\\.gz$" else "\\.nii$"
  outputs <- list.files(output_dir, pattern = ext, full.names = TRUE)

  if (verbose) {
    cli::cli_alert_success(
      "Converted {length(outputs)} file{?s} to {.path {output_dir}}"
    )
  }

  outputs
}

#' Batch Convert DICOM to NIfTI
#'
#' Iterates over a registry and converts all sessions from DICOM to NIfTI.
#'
#' @param registry Data frame with `pat_id` and `session` columns.
#' @param dicom_root Character. Root DICOM directory.
#' @param nifti_root Character. Root NIfTI output directory.
#' @param compress Logical. Gzip output. Default `TRUE`.
#' @param verbose Logical. Print progress. Default `TRUE`.
#' @return Tibble with columns: `pat_id`, `session`, `status`, `n_files`.
#' @export
#' @examples
#' reg <- data.frame(pat_id = c("THX001", "THX001"),
#'                   session = c("ses-01", "ses-02"))
#' # A session that cannot be converted (here: its DICOM folder is missing)
#' # gets status "error" and a warning; the batch carries on.
#' convert_batch(reg[1, ],
#'   dicom_root = file.path(tempdir(), "dicom"),
#'   nifti_root = file.path(tempdir(), "nifti")
#' )
#'
#' \donttest{
#' # Needs the external 'dcm2niix' converter: both sessions of the bundled
#' # synthetic DICOM files.
#' if (check_dcm2niix(verbose = FALSE)$available) {
#'   convert_batch(reg[1:2, ],
#'     dicom_root = system.file("extdata", "dicom", package = "thoraximagR"),
#'     nifti_root = file.path(tempdir(), "nifti")
#'   )
#' }
#' }
convert_batch <- function(registry,
                          dicom_root,
                          nifti_root,
                          compress = TRUE,
                          verbose = TRUE) {
  rlang::check_required(registry)
  rlang::check_required(dicom_root)
  rlang::check_required(nifti_root)

  required_cols <- c("pat_id", "session")
  missing_cols <- setdiff(required_cols, names(registry))
  if (length(missing_cols) > 0) {
    cli::cli_abort("Registry missing columns: {.field {missing_cols}}",
                   class = "thoraximagR_error_input")
  }

  results <- vector("list", nrow(registry))

  for (i in seq_len(nrow(registry))) {
    pid <- registry$pat_id[i]
    ses <- registry$session[i]

    dicom_dir <- file.path(dicom_root, pid, ses)
    nifti_dir <- file.path(nifti_root, pid, ses)

    status <- "success"
    n_files <- 0L

    tryCatch(
      {
        outputs <- convert_dcm2niix(
          dicom_dir, nifti_dir,
          compress = compress, verbose = verbose
        )
        n_files <- length(outputs)
      },
      error = function(e) {
        status <<- "error"
        if (verbose) {
          cli::cli_warn(
            "Conversion failed for {pid}/{ses}: {conditionMessage(e)}",
            class = "thoraximagR_warning_tool"
          )
        }
      }
    )

    results[[i]] <- tibble::tibble(
      pat_id = pid,
      session = ses,
      status = status,
      n_files = n_files
    )
  }

  result_df <- dplyr::bind_rows(results)

  if (verbose) {
    n_ok <- sum(result_df$status == "success")
    n_err <- sum(result_df$status == "error")
    cli::cli_inform("Batch conversion: {n_ok} succeeded, {n_err} failed.")
  }

  result_df
}
