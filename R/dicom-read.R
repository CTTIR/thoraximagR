#' Read a DICOM Header in R
#'
#' Reads the top-level header elements of a DICOM file without Python or
#' any other software. Supports the common little-endian transfer syntaxes
#' (implicit and explicit VR, uncompressed and encapsulated pixel data);
#' sequences are skipped (listed with `vr = "SQ"` and no value). Big-endian
#' and deflated files give an error.
#'
#' This is the R engine behind [extract_dicom_metadata()] and
#' [anonymize_dicom()]; 'pydicom' can be used instead with
#' `engine = "pydicom"`.
#'
#' @param file Character. Path to a DICOM file (with or without the
#'   128-byte preamble).
#' @param pixels Logical. Include the pixel data element in the result
#'   (as a row without value). Default `FALSE`.
#' @return A tibble with one row per element: `tag` (e.g. `"(0010,0020)"`),
#'   `keyword` (from a built-in dictionary of common tags, `NA` for others),
#'   `vr`, `length` (bytes) and `value` (character; multiple values
#'   separated by `\`; `NA` for binary data and sequences).
#' @seealso [dicom_value()] to get one value.
#' @export
#' @examples
#' f <- system.file("extdata", "dicom", "THX001", "ses-01", "IM0001.dcm",
#'                  package = "thoraximagR")
#' hdr <- read_dicom_header(f)
#' hdr[hdr$keyword %in% c("Modality", "StudyDate", "Rows"), ]
#' dicom_value(hdr, "StudyDate")
read_dicom_header <- function(file, pixels = FALSE) {
  check_string(file)
  if (!file.exists(file)) {
    cli::cli_abort("File not found: {.path {file}}",
                   class = "thoraximagR_error_input")
  }
  parsed <- dicom_parse(file)
  els <- parsed$elements
  if (!pixels) els <- els[els$tag != "(7FE0,0010)", , drop = FALSE]
  tibble::tibble(
    tag = els$tag,
    keyword = unname(dicom_dict$keyword[match(els$tag, dicom_dict$tag)]),
    vr = els$vr,
    length = els$length,
    value = vapply(seq_len(nrow(els)), function(i) {
      dicom_decode(parsed$bytes, els$value_start[i], els$length[i], els$vr[i])
    }, character(1))
  )
}

#' @rdname read_dicom_header
#' @param header A tibble from `read_dicom_header()`.
#' @param keyword Character. A keyword such as `"PatientID"`.
#' @return `dicom_value()`: the value as character, or `NA` if absent.
#' @export
dicom_value <- function(header, keyword) {
  v <- header$value[match(keyword, header$keyword)]
  if (length(v) == 0L) NA_character_ else v
}

# Parser -------------------------------------------------------------------

dicom_long_vr <- c("OB", "OD", "OF", "OL", "OV", "OW", "SQ", "SV", "UC",
                   "UN", "UR", "UT", "UV")
dicom_undefined <- 4294967295

