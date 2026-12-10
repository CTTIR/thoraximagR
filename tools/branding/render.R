# The thoraximagR logo: a CTTIR v5 hex drawn entirely in R with the shared CTTIR
# renderer in R/ (primitives, palette, tokens). Family `clinical` (Okabe-Ito
# #D55E00), shared with scimagR and pressR; the silhouette tells them apart.
# Motif: the bony thorax from the front, with a flail segment of three
# broken ribs.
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
  # The bony thorax seen from the front on a torso silhouette: rib arcs that
  # leave the spine, swing outwards and come down and forwards to the
  # sternum or the costal margin; sternum and clavicles in front. Three
  # ribs on the left are drawn in the accent colour, each broken in its
  # lateral part (a flail segment).
  cx <- .50
  bez <- function(p0, p1, p2, p3, m = 60) {
    t <- seq(0, 1, length.out = m)
    b <- outer((1 - t)^3, p0) + outer(3 * (1 - t)^2 * t, p1) +
      outer(3 * (1 - t) * t^2, p2) + outer(t^3, p3)
    list(x = b[, 1], y = b[, 2], t = t)
  }
  # Torso: a rounded trapezoid, wider at the lower ribs.
  u <- seq(0, 2 * pi, length.out = 200)
  tx <- cx + .36 * sign(cos(u)) * abs(cos(u))^.7 * (1 - .12 * sin(u))
  ty <- .50 + .33 * sign(sin(u)) * abs(sin(u))^.8
  g$P(tx, ty, d, shadow = TRUE)
  # Strokes on the dark torso keep their light colour in every mode (the
  # shared L() darkens pale strokes for pale badges).
  bone <- function(x, y, col, lwd) {
    grid::grid.lines(x, y, gp = grid::gpar(col = col, lwd = lwd,
                                          lineend = "round", linejoin = "round"))
  }
  lw <- if (small) 12 else 6.5
  n <- if (small) 5L else 7L
  top <- if (small) .70 else .72
  step <- if (small) .095 else .068
  rx <- if (small) c(.18, .24, .27, .28, .27) else
    c(.15, .20, .235, .26, .275, .28, .275)
  # Ribs leave the sternum, rise a little, swing out and come down at the
  # side; the lower ones start further out along the costal margin.
  sx0 <- if (small) c(.035, .035, .04, .06, .10) else
    c(.035, .035, .035, .04, .05, .08, .12)
  flail <- if (small) 3:4 else 3:5
  for (i in seq_len(n)) {
    yc <- top - (i - 1) * step
    y0 <- yc - (sx0[i] - .035) * 1.2
    for (side in c(-1, 1)) {
      r <- bez(c(sx0[i], y0), c(rx[i] * .55, yc + .05),
               c(rx[i] * 1.08, yc + .01), c(rx[i], yc - .075))
      x <- cx + side * r$x
      if (side == 1 && i %in% flail) {
        bone(x[r$t < .58], r$y[r$t < .58], a, lw)
        bone(x[r$t > .76], r$y[r$t > .76], a, lw)
      } else {
        bone(x, r$y, p, lw)
      }
    }
  }
  # Sternum (manubrium, body, xiphoid) in front.
  sy <- c(.785, .785, .735, .47, .43, .47, .735)
  sx <- cx + c(-.042, .042, .026, .026, 0, -.026, -.026)
  g$P(sx, sy, p, shadow = TRUE)
  # Clavicles from the manubrium out to the shoulders.
  if (!small) {
    v <- seq(0, 1, length.out = 40)
    for (side in c(-1, 1)) {
      bone(cx + side * (.045 + .165 * v), .772 + .022 * sin(pi * v), p, lw)
    }
  }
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
