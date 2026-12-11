#' Surface Meshes of Injuries and Thoracic Structures
#'
#' Turns a label map into triangle meshes in RAS world millimetres, one
#' surface per selected label, for 3D figures ([plot_injury_3d()],
#' [view_3d()]) and the offline viewer [view_thorax()].
#'
#' - `method = "voxel"` (default) triangulates the exposed faces of each
#'   voxel class: an exact, unsmoothed voxel-boundary surface. Adjacent
#'   voxels of the same class share no interior face; image edges are
#'   closed; vertices lie half a voxel from voxel centres.
#' - `method = "smooth"` extracts the 0.5 isosurface of each class by
#'   marching cubes and smooths it with `smooth` iterations of Taubin's
#'   volume-preserving filter (lambda 0.5, mu -0.53). This gives
#'   anatomically shaped surfaces for figures (ribs, lungs) and needs the
#'   'rmarchingcubes' package.
#'
#' The full affine maps vertices into world coordinates, including shear and
#' reflections, and triangles are wound outwards. A mesh is a picture of the
#' mask: numeric volumes in `summary` always come from the labelled voxels,
#' never from the surface.
#'
#' @param mask Label map as a `thx_image`, NIfTI path, or array.
#' @param labels Data frame with unique integer `label` and `name` columns,
#'   and optionally `colour`. Default [thx_labels()]; use
#'   `thx_labels("anatomy")` for the anatomy example.
#' @param select Integer vector of positive labels to include; `NULL` includes
#'   all nonzero labels present. Unlisted labels receive a numeric name.
#' @param method Character. `"voxel"` (default) or `"smooth"`.
#' @param smooth Integer. Taubin smoothing iterations for `method =
#'   "smooth"`. Default `10`; `0` keeps the raw marching-cubes surface.
#' @param step Integer. Grid step for `method = "smooth"`: `1` (default)
#'   uses every voxel; `2` every second one, giving about a quarter of the
#'   triangles for large structures such as the lungs (lighter interactive
#'   pages).
#' @param pixdim Voxel size in mm for a plain array.
#' @param max_triangles Maximum number of triangles; larger surfaces fail
#'   with an actionable message, without silently simplifying the data.
#' @return A `thx_mesh` list containing `vertices` (world mm), `triangles`
#'   (one-based indices), per-triangle `label` and `component`, a `summary`
#'   table (`label`, `name`, `colour`, `n_voxels`, `volume_ml` from the
#'   mask), and geometry/provenance metadata. Component identifiers are
#'   numbered within each class using 6-neighbour connectivity (`NA` for
#'   smooth meshes).
#' @references Taubin G (1995). A signal processing approach to fair surface
#'   design. *Proceedings of SIGGRAPH 95*, 351-358.
#'   \doi{10.1145/218380.218473}
#' @export
#' @examples
#' mesh <- injury_mesh(thx_example("chest_trauma", "mask"))
#' mesh$summary
#' plot_injury_3d(mesh)
#' \donttest{
#' if (requireNamespace("rmarchingcubes", quietly = TRUE)) {
#'   bones <- injury_mesh(thx_example("thorax_anatomy"),
#'                        labels = thx_labels("anatomy"),
#'                        select = c(9, 21:32, 41:52), method = "smooth")
#'   plot_injury_3d(bones, azimuth = 90, elevation = 10)
#' }
#' }
injury_mesh <- function(mask, labels = thx_labels(), select = NULL,
                        method = c("voxel", "smooth"), smooth = 10L,
                        step = 1L, pixdim = NULL, max_triangles = 500000L) {
  method <- rlang::arg_match(method)
  if (length(smooth) != 1L || !is.finite(smooth) || smooth < 0 ||
      smooth != floor(smooth)) {
    cli::cli_abort("{.arg smooth} must be a nonnegative whole number.",
                   class = "thoraximagR_error_input")
  }
  if (length(step) != 1L || !is.finite(step) || step < 1 || step != floor(step)) {
    cli::cli_abort("{.arg step} must be a positive whole number.",
                   class = "thoraximagR_error_input")
  }
  if (method == "smooth") rlang::check_installed("rmarchingcubes", "for smooth surfaces")
  img <- resolve_image(mask, pixdim)
  check_labels(labels)
  if (!is.numeric(labels$label) || anyNA(labels$label) || anyDuplicated(labels$label) ||
      anyNA(labels$name) || any(labels$label != floor(labels$label))) {
    cli::cli_abort("{.arg labels} needs unique integer labels and nonmissing names.",
                   class = "thoraximagR_error_input")
  }
  x <- img$data
  if (any(!is.finite(x)) || any(x < 0 | x != floor(x))) {
    cli::cli_abort("{.arg mask} must contain finite, nonnegative integer labels.",
                   class = "thoraximagR_error_input")
  }
  if (length(max_triangles) != 1L || !is.finite(max_triangles) ||
      max_triangles < 0 || max_triangles != floor(max_triangles)) {
    cli::cli_abort("{.arg max_triangles} must be a nonnegative integer.",
                   class = "thoraximagR_error_input")
  }
  if (is.null(select)) select <- sort(unique(as.vector(x[x > 0])))
  if (!is.numeric(select) || anyNA(select) || any(!is.finite(select)) ||
      any(select <= 0 | select != floor(select))) {
    cli::cli_abort("{.arg select} must contain positive integer labels.",
                   class = "thoraximagR_error_input")
  }
  select <- sort(unique(select))
  if (method == "smooth") {
    return(smooth_mesh(img, x, select, labels, smooth, max_triangles, step))
  }
  vertices <- triangles <- face_labels <- components <- list()
  nvert <- ntri <- 0L
  counts <- numeric(length(select))
  dims <- dim(x)
  for (li in seq_along(select)) {
    lab <- select[li]
    inside <- x == lab
    positions <- which(inside, arr.ind = TRUE)
    counts[li] <- nrow(positions)
    if (!nrow(positions)) next
    comp <- label_components(inside, connectivity = 6L)
    for (axis in 1:3) for (direction in c(-1L, 1L)) {
      neighbour <- positions
      neighbour[, axis] <- neighbour[, axis] + direction
      valid <- neighbour[, axis] >= 1L & neighbour[, axis] <= dims[axis]
      exposed <- !valid
      exposed[valid] <- !inside[neighbour[valid, , drop = FALSE]]
      pos <- positions[exposed, , drop = FALSE]
      n <- nrow(pos)
      if (!n) next
      if (ntri + 2 * n > max_triangles) {
        cli::cli_abort(c("Surface exceeds {.arg max_triangles} ({max_triangles}).",
                        "i" = "Select fewer classes or explicitly increase the limit; no simplification was applied."),
                       class = "thoraximagR_error_input")
      }
      # Integer doubled coordinates avoid rounding when welding vertices.
      centres <- 2 * (pos - 1L)
      centres[, axis] <- centres[, axis] + direction
      u <- axis %% 3L + 1L
      v <- (axis + 1L) %% 3L + 1L
      offsets <- matrix(0, 4L, 3L)
      offsets[, u] <- c(-1, 1, 1, -1)
      offsets[, v] <- c(-1, -1, 1, 1)
      if (direction < 0) offsets <- offsets[c(1, 4, 3, 2), , drop = FALSE]
      q <- do.call(rbind, lapply(seq_len(4L), function(j) {
        sweep(centres, 2L, offsets[j, ], "+")
      }))
      idx <- seq_len(n)
      tri <- rbind(cbind(idx, idx + n, idx + 2L * n),
                   cbind(idx, idx + 2L * n, idx + 3L * n)) + nvert
      vertices[[length(vertices) + 1L]] <- q
      triangles[[length(triangles) + 1L]] <- tri
      face_labels[[length(face_labels) + 1L]] <- rep(lab, 2L * n)
      components[[length(components) + 1L]] <- rep(comp[pos], 2L)
      nvert <- nvert + nrow(q)
      ntri <- ntri + nrow(tri)
    }
  }
  if (length(vertices)) {
    vv <- do.call(rbind, vertices)
    keys <- paste(vv[, 1L], vv[, 2L], vv[, 3L], sep = ":")
    unique_vertex <- !duplicated(keys)
    map <- match(keys, keys[unique_vertex])
    tt <- matrix(map[do.call(rbind, triangles)], ncol = 3L)
    vv <- (cbind(vv[unique_vertex, , drop = FALSE] / 2, 1) %*%
             t(img$affine))[, 1:3, drop = FALSE]
    if (det(img$affine[1:3, 1:3]) < 0) tt <- tt[, c(1L, 3L, 2L), drop = FALSE]
  } else {
    vv <- matrix(numeric(), ncol = 3L)
    tt <- matrix(integer(), ncol = 3L)
  }
  colnames(vv) <- c("x", "y", "z")
  colnames(tt) <- c("a", "b", "c")
  summary <- mesh_summary(select, labels, counts, img)
  structure(list(vertices = vv, triangles = tt,
                 label = unlist(face_labels, use.names = FALSE),
                 component = unlist(components, use.names = FALSE),
                 summary = summary,
                 source = list(dim = dims, affine = img$affine, pixdim = img$pixdim),
                 method = "exact voxel boundary", coordinate_system = "RAS mm",
                 smoothed = FALSE, simplified = FALSE), class = "thx_mesh")
}

