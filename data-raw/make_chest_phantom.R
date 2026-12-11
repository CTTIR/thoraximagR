# Build the synthetic chest CT phantoms in inst/extdata/phantom/.
#
# The phantoms are drawn from simple geometric shapes (ellipses, ellipsoids,
# shells): no patient data and no third-party image is used, so they are
# covered by the package's MIT licence. Grid: 128 x 96 x 48 voxels of
# 3 x 3 x 6 mm, stored in RAS order (world x > 0 is the patient's right,
# y > 0 anterior, z > 0 superior), centred on the origin.
#
# Per phantom it writes
#   chest_<name>.nii.gz        the CT in HU (int16)
#   chest_<name>_mask.nii.gz   injury labels (thx_labels())
#   chest_<name>_lungs.nii.gz  lung mask (1 right, 2 left); contused lung is
#                              lung, pneumothorax and pleural fluid are not
# and the truth tables truth_volumes.csv, truth_fractures.csv and
# truth_scores.csv.
#
# Run from the package root:
#   Rscript data-raw/make_chest_phantom.R

set.seed(20261210)
devtools::load_all(quiet = TRUE)

d <- c(128L, 96L, 48L)
vox <- c(3, 3, 6)
aff <- diag(c(vox, 1))
aff[1:3, 4] <- -(d - 1) / 2 * vox

ii <- array(rep(seq_len(d[1]), times = d[2] * d[3]), d)
jj <- array(rep(rep(seq_len(d[2]), each = d[1]), times = d[3]), d)
kk <- array(rep(seq_len(d[3]), each = d[1] * d[2]), d)
x <- aff[1, 4] + (ii - 1) * aff[1, 1]   # + = patient's right
y <- aff[2, 4] + (jj - 1) * aff[2, 2]   # + = anterior
z <- aff[3, 4] + (kk - 1) * aff[3, 3]   # + = superior
rm(ii, jj, kk)

ell <- function(cx, cy, a, b) ((x - cx) / a)^2 + ((y - cy) / b)^2
ellz <- function(cx, cy, cz, a, b, c) ((x - cx) / a)^2 + ((y - cy) / b)^2 + ((z - cz) / c)^2

z_in <- abs(z) <= 135
body <- ell(0, 0, 165, 115) <= 1 & z_in
cavity <- ell(0, -5, 135, 88) <= 1 & z_in
fat <- body & ell(0, 0, 150, 101) > 1 & ell(0, 0, 160, 110) <= 1
spine <- ell(0, -78, 18, 18) <= 1 & z_in
sternum <- abs(x) <= 15 & y >= 82 & y <= 96 & z >= -80 & z <= 100
lung_r <- ellz(68, -5, 0, 56, 70, 125) <= 1 & cavity & !spine
lung_l <- ellz(-70, -5, 0, 52, 68, 120) <= 1 & cavity & !spine
heart <- ellz(-12, 22, -45, 55, 45, 50) <= 1
lung_l <- lung_l & !heart
lung_r <- lung_r & !heart

# Ribs: elliptical shell around the cavity at ten levels, 2 to 11, each
# about one slice thick; interrupted at the sternum and the spine.
shell <- ell(0, -5, 147, 99) <= 1 & ell(0, -5, 137, 90) > 1
rib_levels <- tibble::tibble(rib = 2:11, z = 120 - (0:9) * 24)
rib_mask <- array(0L, d)
for (r in seq_len(nrow(rib_levels))) {
  sel <- shell & abs(z - rib_levels$z[r]) < 4 & !(abs(x) < 25 & y > 0) &
    !(abs(x) < 30 & y < -60)
  rib_mask[sel] <- rib_levels$rib[r]
}
side_of <- function(xv) ifelse(xv > 0, "right", "left")