# Parse the top level of a DICOM file. Returns list(bytes, meta_end,
# explicit, elements), where `elements` is a data frame with tag, vr,
# start (first byte of the element), end (last byte), value_start and
# length. Positions are 1-based indices into `bytes`.
dicom_parse <- function(file) {
  b <- readBin(file, "raw", n = file.size(file))
  n <- length(b)
  pos <- 1
  meta <- NULL
  if (n >= 132 && identical(b[129:132], charToRaw("DICM"))) {
    pos <- 133
    meta <- dicom_walk(b, pos, explicit = TRUE, only_group = 2L)
    pos <- if (nrow(meta)) max(meta$end) + 1 else pos
  }
  ts <- "1.2.840.10008.1.2"
  if (!is.null(meta) && nrow(meta)) {
    i <- match("(0002,0010)", meta$tag)
    if (!is.na(i)) {
      ts <- dicom_decode(b, meta$value_start[i], meta$length[i], "UI")
      ts <- sub("[^0-9.].*$", "", ts)
    }
  }
  if (ts %in% c("1.2.840.10008.1.2.2", "1.2.840.10008.1.2.1.99")) {
    cli::cli_abort(c(
      "Transfer syntax {ts} (big endian or deflated) is not supported in R.",
      "i" = "Use {.code engine = \"pydicom\"} for this file."
    ), class = "thoraximagR_error_dicom")
  }
  explicit <- ts != "1.2.840.10008.1.2"
  if (pos + 5 <= n) {
    # Trust the bytes over the header (as pydicom does): a valid VR in the
    # first element means explicit VR.
    vr_bytes <- b[pos + 4:5]
    explicit <- all(vr_bytes >= as.raw(0x41) & vr_bytes <= as.raw(0x5A))
  }
  body <- dicom_walk(b, pos, explicit = explicit)
  els <- rbind(if (!is.null(meta)) meta, body)
  if (nrow(els) == 0L) {
    cli::cli_abort("{.path {file}} is not a DICOM file.",
                   class = "thoraximagR_error_dicom")
  }
  list(bytes = b, meta_end = if (is.null(meta)) 0 else pos - 1,
       explicit = explicit, elements = els)
}

# Walk the elements from `pos` to the end of the file (or of group
# `only_group`).
dicom_walk <- function(b, pos, explicit, only_group = NULL) {
  n <- length(b)
  out <- vector("list", 256L)
  k <- 0L
  while (pos + 7 <= n) {
    group <- dicom_u16(b, pos)
    if (!is.null(only_group) && group != only_group) break
    el <- dicom_element(b, pos, explicit && group != 0xFFFE)
    k <- k + 1L
    if (k > length(out)) length(out) <- 2L * length(out)
    out[[k]] <- el
    pos <- el$end + 1
  }
  if (is.null(only_group) && pos != n + 1) {
    cli::cli_abort("Truncated DICOM element header.",
                   class = "thoraximagR_error_dicom")
  }
  out <- out[seq_len(k)]
  if (k == 0L) {
    return(data.frame(tag = character(), vr = character(), start = numeric(),
                      end = numeric(), value_start = numeric(),
                      length = numeric(), stringsAsFactors = FALSE))
  }
  data.frame(
    tag = vapply(out, `[[`, "", "tag"),
    vr = vapply(out, `[[`, "", "vr"),
    start = vapply(out, `[[`, 0, "start"),
    end = vapply(out, `[[`, 0, "end"),
    value_start = vapply(out, `[[`, 0, "value_start"),
    length = vapply(out, `[[`, 0, "length"),
    stringsAsFactors = FALSE
  )
}

# One element at `pos`.
dicom_element <- function(b, pos, explicit) {
  if (pos < 1 || pos + 7 > length(b)) {
    cli::cli_abort("Truncated DICOM element header.",
                   class = "thoraximagR_error_dicom")
  }
  group <- dicom_u16(b, pos)
  elem <- dicom_u16(b, pos + 2)
  tag <- sprintf("(%04X,%04X)", group, elem)
  if (explicit) {
    vr <- dicom_chars(b[pos + 4:5])
    if (!vr %in% c(dicom_long_vr, dicom_text_vr, "AT", "US", "SS",
                   "UL", "SL", "FL", "FD")) {
      cli::cli_abort("Invalid DICOM value representation {vr}.",
                     class = "thoraximagR_error_dicom")
    }
    if (vr %in% dicom_long_vr) {
      if (pos + 11 > length(b)) {
        cli::cli_abort("Truncated DICOM element header.",
                       class = "thoraximagR_error_dicom")
      }
      len <- dicom_u32(b, pos + 8)
      vstart <- pos + 12
    } else {
      len <- dicom_u16(b, pos + 6)
      vstart <- pos + 8
    }
  } else {
    vr <- dicom_dict$vr[match(tag, dicom_dict$tag)]
    if (is.na(vr)) vr <- "UN"
    len <- dicom_u32(b, pos + 4)
    vstart <- pos + 8
  }
  wire_vr <- vr
  undefined <- len == dicom_undefined
  value_explicit <- explicit && wire_vr != "UN"
  if (undefined) {
    # A sequence stored as UN is encoded in implicit VR (PS3.5 6.2.2).
    end <- dicom_skip_undefined(b, vstart, explicit && vr != "UN")
    len <- end - vstart + 1
    if (vr == "UN") vr <- "SQ"
  } else {
    end <- vstart + len - 1
    if (vr == "UN") {
      # Known tag written as UN: decode with the dictionary VR (as pydicom).
      known <- dicom_dict$vr[match(tag, dicom_dict$tag)]
      if (!is.na(known)) vr <- known
    }
  }
  if (end > length(b)) {
    cli::cli_abort("DICOM element {tag} runs past the end of the file.",
                   class = "thoraximagR_error_dicom")
  }
  # Even without a complete dictionary, an implicit-VR sequence is
  # recognisable by its item header. Never retain it as opaque binary data.
  if (vr == "UN" && len >= 8 && dicom_u16(b, vstart) == 0xFFFE &&
      dicom_u16(b, vstart + 2) == 0xE000) vr <- "SQ"
  list(tag = tag, vr = vr, start = pos, end = end, value_start = vstart,
       length = len, undefined = undefined, wire_vr = wire_vr,
       value_explicit = value_explicit)
}

