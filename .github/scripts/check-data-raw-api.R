# Check the commented-out recipes in data-raw/create-atlas.R against the live
# API, because nothing else in CI ever looks at them.
#
# The file is a teaching script: every recipe is commented out, so it is never
# parsed, never linted for undefined arguments and never run. Arguments that
# ggseg.extra renames therefore rot here silently, and the atlas author who
# uncomments the block is the one who finds out.
#
# Usage: Rscript .github/scripts/check-data-raw-api.R [file] [atlas_symbol]

args <- commandArgs(trailingOnly = TRUE)
path <- if (length(args) >= 1) args[1] else "data-raw/create-atlas.R"
atlas_symbol <- if (length(args) >= 2) args[2] else "ATLASNAME"

suppressMessages({
  library(ggseg.extra)
  library(ggseg.formats)
  library(dplyr)
})

found <- new.env(parent = emptyenv())
found$problems <- character()
note <- function(line, ...) {
  found$problems <- c(
    found$problems,
    sprintf("%s:%d: %s", path, line, paste0(...))
  )
}

lines <- readLines(path, warn = FALSE)
commented <- grepl("^#", lines)
run_id <- cumsum(!commented & c(TRUE, head(commented, -1)))
run_id[!commented] <- NA

looks_like_code <- function(txt) {
  first <- txt[nzchar(trimws(txt))][1]
  !is.na(first) &&
    grepl("^\\s*([a-zA-Z._][a-zA-Z0-9._]*\\s*(<-|\\(|\\$)|if\\s*\\()", first)
}

pattern_args <- c("pattern", "exclude", "labels")

resolve <- function(fun) {
  if (is.name(fun)) {
    return(tryCatch(match.fun(as.character(fun)), error = function(e) NULL))
  }
  if (is.call(fun) && identical(as.character(fun[[1]]), "::")) {
    ns <- as.character(fun[[2]])
    nm <- as.character(fun[[3]])
    return(tryCatch(getExportedValue(ns, nm), error = function(e) NULL))
  }
  NULL
}

fun_label <- function(fun) paste(deparse(fun), collapse = "")

ggsegverse_fun <- function(fun, f) {
  ns <- environmentName(environment(f))
  ns %in% c("ggseg.extra", "ggseg.formats", "ggseg", "ggseg3d")
}

renamed_args <- function(f) {
  body_txt <- paste(deparse(body(f)), collapse = " ")
  m <- regmatches(
    body_txt,
    gregexpr("resolve_renamed_arg[(][^)]*[)]", body_txt)
  )[[1]]
  old <- regmatches(m, regexpr('"[^"]+", *"[^"]+", *"[^"]+"\\)$', m))
  sub('^"([^"]+)".*', "\\1", old)
}

strict_dots <- function(f) {
  body_txt <- paste(deparse(body(f)), collapse = " ")
  grepl("check_dots_empty", body_txt, fixed = TRUE)
}

check_call <- function(expr, line) {
  fun <- expr[[1]]
  f <- resolve(fun)
  if (is.null(f) || !is.function(f) || is.primitive(f)) {
    return(invisible())
  }
  fmls <- names(formals(f))
  supplied <- names(expr)[-1]
  if (is.null(supplied)) {
    supplied <- rep("", length(expr) - 1)
  }
  named <- supplied[nzchar(supplied)]

  if (!("..." %in% fmls) || strict_dots(f)) {
    known <- setdiff(fmls, "...")
    for (a in named) {
      if (length(charmatch(a, known)) && !is.na(charmatch(a, known))) {
        next
      }
      note(
        line,
        sprintf(
          "`%s()` has no argument `%s`. Available: %s",
          fun_label(fun),
          a,
          paste(known, collapse = ", ")
        )
      )
    }
  }

  if (!ggsegverse_fun(fun, f)) {
    return(invisible())
  }
  for (a in intersect(named, renamed_args(f))) {
    note(
      line,
      sprintf(
        "`%s()` renamed `%s`; the old spelling still works but warns.",
        fun_label(fun),
        a
      )
    )
  }

  for (a in intersect(named, pattern_args)) {
    value <- expr[[a]]
    if (is.character(value)) {
      note(
        line,
        sprintf(
          paste(
            "`%s()` is given a string literal for `%s`; a literal that",
            "matches nothing is applied in silence. Use `context_pattern`."
          ),
          fun_label(fun),
          a
        )
      )
    }
  }
  invisible()
}

walk <- function(expr, line) {
  if (!is.call(expr)) {
    return(invisible())
  }
  head_sym <- if (is.name(expr[[1]])) as.character(expr[[1]]) else ""
  if (head_sym == "$" && identical(deparse(expr[[2]]), atlas_symbol)) {
    note(
      line,
      sprintf(
        paste(
          "`%s$%s`: the atlas is an S7 object and does not support `$`.",
          "Use the accessors."
        ),
        atlas_symbol,
        deparse(expr[[3]])
      )
    )
  }
  if (!head_sym %in% c("$", "@", "::", ":::")) {
    check_call(expr, line)
  }
  for (i in seq_along(expr)) {
    part <- tryCatch(expr[[i]], error = function(e) NULL)
    if (!is.null(part)) walk(part, line)
  }
  invisible()
}

blocks <- 0L
for (id in unique(stats::na.omit(run_id))) {
  idx <- which(run_id %in% id)
  txt <- sub("^#[ ]?", "", lines[idx])
  if (!looks_like_code(txt)) {
    next
  }
  blocks <- blocks + 1L
  exprs <- tryCatch(
    parse(text = txt),
    error = function(e) {
      note(idx[1], "uncommented block does not parse: ", conditionMessage(e))
      NULL
    }
  )
  if (is.null(exprs)) {
    next
  }
  for (e in exprs) {
    walk(e, idx[1])
  }
}

live <- which(!commented & nzchar(trimws(lines)))
for (i in live) {
  exprs <- tryCatch(parse(text = lines[i]), error = function(e) NULL)
  if (!is.null(exprs)) {
    for (e in exprs) {
      walk(e, i)
    }
  }
}

cat(sprintf("Checked %d commented recipe blocks in %s\n", blocks, path))
problems <- unique(found$problems)
if (length(problems) > 0) {
  cat(paste0("  ", problems, collapse = "\n"), "\n", sep = "")
  stop(
    sprintf("%d API problem(s) in %s", length(problems), path),
    call. = FALSE
  )
}
cat("No API problems found\n")
