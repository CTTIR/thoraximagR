test_that("RTS codes and weighted sum", {
  cd <- rts(gcs = c(15, 12, 8, 5, 3), sbp = c(90, 89, 75, 49, 0),
            rr = c(29, 30, 9, 5, 0), coded = TRUE)
  expect_equal(cd$gcs, c(4L, 3L, 2L, 1L, 0L))
  expect_equal(cd$sbp, c(4L, 3L, 2L, 1L, 0L))
  expect_equal(cd$rr, c(4L, 3L, 2L, 1L, 0L))
  expect_equal(rts(15, 120, 16), 7.8408)
  expect_equal(rts(3, 0, 0), 0)
  expect_error(rts(2, 120, 16), class = "thoraximagR_error_input")
})

test_that("TRISS probability of survival", {
  b <- -1.2470 + 0.9544 * 7.8408 - 0.0768 * 9
  expect_equal(triss(7.8408, 9, 30), 1 / (1 + exp(-b)))
  bp <- -0.6029 + 1.1430 * 7.8408 - 0.1516 * 9 - 2.6676
  expect_equal(triss(7.8408, 9, 60, "penetrating"), 1 / (1 + exp(-bp)))
  # children get the blunt coefficients
  expect_equal(triss(7.8408, 9, 10, "penetrating"), triss(7.8408, 9, 10))
  own <- c(b0 = 0, b1 = 1, b2 = 0, b3 = 0)
  expect_equal(triss(0, 9, 30, coefficients = own), 0.5)
  expect_error(triss(7, 9, 30, coefficients = c(a = 1)),
               class = "thoraximagR_error_input")
})

test_that("triss() refuses values outside the RTS and ISS ranges (I6)", {
  expect_error(triss(12, 25, 40), "7.8408", class = "thoraximagR_error_input")
  expect_error(triss(7, 76, 40), class = "thoraximagR_error_input")
  expect_no_error(triss(7.8408, 75, 40))
})
