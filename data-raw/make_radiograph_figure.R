# Native PNG radiographs and masks; no anatomical orientation or calibration
# is inferred from the two-dimensional NIfTI wrappers.
library(grid)
manifest <- read.csv(Sys.getenv("THORAXIMAGR_CASE_MANIFEST"), stringsAsFactors = FALSE)
ref <- read.csv("validation/results/independent-reference.csv", stringsAsFactors = FALSE)
x <- ref[ref$dataset == "ptx498", ]
selected <- do.call(rbind, lapply(split(x, x$site), function(z) {
  z[order(abs(z$mask_fraction - median(z$mask_fraction)), z$id)[1], ]
}))
provenance <- data.frame(site = selected$site, id = selected$id,
  mask_pixels = selected$mask_pixels, image_fraction = selected$mask_fraction,
  selection = "closest to site median foreground fraction")
write.csv(provenance, "validation/results/radiograph-figure-provenance.csv", row.names = FALSE)
bg <- "#101927"
ragg::agg_png("man/figures/radiograph-masks.png", width = 2400, height = 1180, res = 170)
grid.rect(gp = gpar(fill = bg, col = NA))
grid.text("RADIOGRAPHS: AREA, NOT VOLUME", x = .035, y = .96, just = "left",
          gp = gpar(col = "#EDF4FB", fontsize = 23, fontface = "bold"))
grid.text("Three sites  /  Native PNG images and masks  /  No pixel calibration assumed",
          x = .035, y = .915, just = "left", gp = gpar(col = "#AFC4D8", fontsize = 12))
for (i in seq_len(nrow(selected))) {
  s <- selected[i, ]
  path <- manifest$image[manifest$dataset == "ptx498" & manifest$id == s$id]
  pngpath <- sub("4.img.nii.gz$", "1.img.png", path)
  maskpath <- sub("4.img.nii.gz$", "2.mask.png", path)
  im <- png::readPNG(pngpath); mask <- png::readPNG(maskpath)
  if (length(dim(mask)) == 3) mask <- mask[, , 1]
  h <- dim(im)[1]; w <- dim(im)[2]
  stopifnot(identical(dim(mask), c(h, w)), sum(mask != 0) == s$mask_pixels)
  centre <- (i - .5) / 3
  pushViewport(viewport(x = centre, y = .49, width = .30, height = .70))
  grid.raster(im, width = 1, interpolate = FALSE)
  overlay <- array(0, c(h, w, 4))
  overlay[, , 1] <- 86/255; overlay[, , 2] <- 180/255; overlay[, , 3] <- 233/255
  overlay[, , 4] <- .48 * (mask != 0)
  grid.raster(overlay, width = 1, interpolate = FALSE)
  popViewport()
  grid.text(s$site, x = centre, y = .86, gp = gpar(col = "white", fontsize = 15, fontface = "bold"))
  grid.text(sprintf("%s pixels  |  %.1f%% of the image", format(s$mask_pixels, big.mark = ","), 100*s$mask_fraction),
            x = centre, y = .12, gp = gpar(col = "#D6E4EF", fontsize = 11))
}
grid.text("One example closest to each site's median mask fraction. Cyan shows supplied pneumothorax annotation; not an independent diagnosis.",
          x = .035, y = .065, just = "left", gp = gpar(col = "#D0DEE9", fontsize = 10))
grid.text("PTX-498 · doi:10.5281/zenodo.8266529 · CC BY 4.0 | Original PNG orientation retained; no patient-side markers inferred.",
          x = .035, y = .03, just = "left", gp = gpar(col = "#8DAAC1", fontsize = 9))
dev.off()
