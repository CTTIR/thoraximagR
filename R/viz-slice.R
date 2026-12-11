#' Plot an Image Slice with an Optional Lesion Mask
#'
#' Draws one slice of a CT with ggplot2, optionally with a lesion
#' label map on top. CT is shown in a standard window: `"lung"` (width 1500,
#' level -600 HU), `"mediastinum"` (width 350, level 40 HU) or `"bone"`
#' (width 2800, level 600 HU). Images are shown in radiological convention: the
#' patient's right on the left of the picture, anterior at the top
#' (axial) and superior at the top (coronal, sagittal).
#'
#' @param img The image: a `thx_image`, a NIfTI path, or an array (then
#'   `pixdim` is needed).
#' @param mask Optional label map of the same size (same forms as `img`).
#' @param slice Integer. Slice index along the plane's axis of the image
#'   in RAS order (see [reorient_ras()]; for RAS files the same as the file's
#'   index). Default: the slice with the largest lesion area if `mask` is
#'   given, else the middle slice.
#' @param plane Character. `"axial"` (default), `"coronal"` or
#'   `"sagittal"`. Images in any storage orientation are first put in RAS
#'   order with [reorient_ras()], so the patient's right is always on the
#'   left of the picture; letters at the edges show the orientation.
#' @param window Character. CT window: `"lung"`, `"mediastinum"`, `"bone"`,
#'   or `"none"` for the full intensity range.
#' @param labels Tibble with `label` and `name` for the mask legend.
#'   Default `thx_labels("thoraximagR")`.
#' @param alpha Numeric. Opacity of the mask. Default 0.5.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A ggplot object.
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' mask <- thx_example("chest_trauma", "mask")
#' plot_slice(ct)
#' plot_slice(ct, mask, window = "lung")
plot_slice <- function(img, mask = NULL, slice = NULL,
                       plane = c("axial", "coronal", "sagittal"),
                       window = c("lung", "mediastinum", "bone", "none"),
                       labels = thx_labels("thoraximagR"), alpha = 0.5,
                       pixdim = NULL) {
  plane <- rlang::arg_match(plane)
  window <- rlang::arg_match(window)
  check_labels(labels)
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha < 0 || alpha > 1) {
    cli::cli_abort("{.arg alpha} must be between zero and one.", class = "thoraximagR_error_input")
  }
  img <- resolve_image(img, pixdim)
  msk <- if (!is.null(mask)) reorient_ras(resolve_paired_image(mask, img))
  if (!is.null(msk)) {
    check_label_map(msk$data, "mask")
    unknown <- setdiff(unique(as.vector(msk$data)), c(0, NA, labels$label))
    if (length(unknown)) cli::cli_abort(
      "Supply {.arg labels} covering every mask value; missing: {.val {unknown}}.",
      class = "thoraximagR_error_input")
  }
  img <- reorient_ras(img)
  axis <- c(axial = 3L, coronal = 2L, sagittal = 1L)[[plane]]
  n_slices <- dim(img$data)[axis]
  if (is.null(slice)) {
    slice <- if (!is.null(msk) && any(msk$data != 0, na.rm = TRUE)) {
      which.max(apply(msk$data != 0, axis, sum, na.rm = TRUE))
    } else {
      (n_slices + 1L) %/% 2L
    }
  }
  if (!is.numeric(slice) || length(slice) != 1L || !is.finite(slice) ||
      slice != floor(slice) || slice < 1 || slice > n_slices) {
    cli::cli_abort("{.arg slice} must be between 1 and {n_slices}.",
                   class = "thoraximagR_error_input")
  }

  df <- slice_frame(img$data, axis, slice, img$pixdim)
  df$value <- apply_window(df$value, window)
  p <- ggplot2::ggplot(df, ggplot2::aes(.data$u, .data$v)) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$value)) +
    ggplot2::scale_fill_gradient(low = "black", high = "white",
                                 guide = "none", limits = c(0, 1))

  if (!is.null(msk)) {
    md <- slice_frame(msk$data, axis, slice, img$pixdim)
    md <- md[!is.na(md$value) & md$value != 0, ]
    if (nrow(md) > 0) {
      lab_names <- stats::setNames(as.character(labels$name), labels$label)
      md$lesion <- factor(lab_names[as.character(md$value)],
                          levels = as.character(labels$name))
      p <- p +
        ggnewscale_free_fill(md, alpha, labels)
    }
  }
  p +
    orientation_letters(plane, df) +
    ggplot2::scale_x_reverse() +
    ggplot2::coord_fixed(expand = FALSE) +
    ggplot2::labs(
      title = sprintf("%s slice %d", tools::toTitleCase(plane), slice),
      subtitle = if (window != "none") paste(window, "window")
    ) +
    ggplot2::theme_void() +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = "black", colour = NA),
      plot.title = ggplot2::element_text(colour = "white"),
      plot.subtitle = ggplot2::element_text(colour = "grey70"),
      legend.text = ggplot2::element_text(colour = "white"),
      legend.title = ggplot2::element_text(colour = "white"),
      legend.position = "bottom"
    )
}

