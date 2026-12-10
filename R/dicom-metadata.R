#' Extract DICOM Header Metadata
#'
#' Walks a DICOM directory tree and extracts key header fields (StudyDate,
#' Modality, SeriesDescription, MagneticFieldStrength, etc.) from the first
#' DICOM file per session. By default this is done in R with
#' [read_dicom_header()]; `engine = "pydicom"` uses the bundled Python
#' script and 'pydicom' instead, with the same result.
#'
#' The `pat_id` and `session` columns are taken from the folder names
#' (`<dicom_dir>/<pat_id>/<session>/`), so that they match the paths that
#' [convert_batch()] builds from the registry. The `PatientID` header,
#' which may hold an identifying hospital number, is not exported.
#' `modality` holds the DICOM code (`"MR"`, `"CT"`).
#'
#' @param dicom_dir Character. Root DICOM directory (expects
#'   `<pat_id>/<session>/` structure).
#' @param output_csv Character. Path for output CSV.
#' @param engine Character. `"r"` (default, no external software) or
#'   `"pydicom"` (Python 3 with 'pydicom').
#' @param python Character. Python executable for `engine = "pydicom"`.
#'   Default uses `PYTHON_BIN` environment variable or `"python3"`.
#' @return Character. Path to output CSV (invisible). The CSV has one row
#'   per session with the columns `pat_id`, `session`, `dcm_path`,
#'   `study_date`, `modality`, `series_description`, `field_strength`,
#'   `manufacturer`, `scanner_model`, `slice_thickness`, `pixel_spacing`,
#'   `rows`, `columns`, `institution`, `kernel`, `gantry_tilt`, `kvp` and
#'   `contrast_agent`.
#' @export
#' @examples
#' # The bundled DICOM files are synthetic 8 x 8 pixel slices of one
#' # made-up patient with two sessions.
#' dicom_root <- system.file("extdata", "dicom", package = "thoraximagR")
#' csv <- extract_dicom_metadata(dicom_root,
#'                               file.path(tempdir(), "dicom_metadata.csv"))
#' meta <- utils::read.csv(csv)
#' meta[, c("pat_id", "session", "study_date", "modality")]
#' unlink(csv)
extract_dicom_metadata <- function(dicom_dir,
                                   output_csv,
                                   engine = c("r", "pydicom"),
                                   python = Sys.getenv("PYTHON_BIN", "python3")) {
  rlang::check_required(dicom_dir)
  rlang::check_required(output_csv)
  engine <- rlang::arg_match(engine)

  if (!dir.exists(dicom_dir)) {
    cli::cli_abort("DICOM directory not found: {.path {dicom_dir}}",
                   class = "thoraximagR_error_input")
  }
  if (engine == "r") {
    return(invisible(dicom_metadata_r(dicom_dir, output_csv)))
  }

  pydicom_check <- check_pydicom(python = python, verbose = FALSE)
  if (!pydicom_check$available) {
    cli::cli_abort(c(
      "pydicom is required for DICOM metadata extraction.",
      "i" = "Install with: {.code pip install pydicom}"
    ), class = "thoraximagR_error_tool")
  }

  script <- system.file(
    "python", "extract_dicom_metadata.py",
    package = "thoraximagR"
  )
  if (!nzchar(script)) {
    cli::cli_abort(
      "Bundled Python script not found. Is thoraximagR installed correctly?",
      class = "thoraximagR_error_tool"
    )
  }

  output_dir <- dirname(output_csv)
  if (!dir.exists(output_dir)) {
    dir.create(output_dir, recursive = TRUE)
  }

  exit_code <- system2(
    command = python,
    args = c(shQuote(script), shQuote(dicom_dir), shQuote(output_csv)),
    stdout = "", stderr = ""
  )

  if (exit_code != 0L) {
    cli::cli_abort(
      "DICOM metadata extraction failed with exit code {exit_code}.",
      class = "thoraximagR_error_tool"
    )
  }

  cli::cli_alert_success("DICOM metadata saved: {.path {output_csv}}")
  invisible(output_csv)
}

# Fields of the metadata CSV: DICOM keyword -> column.
dicom_metadata_fields <- c(
  StudyDate = "study_date", StudyTime = "study_time", Modality = "modality",
  SeriesDescription = "series_description",
  MagneticFieldStrength = "field_strength", Manufacturer = "manufacturer",
  ManufacturerModelName = "scanner_model", SliceThickness = "slice_thickness",
  PixelSpacing = "pixel_spacing", Rows = "rows", Columns = "columns",
  InstitutionName = "institution", ConvolutionKernel = "kernel",
  GantryDetectorTilt = "gantry_tilt", KVP = "kvp",
  ContrastBolusAgent = "contrast_agent"
)

# R engine of extract_dicom_metadata(): same output as the Python script.
dicom_metadata_r <- function(dicom_dir, output_csv) {
  rows <- list()
  for (pat in sort_c(list.dirs(dicom_dir, recursive = FALSE))) {
    for (ses in sort_c(list.dirs(pat, recursive = FALSE))) {
      hdr <- NULL
      files <- sort_c(list.files(ses, recursive = TRUE, full.names = TRUE))
      files <- files[grepl("\\.dcm$", files, ignore.case = TRUE) |
                       !grepl("\\.[^/]*$", basename(files))]
      for (f in files) {
        hdr <- tryCatch(read_dicom_header(f), error = function(e) NULL)
        if (!is.null(hdr)) break
      }
      if (is.null(hdr)) {
        cli::cli_warn("No DICOM found in {.path {ses}}",
                      class = "thoraximagR_warning_dicom")
        next
      }
      vals <- vapply(names(dicom_metadata_fields), function(k) {
        v <- dicom_value(hdr, k)
        if (is.na(v)) "" else v
      }, character(1))
      vals[["PixelSpacing"]] <- gsub("\\\\", "x", vals[["PixelSpacing"]])
      d <- vals[["StudyDate"]]
      if (nchar(d) == 8L) {
        vals[["StudyDate"]] <- paste(substr(d, 1, 4), substr(d, 5, 6),
                                     substr(d, 7, 8), sep = "-")
      }
      t <- sub("\\..*$", "", vals[["StudyTime"]])
      if (nchar(t) >= 4L) {
        t <- formatC(t, width = -6, flag = " ")
        t <- gsub(" ", "0", t)
        vals[["StudyTime"]] <- paste(substr(t, 1, 2), substr(t, 3, 4),
                                     substr(t, 5, 6), sep = ":")
      }
      row <- c(pat_id = basename(pat), session = basename(ses), dcm_path = f,
               stats::setNames(vals, dicom_metadata_fields))
      rows[[length(rows) + 1L]] <- as.list(row)
    }
  }
  if (length(rows) == 0L) {
    cli::cli_warn("No DICOM metadata extracted.",
                  class = "thoraximagR_warning_dicom")
    return(output_csv)
  }
  dir.create(dirname(output_csv), recursive = TRUE, showWarnings = FALSE)
  out <- do.call(rbind, lapply(rows, as.data.frame, stringsAsFactors = FALSE))
  utils::write.csv(out, output_csv, row.names = FALSE, na = "")
  cli::cli_alert_success("DICOM metadata saved: {.path {output_csv}}")
  output_csv
}

# Sort as Python does (by bytes), independent of the locale.
sort_c <- function(x) sort(x, method = "radix")
