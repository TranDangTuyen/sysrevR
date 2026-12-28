#' Run the whole pipeline from a sysrev.yml file
#'
#' search -> (when every query of every source is downloaded) merge -> screen -> bibliometric description
#' (if 'bibliometrix' is installed) -> PRISMA -> figures (if 'ggplot2' is installed) -> LaTeX -> citation
#' audit and coverage of the manuscripts listed in `manuscripts:` -> PRISMA 2020 checklist -> short report.
#' If a source is still downloading (quota), the progress table is printed and the run stops cleanly;
#' run it again later, or pass `sources =` to preview the sources already complete.
#' @param path Path to sysrev.yml.
#' @param sources Optional override of the sources (e.g. `c("openalex", "scopus")`).
#' @param search Download (or continue downloading) first? `FALSE` uses the cache only.
#' @param refresh Passed to [sr_search()].
#' @param draw Draw the PRISMA diagram?
#' @param steps Optional steps after the merge: any of `"biblio"`, `"figures"`, `"latex"`, `"audit"`,
#'   `"coverage"` (both need a `manuscripts:` section), `"cocitation"`, `"checklist"` and `"report"` (the
#'   standard bibliometrix report of [sr_biblio_report()] for the corpus and the kept records; not run by
#'   default because it is slow on large corpora).
#' @param check_doi Look up the manuscripts' DOIs in OpenAlex during the audit?
#' @return A list with `cfg`, `progress`, `merge`, `screening`, `biblio`, `prisma`, `figures`, `latex`,
#'   `audit`, `coverage`, `cocitation`, `checklist` and `report` (invisible).
#' @examples
#' \dontrun{
#' sr_init("my_review")                       # template
#' sr_set_key("scopus"); sr_set_key("wos")    # once per computer
#' sr_run("my_review/sysrev.yml")
#' }
#' @export
sr_run <- function(path = "sysrev.yml", sources = NULL, search = TRUE, refresh = FALSE, draw = TRUE,
                   steps = c("biblio", "figures", "latex", "audit", "coverage", "cocitation", "checklist"), check_doi = search) {
  cfg <- sr_config(path, sources = sources)
  message(paste(utils::capture.output(print(cfg)), collapse = "\n"))
  pr <- if (search) sr_search(cfg, refresh = refresh) else sr_progress(cfg, cfg$sources)
  p <- pr[pr$source %in% cfg$sources, ]
  if (!all(p$done)) {
    say("\nNot every query is downloaded yet; merge postponed. Progress:")
    message(paste(utils::capture.output(print(stats::aggregate(cbind(done = p$done, queries = 1, records = p$retrieved) ~ source,
                                                                 data = p, FUN = sum), row.names = FALSE)), collapse = "\n"))
    say("Run sr_run() again when the quota resets, or preview complete sources with sr_run(path, sources = c(...)).")
    return(invisible(list(cfg = cfg, progress = pr)))
  }
  m <- sr_merge(cfg)
  s <- if (length(cfg$intersections)) sr_screen(m, cfg) else NULL
  b <- NULL
  if ("biblio" %in% steps) {
    if (requireNamespace("bibliometrix", quietly = TRUE)) b <- tryCatch(sr_biblio(m, cfg, screening = s), error = function(e) {
      say("Bibliometric description skipped: %s", conditionMessage(e)); NULL })
    else say("Package 'bibliometrix' not installed: bibliometric description skipped.")
  }
  pc <- sr_prisma(m, cfg, screening = s, analysed = if (!is.null(b)) nrow(b$M) else NULL, draw = draw)
  fg <- NULL
  if ("figures" %in% steps && !is.null(b)) {
    if (requireNamespace("ggplot2", quietly = TRUE)) fg <- sr_figures(cfg, m, b, screening = s)
    else say("Package 'ggplot2' not installed: figures skipped.")
  }
  rp <- if ("report" %in% steps && !is.null(b)) tryCatch(sr_biblio_report(cfg, b, screening = s),
                                                         error = function(e) { say("Bibliometrix report skipped: %s", conditionMessage(e)); NULL }) else NULL
  lx <- if ("latex" %in% steps) sr_latex(cfg, m, pc, b) else NULL
  au <- cv <- NULL
  if (length(cfg$manuscripts)) {
    if ("audit" %in% steps || "coverage" %in% steps)
      au <- tryCatch(sr_audit(cfg, check_doi = check_doi), error = function(e) { say("Citation audit skipped: %s", conditionMessage(e)); NULL })
    if ("coverage" %in% steps && length(au))
      cv <- tryCatch(lapply(au, function(a) sr_coverage(cfg, a, m, screening = s)),
                     error = function(e) { say("Coverage skipped: %s", conditionMessage(e)); NULL })
  }
  cc <- if ("cocitation" %in% steps) tryCatch(sr_cocitation(cfg, m, audit = if (length(au)) au[[1]] else NULL, lookup = check_doi),
                                              error = function(e) { say("Co-citation clusters skipped: %s", conditionMessage(e)); NULL }) else NULL
  ck <- if ("checklist" %in% steps) tryCatch(sr_checklist(cfg, pc, m), error = function(e) {
    say("Checklist skipped: %s", conditionMessage(e)); NULL }) else NULL
  f <- sr_report(cfg, m, pc)
  say("Done. Results in %s (report: %s).", cfg$output_dir, basename(f))
  invisible(list(cfg = cfg, progress = pr, merge = m, screening = s, biblio = b, prisma = pc, figures = fg, latex = lx,
                 audit = au, coverage = cv, cocitation = cc, checklist = ck, report = rp))
}

