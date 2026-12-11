test_that("clean_lesion_mask() removes small parts by label", {
  m <- array(0L, c(30, 30, 10))
  m[5:15, 5:15, 3:6] <- 3L
  m[25, 25, 8] <- 3L
  m[20:21, 2:3, 2] <- 5L
  out <- clean_lesion_mask(m, min_ml = c(contusion = 0.05), pixdim = c(1, 1, 1))
  expect_s3_class(out, "thx_image")
  expect_equal(out$data[25, 25, 8], 0)
  expect_equal(sum(out$data == 3), 11 * 11 * 4)
  expect_equal(sum(out$data == 5), 4)               # rib fracture not named: kept
  rem <- attr(out, "removed")
  expect_equal(rem$components_removed[rem$label == 3], 1L)
  all <- clean_lesion_mask(m, min_ml = 0.005, pixdim = c(1, 1, 1))
  expect_equal(sum(all$data == 5), 0)
  expect_equal(sum(clean_lesion_mask(m, min_ml = c("3" = 1), pixdim = c(1, 1, 1))$data == 3), 0)
})

test_that("clean_lesion_mask() clips to the region mask and checks input", {
  m <- array(0L, c(10, 10, 4))
  m[2:5, 2:5, 2] <- 1L
  bm <- array(1L, c(10, 10, 4))
  bm[1:3, , ] <- 0L
  out <- clean_lesion_mask(m, min_ml = 0, region_mask = bm, pixdim = c(1, 1, 1))
  expect_equal(sum(out$data), 8)
  expect_error(clean_lesion_mask(m, min_ml = -1, pixdim = c(1, 1, 1)),
               class = "thoraximagR_error_input")
  expect_error(clean_lesion_mask(m, region_mask = array(1L, c(2, 2, 2)), pixdim = c(1, 1, 1)),
               class = "thoraximagR_error_input")
})
