# Synthetic identifiers and pixel bytes only.
write_sequence_case <- function(path, mode, malformed = FALSE) {
  explicit <- mode != "implicit-defined"
  nested_explicit <- mode == "explicit-defined"
  el <- thoraximagR:::dicom_encode_text
  le <- thoraximagR:::dicom_le
  nested <- c(el("(0010,0010)", "PN", "SYNTHETIC^NESTED", nested_explicit),
              el("(0011,1001)", "LO", "SYNTHETIC_PRIVATE", nested_explicit))
  item <- c(as.raw(c(0xFE, 0xFF, 0, 0xE0)),
            le(length(nested) + if (malformed) 500 else 0, 4), nested)
  tag <- as.raw(c(8, 0, 0x10, 0x11))
  sq <- if (mode == "explicit-UN-undefined") {
    c(tag, charToRaw("UN"), raw(2), rep(as.raw(255), 4), item,
      as.raw(c(0xFE, 0xFF, 0xDD, 0xE0, 0, 0, 0, 0)))
  } else {
    c(tag, if (explicit) c(charToRaw(if (mode == "explicit-UN-defined") "UN" else "SQ"), raw(2)), le(length(item), 4), item)
  }
  pixels <- as.raw(c(0, 1, 0, 254, 15, 128, 40, 255))
  pixel <- c(as.raw(c(0xE0, 0x7F, 0x10, 0)),
             if (explicit) c(charToRaw("OW"), raw(2)), le(length(pixels), 4), pixels)
  bytes <- c(el("(0008,0060)", "CS", "CT", explicit), sq,
             el("(0010,0020)", "LO", "SYNTHETIC_TOP", explicit), pixel)
  writeBin(bytes, path)
  pixels
}

test_that("defined and unknown-VR sequences are cleaned without changing pixels", {
  for (mode in c("explicit-defined", "implicit-defined", "explicit-UN-undefined", "explicit-UN-defined")) {
    root <- withr::local_tempdir()
    dir.create(file.path(root, "p1"))
    f <- file.path(root, "p1", "im.dcm")
    pixels <- write_sequence_case(f, mode)
    code <- suppressMessages(anonymize_dicom(root,
                              file.path(withr::local_tempdir(), "map.csv")))
    expect_identical(code, 0L)
    b <- readBin(f, "raw", file.size(f))
    expect_length(grepRaw("SYNTHETIC^NESTED", b, fixed = TRUE), 0L)
    expect_length(grepRaw("SYNTHETIC_PRIVATE", b, fixed = TRUE), 0L)
    parsed <- thoraximagR:::dicom_parse(f)
    pix <- parsed$elements[parsed$elements$tag == "(7FE0,0010)", ]
    expect_identical(b[pix$value_start:pix$end], pixels)
    expect_equal(dicom_value(read_dicom_header(f), "PatientIdentityRemoved"), "YES")
  }
})

test_that("malformed nested lengths leave the original intact and mark the batch incomplete", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "p1"))
  f <- file.path(root, "p1", "im.dcm")
  write_sequence_case(f, "explicit-defined", malformed = TRUE)
  before <- readBin(f, "raw", file.size(f))
  mapping <- file.path(withr::local_tempdir(), "map.csv")
  result <- suppressWarnings(suppressMessages(anonymize_dicom(root, mapping)))
  expect_identical(result, 1L)
  expect_identical(readBin(f, "raw", file.size(f)), before)
  receipt <- utils::read.csv(paste0(mapping, ".files.csv"))
  expect_identical(receipt$status, "failed")
  expect_true(nzchar(receipt$message))
})

test_that("dry runs and separate output leave original files unchanged", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "p1"))
  f <- file.path(root, "p1", "im.dcm")
  write_sequence_case(f, "implicit-defined")
  before <- readBin(f, "raw", file.size(f))
  mapping <- file.path(withr::local_tempdir(), "map.csv")
  out <- file.path(withr::local_tempdir(), "out")
  dry <- suppressMessages(anonymize_dicom(root, mapping, output_dir = out,
                                          dry_run = TRUE, report = TRUE))
  expect_equal(dry$status, "ready")
  expect_false(file.exists(mapping))
  expect_false(dir.exists(out))
  expect_identical(readBin(f, "raw", file.size(f)), before)
  res <- suppressMessages(anonymize_dicom(root, mapping, output_dir = out,
                                          report = TRUE))
  expect_equal(res$status, "completed")
  expect_true(file.exists(file.path(out, "p1", "im.dcm")))
  expect_identical(readBin(f, "raw", file.size(f)), before)
  expect_equal(dicom_value(read_dicom_header(file.path(out, "p1", "im.dcm")),
                           "PatientID"), "THX001")
  expect_error(anonymize_dicom(root, mapping, output_dir = out),
               class = "thoraximagR_error_input")
})

