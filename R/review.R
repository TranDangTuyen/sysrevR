# Authors' reading of the title screening (PRISMA 2020 item 8).
# sr_screen() decides every intersection record with the declared rule plus the overrides file. Some
# decisions still need a person: records found only outside OpenAlex and decided by the rule alone, or
# titles that match both the inclusion and the exclusion pattern. The workflow below
#   1. sr_screen_sheet()     writes a worksheet with one decision column per reviewer;
#   2. the reviewers fill it in (spreadsheet; 1 = keep, 0 = exclude, a note if useful);
#   3. sr_screen_agreement() reports the agreement between two reviewers (Cohen's kappa);
#   4. sr_screen_apply()     turns the agreed decisions into rows of the overrides file;
#   5. sr_run(search = FALSE) recomputes the screening, PRISMA counts, figures and LaTeX macros.
# The worksheet is never overwritten: decisions already typed are kept when it is written again.

# Accepted spellings of a decision (English, Vietnamese without diacritics, 1/0).
parse_decision <- function(x) {
  x <- tolower(trimws(as.character(x)))
  x[is.na(x)] <- ""
  out <- rep(NA_integer_, length(x))
  out[x %in% c("1", "yes", "y", "keep", "include", "included", "in", "co", "giu")] <- 1L
  out[x %in% c("0", "no", "n", "exclude", "excluded", "out", "khong", "loai")] <- 0L
  out
}

# CSV with a byte-order mark so that spreadsheet programs open UTF-8 titles correctly.
write_csv_bom <- function(x, file) {
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp))
  utils::write.csv(x, tmp, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  con <- file(file, open = "wb")
  on.exit(close(con), add = TRUE)
  writeBin(as.raw(c(0xef, 0xbb, 0xbf)), con)
  writeBin(readBin(tmp, "raw", file.size(tmp)), con)
}
read_csv_any <- function(file) {
  x <- utils::read.csv(file, fileEncoding = "UTF-8-BOM", colClasses = "character", na.strings = character(0),
                       check.names = FALSE, stringsAsFactors = FALSE)
  x[is.na(x)] <- ""
  x
}

review_file <- function(cfg) file.path(sr_dirs(cfg)$prisma, "review_sheet.csv")
rev_cols <- function(reviewers) as.vector(rbind(paste0("decision_", reviewers), paste0("note_", reviewers)))