#' Draw a Shaded Static View of Surface Meshes
#'
#' Orthographic projection of the same world-coordinate mesh used by
#' [view_thorax()], drawn with ggplot2 (no 3D device needed), so it works
#' in reports, on CRAN and in the README. A `context` mesh (for instance the
#' lungs or the bony thorax) is drawn translucently behind the main mesh.
#' Camera angles change only the display: azimuth 0 looks from the
#' patient's right, 90 from the front (anterior), 180 from the left.
#'
#' @param mesh A `thx_mesh` from [injury_mesh()].
#' @param context Optional context `thx_mesh`, drawn translucently.
#' @param azimuth,elevation Camera angles in degrees; elevation must lie
#'   between -89 and 89.
#' @param opacity Opacity of the main faces, from zero to one.
#' @param context_alpha Opacity of context faces, from zero to one.
#' @param title Plot title.
#' @param legend Logical. Show one legend entry per class with its volume.
#'   Default `TRUE`; turn off for maps with many classes.
#' @return A ggplot object, usable with `ggplot2::ggsave()`.
#' @export
#' @examples
#' mesh <- injury_mesh(thx_example("chest_trauma", "mask"))
#' lungs <- injury_mesh(thx_example("chest_trauma", "lungs"),
#'                      labels = thx_labels("lungs"))
#' plot_injury_3d(mesh, context = lungs, azimuth = 70)
plot_injury_3d <- function(mesh, context = NULL, azimuth = 35, elevation = 25,
                           opacity = 0.95, context_alpha = 0.08,
                           title = "Injury surfaces", legend = TRUE) {
  check_thx_mesh(mesh)
  if (!is.null(context)) check_thx_mesh(context)
  check_mesh_camera(azimuth, elevation)
  if (length(opacity) != 1L || !is.finite(opacity) || opacity < 0 || opacity > 1 ||
      length(context_alpha) != 1L || !is.finite(context_alpha) ||
      context_alpha < 0 || context_alpha > 1) {
    cli::cli_abort("Surface opacities must lie between zero and one.",
                   class = "thoraximagR_error_input")
  }
  frame <- mesh_plot_frame(mesh, azimuth, elevation, opacity)
  if (!is.null(context)) {
    cf <- mesh_plot_frame(context, azimuth, elevation, context_alpha)
    cf$face <- paste0("context-", cf$face)
    frame <- rbind(cf, frame)
  }
  if (nrow(frame)) {
    frame <- frame[order(frame$depth, frame$face, frame$corner), ]
    frame$face <- factor(frame$face, levels = unique(frame$face))
    # outline only opaque faces: on translucent ones it would draw a wireframe
    frame$edge <- ifelse(frame$alpha >= 0.9, frame$colour, NA_character_)
  } else {
    frame$edge <- character()
  }
  legend_rows <- mesh$summary[mesh$summary$n_voxels > 0, , drop = FALSE]
  p <- ggplot2::ggplot(frame, ggplot2::aes(.data$u, .data$v)) +
    # outline in the fill colour hides the anti-aliasing seams between faces
    ggplot2::geom_polygon(ggplot2::aes(group = .data$face, fill = .data$colour,
                                      colour = .data$edge,
                                      alpha = .data$alpha), linewidth = 0.12) +
    ggplot2::scale_fill_identity() +
    ggplot2::scale_colour_identity(na.value = NA) +
    ggplot2::scale_alpha_identity() +
    ggplot2::coord_equal(expand = TRUE) +
    ggplot2::labs(title = title,
                  subtitle = if (isTRUE(mesh$smoothed)) {
                    "Smoothed isosurface \u00b7 RAS world coordinates"
                  } else {
                    "Exact voxel boundary \u00b7 RAS world coordinates"
                  },
                  caption = if (isTRUE(legend)) "Volumes from the source mask" else NULL) +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(plot.background = ggplot2::element_rect(fill = "#101927", colour = NA),
                   plot.title = ggplot2::element_text(colour = "white", face = "bold"),
                   plot.subtitle = ggplot2::element_text(colour = "#BCCADA", size = 9),
                   plot.caption = ggplot2::element_text(colour = "#BCCADA", size = 8),
                   legend.position = "bottom", legend.text = ggplot2::element_text(colour = "white"),
                   legend.background = ggplot2::element_rect(fill = "#101927", colour = NA))
  if (isTRUE(legend) && nrow(legend_rows)) {
    legend <- legend_rows
    legend$text <- paste0(legend$name, " \u00b7 ", formatC(legend$volume_ml, digits = 2, format = "f"), " mL")
    legend$text <- factor(legend$text, levels = legend$text)
    p <- p + ggplot2::geom_point(data = legend,
        ggplot2::aes(x = NA_real_, y = NA_real_, shape = .data$text),
        inherit.aes = FALSE, na.rm = TRUE) +
      ggplot2::scale_shape_manual(values = rep(15, nrow(legend)), name = NULL,
        drop = FALSE,
        guide = ggplot2::guide_legend(override.aes = list(colour = legend$colour, size = 4)))
  }
  if (!nrow(frame)) {
    p <- p + ggplot2::annotate("text", x = 0, y = 0,
      label = "No selected foreground voxels", colour = "white")
  } else {
    camera <- mesh_camera(azimuth, elevation)
    ur <- range(frame$u); vr <- range(frame$v)
    span <- min(diff(ur), diff(vr)) * 0.12
    origin <- c(ur[1L] + diff(ur) * 0.08, vr[1L] + diff(vr) * 0.08)
    axes <- data.frame(u = origin[1L], v = origin[2L],
                        end_u = origin[1L] + span * camera$right,
                        end_v = origin[2L] + span * camera$up,
                        text = c("R", "A", "S"))
    p <- p + ggplot2::geom_segment(data = axes,
      ggplot2::aes(x = .data$u, y = .data$v, xend = .data$end_u, yend = .data$end_v),
      inherit.aes = FALSE, colour = "#91CAFF", linewidth = 0.4) +
      ggplot2::geom_text(data = axes,
        ggplot2::aes(x = .data$end_u, y = .data$end_v, label = .data$text),
        inherit.aes = FALSE, colour = "#C2E4FF", size = 2.8, vjust = -0.5)
  }
  p
}

