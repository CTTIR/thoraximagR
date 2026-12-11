#' Projection Images: MinIP, MIP and Mean
#'
#' Projects a CT through a slab or the whole volume. Minimum intensity
#' projection (MinIP) in the lung window shows air: pneumothorax,
#' pneumomediastinum, emphysema and the airways. Maximum intensity
#' projection (MIP) in the bone window shows the ribs, sternum and spine,
#' the usual overview of rib fractures. The mean gives a radiograph-like
#' view.
#'
#' Outside a `region` mask voxels are ignored, so a MinIP of the chest is
#' not dominated by the air around the patient: pass the lung mask (or a
#' thoracic cavity mask) for MinIP.
#'
#' @inheritParams plot_slice
#' @param type Character. `"minip"`, `"mip"` (default) or `"mean"`.
#' @param plane Character. `"coronal"` (default), `"axial"` or `"sagittal"`.
#' @param region Optional mask on the grid of `img`; only voxels inside
#'   (non-zero) are projected.
#' @param slab_mm Optional slab thickness in mm, centred on `centre`;
#'   `NULL` (default) projects the whole volume.
#' @param centre Slice index at the centre of the slab. Default: the middle.
#' @return A ggplot object.
#' @export
#' @examples
#' ct <- thx_example("chest_trauma")
#' plot_projection(ct, "mip", window = "bone")
#' plot_projection(ct, "minip", region = thx_example("chest_trauma", "lungs"))
plot_projection <- function(img, type = c("mip", "minip", "mean"),
                            plane = c("coronal", "axial", "sagittal"),
                            window = c("bone", "lung", "mediastinum", "none"),
                            region = NULL, slab_mm = NULL, centre = NULL,
                            pixdim = NULL) {
  type <- rlang::arg_match(type)
  plane <- rlang::arg_match(plane)
  window <- rlang::arg_match(window)
  img <- resolve_image(img, pixdim)
  reg <- if (!is.null(region)) reorient_ras(resolve_paired_image(region, img, arg = "region"))
  img <- reorient_ras(img)
  axis <- c(axial = 3L, coronal = 2L, sagittal = 1L)[[plane]]
  d <- img$data
  if (!is.null(reg)) d[is.na(reg$data) | reg$data == 0] <- NA
  n <- dim(d)[axis]
  idx <- seq_len(n)
  if (!is.null(slab_mm)) {
    if (!is.numeric(slab_mm) || length(slab_mm) != 1L || !is.finite(slab_mm) || slab_mm <= 0) {
      cli::cli_abort("{.arg slab_mm} must be one positive number.",
                     class = "thoraximagR_error_input")
    }
    centre <- centre %||% ((n + 1L) %/% 2L)
    if (centre < 1 || centre > n) {
      cli::cli_abort("{.arg centre} must be between 1 and {n}.",
                     class = "thoraximagR_error_input")
    }
    half <- max(0, round(slab_mm / img$pixdim[axis] / 2))
    idx <- seq(max(1, centre - half), min(n, centre + half))
  }
  sub <- switch(axis, d[idx, , , drop = FALSE], d[, idx, , drop = FALSE],
                d[, , idx, drop = FALSE])
  f <- switch(type, mip = max, minip = min, mean = mean)
  keep <- setdiff(1:3, axis)
  proj <- apply(sub, keep, function(v) if (all(is.na(v))) NA_real_ else f(v, na.rm = TRUE))
  arr <- array(proj, c(dim(proj), 1L))
  in_plane <- img$pixdim[keep]
  df <- slice_frame(arr, 3L, 1L, c(in_plane, 1))
  df$value <- apply_window(df$value, window)
  label <- c(mip = "MIP", minip = "MinIP", mean = "Mean")[[type]]
  slab <- if (is.null(slab_mm)) "whole volume" else sprintf("%g mm slab", slab_mm)
  ggplot2::ggplot(df, ggplot2::aes(.data$u, .data$v)) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$value)) +
    ggplot2::scale_fill_gradient(low = "black", high = "white", guide = "none",
                                 limits = c(0, 1), na.value = "black") +
    orientation_letters(plane, df) +
    ggplot2::scale_x_reverse() +
    ggplot2::coord_fixed(expand = FALSE) +
    ggplot2::labs(title = sprintf("%s %s", tools::toTitleCase(plane), label),
                  subtitle = paste0(slab, if (window != "none") paste0(", ", window, " window"))) +
    dark_image_theme()
}

