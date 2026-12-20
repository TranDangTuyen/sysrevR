#' Run the whole pipeline from a sysrev.yml file
#'
#' search -> (when every query of every source is downloaded) merge -> screen -> bibliometric description
#' (if 'bibliometrix' is installed) -> PRISMA -> figures (if 'ggplot2' is installed) -> LaTeX -> short report.
#' If a source is still downloading (quota), the progress table is printed and the run stops cleanly;
#' run it again later, or pass `sources =` to preview the sources already complete.
#' @param path Path to sysrev.yml.
#' @param sources Optional override of the sources (e.g. `c("openalex", "scopus")`).
#' @param search Download (or continue downloading) first? `FALSE` uses the cache only.
#' @param refresh Passed to [sr_search()].
#' @param draw Draw the PRISMA diagram?
#' @param steps Optional steps after the merge: any of `"biblio"`, `"figures"`, `"latex"`.
#' @return A list with `cfg`, `progress`, `merge`, `screening`, `biblio`, `prisma`, `figures`, `latex` (invisible).
#' @examples
#' \dontrun{
#' sr_init("my_review")                       # template
#' sr_set_key("scopus"); sr_set_key("wos")    # once per computer
#' sr_run("my_review/sysrev.yml")
#' }
#' @export
sr_run <- function(path = "sysrev.yml", sources = NULL, search = TRUE, refresh = FALSE, draw = TRUE,
                   steps = c("biblio", "figures", "latex")) {
  cfg <- sr_config(path, sources = sources)
  print(cfg)
  pr <- if (search) sr_search(cfg, refresh = refresh) else sr_progress(cfg, cfg$sources)
  p <- pr[pr$source %in% cfg$sources, ]
  if (!all(p$done)) {
    say("\nNot every query is downloaded yet; merge postponed. Progress:", "\nChưa tải đủ mọi chuỗi; chưa gộp. Tiến độ:")
    print(stats::aggregate(cbind(done = p$done, queries = 1, records = p$retrieved) ~ source, data = p, FUN = sum), row.names = FALSE)
    say("Run sr_run() again when the quota resets, or preview complete sources with sr_run(path, sources = c(...)).",
        "Chạy lại sr_run() khi hạn mức được đặt lại, hoặc xem trước các nguồn đã đủ bằng sr_run(path, sources = c(...)).")
    return(invisible(list(cfg = cfg, progress = pr)))
  }
  m <- sr_merge(cfg)
  s <- if (length(cfg$intersections)) sr_screen(m, cfg) else NULL
  b <- NULL
  if ("biblio" %in% steps) {
    if (requireNamespace("bibliometrix", quietly = TRUE)) b <- tryCatch(sr_biblio(m, cfg, screening = s), error = function(e) {
      say("Bibliometric description skipped: %s", "Bỏ qua mô tả trắc lượng: %s", conditionMessage(e)); NULL })
    else say("Package 'bibliometrix' not installed: bibliometric description skipped.", "Chưa cài 'bibliometrix': bỏ qua mô tả trắc lượng.")
  }
  pc <- sr_prisma(m, cfg, screening = s, analysed = if (!is.null(b)) nrow(b$M) else NULL, draw = draw)
  fg <- NULL
  if ("figures" %in% steps && !is.null(b)) {
    if (requireNamespace("ggplot2", quietly = TRUE)) fg <- sr_figures(cfg, m, b, screening = s)
    else say("Package 'ggplot2' not installed: figures skipped.", "Chưa cài 'ggplot2': bỏ qua hình.")
  }
  lx <- if ("latex" %in% steps) sr_latex(cfg, m, pc, b) else NULL
  f <- sr_report(cfg, m, pc)
  say("Done. Results in %s (report: %s).", "Xong. Kết quả trong %s (báo cáo: %s).", cfg$output_dir, basename(f))
  invisible(list(cfg = cfg, progress = pr, merge = m, screening = s, biblio = b, prisma = pc, figures = fg, latex = lx))
}

#' Write a short Markdown report of the run
#' @param cfg An `sr_config`.
#' @param m An `sr_merge`.
#' @param counts Output of [sr_prisma()].
#' @return Path to `REPORT.md` (invisible).
#' @export
sr_report <- function(cfg, m, counts) {
  K <- stats::setNames(counts$n, counts$key); k <- function(x) if (x %in% names(K)) fmt_int(K[[x]]) else "-"
  q <- m$meta$queries
  dbs <- intersect(SOURCES, names(m$meta$sources))
  L <- c(sprintf("# %s - sysrevR %s", cfg$project, m$meta$sysrevR), "",
         sprintf("Sources: %s. Publication years from %s. Merged on %s.", paste(unlist(m$meta$sources), collapse = ", "),
                 substr(cfg$from_date, 1, 4), m$meta$merged_on), "",
         "## Search strings as sent (PRISMA 2020 item 7)", "",
         "| Source | Query | Date | Records |", "|---|---|---|---:|",
         sprintf("| %s | `%s` | %s | %s |", SOURCE_SHORT[q$db], gsub("|", "\\|", q$sent, fixed = TRUE), q$date, fmt_int(q$retrieved)), "",
         "## Flow (PRISMA 2020)", "",
         sprintf("- Block searches: %s records (%s)", k("hits_blocks"),
                 paste(sprintf("%s %s", SOURCE_SHORT[dbs], vapply(dbs, function(s) k(paste0("hits_b_", s)), "")), collapse = ", ")),
         sprintf("- Duplicates removed: %s (%s within, %s across databases)", k("dup_total"), k("dup_within"), k("dup_across")),
         sprintf("- Unique records: %s; without an OpenAlex record: %s; corpus: %s", k("union"), k("not_retrieved"), k("corpus")),
         sprintf("- Linked to OpenAlex by rule a (already in OpenAlex) %s, b (DOI) %s, c (title) %s",
                 k("match_a_openalex"), k("match_b_doi"), k("match_c_title")))
  if ("hits_x" %in% names(K))
    L <- c(L, sprintf("- Intersection searches: %s hits -> %s unique -> %s excluded -> %s included; %s hand decisions; %s records outside OpenAlex decided by the rule only (authors to check)",
                      k("hits_x"), k("screened_x"), k("excluded_x"), k("included_x"), k("hand_decisions"), k("rule_only_outside_openalex")))
  L <- c(L, "", "## Coverage of the corpus by source combination", "", "| Sources | Records |", "|---|---:|",
         sprintf("| %s | %s |", m$coverage$sources, fmt_int(m$coverage$n)), "",
         "Raw records from Web of Science and Scopus stay in the local cache and are not redistributed (provider terms).")
  f <- file.path(cfg$output_dir, "REPORT.md")
  writeLines(L, f, useBytes = TRUE)
  invisible(f)
}