#' Worksheet for the authors' reading of screening decisions
#'
#' Writes (or updates) `review_sheet.csv` in `<output_dir>/prisma/`: one row per record to be read,
#' the decision of the rule, an optional suggestion, and one decision and one note column per
#' reviewer. Decisions already typed in an existing worksheet are kept.
#' @param s Output of [sr_screen()].
#' @param cfg The `sr_config`.
#' @param which Records to include: `"rule_only"` (found only outside OpenAlex and decided by the rule
#'   alone, plus titles matching both patterns), `"rule"` (every record decided by the rule) or `"all"`.
#' @param reviewers Reviewer codes, one decision column each (e.g. `c("R1", "R2")`).
#' @param suggestions Optional data frame with columns `id`, `suggestion` (1/0) and `reason`, e.g. a
#'   proposal prepared by an assistant; it is shown, never applied.
#' @param file Path of the worksheet (default `<output_dir>/prisma/review_sheet.csv`).
#' @param ids Optional record IDs to put in the worksheet instead of `which` (e.g. the new intersection
#'   records of an update, `u$new_intersection$id` from [sr_update()]).
#' @return The worksheet as a data frame (invisible); its path is in `attr(, "file")`.
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' s <- sr_screen(sr_merge(cfg), cfg)
#' w <- sr_screen_sheet(s, cfg)
#' w[, c("title", "rule_decision", "decision_R1", "decision_R2")]
#' @export
sr_screen_sheet <- function(s, cfg, which = c("rule_only", "rule", "all"), reviewers = c("R1", "R2"),
                            suggestions = NULL, file = NULL, ids = NULL) {
  which <- match.arg(which)
  if (is.null(s) || is.null(s$sheet)) sr_abort("No screening to review (no intersection searches?).")
  if (!length(reviewers) || any(!valid_name(reviewers))) sr_abort("Reviewer codes must start with a letter (e.g. R1, R2).")
  file <- file %||% review_file(cfg)
  u <- s$sheet
  r <- screen_rule(u$title, cfg$screening$include, cfg$screening$exclude)
  u$conflict <- as.integer(r$inc & r$exc)
  keep <- switch(which,
                 rule_only = u$rule_only_outside_openalex == 1 | (u$conflict == 1 & u$decided_by == "rule"),
                 rule = u$decided_by == "rule",
                 all = rep(TRUE, nrow(u)))
  if (!is.null(ids)) keep <- W_of(u$id) %in% W_of(ids)
  u <- u[keep, , drop = FALSE]
  w <- data.frame(id = u$id, queries = u$queries, year = u$year, type = u$type, source = u$source, dbs = u$dbs,
                  title = u$title, doi = u$doi, rule_decision = u$decision, reason = u$reason,
                  decided_by = u$decided_by, conflict = u$conflict, suggestion = rep("", nrow(u)),
                  suggestion_note = rep("", nrow(u)), stringsAsFactors = FALSE)
  if (!is.null(suggestions)) {
    if (!all(c("id", "suggestion") %in% names(suggestions))) sr_abort("`suggestions` needs columns id and suggestion.")
    i <- match(W_of(w$id), W_of(suggestions$id))
    w$suggestion[!is.na(i)] <- as.character(suggestions$suggestion[i[!is.na(i)]])
    if ("reason" %in% names(suggestions)) w$suggestion_note[!is.na(i)] <- as.character(suggestions$reason[i[!is.na(i)]])
  }
  for (cn in c(rev_cols(reviewers), "final", "final_note")) w[[cn]] <- rep("", nrow(w))
  w$in_current_list <- rep("1", nrow(w))
  w[] <- lapply(w, function(v) { v <- as.character(v); v[is.na(v)] <- ""; v })

  if (file.exists(file)) {                       # keep what the reviewers typed
    old <- read_csv_any(file)
    typed <- intersect(c(rev_cols(reviewers), "final", "final_note", "suggestion", "suggestion_note"), names(old))
    i <- match(w$id, old$id)
    for (cn in typed) {
      v <- old[[cn]][i]; ok <- !is.na(i) & nzchar(ifelse(is.na(v), "", v))
      w[[cn]][ok] <- v[ok]
    }
    gone <- old[!old$id %in% w$id, , drop = FALSE]
    if (nrow(gone)) {
      gone$in_current_list <- "0"
      for (cn in setdiff(names(w), names(gone))) gone[[cn]] <- ""
      w <- rbind(w, gone[, names(w), drop = FALSE])
    }
    n_kept <- sum(vapply(typed[grepl("^(decision_|final$)", typed)], function(cn) sum(nzchar(w[[cn]])), 0L))
    say("Worksheet updated; %d decisions already typed were kept.", as.integer(n_kept))
  }
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  write_csv_bom(w, file)
  say("Worksheet for the authors: %s (%d records). Fill decision_%s ... with 1 (keep) or 0 (exclude).",
      file, nrow(w), reviewers[1])
  attr(w, "file") <- file
  invisible(w)
}

