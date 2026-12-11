# Reproducible, exhaustive package checks against independent Nibabel counts.
# Run inventory_raw.py first. Set THORAXIMAGR_CASE_MANIFEST to its cases.csv.
# Run from the source-package root. No segmenter is trained or evaluated here.
devtools::load_all(quiet = TRUE)
manifest <- Sys.getenv("THORAXIMAGR_CASE_MANIFEST")
if (!file.exists(manifest)) stop("Set THORAXIMAGR_CASE_MANIFEST to cases.csv")
output <- Sys.getenv("THORAXIMAGR_VALIDATION_OUTPUT", "validation/results")
dir.create(output, recursive = TRUE, showWarnings = FALSE)
cases <- read.csv(manifest, stringsAsFactors = FALSE)
reference <- read.csv(file.path(output, "independent-reference.csv"), stringsAsFactors = FALSE)
dataset_filter <- Sys.getenv("THORAXIMAGR_DATASET")
if (nzchar(dataset_filter)) cases <- cases[cases$dataset == dataset_filter, ]
if (!nrow(cases)) stop("No cases selected")
checkpoint <- file.path(dirname(manifest), "r-checkpoints")
dir.create(checkpoint, showWarnings = FALSE)
workers <- as.integer(Sys.getenv("THORAXIMAGR_WORKERS", "1"))
stopifnot(is.finite(workers), workers >= 1, workers <= 8)
source_fingerprint <- tools::md5sum(c(sort(list.files("R", full.names = TRUE)),
                                    "validation/validate-raw.R"))

