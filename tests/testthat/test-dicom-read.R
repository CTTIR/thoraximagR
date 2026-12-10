# The R DICOM engine: header reader, metadata and anonymisation without
# Python. Cross-checked against pydicom 3.0 on its test files during
# development (same values for all little-endian files).

example_dcm <- function() {
  system.file("extdata", "dicom", "THX001", "ses-01", "IM0001.dcm",
              package = "thoraximagR")
}

# A small DICOM file without preamble, written element by element.
write_test_dicom <- function(path, explicit = TRUE, private = TRUE,
                             sequence = TRUE) {
  el <- function(tag, vr, value) {
    thoraximagR:::dicom_encode_text(tag, vr, value, explicit)
  }
  seq_el <- if (sequence) {
    item <- c(el("(0008,0100)", "SH", "CODE"))
    head <- c(as.raw(c(0x08, 0x00, 0x15, 0x11)),
              if (explicit) c(charToRaw("SQ"), as.raw(c(0, 0))),
              as.raw(c(0xFF, 0xFF, 0xFF, 0xFF)))
    c(head, as.raw(c(0xFE, 0xFF, 0x00, 0xE0, 0xFF, 0xFF, 0xFF, 0xFF)), item,
      as.raw(c(0xFE, 0xFF, 0x0D, 0xE0, 0, 0, 0, 0)),
      as.raw(c(0xFE, 0xFF, 0xDD, 0xE0, 0, 0, 0, 0)))
  }
  bytes <- c(
    el("(0008,0020)", "DA", "20250101"),
    el("(0008,0060)", "CS", "CT"),
    el("(0008,0080)", "LO", "Some Hospital"),
    seq_el,
    if (private) el("(0009,0010)", "LO", "VENDOR"),
    el("(0010,0010)", "PN", "DOE^JANE"),
    el("(0010,0020)", "LO", "H123456"),
    el("(0010,0040)", "CS", "F")
  )
  writeBin(bytes, path)
  path
}

test_that("read_dicom_header() reads the bundled file", {
  hdr <- read_dicom_header(example_dcm())
  expect_s3_class(hdr, "tbl_df")
  expect_named(hdr, c("tag", "keyword", "vr", "length", "value"))
  expect_equal(dicom_value(hdr, "StudyDate"), "20240120")
  expect_equal(dicom_value(hdr, "Modality"), "MR")
  expect_equal(dicom_value(hdr, "Rows"), "8")
  expect_equal(dicom_value(hdr, "PixelSpacing"), "1.0\\1.0")
  expect_equal(dicom_value(hdr, "TransferSyntaxUID"), "1.2.840.10008.1.2.1")
  expect_true(is.na(dicom_value(hdr, "KVP")))
  expect_false("(7FE0,0010)" %in% hdr$tag)
  expect_true("(7FE0,0010)" %in% read_dicom_header(example_dcm(), TRUE)$tag)
})

test_that("explicit and implicit VR, sequences and private tags parse", {
  for (explicit in c(TRUE, FALSE)) {
    f <- write_test_dicom(withr::local_tempfile(fileext = ".dcm"), explicit)
    hdr <- read_dicom_header(f)
    expect_equal(hdr$tag, c("(0008,0020)", "(0008,0060)", "(0008,0080)",
                            "(0008,1115)", "(0009,0010)", "(0010,0010)",
                            "(0010,0020)", "(0010,0040)"))
    expect_equal(dicom_value(hdr, "PatientID"), "H123456")
    expect_equal(hdr$vr[hdr$tag == "(0008,1115)"], "SQ")
    expect_equal(hdr$value[hdr$tag == "(0009,0010)"], "VENDOR")
  }
})

test_that("non-DICOM and unsupported files give clear errors", {
  f <- withr::local_tempfile()
  writeBin(charToRaw("hello"), f)
  expect_error(read_dicom_header(f), class = "thoraximagR_error_dicom")
  expect_error(read_dicom_header(file.path(tempdir(), "nope.dcm")),
               class = "thoraximagR_error_input")
  big <- withr::local_tempfile()
  b <- readBin(example_dcm(), "raw", file.size(example_dcm()))
  i <- grepRaw("1.2.840.10008.1.2.1", b, fixed = TRUE)
  b[i + 18] <- charToRaw("2")
  writeBin(b, big)
  expect_error(read_dicom_header(big), class = "thoraximagR_error_dicom")
})

test_that("extract_dicom_metadata() works in R without Python", {
  root <- system.file("extdata", "dicom", package = "thoraximagR")
  csv <- file.path(withr::local_tempdir(), "meta.csv")
  expect_invisible(suppressMessages(extract_dicom_metadata(root, csv)))
  meta <- utils::read.csv(csv, stringsAsFactors = FALSE)
  expect_equal(meta$pat_id, c("THX001", "THX001"))
  expect_equal(meta$session, c("ses-01", "ses-02"))
  expect_equal(meta$study_date, c("2024-01-20", "2024-03-15"))
  expect_equal(meta$study_time[1], "12:00:00")
  expect_equal(meta$modality, c("MR", "MR"))
  expect_equal(meta$pixel_spacing[1], "1.0x1.0")
  expect_equal(names(meta)[1:4], c("pat_id", "session", "dcm_path",
                                   "study_date"))
  expect_false(any(grepl("SYNTH-0001", readLines(csv))))
})

