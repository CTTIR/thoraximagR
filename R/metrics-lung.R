#' Lung Aeration Compartments on CT
#'
#' Splits the voxels inside a lung mask into the four aeration compartments
#' of quantitative lung CT by their attenuation and reports the volume and
#' share of each, plus the lung's total volume, gas volume and tissue mass.
#' The default bands are the conventional ones of quantitative lung CT
#' (Gattinoni et al. 2001): hyperinflated -1000 to -900 HU, normally aerated
#' -900 to -500 HU, poorly aerated -500 to -100 HU, non-aerated -100 to +100
#' HU. Poorly and non-aerated lung after blunt chest trauma is the CT
#' substrate of pulmonary contusion, together with atelectasis and
#' aspiration, which attenuation alone cannot tell apart.
#'
#' Gas volume and tissue mass use the usual approximation that a voxel of
#' attenuation HU holds a gas fraction of -HU/1000 (clipped to 0-1) and
#' tissue of density 1 g/mL.
#'
#' @param ct CT image in HU: a `thx_image`, a NIfTI path, or an array (then
#'   `pixdim` is needed).
#' @param lung_mask Lung mask on the same grid; every non-zero voxel counts
#'   as lung. With `by_label = TRUE` each label is reported separately
#'   (e.g. 1 = right, 2 = left lung).
#' @param bands Numeric vector of 5 increasing HU limits. Default
#'   `c(-1000, -900, -500, -100, 100)`.
#' @param by_label Logical. Report each label of `lung_mask` separately.
#'   Default `FALSE`.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per compartment (and label): `label`,
#'   `compartment`, `hu_from`, `hu_to`, `volume_ml`, `percent` (of the lung
#'   volume), plus the attributes `lung_ml`, `gas_ml` and `tissue_g`.
#'   Voxels outside all bands (below -1000 or above +100 HU) are counted in
#'   the lung volume but in no compartment.
#' @references Gattinoni L, Caironi P, Pelosi P, Goodman LR (2001). What has
#'   computed tomography taught us about the acute respiratory distress
#'   syndrome? *American Journal of Respiratory and Critical Care Medicine*
#'   164(9):1701-1711. \doi{10.1164/ajrccm.164.9.2103121}
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' lungs <- thx_example("chest_trauma", "lungs")
#' lung_aeration(ct, lungs)
lung_aeration <- function(ct, lung_mask, bands = c(-1000, -900, -500, -100, 100),
                          by_label = FALSE, pixdim = NULL) {
  if (!is.numeric(bands) || length(bands) != 5L || is.unsorted(bands, strictly = TRUE)) {
    cli::cli_abort("{.arg bands} must be 5 increasing HU values.",
                   class = "thoraximagR_error_input")
  }
  img <- resolve_image(ct, pixdim)
  msk <- resolve_image(lung_mask, pixdim %||% img$pixdim)
  check_same_grid(img, msk)
  vox_ml <- voxel_volume_mm3(img) / 1000
  labs <- if (isTRUE(by_label)) sort(setdiff(unique(as.vector(msk$data)), 0)) else 1L
  comp <- c("hyperinflated", "normally aerated", "poorly aerated", "non-aerated")
  rows <- lapply(labs, function(l) {
    inside <- if (isTRUE(by_label)) msk$data == l else msk$data != 0
    inside[is.na(inside)] <- FALSE
    hu <- img$data[inside]
    lung_ml <- length(hu) * vox_ml
    vols <- vapply(1:4, function(i) {
      lo <- bands[i]
      hi <- bands[i + 1]
      sum(hu >= lo & (if (i < 4) hu < hi else hu <= hi), na.rm = TRUE) * vox_ml
    }, numeric(1))
    gas <- pmin(pmax(-hu / 1000, 0), 1)
    tibble::tibble(
      label = as.integer(l), compartment = comp,
      hu_from = bands[1:4], hu_to = bands[2:5],
      volume_ml = vols,
      percent = if (lung_ml > 0) 100 * vols / lung_ml else NA_real_,
      lung_ml = lung_ml,
      gas_ml = sum(gas, na.rm = TRUE) * vox_ml,
      tissue_g = sum(1 - gas, na.rm = TRUE) * vox_ml
    )
  })
  dplyr::bind_rows(rows)
}

