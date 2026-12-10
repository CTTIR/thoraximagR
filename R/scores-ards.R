#' Oxygenation Indices
#'
#' `pf_ratio()` is the ratio of arterial oxygen partial pressure to the
#' inspired oxygen fraction (Horovitz index), `sf_ratio()` the ratio of
#' pulse-oximetric saturation to the inspired oxygen fraction. Both accept
#' `fio2` as a fraction (0.21-1) or as a percentage (21-100); values above 1
#' are read as percentages.
#'
#' @param pao2 Numeric. Arterial oxygen partial pressure in mmHg (or kPa
#'   with `unit = "kPa"`).
#' @param spo2 Numeric. Pulse-oximetric oxygen saturation in percent.
#' @param fio2 Numeric. Inspired oxygen fraction (0.21-1) or percentage.
#' @param unit Character. Unit of `pao2`: `"mmHg"` (default) or `"kPa"`
#'   (converted with 1 kPa = 7.50062 mmHg). The ratio is always returned
#'   in mmHg.
#' @return Numeric vector; `NA` where an input is missing.
#' @export
#' @examples
#' pf_ratio(pao2 = c(80, 65), fio2 = c(0.4, 60))
#' sf_ratio(spo2 = 94, fio2 = 0.4)
pf_ratio <- function(pao2, fio2, unit = c("mmHg", "kPa")) {
  unit <- rlang::arg_match(unit)
  check_metric_inputs(pao2 = pao2, fio2 = fio2)
  if (unit == "kPa") pao2 <- pao2 * 7.50062
  pao2 / as_fraction(fio2)
}

#' @rdname pf_ratio
#' @export
sf_ratio <- function(spo2, fio2) {
  check_metric_inputs(spo2 = spo2, fio2 = fio2)
  spo2 / as_fraction(fio2)
}

#' ARDS Severity: Berlin and Global Definitions
#'
#' Severity grades of the acute respiratory distress syndrome from the
#' oxygenation index, for patients who already meet the other criteria
#' (timing within one week, bilateral opacities, not fully explained by
#' cardiac failure or fluid overload). Those criteria cannot be derived from
#' numbers and stay the clinician's or reader's call.
#'
#' - `ards_berlin()`: Berlin definition (ARDS Definition Task Force 2012).
#'   With PEEP or CPAP of at least 5 cmH2O: mild 200 < P/F <= 300,
#'   moderate 100 < P/F <= 200, severe P/F <= 100.
#' - `ards_global()`: Global definition (Matthay et al. 2024). Intubated
#'   patients (PEEP >= 5): mild 200 < P/F <= 300 or 235 < S/F <= 315,
#'   moderate 100 < P/F <= 200 or 148 < S/F <= 235, severe P/F <= 100 or
#'   S/F <= 148. Non-intubated patients on high-flow oxygen (>= 30 L/min)
#'   or non-invasive ventilation / CPAP (>= 5 cmH2O): P/F <= 300 or
#'   S/F <= 315 without grading. In resource-limited settings S/F <= 315
#'   alone, with no PEEP or flow minimum. S/F is used only when SpO2 is at
#'   most 97 %. When P/F and S/F are both given, P/F decides.
#'
#' @param pf Numeric. PaO2/FiO2 in mmHg (see [pf_ratio()]).
#' @param peep Numeric. PEEP or CPAP in cmH2O. For `ards_berlin()` values
#'   below 5 give `NA` with a warning, because the definition does not
#'   apply. Default `5`.
#' @param sf Numeric. SpO2/FiO2 (see [sf_ratio()]). Optional.
#' @param spo2 Numeric. SpO2 in percent; needed with `sf` to apply the
#'   97 % rule.
#' @param setting Character. `"intubated"` (default), `"non_intubated"`
#'   or `"resource_limited"`.
#' @param flow Numeric. High-flow oxygen in L/min (non-intubated only).
#' @return Ordered factor. `ards_berlin()`: `"none"`, `"mild"`,
#'   `"moderate"`, `"severe"`. `ards_global()`: the same levels for
#'   intubated patients, `"none"` or `"ARDS"` otherwise.
#' @references ARDS Definition Task Force (2012). Acute respiratory distress
#'   syndrome: the Berlin Definition. *JAMA* 307(23):2526-2533.
#'   \doi{10.1001/jama.2012.5669}
#'
#'   Matthay MA, Arabi Y, Arroliga AC, et al. (2024). A new global
#'   definition of acute respiratory distress syndrome. *American Journal of
#'   Respiratory and Critical Care Medicine* 209(1):37-47.
#'   \doi{10.1164/rccm.202303-0558WS}
#' @export
#' @examples
#' ards_berlin(pf = c(350, 250, 150, 80))
#' ards_global(sf = c(300, 200, 120), spo2 = c(95, 93, 90))
#' ards_global(pf = 250, setting = "non_intubated", flow = 40)
ards_berlin <- function(pf, peep = 5) {
  check_metric_inputs(pf = pf, peep = peep)
  n <- common_length(list(pf, peep))
  pf <- rep_len(pf, n)
  peep <- rep_len(peep, n)
  grade <- cut_ards(pf, c(100, 200, 300))
  low <- !is.na(peep) & peep < 5
  if (any(low)) {
    cli::cli_warn("The Berlin definition needs PEEP or CPAP of at least 5 cmH2O; {sum(low)} value{?s} set to NA.",
                  class = "thoraximagR_warning_input")
    grade[low] <- NA
  }
  grade[is.na(peep)] <- NA
  grade
}

