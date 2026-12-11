#' Explore Linked Slices and 3D Surfaces Offline
#'
#' A self-contained HTML widget with linked axial, coronal and sagittal
#' planes of a chest CT, a rotatable surface of the labelled injuries or
#' structures, class toggles, window/level and labelled keyboard controls.
#' Clicking a plane moves the crosshair in the other two. It uses Canvas 2D, needs no WebGL, and uploads no images. A static
#' mesh preview and volume table are included outside the canvas.
#'
#' Images are permuted/flipped to nearest RAS storage, not resampled.
#' For oblique or sheared acquisitions these remain native acquisition
#' planes, not true orthogonal anatomical reslices. The displayed world
#' crosshair uses the full affine; the in-plane parallelogram preserves
#' shear. Slice display uses radiological convention. Mesh vertices use
#' world RAS mm. Only the displayed intensities are linearly quantized to
#' 16 bits; the quantization interval is recorded in the widget. Original
#' image data and source-mask volumes are unchanged.
#'
#' @param img Image as a `thx_image`, NIfTI path, or array.
#' @param mask Label map on exactly the same physical grid.
#' @param labels Label/name data frame, as in [injury_mesh()]. Default
#'   [thx_labels()].
#' @param select Selected positive labels; default all foreground labels.
#' @param pixdim Voxel size in mm for plain arrays.
#' @param window CT window (`"lung"`, `"mediastinum"`, `"bone"`) or
#'   `"none"` for the full finite intensity range (e.g. for a label map).
#' @param max_voxels Payload guard, default two million voxels. Larger
#'   volumes fail explicitly; crop/resample separately if appropriate.
#' @param max_triangles Explicit surface budget, passed to [injury_mesh()].
#' @param width,height Widget size; the four panels stack on narrow screens.
#' @return An `htmlwidget`. Save it offline with `htmlwidgets::saveWidget()`.
#' @export
#' @examples
#' if (requireNamespace("htmlwidgets", quietly = TRUE) &&
#'     requireNamespace("htmltools", quietly = TRUE) &&
#'     requireNamespace("jsonlite", quietly = TRUE)) {
#'   view_thorax(thx_example("chest_trauma"),
#'               thx_example("chest_trauma", "mask"))
#' }
view_thorax <- function(img, mask, labels = thx_labels(), select = NULL,
                         pixdim = NULL,
                         window = c("lung", "mediastinum", "bone", "none"),
                         max_voxels = 2000000L, max_triangles = 200000L,
                         width = NULL, height = "auto") {
  for (pkg in c("htmlwidgets", "htmltools", "jsonlite")) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      cli::cli_abort("Install optional package {.pkg {pkg}} to use {.fn view_thorax}.",
                     class = "thoraximagR_error_dependency")
    }
  }
  window <- rlang::arg_match(window)
  img <- resolve_image(img, pixdim)
  if (is.array(mask) && !inherits(mask, "thx_image")) {
    mask <- as_thx_image(mask, affine = img$affine)
  } else {
    mask <- resolve_image(mask, pixdim %||% img$pixdim)
  }
  if (!identical(dim(mask$data), dim(img$data)) ||
      !isTRUE(all.equal(mask$affine, img$affine, tolerance = 1e-6,
                        check.attributes = FALSE))) {
    cli::cli_abort("{.arg mask} and {.arg img} must occupy the same physical grid.",
                   class = "thoraximagR_error_input")
  }
  if (length(max_voxels) != 1L || !is.finite(max_voxels) || max_voxels < 1 ||
      length(img$data) > max_voxels) {
    cli::cli_abort("Image exceeds the explicit {.arg max_voxels} payload budget. Crop or resample explicitly, or increase the budget.",
                   class = "thoraximagR_error_input")
  }
  img <- reorient_ras(img)
  mask <- reorient_ras(mask)
  mesh <- injury_mesh(mask, labels, select, max_triangles = max_triangles)
  if (any(mask$data > 65534)) {
    cli::cli_abort("Viewer labels must be at most 65534; remap the label dictionary explicitly.",
                   class = "thoraximagR_error_input")
  }
  finite <- is.finite(img$data)
  if (!any(finite)) {
    cli::cli_abort("{.arg img} needs at least one finite intensity.",
                   class = "thoraximagR_error_input")
  }
  rng <- range(img$data[finite])
  interval <- if (diff(rng) > 0) diff(rng) / 65534 else 0
  q <- array(65535L, dim(img$data))
  q[finite] <- if (interval > 0) as.integer(round((img$data[finite] - rng[1L]) / interval)) else 0L
  encode <- function(x) jsonlite::base64_enc(writeBin(as.integer(x), raw(), size = 2L,
                                                     endian = "little"))
  wl <- switch(window, lung = c(1500, -600), mediastinum = c(350, 40),
               bone = c(2800, 600),
               none = c(max(1, diff(rng)), mean(rng)))
  initial <- pmax(0L, (dim(img$data) - 1L) %/% 2L)
  # %in% drops dimensions; restore before selecting voxel positions.
  points <- which(array(mask$data %in% mesh$summary$label, dim(mask$data)), arr.ind = TRUE)
  if (nrow(points)) initial <- as.integer(round(colMeans(points))) - 1L
  payload <- list(dims = unname(dim(img$data)), affine = unname(img$affine),
                  intensity = encode(q), intensity_min = rng[1L],
                  intensity_step = interval, intensity_range = unname(rng),
                  labels = encode(mask$data), initial = initial,
                  window_width = wl[1L], window_level = wl[2L],
                  mesh = list(vertices = I(as.vector(t(mesh$vertices))),
                              triangles = I(as.vector(t(mesh$triangles)) - 1L),
                              labels = I(mesh$label)),
                  classes = lapply(seq_len(nrow(mesh$summary)), function(i) as.list(mesh$summary[i, ])),
                  oblique = !is_rigid_scaled(img$affine) ||
                    any(abs(img$affine[1:3, 1:3][row(diag(3)) != col(diag(3))]) > 1e-6))
  widget <- htmlwidgets::createWidget("thx_viewer", x = payload,
    width = width %||% "100%", height = height, package = "thoraximagR",
    sizingPolicy = htmlwidgets::sizingPolicy(padding = 0, browser.fill = FALSE,
                                            viewer.fill = FALSE))
  preview <- tempfile(fileext = ".png")
  on.exit(unlink(preview), add = TRUE)
  grDevices::png(preview, width = 780, height = 560, res = 110)
  tryCatch(print(plot_injury_3d(mesh)), finally = grDevices::dev.off())
  image <- paste0("data:image/png;base64,", jsonlite::base64_enc(readBin(preview, "raw", file.info(preview)$size)))
  rows <- lapply(seq_len(nrow(mesh$summary)), function(i) {
    s <- mesh$summary[i, ]
    htmltools::tags$tr(htmltools::tags$td(s$name), htmltools::tags$td(s$n_voxels),
                      htmltools::tags$td(formatC(s$volume_ml, digits = 3, format = "f")))
  })
  fallback <- htmltools::tags$details(class = "thx-static-fallback",
    htmltools::tags$summary("Static surface preview and source-mask volumes"),
    htmltools::tags$img(src = image, alt = "Unsmoothed voxel surfaces of the labelled classes in world coordinates; class volumes are listed in the following table.",
                       style = "width:100%;max-width:780px;height:auto;"),
    htmltools::tags$table(htmltools::tags$caption("Source-mask measurements; camera and window controls do not change these values."),
      htmltools::tags$thead(htmltools::tags$tr(htmltools::tags$th("Class"), htmltools::tags$th("Voxels"), htmltools::tags$th("Volume (mL)"))),
      htmltools::tags$tbody(rows)),
    htmltools::tags$p("Exact voxel faces, without smoothing. No patient information is added to the viewer payload."))
  htmlwidgets::prependContent(widget, fallback)
}
