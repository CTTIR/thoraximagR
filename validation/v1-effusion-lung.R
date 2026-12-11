# V1: pleural effusion volume, the Mergo formula, fluid attenuation and lung
# aeration on the expert-reviewed masks of the TotalSegmentator effusion
# training set (Wasserthal 2026, Zenodo 20272295, CC BY 4.0; 600 chest CTs,
# labels 1 lung, 2 pleural effusion, 3 pericardial effusion).
#
# The data are not part of the package. Set THORAXIMAGR_EFFUSION_ZIP to
# Dataset315_pleural_pericard_effusion.zip from
# https://doi.org/10.5281/zenodo.20272295. Files are extracted one case at
# a time to a temporary folder that is removed afterwards; only summary
# numbers with the dataset's own case ids are written.
#
#   Rscript validation/v1-effusion-lung.R
#
# THORAXIMAGR_VALIDATION_OUTPUT selects the output directory (default
# validation/results). THORAXIMAGR_V1_MAX limits the number of effusion
# cases (default: all).
suppressPackageStartupMessages(library(thoraximagR))

zip <- Sys.getenv("THORAXIMAGR_EFFUSION_ZIP")
if (!nzchar(zip) || !file.exists(zip)) {
  stop("Set THORAXIMAGR_EFFUSION_ZIP to Dataset315_pleural_pericard_effusion.zip.")
}
out_dir <- Sys.getenv("THORAXIMAGR_VALIDATION_OUTPUT", "validation/results")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
max_cases <- as.integer(Sys.getenv("THORAXIMAGR_V1_MAX", "100000"))

members <- utils::unzip(zip, list = TRUE)$Name
if (any(grepl("^/|^[A-Za-z]:|(^|/)\\.\\.(/|$)", members))) {
  stop("Archive members must be relative paths inside the extraction directory.")
}
labels <- members[grepl("^labelsTr/.*\\.nii\\.gz$", members)]
ids <- sub("^labelsTr/(.*)\\.nii\\.gz$", "\\1", labels)
message(length(ids), " cases in the archive")

lab <- tibble::tibble(label = 1:3,
                      name = c("lung", "pleural effusion", "pericardial effusion"))

# Mergo inputs measured on the mask of one side: the greatest depth of the
# collection, taken as the longest run of fluid along the anteroposterior
# axis at any left-right position and slice (on CT the depth is measured
# perpendicular to the dependent chest wall), and the craniocaudal length
# (number of slices with fluid times the slice spacing), both in cm.
mergo_inputs <- function(side_mask, vox) {
  depth_mm <- max(apply(side_mask, c(1, 3), sum)) * vox[2]
  length_mm <- sum(apply(side_mask, 3, any)) * vox[3]
  c(depth_cm = depth_mm / 10, length_cm = length_mm / 10)
}

one <- function(id) {
  tmp <- tempfile("thx-v1-")
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  files <- c(sprintf("labelsTr/%s.nii.gz", id), sprintf("imagesTr/%s_0000.nii.gz", id))
  utils::unzip(zip, files = files, exdir = tmp)
  m <- read_image(file.path(tmp, files[1]))
  if (!any(m$data == 2)) return(NULL)
  ct <- read_image(file.path(tmp, files[2]))
  vox <- abs(m$pixdim)
  vol <- lesion_volumes(m, labels = lab)
  lungs <- m
  lungs$data <- array(as.integer(m$data == 1), dim(m$data))
  aer <- lung_aeration(ct, lungs)
  # Sides from world x of the voxel centres, split at the midline between
  # the lungs (RAS: world x increases towards the patient's right). The
  # scanner origin is not reliably centred on the patient.
  ijk <- which(m$data == 2, arr.ind = TRUE)
  xyz <- voxel_to_world(m, ijk)
  lung_x <- voxel_to_world(m, which(m$data == 1, arr.ind = TRUE))[, 1]
  midline <- mean(range(lung_x))
  side <- ifelse(xyz[, 1] > midline, "right", "left")
  res <- lapply(c("right", "left"), function(s) {
    sel <- ijk[side == s, , drop = FALSE]
    if (nrow(sel) < 50) return(NULL)
    sm <- array(FALSE, dim(m$data)); sm[sel] <- TRUE
    mi <- mergo_inputs(sm, vox)
    data.frame(id = id, side = s,
               voxel_ml = nrow(sel) * prod(vox) / 1000,
               depth_cm = mi[["depth_cm"]], length_cm = mi[["length_cm"]],
               mergo_ml = htx_volume_mergo(mi[["depth_cm"]], mi[["length_cm"]]),
               fluid_hu_median = stats::median(ct$data[sel]))
  })
  sides <- do.call(rbind, res)
  if (is.null(sides)) return(NULL)
  sides$lung_ml <- vol$volume_ml[vol$label == 1]
  sides$pericardial_ml <- vol$volume_ml[vol$label == 3]
  sides$lung_normal_pct <- aer$percent[aer$compartment == "normally aerated"]
  sides$lung_poor_pct <- aer$percent[aer$compartment == "poorly aerated"]
  sides$lung_non_pct <- aer$percent[aer$compartment == "non-aerated"]
  sides$slice_mm <- vox[3]
  sides
}

rows <- list(); n <- 0L
for (id in ids) {
  r <- tryCatch(one(id), error = function(e) {
    message(id, ": ", conditionMessage(e)); NULL
  })
  if (!is.null(r)) {
    rows[[length(rows) + 1L]] <- r; n <- n + 1L
    if (n %% 10 == 0) message(n, " effusion cases")
    if (n >= max_cases) break
  }
}
per_side <- do.call(rbind, rows)
utils::write.csv(per_side, file.path(out_dir, "v1-effusion-per-side.csv"), row.names = FALSE)

agree <- function(x, label) {
  d <- x$mergo_ml - x$voxel_ml
  data.frame(
    subset = label,
    measure = c("effusions (sides)", "median voxel volume (mL)",
                "Mergo bias (mL)", "Mergo lower LoA (mL)", "Mergo upper LoA (mL)",
                "median ratio Mergo/voxel", "Spearman Mergo vs voxel"),
    value = c(nrow(x), stats::median(x$voxel_ml), mean(d),
              mean(d) - 1.96 * stats::sd(d), mean(d) + 1.96 * stats::sd(d),
              stats::median(x$mergo_ml / x$voxel_ml),
              stats::cor(x$mergo_ml, x$voxel_ml, method = "spearman"))
  )
}
first <- per_side[!duplicated(per_side$id), ]
summ <- rbind(
  agree(per_side, "all"),
  agree(per_side[per_side$voxel_ml >= 100, ], ">= 100 mL"),
  data.frame(subset = "all",
             measure = c("cases", "median fluid HU", "IQR fluid HU low",
                         "IQR fluid HU high", "median lung volume (mL)",
                         "median lung normally aerated (%)"),
             value = c(nrow(first), stats::median(per_side$fluid_hu_median),
                       stats::quantile(per_side$fluid_hu_median, .25),
                       stats::quantile(per_side$fluid_hu_median, .75),
                       stats::median(first$lung_ml),
                       stats::median(first$lung_normal_pct)))
)
summ$value <- signif(summ$value, 4)
utils::write.csv(summ, file.path(out_dir, "v1-effusion-summary.csv"), row.names = FALSE)
print(summ, row.names = FALSE)
