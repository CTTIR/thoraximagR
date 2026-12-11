test_that("NISS does not score identifiers and AIS 6 dominates unknown severity", {
  expect_error(niss(data.frame(id = 1:2, injury = c(2, 3))), "identifier")
  expect_equal(niss(data.frame(id = 1:2, injury = c(2, 3)), injuries = "injury"), c(4L, 9L))
  expect_equal(niss(data.frame(a = 6, b = 9)), 75L)
  expect_identical(niss(data.frame(a = numeric())), integer())
  expect_error(niss(data.frame(a = 3), injuries = c("a", "a")), "distinct")
})

test_that("missing attenuation and custom lower bounds conserve mask volume", {
  x <- as_thx_image(array(c(-1100, -900, -500, -100, 100, 200, NA), c(7, 1, 1)),
                    pixdim = rep(10, 3))
  mask <- array(1L, c(7, 1, 1))
  a <- lung_aeration(x, mask, bands = c(-1000, -900, -500, -100, 100))
  expect_equal(a$volume_ml, c(0, 1, 1, 2))
  expect_equal(unique(a$lung_ml), 7)
  expect_equal(unique(a$missing_ml), 1)
  expect_equal(sum(a$volume_ml) + a$outside_ml[1] + a$missing_ml[1], 7)
  expect_error(contusion_percent(x, mask, mask, label = 0), "positive")
  expect_error(lung_aeration(x, array(Inf, c(7, 1, 1))), "whole")
})

test_that("volume-only processing preserves exact counts", {
  m <- array(0L, c(5, 5, 2)); m[1, 1, 1] <- 1L; m[5, 5, 2] <- 1L
  full <- lesion_volumes(m, pixdim = c(2, 3, 4))
  fast <- lesion_volumes(m, pixdim = c(2, 3, 4), components = FALSE)
  expect_equal(fast$volume_ml, full$volume_ml)
  expect_equal(fast$n_voxels, full$n_voxels)
  expect_true(all(is.na(fast$n_components)))
  expect_error(lesion_volumes(m, labels = data.frame(label = c(1, 1), name = c("a", "b")),
                              pixdim = c(1, 1, 1)), "distinct")
})

test_that("RibScore counts ribs, not repeated fracture sites", {
  fx <- data.frame(pat_id = "A", side = "left", rib = rep(3:5, each = 2),
                   area = rep(c("anterior", "lateral"), 3), displaced = FALSE)
  expect_false(ribscore(fx)$six_or_more)
  expect_true(ribscore(fx)$flail)
  expect_equal(ribscore(fx)$ribscore, 1L)
  expect_false(ribscore(fx, flail = c(A = "no"))$flail)
})

test_that("scan summaries preserve missing versus measured absence", {
  ct <- as_thx_image(array(c(-800, -600, -300, 0), c(2, 2, 1)), pixdim = rep(10, 3))
  lungs <- array(1L, c(2, 2, 1))
  s <- thoracic_summary(ct, lungs)
  expect_equal(s$lung_ml, 4)
  expect_equal(s$normally_aerated_pct, 50)
  expect_true(is.na(s$ptx_ml) && is.na(s$ribscore))
  z <- thoracic_summary(ct, lungs, array(0L, c(2, 2, 1)))
  expect_equal(z$ptx_ml, 0)
  expect_equal(z$contusion_percent, 0)
  expect_equal(lung_density(ct, lungs)$mean_hu, -425)
  expect_equal(lung_density(ct, lungs)$perc15_hu, -710)
})

test_that("radiograph mask area never invents volume or calibration", {
  m <- matrix(c(0, 1, 1, NA), 2)
  expect_equal(mask_area(m)$n_pixels, 2)
  expect_equal(mask_area(m)$missing_pixels, 1)
  expect_true(is.na(mask_area(m)$area_mm2))
  expect_equal(mask_area(m, pixel_spacing = c(.2, .5))$area_mm2, .2)
  expect_error(mask_area(array(1L, c(2, 2, 2))), "single-slice")
  expect_error(mask_area(m, pixel_spacing = c(1, -1)), "positive")
})

test_that("non-finite scores and duplicate coefficients are refused", {
  expect_error(htx_volume_mergo(Inf, 3), "finite")
  expect_error(triss(7, 10, 30, coefficients = c(b0 = 1, b1 = 2, b2 = 3, b3 = Inf)), "coefficients")
})

test_that("unknown contusion is not graded as absence", {
  ct <- as_thx_image(array(c(-300, NA, -800), c(3, 1, 1)), pixdim = rep(10, 3))
  lungs <- array(1L, c(3, 1, 1))
  hu <- contusion_percent(ct, lungs, method = "hu")
  expect_equal(hu$contusion_ml, 1)
  expect_equal(hu$missing_ml, 1)
  expect_true(is.na(hu$percent) && is.na(hu$grade_wagner))
  mask <- contusion_percent(ct, lungs, array(c(1L, NA, 0L), c(3, 1, 1)))
  expect_true(is.na(mask$percent))
  expect_equal(mask$missing_ml, 1)
  expect_error(contusion_percent(ct, lungs, method = "hu", hu_range = c(-Inf, 100)), "HU values")
})

test_that("density and scan summaries handle empty, missing and explicit fracture inputs", {
  ct <- as_thx_image(array(NA_real_, c(2, 2, 1)), pixdim = rep(10, 3))
  lungs <- array(1L, c(2, 2, 1))
  d <- lung_density(ct, lungs)
  expect_equal(d$missing_ml, 4)
  expect_true(all(is.na(unlist(d[c("mean_hu", "sd_hu", "median_hu", "perc15_hu")]))))
  expect_equal(nrow(lung_density(ct, lungs * 0, by_label = TRUE)), 0)
  expect_error(thoracic_summary(ct, lungs, pat_id = " "), "empty")
  expect_error(thoracic_summary(ct, lungs, injury_mask = lungs * 8), "0-7")
  fx <- data.frame(pat_id = "scan", side = "left", rib = 3L,
                   area = "anterior", displaced = FALSE)
  s <- thoracic_summary(ct, lungs, fractures = fx)
  expect_equal(s$n_fractured_ribs, 1)
  expect_equal(s$ribscore, 0)
  expect_false(s$flail)
  expect_error(thoracic_summary(ct, lungs, fractures = fx, pat_id = "other"), "matching")
})

test_that("volume-only histogram preserves absent, missing and sparse labels", {
  for (x in list(c(0L, 1L, 1L, NA_integer_), c(0, 1, 1, NA_real_), c(0L, 1000001L, 1000001L, NA_integer_))) {
    m <- as_thx_image(array(x, c(2, 2, 1)), pixdim = c(1, 2, 3))
    id <- max(x, na.rm = TRUE)
    labels <- data.frame(label = c(id, id + 1), name = c("present", "absent"))
    fast <- lesion_volumes(m, labels = labels, components = FALSE)
    full <- lesion_volumes(m, labels = labels)
    expect_equal(fast$n_voxels, c(2L, 0L))
    expect_equal(fast$volume_ml, full$volume_ml)
  }
  expect_error(lesion_volumes(array(-1L, c(2, 2, 1)), pixdim = rep(1, 3)), "whole")
  z <- lesion_volumes(array(NA_integer_, c(2, 2, 1)), pixdim = rep(1, 3), components = FALSE)
  expect_true(all(z$n_voxels == 0))
})
