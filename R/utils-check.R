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
  nonfinite <- vapply(args, function(x) any(!is.finite(x) & !is.na(x)), logical(1))
  if (any(nonfinite)) {
    cli::cli_abort("{.arg {names(args)[nonfinite]}} must contain finite values or NA.",
                   class = "thoraximagR_error_input", call = call)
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

# Abort unless `x` is logical (TRUE/FALSE/NA), 0/1 numeric or yes/no text;
# return logical. Never coerces silently: "Yes" or "1" in a character column
# would otherwise become NA with as.logical().
as_flag <- function(x, arg = rlang::caller_arg(x),
                    call = rlang::caller_env()) {
  if (is.factor(x)) {
    x <- as.character(x)
  }
  if (is.logical(x)) {
    return(x)
  }
  if (is.numeric(x) && all(x[!is.na(x)] %in% c(0, 1))) {
    return(as.logical(x))
  }
  if (is.character(x)) {
    v <- tolower(trimws(x))
    yes <- c("true", "t", "yes", "y", "1")
    no <- c("false", "f", "no", "n", "0")
    if (all(is.na(v) | v %in% c(yes, no))) {
      return(ifelse(is.na(v), NA, v %in% yes))
    }
  }
  cli::cli_abort(
    "{.arg {arg}} must be logical (TRUE/FALSE), 0/1 or yes/no.",
    class = "thoraximagR_error_input",
    call = call
  )
}

# Bicortical displacement of rib fractures from logical/0-1/yes-no input or
# from the CWIS displacement categories (see cwis_displacement()), where
# only "displaced" (no contact between the fragments) counts.
as_displaced <- function(x, arg = rlang::caller_arg(x),
                         call = rlang::caller_env()) {
  cwis <- c("undisplaced", "offset", "displaced")
  if (is.factor(x) || is.character(x)) {
    v <- tolower(trimws(as.character(x)))
    if (all(is.na(v) | v %in% cwis)) {
      return(ifelse(is.na(v), NA, v == "displaced"))
    }
  }
  as_flag(x, arg = arg, call = call)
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

# Abort if any of the named numeric arguments is negative.
check_nonnegative <- function(..., call = rlang::caller_env()) {
  args <- list(...)
  bad <- vapply(args, function(x) any(x < 0, na.rm = TRUE), logical(1))
  if (any(bad)) {
    cli::cli_abort("{.arg {names(args)[bad]}} must not be negative.",
                   class = "thoraximagR_error_input", call = call)
  }
  invisible(TRUE)
}

# Abort unless SpO2 values are in percent (a fraction such as 0.95 is a
# common slip and would give S/F ratios 100 times too small).
check_spo2_percent <- function(spo2, call = rlang::caller_env()) {
  v <- spo2[!is.na(spo2)]
  if (any(v < 0 | v > 100)) {
    cli::cli_abort("{.arg spo2} must lie between 0 and 100 %.",
                   class = "thoraximagR_error_input", call = call)
  }
  if (length(v) && all(v <= 1) && any(v > 0)) {
    cli::cli_abort(c("{.arg spo2} must be in percent, not a fraction.",
                     "i" = "Multiply by 100 (e.g. 0.95 -> 95)."),
                   class = "thoraximagR_error_input", call = call)
  }
  invisible(TRUE)
}