check_thx_mesh <- function(mesh) {
  if (!inherits(mesh, "thx_mesh") || !is.matrix(mesh$vertices) ||
      ncol(mesh$vertices) != 3L || !is.matrix(mesh$triangles) ||
      ncol(mesh$triangles) != 3L || any(!is.finite(mesh$vertices)) ||
      anyNA(mesh$triangles) || any(mesh$triangles != floor(mesh$triangles)) ||
      any(mesh$triangles < 1 | mesh$triangles > nrow(mesh$vertices)) ||
      length(mesh$label) != nrow(mesh$triangles)) {
    cli::cli_abort("{.arg mesh} must be a valid object from {.fn injury_mesh}.",
                   class = "thoraximagR_error_input")
  }
  invisible(mesh)
}

check_mesh_camera <- function(azimuth, elevation) {
  if (length(azimuth) != 1L || !is.finite(azimuth) || length(elevation) != 1L ||
      !is.finite(elevation) || abs(elevation) > 89) {
    cli::cli_abort("Camera angles must be finite; elevation must be between -89 and 89 degrees.",
                   class = "thoraximagR_error_input")
  }
}

mesh_camera <- function(azimuth, elevation) {
  a <- azimuth * pi / 180
  e <- elevation * pi / 180
  list(right = c(-sin(a), cos(a), 0),
       up = c(-sin(e) * cos(a), -sin(e) * sin(a), cos(e)),
       view = c(cos(e) * cos(a), cos(e) * sin(a), sin(e)))
}

