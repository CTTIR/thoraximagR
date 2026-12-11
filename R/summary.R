#' Lung Attenuation Summary
#'
#' Descriptive lung density measures on the original CT grid. These are
#' measurements, not diagnoses of emphysema or contusion. Missing CT values
#' are counted explicitly. With a five-lobe mask, use `by_label = TRUE`
#' and `labels = thx_labels("lobes")` for one row per lobe.
#'
#' @inheritParams lung_aeration
#' @return Tibble with `label`, `lung`, `lung_ml`, `measured_ml`,
#'   `missing_ml`, `mean_hu`, `sd_hu`, `median_hu` and `perc15_hu`.
#'   Quantiles use R's type-7 definition. All density summaries are `NA`
#'   when no finite attenuation is available.
#' @export
#' @examples
#' lung_density(thx_example(), thx_example(what = "lungs"), by_label = TRUE)
lung_density <- function(ct, lung_mask, by_label = FALSE,
                         labels = thx_labels("lungs"), pixdim = NULL) {
  img <- resolve_image(ct, pixdim)
  m <- resolve_paired_image(lung_mask, img, "lung_mask")
  check_label_map(m$data, "lung_mask")
  check_labels(labels)
  ids <- if (isTRUE(by_label)) sort(setdiff(unique(as.vector(m$data)), c(0, NA))) else NA
  voxel_ml <- voxel_volume_mm3(img) / 1000
  rows <- lapply(ids, function(id) {
    inside <- if (is.na(id)) m$data > 0 else m$data == id
    all <- img$data[!is.na(inside) & inside]
    hu <- all[is.finite(all)]
    tibble::tibble(label = as.integer(id), lung = if (is.na(id)) "both" else lung_name(id, labels),
      lung_ml = length(all) * voxel_ml, measured_ml = length(hu) * voxel_ml,
      missing_ml = sum(!is.finite(all)) * voxel_ml,
      mean_hu = if (length(hu)) mean(hu) else NA_real_,
      sd_hu = if (length(hu) > 1) stats::sd(hu) else NA_real_,
      median_hu = if (length(hu)) stats::median(hu) else NA_real_,
      perc15_hu = if (length(hu)) unname(stats::quantile(hu, .15)) else NA_real_)
  })
  if (!length(rows)) return(tibble::tibble(label = integer(), lung = character(),
    lung_ml = numeric(), measured_ml = numeric(), missing_ml = numeric(),
    mean_hu = numeric(), sd_hu = numeric(), median_hu = numeric(), perc15_hu = numeric()))
  dplyr::bind_rows(rows)
}

#' One-Scan Thoracic Imaging Summary
#'
#' Combines quantitative lung CT, labelled injury volumes and an optional
#' fracture table into one row per scan. Use `dplyr::bind_rows()` on a list
#' of scan summaries for a cohort. Missing inputs remain missing: an
#' omitted injury mask or fracture table does not mean no injury.
#'
#' A mask describes the labels supplied by the reader or segmenter; the
#' summary does not detect or diagnose injuries. Segmented pleural fluid
#' is not necessarily haemothorax. A generic effusion dataset must not be
#' interpreted using the default injury label scheme.
#'
#' @inheritParams lung_aeration
#' @param injury_mask Optional label map on the CT grid, using
#'   [thx_labels()] (PTX 1, pleural fluid 2, contusion 3, laceration 4,
#'   fracture site 5, pneumomediastinum 6, subcutaneous emphysema 7).
#' @param fractures Optional fracture table for this patient; see [rib_summary()].
#' @param pat_id One nonempty scan/patient identifier. Default `"scan"`.
#'   If a fracture table is supplied, its identifiers must match this value.
#' @return One-row tibble of labelled volumes in mL, aeration percentages,
#'   lung density in HU, contusion percentage and fracture measures. RibScore
#'   is `NA` if displacement was not recorded. No clinical prognostic score
#'   is inferred from imaging alone.
#' @export
#' @examples
#' thoracic_summary(thx_example(), thx_example(what = "lungs"),
#'                  thx_example(what = "mask"))
thoracic_summary <- function(ct, lung_mask, injury_mask = NULL,
                             fractures = NULL, pat_id = "scan", pixdim = NULL) {
  check_string(pat_id)
  if (!nzchar(trimws(pat_id))) cli::cli_abort("{.arg pat_id} must not be empty.",
                                            class = "thoraximagR_error_input")
  img <- resolve_image(ct, pixdim)
  lungs <- resolve_paired_image(lung_mask, img, "lung_mask")
  aer <- lung_aeration(img, lungs)
  density <- lung_density(img, lungs)
  out <- tibble::tibble(pat_id = pat_id, lung_ml = aer$lung_ml[1],
    measured_lung_ml = aer$measured_ml[1], missing_lung_ml = aer$missing_ml[1],
    hyperinflated_pct = aer$percent[1], normally_aerated_pct = aer$percent[2],
    poorly_aerated_pct = aer$percent[3], non_aerated_pct = aer$percent[4],
    outside_aeration_ml = aer$outside_ml[1], gas_ml = aer$gas_ml[1],
    tissue_g = aer$tissue_g[1], mean_lung_hu = density$mean_hu,
    perc15_lung_hu = density$perc15_hu)
  fields <- c("ptx_ml", "pleural_fluid_ml", "contusion_ml", "laceration_ml",
              "fracture_site_ml", "pneumomediastinum_ml", "subcutaneous_emphysema_ml")
  for (field in fields) out[[field]] <- NA_real_
  out$contusion_percent <- NA_real_
  if (!is.null(injury_mask)) {
    mask <- resolve_paired_image(injury_mask, img, "injury_mask")
    check_label_map(mask$data, "injury_mask")
    if (any(!is.na(mask$data) & !mask$data %in% 0:7)) {
      cli::cli_abort("{.arg injury_mask} must use the thoraximagR 0-7 label scheme.",
                     class = "thoraximagR_error_input")
    }
    vol <- lesion_volumes(mask, components = FALSE)
    for (i in seq_along(fields)) out[[fields[i]]] <- vol$volume_ml[i]
    out$contusion_percent <- contusion_percent(img, lungs, mask, label = 3)$percent
  }
  out$n_fracture_sites <- out$n_fractured_ribs <- out$ribscore <- NA_integer_
  out$flail <- NA
  if (!is.null(fractures)) {
    fx <- check_fractures(fractures)
    if (any(fx$pat_id != pat_id)) {
      cli::cli_abort("The fracture table must contain only {.arg pat_id}; select the matching rows first.",
                     class = "thoraximagR_error_input")
    }
    rs <- rib_summary(fx, patients = pat_id)
    out$n_fracture_sites <- rs$n_fractures
    out$n_fractured_ribs <- rs$n_ribs
    out$flail <- flail_segment(fx, patients = pat_id)$flail
    if ("displaced" %in% names(fx)) out$ribscore <- ribscore(fx, patients = pat_id)$ribscore
  }
  out
}

