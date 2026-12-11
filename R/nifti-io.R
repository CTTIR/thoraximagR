#' Read, Create and Write Images
#'
#' `thoraximagR` keeps an image as a small list of class `thx_image`: the voxel
#' array, the voxel size in mm and the 4 x 4 voxel-to-world matrix. The
#' metric functions accept this object or a plain array with a voxel size,
#' so images read with any NIfTI reader can be used.
#'
#' - `read_image()` reads a NIfTI file (`.nii` or `.nii.gz`) with 'RNifti'.
#' - `as_thx_image()` wraps an array.
#' - `write_image()` writes a `thx_image` to a NIfTI file.
#'
#' World coordinates follow the NIfTI convention: millimetres in RAS
#' orientation, so x increases towards the patient's right, y towards
#' anterior and z towards superior. The array itself may be stored in any
#' orientation (e.g. LAS); the affine says how. The plots use the affine to
#' show every image in radiological orientation.
#'
#' `read_image()` takes the sform when it is set and the qform otherwise
#' (as nibabel and FSL do), derives the voxel size from that matrix, drops
#' trailing dimensions of length 1 and pads 2D images to 3D. A true 4D
#' image (several volumes) is refused unless `volume` picks one.
#' Metre and micrometre spatial units, including affine translations, are
#' converted to mm. For legacy files with unspecified units the default
#' assumes mm and records `spatial_units_source = "unknown_assumed_mm"`;
#' use `unknown_units = "error"` when that assumption is not justified.
#'
#' @param path Character. Path to a NIfTI file.
#' @param volume Integer or `NULL`. For a 4D file, the volume to read.
#' @param unknown_units Policy for a file with unspecified spatial units:
#'   `"mm"` (compatible assumption) or `"error"` (strict input validation).
#' @param x A numeric or integer array with 2 or 3 dimensions.
#' @param pixdim Numeric vector of length 3. Voxel size in mm.
#' @param affine 4 x 4 numeric matrix mapping 0-based voxel indices to
#'   world mm. `NULL` (the default) gives a diagonal matrix from `pixdim`.
#' @param img A `thx_image`.
#' @return `read_image()` and `as_thx_image()` return a `thx_image`: a list
#'   with `data` (array), `pixdim` (numeric, length 3), `affine` (4 x 4
#'   matrix) and `path` (character or `NA`). `write_image()` returns `path`
#'   invisibly.
#' @examples
#' img <- as_thx_image(array(0, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5))
#' img
#'
#' f <- tempfile(fileext = ".nii.gz")
#' write_image(img, f)
#' read_image(f)$pixdim
#' unlink(f)
#' @name thx_image
NULL

#' @rdname thx_image
#' @export
read_image <- function(path, volume = NULL, unknown_units = c("mm", "error")) {
  check_string(path)
  unknown_units <- rlang::arg_match(unknown_units)
  if (!is.null(volume) && (!is.numeric(volume) || length(volume) != 1L ||
      !is.finite(volume) || volume < 1 || volume != floor(volume))) {
    cli::cli_abort("{.arg volume} must be a positive integer.",
                   class = "thoraximagR_error_input")
  }
  if (!file.exists(path)) {
    cli::cli_abort("File not found: {.path {path}}",
                   class = "thoraximagR_error_input")
  }
  nii <- RNifti::readNifti(path)
  # xform() of the header: on a 2D image xform(nii) can return the data
  affine <- unclass(RNifti::xform(RNifti::niftiHeader(nii), useQuaternionFirst = FALSE))
  attributes(affine) <- list(dim = c(4L, 4L))
  spatial_unit <- bitwAnd(as.integer(RNifti::niftiHeader(nii)$xyzt_units), 7L)
  if (!spatial_unit %in% 0:3 || (spatial_unit == 0L && unknown_units == "error")) {
    cli::cli_abort("NIfTI spatial units are unspecified or unsupported.",
                   class = "thoraximagR_error_input")
  }
  affine[1:3, ] <- affine[1:3, ] * c(1, 1000, 1, .001)[spatial_unit + 1L]
  check_affine(affine)
  data <- as.array(nii)
  d <- dim(nii)
  attributes(data) <- list(dim = d)
  if (length(d) > 3L) {
    extra <- d[-(1:3)]
    if (all(extra == 1L)) {
      dim(data) <- d[1:3]
    } else if (!is.null(volume)) {
      if (length(d) != 4L || volume < 1 || volume > d[4]) {
        cli::cli_abort("{.arg volume} must be between 1 and {d[4]}.",
                       class = "thoraximagR_error_input")
      }
      data <- data[, , , volume]
      dim(data) <- d[1:3]
    } else {
      cli::cli_abort(c(
        "{.path {basename(path)}} has {length(d)} dimensions ({paste(d, collapse = ' x ')}).",
        "i" = "Choose one volume with {.arg volume}."
      ), class = "thoraximagR_error_input")
    }
  } else if (length(d) < 3L) {
    # RNifti drops trailing dimensions of extent 1 (single slices or rows)
    dim(data) <- c(d, rep(1L, 3L - length(d)))
  }
  out <- new_thx_image(data, affine_pixdim(affine), affine, path)
  out$spatial_units_source <- c("unknown_assumed_mm", "metre", "mm", "micrometre")[spatial_unit + 1L]
  out
}

