#' Chest Trauma Score
#'
#' The Chest Trauma Score of Pressley et al. (2012) for patients with rib
#' fractures, as given in the abstract of the original paper: age < 45
#' years 1 point, 45-65 years 2, > 65 years 3; fewer than 3 rib fractures 1
#' point, 3-5 fractures 2, more than 5 fractures 3; pulmonary contusion
#' none 0, mild 1, severe 2, bilateral 3; bilateral rib fractures 2 points.
#' The total ranges from 2 to 11. Note that fewer than three fractures
#' scores 1 point also when there is none, as in the original.
#'
#' Some later papers reprint the score with a five-level contusion item
#' (unilateral or bilateral, minor or major; 0-4 points) and a range of 2
#' to 12. This function follows the original abstract; the severity of a
#' contusion (mild or severe) is not defined numerically there and stays
#' the reader's call.
#'
#' @param age Numeric. Age in years.
#' @param n_rib_fractures Numeric. Number of rib fractures.
#' @param contusion Character. `"none"`, `"mild"`, `"severe"` or
#'   `"bilateral"`.
#' @param bilateral_ribs Logical (or 0/1). Rib fractures on both sides.
#' @return Integer vector, 2 to 11; `NA` where an input is missing.
#' @references Pressley CM, Fry WR, Philp AS, Berry SD, Smith RS (2012).
#'   Predicting outcome of patients with chest wall injury. *American
#'   Journal of Surgery* 204(6):910-914.
#'   \doi{10.1016/j.amjsurg.2012.05.015}
#' @export
#' @examples
#' chest_trauma_score(age = c(30, 70), n_rib_fractures = c(2, 6),
#'                    contusion = c("none", "bilateral"),
#'                    bilateral_ribs = c(FALSE, TRUE))
chest_trauma_score <- function(age, n_rib_fractures, contusion,
                               bilateral_ribs) {
  check_metric_inputs(age = age, n_rib_fractures = n_rib_fractures)
  contusion <- as_level(contusion, c("none", "mild", "severe", "bilateral"))
  bilateral_ribs <- as_flag(bilateral_ribs)
  check_lengths(list(age = age, n_rib_fractures = n_rib_fractures,
                     contusion = contusion, bilateral_ribs = bilateral_ribs))
  check_nonnegative(age = age, n_rib_fractures = n_rib_fractures)
  if (any(n_rib_fractures != floor(n_rib_fractures), na.rm = TRUE)) {
    cli::cli_abort("{.arg n_rib_fractures} must contain whole counts.",
                   class = "thoraximagR_error_input")
  }
  p_age <- ifelse(age < 45, 1L, ifelse(age <= 65, 2L, 3L))
  p_rib <- ifelse(n_rib_fractures < 3, 1L, ifelse(n_rib_fractures <= 5, 2L, 3L))
  p_con <- c(none = 0L, mild = 1L, severe = 2L, bilateral = 3L)[contusion]
  as.integer(p_age + p_rib + unname(p_con) + 2L * bilateral_ribs)
}

#' Murray Lung Injury Score
#'
#' The lung injury score of Murray et al. (1988): the mean of the points of
#' the components that are available. Points per component:
#'
#' | Points | Chest X-ray: quadrants with consolidation | PaO2/FiO2 (mmHg) | PEEP (cmH2O) | Compliance (mL/cmH2O) |
#' |---|---|---|---|---|
#' | 0 | 0 | >= 300 | <= 5 | >= 80 |
#' | 1 | 1 | 225-299 | 6-8 | 60-79 |
#' | 2 | 2 | 175-224 | 9-11 | 40-59 |
#' | 3 | 3 | 100-174 | 12-14 | 20-39 |
#' | 4 | 4 | < 100 | >= 15 | <= 19 |
#'
#' PEEP is scored in ventilated patients and compliance when it is
#' available; leave them `NA` otherwise. Values between the integer bands
#' are assigned to the band below the next cut-off (e.g. PEEP 5.5 scores 1).
#'
#' @param quadrants Numeric. Quadrants with alveolar consolidation on the
#'   chest X-ray (0-4).
#' @param pf Numeric. PaO2/FiO2 in mmHg.
#' @param peep Numeric. PEEP in cmH2O.
#' @param compliance Numeric. Respiratory system compliance in mL/cmH2O.
#' @return Numeric vector, 0 to 4; `NA` where no component is available.
#' @references Murray JF, Matthay MA, Luce JM, Flick MR (1988). An expanded
#'   definition of the adult respiratory distress syndrome. *American Review
#'   of Respiratory Disease* 138(3):720-723.
#'   \doi{10.1164/ajrccm/138.3.720}
#' @export
#' @examples
#' murray_lis(quadrants = 2, pf = 180, peep = 10, compliance = 35)
#' murray_lis(quadrants = c(4, 1), pf = c(90, 320))
murray_lis <- function(quadrants = NA_real_, pf = NA_real_, peep = NA_real_,
                       compliance = NA_real_) {
  check_metric_inputs(quadrants = quadrants, pf = pf, peep = peep,
                      compliance = compliance)
  check_nonnegative(pf = pf, peep = peep, compliance = compliance)
  if (any(!quadrants %in% c(0:4, NA))) {
    cli::cli_abort("{.arg quadrants} must be a whole number from 0 to 4.",
                   class = "thoraximagR_error_input")
  }
  n <- common_length(list(quadrants, pf, peep, compliance))
  pts <- cbind(
    rep_len(quadrants, n),
    rep_len(4 - findInterval(pf, c(100, 175, 225, 300)), n),
    rep_len(findInterval(peep, c(5, 8, 11, 14), left.open = TRUE), n),
    rep_len(4 - findInterval(compliance, c(20, 40, 60, 80)), n)
  )
  out <- rowMeans(pts, na.rm = TRUE)
  out[is.nan(out)] <- NA_real_
  out
}