mesh_plot_frame <- function(mesh, azimuth, elevation, alpha) {
  empty <- data.frame(u = numeric(), v = numeric(), face = character(),
                      corner = integer(), depth = numeric(), colour = character(), alpha = numeric())
  if (!nrow(mesh$triangles)) return(empty)
  camera <- mesh_camera(azimuth, elevation)
  a <- mesh$vertices[mesh$triangles[, 1L], , drop = FALSE]
  b <- mesh$vertices[mesh$triangles[, 2L], , drop = FALSE]
  c <- mesh$vertices[mesh$triangles[, 3L], , drop = FALSE]
  ab <- b - a
  ac <- c - a
  normal <- cbind(ab[, 2L] * ac[, 3L] - ab[, 3L] * ac[, 2L],
                  ab[, 3L] * ac[, 1L] - ab[, 1L] * ac[, 3L],
                  ab[, 1L] * ac[, 2L] - ab[, 2L] * ac[, 1L])
  normal <- normal / sqrt(rowSums(normal^2))
  visible <- as.vector(normal %*% camera$view) > 0
  if (!any(visible)) return(empty)
  tri <- mesh$triangles[visible, , drop = FALSE]
  points <- mesh$vertices[as.vector(t(tri)), , drop = FALSE]
  shade <- 0.48 + 0.52 * pmax(0, as.vector(normal[visible, , drop = FALSE] %*%
                                           ((camera$view + camera$up) / sqrt(2))))
  colour <- mesh$summary$colour[match(mesh$label[visible], mesh$summary$label)]
  rgb <- grDevices::col2rgb(colour) / 255
  rgb <- sweep(rgb, 2L, shade, "*")
  colour <- grDevices::rgb(rgb[1L, ], rgb[2L, ], rgb[3L, ])
  data.frame(u = as.vector(points %*% camera$right),
             v = as.vector(points %*% camera$up),
             face = rep(as.character(which(visible)), each = 3L),
             corner = rep(1:3, times = nrow(tri)),
             depth = rep(as.vector(((a[visible, , drop = FALSE] + b[visible, , drop = FALSE] +
                                      c[visible, , drop = FALSE]) / 3) %*% camera$view), each = 3L),
             colour = rep(colour, each = 3L), alpha = alpha)
}

