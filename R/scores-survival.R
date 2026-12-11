#' Revised Trauma Score and TRISS
#'
#' `rts()` gives the Revised Trauma Score of Champion et al. (1989), the
#' weighted sum 0.9368 GCS + 0.7326 SBP + 0.2908 RR of the coded values
#' below (range 0 to 7.8408), or with `coded = TRUE` the coded values
#' themselves.
#'
#' | Code | GCS | Systolic BP (mmHg) | Respiratory rate (/min) |
#' |---|---|---|---|
#' | 4 | 13-15 | > 89 | 10-29 |
#' | 3 | 9-12 | 76-89 | > 29 |
#' | 2 | 6-8 | 50-75 | 6-9 |
#' | 1 | 4-5 | 1-49 | 1-5 |
#' | 0 | 3 | 0 | 0 |
#'
#' `triss()` gives the probability of survival of the TRISS method (Boyd et
#' al. 1987), \eqn{P_s = 1 / (1 + e^{-b})} with
#' \eqn{b = b_0 + b_1 \mathrm{RTS} + b_2 \mathrm{ISS} + b_3 \mathrm{AgeIndex}},
#' where the age index is 1 from 55 years on. Coefficient sets are named
#' explicitly: the early MTOS weights (`"mtos1987"`, default), Champion
#' 1990 (`"champion1990"`) and the revised 1995 set (`"revised1995"`).
#' The former name `"mtos1990"` is a deprecated alias for the early weights;
#' it does not select the distinct Champion 1990 coefficients.
#'
#' | Set | Mechanism | b0 | b1 | b2 | b3 |
#' |---|---|---|---|---|---|
#' | mtos1987 | blunt | -1.2470 | 0.9544 | -0.0768 | -1.9052 |
#' | mtos1987 | penetrating | -0.6029 | 1.1430 | -0.1516 | -2.6676 |
#' | champion1990 | blunt | -1.3054 | 0.9756 | -0.0807 | -1.9829 |
#' | champion1990 | penetrating | -1.8973 | 1.0069 | -0.0885 | -1.1422 |
#' | revised1995 | blunt | -0.4499 | 0.8085 | -0.0835 | -1.7430 |
#' | revised1995 | penetrating | -2.5355 | 0.9934 | -0.0651 | -1.1360 |
#'
#' Patients younger than 15 years get the blunt coefficients whatever the
#' mechanism. The coefficients were taken from reprints of the original
#' tables; other sets (such as the 2010 NTDB revision) can be given as a
#' named vector `c(b0 =, b1 =, b2 =, b3 =)`.
#'
#' @param gcs Numeric. Glasgow Coma Scale, 3-15.
#' @param sbp Numeric. Systolic blood pressure in mmHg.
#' @param rr Numeric. Respiratory rate per minute.
#' @param coded Logical. Return the coded values (a tibble) instead of the
#'   score. Default `FALSE`.
#' @param rts_value Numeric. Revised Trauma Score (see `rts()`).
#' @param iss_value Numeric. Injury Severity Score (see [iss()]).
#' @param age Numeric. Age in years.
#' @param mechanism Character. `"blunt"` or `"penetrating"`.
#' @param coefficients `"mtos1987"`, `"champion1990"`, `"revised1995"` or a named numeric
#'   vector with `b0`, `b1`, `b2`, `b3`.
#' @return `rts()`: numeric vector (or a tibble of codes). `triss()`:
#'   numeric vector of survival probabilities.
#' @references Champion HR, Sacco WJ, Copes WS, et al. (1989). A revision
#'   of the Trauma Score. *Journal of Trauma* 29(5):623-629.
#'   \doi{10.1097/00005373-198905000-00017}
#'
#'   Boyd CR, Tolson MA, Copes WS (1987). Evaluating trauma care: the TRISS
#'   method. *Journal of Trauma* 27(4):370-378.
#'
#'   Champion HR, Copes WS, Sacco WJ, et al. (1990). The Major Trauma
#'   Outcome Study: establishing national norms for trauma care. *Journal of
#'   Trauma* 30(11):1356-1365. (Coefficients `"champion1990"`.)
#'
#'   Champion HR, Sacco WJ, Copes WS (1995). Injury severity scoring again.
#'   *Journal of Trauma* 38(1):94-95. \doi{10.1097/00005373-199501000-00024}
#'   (Coefficients `"revised1995"`.)
#' @export
#' @examples
#' r <- rts(gcs = c(15, 8), sbp = c(120, 70), rr = c(16, 32))
#' r
#' rts(gcs = 8, sbp = 70, rr = 32, coded = TRUE)
#' triss(r, iss_value = c(9, 34), age = c(30, 70))
#' triss(r, iss_value = c(9, 34), age = c(30, 70),
#'       mechanism = "penetrating", coefficients = "revised1995")
rts <- function(gcs, sbp, rr, coded = FALSE) {
  check_metric_inputs(gcs = gcs, sbp = sbp, rr = rr)
  check_nonnegative(sbp = sbp, rr = rr)
  if (any(gcs < 3 | gcs > 15, na.rm = TRUE)) {
    cli::cli_abort("{.arg gcs} must be between 3 and 15.",
                   class = "thoraximagR_error_input")
  }
  n <- common_length(list(gcs, sbp, rr))
  c_gcs <- rep_len(findInterval(gcs, c(4, 6, 9, 13)), n)
  c_sbp <- rep_len(findInterval(sbp, c(0, 49, 75, 89), left.open = TRUE), n)
  c_rr <- rep_len(c(0L, 1L, 2L, 4L, 3L)[findInterval(rr, c(0, 5, 9, 29),
                                                     left.open = TRUE) + 1L], n)
  if (isTRUE(coded)) {
    return(tibble::tibble(gcs = c_gcs, sbp = c_sbp, rr = c_rr))
  }
  0.9368 * c_gcs + 0.7326 * c_sbp + 0.2908 * c_rr
}