# Mask layer drawn with the lesion palette: a tile layer whose colour is set
# per row, plus an invisible point layer that carries the legend.
ggnewscale_free_fill <- function(md, alpha, labels) {
  pal <- pal_lesion()[as.character(labels$name)]
  fallback <- viridisLite::viridis(nrow(labels))
  pal[is.na(pal)] <- fallback[is.na(pal)]
  if ("colour" %in% names(labels)) {
    given <- !is.na(labels$colour) & nzchar(labels$colour)
    pal[given] <- labels$colour[given]
  }
  names(pal) <- as.character(labels$name)
  md$colour <- unname(pal[as.character(md$lesion)])
  md$colour[is.na(md$colour)] <- "#FFFFFF"
  list(
    ggplot2::geom_tile(data = md, fill = md$colour, alpha = alpha,
                       ggplot2::aes(.data$u, .data$v), inherit.aes = FALSE),
    ggplot2::geom_point(data = md,
                        ggplot2::aes(.data$u, .data$v, colour = .data$lesion),
                        alpha = 0, inherit.aes = FALSE),
    ggplot2::scale_colour_manual(
      values = pal, name = "Lesion", drop = TRUE,
      guide = ggplot2::guide_legend(override.aes = list(alpha = 1, size = 4,
                                                        shape = 15))
    )
  )
}

# Letters at the picture edges: what lies left/right and top/bottom.
orientation_letters <- function(plane, df) {
  lr <- switch(plane, axial = c("R", "L"), coronal = c("R", "L"),
               sagittal = c("A", "P"))
  tb <- switch(plane, axial = c("A", "P"), coronal = c("S", "I"),
               sagittal = c("S", "I"))
  u <- range(df$u)
  v <- range(df$v)
  pad_u <- 0.03 * diff(u)
  pad_v <- 0.03 * diff(v)
  lab <- data.frame(
    u = c(u[2] - pad_u, u[1] + pad_u, mean(u), mean(u)),
    v = c(mean(v), mean(v), v[2] - pad_v, v[1] + pad_v),
    text = c(lr, tb)
  )
  ggplot2::geom_text(data = lab, ggplot2::aes(.data$u, .data$v, label = .data$text),
                     colour = "#FFD54F", size = 3.2, fontface = "bold",
                     inherit.aes = FALSE)
}

# Long data frame of one slice with physical axes in mm.
slice_frame <- function(data, axis, slice, pixdim) {
  sl <- switch(axis, data[slice, , ], data[, slice, ], data[, , slice])
  sl <- as.matrix(sl)
  in_plane <- setdiff(1:3, axis)
  du <- pixdim[in_plane[1]]
  dv <- pixdim[in_plane[2]]
  data.frame(
    u = (rep(seq_len(nrow(sl)), times = ncol(sl)) - 1) * du,
    v = (rep(seq_len(ncol(sl)), each = nrow(sl)) - 1) * dv,
    value = as.vector(sl)
  )
}

