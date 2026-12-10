#' Injury Severity Score and New Injury Severity Score
#'
#' `iss()` computes the Injury Severity Score (Baker et al. 1974) from the
#' highest Abbreviated Injury Scale (AIS) severity in each of the six ISS
#' body regions: the sum of the squares of the three highest regional
#' maxima. `niss()` computes the New Injury Severity Score (Osler et al.
#' 1997) from the severities of all injuries regardless of region: the sum
#' of the squares of the three highest. An AIS of 6 sets either score to
#' 75.
#'
#' AIS codes and their dictionary are copyrighted by the Association for
#' the Advancement of Automotive Medicine and are not part of this package;
#' the functions take severities (the digit after the point), which the
#' user codes or derives, for example with the 'icdpicr2' package.
#' AIS 9 (unknown severity) gives `NA`.
#'
#' @param data Data frame with one row per patient. For `iss()` it holds
#'   six columns with the highest AIS severity per ISS region (0 or `NA`
#'   for an uninjured region). For `niss()` it holds any number of columns
#'   with the severities of individual injuries (`NA` for unused slots).
#' @param regions Character. The six region columns of `data` for `iss()`.
#'   Default `c("head_neck", "face", "chest", "abdomen", "extremities",
#'   "external")`.
#' @param injuries Character. Injury columns for `niss()`. Default: all
#'   columns of `data`.
#' @return Integer vector, one value per row.
#' @references Baker SP, O'Neill B, Haddon W Jr, Long WB (1974). The injury
#'   severity score: a method for describing patients with multiple injuries
#'   and evaluating emergency care. *Journal of Trauma* 14(3):187-196.
#'
#'   Osler T, Baker SP, Long W (1997). A modification of the injury severity
#'   score that both improves accuracy and simplifies scoring. *Journal of
#'   Trauma* 43(6):922-926. \doi{10.1097/00005373-199712000-00009}
#' @export
#' @examples
#' pts <- data.frame(head_neck = c(0, 3), face = c(1, 0), chest = c(4, 3),
#'                   abdomen = c(2, 0), extremities = c(3, 2),
#'                   external = c(1, 1))
#' iss(pts)
#'
#' inj <- data.frame(a1 = c(4, 3), a2 = c(3, 3), a3 = c(2, 2), a4 = c(1, NA))
#' niss(inj)
iss <- function(data, regions = c("head_neck", "face", "chest", "abdomen",
                                  "extremities", "external")) {
  if (length(regions) != 6L) {
    cli::cli_abort("{.arg regions} must name the six ISS body regions.",
                   class = "thoraximagR_error_input")
  }
  m <- ais_matrix(data, regions)
  sum_top3(m)
}

#' @rdname iss
#' @export
niss <- function(data, injuries = names(data)) {
  m <- ais_matrix(data, injuries)
  sum_top3(m)
}

# Internal ----------------------------------------------------------------

ais_matrix <- function(data, cols, call = rlang::caller_env()) {
  if (!is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame.",
                   class = "thoraximagR_error_input", call = call)
  }
  missing <- setdiff(cols, names(data))
  if (length(missing)) {
    cli::cli_abort("Column{?s} {.field {missing}} not found in {.arg data}.",
                   class = "thoraximagR_error_input", call = call)
  }
  m <- as.matrix(data[, cols, drop = FALSE])
  storage.mode(m) <- "double"
  bad <- !is.na(m) & !(m %in% c(0:6, 9))
  if (any(bad)) {
    cli::cli_abort("AIS severities must be 0 to 6 or 9 (unknown).",
                   class = "thoraximagR_error_input", call = call)
  }
  m
}

sum_top3 <- function(m) {
  out <- apply(m, 1L, function(r) {
    if (any(r == 9, na.rm = TRUE)) return(NA_integer_)
    r <- r[!is.na(r)]
    if (any(r == 6)) return(75L)
    as.integer(sum(utils::head(sort(r, decreasing = TRUE), 3L)^2))
  })
  as.integer(out)
}
