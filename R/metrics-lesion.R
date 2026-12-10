#' Thoracic Injury Label Scheme
#'
#' Label values and names of the injury classes used by `thoraximagR`: the
#' scheme of the example phantoms and of manual segmentations made for the
#' package. 1 PTX (pneumothorax), 2 HTX (haemothorax or other pleural
#' fluid), 3 contusion (pulmonary contusion), 4 laceration (pulmonary
#' laceration, including pneumatocele and haematoma within it), 5 rib
#' fracture (fracture site), 6 PM (pneumomediastinum), 7 SCE (subcutaneous
#' emphysema).
#'
#' Segmentations from other tools use their own values: pass a matching
#' tibble with columns `label` and `name` to [lesion_volumes()] instead.
#'
#' @param scheme Character. Only `"thoraximagR"` at present.
#' @return Tibble with `label` (integer), `name` (short name) and
#'   `description`.
#' @export
#' @examples
#' thx_labels()
thx_labels <- function(scheme = "thoraximagR") {
  scheme <- rlang::arg_match(scheme, "thoraximagR")
  tibble::tibble(
    label = 1:7,
    name = c("PTX", "HTX", "contusion", "laceration", "rib fracture",
             "PM", "SCE"),
    description = c(
      "Pneumothorax", "Haemothorax or other pleural fluid",
      "Pulmonary contusion", "Pulmonary laceration",
      "Rib fracture site", "Pneumomediastinum", "Subcutaneous emphysema"
    )
  )
}

#' Lesion Volumes from a Label Map
#'
#' Counts the voxels of each lesion class and converts them to millilitres
#' with the voxel volume of the image (the determinant of its voxel-to-world
#' matrix, so anisotropic and oblique voxels are handled). For each class it
#' also reports the number of separate lesions (connected components) and
#' the volume of the largest one.
#'
#' Every class of `labels` appears in the result, with volume 0 if it is
#' absent. Values in the mask that are not in `labels` are reported with a
#' message and `name = NA`.
#'
#' @param mask A label map: a `thx_image`, a NIfTI path, or an integer array
#'   (then `pixdim` is needed). 0 is background.
#' @param labels Tibble with columns `label` and `name`, e.g. from
#'   [thx_labels()]. Default `thx_labels("thoraximagR")`.
#' @param pixdim Numeric vector of length 3 (mm). Only for a plain array.
#' @param min_voxels Integer. Components smaller than this are not counted
#'   as lesions (their voxels still count towards the volume). Default 1.
#' @param connectivity Integer. 26 (default), 18 or 6; see
#'   [label_components()].
#' @return Tibble with one row per class: `label`, `name`, `n_voxels`,
#'   `volume_ml`, `n_components` and `largest_ml`.
#' @export
#' @examples
#' mask <- array(0L, c(40, 40, 10))
#' mask[5:14, 5:14, 2:6] <- 1L   # one pneumothorax block
#' mask[25:30, 25:30, 2:3] <- 3L # two contusions
#' mask[25:30, 25:30, 8:9] <- 3L
#' lesion_volumes(mask, pixdim = c(0.5, 0.5, 5))
lesion_volumes <- function(mask, labels = thx_labels("thoraximagR"),
                           pixdim = NULL, min_voxels = 1L,
                           connectivity = 26L) {
  img <- resolve_image(mask, pixdim)
  check_labels(labels)
  data <- img$data
  voxel_ml <- voxel_volume_mm3(img) / 1000

  present <- sort(unique(as.vector(data[!is.na(data) & data != 0])))
  if (any(present != round(present))) {
    cli::cli_abort(c(
      "The mask holds non-integer values ({.val {utils::head(present[present != round(present)], 3)}}).",
      "i" = "Masks must hold whole-number labels; resample masks with nearest-neighbour interpolation."
    ), class = "thoraximagR_error_input")
  }
  extra <- setdiff(present, labels$label)
  if (length(extra) > 0) {
    cli::cli_inform(
      "Mask values not in {.arg labels}: {.val {extra}}.",
      class = "thoraximagR_message_labels"
    )
  }
  all_labels <- c(labels$label, extra)
  names_all <- c(as.character(labels$name), rep(NA_character_, length(extra)))

  rows <- lapply(seq_along(all_labels), function(i) {
    in_label <- !is.na(data) & data == all_labels[i]
    n <- sum(in_label)
    if (n == 0L) {
      return(list(n = 0L, comp = 0L, largest = 0))
    }
    comp <- label_components(in_label, connectivity = connectivity)
    sizes <- tabulate(comp[comp > 0])
    sizes <- sizes[sizes >= min_voxels]
    list(n = n, comp = length(sizes),
         largest = if (length(sizes)) max(sizes) * voxel_ml else 0)
  })

  tibble::tibble(
    label = as.integer(all_labels),
    name = names_all,
    n_voxels = vapply(rows, function(r) as.integer(r$n), integer(1)),
    volume_ml = vapply(rows, function(r) r$n * voxel_ml, numeric(1)),
    n_components = vapply(rows, function(r) as.integer(r$comp), integer(1)),
    largest_ml = vapply(rows, function(r) r$largest, numeric(1))
  )
}