#' @rdname thx_image
#' @export
as_thx_image <- function(x, pixdim = c(1, 1, 1), affine = NULL) {
  if (inherits(x, "thx_image")) {
    check_pixdim(x$pixdim)
    check_affine(x$affine)
    return(x)
  }
  if (!is.array(x) && !is.matrix(x)) {
    cli::cli_abort("{.arg x} must be an array.", class = "thoraximagR_error_input")
  }
  if (length(dim(x)) == 2L) {
    dim(x) <- c(dim(x), 1L)
  }
  if (length(dim(x)) != 3L || any(dim(x) < 1L) ||
      !(is.numeric(x) || is.logical(x)) || is.complex(x)) {
    cli::cli_abort("{.arg x} must have 2 or 3 dimensions.",
                   class = "thoraximagR_error_input")
  }
  if (is.null(affine)) {
    check_pixdim(pixdim)
    affine <- diag(c(pixdim, 1))
  } else {
    check_affine(affine)
    # The voxel size always follows from the affine, so that volumes,
    # ABC/2 and plots agree.
    from_affine <- affine_pixdim(affine)
    if (!missing(pixdim) &&
          !isTRUE(all.equal(as.numeric(pixdim), from_affine, tolerance = 1e-3))) {
      cli::cli_abort(c(
        "{.arg pixdim} does not match {.arg affine}.",
        "i" = "The affine gives {format(from_affine, digits = 4)} mm; leave {.arg pixdim} out."
      ), class = "thoraximagR_error_input")
    }
    pixdim <- from_affine
  }
  check_affine(affine)
  new_thx_image(x, as.numeric(pixdim), affine, NA_character_)
}

#' @rdname thx_image
#' @export
write_image <- function(img, path) {
  img <- as_thx_image(img)
  check_string(path)
  nii <- RNifti::asNifti(img$data)
  # RNifti drops trailing dimensions of extent 1, so set the voxel size in
  # the header rather than with pixdim<-, which expects one per dimension.
  hdr <- RNifti::niftiHeader(nii)
  hdr$pixdim[2:4] <- img$pixdim
  nii <- RNifti::asNifti(img$data, reference = hdr)
  RNifti::pixunits(nii) <- "mm"
  RNifti::sform(nii) <- structure(img$affine, code = 2L)
  # A qform cannot hold shear (e.g. gantry tilt): set it only for a rigid
  # matrix with scaling, else leave it unset so the sform is used.
  if (is_rigid_scaled(img$affine)) {
    RNifti::qform(nii) <- structure(img$affine, code = 2L)
  } else {
    RNifti::qform(nii) <- structure(img$affine, code = 0L)
  }
  RNifti::writeNifti(nii, path)
  invisible(path)
}

#' @export
print.thx_image <- function(x, ...) {
  d <- dim(x$data)
  rng <- suppressWarnings(range(x$data, na.rm = TRUE))
  cli::cli_text(
    "<thx_image> {paste(d, collapse = ' x ')} voxels of ",
    "{paste(format(x$pixdim, digits = 3), collapse = ' x ')} mm; ",
    "values {format(rng[1], digits = 4)} to {format(rng[2], digits = 4)}"
  )
  if (!is.na(x$path)) {
    cli::cli_text("File: {.path {x$path}}")
  }
  invisible(x)
}