one <- function(i) {
  case <- cases[i, ]
  ref <- reference[reference$dataset == case$dataset & reference$id == case$id, ]
  # Ignore columns belonging only to other datasets, so checkpoint identity
  # is stable as independently verified archives are added to the manifest.
  ref <- ref[, !vapply(ref, function(x) all(is.na(x) | x == ""), logical(1)), drop = FALSE]
  rownames(ref) <- NULL
  key <- paste(case$dataset, case$id, sep = "-")
  saved <- file.path(checkpoint, paste0(key, ".rds"))
  if (file.exists(saved)) {
    prior <- readRDS(saved)
    if (identical(prior$source_fingerprint, source_fingerprint) &&
        identical(prior$reference, ref) && prior$status == "passed") return(prior)
  }
  start <- proc.time()[[3]]
  result <- tryCatch({
    ct <- read_image(case$image)
    values <- ct$data
    checks <- c(dimensions = paste(dim(values), collapse = "x") == ref$dimensions[1],
      finite_voxels = sum(is.finite(values)) == ref$finite_voxels[1],
      attenuation_min = min(values, na.rm = TRUE) == ref$hu_min[1],
      attenuation_max = max(values, na.rm = TRUE) == ref$hu_max[1])
    close <- function(a, b) abs(a - b) <= 1e-5 + 1e-6 * abs(b)
    details <- list()
    if (case$dataset == "effusion") {
      m <- read_image(case$mask)
      thoraximagR:::assert_same_grid(ct, m)
      vol <- lesion_volumes(m, labels = data.frame(label = 1:3,
        name = c("lung", "pleural fluid", "pericardial fluid")), components = FALSE)
      lung <- m; lung$data <- array(as.integer(m$data == 1), dim(m$data))
      aer <- lung_aeration(ct, lung)
      density <- lung_density(ct, lung)
      checks <- c(checks,
        labelled_volumes = all(close(vol$volume_ml, unlist(ref[1, paste0("label_", 1:3, "_ml")], use.names = FALSE))),
        aeration = all(close(aer$volume_ml, unlist(ref[1, c("hyper_ml", "normal_ml", "poor_ml", "non_ml")], use.names = FALSE))),
        mean_attenuation = if (density$lung_ml > 0) close(density$mean_hu, ref$lung_mean_hu) else is.na(density$mean_hu),
        conservation = close(sum(aer$volume_ml) + aer$outside_ml[1] + aer$missing_ml[1], vol$volume_ml[1]))
      details <- data.frame(dataset = case$dataset, id = case$id,
        lung_ml = vol$volume_ml[1], pleural_ml = vol$volume_ml[2], pericardial_ml = vol$volume_ml[3],
        mean_lung_hu = density$mean_hu, perc15_lung_hu = density$perc15_hu,
        normal_pct = aer$percent[2], poor_pct = aer$percent[3], non_pct = aer$percent[4],
        hyper_pct = aer$percent[1], missing_ml = aer$missing_ml[1],
        fluid_median_hu = if (any(m$data == 2)) median(ct$data[m$data == 2]) else NA_real_,
        voxel_ml = abs(det(ct$affine[1:3, 1:3])) / 1000)
    } else if (case$dataset == "anatomy") {
      masks <- sort(list.files(case$masks, pattern = "nii.gz$", full.names = TRUE))
      details <- lapply(masks, function(path) {
        m <- read_image(path)
        structure <- sub(".nii.gz$", "", basename(path))
        target <- ref[ref$structure == structure, ]
        grid_ok <- tryCatch({thoraximagR:::assert_same_grid(ct, m); TRUE},
                            thoraximagR_error_input = function(e) FALSE)
        values <- if (isTRUE(as.logical(target$mask_binary))) 1L else
          sort(unique(m$data[!is.na(m$data) & m$data > 0]))
        if (!length(values)) values <- 1L
        measured <- lesion_volumes(m, labels = data.frame(label = values,
          name = paste(structure, values)), components = FALSE)
        volume <- sum(measured$volume_ml)
        ok <- nrow(target) == 1 && close(volume, target$mask_ml) &&
          identical(grid_ok, as.logical(target$grid_matches))
        data.frame(dataset = case$dataset, id = case$id, structure = structure,
          volume_ml = volume, n_voxels = sum(measured$n_voxels),
          reference_delta_ml = volume - target$mask_ml,
          grid_matches = grid_ok, foreground_labels = paste(values, collapse = ";"),
          binary_source = as.logical(target$mask_binary),
          agrees = ok)
      })
      details <- do.call(rbind, details)
      checks <- c(checks, all_masks = nrow(details) == nrow(ref),
                  volumes = all(details$agrees))
      # Lobe aeration exercises the full CT using the five anatomical masks.
      lobes <- ct; lobes$data <- array(0L, dim(ct$data))
      names <- thx_labels("anatomy")$source[1:5]
      if (all(details$grid_matches[match(names, details$structure)])) {
        for (j in seq_along(names)) {
          m <- read_image(file.path(case$masks, paste0(names[j], ".nii.gz")))
          lobes$data[m$data != 0] <- j
        }
        lobar <- lung_aeration(ct, lobes, by_label = TRUE, labels = thx_labels("lobes"))
        if (nrow(lobar)) {
          lobar$id <- case$id
          write.csv(lobar, file.path(checkpoint, paste0(key, "-lobes.csv")), row.names = FALSE)
        }
      }
    } else if (case$dataset == "ptx498") {
      m <- read_image(case$mask)
      ar <- mask_area(m)
      checks["dimensions"] <- paste(dim(ct$data)[1:2], collapse = "x") ==
        paste(strsplit(ref$dimensions[1], "x", fixed = TRUE)[[1]][1:2], collapse = "x")
      checks <- c(checks, mask_pixels = ar$n_pixels == ref$mask_pixels,
                  no_invented_calibration = is.na(ar$area_mm2))
      details <- data.frame(dataset = case$dataset, id = case$id,
        site = ref$site, n_pixels = ar$n_pixels, image_fraction = ar$image_fraction,
        png_nifti_equivalent = ref$png_nifti_equivalent)
    } else {
      # These scans have case-level findings, not voxel ground truth.
      details <- data.frame(dataset = case$dataset, id = case$id,
        hu_min = min(values), hu_max = max(values), finite_fraction = mean(is.finite(values)),
        spacing_x_mm = ct$pixdim[1], spacing_y_mm = ct$pixdim[2], spacing_z_mm = ct$pixdim[3])
      # Exercise the actual plotting path on every scan, one central slice.
      p <- plot_slice(ct, window = "lung")
      checks <- c(checks, slice_plot = inherits(p, "ggplot"))
    }
    list(status = if (all(checks)) "passed" else "failed", checks = length(checks),
         error = paste(names(checks)[!checks], collapse = ";"), details = details)
  }, error = function(e) list(status = "error", checks = 0, error = conditionMessage(e), details = NULL))
  result$dataset <- case$dataset; result$id <- case$id
  result$seconds <- proc.time()[[3]] - start
  result$source_fingerprint <- source_fingerprint
  result$reference <- ref
  saveRDS(result, file.path(checkpoint, paste0(key, ".rds")))
  message(i, "/", nrow(cases), " ", key, " ", result$status)
  result
}

if (.Platform$OS.type == "unix" && workers > 1) {
  results <- parallel::mclapply(seq_len(nrow(cases)), one, mc.cores = workers, mc.preschedule = FALSE)
} else results <- lapply(seq_len(nrow(cases)), one)
status <- do.call(rbind, lapply(results, function(x) data.frame(
  dataset = x$dataset, id = x$id, status = x$status, checks = x$checks,
  seconds = x$seconds, error = x$error)))
write.csv(status, file.path(output, "package-case-status.csv"), row.names = FALSE)
for (dataset in unique(cases$dataset)) {
  rows <- lapply(results[vapply(results, function(x) x$dataset == dataset, logical(1))], `[[`, "details")
  write.csv(dplyr::bind_rows(rows), file.path(output, paste0("package-", dataset, ".csv")), row.names = FALSE)
}
lobes <- lapply(list.files(checkpoint, pattern = "-lobes.csv$", full.names = TRUE), read.csv)
write.csv(dplyr::bind_rows(lobes), file.path(output, "package-lobar-aeration.csv"), row.names = FALSE)
capture.output(sessionInfo(), file = file.path(output, "session-info.txt"))
print(table(status$dataset, status$status))
if (any(status$status != "passed")) stop("Some raw-data checks failed; inspect package-case-status.csv")
