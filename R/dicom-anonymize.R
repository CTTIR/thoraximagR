#' Anonymise DICOM Files
#'
#' Replaces identifying header fields and removes private tags in every file
#' below `dicom_dir`. By default this is done in R; `engine = "pydicom"`
#' uses the bundled Python script and 'pydicom' instead. Each
#' patient folder (`<dicom_dir>/<folder>/`) gets a new ID `<prefix>001`,
#' `<prefix>002`, ... in alphabetical folder order; the mapping from folder
#' name to new ID is saved to `mapping_csv`.
#'
#' @param dicom_dir Character. Root DICOM directory.
#' @param mapping_csv Character. Path for ID mapping output. **Store securely!**
#' @param prefix Character. Anonymised ID prefix. Default `"THX"`.
#' @param engine Character. `"r"` (default, no external software) or
#'   `"pydicom"` (Python 3 with 'pydicom').
#' @param python Character. Python executable for `engine = "pydicom"`.
#'   Default uses `PYTHON_BIN` environment variable or `"python3"`.
#' @param output_dir Character or `NULL`. Write a separate tree here, keeping
#'   patient/session folder names; `NULL` retains the in-place behavior.
#'   Input and output directories must not overlap. Existing output files
#'   require `overwrite = TRUE`.
#' @param dry_run Logical. Parse and validate every input without writing
#'   DICOM files, the mapping or the report. Does not certify that files
#'   already on disk have been de-identified.
#' @param report Logical. Return the per-file data frame instead of the
#'   integer exit code. Its `exit_code` attribute is 0 for a complete run
#'   and 1 if any file failed or was skipped.
#' @param report_csv Character. Per-file receipt, by default beside the
#'   mapping. It contains original paths and must also be stored securely.
#' @param overwrite Logical. Permit replacement of existing separate outputs
#'   and existing mapping/report files. In-place DICOM replacement is the
#'   documented default and does not require this flag.
#' @return Invisibly, integer 0 only when all inventoried files completed
#'   (or passed validation in a dry run), otherwise 1 with a warning. With
#'   `report = TRUE`, a data frame of input/output paths, anonymous IDs,
#'   statuses and messages. Failures never receive a completion marker.
#' @export
#'
#' @details
#' **WARNING:** With `output_dir = NULL`, this modifies files in-place.
#' Create a backup first. Each file is fully rewritten in a sibling temporary
#' file, then replaced by rename; a failed write preserves the original.
#' The CSV receipt is updated after each file; a `pending` entry indicates
#' an interrupted run. No whole-batch transaction is promised.
#' The mapping CSV must NOT be stored in the project directory.
#'
#' What is changed (both engines), following the Basic Application Level
#' Confidentiality Profile of DICOM PS3.15 for people and places:
#' `PatientID` is set to the new ID; `PatientName`, `PatientBirthDate`,
#' `ReferringPhysicianName`, `AccessionNumber` and `StudyID` are emptied;
#' other patient identifiers (`OtherPatientIDs`, `OtherPatientNames`,
#' `OtherPatientIDsSequence`, `PatientBirthName`, `PatientMotherBirthName`,
#' `PatientBirthTime`, `PatientAddress`, `PatientTelephoneNumbers`,
#' `MedicalRecordLocator`, `MilitaryRank`, `BranchOfService`,
#' `EthnicGroup`, `PatientComments`, `AdmissionID`), the names of
#' physicians and operators, institution, department, station and device
#' serial number, request and order attributes (`RequestAttributesSequence`,
#' `ReferencedPatientSequence`, ...) are removed, as are all private tags
#' and group lengths, as are patient, study and image comments. Sequences
#' are processed at every depth. `PatientIdentityRemoved` is set to `YES`
#' and `DeidentificationMethod` names this function. Kept are the
#' dates and times of the study (needed for the time since injury), UIDs
#' (needed to link series and follow-up scans; they can encode the date
#' and site, so replace them before sharing data outside the institution),
#' `PatientSex`, `PatientAge`, free-text descriptions such as
#' `SeriesDescription`, and burned-in annotations in the pixel data. Folder
#' names are not changed, so rename folders that carry names or hospital
#' numbers yourself. DICOMDIR files are not changed but reported (delete
#' and regenerate them). Check the result against your data protection
#' requirements before sharing data.
#'
#' @examples
#' # Works on a copy of the bundled synthetic DICOM files, because the
#' # files are changed in place.
#' work <- file.path(tempdir(), "anon-example")
#' dir.create(work, showWarnings = FALSE)
#' file.copy(system.file("extdata", "dicom", package = "thoraximagR"), work,
#'           recursive = TRUE)
#' mapping <- file.path(tempdir(), "secure", "id_mapping.csv")
#' anonymize_dicom(file.path(work, "dicom"), mapping)
#' utils::read.csv(mapping)
#' f <- file.path(work, "dicom", "THX001", "ses-01", "IM0001.dcm")
#' dicom_value(read_dicom_header(f), "PatientID")
#' unlink(c(work, dirname(mapping)), recursive = TRUE)
anonymize_dicom <- function(dicom_dir,
                            mapping_csv,
                            prefix = "THX",
                            engine = c("r", "pydicom"),
                            python = Sys.getenv("PYTHON_BIN", "python3"),
                            output_dir = NULL, dry_run = FALSE, report = FALSE,
                            report_csv = paste0(mapping_csv, ".files.csv"),
                            overwrite = FALSE) {
  rlang::check_required(dicom_dir)
  rlang::check_required(mapping_csv)
  engine <- rlang::arg_match(engine)
  for (x in list(dicom_dir, mapping_csv, prefix, report_csv)) check_string(x)
  for (x in list(dry_run, report, overwrite)) {
    if (!is.logical(x) || length(x) != 1L || is.na(x)) {
      cli::cli_abort("Flags must be TRUE or FALSE.", class = "thoraximagR_error_input")
    }
  }
  if (!nzchar(prefix) || grepl("[\r\n]", prefix)) {
    cli::cli_abort("The ID prefix must be nonempty and contain no newline.",
                   class = "thoraximagR_error_input")
  }
  if (!dir.exists(dicom_dir)) {
    cli::cli_abort("DICOM directory not found: {.path {dicom_dir}}",
                   class = "thoraximagR_error_input")
  }
  dicom_dir <- normalizePath(dicom_dir, winslash = "/", mustWork = TRUE)
  if (!is.null(output_dir)) {
    check_string(output_dir)
    output_dir <- dicom_absolute_path(output_dir)
    if (dicom_paths_overlap(dicom_dir, output_dir)) {
      cli::cli_abort("Input and output DICOM directories must not overlap.",
                     class = "thoraximagR_error_input")
    }
  }
  mapping_csv <- dicom_absolute_path(mapping_csv)
  report_csv <- dicom_absolute_path(report_csv)
  if (identical(mapping_csv, report_csv)) {
    cli::cli_abort("Mapping and per-file report must be different files.",
                   class = "thoraximagR_error_input")
  }
  if (!dry_run && !overwrite && any(file.exists(c(mapping_csv, report_csv)))) {
    cli::cli_abort("Mapping or report already exists; choose new paths or overwrite = TRUE.",
                   class = "thoraximagR_error_input")
  }
  if (engine == "r") {
    return(invisible(dicom_anonymize_r(dicom_dir, mapping_csv, prefix,
      output_dir, dry_run, report, report_csv, overwrite)))
  }
  pydicom_check <- check_pydicom(python = python, verbose = FALSE)
  if (!pydicom_check$available) {
    cli::cli_abort(c("pydicom is required for DICOM anonymisation.",
      "i" = "Install with: {.code pip install pydicom}"),
      class = "thoraximagR_error_tool")
  }
  script <- system.file("python", "anonymize_dicom.py", package = "thoraximagR")
  if (!nzchar(script)) {
    cli::cli_abort("Bundled Python script not found. Is thoraximagR installed correctly?",
                   class = "thoraximagR_error_tool")
  }
  receipt <- if (dry_run) tempfile(fileext = ".csv") else report_csv
  if (dry_run) on.exit(unlink(receipt), add = TRUE)
  if (!dry_run) dir.create(dirname(mapping_csv), recursive = TRUE, showWarnings = FALSE)
  if (!dry_run && is.null(output_dir)) {
    cli::cli_alert_warning("This will modify DICOM files in-place. Ensure you have a backup!")
  }
  args <- c(shQuote(script), shQuote(dicom_dir), shQuote(mapping_csv),
            shQuote(prefix), "--report", shQuote(receipt),
            if (!is.null(output_dir)) c("--output-dir", shQuote(output_dir)),
            if (dry_run) "--dry-run", if (overwrite) "--overwrite")
  exit_code <- system2(python, args, stdout = "", stderr = "")
  if (!exit_code %in% c(0L, 2L) || !file.exists(receipt)) {
    cli::cli_abort("DICOM anonymisation failed with exit code {exit_code}; no complete receipt is available.",
                   class = "thoraximagR_error_tool")
  }
  rows <- utils::read.csv(receipt, colClasses = "character", check.names = FALSE)
  invisible(dicom_batch_result(rows, report, dry_run, mapping_csv))
}

