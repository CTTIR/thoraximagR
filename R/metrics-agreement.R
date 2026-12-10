#' Agreement Between Two Segmentations
#'
#' Compares two lesion masks on the same grid, e.g. a tool's segmentation
#' against a reader's, or two readers. Following Metrics Reloaded
#' (Maier-Hein et al. 2024), an overlap measure is paired with boundary
#' measures and with the volume difference, because Dice alone hides both
#' boundary errors and small missed lesions:
#'
#' - `dice` and `jaccard`: overlap of the two masks.
#' - `volume_a_ml`, `volume_b_ml`, `volume_diff_ml` (`b - a`) and
#'   `volume_diff_pct` (relative to `a`).
#' - `hd95_mm`: 95th percentile of the symmetric surface distances, and
#'   `hd_mm`, the maximum (Hausdorff distance).
#' - `assd_mm`: average symmetric surface distance.
#' - `nsd`: normalised surface Dice, the share of surface points of either
#'   mask that lie within `tolerance_mm` of the other mask's surface.
#'
#' Distances are measured in mm between the centres of surface voxels
#' (voxels of the mask with a 6-neighbour outside it), in world space, so
#' anisotropic and oblique voxels are handled. With more than `max_points`
#' surface voxels in a mask, an evenly spaced subset is used, which keeps
#' the boundary measures to within about a voxel on organ-sized masks.
#' When one mask is empty, the boundary measures are `NA` and Dice is 0 (1
#' when both are empty).
#'
#' @param a,b Masks (label maps) on the same grid: `thx_image`, NIfTI path
#'   or array. `a` is the reference.
#' @param label Integer or `NULL`. Compare this label only; `NULL`
#'   (default) compares all non-zero voxels.
#' @param tolerance_mm Numeric. Tolerance for `nsd`, in mm. Default 2.
#' @param max_points Integer. Largest number of surface points per mask
#'   used for the distances. Default 20000.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A one-row tibble with the columns described above.
#' @references Maier-Hein L, Reinke A, Godau P, et al. (2024). Metrics
#'   Reloaded: recommendations for image analysis validation. *Nature
#'   Methods* 21(2):195--212. \doi{10.1038/s41592-023-02151-z}
#' @export
#' @examples
#' a <- array(0L, c(30, 30, 10))
#' a[10:20, 10:20, 3:7] <- 1L
#' b <- a
#' b[21:22, 10:20, 3:7] <- 1L        # the second reader drew 2 mm wider
#' segmentation_agreement(a, b, pixdim = c(1, 1, 1))
segmentation_agreement <- function(a, b, label = NULL, tolerance_mm = 2,
                                   max_points = 20000L, pixdim = NULL) {
  ia <- resolve_image(a, pixdim)
  ib <- resolve_image(b, pixdim %||% ia$pixdim)
  if (!identical(dim(ia$data), dim(ib$data)) ||
        !isTRUE(all.equal(ia$affine, ib$affine, tolerance = 1e-3,
                          check.attributes = FALSE))) {
    cli::cli_abort(c(
      "{.arg a} and {.arg b} must be on the same grid.",
      "i" = "Resample one mask onto the other first, e.g. with {.fn apply_transform}."
    ), class = "thoraximagR_error_input")
  }
  if (!is.numeric(tolerance_mm) || length(tolerance_mm) != 1L ||
        is.na(tolerance_mm) || tolerance_mm < 0) {
    cli::cli_abort("{.arg tolerance_mm} must be one number >= 0.",
                   class = "thoraximagR_error_input")
  }
  sel <- function(x) {
    x[is.na(x)] <- 0
    if (is.null(label)) x != 0 else x == label
  }
  ma <- sel(ia$data)
  mb <- sel(ib$data)
  vox_ml <- abs(det(ia$affine[1:3, 1:3])) / 1000
  na <- sum(ma)
  nb <- sum(mb)
  inter <- sum(ma & mb)
  dice <- if (na + nb == 0) 1 else 2 * inter / (na + nb)
  jac <- if (na + nb == 0) 1 else inter / (na + nb - inter)

  dist <- if (na > 0 && nb > 0) {
    sa <- surface_points(ma, ia, max_points)
    sb <- surface_points(mb, ia, max_points)
    dab <- surface_distance(sa, sb)
    dba <- surface_distance(sb, sa)
    all_d <- c(dab, dba)
    list(hd95 = unname(stats::quantile(all_d, 0.95)), hd = max(all_d),
         assd = mean(all_d),
         nsd = (sum(dab <= tolerance_mm) + sum(dba <= tolerance_mm)) /
           length(all_d))
  } else {
    list(hd95 = NA_real_, hd = NA_real_, assd = NA_real_, nsd = NA_real_)
  }
  tibble::tibble(
    dice = dice, jaccard = jac,
    volume_a_ml = na * vox_ml, volume_b_ml = nb * vox_ml,
    volume_diff_ml = (nb - na) * vox_ml,
    volume_diff_pct = if (na > 0) 100 * (nb - na) / na else NA_real_,
    hd95_mm = dist$hd95, hd_mm = dist$hd, assd_mm = dist$assd,
    nsd = dist$nsd, tolerance_mm = tolerance_mm
  )
}

# World coordinates (mm) of the surface voxels of a logical mask: voxels
# in the mask with at least one 6-neighbour outside it (or at the edge).
surface_points <- function(m, img, max_points) {
  d <- dim(m)
  inner <- m
  shift_and <- function(axis, by) {
    idx <- lapply(d, seq_len)
    src <- idx
    if (by > 0) {
      idx[[axis]] <- seq_len(d[axis] - 1L)
      src[[axis]] <- seq.int(2L, d[axis])
    } else {
      idx[[axis]] <- seq.int(2L, d[axis])
      src[[axis]] <- seq_len(d[axis] - 1L)
    }
    nb <- array(FALSE, d)
    if (d[axis] > 1L) {
      nb[idx[[1]], idx[[2]], idx[[3]]] <- m[src[[1]], src[[2]], src[[3]]]
    }
    nb
  }
  for (ax in 1:3) {
    inner <- inner & shift_and(ax, 1L) & shift_and(ax, -1L)
  }
  ijk <- which(m & !inner, arr.ind = TRUE)
  if (nrow(ijk) > max_points) {
    ijk <- ijk[unique(round(seq(1, nrow(ijk), length.out = max_points))), ,
               drop = FALSE]
  }
  t(img$affine[1:3, 1:3] %*% t(ijk - 1) + img$affine[1:3, 4])
}

# For each row of p, the distance (mm) to the nearest row of q. Chunked so
# that memory stays bounded.
surface_distance <- function(p, q, chunk = 2000L) {
  qq <- rowSums(q^2)
  out <- numeric(nrow(p))
  for (s in seq(1L, nrow(p), by = chunk)) {
    i <- s:min(nrow(p), s + chunk - 1L)
    pc <- p[i, , drop = FALSE]
    d2 <- outer(rowSums(pc^2), qq, "+") - 2 * pc %*% t(q)
    out[i] <- sqrt(pmax(0, apply(d2, 1, min)))
  }
  out
}
