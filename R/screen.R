# Title screening of the intersection hits (PRISMA 2020 item 8). A declared rule decides first:
# include when the title matches `screening$include` and not `screening$exclude` (case-insensitive,
# Perl regular expressions). Hand decisions in the overrides file (id, query, decision 1/0, note) replace
# the rule for the listed (record, query) pairs. Records found only outside OpenAlex and decided by the
# rule alone are flagged for the authors to read.

screen_rule <- function(title, include, exclude) {
  t <- ifelse(is.na(title), "", title)
  inc <- if (is.null(include)) rep(TRUE, length(t)) else grepl(include, t, ignore.case = TRUE, perl = TRUE)
  exc <- if (is.null(exclude)) rep(FALSE, length(t)) else grepl(exclude, t, ignore.case = TRUE, perl = TRUE)
  list(inc = inc, exc = exc, decision = as.integer(inc & !exc))
}

read_overrides <- function(f) {
  if (is.null(f) || !file.exists(f)) return(NULL)
  ov <- utils::read.csv(f, stringsAsFactors = FALSE, colClasses = "character")
  if (!nrow(ov)) return(NULL)
  if (!"decision" %in% names(ov) && "finance" %in% names(ov)) ov$decision <- ov$finance   # paper8 layout
  need <- c("id", "query", "decision")
  if (!all(need %in% names(ov)))
    sr_abort("%s needs columns id, query, decision.", basename(f))
  ov$id <- W_of(ov$id); ov$decision <- as.integer(ov$decision)
  ov
}

#' Screen the intersection hits by title
#'
#' @param m An `sr_merge` object.
#' @param cfg The `sr_config` used for the merge.
#' @param write Write `screening_sheet.csv` to `<output_dir>/prisma/`?
#' @return A list: `hits` (one row per record and query, with the decision) and `sheet` (one row per
#'   record, with two empty columns for the authors' check).
#' @examples
#' \dontrun{
#' cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg)
#' s <- sr_screen(m, cfg)
#' table(s$sheet$decision, s$sheet$decided_by)
#' }
#' @export
sr_screen <- function(m, cfg, write = TRUE) {
  stopifnot(inherits(m, "sr_merge"))
  X <- m$intersections
  if (is.null(X) || !nrow(X)) return(NULL)
  sc <- cfg$screening
  r <- screen_rule(X$title, sc$include, sc$exclude)
  X$rule <- r$decision; X$decision <- r$decision; X$decided_by <- "rule"
  ov <- read_overrides(sc$overrides)
  if (!is.null(ov)) {
    hit <- match(paste(W_of(X$id), X$query), paste(ov$id, ov$query))
    X$decision[!is.na(hit)] <- ov$decision[hit[!is.na(hit)]]
    X$decided_by[!is.na(hit)] <- "hand"
  }
  u <- X[!duplicated(X$id), c("id", "year", "type", "source", "title", "doi", "dbs")]
  by_id <- split(seq_len(nrow(X)), X$id)
  u$queries <- vapply(u$id, function(i) paste(X$query[by_id[[i]]], collapse = ";"), "")
  ru <- screen_rule(u$title, sc$include, sc$exclude)
  u$rule <- ru$decision
  u$decision <- vapply(u$id, function(i) max(X$decision[by_id[[i]]]), 0L)
  u$decided_by <- vapply(u$id, function(i) if (any(X$decided_by[by_id[[i]]] == "hand")) "hand" else "rule", "")
  u$reason <- ifelse(u$decision == 1, "included", ifelse(ru$exc, sc$exclude_label, sc$include_label))
  u$in_corpus <- as.integer(W_of(u$id) %in% m$corpus$W)
  u$rule_only_outside_openalex <- as.integer(!grepl("openalex", u$dbs) & u$decided_by == "rule")
  u <- u[order(u$decision, u$reason, u$queries, -u$year), , drop = FALSE]
  u$author_check <- ""; u$author_note <- ""
  rownames(u) <- NULL
  if (write) {
    d <- sr_dirs(cfg)
    write_csv_utf8(X, file.path(d$prisma, "intersection_screened.csv"))
    write_csv_utf8(u, file.path(d$prisma, "screening_sheet.csv"))
  }
  list(hits = X, sheet = u)
}
