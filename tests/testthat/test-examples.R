test_that("example phantoms and truth tables are found", {
  for (nm in c("chest_trauma", "chest_normal")) {
    for (w in c("image", "mask", "lungs")) {
      expect_true(file.exists(thx_example(nm, w)))
    }
  }
  expect_s3_class(thx_example_truth("scores"), "tbl_df")
  expect_error(thx_example("abdomen"), class = "rlang_error")
})

test_that("the anatomy example holds every structure of its scheme", {
  img <- read_image(thx_example("thorax_anatomy"))
  labs <- thx_labels("anatomy")
  expect_setequal(setdiff(unique(as.vector(img$data)), 0), labs$label)
  expect_equal(img$pixdim, c(3, 3, 3), tolerance = 1e-6)
  ref <- readr::read_csv(system.file("extdata", "anatomy", "anatomy_volumes.csv",
                                     package = "thoraximagR"), show_col_types = FALSE)
  vol <- lesion_volumes(img, labels = labs[, c("label", "name")])
  expect_equal(round(vol$volume_ml, 3), ref$volume_ml)
  lungs <- sum(vol$volume_ml[vol$label %in% 1:5])
  expect_gt(lungs, 3000)
  expect_lt(lungs, 7000)
  # RAS: right upper lobe on the patient's right of the left upper lobe
  ras <- function(l) {
    ix <- which(img$data == l, arr.ind = TRUE)
    colMeans(cbind(ix - 1, 1) %*% t(img$affine))[1:3]
  }
  expect_gt(ras(1)[1], ras(4)[1])
  expect_gt(ras(9)[2], ras(14)[2])
  expect_gt(ras(21)[3], ras(32)[3])
  expect_error(thx_example("thorax_anatomy", "mask"), class = "thoraximagR_error_input")
  expect_equal(nrow(labs), 38L)
  expect_false(anyDuplicated(labs$label) > 0)
})