test_that("anonymize_dicom() works in R without Python", {
  for (explicit in c(TRUE, FALSE)) {
    root <- withr::local_tempdir()
    dir.create(file.path(root, "H123456", "ses-01"), recursive = TRUE)
    f <- write_test_dicom(file.path(root, "H123456", "ses-01", "IM1.dcm"),
                          explicit)
    file.copy(example_dcm(), file.path(root, "H123456", "ses-01", "IM2.dcm"))
    mapping <- file.path(withr::local_tempdir(), "secure", "map.csv")
    expect_invisible(suppressMessages(
      anonymize_dicom(root, mapping, prefix = "ANON")))
    expect_equal(utils::read.csv(mapping),
                 data.frame(original_id = "H123456", anon_id = "ANON001"))
    hdr <- read_dicom_header(f)
    expect_equal(dicom_value(hdr, "PatientID"), "ANON001")
    expect_equal(dicom_value(hdr, "PatientName"), "")
    expect_true(is.na(dicom_value(hdr, "InstitutionName")))
    expect_equal(dicom_value(hdr, "PatientSex"), "F")
    expect_equal(dicom_value(hdr, "StudyDate"), "20250101")
    expect_false("(0009,0010)" %in% hdr$tag)
    expect_true("(0008,1115)" %in% hdr$tag)
    h2 <- read_dicom_header(file.path(root, "H123456", "ses-01", "IM2.dcm"),
                            pixels = TRUE)
    orig <- read_dicom_header(example_dcm(), pixels = TRUE)
    expect_equal(dicom_value(h2, "PatientBirthDate"), "")
    keep <- !orig$keyword %in% c("PatientID", thoraximagR:::dicom_anon_remove)
    expect_equal(h2$value[match(orig$tag[keep], h2$tag)], orig$value[keep])
  }
})

test_that("anonymize_dicom() warns about files it could not read", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "P1"))
  writeBin(charToRaw("not dicom"), file.path(root, "P1", "notes.txt"))
  expect_warning(
    suppressMessages(anonymize_dicom(root, file.path(root, "m.csv"))),
    class = "thoraximagR_warning_dicom"
  )
})

test_that("the R anonymiser removes identifiers at every depth", {
  for (explicit in c(TRUE, FALSE)) {
    root <- withr::local_tempdir()
    dir.create(file.path(root, "pat"))
    f <- write_identifying_dicom(file.path(root, "pat", "im.dcm"), explicit)
    suppressMessages(anonymize_dicom(root, file.path(withr::local_tempdir(),
                                                     "map.csv")))
    b <- readBin(f, "raw", file.size(f))
    for (s in c("DOE^JOHN", "HOSP12345", "OTHERID999", "NESTEDID777",
                "PRIVSECRET", "TOPPRIVATE", "DR^REQUESTING", "ADMIT555",
                "NESTED^NAME", "ACC998877")) {
      expect_length(grepRaw(s, b, fixed = TRUE), 0L)
    }
    hdr <- read_dicom_header(f)
    expect_equal(dicom_value(hdr, "PatientID"), "THX001")
    expect_equal(dicom_value(hdr, "PatientSex"), "M")
    expect_equal(dicom_value(hdr, "StudyDate"), "20250101")
    expect_true("(0008,1110)" %in% hdr$tag)       # kept sequence
    expect_length(grepRaw("1.2.3", b, fixed = TRUE), 1L)  # its UID survives
    expect_false("(0010,0000)" %in% hdr$tag)      # group length dropped
    expect_false(any(c("(0010,1002)", "(0032,1032)", "(0038,0010)") %in% hdr$tag))
  }
})

test_that("DICOMDIR files are reported, not rewritten", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "pat"))
  f <- write_test_dicom(file.path(root, "pat", "DICOMDIR"))
  before <- readBin(f, "raw", file.size(f))
  expect_warning(
    suppressMessages(anonymize_dicom(root, file.path(withr::local_tempdir(), "m.csv"))),
    class = "thoraximagR_warning_dicom"
  )
  expect_identical(readBin(f, "raw", file.size(f)), before)
})

test_that("anonymised files carry the de-identification markers", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "pat"))
  f <- write_identifying_dicom(file.path(root, "pat", "im.dcm"))
  suppressMessages(anonymize_dicom(root, file.path(withr::local_tempdir(), "m.csv")))
  hdr <- read_dicom_header(f)
  expect_equal(dicom_value(hdr, "PatientIdentityRemoved"), "YES")
  expect_match(dicom_value(hdr, "DeidentificationMethod"), "thoraximagR")
  expect_true(all(diff(strtoi(gsub("[(),]", "", hdr$tag), 16L)) > 0))  # tag order
})