#' @rdname rts
#' @export
triss <- function(rts_value, iss_value, age, mechanism = "blunt",
                  coefficients = "mtos1987") {
  check_metric_inputs(rts_value = rts_value, iss_value = iss_value, age = age)
  check_nonnegative(rts_value = rts_value, iss_value = iss_value, age = age)
  if (any(rts_value > 7.8409, na.rm = TRUE) || any(iss_value > 75, na.rm = TRUE)) {
    cli::cli_abort(c(
      "{.arg rts_value} must be at most 7.8408 and {.arg iss_value} at most 75.",
      "i" = "Pass the weighted RTS from {.fn rts}, not the sum of coded values."
    ), class = "thoraximagR_error_input")
  }
  mechanism <- as_level(mechanism, c("blunt", "penetrating"))
  check_lengths(list(rts_value = rts_value, iss_value = iss_value, age = age,
                     mechanism = mechanism))
  sets <- list(
    mtos1987 = list(blunt = c(-1.2470, 0.9544, -0.0768, -1.9052),
                    penetrating = c(-0.6029, 1.1430, -0.1516, -2.6676)),
    champion1990 = list(blunt = c(-1.3054, 0.9756, -0.0807, -1.9829),
                        penetrating = c(-1.8973, 1.0069, -0.0885, -1.1422)),
    revised1995 = list(blunt = c(-0.4499, 0.8085, -0.0835, -1.7430),
                       penetrating = c(-2.5355, 0.9934, -0.0651, -1.1360))
  )
  n <- common_length(list(rts_value, iss_value, age, mechanism))
  if (!n) return(numeric())
  age <- rep_len(age, n); mechanism <- rep_len(mechanism, n)
  if (is.numeric(coefficients)) {
    if (length(coefficients) != 4L || any(!is.finite(coefficients)) ||
        !setequal(names(coefficients), c("b0", "b1", "b2", "b3"))) {
      cli::cli_abort("{.arg coefficients} must be named {.val {c('b0', 'b1', 'b2', 'b3')}}.",
                     class = "thoraximagR_error_input")
    }
    b <- matrix(coefficients[c("b0", "b1", "b2", "b3")], n, 4, byrow = TRUE)
  } else {
    if (identical(coefficients, "mtos1990")) {
      cli::cli_warn("{.val mtos1990} is a deprecated name for early MTOS weights; use {.val mtos1987} or explicitly select {.val champion1990}.",
                    class = "thoraximagR_warning_input")
      coefficients <- "mtos1987"
    }
    coefficients <- rlang::arg_match(coefficients, names(sets))
    mech <- ifelse(!is.na(age) & age < 15, "blunt", mechanism)
    b <- t(vapply(mech, function(m) {
      if (is.na(m)) rep(NA_real_, 4) else sets[[coefficients]][[m]]
    }, numeric(4)))
  }
  lp <- b[, 1] + b[, 2] * rts_value + b[, 3] * iss_value +
    b[, 4] * as.numeric(age >= 55)
  unname(1 / (1 + exp(-lp)))
}
