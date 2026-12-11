# Compose scientific renderings and labels without changing their geometry.
library(grid)
paths <- file.path("man/figures", paste0("anatomy-", c("skeleton", "organs", "posterior"), ".png"))
stopifnot(all(file.exists(paths)))
ragg::agg_png("man/figures/anatomy-atlas.png", width = 2400, height = 1260, res = 170)
grid.rect(gp = gpar(fill = "#101927", col = NA))
grid.text("THORACIC ANATOMY", x = .035, y = .96, just = "left",
          gp = gpar(col = "#EDF4FB", fontsize = 25, fontface = "bold"))
grid.text("Real segmentation masks  /  RAS world coordinates  /  3D surface rendering",
          x = .035, y = .92, just = "left", gp = gpar(col = "#AFC4D8", fontsize = 12))
titles <- c("Bony thorax", "Lobes and central organs", "Posterior oblique")
for (i in seq_along(paths)) {
  x <- (i - .5) / 3
  grid.raster(png::readPNG(paths[i]), x = x, y = .485, width = .30,
              interpolate = TRUE)
  grid.text(titles[i], x = x, y = .865, gp = gpar(col = "white", fontsize = 15, fontface = "bold"))
}
grid.text("38 anatomical structures  |  Volumes measured from voxels; smoothing is for display only",
          x = .035, y = .075, just = "left", gp = gpar(col = "#D0DEE9", fontsize = 11))
grid.text("TotalSegmentator v2, case s0511 · Wasserthal et al. (2023) · CC BY 4.0",
          x = .035, y = .04, just = "left", gp = gpar(col = "#8DAAC1", fontsize = 10))
dev.off()