#' Rib Fracture Chart
#'
#' Draws the fracture table of one patient on an unfolded diagram of both
#' hemithoraces: ribs 1-12 from top to bottom, each divided into its
#' posterior, lateral and anterior thirds, the right side on the left as on
#' a radiograph. Fractures are marked in their area, coloured by
#' displacement; ribs that form a radiographic flail segment are
#' highlighted, and the RibScore criteria are summarised in the subtitle.
#'
#' @inheritParams rib_summary
#' @param pat_id Patient to draw. Default: the only patient in `fractures`.
#' @param title Plot title. Default: the patient ID.
#' @return A ggplot object.
#' @seealso [rib_summary()], [ribscore()]
#' @export
#' @examples
#' plot_rib_chart(thx_example_truth("fractures"))
plot_rib_chart <- function(fractures, pat_id = NULL, title = NULL) {
  fx <- check_fractures(fractures)
  ids <- unique(fx$pat_id)
  if (is.null(pat_id)) {
    if (length(ids) != 1L) {
      cli::cli_abort("{.arg fractures} holds {length(ids)} patients; choose one with {.arg pat_id}.",
                     class = "thoraximagR_error_input")
    }
    pat_id <- ids
  }
  fx <- fx[fx$pat_id == pat_id, , drop = FALSE]
  if (!nrow(fx)) {
    cli::cli_abort("No fractures of patient {.val {pat_id}}.",
                   class = "thoraximagR_error_input")
  }
  # x: right posterior at -3 ... right anterior at -1 | sternum 0 | left
  # anterior 1 ... left posterior 3 (radiological view from the front)
  area_x <- c(posterior = 2.5, lateral = 1.6, anterior = 0.7)
  sign <- c(right = -1, left = 1)
  ribs <- expand.grid(rib = 1:12, side = c("right", "left"), stringsAsFactors = FALSE)
  ribs$y <- -ribs$rib
  # rib length shrinks for the floating ribs and rib 1
  reach <- c(0.75, 0.45, rep(0.25, 5), 0.4, 0.55, 0.7, 1.35, 1.7)
  ribs$x_start <- sign[ribs$side] * 3
  ribs$x_end <- sign[ribs$side] * (0.25 + reach[ribs$rib])
  flail_rows <- function(sd) {
    d <- fx[fx$side == sd, ]
    tab <- table(d$rib)
    multi <- sort(as.integer(names(tab)[tab >= 2]))
    if (length(multi) < 3) return(integer())
    r <- rle(diff(multi) == 1L)
    ends <- cumsum(r$lengths)
    starts <- ends - r$lengths + 1L
    out <- integer()
    for (k in which(r$values & r$lengths >= 2L)) {
      out <- c(out, multi[starts[k]:(ends[k] + 1L)])
    }
    unique(out)
  }
  fr_r <- flail_rows("right")
  fr_l <- flail_rows("left")
  flail <- data.frame(side = rep(c("right", "left"), c(length(fr_r), length(fr_l))),
                      rib = c(fr_r, fr_l))
  fx$x <- sign[fx$side] * area_x[fx$area]
  # several fractures in one area of one rib: spread them a little
  key <- paste(fx$side, fx$rib, fx$area)
  fx$x <- fx$x + (stats::ave(seq_along(key), key, FUN = seq_along) - 1) * 0.18 * sign[fx$side]
  fx$y <- -fx$rib
  disp <- if ("displaced" %in% names(fx)) fx$displaced else rep(NA, nrow(fx))
  fx$status <- factor(ifelse(is.na(disp), "unknown", ifelse(disp, "displaced", "undisplaced")),
                      levels = c("displaced", "undisplaced", "unknown"))
  rs <- if ("displaced" %in% names(fx)) ribscore(fx) else NULL
  sub <- if (!is.null(rs)) {
    crit <- c(six_or_more = "\u2265 6 fractured ribs", bilateral = "bilateral",
              flail = "flail", three_displaced = "\u2265 3 displaced",
              first_rib = "rib 1", all_areas = "all 3 areas")
    met <- names(crit)[vapply(names(crit), function(n) isTRUE(rs[[n]]), logical(1))]
    sprintf("RibScore %s/6%s", rs$ribscore,
            if (length(met)) paste0(": ", paste(crit[met], collapse = ", ")) else "")
  } else {
    sprintf("%d fracture sites on %d ribs", nrow(fx), nrow(unique(fx[, c("side", "rib")])))
  }
  guides <- data.frame(x = c(-2.05, -1.15, 1.15, 2.05), y = -0.3, yend = -12.7)
  p <- ggplot2::ggplot() +
    ggplot2::annotate("rect", xmin = -0.25, xmax = 0.25, ymin = -7.6, ymax = -0.4,
                      fill = "#E8DFC9", colour = NA) +
    ggplot2::geom_segment(data = guides, ggplot2::aes(x = .data$x, xend = .data$x,
                                                      y = .data$y, yend = .data$yend),
                          colour = "#3A4A60", linetype = "dotted") +
    ggplot2::geom_segment(data = ribs, ggplot2::aes(x = .data$x_start, xend = .data$x_end,
                                                    y = .data$y, yend = .data$y),
                          colour = "#D8CFB8", linewidth = 3.2, lineend = "round")
  if (nrow(flail)) {
    fr <- merge(flail, ribs)
    p <- p + ggplot2::geom_segment(data = fr, ggplot2::aes(x = .data$x_start, xend = .data$x_end,
                                                           y = .data$y, yend = .data$y),
                                   colour = "#E8590C", linewidth = 5.2, alpha = 0.35,
                                   lineend = "round")
  }
  axis_lab <- data.frame(x = c(-3.35, 3.35), y = rep(-(1:12), each = 2),
                         label = rep(1:12, each = 2))
  heads <- data.frame(x = c(-2.5, -1.6, -0.7, 0, 0.7, 1.6, 2.5), y = 0.25,
                      label = c("post.", "lat.", "ant.", "sternum", "ant.", "lat.", "post."))
  p + ggplot2::geom_point(data = fx, ggplot2::aes(.data$x, .data$y, fill = .data$status),
                          shape = 23, size = 3.6, colour = "#101927", stroke = 0.6) +
    ggplot2::geom_text(data = axis_lab, ggplot2::aes(.data$x, .data$y, label = .data$label),
                       colour = "#BCCADA", size = 3) +
    ggplot2::geom_text(data = heads, ggplot2::aes(.data$x, .data$y, label = .data$label),
                       colour = "#BCCADA", size = 3) +
    ggplot2::annotate("text", x = c(-1.9, 1.9), y = 1, label = c("RIGHT", "LEFT"),
                      colour = "white", fontface = "bold", size = 3.6) +
    ggplot2::scale_fill_manual(values = c(displaced = "#E03131", undisplaced = "#FAB005",
                                          unknown = "#ADB5BD"),
                               name = NULL, drop = TRUE) +
    ggplot2::coord_cartesian(xlim = c(-3.5, 3.5), ylim = c(-12.8, 1.3)) +
    ggplot2::labs(title = title %||% paste("Rib fractures,", pat_id), subtitle = sub,
                  caption = if (nrow(flail)) "Shaded: ribs of a flail segment") +
    dark_image_theme(background = "#101927") +
    ggplot2::theme(legend.position = "bottom")
}

