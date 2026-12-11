# Build the thoracic anatomy example in inst/extdata/anatomy/ from the
# TotalSegmentator v2 small subset (Wasserthal et al. 2023, CC BY 4.0,
# https://doi.org/10.5281/zenodo.10047263), case s0511.
#
# Only the segmentation masks are used, not the CT itself: 49 masks of
# lungs, ribs, shoulder girdle, thoracic spine and mediastinum are merged
# into one label map (scheme thx_labels("anatomy")), resampled from 1.5 mm
# to 3 mm by taking every second voxel (exact nearest-neighbour), cropped
# to the thorax and stored in RAS order.
#
# Run from the package root with the case's segmentation folder:
#   THORAXIMAGR_TOTALSEG_CASE=/path/to/s0511/segmentations \
#     Rscript data-raw/make_thorax_anatomy.R

devtools::load_all(quiet = TRUE)

case <- Sys.getenv("THORAXIMAGR_TOTALSEG_CASE")
stopifnot(nzchar(case), dir.exists(case))
out_dir <- file.path("inst", "extdata", "anatomy")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

labels <- thx_labels("anatomy")
files <- lapply(strsplit(labels$source, ";"),
                function(s) file.path(case, paste0(s, ".nii.gz")))
stopifnot(all(file.exists(unlist(files))))

ref <- reorient_ras(read_image(files[[1]][1]))
map <- array(0L, dim(ref$data))
for (i in seq_len(nrow(labels))) {
  for (f in files[[i]]) {
    m <- reorient_ras(read_image(f))
    stopifnot(identical(dim(m$data), dim(map)))
    map[m$data != 0] <- labels$label[i]
  }
}

# 3 mm: every second voxel
keep <- lapply(dim(map), function(n) seq(1L, n, by = 2L))
small <- map[keep[[1]], keep[[2]], keep[[3]], drop = FALSE]
aff <- ref$affine
aff[1:3, 1:3] <- aff[1:3, 1:3] * 2

# crop to the labelled structures with a 3-voxel margin
idx <- which(small != 0, arr.ind = TRUE)
lo <- pmax(apply(idx, 2, min) - 3L, 1L)
hi <- pmin(apply(idx, 2, max) + 3L, dim(small))
crop <- small[lo[1]:hi[1], lo[2]:hi[2], lo[3]:hi[3], drop = FALSE]
aff[1:3, 4] <- aff[1:3, 4] + aff[1:3, 1:3] %*% (lo - 1)
storage.mode(crop) <- "integer"

# Drop detached fragments (automatic masks hold a few stray voxels):
# keep each structure's 26-connected parts of at least 10 % of its largest.
removed <- 0L
for (l in labels$label) {
  sel <- crop == l
  comp <- label_components(sel, connectivity = 26L)
  size <- tabulate(comp[comp > 0])
  small <- which(size < 0.1 * max(size))
  if (length(small)) {
    crop[comp %in% small] <- 0L
    removed <- removed + sum(size[small])
  }
}
cat("removed", removed, "fragment voxels\n")

img <- new_thx_image(crop, affine_pixdim(aff), aff, NA_character_)
write_image(img, file.path(out_dir, "thorax_anatomy.nii.gz"))

# Reference volumes at 3 mm, for tests
vol <- lesion_volumes(img, labels = labels[, c("label", "name")])
readr::write_csv(
  data.frame(label = vol$label, name = vol$name,
             volume_ml = round(vol$volume_ml, 3)),
  file.path(out_dir, "anatomy_volumes.csv")
)
cat("grid", dim(crop), "size",
    file.size(file.path(out_dir, "thorax_anatomy.nii.gz")), "bytes\n")