#' Respiratory Component of the SOFA and SOFA-2 Scores
#'
#' Points of the respiratory component of the Sequential Organ Failure
#' Assessment score.
#'
#' - `version = "sofa"` (Vincent et al. 1996): P/F >= 400 0 points, < 400
#'   1, < 300 2, < 200 with respiratory support 3, < 100 with respiratory
#'   support 4. Without respiratory support the component is at most 2.
#'   The original table writes "> 400" for 0 points and leaves exactly 400
#'   open; it scores 0 here, as in most reprints.
#' - `version = "sofa2"` (Ranzani et al. 2025, Table 2): P/F > 300 0
#'   points, <= 300 1, <= 225 2, <= 150 with advanced ventilatory support
#'   3, <= 75 with advanced ventilatory support or ECMO 4. ECMO for
#'   respiratory failure scores 4 whatever the ratio. Without advanced
#'   support the component is at most 2, unless such support is unavailable
#'   or withheld because of a ceiling of treatment (`ceiling = TRUE`); then
#'   the ratio alone decides. When P/F is missing, S/F may be used if SpO2
#'   is below 98 %: > 300 0, <= 300 1, <= 250 2, <= 200 with support 3,
#'   <= 120 with support or ECMO 4. Advanced ventilatory support means
#'   high-flow nasal oxygen, CPAP, BiPAP, non-invasive or invasive
#'   ventilation.
#'
#' The SOFA-2 rules for S/F, ECMO and the treatment ceiling are taken from
#' the footnotes of Table 2 of the paper; check them against the
#' publication before relying on them in a study.
#'
#' @param pf Numeric. PaO2/FiO2 in mmHg.
#' @param support Logical (or 0/1). Respiratory support (SOFA) or advanced
#'   ventilatory support (SOFA-2).
#' @param version Character. `"sofa"` (default) or `"sofa2"`.
#' @param sf Numeric. SpO2/FiO2, used by SOFA-2 when `pf` is missing.
#' @param spo2 Numeric. SpO2 in percent, needed with `sf`.
#' @param ecmo Logical. ECMO for respiratory failure (SOFA-2).
#' @param ceiling Logical. Advanced support unavailable or withheld because
#'   of a ceiling of treatment (SOFA-2).
#' @return Integer vector, 0 to 4.
#' @references Vincent JL, Moreno R, Takala J, et al. (1996). The SOFA
#'   (Sepsis-related Organ Failure Assessment) score to describe organ
#'   dysfunction/failure. *Intensive Care Medicine* 22(7):707-710.
#'   \doi{10.1007/BF01709751}
#'
#'   Ranzani OT, Singer M, Salluh JIF, et al. (2025). Development and
#'   validation of the Sequential Organ Failure Assessment (SOFA)-2 score.
#'   *JAMA* 334(23):2090-2103. \doi{10.1001/jama.2025.20516}
#' @export
#' @examples
#' sofa_respiratory(pf = c(420, 350, 250, 150, 80), support = TRUE)
#' sofa_respiratory(pf = 150, support = FALSE)
#' sofa_respiratory(pf = c(320, 200, 140, 70), support = TRUE,
#'                  version = "sofa2")
#' sofa_respiratory(sf = 180, spo2 = 94, support = TRUE, version = "sofa2")
sofa_respiratory <- function(pf = NA_real_, support = FALSE,
                             version = c("sofa", "sofa2"), sf = NA_real_,
                             spo2 = NA_real_, ecmo = FALSE, ceiling = FALSE) {
  version <- rlang::arg_match(version)
  check_metric_inputs(pf = pf, sf = sf, spo2 = spo2)
  support <- as_flag(support)
  ecmo <- as_flag(ecmo)
  ceiling <- as_flag(ceiling)
  args <- list(pf = pf, support = support, sf = sf, spo2 = spo2,
               ecmo = ecmo, ceiling = ceiling)
  check_lengths(args)
  n <- common_length(args)
  pf <- rep_len(pf, n); support <- rep_len(support, n)
  check_nonnegative(pf = pf, sf = sf)
  check_spo2_percent(spo2)
  if (version == "sofa") {
    if (any(!is.na(sf)) || any(ecmo, na.rm = TRUE) || any(ceiling, na.rm = TRUE)) {
      cli::cli_warn(c(
        "{.arg sf}, {.arg ecmo} and {.arg ceiling} are used only by {.code version = \"sofa2\"}.",
        "i" = "The original SOFA scores P/F alone; they were ignored."
      ), class = "thoraximagR_warning_input")
    }
    pts <- 4L - findInterval(pf, c(100, 200, 300, 400))
    pts <- ifelse(!support & pts > 2L, 2L, pts)
    return(as.integer(pts))
  }
  sf <- rep_len(sf, n); spo2 <- rep_len(spo2, n)
  ecmo <- rep_len(ecmo, n); ceiling <- rep_len(ceiling, n)
  # Points from P/F; `<=` bands, so count the cut-offs the ratio is at or below.
  pf_pts <- vapply(pf, function(x) sum(x <= c(300, 225, 150, 75)), integer(1))
  sf_ok <- is.na(pf) & !is.na(sf) & !is.na(spo2) & spo2 < 98
  sf_pts <- vapply(sf, function(x) sum(x <= c(300, 250, 200, 120)), integer(1))
  pts <- ifelse(is.na(pf), ifelse(sf_ok, sf_pts, NA_integer_), pf_pts)
  pts <- ifelse(!support & !ceiling & pts > 2L, 2L, pts)
  pts <- ifelse(!is.na(ecmo) & ecmo, 4L, pts)
  as.integer(pts)
}

# Abort if any of the named numeric arguments is negative.