# Normalize missing output paths through their nearest existing ancestor,
# including symlink resolution, without creating directories during a dry run.
dicom_absolute_path <- function(path) {
  check_string(path)
  if (!nzchar(path)) {
    cli::cli_abort("Paths must be nonempty.", class = "thoraximagR_error_input")
  }
  suffix <- character()
  ancestor <- path.expand(path)
  while (!file.exists(ancestor) && !dir.exists(ancestor)) {
    suffix <- c(basename(ancestor), suffix)
    parent <- dirname(ancestor)
    if (identical(parent, ancestor)) break
    ancestor <- parent
  }
  base <- normalizePath(ancestor, winslash = "/", mustWork = TRUE)
  for (part in suffix) {
    if (part == "..") base <- dirname(base) else if (part != ".") base <- file.path(base, part)
  }
  base
}

dicom_paths_overlap <- function(a, b) {
  a <- sub("/+$", "", a)
  b <- sub("/+$", "", b)
  if (.Platform$OS.type == "windows") { a <- tolower(a); b <- tolower(b) }
  identical(a, b) || startsWith(a, paste0(b, "/")) || startsWith(b, paste0(a, "/"))
}

dicom_separate_destination <- function(path, output_dir, input_dir) {
  actual <- dicom_absolute_path(path)
  if (!startsWith(actual, paste0(output_dir, "/")) ||
      dicom_paths_overlap(actual, input_dir)) {
    cli::cli_abort("An output path resolves outside the separate output directory or into the input tree.",
                   class = "thoraximagR_error_input")
  }
  actual
}

