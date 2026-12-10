test_that("measures on the phantom match its ground truth", {
  ct <- thx_example("chest_trauma")
  lungs <- thx_example("chest_trauma", "lungs")
  mask <- thx_example("chest_trauma", "mask")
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
  hu <- contusion_percent(ct, lungs, method = "hu")
  expect_lt(abs(hu$percent - cp$percent), 2)
  expect_error(contusion_percent(ct, lungs), class = "thoraximagR_error_input")
})

test_that("aeration compartments add up and react to the bands", {
  ct <- thx_example("chest_normal")
  lungs <- thx_example("chest_normal", "lungs")
  a <- lung_aeration(ct, lungs)
  expect_equal(nrow(a), 4L)
  expect_lt(abs(sum(a$percent) - 100), 0.5)
  expect_gt(a$percent[a$compartment == "normally aerated"], 85)
  b <- lung_aeration(ct, lungs, by_label = TRUE)
  expect_setequal(unique(b$label), 1:2)
  expect_error(lung_aeration(ct, lungs, bands = 1:3), class = "thoraximagR_error_input")
})