test_that("pydicom cleans each standard sequence encoding and preserves pixel bytes", {
  py <- Sys.getenv("PYTHON_BIN", "python3")
  skip_if_not(check_pydicom(python = py, verbose = FALSE)$available)
  for (mode in c("explicit-defined", "implicit-defined", "explicit-UN-undefined",
                 "explicit-UN-defined")) {
    root <- withr::local_tempdir()
    dir.create(file.path(root, "p1"))
    f <- file.path(root, "p1", "im.dcm")
    pixels <- write_sequence_case(f, mode)
    ts <- if (mode == "implicit-defined") "1.2.840.10008.1.2" else "1.2.840.10008.1.2.1"
    meta <- thoraximagR:::dicom_encode_text("(0002,0010)", "UI", ts, TRUE)
    bytes <- readBin(f, "raw", file.size(f))
    writeBin(c(raw(128), charToRaw("DICM"), meta, bytes), f)
    result <- suppressMessages(anonymize_dicom(root,
      file.path(withr::local_tempdir(), "map.csv"), engine = "pydicom", python = py))
    expect_identical(result, 0L)
    b <- readBin(f, "raw", file.size(f))
    expect_length(grepRaw("SYNTHETIC^NESTED", b, fixed = TRUE), 0L)
    expect_length(grepRaw("SYNTHETIC_PRIVATE", b, fixed = TRUE), 0L)
    parsed <- thoraximagR:::dicom_parse(f)
    pix <- parsed$elements[parsed$elements$tag == "(7FE0,0010)", ]
    expect_identical(b[pix$value_start:pix$end], pixels)
  }
})

test_that("failed writes never truncate original DICOM data", {
  root <- withr::local_tempdir()
  file <- file.path(root, "im.dcm")
  write_sequence_case(file, "implicit-defined")
  before <- readBin(file, "raw", file.size(file))
  local_mocked_bindings(file.rename = function(...) FALSE, .package = "base")
  expect_error(thoraximagR:::dicom_anonymize_file(file, "THX001"), "atomically")
  expect_identical(readBin(file, "raw", file.size(file)), before)
})

test_that("pydicom rejects malformed defined item lengths before rewriting", {
  py <- Sys.getenv("PYTHON_BIN", "python3")
  skip_if_not(check_pydicom(python = py, verbose = FALSE)$available)
  root <- withr::local_tempdir()
  dir.create(file.path(root, "p1"))
  f <- file.path(root, "p1", "im.dcm")
  write_sequence_case(f, "explicit-defined", malformed = TRUE)
  meta <- thoraximagR:::dicom_encode_text("(0002,0010)", "UI", "1.2.840.10008.1.2.1", TRUE)
  writeBin(c(raw(128), charToRaw("DICM"), meta, readBin(f, "raw", file.size(f))), f)
  before <- readBin(f, "raw", file.size(f))
  report <- suppressWarnings(suppressMessages(anonymize_dicom(root,
    file.path(withr::local_tempdir(), "map.csv"), engine = "pydicom", python = py,
    report = TRUE)))
  expect_equal(report$status, "failed")
  expect_identical(attr(report, "exit_code"), 1L)
  expect_identical(readBin(f, "raw", file.size(f)), before)
})

test_that("separate output rejects child symlinks into the source tree", {
  skip_on_os("windows")
  for (engine in c("r", "pydicom")) {
    if (engine == "pydicom" && !check_pydicom(verbose=FALSE)$available) next
    root <- withr::local_tempdir(); output <- withr::local_tempdir()
    dir.create(file.path(root, "p1"))
    input <- file.path(root, "p1", "im.dcm")
    write_sequence_case(input, "explicit-defined")
    before <- tools::md5sum(input)
    expect_true(file.symlink(file.path(root, "p1"), file.path(output, "p1")))
    mapping <- file.path(withr::local_tempdir(), "map.csv")
    expect_error(anonymize_dicom(root, mapping, engine=engine,
                                 output_dir=output, overwrite=TRUE))
    expect_identical(tools::md5sum(input), before)
    expect_false(file.exists(mapping))
  }
})
