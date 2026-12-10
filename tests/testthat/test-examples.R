test_that("example phantoms and truth tables are found", {
  for (nm in c("chest_trauma", "chest_normal")) {
    for (w in c("image", "mask", "lungs")) {
      expect_true(file.exists(thx_example(nm, w)))
    }
  }
  expect_s3_class(thx_example_truth("scores"), "tbl_df")
  expect_error(thx_example("head"), class = "rlang_error")
})
