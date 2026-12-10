#' Optional Python Packages
#'
#' thoraximagR runs completely in R. Some steps can optionally use Python
#' software instead, which is never required and is only called as a
#' separate process (no embedded Python). This table lists the Python
#' packages thoraximagR connects to, and further packages that are relevant for
#' chest image analysis in Python, with what they are for.
#'
#' Python is found through the `PYTHON_BIN` environment variable (default
#' `python3`), e.g. a virtual environment:
#' `Sys.setenv(PYTHON_BIN = "~/venvs/chest/bin/python")`. Command-line tools
#' installed with pip (`TotalSegmentator`, `lungmask`) are found on the
#' `PATH`.
#'
#' @param check Logical. Test which packages can be imported (starts
#'   Python once per package). Default `FALSE`.
#' @param python Character. Python executable.
#' @return Tibble with `package` (pip name), `module` (import name),
#'   `purpose`, `thoraximagR` (the thoraximagR functions that use it, or
#'   `"reference only"`), `r_alternative` (what does the job in R), `url`
#'   and, with `check = TRUE`, `installed`.
#' @seealso [thx_tools()]
#' @export
#' @examples
#' thx_python()[, c("package", "thoraximagR", "r_alternative")]
thx_python <- function(check = FALSE,
                       python = Sys.getenv("PYTHON_BIN", "python3")) {
  out <- tibble::tribble(
    ~package, ~module, ~purpose, ~thoraximagR, ~r_alternative, ~url,
    "pydicom", "pydicom", "DICOM metadata and anonymisation",
    "extract_dicom_metadata(engine = \"pydicom\"), anonymize_dicom(engine = \"pydicom\")",
    "read_dicom_header(); extract_dicom_metadata(), anonymize_dicom() (default engine)",
    "https://pydicom.github.io",
    "TotalSegmentator", "totalsegmentator",
    "CT segmentation: lungs and lobes, ribs, sternum, pleural effusion",
    "check_totalseg(); masks read with read_image()",
    "manual masks; lung_aeration() with a HU-based lung mask",
    "https://github.com/wasserth/TotalSegmentator",
    "lungmask", "lungmask", "CT lung and lobe segmentation",
    "check_lungmask(); masks read with read_image()",
    "manual masks", "https://github.com/JoHof/lungmask",
    "nibabel", "nibabel", "NIfTI and other medical image formats",
    "reference only", "read_image(), write_image() (RNifti)", "https://nipy.org/nibabel/",
    "SimpleITK", "SimpleITK", "Image processing and registration (ITK)",
    "reference only", "none yet", "https://simpleitk.org",
    "dicom2nifti", "dicom2nifti", "DICOM to NIfTI conversion",
    "reference only", "convert_dcm2niix()", "https://github.com/icometrix/dicom2nifti",
    "nnunetv2", "nnunetv2", "Training of own segmentation models (e.g. pneumothorax, contusion)",
    "reference only", "none (train in Python, measure in R)",
    "https://github.com/MIC-DKFZ/nnUNet",
    "monai", "monai", "Deep learning for medical imaging (PyTorch)",
    "reference only", "none", "https://monai.io"
  )
  if (isTRUE(check)) {
    out$installed <- vapply(out$module, function(m) python_has_module(python, m),
                            logical(1))
  }
  out
}