build <- function(trauma) {
  hu <- array(-1000, d)
  hu[body] <- 40
  hu[fat] <- -100
  hu[cavity] <- 40
  hu[heart] <- 45
  hu[lung_r | lung_l] <- -850
  hu[spine] <- 600
  hu[sternum] <- 450
  hu[rib_mask > 0] <- 550
  mask <- array(0L, d)
  lr <- lung_r
  ll <- lung_l
  fractures <- NULL
  if (trauma) {
    # 1 right anterior pneumothorax: the anterior part of the right pleural
    # space is air, the lung has fallen back.
    ptx <- lung_r & y > 20
    hu[ptx] <- -1000
    mask[ptx] <- 1L
    lr <- lr & !ptx
    # 2 left dependent haemothorax.
    htx <- cavity & x < -25 & y < -48 & z < 70 & !spine &
      ell(0, -5, 133, 86) <= 1
    hu[htx] <- 45
    mask[htx] <- 2L
    ll <- ll & !htx
    # 3 left lower lobe contusion: consolidated (non-aerated, about +40 HU)
    # at its core, ground glass (poorly aerated, about -420 HU) at its rim.
    ez <- ellz(-70, -15, -40, 50, 52, 85)
    cont <- ez <= 1 & ll
    hu[cont] <- 40 - 460 * sqrt(ez[cont])
    mask[cont] <- 3L
    # 4 laceration: an air-filled cavity inside the contusion.
    lac <- ellz(-70, -14, -45, 9, 9, 13) <= 1 & ll
    hu[lac] <- -950
    mask[lac] <- 4L
    # 5 rib fractures: ribs 5, 6, 7 on the left, each broken laterally
    # (displaced) and anteriorly (undisplaced): a flail segment; and an
    # undisplaced posterior fracture of right rib 9 (bilateral fractures).
    fractures <- list()
    for (rb in 5:7) {
      zr <- rib_levels$z[rib_levels$rib == rb]
      for (site in c("lateral", "anterior")) {
        gap <- if (site == "lateral") {
          rib_mask == rb & x < -120 & abs(y + 5) < 9
        } else {
          rib_mask == rb & x < -40 & x > -62 & y > 55
        }
        hu[gap] <- 40
        mask[gap] <- 5L
        fractures[[length(fractures) + 1L]] <- tibble::tibble(
          pat_id = "chest_trauma", side = "left", rib = rb, area = site,
          displaced = site == "lateral"
        )
      }
    }
    gap <- rib_mask == 9 & x > 60 & x < 85 & y < -50
    hu[gap] <- 40
    mask[gap] <- 5L
    fractures[[length(fractures) + 1L]] <- tibble::tibble(
      pat_id = "chest_trauma", side = "right", rib = 9, area = "posterior",
      displaced = FALSE
    )
    fractures <- dplyr::bind_rows(fractures)
    # 6 pneumomediastinum: small air collections anterior to the heart.
    pm <- ellz(5, 70, 30, 8, 6, 15) <= 1 & cavity & !lr & !ll
    hu[pm] <- -1000
    mask[pm] <- 6L
    # 7 subcutaneous emphysema in the left lateral chest wall.
    sce <- fat & x < -140 & abs(y) < 30 & abs(z + 10) < 40
    hu[sce] <- -950
    mask[sce] <- 7L
  }
  # parenchymal texture: more noise in lung and contusion than in soft tissue
  tex <- lr | ll
  hu <- hu + stats::rnorm(length(hu), 0, 12)
  hu[tex] <- hu[tex] + stats::rnorm(sum(tex), 0, 35)
  hu[!body] <- -1000 + stats::rnorm(sum(!body), 0, 5)
  lungs <- array(0L, d)
  lungs[lr] <- 1L
  lungs[ll] <- 2L
  list(hu = array(as.integer(round(pmax(hu, -1024))), d), mask = mask,
       lungs = lungs, fractures = fractures)
}

out_dir <- file.path("inst", "extdata", "phantom")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write_int <- function(a, file) {
  img <- RNifti::asNifti(a)
  # pixdim first: setting it later rescales the xform matrices
  RNifti::pixdim(img) <- vox
  RNifti::sform(img) <- structure(aff, code = 1L)
  RNifti::qform(img) <- structure(aff, code = 1L)
  RNifti::writeNifti(img, file, datatype = "int16")
}

vox_ml <- prod(vox) / 1000
volumes <- list()
for (nm in c("normal", "trauma")) {
  ph <- build(nm == "trauma")
  stem <- file.path(out_dir, paste0("chest_", nm))
  write_int(ph$hu, paste0(stem, ".nii.gz"))
  write_int(ph$mask, paste0(stem, "_mask.nii.gz"))
  write_int(ph$lungs, paste0(stem, "_lungs.nii.gz"))
  labs <- thx_labels()
  volumes[[nm]] <- dplyr::bind_rows(
    tibble::tibble(phantom = paste0("chest_", nm), structure = labs$name,
                   volume_ml = vapply(labs$label, function(l) sum(ph$mask == l),
                                      numeric(1)) * vox_ml),
    tibble::tibble(phantom = paste0("chest_", nm),
                   structure = c("right lung", "left lung"),
                   volume_ml = c(sum(ph$lungs == 1L), sum(ph$lungs == 2L)) * vox_ml)
  )
  if (nm == "trauma") {
    readr::write_csv(ph$fractures, file.path(out_dir, "truth_fractures.csv"))
    lung_ml <- sum(ph$lungs > 0) * vox_ml
    cont_ml <- sum(ph$mask %in% c(3L, 4L) & ph$lungs > 0) * vox_ml
    rs <- ribscore(ph$fractures)
    scores <- tibble::tibble(
      phantom = "chest_trauma",
      measure = c("contusion_percent", "contusion_grade_wagner",
                  "contusion_severe_miller", "n_rib_fractures", "flail",
                  "ribscore"),
      value = c(round(100 * sum(ph$mask == 3L) * vox_ml / lung_ml, 2),
                as.character(contusion_grade_wagner(100 * sum(ph$mask == 3L) * vox_ml / lung_ml)),
                as.character(contusion_severe_miller(100 * sum(ph$mask == 3L) * vox_ml / lung_ml)),
                nrow(ph$fractures), as.character(rs$flail), rs$ribscore)
    )
    readr::write_csv(scores, file.path(out_dir, "truth_scores.csv"))
  }
}
readr::write_csv(dplyr::bind_rows(volumes), file.path(out_dir, "truth_volumes.csv"))
print(dplyr::bind_rows(volumes), n = 30)