mesh_summary <- function(select, labels, counts, img) {
  names <- as.character(labels$name[match(select, labels$label)])
  names[is.na(names)] <- paste("Label", select[is.na(names)])
  cols <- if ("colour" %in% names(labels)) {
    as.character(labels$colour[match(select, labels$label)])
  } else {
    rep(NA_character_, length(select))
  }
  pal <- pal_lesion()
  cols[is.na(cols)] <- unname(pal[names[is.na(cols)]])
  cols[is.na(cols)] <- "#AA88CC"
  groups <- if ("group" %in% names(labels)) {
    as.character(labels$group[match(select, labels$label)])
  } else {
    names
  }
  groups[is.na(groups)] <- names[is.na(groups)]
  data.frame(label = select, name = names, group = groups, colour = cols,
             n_voxels = counts,
             volume_ml = counts * abs(det(img$affine[1:3, 1:3])) / 1000)
}

# Marching cubes per label, Taubin smoothing, world coordinates, outward
# winding (checked by the sign of the enclosed volume).
smooth_mesh <- function(img, x, select, labels, smooth, max_triangles,
                        step = 1L) {
  dims <- dim(x)
  vertices <- triangles <- face_labels <- list()
  counts <- numeric(length(select))
  nvert <- ntri <- 0L
  for (li in seq_along(select)) {
    inside <- x == select[li]
    counts[li] <- sum(inside)
    if (!counts[li]) next
    # crop to the label with a one-voxel margin of zeros, so surfaces close
    idx <- which(inside, arr.ind = TRUE)
    lo <- apply(idx, 2L, min) - 1L
    hi <- apply(idx, 2L, max) + 1L
    sub <- array(0, hi - lo + 1L)
    ii <- idx - matrix(lo - 1L, nrow(idx), 3L, byrow = TRUE)
    sub[ii] <- 1
    keep <- lapply(dim(sub), function(n) unique(c(seq(1L, n, by = step), n)))
    sub <- sub[keep[[1]], keep[[2]], keep[[3]], drop = FALSE]
    mc <- rmarchingcubes::contour3d(sub, level = 0.5,
                                    x = lo[1] - 2 + keep[[1]],
                                    y = lo[2] - 2 + keep[[2]],
                                    z = lo[3] - 2 + keep[[3]])
    v <- mc$vertices
    tri <- matrix(as.integer(mc$triangles), ncol = 3L)
    if (!nrow(tri)) next
    if (ntri + nrow(tri) > max_triangles) {
      cli::cli_abort(c("Surface exceeds {.arg max_triangles} ({max_triangles}).",
                       "i" = "Select fewer classes or explicitly increase the limit; no simplification was applied."),
                     class = "thoraximagR_error_input")
    }
    if (smooth > 0) v <- taubin_smooth(v, tri, smooth)
    v <- (cbind(v, 1) %*% t(img$affine))[, 1:3, drop = FALSE]
    if (signed_volume(v, tri) < 0) tri <- tri[, c(1L, 3L, 2L), drop = FALSE]
    vertices[[length(vertices) + 1L]] <- v
    triangles[[length(triangles) + 1L]] <- tri + nvert
    face_labels[[length(face_labels) + 1L]] <- rep(select[li], nrow(tri))
    nvert <- nvert + nrow(v)
    ntri <- ntri + nrow(tri)
  }
  vv <- if (length(vertices)) do.call(rbind, vertices) else matrix(numeric(), ncol = 3L)
  tt <- if (length(triangles)) do.call(rbind, triangles) else matrix(integer(), ncol = 3L)
  colnames(vv) <- c("x", "y", "z")
  colnames(tt) <- c("a", "b", "c")
  labs <- unlist(face_labels, use.names = FALSE)
  structure(list(vertices = vv, triangles = tt,
                 label = if (is.null(labs)) numeric() else labs,
                 component = rep(NA_integer_, nrow(tt)),
                 summary = mesh_summary(select, labels, counts, img),
                 source = list(dim = dims, affine = img$affine, pixdim = img$pixdim),
                 method = "marching cubes, Taubin smoothing",
                 coordinate_system = "RAS mm",
                 smoothed = smooth > 0, simplified = FALSE), class = "thx_mesh")
}

