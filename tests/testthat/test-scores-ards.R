test_that("oxygenation indices accept fractions and percentages", {
  expect_equal(pf_ratio(80, 0.4), 200)
  expect_equal(pf_ratio(80, 40), 200)
  expect_equal(pf_ratio(10, 0.5, unit = "kPa"), 10 * 7.50062 / 0.5)
  expect_equal(sf_ratio(94, 0.4), 235)
  expect_true(is.na(pf_ratio(NA, 0.4)))
  expect_error(pf_ratio(80, 0.1), class = "thoraximagR_error_input")
  expect_error(pf_ratio("80", 0.4), class = "thoraximagR_error_input")
})

test_that("Berlin grades use the published bounds", {
  g <- ards_berlin(c(301, 300, 201, 200, 101, 100, NA))
  expect_equal(as.character(g),
               c("none", "mild", "mild", "moderate", "moderate", "severe", NA))
  expect_warning(g <- ards_berlin(150, peep = 3), class = "thoraximagR_warning_input")
  expect_true(is.na(g))
})

test_that("Global definition: intubated P/F and S/F, 97 % rule, settings", {
  expect_equal(as.character(ards_global(sf = c(316, 315, 235, 148), spo2 = 95)),
               c("none", "mild", "moderate", "severe"))
  # S/F ignored above SpO2 97 %
  expect_true(is.na(ards_global(sf = 200, spo2 = 98)))
  # P/F decides when both are given
  expect_equal(as.character(ards_global(pf = 250, sf = 140, spo2 = 90)), "mild")
  expect_equal(as.character(ards_global(pf = 250, setting = "non_intubated",
                                        flow = 40)), "ARDS")
  expect_true(is.na(ards_global(pf = 250, setting = "non_intubated",
                                flow = 10)))
  expect_equal(as.character(ards_global(sf = c(300, 320), spo2 = 95,
                                        setting = "resource_limited")),
               c("ARDS", "none"))
})

test_that("Pizov blast lung grades", {
  expect_equal(as.character(blast_lung_severity(c(201, 200, 60, 59))),
               c("mild", "moderate", "moderate", "severe"))
  expect_equal(as.character(blast_lung_severity(250, "diffuse")), "moderate")
  expect_equal(as.character(blast_lung_severity(150, "bilateral_diffuse", TRUE)),
               "severe")
  expect_error(blast_lung_severity(150, "patchy"), class = "thoraximagR_error_input")
})

test_that("ards_global() needs real support outside intubation (C3)", {
  # no support given: the definition does not apply, not ARDS
  expect_true(is.na(ards_global(pf = 150, setting = "non_intubated")))
  # PEEP of an intubated patient is not support for the non-intubated rule
  expect_true(is.na(ards_global(pf = 150, peep = 10, setting = "non_intubated")))
  expect_equal(as.character(ards_global(pf = c(150, 350), setting = "non_intubated",
                                        niv_cpap = 5)), c("ARDS", "none"))
  expect_true(is.na(ards_global(pf = 150, setting = "non_intubated", niv_cpap = 4)))
  expect_true(is.na(ards_global(pf = 150, peep = 4)))
})

test_that("ards_global() takes one setting per patient and checks input (I1)", {
  out <- ards_global(pf = c(150, 150, NA), sf = c(NA, NA, 300), spo2 = 95,
                     setting = c("intubated", "non_intubated", "resource_limited"),
                     flow = c(NA, 40, NA))
  expect_equal(as.character(out), c("moderate", "ARDS", "ARDS"))
  expect_equal(levels(out), c("none", "mild", "moderate", "severe", "ARDS"))
  expect_error(ards_global(pf = 150, setting = "icu"), class = "thoraximagR_error_input")
  expect_error(ards_global(pf = 150, setting = NA_character_), class = "thoraximagR_error_input")
  expect_error(ards_global(pf = -1), class = "thoraximagR_error_input")
  expect_error(ards_global(sf = 200, spo2 = 0.93), "percent", class = "thoraximagR_error_input")
  expect_error(ards_global(pf = "150"), class = "thoraximagR_error_input")
  expect_error(ards_global(pf = 1:3, setting = c("intubated", "intubated")),
               class = "thoraximagR_error_input")
})

test_that("oxygenation ratios refuse impossible input (I6)", {
  expect_error(sf_ratio(0.95, 0.5), "percent", class = "thoraximagR_error_input")
  expect_error(sf_ratio(101, 0.5), class = "thoraximagR_error_input")
  expect_error(pf_ratio(-80, 0.5), class = "thoraximagR_error_input")
  expect_error(ards_berlin(-5), class = "thoraximagR_error_input")
})

test_that("blast_lung_severity() reads flags and spellings safely (I4)", {
  expect_equal(as.character(blast_lung_severity(150, "bilateral_diffuse", "yes")), "severe")
  expect_equal(as.character(blast_lung_severity(150, "bilateral_diffuse", 1)), "severe")
  expect_equal(as.character(blast_lung_severity(250, "Localized")), "mild")
  expect_error(blast_lung_severity(150, "diffuse", "maybe"), class = "thoraximagR_error_input")
  expect_error(blast_lung_severity(-1), class = "thoraximagR_error_input")
})
