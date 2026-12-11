# Small reproducible benchmark; reports volume-only processing separately
# from the richer connected-component result. Times are hardware dependent.
devtools::load_all(quiet = TRUE)
m <- read_image(thx_example("chest_trauma", "mask"))
full <- lesion_volumes(m)
fast <- lesion_volumes(m, components = FALSE)
stopifnot(identical(full$n_voxels, fast$n_voxels), identical(full$volume_ml, fast$volume_ml))
run <- function(components) {
  times <- replicate(5, system.time(lesion_volumes(m, components = components))[["elapsed"]])
  data.frame(components = components, repetitions = length(times), median_seconds = median(times),
              min_seconds = min(times), max_seconds = max(times), voxels = length(m$data))
}
write.csv(rbind(run(TRUE), run(FALSE)), "validation/results/volume-benchmark.csv", row.names = FALSE)
