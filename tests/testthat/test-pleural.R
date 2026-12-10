test_that("pleural formulas", {
  expect_equal(ptx_light_index(8, 10), 100 * (1 - 0.512))
  expect_equal(as.character(ptx_size_bts(c(1.9, 2))), c("small", "large"))
  expect_equal(as.character(ptx_size_accp(c(2.9, 3))), c("small", "large"))
  expect_equal(htx_volume_mergo(6, 15), 540)
  expect_error(ptx_light_index(11, 10), class = "thoraximagR_error_input")
  expect_error(htx_volume_mergo(-1, 2), class = "thoraximagR_error_input")
})