#' Area of a Two-Dimensional Mask
#'
#' Counts foreground pixels in a radiograph or single-slice label map.
#' Unlike CT volumetry, this does not invent a slice thickness. Physical
#' area is returned only with an explicitly supplied pixel calibration.
#' Projected mask area is not pneumothorax volume or the Collins estimate.
#'
#' @param mask Numeric/logical matrix, single-slice `thx_image`, or NIfTI path.
#' @param label Positive integer label, or `NULL` for all nonzero pixels.
#' @param pixel_spacing Optional two positive pixel spacings in mm.
#'   If omitted, `area_mm2` is `NA`; the pixel count and image fraction
#'   remain available even for uncalibrated radiographs.
#' @return One-row tibble: `n_pixels`, `image_pixels`, `missing_pixels`,
#'   `image_fraction` (foreground / all image pixels), `area_mm2`.
#' @export
#' @examples
#' mask_area(matrix(c(0, 1, 1, 0), 2), pixel_spacing = c(0.2, 0.2))
mask_area <- function(mask, label = NULL, pixel_spacing = NULL) {
  if (is.character(mask)) mask <- read_image(mask)
  x <- if (inherits(mask, "thx_image")) mask$data else mask
  if (!is.array(x) || !length(dim(x)) %in% 2:3 ||
      (length(dim(x)) == 3 && dim(x)[3] != 1L) ||
      !(is.numeric(x) || is.logical(x))) {
    cli::cli_abort("{.arg mask} must be a matrix or a single-slice image.",
                   class = "thoraximagR_error_input")
  }
  check_label_map(x, "mask")
  if (!is.null(label) && (!is.numeric(label) || length(label) != 1 ||
      !is.finite(label) || label <= 0 || label != floor(label))) {
    cli::cli_abort("{.arg label} must be a positive whole number.",
                   class = "thoraximagR_error_input")
  }
  if (!is.null(pixel_spacing) && (!is.numeric(pixel_spacing) || length(pixel_spacing) != 2 ||
      any(!is.finite(pixel_spacing) | pixel_spacing <= 0))) {
    cli::cli_abort("{.arg pixel_spacing} must contain two positive finite values in mm.",
                   class = "thoraximagR_error_input")
  }
  n <- sum(if (is.null(label)) x != 0 else x == label, na.rm = TRUE)
  tibble::tibble(n_pixels = n, image_pixels = length(x), missing_pixels = sum(is.na(x)),
    image_fraction = if (length(x)) n / length(x) else NA_real_,
    area_mm2 = if (is.null(pixel_spacing)) NA_real_ else n * prod(pixel_spacing))
}
