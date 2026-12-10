#' Clean a Lesion Mask
#'
#' Removes small connected parts of each label and, optionally, everything
#' outside a region mask. Automatic segmentations (e.g. from TotalSegmentator or a
#' network trained on another data set) often contain specks of a few
#' voxels, which inflate the lesion count and the number of components and
#' hardly change the volume. Removing components below a size is a common
#' post-processing step in lesion segmentation; the threshold is a
#' choice and should be reported with the results.
#'
#' @param mask Label map: `thx_image`, NIfTI path or array.
#' @param min_ml Numeric. Components smaller than this volume (mL) are
#'   removed. A single number for all labels, or a named vector by label
#'   name or number (labels not named keep all components). Default 0.01
#'   (10 mm^3).
#' @param region_mask Optional mask on the same grid, e.g. of the lungs or
#'   the thoracic cavity; voxels outside it are set to 0 first.
#' @param labels Tibble with `label` and `name`, used to match names in
#'   `min_ml`. Default `thx_labels("thoraximagR")`.
#' @param connectivity Integer. 6, 18 or 26 (default), see
#'   [label_components()].
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A `thx_image` with the cleaned label map. Its attribute
#'   `removed` is a tibble with, per label, the number of components and
#'   the volume removed.
#' @export
#' @examples
#' m <- array(0L, c(30, 30, 10))
#' m[5:15, 5:15, 3:6] <- 3L          # a contusion
#' m[25, 25, 8] <- 3L                # a speck
#' m[20:21, 2:3, 2] <- 5L            # a small SAH focus
#' out <- clean_lesion_mask(m, min_ml = c(contusion = 0.05), pixdim = c(1, 1, 1))
#' attr(out, "removed")
clean_lesion_mask <- function(mask, min_ml = 0.01, region_mask = NULL,
                              labels = thx_labels("thoraximagR"),
                              connectivity = 26L, pixdim = NULL) {
  img <- resolve_image(mask, pixdim)
  check_labels(labels)
  if (!is.numeric(min_ml) || anyNA(min_ml) || any(min_ml < 0)) {
    cli::cli_abort("{.arg min_ml} must hold numbers >= 0.",
                   class = "thoraximagR_error_input")
  }
  data <- img$data
  data[is.na(data)] <- 0
  if (!is.null(region_mask)) {
    bm <- resolve_image(region_mask, img$pixdim)
    if (!identical(dim(bm$data), dim(data))) {
      cli::cli_abort("{.arg region_mask} must have the grid of {.arg mask}.",
                     class = "thoraximagR_error_input")
    }
    data[is.na(bm$data) | bm$data == 0] <- 0
  }
  voxel_ml <- voxel_volume_mm3(img) / 1000
  present <- sort(unique(as.vector(data[data != 0])))
  threshold <- function(lab) {
    if (is.null(names(min_ml))) return(min_ml[1])
    nm <- labels$name[match(lab, labels$label)]
    hit <- c(min_ml[names(min_ml) == as.character(lab)],
             if (!is.na(nm)) min_ml[names(min_ml) == nm])
    if (length(hit)) hit[[1]] else 0
  }
  removed <- lapply(present, function(lab) {
    thr <- threshold(lab)
    sel <- data == lab
    comp <- label_components(sel, connectivity = connectivity)
    sizes <- tabulate(comp[comp > 0]) * voxel_ml
    small <- which(sizes < thr)
    if (length(small)) {
      data[comp %in% small] <<- 0
    }
    tibble::tibble(label = as.integer(lab),
                   name = labels$name[match(lab, labels$label)],
                   min_ml = thr, components_removed = length(small),
                   volume_removed_ml = sum(sizes[small]))
  })
  out <- new_thx_image(data, img$pixdim, img$affine, NA_character_)
  attr(out, "removed") <- if (length(removed)) do.call(rbind, removed) else
    tibble::tibble(label = integer(), name = character(), min_ml = numeric(),
                   components_removed = integer(), volume_removed_ml = numeric())
  out
}
