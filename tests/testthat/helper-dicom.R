# Synthetic DICOM files for the anonymiser tests.

# A file with identifiers in places a top-level-only anonymiser misses.
write_identifying_dicom <- function(path, explicit = TRUE) {
  el <- function(tag, vr, value) {
    thoraximagR:::dicom_encode_text(tag, vr, value, explicit)
  }
  sq <- function(tag_bytes, ...) {
    items <- lapply(list(...), function(x) {
      c(as.raw(c(0xFE, 0xFF, 0x00, 0xE0, 0xFF, 0xFF, 0xFF, 0xFF)), x,
        as.raw(c(0xFE, 0xFF, 0x0D, 0xE0, 0, 0, 0, 0)))
    })
    c(as.raw(tag_bytes), if (explicit) c(charToRaw("SQ"), as.raw(c(0, 0))),
      as.raw(c(0xFF, 0xFF, 0xFF, 0xFF)), unlist(items),
      as.raw(c(0xFE, 0xFF, 0xDD, 0xE0, 0, 0, 0, 0)))
  }
  # (0008,1110) ReferencedStudySequence is kept, but its item carries a
  # private tag and a nested name
  keep_sq <- sq(c(0x08, 0x00, 0x10, 0x11),
                c(el("(0008,1150)", "UI", "1.2.3"),
                  el("(0009,1001)", "LO", "PRIVSECRET"),
                  el("(0010,0010)", "PN", "NESTED^NAME")))
  bytes <- c(
    el("(0008,0020)", "DA", "20250101"),
    el("(0008,0050)", "SH", "ACC998877"),
    el("(0008,0060)", "CS", "CT"),
    keep_sq,
    el("(0010,0000)", "UL", "\x01\x02\x03\x04"),
    el("(0010,0010)", "PN", "DOE^JOHN"),
    el("(0010,0020)", "LO", "HOSP12345"),
    el("(0010,0040)", "CS", "M"),
    el("(0010,1000)", "LO", "OTHERID999"),
    sq(c(0x10, 0x00, 0x02, 0x10), el("(0010,0020)", "LO", "NESTEDID777")),
    el("(0011,1001)", "LO", "TOPPRIVATE"),
    el("(0032,1032)", "PN", "DR^REQUESTING"),
    el("(0038,0010)", "LO", "ADMIT555")
  )
  writeBin(bytes, path)
  path
}
