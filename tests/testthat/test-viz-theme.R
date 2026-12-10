# Tests for theme + palettes (viz-theme.R)

test_that("theme_thx returns a ggplot2 theme", {
  th <- theme_thx()
  expect_s3_class(th, "theme")
  expect_equal(th$legend.position, "bottom")
  expect_s3_class(th$panel.grid.minor, "element_blank")
})

test_that("theme_thx honours base_size and base_family", {
  th <- theme_thx(base_size = 16, base_family = "serif")
  expect_s3_class(th, "theme")
  # Title size is base_size + 2.
  expect_equal(th$plot.title$size, 18)
})

test_that("theme_thx composes onto a plot without error", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
    ggplot2::geom_point() + theme_thx()
  expect_s3_class(p, "ggplot")
  expect_silent(ggplot2::ggplot_build(p))
})
