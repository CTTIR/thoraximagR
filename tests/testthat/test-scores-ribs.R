test_that("the phantom's fracture table gives the expected RibScore", {
  fx <- thx_example_truth("fractures")
  s <- rib_summary(fx)
  expect_equal(s$n_fractures, 7L)
  expect_equal(s$n_ribs, 4L)
  expect_equal(c(s$n_ribs_left, s$n_ribs_right, s$n_segmental), c(3L, 1L, 3L))
  expect_true(s$bilateral)
  fl <- flail_segment(fx)
  expect_true(fl$flail_left)
  expect_false(fl$flail_right)
  rs <- ribscore(fx)
  sc <- thx_example_truth("scores")
  expect_equal(rs$ribscore, as.integer(sc$value[sc$measure == "ribscore"]))
  expect_equal(rs$ribscore, 4L)
  expect_false(rs$six_or_more)
  expect_true(rs$flail && rs$three_displaced &&
                rs$bilateral && rs$all_areas)
  expect_false(rs$first_rib)
})

test_that("all six RibScore criteria and patients without fractures", {
  fx <- data.frame(
    pat_id = "A", side = c(rep("left", 6), "right"),
    rib = c(1, 3, 3, 4, 4, 5, 5), area = c("posterior", "anterior", "lateral",
      "anterior", "lateral", "anterior", "lateral"),
    displaced = c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE)
  )
  fx <- rbind(fx, transform(fx[6, ], side = "left"))
  fx <- rbind(fx, transform(fx[1, ], rib = 8, displaced = FALSE))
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

test_that("missing identifiers are refused, not spread over patients (C4)", {
  fx <- data.frame(pat_id = c("P1", NA, "P2"), side = "left", rib = 4:6,
                   area = "lateral", displaced = FALSE)
  expect_error(rib_summary(fx), "missing", class = "thoraximagR_error_input")
  fx$pat_id[2] <- "P1"
  fx$rib[3] <- NA
  expect_error(ribscore(fx), "missing", class = "thoraximagR_error_input")
})

test_that("displacement is read from yes/no, 0/1 and CWIS categories (C5)", {
  base <- data.frame(pat_id = "P1", side = "right", rib = 3:5,
                     area = "lateral")
  for (d in list(c(TRUE, TRUE, TRUE), c(1, 1, 1), c("yes", "Yes", "y"),
                 c("TRUE", "true", "T"),
                 cwis_displacement(c(0, 0, 0)),
                 c("displaced", "displaced", "displaced"))) {
    fx <- base
    fx$displaced <- d
    expect_true(ribscore(fx)$three_displaced)
  }
  fx <- base
  fx$displaced <- cwis_displacement(c(0, 50, 95))
  expect_equal(rib_summary(fx)$n_displaced, 1L)
  fx$displaced <- c("maybe", "no", "no")
  expect_error(ribscore(fx), class = "thoraximagR_error_input")
})

test_that("unknown displacement gives NA unless three are known", {
  fx <- data.frame(pat_id = "P1", side = "right", rib = 3:6,
                   area = "lateral", displaced = c(TRUE, TRUE, NA, FALSE))
  expect_true(is.na(ribscore(fx)$three_displaced))
  expect_true(is.na(rib_summary(fx)$n_displaced))
  expect_equal(rib_summary(fx)$n_displaced_min, 2L)
  fx$displaced <- c(TRUE, TRUE, NA, TRUE)
  expect_true(ribscore(fx)$three_displaced)
})

test_that("rib_summary() reports sides and segmental ribs", {
  fx <- data.frame(pat_id = "P1", side = c("left", "left", "right", "right"),
                   rib = c(4, 4, 7, 8), area = c("anterior", "lateral",
                                                  "posterior", "posterior"))
  s <- rib_summary(fx)
  expect_equal(c(s$n_ribs_left, s$n_ribs_right, s$n_segmental), c(1L, 2L, 1L))
  expect_true(s$bilateral)
  expect_true(is.na(s$n_displaced))
})
