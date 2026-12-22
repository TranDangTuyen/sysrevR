# Periodic update of the searches (living review). The same search design is run again; the previous
# downloads are archived in <cache_dir>/rounds/<date>/ so the earlier round stays reproducible; the new
# merge is compared with the previous one. Records are identified across rounds by OpenAlex ID, else
# DOI, else normalised title and year. The update can span several days when a quota stops a source:
# sr_update() resumes until every query is downloaded again, then writes the comparison.

update_paths <- function(cfg) list(pending = file.path(cfg$cache_dir, "update_pending.rds"),
                                   rounds = file.path(cfg$cache_dir, "rounds"),
                                   out = file.path(cfg$output_dir, "updates"),
                                   log = file.path(cfg$output_dir, "updates", "updates_log.csv"))

record_ident <- function(W, doi, title, year)
  ifelse(!is.na(W), W, ifelse(!is.na(doi), paste0("doi:", doi), paste0("ti:", title_key(title), "|", year)))

update_snapshot <- function(cfg, m, s) {
  G <- m$records
  rec <- data.frame(ident = record_ident(G$W, G$doi, G$title, G$year), W = G$W, title = G$title, year = G$year,
                    source = G$source, blocks = G$blocks, dbs = G$dbs, stringsAsFactors = FALSE)
  x <- if (!is.null(s)) s$sheet[, c("id", "queries", "title", "year", "dbs", "decision", "decided_by")] else NULL
  K <- stats::setNames(m$flow$n, m$flow$key)
  list(date = m$meta$retrieved, by = m$meta$retrieved_by, records = rec, x = x,
       counts = K[intersect(c("hits_blocks", "union", "retrieved", "not_retrieved", "hits_x", "unique_x"), names(K))])
}

# Begin an update: baseline of the current merge, archive the downloads, clear the query states.
update_begin <- function(cfg) {
  P <- update_paths(cfg)
  if (file.exists(P$pending)) return(readRDS(P$pending))
  m0 <- sr_merge(cfg, write = FALSE)
  s0 <- if (length(cfg$intersections) && !is.null(m0$intersections)) sr_screen(m0, cfg, write = FALSE) else NULL
  base <- update_snapshot(cfg, m0, s0)
  rnd <- gsub("[^0-9-]", "", base$date)
  dest <- file.path(P$rounds, rnd)
  for (s in cfg$sources) {
    f <- vapply(cfg$searches$qid, function(q) state_file(cfg, s, q), "")
    f <- f[file.exists(f)]
    if (!length(f)) next
    dir.create(file.path(dest, s), recursive = TRUE, showWarnings = FALSE)
    file.copy(f, file.path(dest, s), overwrite = TRUE)
    unlink(f)
  }
  pend <- list(started = format(Sys.Date()), round = rnd, baseline = base, to_date = cfg$to_date)
  saveRDS(pend, P$pending)
  say("Update started: previous round (%s) archived in %s.", rnd, dest)
  pend
}