# Map intensities to 0-1 for a CT window (or the full range).
apply_window <- function(x, window) {
  if (window == "none") {
    rng <- range(x, na.rm = TRUE)
    if (diff(rng) == 0) return(rep(0, length(x)))
    return((x - rng[1]) / diff(rng))
  }
  wl <- switch(window,
               lung = c(1500, -600), mediastinum = c(350, 40),
               bone = c(2800, 600))
  lo <- wl[2] - wl[1] / 2
  out <- (x - lo) / wl[1]
  pmin(pmax(out, 0), 1)
}

#' Lesion Colour Palette and Scales
#'
#' A colour for each lesion class of [thx_labels()], chosen to be told
#' apart on a grey CT and by readers with colour-vision deficiency
#' (based on the Okabe-Ito palette). Also `lung`, `right lung` and
#' `left lung` for lung masks.
#'
#' @param ... Passed to [ggplot2::scale_colour_manual()] or
#'   [ggplot2::scale_fill_manual()].
#' @return `pal_lesion()`: named character vector of colours. The scales
#'   return ggplot2 scales.
#' @export
#' @examples
#' pal_lesion()
#' library(ggplot2)
#' vols <- data.frame(name = c("PTX", "HTX", "contusion"), volume_ml = c(120, 350, 410))
#' ggplot(vols, aes(name, volume_ml, fill = name)) +
#'   geom_col() +
#'   scale_fill_lesion()
pal_lesion <- function() {
  c(
    "PTX"          = "#56B4E9",
    "HTX"          = "#D55E00",
    "contusion"    = "#E69F00",
    "laceration"   = "#CC79A7",
    "rib fracture" = "#F0E442",
    "PM"           = "#0072B2",
    "SCE"          = "#009E73",
    "lung"         = "#999999",
    "right lung"   = "#B8B8B8",
    "left lung"    = "#7A7A7A"
  )
}

#' @rdname pal_lesion
#' @export
scale_colour_lesion <- function(...) {
  ggplot2::scale_colour_manual(values = pal_lesion(), ...)
}

#' @rdname pal_lesion
#' @export
scale_fill_lesion <- function(...) {
  ggplot2::scale_fill_manual(values = pal_lesion(), ...)
}

#' Plot Lesion Volumes
#'
#' Bar chart of lesion volumes per class, from [lesion_volumes()], with one
#' panel per patient and session when the table has those columns.
#'
#' @param volumes Data frame with columns `name` and `volume_ml`, and
#'   optionally `pat_id` and `session`.
#' @param drop_empty Logical. Leave out classes with volume 0. Default
#'   `TRUE`.
#' @return A ggplot object.
#' @export
#' @examples
#' vols <- lesion_volumes(thx_example("chest_trauma", "mask"))
#' plot_lesion_volumes(vols)
plot_lesion_volumes <- function(volumes, drop_empty = TRUE) {
  if (!all(c("name", "volume_ml") %in% names(volumes))) {
    cli::cli_abort("{.arg volumes} needs columns {.field name} and {.field volume_ml}.",
                   class = "thoraximagR_error_input")
  }
  if (drop_empty) {
    volumes <- volumes[volumes$volume_ml > 0, , drop = FALSE]
  }
  p <- ggplot2::ggplot(volumes, ggplot2::aes(
    x = .data$name, y = .data$volume_ml, fill = .data$name
  )) +
    ggplot2::geom_col(width = 0.7) +
    scale_fill_lesion(guide = "none") +
    ggplot2::labs(x = NULL, y = "Volume (mL)") +
    theme_thx()
  if (all(c("pat_id", "session") %in% names(volumes))) {
    p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$pat_id, .data$session))
  }
  p
}
