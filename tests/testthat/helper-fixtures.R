# Offline fixtures: a tiny project whose caches are written by hand, so no test touches the network.

fx_cfg <- function(dir = withr_tempdir(), sources = c("openalex", "scopus"), intersections = TRUE) {
  y <- list(project = "test", language = "en", sources = sources, from_date = "1990-01-01", to_date = "2026-12-18",
            doc_types = list(blocks = c("article", "proceedings"), intersections = c("article", "proceedings", "preprint", "book-chapter")),
            blocks = list(B1 = list(label = "Block one", queries = list('"loss aversion" AND portfolio', '"probability weighting"')),
                          B2 = '"investor sentiment"'),
            screening = list(include = "\\b(portfolio|stocks?|trading)\\b", exclude = "\\b(energy|robots?)\\b",
                             include_label = "no financial object", exclude_label = "non-financial domain"))
  if (intersections) y$intersections <- list(X1 = list(label = "Cross", query = '"loss aversion" AND "reinforcement learning"'))
  f <- file.path(dir, "sysrev.yml")
  yaml::write_yaml(y, f)
  sysrevR::sr_config(f)
}

withr_tempdir <- function() { d <- tempfile("sr_"); dir.create(d); d }

oa_work <- function(W, doi = NA, title, year, type = "article", cited = 1) {
  list(id = paste0("https://openalex.org/", W), doi = if (is.na(doi)) NULL else paste0("https://doi.org/", doi),
       title = title, display_name = title, publication_year = year, type = type, cited_by_count = cited,
       primary_location = list(source = list(display_name = "J")), authorships = list())
}
sc_rec <- function(eid, doi = NA, title, year, cited = 0)
  list(eid = eid, `prism:doi` = if (is.na(doi)) NULL else doi, `dc:title` = title, `prism:coverDate` = paste0(year, "-01-01"),
       `prism:publicationName` = "J", subtypeDescription = "Article", `citedby-count` = as.character(cited))

put_state <- function(cfg, source, qid, records, n_hits = NULL) {
  r <- cfg$searches[cfg$searches$qid == qid, ]
  st <- list(source = source, qid = qid, search = r$search, role = r$role, query = r$query,
             sent = sysrevR::sr_translate(r$query, source, cfg, r$role), date = "2026-12-18",
             total = length(records), records = records, done = TRUE, page = 1L, cursor = NA_character_, start = 0L, count = 25L)
  if (!is.null(n_hits)) st$n_hits <- n_hits
  dir.create(file.path(cfg$cache_dir, source), recursive = TRUE, showWarnings = FALSE)
  saveRDS(st, file.path(cfg$cache_dir, source, paste0(qid, ".rds")))
}
