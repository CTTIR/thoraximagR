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
    system2(exe, args = args, stdout = TRUE, stderr = TRUE, timeout = 10),
    error = function(e) character()
  ))
  if (!is.null(attr(out, "status")) && attr(out, "status") != 0L) return(NA_character_)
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
tool_result <- function(result, path, cmd, request = NULL, transaction = NULL) {
  if (!is.null(transaction)) transaction$paths <- unique(c(transaction$paths, path))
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
  if (!is.null(request)) write_tool_receipt(request, path, result)
  if (!is.null(transaction)) transaction$committed <- TRUE
  path[[1L]]
}

# Reuse only a completed run with the same request and unchanged outputs.
reuse_output <- function(path, overwrite, verbose, request = NULL) {
  if (!is.null(request) && any(normalizePath(path, winslash = "/", mustWork = FALSE) %in%
                                names(request$inputs))) {
    cli::cli_abort("Output files must not replace the input images or transforms.",
                   class = "thoraximagR_error_output")
  }
  receipt_path <- paste0(path[[1L]], ".thoraximagr-run.rds")
  if (isTRUE(overwrite)) return(FALSE)
  if (!any(file.exists(path))) return(FALSE)
  receipt <- if (file.exists(receipt_path)) {
    suppressWarnings(tryCatch(readRDS(receipt_path), error = function(e) NULL))
  } else NULL
  valid <- !is.null(request) && is.list(receipt) && is.list(receipt$request) &&
    identical(receipt$schema, 1L) && identical(receipt$status, "complete") &&
    all(file.exists(path)) && identical(receipt$outputs, tool_fingerprints(path)) &&
    identical(receipt$request$command, request$command) &&
    identical(receipt$request$args, request$args) &&
    identical(receipt$request$inputs, request$inputs) &&
    identical(receipt$request$package_version, request$package_version)
  if (valid && !is.na(request$version)) {
    valid <- identical(receipt$request$version, request$version)
  }
  if (valid && !is.na(request$executable_md5)) {
    valid <- identical(receipt$request$executable_md5, request$executable_md5)
  }
  if (valid && length(request$runtime_versions)) {
    available <- !is.na(request$runtime_versions)
    valid <- identical(receipt$request$runtime_versions[names(request$runtime_versions)[available]],
                       request$runtime_versions[available])
  }
  if (!isTRUE(valid)) {
    cli::cli_abort(c(
      "Existing outputs have no matching complete run receipt.",
      "i" = "Use a new output path or explicitly set {.code overwrite = TRUE} to rerun.",
      "i" = "Required files, input/output checksums, parameters and available tool identity must match."
    ), class = "thoraximagR_error_output")
  }
  if (verbose) cli::cli_alert_info("Verified output, skipping: {.path {path[1]}}")
  TRUE
}

# MD5 checksums here detect changed files; they are not authentication.
tool_fingerprints <- function(paths) {
  if (!length(paths) || anyNA(paths) || !all(file.exists(paths)) || any(dir.exists(paths))) {
    cli::cli_abort("Every required input/output file must exist.",
                   class = "thoraximagR_error_input")
  }
  paths <- normalizePath(paths, winslash = "/", mustWork = TRUE)
  stats::setNames(unname(tools::md5sum(paths)), paths)
}

tool_request <- function(command, args, inputs, env_var = NULL) {
  exe <- find_tool(command, env_var)
  runtime_versions <- character()
  list(command = command, args = as.character(args), runtime_versions = runtime_versions,
       inputs = tool_fingerprints(inputs),
       package_version = as.character(utils::packageVersion("thoraximagR")),
       executable = if (nzchar(exe)) normalizePath(exe, winslash = "/") else NA_character_,
       executable_md5 = if (nzchar(exe)) unname(tools::md5sum(exe)) else NA_character_,
       version = if (nzchar(exe)) tool_version(exe) else NA_character_)
}