# Finish an update: new merge, comparison with the baseline, files and log.
update_finish <- function(cfg, draw = FALSE) {
  P <- update_paths(cfg)
  if (!file.exists(P$pending)) sr_abort("No update in progress (start one with sr_update()).")
  pend <- readRDS(P$pending)
  m1 <- sr_merge(cfg)
  s1 <- if (length(cfg$intersections) && !is.null(m1$intersections)) sr_screen(m1, cfg) else NULL
  new <- update_snapshot(cfg, m1, s1); old <- pend$baseline
  added <- new$records[!new$records$ident %in% old$records$ident, , drop = FALSE]
  dropped <- old$records[!old$records$ident %in% new$records$ident, , drop = FALSE]
  new_x <- if (!is.null(new$x)) new$x[!W_of(new$x$id) %in% W_of(old$x$id %||% character(0)), , drop = FALSE] else NULL
  label <- gsub("[^0-9-]", "", new$date)
  od <- file.path(P$out, label)
  dir.create(od, showWarnings = FALSE, recursive = TRUE)
  write_csv_utf8(added, file.path(od, "new_records.csv"))
  write_csv_utf8(dropped, file.path(od, "records_no_longer_returned.csv"))
  if (!is.null(new_x)) write_csv_utf8(new_x, file.path(od, "new_intersection_records.csv"))
  cnt <- function(K, k) if (k %in% names(K)) as.numeric(K[[k]]) else NA_real_
  row <- data.frame(previous = old$date, updated = new$date, sources = paste(cfg$sources, collapse = "+"),
                    hits_previous = cnt(old$counts, "hits_blocks"), hits_updated = cnt(new$counts, "hits_blocks"),
                    unique_previous = cnt(old$counts, "union"), unique_updated = cnt(new$counts, "union"),
                    corpus_previous = cnt(old$counts, "retrieved"), corpus_updated = cnt(new$counts, "retrieved"),
                    new_records = nrow(added), no_longer_returned = nrow(dropped),
                    new_intersection = if (is.null(new_x)) NA_integer_ else nrow(new_x),
                    new_intersection_included = if (is.null(new_x)) NA_integer_ else sum(new_x$decision == 1),
                    stringsAsFactors = FALSE)
  lg <- if (file.exists(P$log)) rbind(utils::read.csv(P$log, stringsAsFactors = FALSE), row) else row
  write_csv_utf8(lg, P$log)
  unlink(P$pending)
  sr_prisma(m1, cfg, s1, draw = draw)
  say("Update %s -> %s: %d new records, %d no longer returned%s. Details in %s.", old$date, new$date, nrow(added), nrow(dropped),
      if (is.null(new_x)) "" else sprintf(tr("; %d new intersection records (read them with sr_screen_sheet(..., ids = ))"), nrow(new_x)), od)
  structure(list(summary = row, new_records = added, no_longer_returned = dropped, new_intersection = new_x,
                 merge = m1, screening = s1, dir = od), class = "sr_update")
}

#' Update the searches (living review)
#'
#' Runs the same search design again. The first call archives the current downloads in
#' `<cache_dir>/rounds/<date>/`, records the current merge as the baseline and starts the new
#' downloads; when a quota stops a source, call it again later to continue. When every query is
#' downloaded again, the new merge is compared with the baseline: new records, records no longer
#' returned, and new intersection records (to be screened); the update is logged in
#' `<output_dir>/updates/updates_log.csv`, which [sr_checklist()] reports under PRISMA item 24c.
#' @param cfg The `sr_config`.
#' @param to_date End of the publication window of the new round (`"today"` or `YYYY-MM-DD`). Needed when
#'   `to_date` is fixed in sysrev.yml; by default the date of the new searches.
#' @param search Run (or continue) the downloads? `FALSE` only finishes an update whose downloads are complete.
#' @param draw Draw the updated PRISMA diagram?
#' @return An object of class `sr_update` (invisible), or the download progress while the update is pending.
#' @examples
#' \dontrun{
#' cfg <- sr_config("sysrev.yml")
#' u <- sr_update(cfg)          # run again until it reports the comparison
#' u$new_records
#' }
#' @export
sr_update <- function(cfg, to_date = NULL, search = TRUE, draw = TRUE) {
  stopifnot(inherits(cfg, "sr_config"))
  P <- update_paths(cfg)
  if (file.exists(P$pending)) {                    # resume with the window of the update in progress
    cfg$to_date <- readRDS(P$pending)$to_date
  } else if (!is.null(to_date)) cfg$to_date <- as_date_chr(to_date, "to_date")
  else if (!is.null(cfg$to_date))
    sr_abort("to_date is fixed in sysrev.yml (%s): remove it, or call sr_update(cfg, to_date = \"today\").", cfg$to_date)
  update_begin(cfg)
  pr <- if (search) sr_search(cfg) else sr_progress(cfg, cfg$sources)
  pr <- pr[pr$source %in% cfg$sources, , drop = FALSE]
  if (!all(pr$done)) {
    say("Update pending: %d of %d queries downloaded. Run sr_update() again when the quota resets.", sum(pr$done), nrow(pr))
    return(invisible(pr))
  }
  invisible(update_finish(cfg, draw = draw))
}

#' @export
print.sr_update <- function(x, ...) {
  s <- x$summary
  cat(sprintf(tr("Search update %s -> %s: %d new records, %d no longer returned; corpus %s -> %s\n"),
              s$previous, s$updated, as.integer(s$new_records), as.integer(s$no_longer_returned),
              fmt_int(s$corpus_previous), fmt_int(s$corpus_updated)))
  invisible(x)
}
