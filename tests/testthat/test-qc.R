# Tests for QC functions

test_that("create_qc_log returns empty tibble with correct columns", {
  qc <- create_qc_log()
  expect_equal(nrow(qc), 0)
  expect_true(all(c("pat_id", "session", "rater", "date", "seg_type",
                    "quality", "notes") %in% names(qc)))
})

test_that("update_qc_log appends entries", {
  qc <- create_qc_log()
  entry <- tibble::tibble(
    pat_id = "THX001", session = "ses-01", rater = "RH",
    date = Sys.Date(), seg_type = "manual", quality = "good", notes = ""
  )
  updated <- update_qc_log(qc, entry)
  expect_equal(nrow(updated), 1)
  expect_equal(updated$pat_id, "THX001")
})

test_that("validate_qc_log detects missing columns", {
  bad_df <- data.frame(pat_id = "A")
  expect_error(validate_qc_log(bad_df), "missing columns")
})

test_that("validate_qc_log warns on invalid quality values", {
  qc <- data.frame(
    pat_id = "A", session = "s1",
    seg_type = "manual", quality = "excellent"
  )
  expect_warning(validate_qc_log(qc), "Invalid quality")
})

test_that("create_qc_log reads an existing CSV when a path is given", {
  dir <- withr::local_tempdir()
  csv <- file.path(dir, "qc.csv")
  readr::write_csv(tibble::tibble(
    pat_id = "A", session = "s1", rater = "RH", date = as.Date("2024-01-01"),
    seg_type = "manual", quality = "good", notes = ""
  ), csv)
  qc <- create_qc_log(csv)
  expect_equal(nrow(qc), 1)
  expect_equal(qc$pat_id, "A")
})

test_that("create_qc_log returns an empty log for a non-existent path", {
  qc <- create_qc_log(file.path(tempdir(), "no-such-qc-xyz.csv"))
  expect_equal(nrow(qc), 0)
})

test_that("update_qc_log writes to output_csv when supplied", {
  dir <- withr::local_tempdir()
  out <- file.path(dir, "qc_out.csv")
  entry <- tibble::tibble(
    pat_id = "A", session = "s1", rater = "RH", date = as.Date("2024-01-01"),
    seg_type = "manual", quality = "good", notes = ""
  )
  updated <- update_qc_log(create_qc_log(), entry, output_csv = out)
  expect_true(file.exists(out))
  expect_equal(nrow(updated), 1)
})

test_that("validate_qc_log reads from a CSV path", {
  dir <- withr::local_tempdir()
  csv <- file.path(dir, "qc.csv")
  readr::write_csv(tibble::tibble(
    pat_id = "A", session = "s1", seg_type = "manual", quality = "good"
  ), csv)
  expect_invisible(validate_qc_log(csv))
})

test_that("validate_qc_log passes silently-ish on valid data", {
  ok <- data.frame(pat_id = "A", session = "s1", seg_type = "manual",
                   quality = "acceptable")
  expect_message(validate_qc_log(ok), "validation passed")
})
