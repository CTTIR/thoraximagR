test_that("write_image() and read_image() round-trip data and voxel size", {
  arr <- array(seq_len(500), c(10, 10, 5))
  img <- as_thx_image(arr, pixdim = c(0.5, 0.5, 5))
  f <- withr::local_tempfile(fileext = ".nii.gz")
  write_image(img, f)
  back <- read_image(f)
  expect_s3_class(back, "thx_image")
  expect_equal(back$pixdim, c(0.5, 0.5, 5))
  expect_equal(as.vector(back$data), as.vector(arr))
  expect_equal(dim(back$data), c(10L, 10L, 5L))
  expect_equal(back$affine, img$affine, ignore_attr = TRUE)
})

test_that("voxel_to_world() uses 1-based indices and the affine", {
  aff <- diag(c(0.5, 0.5, 5, 1))
  aff[1:3, 4] <- c(-10, 20, 30)
  img <- as_thx_image(array(0, c(4, 4, 4)), pixdim = c(0.5, 0.5, 5),
                      affine = aff)
  expect_equal(unname(voxel_to_world(img, c(1, 1, 1))[1, ]), c(-10, 20, 30))
  expect_equal(unname(voxel_to_world(img, c(3, 1, 2))[1, ]), c(-9, 20, 35))
  w <- voxel_to_world(img, rbind(c(2, 3, 4), c(1, 1, 1)))
  expect_equal(world_to_voxel(img, w), cbind(i = c(2, 1), j = c(3, 1),
                                             k = c(4, 1)))
})

test_that("as_thx_image() checks its inputs", {
  expect_error(as_thx_image(1:3), class = "thoraximagR_error_input")
  expect_error(as_thx_image(array(0, c(2, 2, 2)), pixdim = c(1, 1)),
               class = "thoraximagR_error_input")
  expect_error(as_thx_image(array(0, c(2, 2, 2)), affine = matrix(0, 4, 4)),
               class = "thoraximagR_error_input")
  expect_equal(dim(as_thx_image(matrix(0, 3, 3))$data), c(3L, 3L, 1L))
  expect_error(read_image(tempfile()), class = "thoraximagR_error_input")
})

test_that("a plain array needs a voxel size", {
  expect_error(thoraximagR:::resolve_image(array(0, c(2, 2, 2))),
               class = "thoraximagR_error_input")
})

test_that("read_image() prefers the sform and derives pixdim from it", {
  nii <- RNifti::asNifti(array(0, c(10, 10, 10)))
  RNifti::qform(nii) <- structure(diag(4), code = 1L)
  RNifti::sform(nii) <- structure(diag(c(2, 2, 3, 1)), code = 2L)
  f <- withr::local_tempfile(fileext = ".nii.gz")
  RNifti::writeNifti(nii, f)
  img <- read_image(f)
  expect_equal(diag(img$affine), c(2, 2, 3, 1))
  expect_equal(img$pixdim, c(2, 2, 3))
})

test_that("a sheared (gantry-tilt) affine survives a write/read round trip", {
  A <- diag(c(0.5, 0.5, 5, 1))
  A[2, 3] <- 1.2
  f <- withr::local_tempfile(fileext = ".nii.gz")
  write_image(as_thx_image(array(0, c(10, 10, 10)), affine = A), f)
  expect_equal(read_image(f)$affine, A, tolerance = 1e-6)
})

test_that("read_image() normalises 2D and 4D files", {
  f2 <- withr::local_tempfile(fileext = ".nii.gz")
  RNifti::writeNifti(RNifti::asNifti(array(1, c(5, 6))), f2)
  expect_equal(dim(read_image(f2)$data), c(5L, 6L, 1L))
  f4 <- withr::local_tempfile(fileext = ".nii.gz")
  a <- array(0L, c(6, 6, 6, 2))
  a[, , , 2] <- 1L
  RNifti::writeNifti(RNifti::asNifti(a), f4)
  expect_error(read_image(f4), class = "thoraximagR_error_input")
  expect_equal(sum(read_image(f4, volume = 2)$data), 216)
  expect_error(read_image(f4, volume = 3), class = "thoraximagR_error_input")
  f1 <- withr::local_tempfile(fileext = ".nii.gz")
  RNifti::writeNifti(RNifti::asNifti(array(1, c(4, 4, 4, 1))), f1)
  expect_equal(dim(read_image(f1)$data), c(4L, 4L, 4L))
})

test_that("reorient_ras() keeps every voxel at its world position", {
  set.seed(3)
  x <- array(rnorm(60), c(3, 4, 5))
  for (perm in list(1:3, c(2, 1, 3), c(3, 1, 2), c(2, 3, 1))) {
    for (sgn in list(c(1, 1, 1), c(-1, 1, 1), c(-1, -1, 1), c(1, -1, -1))) {
      B <- diag(4)
      B[1:3, 1:3] <- diag(3)[, perm] %*% diag(sgn * c(0.5, 1, 2))
      B[1:3, 4] <- c(10, -20, 5)
      im <- as_thx_image(x, affine = B)
      rr <- reorient_ras(im)
      expect_true(all(diag(rr$affine)[1:3] > 0))
      for (ijk in list(c(1, 1, 1), c(2, 3, 4), c(3, 4, 5))) {
        v <- round(world_to_voxel(rr, voxel_to_world(im, ijk)))
        expect_equal(rr$data[v[1], v[2], v[3]], x[ijk[1], ijk[2], ijk[3]])
      }
    }
  }
  ras <- as_thx_image(x, pixdim = c(1, 1, 1))
  expect_identical(reorient_ras(ras), ras)
})

test_that("single slices and rows keep their grid through write and read", {
  for (d in list(c(6, 1, 1), c(4, 4, 1), c(4, 4, 3))) {
    img <- as_thx_image(array(1L, d), pixdim = c(2, 2, 3))
    f <- withr::local_tempfile(fileext = ".nii.gz")
    write_image(img, f)
    back <- read_image(f)
    expect_equal(dim(back$data), d)
    expect_equal(back$pixdim, c(2, 2, 3))
    expect_equal(back$affine, img$affine, ignore_attr = TRUE)
  }
})
