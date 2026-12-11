ct <- thx_example("chest_trauma")
lungs <- thx_example("chest_trauma", "lungs")

test_that("projections reduce the volume and honour region and slab", {
  p <- plot_projection(ct, "mip")
  expect_s3_class(p, "ggplot")
  expect_equal(nrow(p$data), 128 * 48)
  img <- read_image(ct)
  # bone window: ribs and spine (about +600 HU) are the brightest pixels
  expect_gt(max(p$data$value), 0.45)
  q <- plot_projection(ct, "minip", window = "lung", region = lungs)
  # outside the lungs nothing is projected
  expect_true(anyNA(q$data$value))
  ax <- plot_projection(ct, "mean", plane = "axial", slab_mm = 12, centre = 24,
                        window = "none")
  expect_equal(nrow(ax$data), 128 * 96)
  expect_match(ax$labels$subtitle, "12 mm slab")
  expect_error(plot_projection(ct, slab_mm = -1), class = "thoraximagR_error_input")
  expect_error(plot_projection(ct, slab_mm = 10, centre = 500),
               class = "thoraximagR_error_input")
})

test_that("the rib chart shows every fracture and the RibScore", {
  fx <- thx_example_truth("fractures")
  p <- plot_rib_chart(fx)
  expect_s3_class(p, "ggplot")
  pts <- ggplot2::layer_data(p, 5)
  expect_equal(nrow(pts), nrow(fx))
  expect_match(p$labels$subtitle, "RibScore 4/6")
  expect_match(p$labels$caption, "flail")
  two <- rbind(fx, transform(fx, pat_id = "other"))
  expect_error(plot_rib_chart(two), "patients", class = "thoraximagR_error_input")
  expect_s3_class(plot_rib_chart(two, pat_id = "other"), "ggplot")
  expect_error(plot_rib_chart(fx, pat_id = "nobody"), class = "thoraximagR_error_input")
  nodisp <- fx[, c("pat_id", "side", "rib", "area")]
  expect_match(plot_rib_chart(nodisp)$labels$subtitle, "7 fracture sites")
})

test_that("aeration map and histogram agree with lung_aeration()", {
  a <- lung_aeration(ct, lungs)
  p <- plot_aeration_map(ct, lungs)
  expect_s3_class(p, "ggplot")
  expect_match(p$labels$subtitle, sprintf("Lungs %.0f mL", a$lung_ml[1]))
  ov <- ggplot2::layer_data(p, 2)
  expect_gt(nrow(ov), 0)
  h <- plot_hu_histogram(ct, lungs, by_label = TRUE)
  expect_setequal(unique(h$data$lung), c("right lung", "left lung"))
  total <- sum(ggplot2::layer_data(h, 2)$y)
  expect_equal(total, a$lung_ml[1], tolerance = 0.01)
  empty <- read_image(lungs)
  empty$data[] <- 0L
  expect_error(plot_hu_histogram(ct, empty), class = "thoraximagR_error_input")
  expect_error(plot_aeration_map(ct, lungs, slice = 99), class = "thoraximagR_error_input")
})
