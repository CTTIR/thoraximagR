#' Rib Fracture Summary, Flail Segments and RibScore
#'
#' Works from a table with one row per fracture site, as a reader records
#' it on CT or as derived from fracture masks. `rib_summary()` gives the
#' counts per patient, `flail_segment()` flags a radiographic flail segment
#' and `ribscore()` computes the RibScore of Chapman et al. (2016): one point
#' for each of six CT criteria, range 0-6:
#'
#' 1. six or more distinct fractured ribs (side and rib number),
#' 2. bilateral rib fractures,
#' 3. flail chest,
#' 4. three or more bicortically displaced fractures,
#' 5. a fracture of the first rib,
#' 6. at least one fracture in each of the anterior, lateral and posterior
#'    areas.
#'
#' A radiographic flail segment is taken as three or more adjacent ribs on
#' one side each broken in two or more places. A clinical flail chest
#' (paradoxical movement) can be passed instead through `flail`.
#'
#' @param fractures Data frame with one row per fracture site and columns
#'   `pat_id`, `side` (`"left"` / `"right"`), `rib` (1-12), `area`
#'   (`"anterior"`, `"lateral"` or `"posterior"`) and, for `ribscore()`,
#'   `displaced`: bicortically displaced, as logical, 0/1, yes/no, or the
#'   CWIS categories of [cwis_displacement()] (only `"displaced"`, no
#'   contact between the fragments, counts). Missing values in `pat_id`,
#'   `side`, `rib` or `area` are an error; a missing `displaced` makes the
#'   displacement criterion `NA` unless three displaced fractures are known
#'   anyway.
#' @param flail Optional. Named logical vector by `pat_id` with a clinical
#'   flail chest; if `NULL` (default) the radiographic definition of
#'   `flail_segment()` is used.
#' @param patients Optional character vector of all patient IDs, so that
#'   patients without fractures get a row with zeros.
#' @return Tibble with one row per patient. `rib_summary()`: `pat_id`,
#'   `n_fractures` (fracture sites), `n_ribs` (fractured ribs),
#'   `n_ribs_left`, `n_ribs_right`, `n_segmental` (ribs broken in two or
#'   more places), `bilateral`, `first_rib`, `all_areas`, `n_displaced`
#'   (`NA` if any displacement is unknown) and `n_displaced_min` (the known
#'   displaced fractures). `flail_segment()`: `pat_id`, `flail_left`,
#'   `flail_right`, `flail`. `ribscore()`: `pat_id`, the six criteria
#'   (logical) and `ribscore`.
#' @references Chapman BC, Herbert B, Rodil M, et al. (2016). RibScore: a
#'   novel radiographic score based on fracture pattern that predicts
#'   pneumonia, respiratory failure, and tracheostomy. *Journal of Trauma
#'   and Acute Care Surgery* 80(1):95-101.
#'   \doi{10.1097/TA.0000000000000867}
#' @export
#' @examples
#' fx <- data.frame(
#'   pat_id = "P1", side = "left", rib = c(4, 4, 5, 5, 6, 6, 1),
#'   area = c("lateral", "anterior", "lateral", "anterior", "lateral",
#'            "anterior", "posterior"),
#'   displaced = c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE, FALSE)
#' )
#' rib_summary(fx)
#' flail_segment(fx)
#' ribscore(fx)
rib_summary <- function(fractures, patients = NULL) {
  fx <- check_fractures(fractures)
  patients <- check_patient_ids(patients)
  ids <- union(patients, unique(fx$pat_id))
  if (!length(ids)) return(tibble::tibble(pat_id = character(), n_fractures = integer(),
    n_ribs = integer(), n_ribs_left = integer(), n_ribs_right = integer(),
    n_segmental = integer(), bilateral = logical(), first_rib = logical(),
    all_areas = logical(), n_displaced = integer(), n_displaced_min = integer()))
  rows <- lapply(ids, function(id) {
    d <- fx[fx$pat_id == id, , drop = FALSE]
    per_rib <- table(paste(d$side, d$rib))
    side_ribs <- function(sd) length(unique(d$rib[d$side == sd]))
    n_disp <- if ("displaced" %in% names(d)) {
      # unknown displacement only matters if it could change the count
      if (anyNA(d$displaced)) NA_integer_ else sum(d$displaced)
    } else {
      NA_integer_
    }
    tibble::tibble(
      pat_id = id,
      n_fractures = nrow(d),
      n_ribs = nrow(unique(d[, c("side", "rib")])),
      n_ribs_left = side_ribs("left"),
      n_ribs_right = side_ribs("right"),
      n_segmental = sum(per_rib >= 2),
      bilateral = all(c("left", "right") %in% d$side),
      first_rib = any(d$rib == 1),
      all_areas = all(c("anterior", "lateral", "posterior") %in% d$area),
      n_displaced = n_disp,
      n_displaced_min = if ("displaced" %in% names(d)) {
        sum(d$displaced, na.rm = TRUE)
      } else {
        NA_integer_
      }
    )
  })
  dplyr::bind_rows(rows)
}