taubin_smooth <- function(v, tri, iterations, lambda = 0.5, mu = -0.53) {
  edges <- rbind(tri[, 1:2], tri[, 2:3], tri[, c(3L, 1L)])
  edges <- unique(rbind(edges, edges[, 2:1]))
  degree <- tabulate(edges[, 1], nbins = nrow(v))
  degree[degree == 0] <- 1
  step <- function(v, f) {
    mean_nb <- rowsum(v[edges[, 2], , drop = FALSE], edges[, 1], reorder = TRUE)
    nb <- matrix(0, nrow(v), 3L)
    nb[as.integer(rownames(mean_nb)), ] <- mean_nb
    nb <- nb / degree
    v + f * (nb - v)
  }
  for (k in seq_len(iterations)) {
    v <- step(v, lambda)
    v <- step(v, mu)
  }
  v
}

signed_volume <- function(v, tri) {
  a <- v[tri[, 1], , drop = FALSE]
  b <- v[tri[, 2], , drop = FALSE]
  c <- v[tri[, 3], , drop = FALSE]
  sum(a[, 1] * (b[, 2] * c[, 3] - b[, 3] * c[, 2]) -
        a[, 2] * (b[, 1] * c[, 3] - b[, 3] * c[, 1]) +
        a[, 3] * (b[, 1] * c[, 2] - b[, 2] * c[, 1])) / 6
}

