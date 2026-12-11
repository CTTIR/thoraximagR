# Real-data figures. Requires the independently measured validation corpus.
# Set THORAXIMAGR_CASE_MANIFEST to the inventory's temporary cases.csv.
# No source image or segmentation is modified.
devtools::load_all(quiet = TRUE)
library(ggplot2)
library(patchwork)
manifest <- read.csv(Sys.getenv("THORAXIMAGR_CASE_MANIFEST"), stringsAsFactors = FALSE)
ref <- read.csv("validation/results/independent-reference.csv", stringsAsFactors = FALSE)
eff <- ref[ref$dataset == "effusion", ]
positive <- eff[eff$label_2_ml > 0, ]
chosen <- positive[order(abs(positive$label_2_ml - median(positive$label_2_ml)), positive$id)[1], ]
case <- manifest[manifest$dataset == "effusion" & manifest$id == chosen$id, ]
ct <- reorient_ras(read_image(case$image))
mask <- reorient_ras(read_image(case$mask))
lungs <- mask; lungs$data <- array(as.integer(mask$data == 1), dim(mask$data))
fluid <- mask; fluid$data[!fluid$data %in% 2:3] <- 0L
labs <- data.frame(label = 1:3, name = c("Lung", "Pleural fluid", "Pericardial fluid"),
                   colour = c("#80B9E0", "#FFBF47", "#FF7878"))
z <- which.max(apply(mask$data == 2, 3, sum))
mesh <- injury_mesh(fluid, labels = labs, select = 2:3, method = "smooth", smooth = 10)
context <- injury_mesh(lungs, labels = labs, method = "smooth", smooth = 10, step = 2)
bg <- "#101927"
tight <- theme(plot.margin = margin(12, 12, 12, 12), plot.background = element_rect(fill = bg, colour = NA))
a <- plot_injury_3d(mesh, context = context, azimuth = 70, elevation = 12,
                     context_alpha = .12, title = "Pleural fluid in 3D", legend = TRUE) + tight
b <- plot_slice(ct, fluid, slice = z, window = "lung", labels = labs) +
  labs(title = "Lung window", subtitle = "Axial plane with the largest labelled pleural area") + guides(colour = "none") + tight
c <- plot_slice(ct, fluid, slice = z, window = "mediastinum", labels = labs) +
  labs(title = "Mediastinal window", subtitle = "Same plane and masks; different CT window") + guides(colour = "none") + tight
panel <- (a | b | c) + plot_layout(widths = c(1.05, 1, 1), guides = "collect") +
  plot_annotation(title = "From a real CT mask to a reproducible measurement",
    subtitle = sprintf("Median-volume positive example | %.1f mL pleural fluid | smoothed surfaces; volumes counted on the original grid", chosen$label_2_ml),
    caption = paste0("TotalSegmentator effusion dataset (Wasserthal, 2026), CC BY 4.0 | Case ", chosen$id,
                      "\nNIfTI units unspecified in source; mm assumed. Fluid is not a diagnosis of haemothorax."),
    theme = theme(plot.background = element_rect(fill = bg, colour = NA),
      text = element_text(colour = "#E7EFF7"), plot.title = element_text(size = 22, face = "bold"),
      plot.subtitle = element_text(size = 12), plot.caption = element_text(size = 9, hjust = 0),
      legend.position = "bottom", legend.text = element_text(colour = "#E7EFF7"),
      legend.title = element_text(colour = "#E7EFF7"), plot.margin = margin(20, 20, 16, 20)))
ggsave("man/figures/real-effusion.png", panel, width = 15, height = 6.7, dpi = 150, bg = bg)
write.csv(data.frame(dataset = "effusion", id = chosen$id, selection = "closest to median positive total pleural volume",
                     volume_ml = chosen$label_2_ml, axial_slice = z,
                     physical_units = "mm assumed; NIfTI units unknown"),
           "validation/results/figure-provenance.csv", row.names = FALSE)

# Full-denominator descriptive panels; no fitted predictive model or p-value.
d <- data.frame(volume_ml = eff$label_2_ml, normal_pct = 100 * eff$normal_ml / eff$label_1_ml,
                 lung_ml = eff$label_1_ml)
theme_set(theme_minimal(base_size = 12) + theme(panel.grid.minor = element_blank()))
p1 <- ggplot(d, aes(volume_ml)) + geom_histogram(binwidth = 100, fill = "#007B8B", colour = "white") +
  scale_x_continuous(labels = scales::label_number()) +
  labs(title = "All 600 scans", subtitle = sprintf("%d positive masks; %d zero-volume masks", nrow(positive), nrow(eff)-nrow(positive)),
       x = "Labelled pleural volume (mL)", y = "Scans")
p2 <- ggplot(d[is.finite(d$normal_pct), ], aes(volume_ml, normal_pct)) + geom_point(colour = "#007B8B", alpha = .5, size = 1.5) +
  scale_x_continuous(trans = "log1p", breaks = c(0, 1, 10, 100, 1000, 4000),
                     labels = scales::label_number(big.mark = ",")) +
  labs(title = "Volume and normally aerated fraction", subtitle = "599 nonempty lung masks; log(1 + volume) horizontal scale",
       x = "Labelled pleural volume (mL)", y = "Normally aerated / labelled lung (%)")
cohort <- (p1 | p2) + plot_annotation(title = "Full-cohort measurements, without excluding small collections",
  caption = "600 open CT scans | Mask-based measurements; no outcome labels or trauma-specific validation. Source spatial units assumed to be mm.")
ggsave("man/figures/effusion-cohort.png", cohort, width = 12, height = 5, dpi = 150, bg = "white")
