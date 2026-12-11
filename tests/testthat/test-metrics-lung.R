ct <- thx_example("chest_trauma")
lungs <- thx_example("chest_trauma", "lungs")
mask <- thx_example("chest_trauma", "mask")

test_that("measures on the phantom match its ground truth", {
  truth <- thx_example_truth("volumes")
  tv <- truth[truth$phantom == "chest_trauma", ]
  vol <- lesion_volumes(mask)
  expect_equal(vol$volume_ml[vol$name == "HTX"],
               tv$volume_ml[tv$structure == "HTX"], tolerance = 1e-6)
  cp <- contusion_percent(ct, lungs, mask, label = 3)
  sc <- thx_example_truth("scores")
  expect_equal(round(cp$percent, 2),
               as.numeric(sc$value[sc$measure == "contusion_percent"]))
  expect_equal(as.character(cp$grade_wagner), "II")
  expect_error(contusion_percent(ct, lungs), class = "thoraximagR_error_input")
})

test_that("a multi-class label map needs the contusion label (C1)", {
  expect_error(contusion_percent(ct, lungs, mask), "several labels",
               class = "thoraximagR_error_input")
  binary <- read_image(mask)
  binary$data <- array(as.integer(binary$data == 3), dim(binary$data))
  expect_equal(contusion_percent(ct, lungs, binary)$percent,
               contusion_percent(ct, lungs, mask, label = 3)$percent)
})

test_that("per-lung contusion adds up and is graded only for both lungs", {
  cp <- contusion_percent(ct, lungs, mask, label = 3, by_label = TRUE)
  expect_equal(cp$lung, c("both", "right lung", "left lung"))
  expect_equal(cp$contusion_ml[2], 0)
  expect_gt(cp$percent[3], cp$percent[1])
  expect_true(all(is.na(cp$grade_wagner[2:3])))
})

test_that("masks must share the physical grid of the CT (C2)", {
  img <- read_image(ct)
  lm <- read_image(lungs)
  flipped <- lm
  flipped$data <- lm$data[dim(lm$data)[1]:1, , ]
  flipped$affine[1, ] <- -flipped$affine[1, ]
  flipped$affine[1, 4] <- lm$affine[1, 4] + (dim(lm$data)[1] - 1) * lm$affine[1, 1]
  expect_error(lung_aeration(img, flipped), "physical grid",
               class = "thoraximagR_error_input")
  # a plain array takes the grid of the CT
  expect_equal(lung_aeration(img, lm$data), lung_aeration(img, lm))
})

test_that("aeration compartments add up, include air below -1000 HU", {
  a <- lung_aeration(thx_example("chest_normal"), thx_example("chest_normal", "lungs"))
  expect_equal(nrow(a), 4L)
  expect_equal(unique(a$lung), "both")
  expect_true(all(is.na(a$label)))
  expect_equal(sum(a$percent) + 100 * a$outside_ml[1] / a$lung_ml[1], 100)
  expect_gt(a$percent[a$compartment == "normally aerated"], 85)
  img <- as_thx_image(array(c(-1024, -950, -700, -300, 0, 200), c(6, 1, 1)),
                      pixdim = c(10, 10, 10))
  m <- array(1L, c(6, 1, 1))
  b <- lung_aeration(img, m)
  expect_equal(b$volume_ml, c(2, 1, 1, 1))
  expect_equal(b$outside_ml[1], 1)
  expect_equal(b$gas_ml[1], (1 + 0.95 + 0.7 + 0.3) * 1)
  expect_equal(b$tissue_g[1], 6 - (1 + 0.95 + 0.7 + 0.3))
})

test_that("aeration by lung, interpolated and empty masks", {
  b <- lung_aeration(ct, lungs, by_label = TRUE)
  expect_setequal(unique(b$lung), c("right lung", "left lung"))
  frac <- read_image(lungs)
  frac$data <- frac$data * 0.5
  expect_error(lung_aeration(ct, frac), "whole", class = "thoraximagR_error_input")
  empty <- read_image(lungs)
  empty$data[] <- 0L
  e <- lung_aeration(ct, empty, by_label = TRUE)
  expect_equal(nrow(e), 0L)
  expect_named(e, names(b))
  expect_error(lung_aeration(ct, lungs, bands = 1:3), class = "thoraximagR_error_input")
})

test_that("the HU method follows the range on a non-uniform contusion", {
  img <- as_thx_image(array(c(-800, -450, -200, 50, 150), c(5, 1, 1)),
                      pixdim = c(10, 10, 10))
  m <- array(1L, c(5, 1, 1))
  expect_equal(contusion_percent(img, m, method = "hu")$percent, 60)
  expect_equal(contusion_percent(img, m, method = "hu", hu_range = c(-300, 100))$percent, 40)
})

test_that("the phantom contusion runs from consolidated core to ground-glass rim", {
  img <- read_image(ct)
  m <- read_image(mask)
  hu <- img$data[m$data == 3]
  expect_gt(mean(hu > -100), 0.02)
  expect_lt(stats::quantile(hu, 0.05), -350)
  a <- lung_aeration(ct, lungs, by_label = TRUE)
  left <- a[a$lung == "left lung", ]
  expect_gt(left$volume_ml[left$compartment == "non-aerated"], 0)
  expect_gt(left$volume_ml[left$compartment == "poorly aerated"],
            left$volume_ml[left$compartment == "non-aerated"])
  # the HU surrogate is close to, but not the same as, the mask measure
  by_hu <- contusion_percent(ct, lungs, method = "hu")$percent
  by_mask <- contusion_percent(ct, lungs, mask, label = 3)$percent
  expect_equal(by_hu, by_mask, tolerance = 0.15)
  expect_false(isTRUE(all.equal(by_hu, by_mask)))
})
