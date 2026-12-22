#' A small offline example project
#'
#' Copies an example project to `dir`: a `sysrev.yml` with three block searches and two intersection
#' searches in OpenAlex, Web of Science and Scopus, a short LaTeX manuscript with its `.bib`, and a
#' cache of downloaded records, so that every step after [sr_search()] runs without network or keys.
#' All records are invented for the illustration (DOIs use the reserved test prefix 10.5555).
#' @param dir Folder of the project (default: a new temporary folder).
#' @param overwrite Allow a non-empty `dir`?
#' @return Path to the example `sysrev.yml` (invisible).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' m <- sr_merge(cfg)
#' m
#' @export
sr_example <- function(dir = tempfile("sysrevR_example_"), overwrite = FALSE) {
  src <- system.file("extdata", "example", package = "sysrevR")
  if (!nzchar(src)) sr_abort("Example files not found; reinstall sysrevR.")
  if (dir.exists(dir) && length(list.files(dir)) && !overwrite) sr_abort("%s is not empty (use overwrite = TRUE).", dir)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  files <- setdiff(list.files(src, recursive = TRUE), "records.json")
  for (f in files) {
    dir.create(dirname(file.path(dir, f)), showWarnings = FALSE, recursive = TRUE)
    file.copy(file.path(src, f), file.path(dir, f), overwrite = TRUE)
  }
  cfg <- sr_config(file.path(dir, "sysrev.yml"))
  J <- jsonlite::fromJSON(file.path(src, "records.json"), simplifyVector = FALSE)
  for (s in J$states) {
    r <- cfg$searches[cfg$searches$qid == s$qid, , drop = FALSE]
    if (nrow(r) != 1) sr_abort("Example data: unknown query %s.", s$qid)
    st <- list(source = s$source, qid = s$qid, search = r$search, role = r$role, query = r$query,
               sent = sr_translate(r$query, s$source, cfg, r$role), date = J$date, total = length(s$records),
               records = s$records, done = TRUE, page = 1L, cursor = NA_character_, start = 0L, count = 25L)
    dir.create(file.path(cfg$cache_dir, s$source), recursive = TRUE, showWarnings = FALSE)
    saveRDS(st, state_file(cfg, s$source, s$qid))
  }
  d <- sr_dirs(cfg)
  saveRDS(J$enrich_doi, file.path(d$enrich, "openalex_by_doi.rds"))
  tc <- list()
  for (t in J$title_not_found) tc[[paste0(title_key(t$title), "|", t$year)]] <- list(.not_found = TRUE)
  saveRDS(tc, file.path(d$enrich, "openalex_by_title.rds"))
  writeLines("id,query,decision,note", file.path(dir, "screening_overrides.csv"))
  invisible(file.path(dir, "sysrev.yml"))
}