#' @rdname rib_summary
#' @export
flail_segment <- function(fractures, patients = NULL) {
  fx <- check_fractures(fractures)
  patients <- check_patient_ids(patients)
  ids <- union(patients, unique(fx$pat_id))
  if (!length(ids)) return(tibble::tibble(pat_id = character(), flail_left = logical(),
                                         flail_right = logical(), flail = logical()))
  side_flail <- function(d) {
    per_rib <- table(d$rib)
    multi <- sort(as.integer(names(per_rib)[per_rib >= 2]))
    if (length(multi) < 3L) return(FALSE)
    runs <- rle(diff(multi) == 1L)
    any(runs$values & runs$lengths >= 2L)
  }
  rows <- lapply(ids, function(id) {
    d <- fx[fx$pat_id == id, , drop = FALSE]
    l <- side_flail(d[d$side == "left", , drop = FALSE])
    r <- side_flail(d[d$side == "right", , drop = FALSE])
    tibble::tibble(pat_id = id, flail_left = l, flail_right = r,
                   flail = l || r)
  })
  dplyr::bind_rows(rows)
}

#' @rdname rib_summary
#' @export
ribscore <- function(fractures, flail = NULL, patients = NULL) {
  fx <- check_fractures(fractures)
  if (!"displaced" %in% names(fx)) {
    cli::cli_abort("{.arg fractures} needs a logical column {.field displaced}.",
                   class = "thoraximagR_error_input")
  }
  s <- rib_summary(fx, patients)
  fl <- if (is.null(flail)) {
    flail_segment(fx, patients)$flail
  } else {
    if (is.null(names(flail))) {
      cli::cli_abort("{.arg flail} must be named by {.field pat_id}.",
                     class = "thoraximagR_error_input")
    }
    if (anyDuplicated(names(flail))) {
      cli::cli_abort("{.arg flail} must have distinct patient names.",
                     class = "thoraximagR_error_input")
    }
    unname(as_flag(flail[s$pat_id]))
  }
  out <- tibble::tibble(
    pat_id = s$pat_id,
    six_or_more = s$n_ribs >= 6,
    bilateral = s$bilateral,
    flail = fl,
    three_displaced = ifelse(s$n_displaced_min >= 3, TRUE, s$n_displaced >= 3),
    first_rib = s$first_rib,
    all_areas = s$all_areas
  )
  out$ribscore <- as.integer(rowSums(out[, -1]))
  out
}

#' Pulmonary Contusion Grade from CT Volume
#'
#' Grades pulmonary contusion from its CT volume as a percentage of total
#' lung volume (see [contusion_percent()]):
#'
#' - `contusion_grade_wagner()`: grade I < 18 %, grade II 18-28 %, grade
#'   III > 28 % of lung volume (Wagner et al. 1988; ventilation was never,
#'   sometimes and always needed).
#' - `contusion_severe_miller()`: severe contusion at 20 % or more (Miller
#'   et al. 2001), the threshold for a high risk of ARDS.
#'
#' @param percent Numeric. Contusion volume in percent of lung volume.
#' @return `contusion_grade_wagner()`: ordered factor `"I"`, `"II"`,
#'   `"III"`. `contusion_severe_miller()`: logical.
#' @references Wagner RB, Crawford WO, Schimpf PP, Jamieson PM, Rao KC
#'   (1988). Quantitation and pattern of parenchymal lung injury in blunt
#'   chest trauma: diagnostic and therapeutic implications. *Journal of
#'   Computed Tomography* 12(4):270-281. \doi{10.1016/0149-936X(88)90084-7}
#'
#'   Miller PR, Croce MA, Bee TK, et al. (2001). ARDS after pulmonary
#'   contusion: accurate measurement of contusion volume identifies high-risk
#'   patients. *Journal of Trauma* 51(2):223-230.
#'   \doi{10.1097/00005373-200108000-00003}
#' @export
#' @examples
#' contusion_grade_wagner(c(5, 18, 28, 35))
#' contusion_severe_miller(c(12, 20, 31))
contusion_grade_wagner <- function(percent) {
  check_metric_inputs(percent = percent)
  check_percent(percent)
  g <- ifelse(percent < 18, "I", ifelse(percent <= 28, "II", "III"))
  factor(g, levels = c("I", "II", "III"), ordered = TRUE)
}

