# Helpers for the wrapper tests. No external tool is ever called:
# run_tool() is replaced by a stub that records its arguments and writes the
# files the real tool would write.

arg_value <- function(args, flag) {
  i <- match(flag, args)
  if (is.na(i)) NA_character_ else args[[i + 1L]]
}

tool_outputs <- function(cmd, args) {
  switch(cmd,
    "TotalSegmentator" = {
      dir <- arg_value(args, "-o")
      task <- arg_value(args, "-ta")
      if (identical(task, "pleural_pericard_effusion")) {
        file.path(dir, c("pleural_effusion.nii.gz", "pericardial_effusion.nii.gz"))
      } else {
        i <- match("--roi_subset", args)
        end <- match("--device", args) - 1L
        file.path(dir, paste0(args[(i + 1L):end], ".nii.gz"))
      }
    },
    "lungmask" = args[[2L]],
    character()
  )
}

local_fake_tools <- function(exit_code = 0L, write = TRUE,
                             env = parent.frame()) {
  rec <- new.env()
  rec$calls <- list()
  testthat::local_mocked_bindings(
    find_tool = function(...) "",
    run_tool = function(cmd, args = character(), ...) {
      rec$calls[[length(rec$calls) + 1L]] <- list(cmd = cmd, args = args)
      if (exit_code == 0L && write) {
        for (f in tool_outputs(cmd, args)) {
          dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
          file.create(f)
        }
      }
      list(exit_code = as.integer(exit_code), stdout = character(),
           stderr = character(), cmd = cmd)
    },
    .env = env
  )
  rec
}

touch <- function(...) {
  paths <- c(...)
  for (p in paths) {
    dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE)
    file.create(p)
  }
  invisible(paths)
}
