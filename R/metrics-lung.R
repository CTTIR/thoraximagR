#' Lung Aeration Compartments on CT
#'
#' Splits the voxels inside a lung mask into the four aeration compartments
#' of quantitative lung CT by their attenuation and reports the volume and
#' share of each, with the lung's total volume, gas volume and tissue mass.
#' The default bands are the conventional ones of quantitative lung CT
#' (Gattinoni et al. 2001): hyperinflated up to -900 HU, normally aerated
#' -900 to -500 HU, poorly aerated -500 to -100 HU, non-aerated -100 to
#' +100 HU. Voxels below -1000 HU (air and noise; CT air reads down to about
#' -1024 HU) count as hyperinflated. Poorly and non-aerated lung after blunt
#' chest trauma is the CT substrate of pulmonary contusion, together with
#' atelectasis and aspiration, which attenuation alone cannot tell apart.
#'
#' Gas volume and tissue mass use the usual approximation that a voxel of
#' attenuation HU holds a gas fraction of -HU/1000 (clipped to 0-1) and
#' tissue of density 1 g/mL.
#'
#' @param ct CT image in HU: a `thx_image`, a NIfTI path, or an array (then
#'   `pixdim` is needed).
#' @param lung_mask Lung mask on the same physical grid (dimensions and
#'   voxel-to-world matrix) as `ct`; a plain array takes the grid of `ct`.
#'   Integer values; every non-zero voxel counts as lung. With
#'   `by_label = TRUE` each label is reported separately.
#' @param bands Numeric vector of 5 increasing HU limits; the first may be
#'   `-Inf`. Default `c(-Inf, -900, -500, -100, 100)`.
#' @param by_label Logical. Report each label of `lung_mask` separately.
#'   Default `FALSE`.
#' @param labels Tibble with `label` and `name` used to name the lungs with
#'   `by_label = TRUE`. Default [thx_labels()] scheme `"lungs"` (1 right,
#'   2 left).
#' @param pixdim Numeric vector of length 3 (mm), for a plain array `ct`.
#' @return Tibble with one row per compartment (and lung): `label` (`NA`
#'   for both lungs together), `lung` (`"both"` or the label name),
#'   `compartment`, `hu_from`, `hu_to`, `volume_ml`, `percent` (of the lung
#'   volume), and the per-lung totals `lung_ml`, `gas_ml`, `tissue_g` and
#'   `outside_ml` (finite voxels outside the requested bands), `measured_ml`
#'   (finite CT values) and `missing_ml` (non-finite CT values). The
#'   denominator `lung_ml` includes every labelled voxel, including missing
#'   attenuation. Compartments, outside and missing volumes sum to lung volume.
#' @references Gattinoni L, Caironi P, Pelosi P, Goodman LR (2001). What has
#'   computed tomography taught us about the acute respiratory distress
#'   syndrome? *American Journal of Respiratory and Critical Care Medicine*
#'   164(9):1701-1711. \doi{10.1164/ajrccm.164.9.2103121}
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' lungs <- thx_example("chest_trauma", "lungs")
#' lung_aeration(ct, lungs)
#' lung_aeration(ct, lungs, by_label = TRUE)
lung_aeration <- function(ct, lung_mask, bands = c(-Inf, -900, -500, -100, 100),
                          by_label = FALSE, labels = thx_labels("lungs"),
                          pixdim = NULL) {
  if (!is.numeric(bands) || length(bands) != 5L || anyNA(bands) ||
      is.unsorted(bands, strictly = TRUE) || any(is.infinite(bands[2:5]))) {
    cli::cli_abort("{.arg bands} must be 5 increasing HU values (the first may be -Inf).",
                   class = "thoraximagR_error_input")
  }
  img <- resolve_image(ct, pixdim)
  msk <- resolve_paired_image(lung_mask, img, arg = "lung_mask")
  check_label_map(msk$data, "lung_mask")
  check_labels(labels)
  vox_ml <- voxel_volume_mm3(img) / 1000
  comp <- c("hyperinflated", "normally aerated", "poorly aerated", "non-aerated")
  labs <- if (isTRUE(by_label)) sort(setdiff(unique(as.vector(msk$data)), c(0, NA))) else NA
  rows <- lapply(labs, function(l) {
    inside <- if (is.na(l)) msk$data != 0 else msk$data == l
    inside[is.na(inside)] <- FALSE
    all_hu <- img$data[inside]
    hu <- all_hu[is.finite(all_hu)]
    lung_ml <- length(all_hu) * vox_ml
    bin <- findInterval(hu, bands[2:4]) + 1L
    vols <- vapply(1:4, function(i) {
      sum(bin == i & hu >= bands[1] & hu <= bands[5]) * vox_ml
    }, numeric(1))
    gas <- pmin(pmax(-hu / 1000, 0), 1)
    tibble::tibble(
      label = as.integer(l),
      lung = if (is.na(l)) "both" else lung_name(l, labels),
      compartment = comp,
      hu_from = bands[1:4], hu_to = bands[2:5],
      volume_ml = vols,
      percent = if (lung_ml > 0) 100 * vols / lung_ml else NA_real_,
      lung_ml = lung_ml,
      gas_ml = sum(gas) * vox_ml,
      tissue_g = sum(1 - gas) * vox_ml,
      outside_ml = sum(hu < bands[1] | hu > bands[5]) * vox_ml,
      measured_ml = length(hu) * vox_ml,
      missing_ml = sum(!is.finite(all_hu)) * vox_ml
    )
  })
  if (!length(rows)) {
    return(tibble::tibble(label = integer(), lung = character(),
                          compartment = character(), hu_from = numeric(),
                          hu_to = numeric(), volume_ml = numeric(),
                          percent = numeric(), lung_ml = numeric(),
                          gas_ml = numeric(), tissue_g = numeric(),
                          outside_ml = numeric(), measured_ml = numeric(),
                          missing_ml = numeric()))
  }
  dplyr::bind_rows(rows)
}