# What anonymize_dicom() does with each attribute, after the Basic
# Application Level Confidentiality Profile (DICOM PS3.15 Table E.1-1):
# X = remove, Z = keep empty, ID = replace with the new ID, M = marker
# written at the top level (PatientIdentityRemoved YES, method text). Dates, sex,
# age and UIDs are kept (see the documentation).
dicom_anon_actions <- utils::read.table(text = "tag;keyword;vr;action
(0008,0050);AccessionNumber;SH;Z
(0008,0080);InstitutionName;LO;X
(0008,0081);InstitutionAddress;ST;X
(0008,0090);ReferringPhysicianName;PN;Z
(0008,0092);ReferringPhysicianAddress;ST;X
(0008,0094);ReferringPhysicianTelephoneNumbers;SH;X
(0008,1010);StationName;SH;X
(0008,1040);InstitutionalDepartmentName;LO;X
(0008,1048);PhysiciansOfRecord;PN;X
(0008,1050);PerformingPhysicianName;PN;X
(0008,1060);NameOfPhysiciansReadingStudy;PN;X
(0008,1070);OperatorsName;PN;X
(0008,1120);ReferencedPatientSequence;SQ;X
(0010,0010);PatientName;PN;Z
(0010,0020);PatientID;LO;ID
(0010,0030);PatientBirthDate;DA;Z
(0010,0032);PatientBirthTime;TM;X
(0010,1000);OtherPatientIDs;LO;X
(0010,1001);OtherPatientNames;PN;X
(0010,1002);OtherPatientIDsSequence;SQ;X
(0010,1005);PatientBirthName;PN;X
(0010,1040);PatientAddress;LO;X
(0010,1060);PatientMotherBirthName;PN;X
(0010,1080);MilitaryRank;LO;X
(0010,1081);BranchOfService;LO;X
(0010,1090);MedicalRecordLocator;LO;X
(0010,2154);PatientTelephoneNumbers;SH;X
(0010,2160);EthnicGroup;SH;X
(0010,21B0);AdditionalPatientHistory;LT;X
(0010,4000);PatientComments;LT;X
(0012,0062);PatientIdentityRemoved;CS;M
(0012,0063);DeidentificationMethod;LO;M
(0018,1000);DeviceSerialNumber;LO;X
(0020,0010);StudyID;SH;Z
(0020,4000);ImageComments;LT;X
(0032,1032);RequestingPhysician;PN;X
(0032,1033);RequestingService;LO;X
(0032,4000);StudyComments;LT;X
(0038,0010);AdmissionID;LO;X
(0040,0006);ScheduledPerformingPhysicianName;PN;X
(0040,0275);RequestAttributesSequence;SQ;X
(0040,1001);RequestedProcedureID;SH;X
(0040,2016);PlacerOrderNumberImagingServiceRequest;LO;X
(0040,2017);FillerOrderNumberImagingServiceRequest;LO;X
(0040,A123);PersonName;PN;X", sep = ";", header = TRUE,
                                       stringsAsFactors = FALSE)