#' Convert Between Voxel and World Coordinates
#'
#' Voxel indices are 1-based (R array indices); world coordinates are in mm
#' (RAS), from the image's voxel-to-world matrix.
#'
#' @param img A `thx_image` (see [as_thx_image()]).
#' @param ijk,xyz Numeric vector of length 3 or a matrix with 3 columns.
#' @return A matrix with 3 columns (`x`, `y`, `z` or `i`, `j`, `k`) and one
#'   row per point. `world_to_voxel()` returns fractional indices; round
#'   them to index the array.
#' @export
#' @examples
#' img <- as_thx_image(array(0, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5))
#' voxel_to_world(img, c(1, 1, 1))
#' voxel_to_world(img, c(3, 1, 2))
#' world_to_voxel(img, c(1, 0, 5))
voxel_to_world <- function(img, ijk) {
  img <- as_thx_image(img)
  ijk <- as_points(ijk)
  out <- t(img$affine %*% rbind(t(ijk) - 1, 1))[, 1:3, drop = FALSE]
  colnames(out) <- c("x", "y", "z")
  out
}

#' @rdname voxel_to_world
#' @export
world_to_voxel <- function(img, xyz) {
  img <- as_thx_image(img)
  xyz <- as_points(xyz)
  out <- t(solve(img$affine) %*% rbind(t(xyz), 1))[, 1:3, drop = FALSE] + 1
  colnames(out) <- c("i", "j", "k")
  out
}

# Internal ----------------------------------------------------------------

new_thx_image <- function(data, pixdim, affine, path) {
  structure(
    list(data = data, pixdim = pixdim, affine = affine, path = path),
    class = "thx_image"
  )
}

# Turn an image argument plus optional pixdim into a thx_image. A path is
# read; an array uses `pixdim`.
resolve_image <- function(x, pixdim = NULL, arg = rlang::caller_arg(x),
                          call = rlang::caller_env()) {
  if (inherits(x, "thx_image")) {
    return(as_thx_image(x))
  }
  if (is.character(x) && length(x) == 1L) {
    return(read_image(x))
  }
  if (is.array(x) || is.matrix(x)) {
    if (is.null(pixdim)) {
      cli::cli_abort(
        "{.arg pixdim} is needed when {.arg {arg}} is a plain array.",
        class = "thoraximagR_error_input", call = call
      )
    }
    return(as_thx_image(x, pixdim = pixdim))
  }
  cli::cli_abort(
    "{.arg {arg}} must be a {.cls thx_image}, a file path or an array.",
    class = "thoraximagR_error_input", call = call
  )
}

# Voxel size (mm) from an affine: in-plane spacing from the first two
# columns; slice spacing perpendicular to the slice plane, so that for a
# gantry tilt (shear) the product is still the voxel volume.
affine_pixdim <- function(affine) {
  m <- affine[1:3, 1:3, drop = FALSE]
  p12 <- sqrt(colSums(m[, 1:2]^2))
  n <- c(m[2, 1] * m[3, 2] - m[3, 1] * m[2, 2],
         m[3, 1] * m[1, 2] - m[1, 1] * m[3, 2],
         m[1, 1] * m[2, 2] - m[2, 1] * m[1, 2])
  as.numeric(c(p12, abs(det(m)) / sqrt(sum(n^2))))
}

is_rigid_scaled <- function(affine, tol = 1e-4) {
  m <- affine[1:3, 1:3] %*% diag(1 / affine_pixdim(affine))
  isTRUE(all.equal(crossprod(m), diag(3), tolerance = tol,
                   check.attributes = FALSE))
}

check_pixdim <- function(pixdim, call = rlang::caller_env()) {
  if (!is.numeric(pixdim) || length(pixdim) != 3L || any(!is.finite(pixdim)) ||
        any(pixdim <= 0)) {
    cli::cli_abort("{.arg pixdim} must be 3 positive numbers (mm).",
                   class = "thoraximagR_error_input", call = call)
  }
  invisible(pixdim)
}

check_affine <- function(affine, call = rlang::caller_env()) {
  if (!is.matrix(affine) || !is.numeric(affine) || !all(dim(affine) == 4L) ||
      any(!is.finite(affine)) || !is.finite(det(affine)) || det(affine) == 0 ||
      max(abs(affine[4, ] - c(0, 0, 0, 1))) > 1e-10) {
    cli::cli_abort("{.arg affine} must be a finite invertible 4 x 4 affine matrix.",
                   class = "thoraximagR_error_input", call = call)
  }
  invisible(affine)
}

