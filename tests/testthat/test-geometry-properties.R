test_that("all axis permutations and reflections preserve world locations and volumes", {
  perms <- rbind(c(1,2,3), c(1,3,2), c(2,1,3), c(2,3,1), c(3,1,2), c(3,2,1))
  signs <- as.matrix(expand.grid(c(-1,1), c(-1,1), c(-1,1)))
  data <- array(0L, c(2,3,4)); data[1,2,3] <- 1L
  for (p in seq_len(nrow(perms))) for (s in seq_len(nrow(signs))) {
    a <- diag(4); a[1:3, 1:3] <- diag(3)[, perms[p, ]] %*% diag(signs[s, ] * c(2,3,4))
    a[1:3, 4] <- c(11, -30, 45)
    x <- as_thx_image(data, affine = a)
    y <- reorient_ras(x)
    expect_equal(voxel_to_world(x, c(1,2,3)), voxel_to_world(y, which(y$data == 1, arr.ind = TRUE)))
    expect_equal(lesion_volumes(x, components = FALSE)$volume_ml,
                 lesion_volumes(y, components = FALSE)$volume_ml)
  }
})

test_that("exact mesh volume agrees with affine determinant under shear and reflection", {
  m <- array(0L, c(4,4,4)); m[2:3,2:3,2:3] <- 1L
  for (direction in c(-1, 1)) {
    a <- diag(c(direction * 2,3,4,1)); a[1,3] <- .8
    x <- as_thx_image(m, affine = a)
    mesh <- injury_mesh(x)
    expect_equal(abs(signed_volume(mesh$vertices, mesh$triangles)) / 1000,
                 lesion_volumes(x, components = FALSE)$volume_ml[1], tolerance = 1e-8)
  }
})

test_that("empty cohorts have stable outputs", {
  fx <- data.frame(pat_id = character(), side = character(), rib = integer(),
                   area = character(), displaced = logical())
  expect_equal(nrow(rib_summary(fx)), 0)
  expect_equal(nrow(ribscore(fx)), 0)
  expect_identical(triss(numeric(), numeric(), numeric()), numeric())
  expect_error(rib_summary(fx, patients = NA_character_), "nonempty")
})

test_that("TRISS versions reproduce their published coefficient rows", {
  expect_equal(triss(7, 20, 60, coefficients = "champion1990"),
    plogis(-1.3054 + .9756 * 7 - .0807 * 20 - 1.9829))
  expect_equal(triss(7, 20, 60, "penetrating", coefficients = "revised1995"),
    plogis(-2.5355 + .9934 * 7 - .0651 * 20 - 1.1360))
  expect_warning(old <- triss(7,20,60,coefficients = "mtos1990"), "deprecated")
  expect_equal(old, triss(7,20,60,coefficients = "mtos1987"))
})