# Kept for the documentation of the pydicom engine and old code paths.
dicom_anon_remove <- dicom_anon_actions$keyword[
  !dicom_anon_actions$action %in% c("ID", "M")
]

dicom_anon_method <- "thoraximagR PS3.15 subset; dates and UIDs retained"

# The two de-identification marker elements, in tag order.
dicom_anon_markers <- function(explicit) {
  c(dicom_encode_text("(0012,0062)", "CS", "YES", explicit),
    dicom_encode_text("(0012,0063)", "LO", dicom_anon_method, explicit))
}

# R engine of anonymize_dicom(): same changes as the Python script.
dicom_anonymize_r <- function(dicom_dir, mapping_csv, prefix,
                             output_dir = NULL, dry_run = FALSE,
                             report = FALSE, report_csv = paste0(mapping_csv, ".files.csv"),
                             overwrite = FALSE) {
  pats <- sort_c(list.dirs(dicom_dir, recursive = FALSE))
  anon <- sprintf("%s%03d", prefix, seq_along(pats))
  rows <- data.frame(input = character(), output = character(),
                     anon_id = character(), status = character(),
                     message = character(), stringsAsFactors = FALSE)
  for (i in seq_along(pats)) {
    files <- list.files(pats[i], recursive = TRUE, full.names = TRUE,
                        all.files = TRUE, no.. = TRUE)
    if (!length(files)) next
    relative <- substring(files, nchar(dicom_dir) + 2)
    rows <- rbind(rows, data.frame(input = files,
      output = if (is.null(output_dir)) files else file.path(output_dir, relative),
      anon_id = anon[i], status = "pending", message = "", stringsAsFactors = FALSE))
  }
  loose <- list.files(dicom_dir, full.names = TRUE, all.files = TRUE, no.. = TRUE)
  loose <- loose[!dir.exists(loose) & !loose %in% c(mapping_csv, report_csv)]
  if (length(loose)) rows <- rbind(rows, data.frame(input = loose,
    output = "", anon_id = "", status = "skipped",
    message = "File is outside a patient folder.", stringsAsFactors = FALSE))
  canonical_inputs <- vapply(rows$input, dicom_absolute_path, character(1))
  outputs <- rows$output[nzchar(rows$output)]
  canonical_outputs <- if (is.null(output_dir)) outputs else
    vapply(outputs, dicom_separate_destination, character(1),
           output_dir = output_dir, input_dir = dicom_dir)
  if (any(c(canonical_inputs, canonical_outputs) %in% c(mapping_csv, report_csv))) {
    cli::cli_abort("Mapping/report paths must not overwrite an input file.",
                   class = "thoraximagR_error_input")
  }
  if (!is.null(output_dir) && !overwrite && any(file.exists(rows$output))) {
    cli::cli_abort("An output DICOM file already exists; choose a new directory or overwrite = TRUE.",
                   class = "thoraximagR_error_input")
  }
  if (!dry_run) {
    if (is.null(output_dir)) {
      cli::cli_alert_warning("This will modify DICOM files in-place. Ensure you have a backup!")
    }
    dicom_atomic_csv(data.frame(original_id = basename(pats), anon_id = anon), mapping_csv)
    dicom_atomic_csv(rows, report_csv)
  }
  for (i in which(rows$status == "pending")) {
    f <- rows$input[i]
    if (toupper(basename(f)) == "DICOMDIR") {
      rows$status[i] <- "skipped"
      rows$message[i] <- "DICOMDIR retains patient names; delete and regenerate it."
    } else {
      error <- tryCatch({
        actual <- normalizePath(f, winslash = "/", mustWork = TRUE)
        if (!startsWith(actual, paste0(dicom_dir, "/"))) {
          cli::cli_abort("Input symlink resolves outside the DICOM directory.",
                         class = "thoraximagR_error_dicom")
        }
        if (!is.null(output_dir)) {
          dicom_separate_destination(rows$output[i], output_dir, dicom_dir)
        }
        dicom_anonymize_file(f, rows$anon_id[i], rows$output[i], dry_run)
        NULL
      }, error = function(e) conditionMessage(e))
      rows$status[i] <- if (is.null(error)) {
        if (dry_run) "ready" else "completed"
      } else "failed"
      if (!is.null(error)) rows$message[i] <- error
    }
    if (!dry_run) dicom_atomic_csv(rows, report_csv)
  }
  dicom_batch_result(rows, report, dry_run, mapping_csv)
}

