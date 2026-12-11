# Modify only synthetic fixture headers for series-inventory tests.
series_fixture <- function(root, name, uid, modality, frames = 1, description = "synthetic") {
  ses <- file.path(root, "P1", "ses-01")
  dir.create(ses, recursive = TRUE, showWarnings = FALSE)
  file <- file.path(ses, name)
  original <- system.file("extdata", "dicom", "THX001", "ses-01", "IM0001.dcm", package = "thoraximagR")
  p <- thoraximagR:::dicom_parse(original)
  replacements <- list("(0008,0060)" = c("CS", modality),
                       "(0008,103E)" = c("LO", description),
                       "(0020,000E)" = c("UI", uid),
                       "(0020,0011)" = c("IS", "1"),
                       "(0028,0008)" = c("IS", as.character(frames)))
  body <- if (p$meta_end) p$bytes[1:132] else raw()
  pending <- setdiff(names(replacements), p$elements$tag)
  for (i in seq_len(nrow(p$elements))) {
    el <- p$elements[i, ]
    if (el$tag == "(7FE0,0010)") {
      for (tag in pending) body <- c(body, thoraximagR:::dicom_encode_text(tag,
        replacements[[tag]][1], replacements[[tag]][2], p$explicit))
    }
    body <- c(body, if (el$tag %in% names(replacements)) {
      v <- replacements[[el$tag]]
      thoraximagR:::dicom_encode_text(el$tag, v[1], v[2], p$explicit)
    } else p$bytes[el$start:el$end])
  }
  writeBin(body, file)
  file
}

test_that("multiple DICOM series require selection and have explicit inventory rows", {
  root <- withr::local_tempdir()
  uid_ct <- "1.2.826.0.1.3680043.10.999.1"
  uid_mr <- "1.2.826.0.1.3680043.10.999.2"
  series_fixture(root, "001.dcm", uid_ct, "CT")
  series_fixture(root, "002.dcm", uid_ct, "CT", description = "other reconstruction")
  series_fixture(root, "003.dcm", uid_mr, "MR", frames = 5)
  csv <- file.path(withr::local_tempdir(), "meta.csv")
  writeLines("unchanged", csv)
  expect_error(extract_dicom_metadata(root, csv), "Multiple DICOM series")
  expect_identical(readLines(csv), "unchanged")
  suppressMessages(extract_dicom_metadata(root, csv, granularity = "series"))
  rows <- utils::read.csv(csv, colClasses = "character")
  expect_equal(rows$series_instance_uid, c(uid_ct, uid_mr))
  expect_equal(rows$modality, c("CT", "MR"))
  expect_equal(rows$n_files, c("2", "1"))
  expect_equal(rows$n_frames, c("2", "5"))
  expect_equal(rows$multiframe, c("FALSE", "TRUE"))
  expect_equal(rows$metadata_scope, rep("top-level-only", 2))
  expect_equal(rows$varying_fields, c("series_description", ""))
  suppressMessages(extract_dicom_metadata(root, csv, series_uid = uid_ct))
  expect_equal(utils::read.csv(csv)$n_files, 2)
  expect_error(extract_dicom_metadata(root, csv, series_uid = "9.9.9"), "not found")
})

test_that("series inventories agree between R and pydicom", {
  py <- Sys.getenv("PYTHON_BIN", "python3")
  skip_if_not(check_pydicom(python = py, verbose = FALSE)$available)
  root <- withr::local_tempdir()
  uid_ct <- "1.2.826.0.1.3680043.10.999.1"
  series_fixture(root, "001.dcm", uid_ct, "CT")
  series_fixture(root, "002.dcm", "1.2.826.0.1.3680043.10.999.2", "MR", frames = 4)
  output <- withr::local_tempdir()
  r <- file.path(output, "r.csv")
  py_csv <- file.path(output, "py.csv")
  suppressMessages(extract_dicom_metadata(root, r, granularity = "series"))
  suppressMessages(extract_dicom_metadata(root, py_csv, engine = "pydicom", python = py,
                                          granularity = "series"))
  expect_identical(utils::read.csv(r, colClasses = "character"),
                   utils::read.csv(py_csv, colClasses = "character"))
  expect_error(extract_dicom_metadata(root, py_csv, engine = "pydicom", python = py), "exit code")
  suppressMessages(extract_dicom_metadata(root, py_csv, engine = "pydicom", python = py,
                                          series_uid = uid_ct))
  expect_equal(utils::read.csv(py_csv)$series_instance_uid, uid_ct)
})

test_that("missing series UIDs are never silently combined", {
  root <- withr::local_tempdir()
  series_fixture(root, "001.dcm", "", "CT")
  series_fixture(root, "002.dcm", "", "CT")
  csv <- file.path(withr::local_tempdir(), "meta.csv")
  expect_error(extract_dicom_metadata(root, csv), "Multiple DICOM series")
  suppressMessages(extract_dicom_metadata(root, csv, granularity = "series"))
  rows <- utils::read.csv(csv, colClasses = "character")
  expect_equal(rows$series_key, c("file:001.dcm", "file:002.dcm"))
  expect_equal(rows$n_files, c("1", "1"))
})

test_that("unreadable candidates and contradictory series metadata preserve previous output", {
  root <- withr::local_tempdir()
  uid <- "1.2.826.0.1.3680043.10.999.1"
  series_fixture(root, "001.dcm", uid, "CT")
  series_fixture(root, "002.dcm", uid, "MR")
  csv <- file.path(withr::local_tempdir(), "meta.csv")
  writeLines("previous inventory", csv)
  expect_error(extract_dicom_metadata(root, csv, granularity = "series"), "Conflicting")
  expect_identical(readLines(csv), "previous inventory")
  writeLines("broken", file.path(root, "P1", "ses-01", "002.dcm"))
  expect_error(extract_dicom_metadata(root, csv), "Cannot inventory")
  expect_identical(readLines(csv), "previous inventory")
})