#' @rdname ards_berlin
#' @export
ards_global <- function(pf = NA_real_, sf = NA_real_, spo2 = NA_real_,
                        peep = 5,
                        setting = c("intubated", "non_intubated",
                                    "resource_limited"),
                        flow = NA_real_) {
  setting <- rlang::arg_match(setting)
  n <- common_length(list(pf, sf, spo2, peep, flow))
  pf <- rep_len(as.numeric(pf), n)
  sf <- rep_len(as.numeric(sf), n)
  spo2 <- rep_len(as.numeric(spo2), n)
  peep <- rep_len(as.numeric(peep), n)
  flow <- rep_len(as.numeric(flow), n)
  # S/F counts only when SpO2 <= 97 %
  sf_ok <- !is.na(sf) & !is.na(spo2) & spo2 <= 97
  sf[!sf_ok] <- NA
  if (setting == "intubated") {
    by_pf <- cut_ards(pf, c(100, 200, 300))
    by_sf <- cut_ards(sf, c(148, 235, 315))
    out <- by_pf
    out[is.na(by_pf)] <- by_sf[is.na(by_pf)]
    out[!is.na(peep) & peep < 5] <- NA
    return(out)
  }
  if (setting == "non_intubated") {
    support <- (!is.na(flow) & flow >= 30) | (!is.na(peep) & peep >= 5)
    crit <- ifelse(!is.na(pf), pf <= 300, ifelse(!is.na(sf), sf <= 315, NA))
    crit[!support] <- NA
  } else {
    crit <- ifelse(!is.na(sf), sf <= 315, NA)
  }
  factor(ifelse(crit, "ARDS", "none"), levels = c("none", "ARDS"),
         ordered = TRUE)
}

#' Blast Lung Injury Severity (Pizov Classification)
#'
#' Clinical severity of blast lung injury after Pizov et al. (1999), from the
#' oxygenation index, the chest radiograph and air leak:
#'
#' | Grade | PaO2/FiO2 | Chest radiograph | Air leak |
#' |---|---|---|---|
#' | mild | > 200 | localised infiltrates | no pneumothorax |
#' | moderate | 60-200 | bilateral or unilateral diffuse infiltrates | pneumothorax possible |
#' | severe | < 60 | bilateral diffuse infiltrates | bronchopleural fistula possible |
#'
#' The grade is taken from P/F; the radiographic pattern is used to raise
#' the grade when it is worse than P/F suggests (diffuse infiltrates at
#' least moderate, bilateral diffuse infiltrates with a bronchopleural
#' fistula severe). Blast is one mechanism of thoracic injury; the grading
#' applies to primary blast lung injury.
#'
#' @param pf Numeric. PaO2/FiO2 in mmHg.
#' @param infiltrates Character or `NA`. `"localised"`, `"diffuse"`
#'   (unilateral or bilateral) or `"bilateral_diffuse"`. Optional.
#' @param bronchopleural_fistula Logical. Optional, default `FALSE`.
#' @return Ordered factor with levels `"mild"`, `"moderate"`, `"severe"`.
#' @references Pizov R, Oppenheim-Eden A, Matot I, et al. (1999). Blast lung
#'   injury from an explosion on a civilian bus. *Chest* 115(1):165-172.
#'   \doi{10.1378/chest.115.1.165}
#' @export
#' @examples
#' blast_lung_severity(pf = c(250, 150, 50))
#' blast_lung_severity(pf = 220, infiltrates = "diffuse")
blast_lung_severity <- function(pf, infiltrates = NA_character_,
                                bronchopleural_fistula = FALSE) {
  check_metric_inputs(pf = pf)
  n <- common_length(list(pf, infiltrates, bronchopleural_fistula))
  pf <- rep_len(pf, n)
  infiltrates <- rep_len(as.character(infiltrates), n)
  bpf <- rep_len(as.logical(bronchopleural_fistula), n)
  ok <- is.na(infiltrates) |
    infiltrates %in% c("localised", "diffuse", "bilateral_diffuse")
  if (!all(ok)) {
    cli::cli_abort("{.arg infiltrates} must be {.val localised}, {.val diffuse} or {.val bilateral_diffuse}.",
                   class = "thoraximagR_error_input")
  }
  g <- ifelse(pf > 200, 1L, ifelse(pf >= 60, 2L, 3L))
  g <- ifelse(!is.na(infiltrates) & infiltrates != "localised",
              pmax(g, 2L), g)
  g <- ifelse(!is.na(infiltrates) & infiltrates == "bilateral_diffuse" &
                !is.na(bpf) & bpf, 3L, g)
  factor(c("mild", "moderate", "severe")[g],
         levels = c("mild", "moderate", "severe"), ordered = TRUE)
}

# Internal ----------------------------------------------------------------

# FiO2 as a fraction; values > 1 are percentages.
as_fraction <- function(fio2) {
  out <- ifelse(!is.na(fio2) & fio2 > 1, fio2 / 100, fio2)
  bad <- !is.na(out) & (out < 0.21 - 1e-9 | out > 1)
  if (any(bad)) {
    cli::cli_abort("{.arg fio2} must lie between 0.21 and 1 (or 21 and 100 %).",
                   class = "thoraximagR_error_input")
  }
  out
}

# Grade with upper bounds (severe, moderate, mild] and "none" above.
cut_ards <- function(x, bounds) {
  g <- ifelse(x <= bounds[1], "severe",
       ifelse(x <= bounds[2], "moderate",
       ifelse(x <= bounds[3], "mild", "none")))
  factor(g, levels = c("none", "mild", "moderate", "severe"), ordered = TRUE)
}