# End position of a value of undefined length: a sequence of items (or
# pixel-data fragments) closed by the sequence delimiter (FFFE,E0DD).
dicom_skip_undefined <- function(b, pos, explicit) {
  n <- length(b)
  while (pos + 7 <= n) {
    group <- dicom_u16(b, pos)
    elem <- dicom_u16(b, pos + 2)
    len <- dicom_u32(b, pos + 4)
    if (group == 0xFFFE && elem == 0xE0DD) {
      return(pos + 7)
    }
    if (group == 0xFFFE && elem == 0xE000) {
      if (len == dicom_undefined) {
        # Item of undefined length: elements up to the item delimiter.
        pos <- pos + 8
        repeat {
          if (pos + 7 > n) break
          if (dicom_u16(b, pos) == 0xFFFE && dicom_u16(b, pos + 2) == 0xE00D) {
            pos <- pos + 8
            break
          }
          pos <- dicom_element(b, pos, explicit)$end + 1
        }
      } else {
        pos <- pos + 8 + len
      }
    } else {
      cli::cli_abort("Unexpected tag inside a DICOM sequence.",
                     class = "thoraximagR_error_dicom")
    }
  }
  cli::cli_abort("DICOM sequence without delimiter.",
                 class = "thoraximagR_error_dicom")
}

# Bytes to text: drop NUL padding, keep text that is not UTF-8 (e.g.
# ISO 8859-1 names) by converting it from Latin-1.
dicom_chars <- function(v) {
  v <- v[v != as.raw(0)]
  x <- rawToChar(v)
  if (!validUTF8(x)) x <- iconv(x, "latin1", "UTF-8")
  x
}

dicom_u16 <- function(b, pos) {
  as.integer(b[pos]) + 256L * as.integer(b[pos + 1])
}

dicom_u32 <- function(b, pos) {
  sum(as.numeric(b[pos + 0:3]) * c(1, 256, 65536, 16777216))
}

dicom_text_vr <- c("AE", "AS", "CS", "DA", "DS", "DT", "IS", "LO", "LT",
                   "PN", "SH", "ST", "TM", "UC", "UI", "UR", "UT")

