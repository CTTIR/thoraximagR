# Prepare reproducible 3D views of the bundled anatomy for static rendering.
# Set THORAXIMAGR_RENDER_WORK to a temporary directory, then run
# data-raw/render_anatomy.cjs against that directory. Uses real mask surfaces.
devtools::load_all(quiet = TRUE)
out <- Sys.getenv("THORAXIMAGR_RENDER_WORK")
if (!nzchar(out)) stop("Set THORAXIMAGR_RENDER_WORK to a temporary directory")
dir.create(out, showWarnings = FALSE, recursive = TRUE)
labels <- thx_labels("anatomy")
mesh <- injury_mesh(thx_example("thorax_anatomy"), labels,
                     method = "smooth", smooth = 15, max_triangles = 700000)
subset_mesh <- function(ids, colour = NULL) {
  m <- mesh
  keep <- m$label %in% ids
  m$triangles <- m$triangles[keep, , drop = FALSE]
  m$label <- m$label[keep]
  m$component <- m$component[keep]
  m$summary <- m$summary[m$summary$label %in% ids, ]
  if (!is.null(colour)) m$summary$colour <- colour
  m
}
scenes <- list(skeleton = subset_mesh(c(9:14, 21:32, 41:52), "#E9DAB9"),
               organs = subset_mesh(1:8),
               posterior = subset_mesh(c(6:14, 21:32, 41:52)))
for (name in names(scenes)) {
  p <- view_3d(scenes[[name]], max_triangles = Inf, height = 1000)
  eye <- if (name == "posterior") list(x = -.9, y = -2, z = .45) else list(x = .25, y = 2, z = .25)
  p <- plotly::layout(p, showlegend = FALSE, margin = list(l = 0, r = 0, t = 0, b = 0),
    scene = list(xaxis = list(visible = FALSE), yaxis = list(visible = FALSE), zaxis = list(visible = FALSE),
      camera = list(eye = eye, up = list(x = 0, y = 0, z = 1), projection = list(type = "perspective"))))
  p <- plotly::config(p, displayModeBar = FALSE, scrollZoom = FALSE)
  htmlwidgets::saveWidget(p, file.path(out, paste0(name, ".html")), selfcontained = TRUE)
}
