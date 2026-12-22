# Normalised record table built from the cached raw records. One row per (source, record, query):
#   db, id_db, doi, title, year, source, type, cited, search, role, qid
# Field mapping per provider (identical to the paper8 scripts):
#   OpenAlex  id = W number, doi, title (or display_name), publication_year, primary source, type, cited_by_count
#   WoS       uid, identifiers$doi, title, source$publishYear, source$sourceTitle, types, citations[db = WOS]
#   Scopus    eid, prism:doi, dc:title, year of prism:coverDate, prism:publicationName, subtypeDescription, citedby-count
#   PubMed    uid (PMID), articleids[doi], title, year of sortpubdate, fulljournalname, pubtype (no citation counts)

chr1 <- function(x) { v <- nz(x); if (is.na(v)) NA_character_ else as.character(v) }

norm_records <- function(recs, db) {
  if (!length(recs)) return(NULL)
  f <- switch(db,
    openalex = function(w) list(W_of(chr1(w$id)), clean_doi(chr1(w$doi)), chr1(w_title(w)), w_year(w), chr1(w_source(w)),
                                chr1(w$type), as.numeric(w$cited_by_count %||% NA)),
    wos = function(h) {
      tc <- Filter(function(x) identical(x$db, "WOS"), h$citations %||% list())
      list(chr1(h$uid), clean_doi(chr1(h$identifiers$doi)), chr1(h$title), suppressWarnings(as.integer(nz(h$source$publishYear))),
           chr1(h$source$sourceTitle), paste(unlist(h$types), collapse = "; "),
           if (length(tc)) as.numeric(tc[[1]]$count) else NA_real_)
    },
    scopus = function(h) list(chr1(h$eid), clean_doi(chr1(h$`prism:doi`)), chr1(h$`dc:title`),
                              suppressWarnings(as.integer(substr(chr1(h$`prism:coverDate`), 1, 4))),
                              chr1(h$`prism:publicationName`), chr1(h$subtypeDescription),
                              suppressWarnings(as.numeric(nz(h$`citedby-count`)))),
    pubmed = function(h) {
      doi <- NA_character_
      for (a in h$articleids %||% list()) if (identical(a$idtype, "doi")) { doi <- a$value; break }
      list(chr1(h$uid), clean_doi(doi), sub("\\.$", "", chr1(h$title)),
           suppressWarnings(as.integer(substr(chr1(h$sortpubdate %||% h$pubdate), 1, 4))),
           chr1(h$fulljournalname %||% h$source), paste(unlist(h$pubtype), collapse = "; "), NA_real_)
    })
  v <- lapply(recs, f)
  col <- function(i, type) vapply(v, function(r) { x <- r[[i]]; if (is.null(x) || !length(x)) type[NA_integer_] else x }, type)
  data.frame(db = db, id_db = col(1, NA_character_), doi = col(2, NA_character_), title = col(3, NA_character_),
             year = col(4, NA_integer_), source = col(5, NA_character_), type = col(6, NA_character_),
             cited = col(7, NA_real_), stringsAsFactors = FALSE)
}

#' Normalised record table from the downloaded data
#'
#' @param cfg An `sr_config`.
#' @param sources Sources to include (default `cfg$sources`).
#' @param allow_incomplete If `FALSE` (default), stop when a query is not completely downloaded.
#' @return A list: `long` (one row per source, record and query), `hits` (records retrieved per query),
#'   `states` (dates and strings sent), `works` (full OpenAlex records of the block searches, by W).
#' @examples
#' \dontrun{
#' R <- sr_records(sr_config("sysrev.yml"))
#' table(R$long$db, R$long$role)
#' }
#' @export
sr_records <- function(cfg, sources = cfg$sources, allow_incomplete = FALSE) {
  long <- list(); hits <- list(); states <- list(); works <- list()
  for (s in intersect(SOURCES, sources)) for (i in seq_len(nrow(cfg$searches))) {
    r <- cfg$searches[i, ]; f <- state_file(cfg, s, r$qid)
    if (!file.exists(f)) {
      if (allow_incomplete) next
      sr_abort("%s %s has not been downloaded yet (run sr_search()).", src_short(s), r$qid)
    }
    st <- readRDS(f)
    if (!isTRUE(st$done) && !allow_incomplete)
      sr_abort("%s %s is incomplete (%d/%s): run sr_search() again when the quota resets.",
               src_short(s), r$qid, n_got(st), st$total)
    d <- norm_records(st$records, s)
    if (!is.null(d)) {
      d <- d[!is.na(d$id_db), ]
      d$search <- r$search; d$role <- r$role; d$qid <- r$qid
      long[[length(long) + 1]] <- d
    }
    hits[[length(hits) + 1]] <- data.frame(db = s, qid = r$qid, search = r$search, role = r$role, n = n_got(st),
                                           stringsAsFactors = FALSE)
    states[[length(states) + 1]] <- data.frame(db = s, qid = r$qid, search = r$search, role = r$role, sent = st$sent,
                                               date = st$date, total = st$total %||% NA_integer_, retrieved = n_got(st),
                                               truncated = isTRUE(st$truncated), stringsAsFactors = FALSE)
    if (s == "openalex" && r$role == "block")
      for (w in st$records) { W <- W_of(chr1(w$id)); if (!is.na(W) && is.null(works[[W]])) works[[W]] <- w }
  }
  for (n in names(cfg$imports)) {                       # records exported from other databases
    im <- cfg$imports[[n]]
    for (srch in names(im$files)) {
      f <- im$files[[srch]]
      if (!file.exists(f)) sr_abort("Import file not found: %s", f)
      d <- read_import_file(f, n)
      r <- cfg$searches[cfg$searches$search == srch, , drop = FALSE][1, ]
      if (!is.null(d) && nrow(d)) {
        d$search <- srch; d$role <- r$role; d$qid <- r$qid
        long[[length(long) + 1]] <- d
      }
      k <- if (is.null(d)) 0L else nrow(d)
      hits[[length(hits) + 1]] <- data.frame(db = n, qid = r$qid, search = srch, role = r$role, n = k, stringsAsFactors = FALSE)
      states[[length(states) + 1]] <- data.frame(db = n, qid = r$qid, search = srch, role = r$role,
                                                 sent = paste0("imported from ", basename(f)), date = im$date, total = k,
                                                 retrieved = k, truncated = FALSE, stringsAsFactors = FALSE)
    }
  }
  list(long = do.call(rbind, long), hits = do.call(rbind, hits), states = do.call(rbind, states), works = works)
}