#' Aeration Map of a CT Slice
#'
#' Colours each lung voxel of one slice by its aeration compartment (see
#' [lung_aeration()]) on top of the CT: hyperinflated, normally aerated,
#' poorly aerated and non-aerated lung. The legend gives each
#' compartment's share of the whole lung volume.
#'
#' @inheritParams plot_slice
#' @inheritParams lung_aeration
#' @param alpha Opacity of the colour overlay. Default `0.65`.
#' @param show_normal Logical. Colour normally aerated lung too. Default
#'   `FALSE`, so the abnormal compartments stand out.
#' @return A ggplot object.
#' @export
#' @examples
#' plot_aeration_map(thx_example("chest_trauma"), thx_example("chest_trauma", "lungs"))
plot_aeration_map <- function(ct, lung_mask, slice = NULL,
                              plane = c("axial", "coronal", "sagittal"),
                              bands = c(-Inf, -900, -500, -100, 100),
                              alpha = 0.65, show_normal = FALSE, pixdim = NULL) {
  plane <- rlang::arg_match(plane)
  img <- resolve_image(ct, pixdim)
  msk <- resolve_paired_image(lung_mask, img, arg = "lung_mask")
  aer <- lung_aeration(img, msk, bands = bands)
  img <- reorient_ras(img)
  msk <- reorient_ras(msk)
  axis <- c(axial = 3L, coronal = 2L, sagittal = 1L)[[plane]]
  n <- dim(img$data)[axis]
  if (is.null(slice)) {
    poor <- msk$data != 0 & img$data > bands[3]
    slice <- if (any(poor, na.rm = TRUE)) which.max(apply(poor, axis, sum, na.rm = TRUE)) else (n + 1L) %/% 2L
  }
  if (slice < 1 || slice > n) {
    cli::cli_abort("{.arg slice} must be between 1 and {n}.", class = "thoraximagR_error_input")
  }
  df <- slice_frame(img$data, axis, slice, img$pixdim)
  md <- slice_frame(msk$data, axis, slice, img$pixdim)
  hu <- df$value
  df$value <- apply_window(df$value, "lung")
  comp <- c("hyperinflated", "normally aerated", "poorly aerated", "non-aerated")
  inside <- !is.na(md$value) & md$value != 0 & !is.na(hu)
  ov <- df[inside, c("u", "v")]
  ov$compartment <- factor(comp[pmin(findInterval(hu[inside], bands[2:4]) + 1L, 4L)], levels = comp)
  ov <- ov[hu[inside] <= bands[5], , drop = FALSE]
  if (!isTRUE(show_normal)) ov <- ov[ov$compartment != "normally aerated", , drop = FALSE]
  share <- stats::setNames(sprintf("%s  %.1f %%", comp, aer$percent), comp)
  cols <- c("hyperinflated" = "#4DABF7", "normally aerated" = "#69DB7C",
            "poorly aerated" = "#FFA94D", "non-aerated" = "#F03E3E")
  ggplot2::ggplot(df, ggplot2::aes(.data$u, .data$v)) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$value)) +
    ggplot2::scale_fill_gradient(low = "black", high = "white", guide = "none",
                                 limits = c(0, 1)) +
    ggplot2::geom_tile(data = ov, ggplot2::aes(.data$u, .data$v, colour = .data$compartment),
                       fill = cols[as.character(ov$compartment)], alpha = alpha,
                       linewidth = 0, inherit.aes = FALSE) +
    ggplot2::scale_colour_manual(values = cols, labels = share, drop = FALSE, name = NULL,
                                 guide = ggplot2::guide_legend(override.aes = list(fill = cols, alpha = 1),
                                                               nrow = 2)) +
    orientation_letters(plane, df) +
    ggplot2::scale_x_reverse() +
    ggplot2::coord_fixed(expand = FALSE) +
    ggplot2::labs(title = sprintf("Aeration, %s slice %d", plane, slice),
                  subtitle = sprintf("Lungs %.0f mL \u00b7 gas %.0f mL \u00b7 tissue %.0f g",
                                     aer$lung_ml[1], aer$gas_ml[1], aer$tissue_g[1])) +
    dark_image_theme()
}