#' Agreement between two reviewers
#'
#' Cohen's kappa for the records both reviewers decided in the worksheet.
#' @param sheet The worksheet: a data frame or the path of `review_sheet.csv`.
#' @param reviewers The two reviewer codes to compare.
#' @return A list with `n` (records decided by both), `agree`, `percent`, `kappa`, `table` and
#'   `disagreements` (data frame), of class `sr_agreement`.
#' @examples
#' w <- data.frame(id = 1:6, title = letters[1:6], decision_R1 = c(1, 1, 0, 0, 1, 0),
#'                 decision_R2 = c(1, 0, 0, 0, 1, 0))
#' sr_screen_agreement(w)
#' @export
sr_screen_agreement <- function(sheet, reviewers = c("R1", "R2")) {
  if (is.character(sheet)) sheet <- read_csv_any(sheet)
  if (length(reviewers) != 2) sr_abort("Give exactly two reviewer codes.")
  cn <- paste0("decision_", reviewers)
  if (!all(cn %in% names(sheet))) sr_abort("The worksheet has no column %s.", paste(setdiff(cn, names(sheet)), collapse = ", "))
  a <- parse_decision(sheet[[cn[1]]]); b <- parse_decision(sheet[[cn[2]]])
  both <- !is.na(a) & !is.na(b)
  n <- sum(both)
  tab <- table(factor(a[both], levels = 1:0), factor(b[both], levels = 1:0), dnn = reviewers)
  po <- if (n) mean(a[both] == b[both]) else NA_real_
  p1 <- if (n) mean(a[both]) else NA_real_; p2 <- if (n) mean(b[both]) else NA_real_
  pe <- p1 * p2 + (1 - p1) * (1 - p2)
  kappa <- if (n && !is.na(pe) && pe < 1) (po - pe) / (1 - pe) else NA_real_
  keep <- intersect(c("id", "queries", "title"), names(sheet))
  dis <- sheet[both & a != b, keep, drop = FALSE]
  if (nrow(dis)) { dis[[cn[1]]] <- a[both & a != b]; dis[[cn[2]]] <- b[both & a != b] }
  structure(list(reviewers = reviewers, n = n, agree = if (n) sum(a[both] == b[both]) else 0L,
                 percent = 100 * po, kappa = kappa, table = tab, disagreements = dis,
                 only_one = sum(xor(!is.na(a), !is.na(b)))), class = "sr_agreement")
}

#' @export
print.sr_agreement <- function(x, ...) {
  cat(sprintf(tr("Agreement %s vs %s: %d records decided by both, %d agree (%.1f%%), Cohen's kappa = %s\n"),
              x$reviewers[1], x$reviewers[2], as.integer(x$n), as.integer(x$agree), x$percent,
              if (is.na(x$kappa)) "NA" else formatC(x$kappa, format = "f", digits = 2)))
  if (x$only_one) cat(sprintf(tr("  %d records decided by one reviewer only\n"), as.integer(x$only_one)))
  if (nrow(x$disagreements)) cat(sprintf(tr("  %d disagreements: fill `final` in the worksheet\n"), nrow(x$disagreements)))
  invisible(x)
}