#' Write a short Markdown report of the run
#' @param cfg An `sr_config`.
#' @param m An `sr_merge`.
#' @param counts Output of [sr_prisma()].
#' @return Path to `REPORT.md` (invisible).
#' @examples
#' \dontrun{
#' cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg)
#' sr_report(cfg, m, sr_prisma(m, cfg, draw = FALSE))
#' }
#' @export
sr_report <- function(cfg, m, counts) {
  K <- stats::setNames(counts$n, counts$key); k <- function(x) if (x %in% names(K)) fmt_int(K[[x]]) else "-"
  q <- m$meta$queries
  dbs <- src_order(names(m$meta$sources))
  L <- c(sprintf("# %s - sysrevR %s", cfg$project, m$meta$sysrevR), "",
         sprintf("Sources: %s. Publication years from %s. Merged on %s.", paste(unlist(m$meta$sources), collapse = ", "),
                 substr(cfg$from_date, 1, 4), m$meta$merged_on), "",
         "## Search strings as sent (PRISMA 2020 item 7)", "",
         "| Source | Query | Date | Records |", "|---|---|---|---:|",
         sprintf("| %s | `%s` | %s | %s |", src_short(q$db), gsub("|", "\\|", q$sent, fixed = TRUE), q$date, fmt_int(q$retrieved)), "",
         "## Flow (PRISMA 2020)", "",
         sprintf("- Block searches: %s records (%s)", k("hits_blocks"),
                 paste(sprintf("%s %s", src_short(dbs), vapply(dbs, function(s) k(paste0("hits_b_", s)), "")), collapse = ", ")),
         sprintf("- Duplicates removed: %s (%s within, %s across databases)", k("dup_total"), k("dup_within"), k("dup_across")),
         sprintf("- Unique records: %s; without an OpenAlex record: %s; corpus: %s", k("union"), k("not_retrieved"), k("corpus")),
         sprintf("- Linked to OpenAlex by rule a (already in OpenAlex) %s, b (DOI) %s, c (title) %s",
                 k("match_a_openalex"), k("match_b_doi"), k("match_c_title")))
  if ("hits_x" %in% names(K))
    L <- c(L, sprintf("- Intersection searches: %s hits -> %s unique -> %s excluded -> %s included; %s hand decisions; %s records outside OpenAlex decided by the rule only (authors to check)",
                      k("hits_x"), k("screened_x"), k("excluded_x"), k("included_x"), k("hand_decisions"), k("rule_only_outside_openalex")),
           if (k("rule_only_outside_openalex") != "0") "- Worksheet for the authors' reading: sr_screen_sheet(), then sr_screen_apply() (PRISMA 2020 item 8)" else NULL)
  L <- c(L, "", "## Coverage of the corpus by source combination", "", "| Sources | Records |", "|---|---:|",
         sprintf("| %s | %s |", m$coverage$sources, fmt_int(m$coverage$n)), "",
         "Raw records from Web of Science and Scopus stay in the local cache and are not redistributed (provider terms).")
  f <- file.path(cfg$output_dir, "REPORT.md")
  writeLines(L, f, useBytes = TRUE)
  invisible(f)
}