#' Pulmonary Contusion Volume in Percent of Lung Volume
#'
#' The measure behind the CT contusion grades of Wagner et al. (1988) and
#' Miller et al. (2001): contusion volume divided by total lung volume.
#' Two ways are offered, and the result records which one was used:
#'
#' - `method = "mask"`: from a contusion mask (manual or automatic), the
#'   voxels of `label` in `contusion`. A mask with a single non-zero value
#'   needs no `label`; a label map with several classes (such as
#'   [thx_labels()], where contusion is 3) needs it.
#' - `method = "hu"`: from attenuation, the voxels inside the lung mask
#'   whose HU lies in `hu_range` (default -500 to +100 HU, the poorly and
#'   non-aerated compartments). This is a crude surrogate: it also counts
#'   atelectasis, aspiration and pre-existing disease, and it depends on the
#'   lung mask including consolidated lung. There is no published standard
#'   threshold, so the range must be reported with the result.
#'
#' The lung mask must include the contused, dense lung; masks from tools
#' trained on healthy lungs may leave it out. With `method = "mask"`,
#' contusion voxels outside the lung mask are added to the lung volume. The
#' lung volume excludes pneumothorax and pleural fluid.
#'
#' @inheritParams lung_aeration
#' @param contusion Contusion mask or label map (for `method = "mask"`) on
#'   the grid of `ct`.
#' @param method Character. `"mask"` or `"hu"`.
#' @param hu_range Numeric of length 2. HU range for `method = "hu"`.
#'   Default `c(-500, 100)`.
#' @param label Integer: the contusion label in `contusion`. Needed when
#'   `contusion` holds more than one non-zero value.
#' @param by_label Logical. Report each lung of `lung_mask` separately
#'   (the percent of that lung), plus both lungs together. Default `FALSE`.
#' @return Tibble with `lung` (`"both"` or the lung name), `method`,
#'   `hu_from`, `hu_to`, `lung_ml`, `contusion_ml`, `percent`,
#'   `missing_ml`, `grade_wagner` and `severe_miller`. `contusion_ml` is the
#'   observed positive volume. If attenuation (HU method) or contusion labels
#'   (mask method) are missing inside the lung, `percent` and grades are
#'   `NA`, rather than treating unknown voxels as uninjured. The grades are
#'   defined for both lungs together.
#' @seealso [contusion_grade_wagner()], [lung_aeration()]
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' lungs <- thx_example("chest_trauma", "lungs")
#' mask <- thx_example("chest_trauma", "mask")
#' contusion_percent(ct, lungs, mask, label = 3)
#' contusion_percent(ct, lungs, mask, label = 3, by_label = TRUE)
#' contusion_percent(ct, lungs, method = "hu")
contusion_percent <- function(ct, lung_mask, contusion = NULL,
                              method = c("mask", "hu"),
                              hu_range = c(-500, 100), label = NULL,
                              by_label = FALSE, labels = thx_labels("lungs"),
                              pixdim = NULL) {
  method <- rlang::arg_match(method)
  img <- resolve_image(ct, pixdim)
  lung <- resolve_paired_image(lung_mask, img, arg = "lung_mask")
  check_label_map(lung$data, "lung_mask")
  check_labels(labels)
  vox_ml <- voxel_volume_mm3(img) / 1000
  lung_lab <- lung$data
  lung_lab[is.na(lung_lab)] <- 0
  if (method == "mask") {
    if (is.null(contusion)) {
      cli::cli_abort("{.arg contusion} is needed for {.code method = \"mask\"}.",
                     class = "thoraximagR_error_input")
    }
    cm <- resolve_paired_image(contusion, img, arg = "contusion")
    check_label_map(cm$data, "contusion")
    unknown <- is.na(cm$data)
    values <- setdiff(unique(as.vector(cm$data)), c(0, NA))
    if (is.null(label)) {
      if (length(values) > 1L) {
        cli::cli_abort(c(
          "{.arg contusion} holds several labels ({.val {sort(values)}}); give {.arg label}.",
          "i" = "In the {.fn thx_labels} scheme contusion is {.code label = 3}."
        ), class = "thoraximagR_error_input")
      }
      hit <- cm$data != 0
    } else {
      if (!is.numeric(label) || length(label) != 1L || !is.finite(label) ||
          label <= 0 || label != floor(label)) {
        cli::cli_abort("{.arg label} must be one positive whole number.", class = "thoraximagR_error_input")
      }
      hit <- cm$data == label
    }
    hit[is.na(hit)] <- FALSE
    hu_from <- NA_real_
    hu_to <- NA_real_
  } else {
    if (!is.numeric(hu_range) || length(hu_range) != 2L || any(!is.finite(hu_range)) ||
        hu_range[1] >= hu_range[2]) {
      cli::cli_abort("{.arg hu_range} must be two increasing HU values.",
                     class = "thoraximagR_error_input")
    }
    hit <- lung_lab != 0 & img$data >= hu_range[1] & img$data <= hu_range[2]
    unknown <- !is.finite(img$data)
    hit[unknown] <- FALSE
    hit[is.na(hit)] <- FALSE
    hu_from <- hu_range[1]
    hu_to <- hu_range[2]
  }
  row <- function(in_lung, name) {
    lung_ml <- sum(in_lung) * vox_ml
    cont_ml <- sum(hit & in_lung) * vox_ml
    missing_ml <- sum(unknown & in_lung) * vox_ml
    pct <- if (lung_ml > 0 && missing_ml == 0) 100 * cont_ml / lung_ml else NA_real_
    tibble::tibble(
      lung = name, method = method, hu_from = hu_from, hu_to = hu_to,
      lung_ml = lung_ml, contusion_ml = cont_ml, percent = pct,
      missing_ml = missing_ml,
      grade_wagner = contusion_grade_wagner(if (name == "both") pct else NA_real_),
      severe_miller = contusion_severe_miller(if (name == "both") pct else NA_real_)
    )
  }
  # Contused lung counts as lung even where the lung mask missed it.
  both <- lung_lab != 0 | (method == "mask" & hit)
  out <- row(both, "both")
  if (isTRUE(by_label)) {
    labs <- sort(setdiff(unique(as.vector(lung_lab)), 0))
    out <- dplyr::bind_rows(out, lapply(labs, function(l) row(lung_lab == l, lung_name(l, labels))))
  }
  out
}

# Internal ----------------------------------------------------------------

lung_name <- function(l, labels) {
  nm <- labels$name[match(l, labels$label)]
  if (length(nm) && !is.na(nm)) nm else as.character(l)
}

# Abort unless a mask holds whole numbers (no interpolated values).
check_label_map <- function(x, arg, call = rlang::caller_env()) {
  # Native integer/logical masks cannot contain fractions or infinities.
  # Avoid several full-volume copies for routine medical label maps.
  invalid <- if (is.integer(x) || is.logical(x)) {
    any(x < 0, na.rm = TRUE)
  } else {
    v <- x[!is.na(x)]
    any(!is.finite(v) | v != floor(v) | v < 0)
  }
  if (invalid) {
    cli::cli_abort(c(
      "{.arg {arg}} must hold whole non-negative label values.",
      "i" = "Masks resampled with linear interpolation hold fractions; resample labels by nearest neighbour."
    ), class = "thoraximagR_error_input", call = call)
  }
  invisible(TRUE)
}