#' Apply the authors' screening decisions
#'
#' Reads the worksheet and writes the agreed decisions to the overrides file of `sysrev.yml`
#' (one row per record and intersection search). A record is applied when `final` is filled, when
#' every reviewer who filled the record agrees, or (with `require_all = FALSE`) when only one
#' reviewer filled it. Disagreements without `final` are listed and not applied. The previous
#' overrides file is copied to `*.bak-<time>` first. Run [sr_run()] with `search = FALSE`
#' afterwards to update the counts.
#' @param cfg The `sr_config`.
#' @param file The worksheet (default `<output_dir>/prisma/review_sheet.csv`).
#' @param reviewers Reviewer codes used in the worksheet.
#' @param require_all Require a decision from every reviewer (or `final`) before applying?
#' @param dry_run Report what would be written without changing the overrides file?
#' @return A list (invisible): `applied` (rows written), `unresolved` (disagreements), `pending`
#'   (no decision yet), `agreement` (if two reviewers) and `overrides` (path).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' s <- sr_screen(sr_merge(cfg), cfg)
#' w <- sr_screen_sheet(s, cfg)
#' w$decision_R1 <- w$decision_R2 <- "1"
#' write.csv(w, attr(w, "file"), row.names = FALSE)
#' r <- sr_screen_apply(cfg, dry_run = TRUE)
#' nrow(r$applied)
#' @export
sr_screen_apply <- function(cfg, file = NULL, reviewers = c("R1", "R2"), require_all = TRUE, dry_run = FALSE) {
  file <- file %||% review_file(cfg)
  if (!file.exists(file)) sr_abort("Worksheet not found: %s (write it with sr_screen_sheet()).", file)
  w <- read_csv_any(file)
  if (!nrow(w)) sr_abort("The worksheet %s is empty.", file)
  reviewers <- reviewers[paste0("decision_", reviewers) %in% names(w)]
  if (!length(reviewers)) sr_abort("The worksheet has no decision_<reviewer> column.")
  D <- vapply(reviewers, function(r) parse_decision(w[[paste0("decision_", r)]]), integer(nrow(w)))
  if (!is.matrix(D)) D <- matrix(D, ncol = length(reviewers))
  fin <- parse_decision(w$final %||% rep("", nrow(w)))
  n_dec <- rowSums(!is.na(D))
  same <- apply(D, 1, function(v) { v <- v[!is.na(v)]; length(v) > 0 && all(v == v[1]) })
  first <- apply(D, 1, function(v) { v <- v[!is.na(v)]; if (length(v)) v[1] else NA_integer_ })
  enough <- if (require_all) n_dec == length(reviewers) else n_dec >= 1
  dec <- ifelse(!is.na(fin), fin, ifelse(enough & same, first, NA_integer_))
  who <- ifelse(!is.na(fin), "final", ifelse(n_dec == length(reviewers), paste(reviewers, collapse = "+"),
                                             vapply(seq_len(nrow(w)), function(i) paste(reviewers[!is.na(D[i, ])], collapse = "+"), "")))
  unresolved <- w[is.na(fin) & n_dec >= 2 & !same, , drop = FALSE]
  pending <- w[is.na(dec) & !(is.na(fin) & n_dec >= 2 & !same), , drop = FALSE]
  ok <- which(!is.na(dec))
  note_of <- function(i) {
    nn <- c(if ("final_note" %in% names(w)) w$final_note[i],
            vapply(reviewers, function(r) { cn <- paste0("note_", r); if (cn %in% names(w)) w[[cn]][i] else "" }, ""))
    nn <- nn[nzchar(nn)]
    paste0("authors (", who[i], ")", if (length(nn)) paste0(": ", paste(unique(nn), collapse = " | ")) else "")
  }
  rows <- do.call(rbind, lapply(ok, function(i) {
    qs <- strsplit(w$queries[i], ";", fixed = TRUE)[[1]]
    data.frame(id = W_of(w$id[i]), query = qs, decision = dec[i], note = note_of(i), stringsAsFactors = FALSE)
  }))
  if (is.null(rows)) rows <- data.frame(id = character(0), query = character(0), decision = integer(0), note = character(0))
  ovf <- cfg$screening$overrides
  old <- if (file.exists(ovf)) read_csv_any(ovf) else data.frame(id = character(0), query = character(0), decision = character(0), note = character(0))
  dcol <- if (!"decision" %in% names(old) && "finance" %in% names(old)) "finance" else "decision"   # paper8 layout
  if (nrow(old)) old <- old[!paste(W_of(old$id), old$query) %in% paste(rows$id, rows$query), , drop = FALSE]
  new <- data.frame(id = rows$id, query = rows$query, stringsAsFactors = FALSE)
  new[[dcol]] <- as.character(rows$decision); new$note <- rows$note
  for (cn in setdiff(names(old), names(new))) new[[cn]] <- ""
  for (cn in setdiff(names(new), names(old))) old[[cn]] <- if (nrow(old)) "" else character(0)
  out <- rbind(old[, names(new), drop = FALSE], new)
  ag <- if (length(reviewers) == 2) sr_screen_agreement(w, reviewers) else NULL
  if (!dry_run) {
    if (file.exists(ovf)) file.copy(ovf, paste0(ovf, ".bak-", format(Sys.time(), "%Y%m%d-%H%M%S")))
    utils::write.csv(out, ovf, row.names = FALSE, fileEncoding = "UTF-8")
    if (!is.null(ag)) jsonlite::write_json(list(reviewers = ag$reviewers, n = ag$n, agree = ag$agree, percent = ag$percent,
                                                kappa = ag$kappa, only_one = ag$only_one, unresolved = nrow(unresolved),
                                                applied_records = length(ok), date = format(Sys.Date())),
                                           file.path(dirname(file), "review_agreement.json"), auto_unbox = TRUE, pretty = TRUE)
  }
  say("Authors' decisions: %d records applied (%d rows), %d disagreements to resolve, %d without a decision.",
      length(ok), nrow(rows), nrow(unresolved), nrow(pending))
  if (!dry_run) say("Overrides written to %s. Update the counts with sr_run(path, search = FALSE).", ovf)
  invisible(list(applied = rows, unresolved = unresolved, pending = pending, agreement = ag, overrides = ovf))
}
