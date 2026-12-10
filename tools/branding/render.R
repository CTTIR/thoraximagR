# The thoraximagR logo: a CTTIR v5 hex drawn entirely in R with the shared CTTIR
# renderer in R/ (primitives, palette, tokens). Family `clinical` (Okabe-Ito
# #D55E00), shared with scimagR and pressR; the silhouette tells them apart.
# Motif: an axial chest CT with a crescent pneumothorax over one lung and a
# broken rib.
#
#   Rscript tools/branding/render.R /path/to/review   # review copy
#   Rscript tools/branding/render.R --apply           # update man/figures
#
# Requires the installed JetBrains Mono ExtraBold for the name: the supplied
# v5 names are heavier than the bundled SemiBold cut, and ExtraBold is the
# closest measured match.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || !nzchar(args)) stop("Supply an output directory or --apply.")
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
branding <- dirname(normalizePath(script, mustWork = TRUE))
repository <- dirname(dirname(branding))
Sys.setenv(CTTIR_FONTCONFIG = "off")
source(file.path(branding, "R", "cttir_hex.R"))
if (!capabilities("cairo")) stop("Cairo graphics are required.")

installed <- systemfonts::system_fonts()
if (!any(installed$family == "JetBrains Mono" & installed$style == "ExtraBold")) {
  stop("Install JetBrains Mono ExtraBold.")
}
name_font <- "JetBrains Mono ExtraBold"
cttir_name <- function(name, y = .049, max_width = .90, size = 34, colour = "#212121",
                       font = name_font) {
  repeat {
    g <- grid::textGrob(name, gp = grid::gpar(fontfamily = name_font, fontsize = size))
    if (grid::convertWidth(grid::grobWidth(g), "npc", valueOnly = TRUE) <= max_width ||
        size <= 12) break
    size <- size - .25
  }
  grid::grid.text(name, .5, y, gp = grid::gpar(fontfamily = name_font, fontsize = size,
                                               col = colour))
  invisible(size)
}

thoraximagR_motif <- function(s, small = FALSE) {
  g <- cttir_primitives(s, small)
  a <- s$mid; p <- s$paper; l <- s$light; d <- s$deep
  t <- seq(0, 2 * pi, length.out = 160)
  ell <- function(x0, y0, rx, ry, fill, shadow = FALSE) {
    g$P(x0 + rx * cos(t), y0 + ry * sin(t), fill, shadow = shadow)
  }
  # An axial chest CT: chest wall, two lungs, heart and spine, a crescent
  # pneumothorax over the anterior right lung and a broken rib.
  cx <- .50; cy <- .50
  rl <- c(cx - .19, cy); ll <- c(cx + .19, cy)          # lung centres
  rx <- .135; ry <- .20
  ell(cx, cy, .40, .29, d, shadow = TRUE)                # chest wall
  ell(rl[1], rl[2], rx, ry, l)                           # right lung (image left)
  ell(ll[1], ll[2], rx, ry, l)                           # left lung
  if (!small) {
    ell(cx + .045, cy + .06, .085, .075, p)              # heart, anterior
    ell(cx, cy - .205, .045, .04, p)                     # vertebral body
  }
  # Pneumothorax: an air crescent along the anterolateral wall of the right
  # lung, widest in the middle and tapering to both ends.
  th <- seq(pi * .30, pi * 1.05, length.out = 80)
  f <- 1 - (if (small) .62 else .5) * sin(pi * (th - th[1]) / (th[80] - th[1]))
  ox <- rl[1] + rx * cos(th); oy <- rl[2] + ry * sin(th)
  ix <- rev(rl[1] + rx * f * cos(th)); iy <- rev(rl[2] - .02 * (1 - f) + ry * f * sin(th))
  g$P(c(ox, ix), c(oy, iy), a, shadow = TRUE)
  # A broken rib on the left lateral chest wall: two arcs with a gap.
  rt <- seq(-pi * .30, -pi * .05, length.out = 30)
  g$L(cx + .37 * cos(rt), cy + .27 * sin(rt), a, if (small) 12 else 6)
  rt <- seq(pi * .00, pi * .22, length.out = 30)
  g$L(cx + .375 * cos(rt), cy + .275 * sin(rt) + .012, a, if (small) 12 else 6)
}
v5_motif <- cttir_motif
cttir_motif <- function(name, s, small = FALSE) {
  if (name == "thoraximagR") thoraximagR_motif(s, small) else v5_motif(name, s, small)
}