#' Label Connected Components
#'
#' Finds the separate objects (connected components) of a binary 3D mask,
#' e.g. to count fracture sites or separate air collections.
#'
#' @param x Logical or numeric array (non-zero = foreground), 2D or 3D.
#' @param connectivity Integer. Voxels touching by a face (6), a face or an
#'   edge (18), or a face, edge or corner (26, the default).
#' @return Integer array of the same dimensions: 0 for background, 1, 2, ...
#'   for the components, numbered by their first voxel in array order.
#' @export
#' @examples
#' x <- array(FALSE, c(5, 5, 1))
#' x[1:2, 1:2, 1] <- TRUE
#' x[4:5, 4:5, 1] <- TRUE
#' label_components(x)[, , 1]
#' max(label_components(x))
label_components <- function(x, connectivity = 26L) {
  if (!connectivity %in% c(6L, 18L, 26L)) {
    cli::cli_abort("{.arg connectivity} must be 6, 18 or 26.",
                   class = "thoraximagR_error_input")
  }
  d <- dim(x)
  if (is.null(d)) {
    cli::cli_abort("{.arg x} must be an array.", class = "thoraximagR_error_input")
  }
  if (length(d) == 2L) d <- c(d, 1L)
  fg <- as.vector(x != 0 & !is.na(x))
  out <- array(0L, dim(x))
  lin <- which(fg)
  n <- length(lin)
  if (n == 0L) {
    return(out)
  }
  ijk <- arrayInd(lin, d)

  # Forward half of the neighbourhood: every edge is listed once.
  off <- as.matrix(expand.grid(di = -1:1, dj = -1:1, dk = -1:1))
  dist <- rowSums(abs(off))
  keep <- switch(as.character(connectivity),
                 "6" = dist == 1, "18" = dist %in% 1:2, "26" = dist >= 1)
  off <- off[keep, , drop = FALSE]
  forward <- off[, 3] > 0 | (off[, 3] == 0 & off[, 2] > 0) |
    (off[, 3] == 0 & off[, 2] == 0 & off[, 1] > 0)
  off <- off[forward, , drop = FALSE]

  from <- integer(0)
  to <- integer(0)
  for (r in seq_len(nrow(off))) {
    nb <- sweep(ijk, 2, off[r, ], `+`)
    ok <- nb[, 1] >= 1 & nb[, 1] <= d[1] & nb[, 2] >= 1 & nb[, 2] <= d[2] &
      nb[, 3] >= 1 & nb[, 3] <= d[3]
    nb_lin <- nb[ok, 1] + (nb[ok, 2] - 1) * d[1] + (nb[ok, 3] - 1) * d[1] * d[2]
    pos <- match(nb_lin, lin)
    hit <- !is.na(pos)
    from <- c(from, which(ok)[hit])
    to <- c(to, pos[hit])
  }

  comp <- union_find(n, from, to)
  out[lin] <- match(comp, unique(comp))
  out
}

# Component representative (smallest index) for n nodes and edge lists,
# by repeated min-label propagation with pointer jumping.
union_find <- function(n, from, to) {
  lab <- seq_len(n)
  if (length(from) == 0L) {
    return(lab)
  }
  repeat {
    m <- pmin(lab[from], lab[to])
    pos <- c(lab[from], lab[to])
    val <- c(m, m)
    o <- order(pos, val)
    first <- !duplicated(pos[o])
    root_min <- val[o][first]
    roots <- pos[o][first]
    new <- lab
    new[roots] <- pmin(new[roots], root_min)
    new <- new[new]
    while (!identical(new, new[new])) new <- new[new]
    if (identical(new, lab)) break
    lab <- new
  }
  lab
}

# Volume of one voxel in mm^3 from the voxel-to-world matrix.
voxel_volume_mm3 <- function(img) {
  abs(det(img$affine[1:3, 1:3]))
}

check_labels <- function(labels, call = rlang::caller_env()) {
  if (!is.data.frame(labels) || !all(c("label", "name") %in% names(labels))) {
    cli::cli_abort(
      "{.arg labels} must be a data frame with columns {.field label} and {.field name}.",
      class = "thoraximagR_error_input", call = call
    )
  }
  invisible(labels)
}