#' Pulmonary Contusion Volume in Percent of Lung Volume
#'
#' The measure behind the CT contusion grades of Wagner et al. (1988) and
#' Miller et al. (2001): contusion volume divided by total lung volume.
#' Two ways are offered, and the result records which one was used:
#'
#' - `method = "mask"`: from a contusion mask (manual or automatic), the
#'   voxels of `contusion` inside the lung mask.
#' - `method = "hu"`: from attenuation, the voxels inside the lung mask
#'   whose HU lies in `hu_range` (default -500 to +100 HU, the poorly and
#'   non-aerated compartments). This is a crude surrogate: it also counts
#'   atelectasis, aspiration and pre-existing disease, and it depends on the
#'   lung mask including consolidated lung. There is no published standard
#'   threshold, so the range must be reported with the result.
#'
#' The lung mask must include the contused, dense lung; masks from tools
#' trained on healthy lungs may leave it out. The lung volume excludes
#' pneumothorax and pleural fluid.
#'
#' @inheritParams lung_aeration
#' @param contusion Contusion mask (for `method = "mask"`): every non-zero
#'   voxel counts, or only `label` if given.
#' @param method Character. `"mask"` or `"hu"`.
#' @param hu_range Numeric of length 2. HU range for `method = "hu"`.
#'   Default `c(-500, 100)`.
#' @param label Optional integer: the contusion label in `contusion`, e.g. 3
#'   for [thx_labels()].
#' @return Tibble with `method`, `hu_from`, `hu_to`, `lung_ml`,
#'   `contusion_ml`, `percent`, `grade_wagner` and `severe_miller`.
#' @seealso [contusion_grade_wagner()], [lung_aeration()]
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' lungs <- thx_example("chest_trauma", "lungs")
#' mask <- thx_example("chest_trauma", "mask")
#' contusion_percent(ct, lungs, mask, method = "mask", label = 3)
#' contusion_percent(ct, lungs, method = "hu")
contusion_percent <- function(ct, lung_mask, contusion = NULL,
                              method = c("mask", "hu"),
                              hu_range = c(-500, 100), label = NULL,
                              pixdim = NULL) {
  method <- rlang::arg_match(method)
  img <- resolve_image(ct, pixdim)
  lung <- resolve_image(lung_mask, pixdim %||% img$pixdim)
  check_same_grid(img, lung)
  vox_ml <- voxel_volume_mm3(img) / 1000
  in_lung <- lung$data != 0
  in_lung[is.na(in_lung)] <- FALSE
  if (method == "mask") {
    if (is.null(contusion)) {
      cli::cli_abort("{.arg contusion} is needed for {.code method = \"mask\"}.",
                     class = "thoraximagR_error_input")
    }
    cm <- resolve_image(contusion, pixdim %||% img$pixdim)
    check_same_grid(img, cm)
    hit <- if (is.null(label)) cm$data != 0 else cm$data == label
    hit[is.na(hit)] <- FALSE
    # contused lung counts as lung even where the lung mask missed it
    in_lung <- in_lung | hit
    hu_from <- NA_real_
    hu_to <- NA_real_
  } else {
    if (!is.numeric(hu_range) || length(hu_range) != 2L || hu_range[1] >= hu_range[2]) {
      cli::cli_abort("{.arg hu_range} must be two increasing HU values.",
                     class = "thoraximagR_error_input")
    }
    hit <- in_lung & img$data >= hu_range[1] & img$data <= hu_range[2]
    hit[is.na(hit)] <- FALSE
    hu_from <- hu_range[1]
    hu_to <- hu_range[2]
  }
  lung_ml <- sum(in_lung) * vox_ml
  cont_ml <- sum(hit & in_lung) * vox_ml
  pct <- if (lung_ml > 0) 100 * cont_ml / lung_ml else NA_real_
  tibble::tibble(
    method = method, hu_from = hu_from, hu_to = hu_to,
    lung_ml = lung_ml, contusion_ml = cont_ml, percent = pct,
    grade_wagner = contusion_grade_wagner(pct),
    severe_miller = contusion_severe_miller(pct)
  )
}

# Internal ----------------------------------------------------------------

check_same_grid <- function(a, b, call = rlang::caller_env()) {
  if (!identical(dim(a$data), dim(b$data))) {
    cli::cli_abort("The images must have the same dimensions.",
                   class = "thoraximagR_error_input", call = call)
  }
  invisible(TRUE)
}
