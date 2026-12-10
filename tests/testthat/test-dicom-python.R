# Tests that run the bundled Python scripts on the bundled synthetic DICOM
# files. They need Python 3 with 'pydicom' (set PYTHON_BIN to choose the
# interpreter) and are skipped otherwise.

skip_without_pydicom <- function() {
  skip_on_cran()
  skip_if_not(check_pydicom(verbose = FALSE)$available, "pydicom not available")
}

copy_example_dicom <- function(envir = parent.frame()) {
  work <- withr::local_tempdir(.local_envir = envir)
  file.copy(system.file("extdata", "dicom", package = "thoraximagR"), work,
            recursive = TRUE)
  file.path(work, "dicom")
}

test_that("the bundled DICOM fixture has the documented layout", {
  root <- system.file("extdata", "dicom", package = "thoraximagR")
  files <- list.files(root, recursive = TRUE)
  expect_equal(files, c("THX001/ses-01/IM0001.dcm", "THX001/ses-02/IM0001.dcm"))
})

test_that("extract_dicom_metadata takes pat_id from the folder name", {
  skip_without_pydicom()
  root <- system.file("extdata", "dicom", package = "thoraximagR")
  csv <- file.path(withr::local_tempdir(), "meta.csv")
  expect_invisible(suppressMessages(extract_dicom_metadata(root, csv, engine = "pydicom")))
  meta <- utils::read.csv(csv, stringsAsFactors = FALSE)
  expect_equal(meta$pat_id, c("THX001", "THX001"))
  expect_equal(meta$session, c("ses-01", "ses-02"))
  expect_equal(meta$study_date, c("2024-01-20", "2024-03-15"))
  expect_equal(meta$modality, c("MR", "MR"))
  # The PatientID header of the fixture must not leak into the CSV
  expect_false(any(grepl("SYNTH-0001", readLines(csv))))
})

test_that("anonymize_dicom empties identifying tags and writes the mapping", {
  skip_without_pydicom()
  root <- copy_example_dicom()
  mapping <- file.path(withr::local_tempdir(), "secure", "map.csv")
  suppressMessages(anonymize_dicom(root, mapping, prefix = "ANON", engine = "pydicom"))
  map <- utils::read.csv(mapping, stringsAsFactors = FALSE)
  expect_equal(map, data.frame(original_id = "THX001", anon_id = "ANON001"))

  py <- check_pydicom(verbose = FALSE)$path
  dcm <- file.path(root, "THX001", "ses-01", "IM0001.dcm")
  code <- paste(
    "import sys, pydicom",
    "ds = pydicom.dcmread(sys.argv[1])",
    "print(ds.PatientID)",
    "print(repr(str(ds.PatientName)))",
    "print('InstitutionName' in ds)",
    "print(ds.PatientBirthDate == '')",
    sep = "\n"
  )
  out <- system2(py, c("-c", shQuote(code), shQuote(dcm)), stdout = TRUE)
  expect_equal(out, c("ANON001", "''", "False", "True"))
})

test_that("the R and pydicom engines write the same metadata", {
  skip_without_pydicom()
  root <- system.file("extdata", "dicom", package = "thoraximagR")
  dir <- withr::local_tempdir()
  suppressMessages({
    extract_dicom_metadata(root, file.path(dir, "py.csv"), engine = "pydicom")
    extract_dicom_metadata(root, file.path(dir, "r.csv"), engine = "r")
  })
  py <- utils::read.csv(file.path(dir, "py.csv"), colClasses = "character")
  r <- utils::read.csv(file.path(dir, "r.csv"), colClasses = "character")
  expect_equal(r, py)
})

test_that("files anonymised in R read correctly with pydicom", {
  skip_without_pydicom()
  root <- copy_example_dicom()
  mapping <- file.path(withr::local_tempdir(), "map.csv")
  suppressMessages(anonymize_dicom(root, mapping, prefix = "ANON"))
  py <- check_pydicom(verbose = FALSE)$path
  dcm <- file.path(root, "THX001", "ses-01", "IM0001.dcm")
  code <- paste(
    "import sys, pydicom",
    "ds = pydicom.dcmread(sys.argv[1])",
    "print(ds.PatientID)",
    "print(repr(str(ds.PatientName)))",
    "print(ds.pixel_array.shape)",
    sep = "\n"
  )
  out <- system2(py, c("-c", shQuote(code), shQuote(dcm)), stdout = TRUE)
  expect_equal(out, c("ANON001", "''", "(8, 8)"))
})

test_that("the pydicom engine removes the same nested identifiers", {
  py <- Sys.getenv("PYTHON_BIN", "python3")
  skip_if_not(check_pydicom(python = py, verbose = FALSE)$available)
  root <- withr::local_tempdir()
  dir.create(file.path(root, "pat"))
  f <- write_identifying_dicom(file.path(root, "pat", "im.dcm"))
  # pydicom needs a file meta header: prepend one
  meta <- thoraximagR:::dicom_encode_text("(0002,0010)", "UI", "1.2.840.10008.1.2.1", TRUE)
  len <- c(as.raw(c(2, 0, 0, 0)), charToRaw("UL"), as.raw(c(4, 0)),
           writeBin(length(meta), raw(), size = 4))
  body <- readBin(f, "raw", file.size(f))
  writeBin(c(raw(128), charToRaw("DICM"), len, meta, body), f)
  suppressMessages(anonymize_dicom(root, file.path(withr::local_tempdir(), "m.csv"),
                                   engine = "pydicom", python = py))
  b <- readBin(f, "raw", file.size(f))
  for (s in c("DOE^JOHN", "HOSP12345", "OTHERID999", "NESTEDID777",
              "PRIVSECRET", "TOPPRIVATE", "DR^REQUESTING", "ADMIT555",
              "ACC998877", "NESTED^NAME")) {
    expect_length(grepRaw(s, b, fixed = TRUE), 0L)
  }
})