#' Rotate Surface Meshes Interactively
#'
#' Draws [injury_mesh()] surfaces as an interactive 3D scene with 'plotly':
#' drag to rotate, scroll to zoom, hover for the structure and its volume,
#' click a legend entry to hide or show a structure. The scene is a
#' self-contained HTML widget that works offline in R Markdown, Quarto and
#' pkgdown pages. A `context` mesh (lungs, bony thorax) is drawn
#' translucently.
#'
#' @inheritParams plot_injury_3d
#' @param context_opacity Opacity of the context surfaces. Default `0.15`.
#' @param background Background colour. Default dark navy.
#' @param height Widget height in pixels. Default `560`.
#' @param max_triangles Display budget. Larger scenes are simplified for
#'   display by vertex clustering (in steps of 0.5 mm) until they fit, which
#'   keeps web pages light; the mesh object and all volumes are unchanged.
#'   Default `80000`; `Inf` shows every triangle.
#' @return A 'plotly' htmlwidget.
#' @seealso [plot_injury_3d()] for a static image, [view_thorax()] for
#'   linked slices.
#' @export
#' @examples
#' if (requireNamespace("plotly", quietly = TRUE)) {
#'   mesh <- injury_mesh(thx_example("chest_trauma", "mask"))
#'   view_3d(mesh)
#' }
view_3d <- function(mesh, context = NULL, opacity = 1, context_opacity = 0.15,
                    title = NULL, background = "#101927", height = 560,
                    max_triangles = 80000) {
  rlang::check_installed("plotly", "for interactive 3D views")
  check_thx_mesh(mesh)
  if (!is.null(context)) check_thx_mesh(context)
  for (v in list(opacity, context_opacity)) {
    if (length(v) != 1L || !is.finite(v) || v < 0 || v > 1) {
      cli::cli_abort("Opacities must lie between zero and one.",
                     class = "thoraximagR_error_input")
    }
  }
  if (!is.numeric(max_triangles) || length(max_triangles) != 1L ||
      is.na(max_triangles) || max_triangles < 1 ||
      (is.finite(max_triangles) && max_triangles != floor(max_triangles))) {
    cli::cli_abort("{.arg max_triangles} must be a positive whole number or Inf.",
                   class = "thoraximagR_error_input")
  }
  total <- nrow(mesh$triangles) + if (is.null(context)) 0 else nrow(context$triangles)
  cell <- 0
  if (is.finite(max_triangles) && total > max_triangles) {
    cell <- 0.5
    repeat {
      n <- sum(vapply(list(mesh, context), function(m) {
        if (is.null(m)) 0L else nrow(cluster_vertices(m$vertices, m$triangles, m$label, cell)$triangles)
      }, numeric(1)))
      if (n <= max_triangles || cell >= 50) break
      cell <- cell + 0.5
    }
  }
  p <- plotly::plot_ly(height = height)
  colours <- character()
  add <- function(p, m, alpha, group) {
    seen <- character()
    if (cell > 0) {
      cl <- cluster_vertices(m$vertices, m$triangles, m$label, cell)
      m$vertices <- cl$vertices
      m$triangles <- cl$triangles
      m$label <- cl$label
    }
    for (i in seq_len(nrow(m$summary))) {
      s <- m$summary[i, ]
      keep <- m$label == s$label
      if (!any(keep)) next
      tri <- m$triangles[keep, , drop = FALSE]
      used <- sort(unique(as.vector(tri)))
      v <- round(m$vertices[used, , drop = FALSE], 1)
      tri <- matrix(match(tri, used), ncol = 3L) - 1L
      hover <- sprintf("%s<br>%.1f mL", s$name, s$volume_ml)
      grp <- if (is.null(s$group)) s$name else s$group
      colours[[length(colours) + 1L]] <<- s$colour
      p <- plotly::add_trace(
        p, type = "mesh3d", x = v[, 1], y = v[, 2], z = v[, 3],
        i = tri[, 1], j = tri[, 2], k = tri[, 3], opacity = alpha,
        name = grp, legendgroup = paste(group, grp),
        showlegend = !grp %in% seen,
        hoverinfo = "text", text = hover, flatshading = FALSE,
        lighting = list(ambient = 0.45, diffuse = 0.75, specular = 0.25,
                        roughness = 0.6, fresnel = 0.1),
        lightposition = list(x = 1000, y = 2000, z = 3000)
      )
      seen <- c(seen, grp)
    }
    p
  }
  if (!is.null(context)) p <- add(p, context, context_opacity, "context")
  p <- add(p, mesh, opacity, "main")
  # one plain colour per trace (plotly's R colour mapping would recolour it)
  p <- plotly::plotly_build(p)
  traces <- which(vapply(p$x$data, function(d) identical(d$type, "mesh3d"), logical(1)))
  for (k in seq_along(traces)) {
    p$x$data[[traces[k]]]$color <- colours[[k]]
    p$x$data[[traces[k]]]$intensity <- NULL
    p$x$data[[traces[k]]]$colorscale <- NULL
    p$x$data[[traces[k]]]$showscale <- FALSE
  }
  axis <- function(t) list(title = t, showgrid = FALSE, zeroline = FALSE,
                           showticklabels = FALSE, showbackground = FALSE,
                           color = "#BCCADA")
  plotly::layout(
    p, title = list(text = title, font = list(color = "white")),
    paper_bgcolor = background, plot_bgcolor = background,
    legend = list(font = list(color = "white"), itemclick = "toggle"),
    scene = list(xaxis = axis("R \u2190 x"), yaxis = axis("A \u2190 y"),
                 zaxis = axis("S \u2190 z"), aspectmode = "data",
                 camera = list(eye = list(x = 0.2, y = 1.9, z = 0.35))),
    margin = list(l = 0, r = 0, t = if (is.null(title)) 0 else 40, b = 0)
  )
}

