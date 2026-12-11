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

test_that("niss() leaves identifier columns out (C6)", {
  inj <- data.frame(id = c("A", "B"), a1 = c(4, 3), a2 = c(3, 3), a3 = c(2, 2))
  expect_equal(niss(inj), c(29L, 22L))
  expect_no_warning(niss(inj))
  num_id <- data.frame(id = c(101, 102), a1 = c(4, 3))
  expect_error(niss(num_id), "AIS", class = "thoraximagR_error_input")
  expect_equal(niss(num_id, injuries = "a1"), c(16L, 9L))
  expect_error(niss(data.frame(id = "A")), class = "thoraximagR_error_input")
  expect_error(niss(inj, injuries = "id"), "numeric", class = "thoraximagR_error_input")
})

test_that("AIS 9 and uncoded rows are handled explicitly", {
  pts <- data.frame(head_neck = c(9, NA), face = 0, chest = c(4, NA),
                    abdomen = 0, extremities = c(2, NA), external = 0)
  pts$face[2] <- NA
  pts$abdomen[2] <- NA
  pts$external[2] <- NA
  expect_equal(iss(pts), c(NA_integer_, NA_integer_))
  expect_equal(iss(pts, unknown = "ignore")[1], 20L)
  expect_error(iss(pts, unknown = "zero"))
})
