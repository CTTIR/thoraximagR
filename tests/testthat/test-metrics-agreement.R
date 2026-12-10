test_that("segmentation_agreement() gives known values for shifted boxes", {
  a <- array(0L, c(30, 30, 10))
  a[10:19, 10:19, 3:7] <- 1L
  res <- segmentation_agreement(a, a, pixdim = c(1, 1, 1))
  expect_equal(res$dice, 1)
  expect_equal(res$hd95_mm, 0)
  expect_equal(res$nsd, 1)
  b <- array(0L, c(30, 30, 10))
  b[12:21, 10:19, 3:7] <- 1L                     # shifted 2 voxels in x
  r2 <- segmentation_agreement(a, b, pixdim = c(1, 1, 1), tolerance_mm = 1)
  expect_equal(r2$dice, 2 * 8 * 10 * 5 / (2 * 500))
  expect_equal(r2$hd_mm, 2)
  expect_equal(r2$volume_diff_ml, 0)
  expect_lt(r2$nsd, 1)
  # anisotropic voxels: the same shift is 4 mm with 2 mm voxels
  r3 <- segmentation_agreement(a, b, pixdim = c(2, 1, 1))
  expect_equal(r3$hd_mm, 4)
})

test_that("segmentation_agreement() handles empty masks, labels and grids", {
  z <- array(0L, c(5, 5, 5))
  one <- z
  one[2:3, 2:3, 2:3] <- 2L
  expect_equal(segmentation_agreement(z, z, pixdim = c(1, 1, 1))$dice, 1)
  r <- segmentation_agreement(z, one, pixdim = c(1, 1, 1))
  expect_equal(r$dice, 0)
  expect_true(is.na(r$hd95_mm))
  expect_equal(segmentation_agreement(one, one, label = 1L, pixdim = c(1, 1, 1))$dice, 1)
  expect_error(segmentation_agreement(as_thx_image(z), as_thx_image(z, c(1, 1, 2))),
               class = "thoraximagR_error_input")
  expect_error(segmentation_agreement(z, z, tolerance_mm = -1, pixdim = c(1, 1, 1)),
               class = "thoraximagR_error_input")
})
