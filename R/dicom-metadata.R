#' Extract DICOM Header Metadata
#'
#' Walks a DICOM directory tree and extracts key header fields (StudyDate,
#' Modality, SeriesDescription, MagneticFieldStrength, etc.) from every
#' DICOM series. A session with multiple series requires explicit selection.
#' By default this is done in R with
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
#' @param granularity Character. `"session"` (default) requires exactly one
#'   selected series per session. `"series"` writes a row for every series.
#' @param series_uid Character vector or `NULL`. Select these exact
#'   SeriesInstanceUID values before checking session ambiguity. Unknown
#'   requested UIDs are errors; unselected sessions are omitted.
#' @return Character. Path to output CSV (invisible). The CSV has one row
#'   per selected series with the columns `pat_id`, `session`, `dcm_path`,
#'   `study_date`, `modality`, `series_description`, `field_strength`,
#'   `manufacturer`, `scanner_model`, `slice_thickness`, `pixel_spacing`,
#'   `rows`, `columns`, `institution`, `kernel`, `gantry_tilt`, `kvp` and
#'   `contrast_agent`, plus `study_instance_uid`, `series_instance_uid`,
#'   `series_number`, `series_key`, `n_files`, `n_frames`, `multiframe`,
#'   `metadata_scope`, `metadata_consistent` and `varying_fields`.
#' @details Files are grouped by SeriesInstanceUID. A file without that UID
#'   remains a separate, explicitly named `file:` group; it is never assumed
#'   to belong to another series. The representative header is the first
#'   file in byte-sorted path order within each series. `varying_fields`
#'   lists metadata columns that differ within it; inspect these before
#'   treating the representative values as series-wide constants.
#'
#'   Only top-level fields are extracted. Enhanced multiframe objects are
#'   counted using NumberOfFrames, but shared/per-frame functional-group
#'   geometry is not flattened or interpreted. `metadata_scope` records
#'   `"top-level-only"` for every row and `multiframe` flags these objects.
#'   Unreadable candidate files are errors, so a failed scan cannot silently
#'   disappear from the inventory. DICOMDIR is excluded.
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
                                   python = Sys.getenv("PYTHON_BIN", "python3"),
                                   granularity = c("session", "series"),
                                   series_uid = NULL) {
  rlang::check_required(dicom_dir)
  rlang::check_required(output_csv)
  engine <- rlang::arg_match(engine)
  granularity <- rlang::arg_match(granularity)
  if (!is.null(series_uid) && (!is.character(series_uid) || anyNA(series_uid) ||
      !length(series_uid) || any(!nzchar(series_uid)))) {
    cli::cli_abort("{.arg series_uid} must be a nonempty character vector of exact UIDs.",
                   class = "thoraximagR_error_input")
  }

  if (!dir.exists(dicom_dir)) {
    cli::cli_abort("DICOM directory not found: {.path {dicom_dir}}",
                   class = "thoraximagR_error_input")
  }
  if (engine == "r") {
    return(invisible(dicom_metadata_r(dicom_dir, output_csv, granularity, series_uid)))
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
    args = c(shQuote(script), shQuote(dicom_dir), shQuote(output_csv),
             "--granularity", granularity,
             unlist(lapply(series_uid, function(x) c("--series-uid", shQuote(x))))),
    stdout = "", stderr = ""
  )

  if (exit_code != 0L || !file.exists(output_csv)) {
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
dicom_metadata_r <- function(dicom_dir, output_csv, granularity = "session", series_uid = NULL) {
  rows <- list()
  extra_fields <- c(StudyInstanceUID = "study_instance_uid",
                     SeriesInstanceUID = "series_instance_uid", SeriesNumber = "series_number")
  fields <- c(dicom_metadata_fields, extra_fields)
  for (pat in sort_c(list.dirs(dicom_dir, recursive = FALSE))) {
    for (ses in sort_c(list.dirs(pat, recursive = FALSE))) {
      files <- sort_c(list.files(ses, recursive = TRUE, full.names = TRUE))
      files <- files[(grepl("\\.dcm$", files, ignore.case = TRUE) |
                       !grepl("\\.[^/]*$", basename(files))) &
                       toupper(basename(files)) != "DICOMDIR"]
      if (!length(files)) next
      for (f in files) {
        hdr <- tryCatch(read_dicom_header(f), error = function(e) {
          cli::cli_abort("Cannot inventory candidate DICOM {.path {f}}.",
                         class = "thoraximagR_error_dicom", parent = e)
        })
        vals <- vapply(names(fields), function(k) {
          v <- dicom_value(hdr, k)
          if (is.na(v)) "" else v
        }, character(1))
        vals[["PixelSpacing"]] <- gsub("\\\\", "x", vals[["PixelSpacing"]])
        d <- vals[["StudyDate"]]
        if (nchar(d) == 8L) vals[["StudyDate"]] <- paste(substr(d, 1, 4),
          substr(d, 5, 6), substr(d, 7, 8), sep = "-")
        time <- sub("\\..*$", "", vals[["StudyTime"]])
        if (nchar(time) >= 4L) {
          time <- gsub(" ", "0", formatC(time, width = -6, flag = " "))
          vals[["StudyTime"]] <- paste(substr(time, 1, 2), substr(time, 3, 4),
                                        substr(time, 5, 6), sep = ":")
        }
        frames <- dicom_value(hdr, "NumberOfFrames")
        frames <- if (is.na(frames) || !nzchar(frames)) 1 else suppressWarnings(as.numeric(frames))
        if (!is.finite(frames) || frames < 1 || frames != trunc(frames)) {
          cli::cli_abort("Invalid NumberOfFrames in {.path {f}}.", class = "thoraximagR_error_dicom")
        }
        uid <- vals[["SeriesInstanceUID"]]
        key <- if (nzchar(uid)) paste0("uid:", uid) else {
          paste0("file:", substring(f, nchar(ses) + 2))
        }
        row <- c(pat_id = basename(pat), session = basename(ses), dcm_path = f,
                 stats::setNames(vals, fields), series_key = key, frames = as.character(frames))
        rows[[length(rows) + 1L]] <- as.list(row)
      }
    }
  }
  if (!length(rows)) {
    cli::cli_abort("No DICOM metadata extracted; no output was written.",
                   class = "thoraximagR_error_dicom")
  }
  all <- do.call(rbind, lapply(rows, as.data.frame, stringsAsFactors = FALSE))
  if (!is.null(series_uid)) {
    missing <- setdiff(series_uid, all$series_instance_uid)
    if (length(missing)) cli::cli_abort("Requested series UID not found: {.val {missing}}.",
                                      class = "thoraximagR_error_input")
    all <- all[all$series_instance_uid %in% series_uid, , drop = FALSE]
  }
  groups <- unique(all[c("pat_id", "session", "series_key")])
  groups <- groups[order(groups$pat_id, groups$session, groups$series_key, method = "radix"), ]
  if (granularity == "session" && anyDuplicated(groups[c("pat_id", "session")])) {
    cli::cli_abort(c("Multiple DICOM series in a session; no output was written.",
      "i" = "Use granularity = 'series' or select exact series_uid values."),
      class = "thoraximagR_error_input")
  }
  out <- lapply(seq_len(nrow(groups)), function(i) {
    g <- groups[i, ]
    entries <- all[all$pat_id == g$pat_id & all$session == g$session &
                     all$series_key == g$series_key, , drop = FALSE]
    varying <- names(fields)[vapply(unname(fields), function(k) {
      length(unique(entries[[k]])) > 1L
    }, logical(1))]
    if (any(c("StudyInstanceUID", "Modality", "SeriesNumber") %in% varying)) {
      cli::cli_abort("Conflicting study/modality/series-number headers for one SeriesInstanceUID.",
                     class = "thoraximagR_error_dicom")
    }
    row <- entries[1, setdiff(names(entries), "frames"), drop = FALSE]
    row$n_files <- nrow(entries)
    row$n_frames <- sum(as.numeric(entries$frames))
    row$multiframe <- any(as.numeric(entries$frames) > 1)
    row$metadata_scope <- "top-level-only"
    row$metadata_consistent <- !length(varying)
    row$varying_fields <- paste(unname(fields[varying]), collapse = ";")
    row
  })
  out <- do.call(rbind, out)
  dicom_atomic_csv(out, output_csv)
  cli::cli_alert_success("DICOM metadata saved: {.path {output_csv}}")
  output_csv
}

# Sort as Python does (by bytes), independent of the locale.
sort_c <- function(x) sort(x, method = "radix")