dicom_batch_result <- function(rows, report, dry_run, mapping_csv) {
  incomplete <- !rows$status %in% c("completed", "ready")
  code <- if (any(incomplete)) 1L else 0L
  if (code != 0L) {
    cli::cli_warn(c("DICOM anonymisation incomplete: {sum(incomplete)} file{?s} failed or {?was/were} skipped.",
      "i" = "Inspect the per-file receipt; these files were NOT anonymised."),
      class = "thoraximagR_warning_dicom")
  } else if (dry_run) {
    cli::cli_alert_success("Dry run complete: {nrow(rows)} file{?s} validated; no files changed.")
  } else {
    cli::cli_alert_success("DICOM anonymisation complete. Mapping: {.path {mapping_csv}}")
  }
  if (!report) return(code)
  attr(rows, "exit_code") <- code
  rows
}

dicom_atomic_csv <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(".thoraximagr-", tmpdir = dirname(file), fileext = ".csv")
  on.exit(unlink(tmp), add = TRUE)
  file.create(tmp)
  Sys.chmod(tmp, "0600")
  utils::write.csv(x, tmp, row.names = FALSE, na = "")
  if (!file.rename(tmp, file)) {
    cli::cli_abort("Could not atomically replace {.path {file}}.",
                   class = "thoraximagR_error_dicom")
  }
}

dicom_anonymize_file <- function(file, anon_id, output = file, dry_run = FALSE) {
  p <- dicom_parse(file)
  b <- p$bytes
  body <- dicom_rewrite(b, p$meta_end + 1, length(b), p$explicit, anon_id,
                        top = TRUE)
  if (!dry_run) {
    dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
    tmp <- tempfile(".thoraximagr-", tmpdir = dirname(output), fileext = ".dcm")
    on.exit(unlink(tmp), add = TRUE)
    file.create(tmp)
    Sys.chmod(tmp, "0600")
    writeBin(c(b[seq_len(p$meta_end)], body), tmp)
    if (!file.rename(tmp, output)) {
      cli::cli_abort("Could not atomically replace {.path {output}}.",
                     class = "thoraximagR_error_dicom")
    }
  }
  invisible(output)
}