# Paired bare arrays inherit the reference coordinates. Images and paths
# already carry coordinates and must match; this never resamples data.
resolve_paired_image <- function(x, reference, arg = "mask") {
  out <- if (is.array(x) || is.matrix(x)) {
    as_thx_image(x, affine = reference$affine)
  } else {
    resolve_image(x, arg = arg)
  }
  assert_same_grid(reference, out, arg)
  out
}

assert_same_grid <- function(reference, other, arg = "mask", tolerance = 1e-5) {
  if (!identical(dim(reference$data), dim(other$data)) ||
      max(abs(reference$affine - other$affine)) > tolerance) {
    cli::cli_abort(c(
      "{.arg {arg}} must have the same physical grid (dimensions and affine) as the reference image.",
      "i" = "Resample explicitly; use nearest-neighbour interpolation for labels."
    ), class = "thoraximagR_error_input")
  }
  invisible(other)
}

as_points <- function(p, call = rlang::caller_env()) {
  if (is.data.frame(p)) {
    p <- as.matrix(p)
  }
  if (is.null(dim(p))) {
    if (length(p) != 3L) {
      cli::cli_abort("A point must have 3 coordinates.",
                     class = "thoraximagR_error_input", call = call)
    }
    p <- matrix(p, nrow = 1)
  }
  if (ncol(p) != 3L || !is.numeric(p)) {
    cli::cli_abort("Points must be a numeric matrix with 3 columns.",
                   class = "thoraximagR_error_input", call = call)
  }
  p
}

#' Reorient an Image to RAS Storage
#'
#' Permutes and flips the voxel array so that array axis 1 runs towards the
#' patient's right, axis 2 towards anterior and axis 3 towards superior,
#' and updates the affine so that every voxel keeps its world position.
#' Images stored in other orientations (e.g. LAS, as written by FSL) then
#' display and slice the same way as RAS images. Oblique images are
#' assigned to the nearest axes; nothing is resampled.
#'
#' The plot functions call this themselves, so slice numbers in plots
#' refer to the RAS-ordered array.
#'
#' @param img A `thx_image`, NIfTI path, or array (with `pixdim`).
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A `thx_image` in RAS storage order.
#' @export
#' @examples
#' las <- as_thx_image(array(1:24, c(2, 3, 4)), affine = diag(c(-1, 1, 1, 1)))
#' ras <- reorient_ras(las)
#' ras$affine
#' # the same voxel has the same world position
#' voxel_to_world(las, c(1, 1, 1))
#' voxel_to_world(ras, c(2, 1, 1))
reorient_ras <- function(img, pixdim = NULL) {
  img <- resolve_image(img, pixdim)
  a <- img$affine[1:3, 1:3, drop = FALSE]
  # world axis of each array axis: greedy by largest component
  w <- integer(3)
  used <- logical(3)
  for (j in order(-apply(abs(a), 2, max))) {
    cand <- order(-abs(a[, j]))
    k <- cand[!used[cand]][1]
    w[j] <- k
    used[k] <- TRUE
  }
  flip <- vapply(1:3, function(j) a[w[j], j] < 0, logical(1))
  perm <- order(w)                       # new axis k comes from old axis perm[k]
  if (identical(perm, 1:3) && !any(flip)) {
    return(img)
  }
  d <- dim(img$data)
  data <- img$data
  idx <- lapply(1:3, function(j) if (flip[j]) rev(seq_len(d[j])) else seq_len(d[j]))
  data <- data[idx[[1]], idx[[2]], idx[[3]], drop = FALSE]
  data <- aperm(data, perm)
  aff <- img$affine
  new <- diag(4)
  t0 <- aff[1:3, 4]
  for (k in 1:3) {
    j <- perm[k]
    col <- aff[1:3, j]
    if (flip[j]) {
      t0 <- t0 + col * (d[j] - 1)
      col <- -col
    }
    new[1:3, k] <- col
  }
  new[1:3, 4] <- t0
  out <- new_thx_image(data, affine_pixdim(new), new, img$path)
  out$spatial_units_source <- img$spatial_units_source
  out
}