#' @rdname contusion_grade_wagner
#' @export
contusion_severe_miller <- function(percent) {
  check_metric_inputs(percent = percent)
  check_percent(percent)
  percent >= 20
}

# Internal ----------------------------------------------------------------

check_patient_ids <- function(patients) {
  if (is.null(patients)) return(NULL)
  patients <- trimws(as.character(patients))
  if (anyNA(patients) || any(!nzchar(patients))) {
    cli::cli_abort("{.arg patients} must contain nonempty, nonmissing identifiers.",
                   class = "thoraximagR_error_input")
  }
  unique(patients)
}

check_fractures <- function(fractures, call = rlang::caller_env()) {
  need <- c("pat_id", "side", "rib", "area")
  if (!is.data.frame(fractures) || !all(need %in% names(fractures))) {
    cli::cli_abort("{.arg fractures} must be a data frame with columns {.field {need}}.",
                   class = "thoraximagR_error_input", call = call)
  }
  fx <- fractures
  has_na <- vapply(need, function(n) anyNA(fx[[n]]), logical(1))
  if (any(has_na)) {
    cli::cli_abort(c(
      "{.arg fractures} has missing values in {.field {need[has_na]}}.",
      "i" = "Every fracture site needs a patient, side, rib and area."
    ), class = "thoraximagR_error_input", call = call)
  }
  fx$side <- tolower(trimws(as.character(fx$side)))
  fx$area <- tolower(trimws(as.character(fx$area)))
  if (!all(fx$side %in% c("left", "right"))) {
    cli::cli_abort("{.field side} must be {.val left} or {.val right}.",
                   class = "thoraximagR_error_input", call = call)
  }
  if (!all(fx$area %in% c("anterior", "lateral", "posterior"))) {
    cli::cli_abort("{.field area} must be {.val anterior}, {.val lateral} or {.val posterior}.",
                   class = "thoraximagR_error_input", call = call)
  }
  if (!all(fx$rib %in% 1:12)) {
    cli::cli_abort("{.field rib} must be a whole number from 1 to 12.",
                   class = "thoraximagR_error_input", call = call)
  }
  fx$pat_id <- trimws(as.character(fx$pat_id))
  if (any(!nzchar(fx$pat_id))) {
    cli::cli_abort("Patient identifiers must not be empty.",
                   class = "thoraximagR_error_input", call = call)
  }
  fx$rib <- as.integer(fx$rib)
  if ("displaced" %in% names(fx)) {
    fx$displaced <- as_displaced(fx$displaced, arg = "displaced", call = call)
  }
  fx
}

check_percent <- function(x, call = rlang::caller_env()) {
  if (any(!is.na(x) & (x < 0 | x > 100))) {
    cli::cli_abort("Percentages must lie between 0 and 100.",
                   class = "thoraximagR_error_input", call = call)
  }
}

#' Rib Fracture Displacement by the CWIS Taxonomy
#'
#' Displacement category of a rib fracture in the taxonomy of the Chest
#' Wall Injury Society (Edwards et al. 2020), from the share of cortical
#' contact between the fragments: undisplaced with at least 90 % contact,
#' displaced with no contact, offset in between.
#'
#' @param contact_percent Numeric. Cortical contact in percent (0-100).
#' @return Ordered factor: `"undisplaced"`, `"offset"`, `"displaced"`.
#' @references Edwards JG, Clarke P, Pieracci FM, et al. (2020). Taxonomy
#'   of multiple rib fractures: results of the Chest Wall Injury Society
#'   international consensus survey. *Journal of Trauma and Acute Care
#'   Surgery* 88(2):e40-e45. \doi{10.1097/TA.0000000000002282}
#' @export
#' @examples
#' cwis_displacement(c(100, 90, 50, 0))
cwis_displacement <- function(contact_percent) {
  check_metric_inputs(contact_percent = contact_percent)
  check_percent(contact_percent)
  out <- ifelse(contact_percent >= 90, "undisplaced",
                ifelse(contact_percent > 0, "offset", "displaced"))
  factor(out, levels = c("undisplaced", "offset", "displaced"), ordered = TRUE)
}