# Rewrite the data set between byte positions `pos` and `end`: drop private
# tags, group lengths and X attributes, empty Z attributes, replace the
# patient ID, and recurse into sequences.
dicom_rewrite <- function(b, pos, end, explicit, anon_id, top = FALSE) {
  markers_done <- !top
  out <- vector("list", 64L)
  k <- 0L
  add <- function(x) {
    k <<- k + 1L
    if (k > length(out)) length(out) <<- 2L * length(out)
    out[[k]] <<- x
  }
  while (pos + 7 <= end) {
    group <- dicom_u16(b, pos)
    if (group == 0xFFFE) {
      cli::cli_abort("Unexpected DICOM item delimiter in a data set.",
                     class = "thoraximagR_error_dicom")
    }
    el <- dicom_element(b, pos, explicit)
    if (el$end > end) {
      cli::cli_abort("DICOM element extends beyond its containing item.",
                     class = "thoraximagR_error_dicom")
    }
    pos <- el$end + 1
    elem <- dicom_u16(b, el$start + 2)
    if (!markers_done && (group > 0x0012L ||
                            (group == 0x0012L && elem >= 0x0062L))) {
      add(dicom_anon_markers(explicit))
      markers_done <- TRUE
    }
    if (group %% 2L == 1L || (elem == 0L && group != 2L)) next
    i <- match(el$tag, dicom_anon_actions$tag)
    action <- if (is.na(i)) "" else dicom_anon_actions$action[i]
    vr <- el$vr
    if (vr %in% c("UN", "") && !is.na(i)) vr <- dicom_anon_actions$vr[i]
    if (action %in% c("X", "M")) next
    if (action %in% c("Z", "ID")) {
      if (vr == "SQ") next
      add(dicom_encode_text(el$tag, vr, if (action == "ID") anon_id else "",
                            explicit))
    } else if (vr == "SQ") {
      add(dicom_rewrite_sequence(b, el, explicit, anon_id))
    } else {
      add(b[el$start:el$end])
    }
  }
  if (pos != end + 1) {
    cli::cli_abort("Truncated DICOM item content.",
                   class = "thoraximagR_error_dicom")
  }
  if (!markers_done) add(dicom_anon_markers(explicit))
  unlist(out[seq_len(k)], use.names = FALSE)
}

# A sequence re-encoded with undefined lengths, each item rewritten.
dicom_rewrite_sequence <- function(b, el, explicit, anon_id) {
  inside_explicit <- el$value_explicit
  output_vr <- if (explicit && el$wire_vr == "UN") "UN" else "SQ"
  ff <- rep(as.raw(255), 4)
  head <- c(b[el$start:(el$start + 3)],
            if (explicit) c(charToRaw(output_vr), raw(2)), ff)
  items <- list()
  q <- el$value_start
  last <- el$end
  closed <- !el$undefined
  while (q <= last) {
    if (q + 7 > last || dicom_u16(b, q) != 0xFFFE) {
      cli::cli_abort("Invalid or truncated DICOM sequence item.",
                     class = "thoraximagR_error_dicom")
    }
    e <- dicom_u16(b, q + 2)
    len <- dicom_u32(b, q + 4)
    if (e == 0xE0DD && el$undefined && len == 0 && q + 7 == last) {
      closed <- TRUE
      q <- q + 8
      break
    }
    if (e != 0xE000) {
      cli::cli_abort("Unexpected tag inside a DICOM sequence.",
                     class = "thoraximagR_error_dicom")
    }
    if (len == dicom_undefined) {
      r <- q + 8
      repeat {
        if (r + 7 > last) {
          cli::cli_abort("DICOM item without delimiter.",
                         class = "thoraximagR_error_dicom")
        }
        if (dicom_u16(b, r) == 0xFFFE) {
          if (dicom_u16(b, r + 2) != 0xE00D || dicom_u32(b, r + 4) != 0) {
            cli::cli_abort("Invalid DICOM item delimiter.",
                           class = "thoraximagR_error_dicom")
          }
          break
        }
        r <- dicom_element(b, r, inside_explicit)$end + 1
      }
      content_end <- r - 1
      next_q <- r + 8
    } else {
      content_end <- q + 8 + len - 1
      next_q <- q + 8 + len
      if (content_end > last) {
        cli::cli_abort("DICOM item extends beyond its containing sequence.",
                       class = "thoraximagR_error_dicom")
      }
    }
    items[[length(items) + 1L]] <- c(
      as.raw(c(0xFE, 0xFF, 0x00, 0xE0)), ff,
      dicom_rewrite(b, q + 8, content_end, inside_explicit, anon_id),
      as.raw(c(0xFE, 0xFF, 0x0D, 0xE0, 0, 0, 0, 0))
    )
    q <- next_q
  }
  if (!closed || q != last + 1) {
    cli::cli_abort("DICOM sequence is not completely delimited.",
                   class = "thoraximagR_error_dicom")
  }
  c(head, unlist(items, use.names = FALSE),
    as.raw(c(0xFE, 0xFF, 0xDD, 0xE0, 0, 0, 0, 0)))
}
