# Export record sets to reference-manager formats (RIS for Zotero, EndNote, Mendeley; BibTeX for LaTeX)
# or CSV. Corpus records are described with their OpenAlex metadata (CC0); records without an OpenAlex
# work keep the metadata of the database that returned them, which is for the authors' own use only:
# Web of Science and Scopus records must not be redistributed.

oa_abstract <- function(w) {
  ii <- w$abstract_inverted_index
  if (is.null(ii) || !length(ii)) return(NA_character_)
  pos <- unlist(lapply(names(ii), function(t) stats::setNames(unlist(ii[[t]]), rep(t, length(ii[[t]])))))
  paste(names(pos)[order(pos)], collapse = " ")
}

ris_type <- function(type, src_type) {
  if (!is.na(src_type) && identical(src_type, "conference")) return("CONF")
  switch(ifelse(is.na(type), "", tolower(type)), article = "JOUR", review = "JOUR", preprint = "UNPB", `book-chapter` = "CHAP",
         book = "BOOK", "GEN")
}

# Standard export table: one row per record; authors as a list column.
export_rows <- function(ids, m, fallback = NULL) {
  works <- m$works
  rows <- lapply(seq_along(ids), function(i) {
    W <- W_of(ids[i]); w <- works[[W]]
    if (is_found(w)) {
      b <- w$biblio %||% list()
      pg <- paste(stats::na.omit(c(b$first_page %||% NA, b$last_page %||% NA)), collapse = "-")
      return(list(id = W, ris = ris_type(w$type, w$primary_location$source$type %||% NA), title = w_title(w),
                  authors = w_authors(w), year = w_year(w), journal = w_source(w), volume = b$volume %||% NA_character_,
                  issue = b$issue %||% NA_character_, pages = if (nzchar(pg)) pg else NA_character_,
                  doi = clean_doi(chr1(w$doi)), abstract = oa_abstract(w),
                  keywords = vapply(w$keywords %||% list(), function(k) k$display_name %||% "", ""),
                  url = paste0("https://openalex.org/", W), metadata = "OpenAlex"))
    }
    f <- if (!is.null(fallback)) fallback[i, , drop = FALSE] else NULL
    list(id = ids[i], ris = "GEN", title = f$title %||% NA_character_, authors = character(0), year = f$year %||% NA_integer_,
         journal = f$source %||% NA_character_, volume = NA_character_, issue = NA_character_, pages = NA_character_,
         doi = f$doi %||% NA_character_, abstract = NA_character_, keywords = character(0), url = NA_character_,
         metadata = f$dbs %||% "database")
  })
  rows
}

# "First Middle Last" -> "Last, First Middle" (names already in "Last, First" form are kept)
inverted_name <- function(x) vapply(x, function(n) {
  if (grepl(",", n)) return(n)
  p <- strsplit(trimws(n), "\\s+")[[1]]
  if (length(p) < 2) n else paste0(p[length(p)], ", ", paste(p[-length(p)], collapse = " "))
}, "", USE.NAMES = FALSE)

write_ris <- function(rows, file, note = NULL) {
  L <- character(0)
  for (r in rows) {
    L <- c(L, paste0("TY  - ", r$ris),
           if (!is.na(r$title)) paste0("TI  - ", r$title),
           if (length(r$authors)) paste0("AU  - ", inverted_name(r$authors)),
           if (!is.na(r$year)) paste0("PY  - ", r$year),
           if (!is.na(r$journal)) paste0(if (r$ris == "JOUR") "JO  - " else "T2  - ", r$journal),
           if (!is.na(r$volume)) paste0("VL  - ", r$volume), if (!is.na(r$issue)) paste0("IS  - ", r$issue),
           if (!is.na(r$pages)) paste0("SP  - ", r$pages),
           if (!is.na(r$doi)) paste0("DO  - ", r$doi),
           if (!is.na(r$abstract)) paste0("AB  - ", r$abstract),
           if (any(nzchar(r$keywords))) paste0("KW  - ", r$keywords[nzchar(r$keywords)]),
           if (!is.na(r$url)) paste0("UR  - ", r$url),
           paste0("N1  - sysrevR id: ", r$id, if (!is.null(note)) paste0("; ", note) else ""),
           "ER  - ", "")
  }
  con <- file(file, open = "w", encoding = "UTF-8"); on.exit(close(con))
  writeLines(L, con)
}

bib_escape <- function(x) gsub("([&%$#_])", "\\\\\\1", x)
bib_key <- function(rows, taken = character(0)) {
  k <- vapply(rows, function(r) {
    a <- if (length(r$authors)) sub(",.*$", "", inverted_name(r$authors[1])) else "anon"
    w <- strsplit(norm_txt(ifelse(is.na(r$title), "", r$title)), " ")[[1]]
    w <- w[nchar(w) > 3][1]
    paste0(gsub("[^A-Za-z]", "", iconv(a, to = "ASCII//TRANSLIT", sub = "")), ifelse(is.na(r$year), "", r$year), ifelse(is.na(w), "", w))
  }, "")
  k <- ifelse(nzchar(k), k, "ref")
  make.unique(c(as.character(taken), k), sep = "")[length(taken) + seq_along(k)]   # never reuse a key of `taken`
}

