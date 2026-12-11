test_that("Chest Trauma Score follows the original bands", {
  expect_equal(
    chest_trauma_score(age = c(44, 45, 65, 66), n_rib_fractures = c(0, 3, 5, 6),
                       contusion = c("none", "mild", "severe", "bilateral"),
                       bilateral_ribs = c(FALSE, FALSE, TRUE, TRUE)),
    c(1L + 1L, 2L + 2L + 1L, 2L + 2L + 2L + 2L, 3L + 3L + 3L + 2L)
  )
  expect_error(chest_trauma_score(30, 2, "major", FALSE),
               class = "thoraximagR_error_input")
  expect_error(chest_trauma_score(-1, 2, "none", FALSE),
               class = "thoraximagR_error_input")
})

test_that("Murray score bands and averaging over available components", {
  expect_equal(murray_lis(pf = c(300, 299, 225, 224, 175, 174, 100, 99)),
               c(0, 1, 1, 2, 2, 3, 3, 4))
  expect_equal(murray_lis(peep = c(5, 6, 8, 9, 11, 12, 14, 15)),
               c(0, 1, 1, 2, 2, 3, 3, 4))
  expect_equal(murray_lis(compliance = c(80, 79, 60, 59, 40, 39, 20, 19)),
               c(0, 1, 1, 2, 2, 3, 3, 4))
  expect_equal(murray_lis(quadrants = 2, pf = 180, peep = 10, compliance = 35),
               (2 + 2 + 2 + 3) / 4)
  expect_equal(murray_lis(quadrants = 4, pf = 90), 4)
  expect_true(is.na(murray_lis()))
  expect_error(murray_lis(quadrants = 5), class = "thoraximagR_error_input")
})

test_that("SOFA respiratory component", {
  expect_equal(sofa_respiratory(pf = c(400, 399, 300, 299, 200, 199, 100, 99),
                                support = TRUE),
               c(0L, 1L, 1L, 2L, 2L, 3L, 3L, 4L))
  expect_equal(sofa_respiratory(pf = c(150, 80), support = FALSE), c(2L, 2L))
})

test_that("SOFA-2 respiratory component", {
  s2 <- function(...) sofa_respiratory(..., version = "sofa2")
  expect_equal(s2(pf = c(301, 300, 226, 225, 151, 150, 76, 75), support = TRUE),
               c(0L, 1L, 1L, 2L, 2L, 3L, 3L, 4L))
  expect_equal(s2(pf = 70, support = FALSE), 2L)
  expect_equal(s2(pf = 70, support = FALSE, ceiling = TRUE), 4L)
  expect_equal(s2(pf = 350, ecmo = TRUE), 4L)
  expect_equal(s2(sf = c(301, 250, 200, 120), spo2 = 95, support = TRUE),
               c(0L, 2L, 3L, 4L))
  expect_true(is.na(s2(sf = 200, spo2 = 99, support = TRUE)))
})

test_that("SOFA warns when SOFA-2 inputs are given to version sofa (I6)", {
  expect_warning(sofa_respiratory(pf = 150, version = "sofa", ecmo = TRUE),
                 class = "thoraximagR_warning_input")
  expect_warning(sofa_respiratory(pf = 150, sf = 200, spo2 = 95),
                 class = "thoraximagR_warning_input")
  expect_no_warning(sofa_respiratory(pf = 150))
  expect_error(sofa_respiratory(pf = 150, sf = 200, spo2 = 0.95, version = "sofa2"),
               class = "thoraximagR_error_input")
  expect_error(sofa_respiratory(pf = -10), class = "thoraximagR_error_input")
})