output <- if (identical(args, "--apply")) tempfile("thoraximagR-logo-") else args
dir.create(output, recursive = TRUE, showWarnings = FALSE)
font <- cttir_token("type", "brand_font")
for (mode in c("light", "dark", "mono")) for (layout in c("hex", "lockup")) {
  stem <- paste0(layout, if (mode == "light") "" else paste0("-", mode))
  d <- cttir_dimensions(layout)
  draw <- function() cttir_draw("thoraximagR", "clinical", mode, layout)
  cttir_device(function() grDevices::svg(file.path(output, paste0(stem, ".svg")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
  cttir_device(function() grDevices::png(file.path(output, paste0(stem, ".png")),
    width = 1600L, height = 1848L, res = 1600 / d$width, bg = "transparent",
    type = "cairo", antialias = "gray"), draw)
  cttir_device(function() grDevices::cairo_pdf(file.path(output, paste0(stem, ".pdf")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
}
for (px in c(16L, 32L, 48L, 64L, 96L, 128L, 180L, 192L, 256L, 512L)) {
  cttir_device(function() grDevices::png(file.path(output, paste0("icon-", px, ".png")),
    width = px, height = px, res = px / 6, bg = "transparent", type = "cairo",
    antialias = "gray"), function() {
      grid::grid.newpage()
      grid::pushViewport(grid::viewport(width = sqrt(3) / 2, height = 1))
      cttir_draw("thoraximagR", "clinical", mode = "dark", layout = "hex", small = TRUE,
                 newpage = FALSE)
      grid::popViewport()
    })
}

# favicon.ico with PNG frames, as in the other CTTIR packages.
ico_sizes <- c(16L, 32L, 48L, 256L)
ico_images <- lapply(ico_sizes, function(size) {
  path <- file.path(output, paste0("icon-", size, ".png"))
  readBin(path, "raw", n = file.info(path)$size)
})
con <- file(file.path(output, "favicon.ico"), "wb")
writeBin(as.integer(c(0, 1, length(ico_images))), con, size = 2L, endian = "little")
offset <- 6L + 16L * length(ico_images)
for (i in seq_along(ico_images)) {
  size <- if (ico_sizes[i] == 256L) 0L else ico_sizes[i]
  writeBin(as.raw(c(size, size, 0, 0)), con)
  writeBin(as.integer(c(1, 32)), con, size = 2L, endian = "little")
  writeBin(as.integer(c(length(ico_images[[i]]), offset)), con, size = 4L, endian = "little")
  offset <- offset + length(ico_images[[i]])
}
for (raw in ico_images) writeBin(raw, con)
close(con)

if (identical(args, "--apply")) {
  map <- utils::read.csv(file.path(branding, "assets.csv"), stringsAsFactors = FALSE)
  targets <- stats::setNames(map$destination, map$rendered)
  for (d in unique(dirname(map$destination))) {
    dir.create(file.path(repository, d), recursive = TRUE, showWarnings = FALSE)
  }
  for (i in seq_along(targets)) {
    if (!file.copy(file.path(output, names(targets)[i]), file.path(repository, targets[[i]]),
                   overwrite = TRUE)) stop("Could not update ", targets[[i]])
  }
  unlink(output, recursive = TRUE)
  message("Updated the thoraximagR logo, icons and favicons.")
} else message("thoraximagR logo rendered into ", normalizePath(output))
