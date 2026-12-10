# Input checks shared by the metric and score functions.

# Abort unless every argument is numeric (or all-NA logical) and the
# lengths can be recycled: each argument has length 1 or the common length
# (0 if any argument is empty), as in the tidyverse recycling rules.
check_metric_inputs <- function(..., call = rlang::caller_env()) {
  args <- list(...)
  ok <- vapply(
    args,
    function(x) is.numeric(x) || (is.logical(x) && all(is.na(x))),
    logical(1)
  )
  if (!all(ok)) {
    cli::cli_abort(
      "{.arg {names(args)[!ok]}} must be numeric.",
      class = "thoraximagR_error_input",
      call = call
    )
  }
  check_lengths(args, call = call)
}

# Abort unless the arguments have length 1 or a common length.
check_lengths <- function(args, call = rlang::caller_env()) {
  sizes <- lengths(args)
  common <- common_length(args)
  bad <- !(sizes == 1L | sizes == common)
  if (any(bad)) {
    cli::cli_abort(
      c(
        "The inputs must have length 1 or a common length.",
        "i" = paste0(
          "Lengths: ", paste0(names(args), " = ", sizes, collapse = ", "), "."
        )
      ),
      class = "thoraximagR_error_input",
      call = call
    )
  }
  invisible(TRUE)
}

common_length <- function(args) {
  sizes <- lengths(args)
  if (length(sizes) == 0L || any(sizes == 0L)) 0L else max(sizes)
}

# Abort unless `x` is logical (TRUE/FALSE/NA) or 0/1 numeric; return logical.
as_flag <- function(x, arg = rlang::caller_arg(x),
                    call = rlang::caller_env()) {
  if (is.logical(x)) {
    return(x)
  }
  if (is.numeric(x) && all(x[!is.na(x)] %in% c(0, 1))) {
    return(as.logical(x))
  }
  cli::cli_abort(
    "{.arg {arg}} must be logical (TRUE/FALSE) or 0/1.",
    class = "thoraximagR_error_input",
    call = call
  )
}

# Match a character vector against allowed levels (case-insensitive);
# NA stays NA, anything else is an error.
as_level <- function(x, levels, arg = rlang::caller_arg(x),
                     call = rlang::caller_env()) {
  if (is.factor(x)) {
    x <- as.character(x)
  }
  if (is.logical(x) && all(is.na(x))) {
    return(rep(NA_character_, length(x)))
  }
  if (!is.character(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be one of {.val {levels}}.",
      class = "thoraximagR_error_input",
      call = call
    )
  }
  out <- tolower(trimws(x))
  bad <- !is.na(out) & !out %in% levels
  if (any(bad)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be one of {.val {levels}}.",
        "x" = "Not allowed: {.val {unique(x[bad])}}."
      ),
      class = "thoraximagR_error_input",
      call = call
    )
  }
  out
}

# Abort unless `x` is a single non-NA string.
check_string <- function(x, arg = rlang::caller_arg(x),
                         call = rlang::caller_env()) {
  if (!is.character(x) || length(x) != 1L || is.na(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be a single string.",
      class = "thoraximagR_error_input",
      call = call
    )
  }
  invisible(x)
}
