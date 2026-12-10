## Submission

This is a new submission of `thoraximagR` (version 0.1.0). Draft: not yet
submitted.

## Test environments

* Local: Linux (x86_64-pc-linux-gnu), 10 December 2026: `R CMD check --as-cran`
  (without the PDF manual).

## R CMD check results

0 errors | 0 warnings | 0 notes (locally; CRAN will add the "New
submission" NOTE).

## Notes for CRAN

* The tool checks refer to external software that is declared in
  SystemRequirements and is optional: 'TotalSegmentator', 'lungmask',
  'dcm2niix' and Python 3 with 'pydicom'. None of these is called during
  examples, tests or vignettes on CRAN; tests that need them are skipped
  when they are missing.
* All other functions have runnable examples on two small synthetic chest
  CT phantoms (`inst/extdata/phantom/`, built from geometric shapes by
  `data-raw/make_chest_phantom.R`, no third-party data) or inline data, and
  write only to `tempdir()`.
* `download_dataset()` downloads only when called by the user; its
  download example is in `\dontrun{}`, and tests mock the download.
