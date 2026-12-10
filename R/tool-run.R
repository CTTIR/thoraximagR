# Running external command-line tools. Every wrapper goes through
# run_tool(), so the tests replace this one function and never call a tool.

# Path of an executable: first `<dir>/bin/<cmd>` and `<dir>/<cmd>` for the
# directory in `env_var` (e.g. FREESURFER_HOME), then the PATH.
# Returns "" when the command is not found.
find_tool <- function(cmd, env_var = NULL) {
  if (!is.null(env_var)) {
    dir <- Sys.getenv(env_var, unset = "")
    if (nzchar(dir)) {
      for (candidate in file.path(dir, c("bin", "."), cmd)) {
        if (file.exists(candidate)) {
          return(normalizePath(candidate))
        }
      }
    }
  }
  unname(Sys.which(cmd))
}

# Run a tool and capture its output. Each argument is quoted with shQuote(),
# so paths with spaces reach the tool intact. Returns
# list(exit_code, stdout, stderr, cmd); a non-zero exit gives a warning of
# class thoraximagR_warning_tool.
run_tool <- function(cmd, args = character(), env_var = NULL,
                     verbose = TRUE) {
  exe <- find_tool(cmd, env_var)
  if (!nzchar(exe)) {
    cli::cli_abort(
      c(
        "Cannot find {.cmd {cmd}}.",
        "i" = "Run {.fn thx_tools} to see which tools are installed."
      ),
      class = "thoraximagR_error_tool"
    )
  }
  args <- quote_args(args)
  full_cmd <- paste(c(exe, args), collapse = " ")
  if (verbose) {
    cli::cli_inform("Running: {.code {full_cmd}}")
  }

  stdout_file <- tempfile("thoraximagR_stdout_")
  stderr_file <- tempfile("thoraximagR_stderr_")
  on.exit(unlink(c(stdout_file, stderr_file)), add = TRUE)
  result <- tryCatch(
    {
      exit_code <- system2(exe, args = args, stdout = stdout_file,
                           stderr = stderr_file)
      list(
        exit_code = as.integer(exit_code),
        stdout = readLines(stdout_file, warn = FALSE),
        stderr = readLines(stderr_file, warn = FALSE),
        cmd = full_cmd
      )
    },
    error = function(e) {
      list(exit_code = -1L, stdout = character(),
           stderr = conditionMessage(e), cmd = full_cmd)
    }
  )

  if (!identical(result$exit_code, 0L)) {
    cli::cli_warn(
      c(
        "{.cmd {cmd}} failed.",
        "x" = "Exit code: {result$exit_code}",
        "i" = "stderr: {paste(utils::tail(result$stderr, 5), collapse = ' ')}"
      ),
      class = "thoraximagR_warning_tool"
    )
  }
  result
}

quote_args <- function(args) {
  vapply(as.character(args), shQuote, character(1), USE.NAMES = FALSE)
}

# First line of a tool's version output, or NA.
tool_version <- function(exe, args = "--version") {
  out <- suppressWarnings(tryCatch(
    system2(exe, args = args, stdout = TRUE, stderr = TRUE),
    error = function(e) character()
  ))
  out <- trimws(out[nzchar(trimws(out))])
  if (length(out) == 0L) NA_character_ else out[[1L]]
}

# Shared body of the check_*() functions.
tool_status <- function(name, exe, version_args = "--version", url,
                        verbose = TRUE) {
  available <- nzchar(exe)
  version <- if (available) tool_version(exe, version_args) else NA_character_
  if (verbose) {
    if (available) {
      cli::cli_alert_success("{name} found: {version} at {.path {exe}}")
    } else {
      cli::cli_alert_danger("{name} not found. See {.url {url}}.")
    }
  }
  list(
    available = available,
    version = version,
    path = if (available) exe else NA_character_
  )
}

# Output path for a wrapper: `output` if given, else `<stem><suffix>` in
# `output_dir` (default: the folder of `input`).
default_output <- function(input, output, output_dir, suffix) {
  if (!is.null(output)) {
    return(output)
  }
  dir <- output_dir %||% dirname(input)
  file.path(dir, paste0(basename(nii_stem(input)), suffix))
}

# Strip a NIfTI extension (.nii or .nii.gz) from a file name.
nii_stem <- function(path) {
  sub("\\.nii(\\.gz)?$", "", path)
}

check_nifti_input <- function(input, call = rlang::caller_env()) {
  check_string(input, call = call)
  if (!grepl("\\.nii(\\.gz)?$", input)) {
    cli::cli_abort("{.arg input} must be a NIfTI file (.nii or .nii.gz).",
                   class = "thoraximagR_error_input", call = call)
  }
  invisible(input)
}

# Finish a wrapper: return `path` if the tool exited 0 and wrote it, else
# NA with a warning of class thoraximagR_warning_tool.
tool_result <- function(result, path, cmd) {
  if (!identical(result$exit_code, 0L)) {
    return(NA_character_)
  }
  if (!all(file.exists(path))) {
    cli::cli_warn(
      c(
        "{.cmd {cmd}} finished but did not write {.path {path[!file.exists(path)]}}.",
        "i" = "Check the tool version and the messages printed by {.cmd {cmd}}."
      ),
      class = "thoraximagR_warning_tool"
    )
    return(NA_character_)
  }
  path[[1L]]
}

# TRUE when the output exists and should be reused.
reuse_output <- function(path, overwrite, verbose) {
  if (!overwrite && all(file.exists(path))) {
    if (verbose) {
      cli::cli_alert_info("Output exists, skipping: {.path {path[1]}}")
    }
    return(TRUE)
  }
  FALSE
}