# Decode a value to character.
dicom_decode <- function(b, start, len, vr) {
  if (len == 0) return("")
  if (vr %in% c("SQ", "OB", "OW", "OF", "OD", "OL", "OV")) {
    return(NA_character_)
  }
  v <- b[start:(start + len - 1)]
  if (vr == "UN") {
    # Unknown tag (implicit VR): show it if it is plain text.
    if (any(v != as.raw(0)) &&
        all(v == as.raw(0) | (v >= as.raw(0x20) & v <= as.raw(0x7E)))) {
      return(trimws(dicom_chars(v)))
    }
    return(NA_character_)
  }
  if (vr %in% dicom_text_vr) {
    return(trimws(dicom_chars(v)))
  }
  if (vr == "AT") {
    w <- readBin(v, "integer", n = len / 2, size = 2, signed = FALSE,
                 endian = "little")
    return(paste(sprintf("(%04X,%04X)", w[c(TRUE, FALSE)], w[c(FALSE, TRUE)]),
                 collapse = "\\"))
  }
  num <- switch(vr,
    US = readBin(v, "integer", n = len / 2, size = 2, signed = FALSE,
                 endian = "little"),
    SS = readBin(v, "integer", n = len / 2, size = 2, endian = "little"),
    UL = vapply(seq(1, len, by = 4), function(i) dicom_u32(v, i), 0),
    SL = readBin(v, "integer", n = len / 4, size = 4, endian = "little"),
    FL = readBin(v, "double", n = len / 4, size = 4, endian = "little"),
    FD = readBin(v, "double", n = len / 8, size = 8, endian = "little"),
    NULL
  )
  if (is.null(num)) return(NA_character_)
  paste(format(num, trim = TRUE, digits = 15), collapse = "\\")
}

# Writer (used by the R anonymiser) ----------------------------------------

# Bytes of one element with a new text value.
dicom_encode_text <- function(tag, vr, value, explicit) {
  val <- charToRaw(enc2utf8(value))
  if (length(val) %% 2L == 1L) {
    val <- c(val, if (vr == "UI") as.raw(0) else charToRaw(" "))
  }
  ge <- as.integer(strtoi(substring(tag, c(2, 7), c(5, 10)), 16L))
  head <- c(dicom_le(ge[1], 2), dicom_le(ge[2], 2))
  if (explicit) {
    if (vr %in% dicom_long_vr) {
      head <- c(head, charToRaw(vr), as.raw(c(0, 0)), dicom_le(length(val), 4))
    } else {
      head <- c(head, charToRaw(vr), dicom_le(length(val), 2))
    }
  } else {
    head <- c(head, dicom_le(length(val), 4))
  }
  c(head, val)
}

dicom_le <- function(x, size) {
  as.raw((x %/% 256^(seq_len(size) - 1)) %% 256)
}

