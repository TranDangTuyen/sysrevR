# Translation of the core boolean string into each database's syntax. The core string is kept verbatim;
# only the search field, document-type filter and publication period are added. These are the exact
# translations used for paper8 (design note THIET_KE_DA_NGUON_20261219.md, section 2):
#   WoS:     TS=(core) AND DT=("Article" OR "Proceedings Paper")
#   Scopus:  TITLE-ABS-KEY(core) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989
#   OpenAlex: filter title_and_abstract.search:core,type:article,from_publication_date:...

doc_codes <- function(types, source) {
  v <- vapply(types, function(t) DOC_TYPES[[t]][[source]], "")
  unique(v[!is.na(v)])
}

#' Translate a core boolean query into the syntax of one database
#'
#' @param query Core boolean string as written in sysrev.yml.
#' @param source `"openalex"`, `"wos"` or `"scopus"`.
#' @param cfg An `sr_config` (for document types and dates).
#' @param role `"block"` or `"intersection"` (selects the document types).
#' @return For WoS and Scopus the query string sent to the API; for OpenAlex the value of the `filter`
#'   parameter (before URL encoding).
#' @examples
#' cfg <- structure(list(from_date = "1990-01-01", to_date = "2026-12-18",
#'   doc_types = list(block = c("article", "proceedings"), intersection = "article")), class = "sr_config")
#' sr_translate('"loss aversion" AND portfolio', "scopus", cfg)
#' sr_translate('"loss aversion" AND portfolio', "wos", cfg)
#' @export
sr_translate <- function(query, source = c("openalex", "wos", "scopus"), cfg, role = c("block", "intersection")) {
  source <- match.arg(source); role <- match.arg(role)
  codes <- doc_codes(cfg$doc_types[[role]], source)
  switch(source,
    wos = paste0("TS=(", query, ")",
                 if (length(codes)) paste0(" AND DT=(", paste0('"', codes, '"', collapse = " OR "), ")") else ""),
    scopus = paste0("TITLE-ABS-KEY(", query, ")",
                    if (length(codes)) paste0(" AND DOCTYPE(", paste(codes, collapse = " OR "), ")") else "",
                    " AND PUBYEAR > ", as.integer(substr(cfg$from_date, 1, 4)) - 1L),
    openalex = paste0("title_and_abstract.search:", query,
                      if (length(codes)) paste0(",type:", paste(codes, collapse = "|")) else "",
                      ",from_publication_date:", cfg$from_date,
                      ",to_publication_date:", cfg$to_date %||% format(Sys.Date(), "%Y-%m-%d")))
}
