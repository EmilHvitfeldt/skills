#!/usr/bin/env Rscript
# Count every expect_*() call in a testthat directory.
#
# Usage:
#   Rscript audit-expectations.R [tests_dir]           counts per expectation
#   Rscript audit-expectations.R [tests_dir] --where   also list file:line for
#                                                      the discouraged ones
#
# tests_dir defaults to tests/testthat. Run from the package root.

args <- commandArgs(trailingOnly = TRUE)
where <- "--where" %in% args
args <- setdiff(args, "--where")
dir <- if (length(args) > 0) args[[1]] else "tests/testthat"

discouraged <- c(
  "expect_true",
  "expect_false",
  "expect_equal",
  "expect_warning",
  "expect_error",
  "expect_message"
)

files <- list.files(
  dir,
  pattern = "\\.[Rr]$",
  recursive = TRUE,
  full.names = TRUE
)
if (length(files) == 0) {
  stop("No R files found in ", dir, call. = FALSE)
}

pattern <- "\\bexpect_[A-Za-z0-9_]+(?=\\s*\\()"
hits <- list()

for (f in files) {
  lines <- readLines(f, warn = FALSE)
  code <- sub("#.*$", "", lines)
  m <- gregexpr(pattern, code, perl = TRUE)
  found <- regmatches(code, m)
  idx <- which(lengths(found) > 0)
  for (i in idx) {
    hits[[length(hits) + 1]] <- data.frame(
      file = f,
      line = i,
      expectation = found[[i]],
      text = trimws(lines[[i]]),
      stringsAsFactors = FALSE
    )
  }
}

all_hits <- do.call(rbind, hits)

counts <- sort(table(all_hits$expectation), decreasing = TRUE)
res <- data.frame(
  expectation = names(counts),
  n = as.integer(counts),
  discouraged = names(counts) %in% discouraged,
  row.names = NULL
)
print(res, row.names = FALSE)

if (where) {
  bad <- all_hits[all_hits$expectation %in% discouraged, ]
  bad <- bad[order(bad$expectation, bad$file, bad$line), ]
  cat("\nDiscouraged calls:\n")
  for (i in seq_len(nrow(bad))) {
    cat(sprintf(
      "%s:%d  %s\n",
      bad$file[[i]],
      bad$line[[i]],
      bad$text[[i]]
    ))
  }
}
