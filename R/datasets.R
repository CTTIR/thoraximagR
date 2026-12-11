#' Chest Imaging Datasets for Research and Teaching
#'
#' A catalogue of chest CT, chest X-ray and tabular datasets that are useful
#' for developing, validating and teaching the analysis of thoracic injuries:
#' pneumothorax, pleural effusion and rib fracture sets, normal-anatomy CT
#' with organ masks and DICOM sources. No open CT dataset with masks of
#' pneumothorax, haemothorax or pulmonary contusion exists (December 2026);
#' the synthetic phantoms of the package fill that gap for teaching. It records for each dataset the modality, size,
#' labels, clinical variables, how to get access and the licence.
#'
#' Two columns help to decide what a dataset can be used for:
#' `use_academic` (research and teaching at an academic institution is
#' allowed, possibly after registration or an agreement) and
#' `redistributable` (the licence allows sharing copies, e.g. in course
#' material; `TRUE` only for CC0 and CC BY). Always read the licence on the
#' dataset's page: the catalogue summarises it as of December 2026.
#'
#' @param modality Character or `NULL`. Keep datasets whose `modality`
#'   contains this text (case-insensitive), e.g. `"CT"` or `"pneumothorax"`.
#' @param open_only Logical. Keep only datasets that can be downloaded
#'   without registration. Default `FALSE`.
#' @return Tibble with columns `id`, `name`, `modality`, `n`, `labels`,
#'   `clinical`, `access`, `licence`, `use_academic`, `redistributable`,
#'   `url`, `doi`, `download_url`, `download_size_mb` and `notes`.
#' @seealso [download_dataset()]
#' @export
#' @examples
#' thx_datasets()
#' thx_datasets(modality = "CXR")[, c("id", "n", "licence")]
#' thx_datasets(open_only = TRUE)$id
thx_datasets <- function(modality = NULL, open_only = FALSE) {
  file <- system.file("extdata", "datasets.csv", package = "thoraximagR",
                      mustWork = TRUE)
  out <- readr::read_csv(file, show_col_types = FALSE,
                         col_types = readr::cols(.default = "c"))
  out$use_academic <- as.logical(out$use_academic)
  out$redistributable <- as.logical(out$redistributable)
  out$download_size_mb <- as.numeric(out$download_size_mb)
  if (!is.null(modality)) {
    out <- out[grepl(modality, out$modality, ignore.case = TRUE), ]
  }
  if (isTRUE(open_only)) {
    out <- out[grepl("^open", out$access), ]
  }
  out
}

#' Download an Open Dataset
#'
#' Downloads a dataset of [thx_datasets()] that can be fetched without
#' registration, into a cache folder. For datasets that need registration,
#' an agreement or an application, it prints how to get access and returns
#' `NA`: `thoraximagR` never downloads data on the user's behalf that requires
#' accepting terms.
#'
#' Imaging Data Commons collections are many DICOM series;
#' `download_dataset()` prints the command to fetch a selection with the
#' `idc-index` Python package instead of downloading them itself.
#'
#' Downloads can be large (see `download_size_mb`); for patient data,
#' store them where your institution's data protection rules allow.
#'
#' @param id Character. Dataset `id` from [thx_datasets()].
#' @param dest Character. Folder to download into. Default
#'   [thx_cache_dir()].
#' @param overwrite Logical. Download again if the file exists. Default
#'   `FALSE`.
#' @return The path of the downloaded file, or `NA` (invisibly) when the
#'   dataset cannot be downloaded directly.
#' @export
#' @examples
#' # Datasets with an application process only print how to get access:
#' download_dataset("vindr-cxr")
#'
#' \dontrun{
#' # About 1 GB: chest X-rays with pneumothorax masks (CC BY 4.0)
#' download_dataset("ptx-498")
#' }
download_dataset <- function(id, dest = thx_cache_dir(), overwrite = FALSE) {
  check_string(id)
  cat <- thx_datasets()
  row <- cat[cat$id == id, ]
  if (nrow(row) != 1L) {
    cli::cli_abort(
      c("Unknown dataset {.val {id}}.", "i" = "See {.fn thx_datasets}."),
      class = "thoraximagR_error_input"
    )
  }
  url <- row$download_url
  if (is.na(url) || !nzchar(url)) {
    cli::cli_inform(c(
      "i" = "{row$name} cannot be downloaded directly.",
      " " = "Access: {row$access}.",
      " " = "Licence: {row$licence}.",
      " " = "See {.url {row$url}}."
    ))
    return(invisible(NA_character_))
  }
  if (startsWith(url, "idc:")) {
    coll <- sub("^idc:", "", url)
    cli::cli_inform(c(
      "i" = "{row$name} is a collection of DICOM series in the Imaging Data Commons.",
      " " = "Select and download series with the Python package {.pkg idc-index}, e.g.:",
      " " = "{.code pip install idc-index}",
      " " = "{.code idc download {coll} --download-dir {file.path(dest, coll)}} (whole collection; large)",
      " " = "See {.url https://learn.canceridc.dev} for selecting a few series."
    ))
    return(invisible(NA_character_))
  }
  dir.create(dest, recursive = TRUE, showWarnings = FALSE)
  file <- file.path(dest, download_file_name(id, url))
  if (file.exists(file) && !overwrite) {
    cli::cli_alert_info("Already downloaded: {.path {file}}")
    return(file)
  }
  cli::cli_inform(c("i" = "Downloading {row$name} ({row$licence}) to {.path {file}}"))
  ok <- fetch_file(url, file)
  if (!ok) {
    cli::cli_warn("Download of {.val {id}} failed.",
                  class = "thoraximagR_warning_download")
    return(invisible(NA_character_))
  }
  file
}

#' Cache Folder of thoraximagR
#'
#' The folder where [download_dataset()] puts downloads by default:
#' `tools::R_user_dir("thoraximagR", "cache")`.
#'
#' @return Character. Path of the folder (it may not exist yet).
#' @export
#' @examples
#' thx_cache_dir()
thx_cache_dir <- function() {
  tools::R_user_dir("thoraximagR", "cache")
}

download_file_name <- function(id, url) {
  key <- sub("\\?.*$", "", basename(url))
  if (grepl("\\.zip$", key)) key else paste0(id, if (grepl("\\.zip", url)) ".zip" else "")
}

# Download one file; returns TRUE on success. A separate function so the
# tests can replace it.
fetch_file <- function(url, file) {
  old <- options(timeout = max(3600, getOption("timeout")))
  on.exit(options(old), add = TRUE)
  res <- tryCatch(
    utils::download.file(url, file, mode = "wb", quiet = TRUE),
    error = function(e) 1L
  )
  identical(as.integer(res), 0L) && file.exists(file)
}