# Display simplification: merge the vertices of each label that fall in the
# same cubic cell of `cell` mm, then drop collapsed and repeated triangles.
cluster_vertices <- function(v, tri, label, cell) {
  out_v <- list()
  out_t <- list()
  out_l <- list()
  offset <- 0L
  for (lab in unique(label)) {
    t <- tri[label == lab, , drop = FALSE]
    used <- sort(unique(as.vector(t)))
    vv <- v[used, , drop = FALSE]
    key <- paste(round(vv[, 1] / cell), round(vv[, 2] / cell),
                 round(vv[, 3] / cell))
    id <- match(key, unique(key))
    centre <- rowsum(vv, id, reorder = TRUE) / as.vector(table(id))
    t <- matrix(id[match(t, used)], ncol = 3L)
    ok <- t[, 1] != t[, 2] & t[, 2] != t[, 3] & t[, 1] != t[, 3]
    t <- t[ok, , drop = FALSE]
    t <- t[!duplicated(t), , drop = FALSE]
    out_v[[length(out_v) + 1L]] <- centre
    out_t[[length(out_t) + 1L]] <- t + offset
    out_l[[length(out_l) + 1L]] <- rep(lab, nrow(t))
    offset <- offset + nrow(centre)
  }
  vv <- do.call(rbind, out_v)
  colnames(vv) <- c("x", "y", "z")
  list(vertices = vv, triangles = do.call(rbind, out_t),
       label = unlist(out_l, use.names = FALSE))
}