#' Attenuation Histogram of the Lungs
#'
#' Distribution of CT attenuation inside the lung mask, per lung or for
#' both, with the aeration compartments of [lung_aeration()] shaded behind
#' it. A normal lung peaks near -850 HU; contusion, atelectasis and
#' haemorrhage add a tail towards 0 HU.
#'
#' @inheritParams lung_aeration
#' @param binwidth Bin width in HU. Default `10`.
#' @return A ggplot object.
#' @export
#' @examples
#' plot_hu_histogram(thx_example("chest_trauma"), thx_example("chest_trauma", "lungs"),
#'                   by_label = TRUE)
plot_hu_histogram <- function(ct, lung_mask, by_label = FALSE,
                              labels = thx_labels("lungs"),
                              bands = c(-Inf, -900, -500, -100, 100),
                              binwidth = 10, pixdim = NULL) {
  img <- resolve_image(ct, pixdim)
  msk <- resolve_paired_image(lung_mask, img, arg = "lung_mask")
  check_label_map(msk$data, "lung_mask")
  inside <- !is.na(msk$data) & msk$data != 0 & !is.na(img$data)
  if (!any(inside)) {
    cli::cli_abort("{.arg lung_mask} is empty.", class = "thoraximagR_error_input")
  }
  lung <- if (isTRUE(by_label)) {
    vapply(msk$data[inside], lung_name, character(1), labels = labels)
  } else {
    rep("both lungs", sum(inside))
  }
  df <- data.frame(hu = img$data[inside], lung = lung)
  lo <- max(-1050, min(df$hu))
  shade <- data.frame(
    xmin = pmax(bands[1:4], lo), xmax = bands[2:5],
    compartment = factor(c("hyperinflated", "normally aerated", "poorly aerated", "non-aerated"),
                         levels = c("hyperinflated", "normally aerated", "poorly aerated", "non-aerated"))
  )
  cols <- c("hyperinflated" = "#4DABF7", "normally aerated" = "#69DB7C",
            "poorly aerated" = "#FFA94D", "non-aerated" = "#F03E3E")
  vox_ml <- voxel_volume_mm3(img) / 1000
  ggplot2::ggplot(df, ggplot2::aes(.data$hu)) +
    ggplot2::geom_rect(data = shade, ggplot2::aes(xmin = .data$xmin, xmax = .data$xmax,
                                                  ymin = -Inf, ymax = Inf, fill = .data$compartment),
                       alpha = 0.16, inherit.aes = FALSE) +
    ggplot2::geom_freqpoly(ggplot2::aes(y = ggplot2::after_stat(.data$count) * vox_ml,
                                        colour = .data$lung),
                           binwidth = binwidth, boundary = 0, linewidth = 0.9) +
    ggplot2::scale_fill_manual(values = cols, name = NULL) +
    ggplot2::scale_colour_manual(values = c("both lungs" = "#1F2D3D", "right lung" = "#1C7ED6",
                                            "left lung" = "#C2255C"),
                                 na.value = "#495057", name = NULL) +
    ggplot2::coord_cartesian(xlim = c(lo, min(200, max(df$hu) + binwidth))) +
    ggplot2::labs(x = "Attenuation (HU)", y = sprintf("Volume per %g HU (mL)", binwidth),
                  title = "Lung attenuation") +
    theme_thx() +
    ggplot2::theme(legend.box = "vertical")
}

# Internal ----------------------------------------------------------------

dark_image_theme <- function(background = "black") {
  ggplot2::theme_void() +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = background, colour = NA),
      plot.title = ggplot2::element_text(colour = "white", face = "bold"),
      plot.subtitle = ggplot2::element_text(colour = "grey75"),
      plot.caption = ggplot2::element_text(colour = "grey70"),
      legend.text = ggplot2::element_text(colour = "white"),
      legend.title = ggplot2::element_text(colour = "white"),
      legend.position = "bottom",
      plot.margin = ggplot2::margin(8, 8, 8, 8)
    )
}
