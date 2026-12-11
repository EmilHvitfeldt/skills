---
name: tidy-test-expectations
description: Replace vague testthat expectations in an R package with specific ones. Audits tests for expect_true(), expect_false(), expect_equal(), expect_warning() and expect_error(), then rewrites them as expect_shape(), expect_all_equal(), expect_in(), expect_type(), expect_s3_class(), expect_identical(), expect_snapshot() and similar, so failures show useful messages. Use whenever the user wants to clean up, modernize, audit or "weed out" test expectations, reduce expect_true or expect_equal usage, or make an R package's tests follow tidyverse testing best practices.
---

# Tidy test expectations

Turn vague testthat expectations into specific ones across an R package's tests, in small reviewable batches. The goal is better failure messages with no change in what is tested.

## Keep the catalog current

The tables in this skill are known-good examples, not the full list of expectations. testthat gains new ones over time, so before rewriting anything refresh the catalog and prefer a newer, more specific expectation when one fits.

1. Read the reference index at <https://testthat.r-lib.org/reference/index.html>. The "Expectations" sections (values, side effects, snapshot tests) are the catalog: for each expectation, read its one-line description and open its page if it could fit a pattern you see. The "Basics" section has `expect_equal()`, `expect_identical()`, `expect_error()`, `expect_warning()`, `expect_true()` and `expect_false()`, which are the ones this skill replaces.
2. If there is no network access, list what the installed version provides: `Rscript -e 'sort(grep("^expect_", getNamespaceExports("testthat"), value = TRUE))'`, and read the help page (`?expect_in`) for any name that is unfamiliar. Also note the installed version, since the rewrite must only use expectations that exist in the version the package requires.
3. Verify that every expectation you are about to use exists in the installed version (`exists("expect_shape")` after `library(testthat)`). Do not invent names that are not in the catalog, and do not assume an expectation has a negated twin: for example there is no `expect_not_identical()` or `expect_not_equal()`.
4. When the catalog has something that fits a pattern the tables do not cover, use it, and mention it in the final report so the tables here can be updated.

## Preference order

For every call that is not already specific, pick the first option that fits:

1. A specific expectation (see the tables below).
2. `expect_identical()` for exact values.
3. `expect_equal()` only when a numeric tolerance is genuinely needed (floating point model output, predictions compared across engines). Keep it as is, without adding a comment.

For conditions use `expect_snapshot()` (warnings, messages) and `expect_snapshot(error = TRUE)` (errors), not `expect_warning()` or `expect_error()`. Use `expect_no_error()` rather than `expect_error(x, regexp = NA)`.

## Workflow

0. **Refresh the catalog** of expectations (see "Keep the catalog current").
1. **Check requirements.** The package's `DESCRIPTION` needs `testthat (>= 3.3.0)` in `Suggests` and edition 3 (`Config/testthat/edition: 3`) for `expect_all_equal()`, `expect_all_true()`, `expect_all_false()` and friends. Check the installed version. If the package must support older testthat, say so and skip the expectations it lacks.
2. **Audit.** From the package root run `Rscript <skill-dir>/scripts/audit-expectations.R` for counts, and add `--where` to list the file and line of every discouraged call. Report the counts to the user.
3. **Check the project's own rules.** Read any project instructions (for example a contributor guide or `CLAUDE.md`/`AGENTS.md`) for testing conventions and follow them where they differ from this skill.
4. **Work in batches, one expectation family at a time**, in this order. Each batch is its own commit or PR:
   1. `expect_true()` / `expect_false()`
   2. `expect_equal()`
   3. `expect_warning()` / `expect_error()` to snapshots, and `regexp = NA` to `expect_no_error()`
5. **Within a batch, go file by file.** Rewrite, then run just that file's tests (`devtools::test(filter = "^name")`) before moving on. Run the full suite at the end of the batch, then `air format .` (or the project's formatter).
6. **Review snapshot changes by hand.** New `_snaps/` entries must show the intended warning or error, not an incidental one.
7. **Re-run the audit** and report what is left. Anything intentionally kept is listed in the final report, not annotated in the test files.

If sub-agents are available, one per test file (or group of files) works well for the mechanical rewrites; give each the tables below and the preference order, and review the diffs yourself. If not, do the files sequentially.

## Replacements for `expect_true()` / `expect_false()`

