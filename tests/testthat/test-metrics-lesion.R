test_that("lesion_volumes() uses the voxel volume and counts components", {
  mask <- array(0L, c(30, 30, 20))
  mask[1:10, 1:10, 1:10] <- 1L
  mask[20:24, 20:24, 1:2] <- 3L
  mask[20:24, 20:24, 6:7] <- 3L
  res <- lesion_volumes(mask, pixdim = c(1, 1, 2))
  expect_equal(nrow(res), 7L)
  ptx <- res[res$name == "PTX", ]
  expect_equal(ptx$volume_ml, 2)
  expect_equal(ptx$n_components, 1L)
  cont <- res[res$name == "contusion", ]
  expect_equal(cont$n_components, 2L)
  expect_equal(cont$volume_ml, 100 * 2 / 1000)
  expect_equal(cont$largest_ml, 50 * 2 / 1000)
})

test_that("absent classes have volume 0 and 0 components", {
  res <- lesion_volumes(array(0L, c(5, 5, 5)), pixdim = c(1, 1, 1))
  expect_true(all(res$volume_ml == 0))
  expect_true(all(res$n_components == 0L))
  expect_true(all(res$largest_ml == 0))
})

test_that("an oblique affine gives the same voxel volume", {
  rot <- matrix(c(cos(0.3), sin(0.3), 0, -sin(0.3), cos(0.3), 0, 0, 0, 1), 3)
  aff <- diag(4)
  aff[1:3, 1:3] <- rot %*% diag(c(0.5, 0.5, 5))
  img <- as_thx_image(array(1L, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5),
                      affine = aff)
  res <- lesion_volumes(img, labels = thx_labels())
  expect_equal(res$volume_ml[1], 400 * 1.25 / 1000)
})

test_that("unknown mask values are reported", {
  mask <- array(0L, c(5, 5, 5))
  mask[1, 1, 1] <- 9L
  expect_message(res <- lesion_volumes(mask, pixdim = c(1, 1, 1)),
                 class = "thoraximagR_message_labels")
  expect_true(is.na(res$name[res$label == 9L]))
})

test_that("min_voxels drops small components from the count only", {
  mask <- array(0L, c(10, 10, 10))
  mask[1:3, 1:3, 1:3] <- 1L
  mask[8, 8, 8] <- 1L
  res <- lesion_volumes(mask, pixdim = c(1, 1, 1), min_voxels = 2)
  expect_equal(res$n_components[1], 1L)
  expect_equal(res$n_voxels[1], 28L)
})

test_that("label_components() respects connectivity", {
  x <- array(FALSE, c(3, 3, 1))
  x[1, 1, 1] <- TRUE
  x[2, 2, 1] <- TRUE
  expect_equal(max(label_components(x, 26)), 1L)
  expect_equal(max(label_components(x, 6)), 2L)
  expect_equal(max(label_components(x, 18)), 1L)
  expect_equal(max(label_components(array(FALSE, c(2, 2, 2)))), 0L)
  expect_error(label_components(x, 8), class = "thoraximagR_error_input")
})

test_that("label_components() joins a U shape into one component", {
  x <- array(FALSE, c(10, 10, 1))
  x[1:10, 1, 1] <- TRUE
  x[1:10, 10, 1] <- TRUE
  x[10, 1:10, 1] <- TRUE
  expect_equal(max(label_components(x, 6)), 1L)
})

test_that("lesion_volumes() refuses non-integer mask values", {
  m <- array(0, c(10, 10, 3))
  m[1:2, 1:2, 1] <- 2.5
  expect_error(lesion_volumes(m, pixdim = c(1, 1, 1)), class = "thoraximagR_error_input")
})
