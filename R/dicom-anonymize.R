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
#' @return Exit code (invisible; 0 on success).
#' @export
#'
#' @details
#' **WARNING:** This modifies DICOM files in-place. Create a backup first.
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
                            python = Sys.getenv("PYTHON_BIN", "python3")) {
  rlang::check_required(dicom_dir)
  rlang::check_required(mapping_csv)
  engine <- rlang::arg_match(engine)

  if (!dir.exists(dicom_dir)) {
    cli::cli_abort("DICOM directory not found: {.path {dicom_dir}}",
                   class = "thoraximagR_error_input")
  }
  if (engine == "r") {
    return(invisible(dicom_anonymize_r(dicom_dir, mapping_csv, prefix)))
  }

  pydicom_check <- check_pydicom(python = python, verbose = FALSE)
  if (!pydicom_check$available) {
    cli::cli_abort(c(
      "pydicom is required for DICOM anonymisation.",
      "i" = "Install with: {.code pip install pydicom}"
    ), class = "thoraximagR_error_tool")
  }

  script <- system.file("python", "anonymize_dicom.py", package = "thoraximagR")
  if (!nzchar(script)) {
    cli::cli_abort(
      "Bundled Python script not found. Is thoraximagR installed correctly?",
      class = "thoraximagR_error_tool"
    )
  }

  mapping_dir <- dirname(mapping_csv)
  if (!dir.exists(mapping_dir)) {
    dir.create(mapping_dir, recursive = TRUE)
  }

  cli::cli_alert_warning(
    "This will modify DICOM files in-place. Ensure you have a backup!"
  )

  exit_code <- system2(
    command = python,
    args = c(
      shQuote(script),
      shQuote(dicom_dir),
      shQuote(mapping_csv),
      shQuote(prefix)
    ),
    stdout = "", stderr = ""
  )

  if (exit_code != 0L) {
    cli::cli_abort("DICOM anonymisation failed with exit code {exit_code}.",
                   class = "thoraximagR_error_tool")
  }

  cli::cli_alert_success(
    "DICOM anonymisation complete. Mapping: {.path {mapping_csv}}"
  )
  invisible(exit_code)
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

dicom_anon_method <- paste("thoraximagR anonymize_dicom(): PS3.15 Basic Profile",
                           "subset; dates, UIDs kept")

# The two de-identification marker elements, in tag order.
dicom_anon_markers <- function(explicit) {
  c(dicom_encode_text("(0012,0062)", "CS", "YES", explicit),
    dicom_encode_text("(0012,0063)", "LO", dicom_anon_method, explicit))
}

# R engine of anonymize_dicom(): same changes as the Python script.
dicom_anonymize_r <- function(dicom_dir, mapping_csv, prefix) {
  dir.create(dirname(mapping_csv), recursive = TRUE, showWarnings = FALSE)
  cli::cli_alert_warning(
    "This will modify DICOM files in-place. Ensure you have a backup!"
  )
  pats <- sort_c(list.dirs(dicom_dir, recursive = FALSE))
  anon <- sprintf("%s%03d", prefix, seq_along(pats))
  failed <- character()
  dicomdirs <- character()
  for (i in seq_along(pats)) {
    cli::cli_inform("Anonymising {basename(pats[i])} -> {anon[i]}")
    for (f in list.files(pats[i], recursive = TRUE, full.names = TRUE)) {
      if (toupper(basename(f)) == "DICOMDIR") {
        dicomdirs <- c(dicomdirs, f)
        next
      }
      ok <- tryCatch({
        dicom_anonymize_file(f, anon[i])
        TRUE
      }, error = function(e) FALSE)
      if (!ok) failed <- c(failed, f)
    }
  }
  if (length(dicomdirs)) {
    cli::cli_warn(c(
      paste("{length(dicomdirs)} DICOMDIR file{?s} left unchanged:",
            "DICOMDIR files hold patient names."),
      "i" = "Delete DICOMDIR files and regenerate them after anonymisation.",
      "x" = "{.path {utils::head(dicomdirs, 5)}}"
    ), class = "thoraximagR_warning_dicom")
  }
  if (length(failed)) {
    cli::cli_warn(c(
      "{length(failed)} file{?s} could not be read and {?was/were} NOT anonymised.",
      "i" = "Not DICOM, or big-endian/deflated: try {.code engine = \"pydicom\"}.",
      "x" = "{.path {utils::head(failed, 5)}}"
    ), class = "thoraximagR_warning_dicom")
  }
  utils::write.csv(data.frame(original_id = basename(pats), anon_id = anon),
                   mapping_csv, row.names = FALSE)
  cli::cli_alert_success(
    "DICOM anonymisation complete. Mapping: {.path {mapping_csv}}"
  )
  0L
}

dicom_anonymize_file <- function(file, anon_id) {
  p <- dicom_parse(file)
  b <- p$bytes
  body <- dicom_rewrite(b, p$meta_end + 1, length(b), p$explicit, anon_id,
                        top = TRUE)
  writeBin(c(b[seq_len(p$meta_end)], body), file)
  invisible(file)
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
    if (group == 0xFFFE) break
    el <- dicom_element(b, pos, explicit)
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
  if (!markers_done) add(dicom_anon_markers(explicit))
  unlist(out[seq_len(k)], use.names = FALSE)
}

# A sequence re-encoded with undefined lengths, each item rewritten.
dicom_rewrite_sequence <- function(b, el, explicit, anon_id) {
  ff <- as.raw(c(0xFF, 0xFF, 0xFF, 0xFF))
  head <- c(b[el$start:(el$start + 3)],
            if (explicit) c(charToRaw("SQ"), as.raw(c(0, 0))), ff)
  items <- list()
  q <- el$value_start
  last <- el$value_start + el$length - 1
  while (q + 7 <= last) {
    g <- dicom_u16(b, q)
    e <- dicom_u16(b, q + 2)
    len <- dicom_u32(b, q + 4)
    if (g != 0xFFFE || e == 0xE0DD) break
    if (len == dicom_undefined) {
      r <- q + 8
      repeat {
        if (r + 7 > last + 8) break
        if (dicom_u16(b, r) == 0xFFFE && dicom_u16(b, r + 2) == 0xE00D) break
        r <- dicom_element(b, r, explicit)$end + 1
      }
      content_end <- r - 1
      next_q <- r + 8
    } else {
      content_end <- q + 8 + len - 1
      next_q <- q + 8 + len
    }
    items[[length(items) + 1L]] <- c(
      as.raw(c(0xFE, 0xFF, 0x00, 0xE0)), ff,
      dicom_rewrite(b, q + 8, content_end, explicit, anon_id),
      as.raw(c(0xFE, 0xFF, 0x0D, 0xE0, 0, 0, 0, 0))
    )
    q <- next_q
  }
  c(head, unlist(items, use.names = FALSE),
    as.raw(c(0xFE, 0xFF, 0xDD, 0xE0, 0, 0, 0, 0)))
}