| Existing | Replacement |
|---|---|
| `expect_true(inherits(x, "cls"))` | `expect_s3_class(x, "cls")` |
| `expect_true(is.list(x))`, `is.numeric(x)` | `expect_type(x, "list")`, `expect_type(x, "double")` (`is.numeric()` also accepts integers, so check the real type) |
| `expect_true(is.null(x))` | `expect_null(x)` |
| `expect_true(all(x == "a"))` | `expect_all_equal(x, "a")` |
| `expect_true(all(is.na(x)))` | `expect_all_equal(x, NA_real_)` (match the `NA` type to the vector) |
| `expect_true(all(map_lgl(x, ~ nrow(.x) == 0)))` | `expect_all_equal(map_int(x, nrow), 0L)` (map to values first, then compare) |
| `expect_true(all(<logical vector>))` | `expect_all_true(<logical vector>)` |
| `expect_false(any(<logical vector>))` | `expect_all_false(<logical vector>)` |
| `expect_true("a" %in% x)`, `expect_true(all(a %in% b))` | `expect_in("a", x)`, `expect_in(a, b)` |
| `expect_true(any(names(x) == "a"))` | `expect_in("a", names(x))` |
| `expect_true(nrow(x) == n)`, `expect_true(nrow(a) == nrow(b))` | `expect_shape(x, nrow = n)`, `expect_shape(a, nrow = nrow(b))` |
| `expect_true(length(x) == n)` | `expect_length(x, n)` |
| `expect_true(x == "a")` | `expect_identical(x, "a")` |
| `expect_true(sum(cond) == n)` | `expect_identical(sum(cond), n)` with an integer `n` (`sum()` of a logical is an integer) |
| `expect_true(a > b)`, `>=`, `<`, `<=` | `expect_gt()`, `expect_gte()`, `expect_lt()`, `expect_lte()` |
| `expect_false(identical(a, b))` | testthat has no `expect_not_identical()`. Assert the value that is expected instead (`expect_identical(b, <expected>)`), or keep the call as is |
| `expect_true(grepl("re", x))` | `expect_match(x, "re")` (and `expect_no_match()` for the negation) |
| `expect_true(setequal(a, b))` | `expect_setequal(a, b)` |
| `expect_true(length(intersect(a, b)) == 0)` | `expect_disjoint(a, b)` |
| `expect_true(is.function(f))` | `expect_type(f, "closure")` |
| `expect_true(R6::is.R6(x))`, `inherits(x, "R6ClassName")` | `expect_r6_class(x, "R6ClassName")` |
| `expect_true(vctrs::vec_is(x, ptype, n))` | `expect_vector(x, ptype, n)` |
| `expect_true(class(x) == "try-error")` | `expect_s3_class(x, "try-error")` |

If nothing specific fits, leave the call and mention it instead of forcing a worse test.

## Replacements for `expect_equal()`

| Existing | Replacement |
|---|---|
| `expect_equal(nrow(x), n)` (usually the largest group) | `expect_shape(x, nrow = n)` |
| `expect_equal(dim(x), c(r, c))` | `expect_shape(x, dim = c(r, c))` |
| `expect_equal(length(x), n)` | `expect_length(x, n)` |
| `expect_equal(names(x), c(...))` | `expect_named(x, c(...))` |
| `expect_equal(class(x), "cls")` | `expect_s3_class(x, "cls", exact = TRUE)`, or `expect_type()` for base types |
| `expect_equal(unique(x), "a")` | `expect_all_equal(x, "a")` |
| exact strings, integers, factors, character/integer vectors | `expect_identical()` |
| large or awkward objects (tibbles, lists, fits) | `expect_snapshot()` or `expect_identical()`, decided case by case |
| floating point results | keep `expect_equal()`, add `tolerance =` only if needed |

### Type pitfalls with `expect_identical()`

Fix the expected value, never loosen the expectation:

- Literals: `2` to `2L`, `NA` to `NA_integer_` / `NA_real_` / `NA_character_`, `c(20, 5, 5)` to `c(20L, 5L, 5L)`.
- `nrow()`, `length()`, `sum()` of logicals and `as.vector(table(...))` are integers.
- Classed vectors (case weights, factors, units) carry attributes: compare `unclass(x)`, or use `expect_s3_class()` plus a separate value check.
- Names: wrap the unnamed side in `unname()`, or check `expect_named()` separately.
- Helpers that build expected values may need integer fixes of their own, including `NA` defaults. Change the helper and its call sites together.

## Conditions

- `expect_warning(x)` becomes `expect_snapshot(x)`. Confirm the captured warning is the intended one.
- `expect_error(x)` becomes `expect_snapshot(error = TRUE, x)`. If the test relied on a condition class, use `cnd_class = TRUE` so the class is recorded too.
- `expect_error(x, regexp = NA)` becomes `expect_no_error(x)`.
- A local wrapper such as `expect_error_xyz <- function(x) expect_error(x, class = "xyz")` should be replaced by a snapshot with `cnd_class = TRUE`, then removed.
- If lowering resample counts or iterations to speed tests starts emitting warnings, snapshot them rather than suppressing them. Keep speed changes out of expectation PRs.

## Housekeeping

- Delete commented-out expectations instead of converting them.
- Drop a weak check when a neighbouring expectation on the same object already covers it (for example `expect_true(is_tibble(x))` next to `expect_s3_class(x, "tbl_df")`).
- Leave thin helper wrappers around specific expectations alone (for example `expect_s3_class_tune_results()`): they already give good failures.
- Test-only changes need no `NEWS` entry.

## Guardrails

- Never add comments to the test files. Calls that are deliberately kept get mentioned in the final report only.
- Behavior-equivalent rewrites only. Do not change what is asserted, add coverage or restructure tests in the same batch.
- `expect_s3_class(x, "cls")` errors on non-S3 objects where `inherits()` returned `FALSE`. That is usually the stricter, correct check, but confirm on each hit.
- If a rewritten test fails, work out whether the old expectation was too loose (fix the expected value) or the rewrite changed meaning (revert it). Do not weaken the new expectation to make it pass.
- Do not push or open a PR unless the user asks.

## Final report

Give the before and after counts from the audit script, list any calls deliberately kept with the reason, and call out any snapshot files that changed.