write_tool_receipt <- function(request, paths, result) {
  dest <- paste0(paths[[1L]], ".thoraximagr-run.rds")
  receipt <- list(schema = 1L, status = "complete", request = request,
                  outputs = tool_fingerprints(paths),
                  completed_at = format(Sys.time(), tz = "UTC", usetz = TRUE),
                  exit_code = result$exit_code)
  tmp <- tempfile(".thoraximagr-receipt-", tmpdir = dirname(dest))
  on.exit(unlink(tmp), add = TRUE)
  saveRDS(receipt, tmp, version = 2)
  # An unreadable or partial receipt is never eligible for reuse.
  if (!file.rename(tmp, dest)) {
    if (!file.copy(tmp, dest, overwrite = TRUE)) {
      cli::cli_abort("Could not save the completed run receipt {.path {dest}}.",
                     class = "thoraximagR_error_output")
    }
  }
  invisible(dest)
}

# Quarantine a previous output set before executing a replacement. Each backup
# stays beside its source, so renames do not cross filesystems. The wrapper's
# on.exit handler rolls back unless every newly requested output and receipt
# has been written successfully.
begin_tool_outputs <- function(paths, request, discover = NULL) {
  state <- new.env(parent = emptyenv())
  state$paths <- unique(c(paths, if (!is.null(discover)) discover()))
  state$discover <- discover
  state$receipt <- paste0(paths[[1L]], ".thoraximagr-run.rds")
  state$committed <- FALSE
  state$backups <- character()
  state$original_paths <- unique(c(state$paths, state$receipt))[file.exists(unique(c(state$paths, state$receipt)))]
  state$started <- FALSE
  state$lock <- character()
  if (any(normalizePath(state$paths, winslash = "/", mustWork = FALSE) %in% names(request$inputs))) {
    cli::cli_abort("Output files must not replace the input images or transforms.",
                   class = "thoraximagR_error_output")
  }
  ready <- FALSE
  on.exit(if (!ready) finish_tool_outputs(state), add = TRUE)
  for (path in state$paths) {
    lock <- paste0(path, ".thoraximagr-lock")
    dir.create(dirname(lock), recursive = TRUE, showWarnings = FALSE)
    if (!dir.create(lock, showWarnings = FALSE)) {
      cli::cli_abort(c("Another run owns the output, or its directory is not writable: {.path {path}}.",
                       "i" = "After an interrupted process, remove its lock only after confirming it has stopped."),
                     class = "thoraximagR_error_output")
    }
    state$lock <- c(state$lock, lock)
  }
  for (path in unique(c(state$paths, state$receipt))) {
    if (!file.exists(path)) next
    backup <- tempfile(".thoraximagr-previous-", tmpdir = dirname(path))
    if (!file.rename(path, backup)) {
      cli::cli_abort("Could not preserve the previous output {.path {path}}.",
                     class = "thoraximagR_error_output")
    }
    state$backups[path] <- backup
  }
  ready <- TRUE
  state$started <- TRUE
  state
}

finish_tool_outputs <- function(state) {
  if (!isTRUE(state$committed)) {
    paths <- unique(c(state$paths, state$receipt,
                      if (!is.null(state$discover)) state$discover()))
    # A backup may not yet exist if setup itself failed. Leave such original
    # files untouched; only paths absent after quarantine can be new outputs.
    if (length(state$backups)) {
      originals <- names(state$backups)
      for (path in intersect(paths, originals)) if (file.exists(path)) unlink(path)
      failed <- originals[!vapply(originals, function(path) {
        file.rename(state$backups[[path]], path)
      }, logical(1))]
      if (length(failed)) {
        cli::cli_warn("Previous outputs remain in backup files: {.path {unname(state$backups[failed])}}.",
                      class = "thoraximagR_warning_tool")
      }
    }
    # New artifacts have no previous version to restore.
    fresh <- setdiff(paths, state$original_paths %||% state$paths)
    fresh <- union(fresh, setdiff(state$paths, names(state$backups)))
    if (isTRUE(state$started)) unlink(fresh[file.exists(fresh)])
  } else {
    unlink(unname(state$backups))
  }
  unlink(state$lock, recursive = TRUE)
  invisible(NULL)
}