write_bib <- function(rows, file, note = NULL, keys = NULL) {
  keys <- keys %||% bib_key(rows)
  L <- character(0)
  for (i in seq_along(rows)) {
    r <- rows[[i]]
    ty <- switch(r$ris, JOUR = "article", CONF = "inproceedings", CHAP = "incollection", BOOK = "book", UNPB = "unpublished", "misc")
    fld <- c(author = if (length(r$authors)) paste(bib_escape(inverted_name(r$authors)), collapse = " and ") else NA,
             title = if (!is.na(r$title)) paste0("{", bib_escape(r$title), "}") else NA,
             journal = if (ty == "article" && !is.na(r$journal)) bib_escape(r$journal) else NA,
             booktitle = if (ty %in% c("inproceedings", "incollection") && !is.na(r$journal)) bib_escape(r$journal) else NA,
             howpublished = if (ty %in% c("misc", "unpublished") && !is.na(r$journal)) bib_escape(r$journal) else NA,
             year = if (!is.na(r$year)) as.character(r$year) else NA, volume = r$volume, number = r$issue,
             pages = if (!is.na(r$pages)) sub("-", "--", r$pages) else NA, doi = r$doi,
             note = paste0("sysrevR id: ", r$id, if (!is.null(note)) paste0("; ", note) else ""))
    fld <- fld[!is.na(fld)]
    L <- c(L, sprintf("@%s{%s,", ty, keys[i]), sprintf("  %s = {%s},", names(fld), fld), "}", "")
  }
  con <- file(file, open = "w", encoding = "UTF-8"); on.exit(close(con))
  writeLines(L, con)
}

#' Export a set of records for a reference manager
#'
#' Writes the corpus, the included or excluded intersection records, the screened intersection records
#' or the records without an OpenAlex work to RIS (Zotero, EndNote, Mendeley), BibTeX or CSV.
#' Records with an OpenAlex work are exported with its metadata (authors, journal, volume, pages,
#' DOI, abstract, keywords); the others with the fields of the database that returned them.
#' @param cfg The `sr_config`.
#' @param what `"corpus"`, `"included"`, `"excluded"`, `"screened"` (all intersection records) or
#'   `"not_retrieved"`.
#' @param format `"ris"`, `"bib"` or `"csv"`.
#' @param m An `sr_merge` (computed from the cache when `NULL`).
#' @param screening Output of [sr_screen()] (computed when needed).
#' @param file Output file (default `<output_dir>/export/<what>.<format>`).
#' @return Path of the file (invisible).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' out <- sr_export(cfg, "corpus", "ris")
#' readLines(out, n = 8)
#' @export
sr_export <- function(cfg, what = c("corpus", "included", "excluded", "screened", "not_retrieved"),
                      format = c("ris", "bib", "csv"), m = NULL, screening = NULL, file = NULL) {
  what <- match.arg(what); format <- match.arg(format)
  m <- m %||% sr_merge(cfg, write = FALSE)
  if (what == "corpus") {
    ids <- m$corpus$W; fb <- m$corpus
  } else if (what == "not_retrieved") {
    ids <- m$not_retrieved$key; fb <- m$not_retrieved
  } else {
    if (!length(cfg$intersections)) sr_abort("No intersection searches in this project.")
    screening <- screening %||% sr_screen(m, cfg, write = FALSE)
    u <- screening$sheet
    u <- switch(what, included = u[u$decision == 1, , drop = FALSE], excluded = u[u$decision != 1, , drop = FALSE], screened = u)
    ids <- u$id; fb <- u
  }
  rows <- export_rows(ids, m, fb)
  file <- file %||% file.path(cfg$output_dir, "export", paste0(what, ".", format))
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  switch(format,
         ris = write_ris(rows, file),
         bib = write_bib(rows, file),
         csv = write_csv_utf8(data.frame(
           id = vapply(rows, function(r) r$id, ""), title = vapply(rows, function(r) as.character(r$title), ""),
           authors = vapply(rows, function(r) paste(r$authors, collapse = "; "), ""),
           year = vapply(rows, function(r) as.integer(r$year %||% NA), 0L), journal = vapply(rows, function(r) as.character(r$journal), ""),
           doi = vapply(rows, function(r) as.character(r$doi), ""), metadata = vapply(rows, function(r) as.character(r$metadata), ""),
           stringsAsFactors = FALSE), file))
  n_db <- sum(vapply(rows, function(r) !identical(r$metadata, "OpenAlex"), TRUE))
  say("Exported %d records to %s.", length(rows), file)
  if (n_db) say("  %d records carry metadata from Web of Science, Scopus or imported files: for your own reference manager only (provider terms).", n_db)
  invisible(file)
}