# Built-in dictionary: the tags that thoraximagR reads, changes or that are
# common in CT and MRI.
dicom_dict <- utils::read.table(text = "tag;keyword;vr
(0002,0000);FileMetaInformationGroupLength;UL
(0002,0001);FileMetaInformationVersion;OB
(0002,0002);MediaStorageSOPClassUID;UI
(0002,0003);MediaStorageSOPInstanceUID;UI
(0002,0010);TransferSyntaxUID;UI
(0002,0012);ImplementationClassUID;UI
(0002,0013);ImplementationVersionName;SH
(0008,0005);SpecificCharacterSet;CS
(0008,0008);ImageType;CS
(0008,0016);SOPClassUID;UI
(0008,0018);SOPInstanceUID;UI
(0008,0020);StudyDate;DA
(0008,0021);SeriesDate;DA
(0008,0022);AcquisitionDate;DA
(0008,0023);ContentDate;DA
(0008,0030);StudyTime;TM
(0008,0031);SeriesTime;TM
(0008,0050);AccessionNumber;SH
(0008,0060);Modality;CS
(0008,0070);Manufacturer;LO
(0008,0080);InstitutionName;LO
(0008,0081);InstitutionAddress;ST
(0008,0090);ReferringPhysicianName;PN
(0008,0092);ReferringPhysicianAddress;ST
(0008,0094);ReferringPhysicianTelephoneNumbers;SH
(0008,1010);StationName;SH
(0008,1030);StudyDescription;LO
(0008,103E);SeriesDescription;LO
(0008,1040);InstitutionalDepartmentName;LO
(0008,1048);PhysiciansOfRecord;PN
(0008,1050);PerformingPhysicianName;PN
(0008,1060);NameOfPhysiciansReadingStudy;PN
(0008,1070);OperatorsName;PN
(0008,1090);ManufacturerModelName;LO
(0008,1120);ReferencedPatientSequence;SQ
(0010,0010);PatientName;PN
(0010,0020);PatientID;LO
(0010,0030);PatientBirthDate;DA
(0010,0032);PatientBirthTime;TM
(0010,0040);PatientSex;CS
(0010,1000);OtherPatientIDs;LO
(0010,1001);OtherPatientNames;PN
(0010,1002);OtherPatientIDsSequence;SQ
(0010,1005);PatientBirthName;PN
(0010,1010);PatientAge;AS
(0010,1040);PatientAddress;LO
(0010,1060);PatientMotherBirthName;PN
(0010,1080);MilitaryRank;LO
(0010,1081);BranchOfService;LO
(0010,1090);MedicalRecordLocator;LO
(0010,2154);PatientTelephoneNumbers;SH
(0010,2160);EthnicGroup;SH
(0010,21B0);AdditionalPatientHistory;LT
(0010,4000);PatientComments;LT
(0012,0062);PatientIdentityRemoved;CS
(0012,0063);DeidentificationMethod;LO
(0018,0010);ContrastBolusAgent;LO
(0018,0015);BodyPartExamined;CS
(0018,0050);SliceThickness;DS
(0018,0060);KVP;DS
(0018,0080);RepetitionTime;DS
(0018,0081);EchoTime;DS
(0018,0087);MagneticFieldStrength;DS
(0018,0088);SpacingBetweenSlices;DS
(0018,1000);DeviceSerialNumber;LO
(0018,1020);SoftwareVersions;LO
(0018,1120);GantryDetectorTilt;DS
(0018,1150);ExposureTime;IS
(0018,1151);XRayTubeCurrent;IS
(0018,1210);ConvolutionKernel;SH
(0018,5100);PatientPosition;CS
(0020,000D);StudyInstanceUID;UI
(0020,000E);SeriesInstanceUID;UI
(0020,0010);StudyID;SH
(0020,0011);SeriesNumber;IS
(0020,0013);InstanceNumber;IS
(0020,0032);ImagePositionPatient;DS
(0020,0037);ImageOrientationPatient;DS
(0020,0052);FrameOfReferenceUID;UI
(0020,1041);SliceLocation;DS
(0020,4000);ImageComments;LT
(0028,0002);SamplesPerPixel;US
(0028,0004);PhotometricInterpretation;CS
(0028,0006);PlanarConfiguration;US
(0028,0008);NumberOfFrames;IS
(0028,0009);FrameIncrementPointer;AT
(0028,0010);Rows;US
(0028,0011);Columns;US
(0028,0030);PixelSpacing;DS
(0028,0100);BitsAllocated;US
(0028,0101);BitsStored;US
(0028,0102);HighBit;US
(0028,0103);PixelRepresentation;US
(0028,0106);SmallestImagePixelValue;US
(0028,0107);LargestImagePixelValue;US
(0028,1050);WindowCenter;DS
(0028,1051);WindowWidth;DS
(0028,1052);RescaleIntercept;DS
(0028,1053);RescaleSlope;DS
(0032,1032);RequestingPhysician;PN
(0032,1033);RequestingService;LO
(0032,4000);StudyComments;LT
(0038,0010);AdmissionID;LO
(0040,0006);ScheduledPerformingPhysicianName;PN
(0040,0275);RequestAttributesSequence;SQ
(0040,1001);RequestedProcedureID;SH
(0040,2016);PlacerOrderNumberImagingServiceRequest;LO
(0040,2017);FillerOrderNumberImagingServiceRequest;LO
(0040,A123);PersonName;PN
(7FE0,0010);PixelData;OW", sep = ";", header = TRUE,
                               stringsAsFactors = FALSE)
