test_that("the phantom's fracture table gives the expected RibScore", {
  fx <- thx_example_truth("fractures")
  s <- rib_summary(fx)
  expect_equal(s$n_fractures, 6L)
  expect_equal(s$n_ribs, 3L)
  expect_false(s$bilateral)
  expect_true(flail_segment(fx)$flail_left)
  rs <- ribscore(fx)
  expect_equal(rs$ribscore, 3L)
  expect_true(rs$six_or_more && rs$flail && rs$three_displaced)
  expect_false(rs$first_rib || rs$all_areas || rs$bilateral)
})

test_that("all six RibScore criteria and patients without fractures", {
  fx <- data.frame(
    pat_id = "A", side = c(rep("left", 6), "right"),
    rib = c(1, 3, 3, 4, 4, 5, 5), area = c("posterior", "anterior", "lateral",
      "anterior", "lateral", "anterior", "lateral"),
    displaced = c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE)
  )
  fx <- rbind(fx, transform(fx[6, ], side = "left"))
  rs <- ribscore(fx, patients = c("A", "B"))
  expect_equal(rs$ribscore, c(6L, 0L))
  expect_equal(ribscore(fx, flail = c(A = FALSE))$ribscore, 5L)
  expect_error(rib_summary(data.frame(pat_id = 1, side = "up", rib = 1,
                                      area = "lateral")),
               class = "thoraximagR_error_input")
})

test_that("contusion grades use the published cut-offs", {
  expect_equal(as.character(contusion_grade_wagner(c(17.9, 18, 28, 28.1))),
               c("I", "II", "II", "III"))
  expect_equal(contusion_severe_miller(c(19.9, 20)), c(FALSE, TRUE))
  expect_error(contusion_grade_wagner(120), class = "thoraximagR_error_input")
})

test_that("CWIS displacement categories", {
  expect_equal(as.character(cwis_displacement(c(100, 90, 89, 1, 0, NA))),
               c("undisplaced", "undisplaced", "offset", "offset", "displaced", NA))
  expect_error(cwis_displacement(120), class = "thoraximagR_error_input")
})
