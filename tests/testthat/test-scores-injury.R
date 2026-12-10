test_that("ISS sums the squares of the three highest regional maxima", {
  pts <- data.frame(head_neck = c(0, 3, 2, 6), face = c(1, 0, 0, 0),
                    chest = c(4, 3, 9, 1), abdomen = c(2, 0, 0, 0),
                    extremities = c(3, 2, 0, 0), external = c(1, 1, 0, 0))
  expect_equal(iss(pts), c(16L + 9L + 4L, 9L + 9L + 4L, NA, 75L))
})

test_that("NISS ignores regions", {
  inj <- data.frame(a1 = c(4, 3), a2 = c(4, 3), a3 = c(2, 2), a4 = c(1, NA))
  expect_equal(niss(inj), c(36L, 22L))
  expect_error(niss(data.frame(a = 7)), class = "thoraximagR_error_input")
  expect_error(iss(data.frame(a = 1)), class = "thoraximagR_error_input")
})
