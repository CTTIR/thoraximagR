test_that("totalseg_chest() asks only for the chosen thoracic structures", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  out <- totalseg_chest(ct, structures = c("lungs", "sternum"), verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(rec$calls[[1]]$cmd, "TotalSegmentator")
  expect_true(all(c("lung_middle_lobe_right", "sternum") %in% args))
  expect_false(any(grepl("^rib_", args)))
  expect_false("--fast" %in% args)
  expect_length(attr(out, "files"), 7L)
  expect_true(all(file.exists(attr(out, "files"))))
  # a second call reuses the verified output
  out2 <- totalseg_chest(ct, structures = c("lungs", "sternum"), verbose = FALSE)
  expect_length(rec$calls, 1L)
  expect_equal(out2, out)
  expect_error(totalseg_chest(ct, structures = "brain"), class = "rlang_error")
})

test_that("all rib masks are requested with the fast model", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  totalseg_chest(ct, structures = "ribs", fast = TRUE, verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(sum(grepl("^rib_(left|right)_([1-9]|1[0-2])$", args)), 24L)
  expect_true("--fast" %in% args)
})

test_that("totalseg_effusion() runs the effusion task", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  out <- totalseg_effusion(ct, verbose = FALSE)
  expect_equal(arg_value(rec$calls[[1]]$args, "-ta"), "pleural_pericard_effusion")
  expect_equal(basename(attr(out, "files")),
               c("pleural_effusion.nii.gz", "pericardial_effusion.nii.gz"))
})

test_that("lungmask_segment() passes the model and returns the map", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  out <- lungmask_segment(ct, model = "LTRCLobes", verbose = FALSE)
  expect_equal(arg_value(rec$calls[[1]]$args, "--modelname"), "LTRCLobes")
  expect_equal(basename(out), "ct_lungmask.nii.gz")
  expect_error(lungmask_segment(ct, model = "U-net"), class = "rlang_error")
})

test_that("failed or incomplete tool runs give NA", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  local_fake_tools(exit_code = 1L)
  expect_true(is.na(lungmask_segment(ct, verbose = FALSE)))
  local_fake_tools(write = FALSE)
  expect_warning(out <- totalseg_effusion(ct, verbose = FALSE),
                 class = "thoraximagR_warning_tool")
  expect_true(is.na(out))
  expect_error(totalseg_chest(file.path(dir, "missing.nii.gz")),
               class = "thoraximagR_error_input")
})

test_that("lung_label_map() combines lobes into the lung and lobe schemes", {
  dir <- withr::local_tempdir()
  lobes <- c("lung_upper_lobe_right", "lung_middle_lobe_right",
             "lung_lower_lobe_right", "lung_upper_lobe_left",
             "lung_lower_lobe_left")
  for (i in seq_along(lobes)) {
    a <- array(0L, c(6, 1, 1))
    a[i] <- 1L
    write_image(as_thx_image(a), file.path(dir, paste0(lobes[i], ".nii.gz")))
  }
  expect_equal(as.vector(lung_label_map(dir)$data), c(1, 1, 1, 2, 2, 0))
  expect_equal(as.vector(lung_label_map(dir, "lobes")$data), c(1:5, 0))
  f <- file.path(dir, "lungs.nii.gz")
  lung_label_map(dir, output = f)
  expect_true(file.exists(f))
  file.remove(file.path(dir, "lung_lower_lobe_left.nii.gz"))
  expect_error(lung_label_map(dir), "lower_lobe_left", class = "thoraximagR_error_input")
})
