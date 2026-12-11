mesh_signed_volume <- function(mesh, label = NULL) {
  tt <- mesh$triangles
  if (!is.null(label)) tt <- tt[mesh$label == label, , drop = FALSE]
  if (!nrow(tt)) return(0)
  a <- mesh$vertices[tt[, 1L], , drop = FALSE]
  b <- mesh$vertices[tt[, 2L], , drop = FALSE]
  c <- mesh$vertices[tt[, 3L], , drop = FALSE]
  cross <- cbind(b[, 2L] * c[, 3L] - b[, 3L] * c[, 2L],
                  b[, 3L] * c[, 1L] - b[, 1L] * c[, 3L],
                  b[, 1L] * c[, 2L] - b[, 2L] * c[, 1L])
  sum(rowSums(a * cross)) / 6
}

test_that("a boundary voxel has a closed outward half-voxel mesh", {
  x <- array(0L, c(3, 4, 5)); x[1, 1, 1] <- 1L
  a <- diag(c(2, 3, 4, 1)); a[1:3, 4] <- c(10, -20, 30)
  m <- injury_mesh(as_thx_image(x, affine = a))
  expect_s3_class(m, "thx_mesh")
  expect_equal(nrow(m$vertices), 8L)
  expect_equal(nrow(m$triangles), 12L)
  expect_equal(unname(apply(m$vertices, 2, range)),
               rbind(c(9, -21.5, 28), c(11, -18.5, 32)))
  expect_equal(mesh_signed_volume(m), 24, tolerance = 1e-8)
  expect_equal(m$summary$volume_ml, .024)
  expect_false(m$smoothed)
  expect_false(m$simplified)
  # Each topological edge belongs to precisely two triangles.
  t <- m$triangles
  edges <- rbind(t[, 1:2], t[, 2:3], t[, c(1, 3)])
  edges <- apply(edges, 1, function(e) paste(sort(e), collapse = ":"))
  expect_true(all(table(edges) == 2L))
})

test_that("world geometry and outward volume survive permutations and reflections", {
  x <- array(0L, c(3, 4, 5)); x[1:2, 2:3, 4:5] <- 2L
  permutations <- list(c(1, 2, 3), c(1, 3, 2), c(2, 1, 3),
                       c(2, 3, 1), c(3, 1, 2), c(3, 2, 1))
  signs <- as.matrix(expand.grid(rep(list(c(-1, 1)), 3)))
  for (p in permutations) for (i in seq_len(nrow(signs))) {
    a <- diag(4)
    a[1:3, 1:3] <- diag(3)[, p] %*% diag(signs[i, ] * c(2, 3, 4))
    a[1:3, 4] <- c(11, -17, 29)
    im <- as_thx_image(x, affine = a)
    m <- injury_mesh(im)
    expect_equal(mesh_signed_volume(m), 8 * 24, tolerance = 1e-7)
    expect_equal(m$summary$volume_ml, .192)
    centre <- colMeans(m$vertices)
    expected <- as.vector(a %*% c(.5, 1.5, 3.5, 1))[1:3]
    expect_equal(unname(centre), expected, tolerance = 1e-8)
    expect_identical(im$data, x)
  }
})

test_that("shear and translation affect vertices but not voxel volume", {
  x <- array(1L, c(2, 3, 4))
  a <- diag(c(2, 3, 4, 1)); a[1, 3] <- 1.7; a[2, 3] <- .6
  a[1:3, 4] <- c(-40, 15, 22)
  m <- injury_mesh(as_thx_image(x, affine = a))
  expect_equal(mesh_signed_volume(m), 24 * 24, tolerance = 1e-7)
  expect_equal(m$summary$volume_ml, .576)
})

test_that("classes and disconnected components retain identity and volume", {
  x <- array(0L, c(5, 5, 5)); x[1:2, 1, 1] <- 1L
  x[5, 5, 5] <- 1L; x[2, 2, 1] <- 2L
  m <- injury_mesh(x, pixdim = c(1, 1, 1))
  expect_equal(m$summary$n_voxels, c(3, 1))
  expect_equal(sort(unique(m$component[m$label == 1])), c(1L, 2L))
  expect_equal(mesh_signed_volume(m, 1), 3)
  expect_equal(mesh_signed_volume(m, 2), 1)
  selected <- injury_mesh(x, select = 2L, pixdim = c(1, 1, 1))
  expect_true(all(selected$label == 2L))
  expect_equal(selected$summary$volume_ml, .001)
})

test_that("empty meshes and explicit geometry limits are handled", {
  e <- injury_mesh(array(0L, c(2, 2, 2)), pixdim = c(1, 1, 1))
  expect_equal(dim(e$vertices), c(0L, 3L))
  expect_equal(dim(e$triangles), c(0L, 3L))
  expect_s3_class(plot_injury_3d(e), "ggplot")
  expect_error(injury_mesh(array(1L, c(1, 1, 1)), pixdim = c(1, 1, 1), max_triangles = 10),
               "exceeds")
  expect_error(injury_mesh(array(NA_real_, c(2, 2, 2)), pixdim = c(1, 1, 1)), "finite")
  expect_error(injury_mesh(array(.5, c(2, 2, 2)), pixdim = c(1, 1, 1)), "integer")
  m <- injury_mesh(array(1L, c(1, 1, 1)), pixdim = c(1, 1, 1))
  expect_error(plot_injury_3d(m, elevation = 90), "elevation")
  expect_error(plot_injury_3d(m, opacity = -1), "opacities")
  expect_s3_class(plot_injury_3d(m), "ggplot")
  expect_gt(nrow(plot_injury_3d(m)$data), 0)
})

