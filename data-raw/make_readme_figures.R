# Build the README figures in man/figures/ from the package's own example
# data and plotting functions. Run from the package root:
#   Rscript data-raw/make_readme_figures.R

devtools::load_all(quiet = TRUE)
library(ggplot2)
library(patchwork)

out <- file.path("man", "figures")
bg <- "#101927"
ct <- thx_example("chest_trauma")
lungs <- thx_example("chest_trauma", "lungs")
mask <- thx_example("chest_trauma", "mask")
anat <- thx_example("thorax_anatomy")
labs <- thx_labels("anatomy")

bones <- injury_mesh(anat, labs, select = c(9:13, 21:32, 41:52), method = "smooth")
lobes <- injury_mesh(anat, labs, select = 1:5, method = "smooth", smooth = 15, step = 2)
inj <- injury_mesh(mask, method = "smooth")
lung_mesh <- injury_mesh(lungs, labels = thx_labels("lungs"), method = "smooth")

tight <- theme(plot.margin = margin(6, 6, 6, 6),
               plot.background = element_rect(fill = bg, colour = NA))
a <- plot_injury_3d(bones, context = lobes, azimuth = 75, elevation = 12,
                    context_alpha = 0.22, legend = FALSE,
                    title = "Real thoracic anatomy, 3D") + tight
b <- plot_injury_3d(inj, context = lung_mesh, azimuth = 60, elevation = 15,
                    context_alpha = 0.12, legend = FALSE,
                    title = "Injuries of the trauma phantom") + tight
c <- plot_aeration_map(ct, lungs) + tight
d <- plot_rib_chart(thx_example_truth("fractures"), title = "Rib fractures") + tight

hero <- (a | b) / (c | d) +
  plot_annotation(theme = theme(plot.background = element_rect(fill = bg, colour = NA)))
ggsave(file.path(out, "readme-hero.png"), hero, width = 11, height = 10.5,
       dpi = 110, bg = bg)

strip <- ((plot_slice(ct, mask, window = "lung") + tight) |
  (plot_slice(ct, mask, plane = "coronal", window = "lung") + tight)) +
  plot_layout(guides = "collect") +
  plot_annotation(theme = theme(plot.background = element_rect(fill = "black", colour = NA),
                                legend.position = "bottom",
                                legend.text = element_text(colour = "white"),
                                legend.title = element_text(colour = "white")))
ggsave(file.path(out, "readme-slices.png"), strip, width = 10, height = 5.2,
       dpi = 110, bg = "black")

ggsave(file.path(out, "readme-histogram.png"),
       plot_hu_histogram(ct, lungs, by_label = TRUE), width = 8, height = 4.4,
       dpi = 110, bg = "white")
cat("written:", list.files(out, "^readme-"), "\n")
