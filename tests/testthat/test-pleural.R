test_that("pleural formulas", {
  expect_equal(ptx_light_index(8, 10), 100 * (1 - 0.512))
  expect_equal(as.character(ptx_size_bts(c(1.9, 2, 2.01))), c("small", "small", "large"))
  expect_equal(as.character(ptx_size_accp(c(2.9, 3))), c("small", "large"))
  expect_equal(htx_volume_mergo(6, 15), 540)
  expect_error(ptx_light_index(11, 10), class = "thoraximagR_error_input")
  expect_error(htx_volume_mergo(-1, 2), class = "thoraximagR_error_input")
})

test_that("Collins formula", {
  expect_equal(ptx_size_collins(3, 2, 1), 4.2 + 4.7 * 6)
  expect_error(ptx_size_collins(-1, 2, 1), class = "thoraximagR_error_input")
})

test_that("pleural sizes refuse impossible measurements (I6)", {
  expect_error(ptx_size_bts(-1), class = "thoraximagR_error_input")
  expect_error(ptx_size_accp(-0.5), class = "thoraximagR_error_input")
  expect_error(ptx_light_index(0, 0), class = "thoraximagR_error_input")
  expect_equal(ptx_light_index(0, 10), 100)
})