test_that("viewer payload preserves geometry and quantization bounds", {
  skip_if_not_installed("htmlwidgets")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("jsonlite")
  x <- as_thx_image(array(seq(-1000, 1000, length.out = 24), c(2, 3, 4)),
                     pixdim = c(1, 2, 3))
  m <- as_thx_image(array(1L, c(2, 3, 4)), affine = x$affine)
  w <- view_thorax(x, m)
  expect_s3_class(w, "htmlwidget")
  expect_equal(w$x$dims, c(2L, 3L, 4L))
  expect_equal(w$x$affine, unname(x$affine))
  raw <- jsonlite::base64_dec(w$x$intensity)
  q <- readBin(raw, "integer", n = 24, size = 2L, signed = FALSE, endian = "little")
  decoded <- w$x$intensity_min + q * w$x$intensity_step
  expect_lte(max(abs(decoded - as.vector(x$data))), w$x$intensity_step / 2 + 1e-9)
  expect_equal(w$x$classes[[1]]$volume_ml, .144)
  expect_length(w$x$mesh$triangles, 3 * nrow(injury_mesh(m)$triangles))
  expect_true(length(w$prepend) > 0)
  bad <- m; bad$affine[1, 4] <- 100
  expect_error(view_thorax(x, bad), "same physical grid")
  expect_error(view_thorax(x, m, max_voxels = 10), "payload budget")
})

test_that("smooth meshes are closed, outward and close to the voxel volume", {
  skip_if_not_installed("rmarchingcubes")
  x <- array(0L, c(16, 16, 16))
  x[4:13, 4:13, 4:13] <- 3L
  x[2:3, 2:3, 2:3] <- 5L
  aff <- diag(c(-2, 2, 3, 1))
  m <- injury_mesh(as_thx_image(x, affine = aff), method = "smooth", smooth = 0)
  expect_s3_class(m, "thx_mesh")
  expect_true(m$smoothed == FALSE)
  expect_setequal(m$summary$label, c(3, 5))
  # the enclosed volume of the cube surface is positive (outward winding)
  # and near the voxel volume despite the reflected axis
  cube <- m$label == 3
  vol <- thoraximagR:::signed_volume(m$vertices, m$triangles[cube, , drop = FALSE])
  expect_gt(vol, 0)
  expect_equal(vol / 1000, m$summary$volume_ml[m$summary$label == 3], tolerance = 0.15)
  # volumes always come from the voxels, smoothing or not
  s <- injury_mesh(as_thx_image(x, affine = aff), method = "smooth", smooth = 20)
  expect_equal(s$summary$volume_ml, m$summary$volume_ml)
  expect_true(s$smoothed)
  coarse <- injury_mesh(as_thx_image(x, affine = aff), method = "smooth", step = 2)
  expect_lt(nrow(coarse$triangles), nrow(m$triangles))
  expect_error(injury_mesh(x, pixdim = c(1, 1, 1), method = "smooth", step = 0),
               class = "thoraximagR_error_input")
  expect_error(injury_mesh(x, pixdim = c(1, 1, 1), smooth = -1),
               class = "thoraximagR_error_input")
})

test_that("anatomy meshes take the colours and groups of the label scheme", {
  skip_if_not_installed("rmarchingcubes")
  labs <- thx_labels("anatomy")
  m <- injury_mesh(thx_example("thorax_anatomy"), labels = labs,
                   select = c(9, 21), method = "smooth", step = 2)
  expect_equal(m$summary$colour, labs$colour[match(c(9, 21), labs$label)])
  expect_equal(m$summary$group, c("sternum", "rib"))
  expect_s3_class(plot_injury_3d(m, legend = FALSE), "ggplot")
})

test_that("view_3d() builds one coloured trace per structure", {
  skip_if_not_installed("plotly")
  m <- injury_mesh(thx_example("chest_trauma", "mask"))
  lungs <- injury_mesh(thx_example("chest_trauma", "lungs"),
                       labels = thx_labels("lungs"))
  w <- view_3d(m, context = lungs, title = "Phantom")
  expect_s3_class(w, "plotly")
  traces <- Filter(function(d) identical(d$type, "mesh3d"), w$x$data)
  expect_length(traces, nrow(lungs$summary) + nrow(m$summary))
  cols <- vapply(traces, function(d) d$color, character(1))
  expect_equal(tail(cols, nrow(m$summary)), m$summary$colour)
  expect_equal(traces[[1]]$opacity, 0.15)
  small <- view_3d(m, max_triangles = 2000)
  n <- sum(vapply(Filter(function(d) identical(d$type, "mesh3d"), small$x$data),
                  function(d) length(d$i), integer(1)))
  expect_lte(n, 2000)
  expect_error(view_3d(m, opacity = 2), class = "thoraximagR_error_input")
  expect_error(view_3d(list()), class = "thoraximagR_error_input")
})

test_that("view_thorax() packs the CT, labels and mesh into one widget", {
  skip_if_not_installed("htmlwidgets")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("jsonlite")
  w <- view_thorax(thx_example("chest_trauma"), thx_example("chest_trauma", "mask"))
  expect_s3_class(w, "htmlwidget")
  expect_equal(w$x$window_width, 1500)
  expect_equal(w$x$window_level, -600)
  expect_equal(unlist(w$x$dims), c(128, 96, 48))
  mirrored <- read_image(thx_example("chest_trauma", "mask"))
  mirrored$affine[1, ] <- -mirrored$affine[1, ]
  expect_error(view_thorax(thx_example("chest_trauma"), mirrored),
               class = "thoraximagR_error_input")
})
