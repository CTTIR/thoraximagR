#' Pleural Space: Size Rules and Volume Formulas
#'
#' Bedside estimates of pneumothorax size and pleural fluid volume, for
#' comparison with the volume measured from a mask ([lesion_volumes()]):
#'
#' - `ptx_light_index()`: Light index from a chest radiograph,
#'   100 x (1 - L^3 / H^3), with L the diameter of the collapsed lung and H
#'   the diameter of the hemithorax (Light, *Pleural Diseases*).
#' - `ptx_size_bts()`: British Thoracic Society 2010 rule: large if the
#'   visible rim between lung margin and chest wall at the level of the
#'   hilum is greater than 2 cm. This is the historical 2010 size rule,
#'   not a current treatment recommendation.
#' - `ptx_size_accp()`: American College of Chest Physicians 2001 rule:
#'   large if the distance from the apex of the lung to the cupola is at
#'   least 3 cm.
#' - `htx_volume_mergo()`: Mergo et al. (1999) CT formula for pleural
#'   fluid, V = d^2 x l, with d the greatest depth of the collection on an
#'   axial slice and l its greatest craniocaudal length (cm in, mL out).
#'   In traumatic haemothorax the formula agrees poorly with volumetry
#'   (limits of agreement of several hundred mL); prefer the mask volume
#'   where one is available.
#'
#' @param lung_diameter,hemithorax_diameter Numeric. Diameters (any unit,
#'   the same for both) for the Light index.
#' @param rim_cm Numeric. Rim at the hilum level in cm.
#' @param apex_cm Numeric. Apex-to-cupola distance in cm.
#' @param depth_cm,length_cm Numeric. Greatest depth and length of the
#'   pleural collection in cm.
#' @return `ptx_light_index()`, `htx_volume_mergo()`: numeric (percent,
#'   mL). `ptx_size_bts()`, `ptx_size_accp()`: factor `"small"` /
#'   `"large"`.
#' @references Light RW (2013). *Pleural Diseases*, 6th ed. Lippincott
#'   Williams & Wilkins.
#'
#'   MacDuff A, Arnold A, Harvey J (2010). Management of spontaneous
#'   pneumothorax: British Thoracic Society pleural disease guideline 2010.
#'   *Thorax* 65(Suppl 2):ii18-ii31. \doi{10.1136/thx.2010.136986}
#'
#'   Baumann MH, Strange C, Heffner JE, et al. (2001). Management of
#'   spontaneous pneumothorax: an American College of Chest Physicians
#'   Delphi consensus statement. *Chest* 119(2):590-602.
#'   \doi{10.1378/chest.119.2.590}
#'
#'   Mergo PJ, Helmberger T, Didovic J, et al. (1999). New formula for
#'   quantification of pleural effusions from computed tomography. *Journal
#'   of Thoracic Imaging* 14(2):122-125.
#'   \doi{10.1097/00005382-199904000-00011}
#' @export
#' @examples
#' ptx_light_index(lung_diameter = 8, hemithorax_diameter = 10)
#' ptx_size_bts(rim_cm = c(1.2, 2.5))
#' ptx_size_accp(apex_cm = c(2, 4))
#' htx_volume_mergo(depth_cm = 6, length_cm = 15)
ptx_light_index <- function(lung_diameter, hemithorax_diameter) {
  check_metric_inputs(lung_diameter = lung_diameter,
                      hemithorax_diameter = hemithorax_diameter)
  if (any(lung_diameter > hemithorax_diameter, na.rm = TRUE) ||
      any(lung_diameter < 0, na.rm = TRUE) ||
      any(hemithorax_diameter <= 0, na.rm = TRUE)) {
    cli::cli_abort("Diameters must be positive and the lung no larger than the hemithorax.",
                   class = "thoraximagR_error_input")
  }
  100 * (1 - lung_diameter^3 / hemithorax_diameter^3)
}

#' @rdname ptx_light_index
#' @export
ptx_size_bts <- function(rim_cm) {
  check_metric_inputs(rim_cm = rim_cm)
  check_nonnegative(rim_cm = rim_cm)
  size_factor(rim_cm > 2)
}

#' @rdname ptx_light_index
#' @export
ptx_size_accp <- function(apex_cm) {
  check_metric_inputs(apex_cm = apex_cm)
  check_nonnegative(apex_cm = apex_cm)
  size_factor(apex_cm >= 3)
}

#' @rdname ptx_light_index
#' @export
htx_volume_mergo <- function(depth_cm, length_cm) {
  check_metric_inputs(depth_cm = depth_cm, length_cm = length_cm)
  if (any(c(depth_cm, length_cm) < 0, na.rm = TRUE)) {
    cli::cli_abort("Distances must be positive.", class = "thoraximagR_error_input")
  }
  depth_cm^2 * length_cm
}

size_factor <- function(large) {
  factor(ifelse(large, "large", "small"), levels = c("small", "large"))
}

#' Pneumothorax Size by the Collins Formula
#'
#' Percentage size of a pneumothorax from three interpleural distances on
#' an erect posteroanterior chest radiograph (Collins et al. 1995):
#' \eqn{4.2 + 4.7 (A + B + C)}, with A the distance at the apex and B and
#' C the distances at the midpoints of the upper and lower halves of the
#' collapsed lung, all in cm. The formula was derived from 20
#' pneumothoraces; results above 100 % mean the distances are outside its
#' range.
#'
#' @param a_cm,b_cm,c_cm Numeric. Interpleural distances in cm.
#' @return Numeric vector, pneumothorax size in percent of the hemithorax.
#' @references Collins CD, Lopez A, Mathie A, Wood V, Jackson JE, Roddie ME
#'   (1995). Quantification of pneumothorax size on chest radiographs using
#'   interpleural distances: regression analysis based on volume
#'   measurements from helical CT. *American Journal of Roentgenology*
#'   165(5):1127-1130. \doi{10.2214/ajr.165.5.7572489}
#' @export
#' @examples
#' ptx_size_collins(a_cm = 3, b_cm = 2, c_cm = 1)
ptx_size_collins <- function(a_cm, b_cm, c_cm) {
  check_metric_inputs(a_cm = a_cm, b_cm = b_cm, c_cm = c_cm)
  check_nonnegative(a_cm = a_cm, b_cm = b_cm, c_cm = c_cm)
  4.2 + 4.7 * (a_cm + b_cm + c_cm)
}
