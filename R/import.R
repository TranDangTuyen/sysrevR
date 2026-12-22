# Records exported from databases that sysrevR does not query directly (EBSCOhost, ProQuest, Google
# Scholar via Publish or Perish, Dimensions, a hand search...). Declared in the `imports:` section of
# sysrev.yml, one export file per search; read here into the same normalised table as the downloaded
# records (db, id_db, doi, title, year, source, type, cited), then merged, de-duplicated and counted in
# the PRISMA flow like any other database. Formats: RIS (.ris, .txt), BibTeX (.bib), CSV (.csv).

first_of <- function(rec, tags) { for (t in tags) { v <- rec[[t]]; if (length(v) && nzchar(v[1])) return(v[1]) }; NA_character_ }

# RIS: "TY  - JOUR" lines, one tag per line, record closed by "ER  -"; continuation lines are appended.
read_ris <- function(file) {
  L <- readLines(file, warn = FALSE, encoding = "UTF-8")
  if (length(L)) L[1] <- sub("^\ufeff", "", L[1])
  recs <- list(); cur <- list(); last <- NULL
  for (ln in L) {
    m <- regmatches(ln, regexec("^([A-Z][A-Z0-9])  -\\s?(.*)$", ln))[[1]]
    if (!length(m)) {
      if (!is.null(last) && nzchar(trimws(ln))) { k <- length(cur[[last]]); cur[[last]][k] <- paste(cur[[last]][k], trimws(ln)) }
      next
    }
    tag <- m[2]; val <- trimws(m[3])
    if (tag == "ER") { if (length(cur)) recs[[length(recs) + 1]] <- cur; cur <- list(); last <- NULL; next }
    cur[[tag]] <- c(cur[[tag]], val); last <- tag
  }
  if (length(cur)) recs[[length(recs) + 1]] <- cur
  recs
}

doi_in <- function(x) {
  x <- x[!is.na(x)]
  for (v in x) { m <- regmatches(v, regexpr("10\\.\\d{4,9}/[^\\s,;\"<>]+", v, perl = TRUE)); if (length(m)) return(clean_doi(sub("[.]$", "", m))) }
  NA_character_
}

import_from_ris <- function(file, db) {
  R <- read_ris(file)
  if (!length(R)) return(NULL)
  g <- function(tags) vapply(R, first_of, "", tags = tags)
  yr <- g(c("PY", "Y1", "DA", "Y2"))
  data.frame(db = db, id_db = ifelse(is.na(g(c("AN", "ID"))), paste0(basename(file), ":", seq_along(R)), g(c("AN", "ID"))),
             doi = vapply(R, function(r) doi_in(c(r$DO, r$UR, r$L3, r$M3, r$N1)), ""),
             title = g(c("TI", "T1", "CT", "BT")),
             year = vapply(yr, function(v) { if (is.na(v)) return(NA_integer_); m <- regmatches(v, regexpr("(1[89]|20)\\d{2}", v)); if (length(m)) as.integer(m) else NA_integer_ }, 0L,
                           USE.NAMES = FALSE),
             source = g(c("T2", "JO", "JF", "JA", "J2", "BT")), type = g("TY"), cited = NA_real_, stringsAsFactors = FALSE)
}

import_from_bib <- function(file, db) {
  B <- read_bib(file)
  if (!nrow(B)) return(NULL)
  data.frame(db = db, id_db = B$key, doi = B$doi, title = B$title,
             year = suppressWarnings(as.integer(substr(B$year, 1, 4))), source = B$journal, type = B$type,
             cited = NA_real_, stringsAsFactors = FALSE)
}

import_from_csv <- function(file, db) {
  X <- utils::read.csv(file, fileEncoding = "UTF-8-BOM", colClasses = "character", check.names = FALSE, stringsAsFactors = FALSE)
  if (!nrow(X)) return(NULL)
  nm <- tolower(trimws(names(X)))
  col <- function(cands) { i <- match(cands, nm); i <- i[!is.na(i)][1]; if (is.na(i)) rep(NA_character_, nrow(X)) else X[[i]] }
  id <- col(c("id", "pmid", "eid", "ut", "ut (unique wos id)", "accession number", "an"))
  title <- col(c("title", "ti", "article title", "document title"))
  if (all(is.na(title))) sr_abort("%s: no title column (title, TI, Article Title, Document Title).", basename(file))
  yr <- col(c("year", "py", "publication year", "publication_year", "pubyear"))
  data.frame(db = db, id_db = ifelse(is.na(id) | !nzchar(id), paste0(basename(file), ":", seq_len(nrow(X))), id),
             doi = clean_doi(col(c("doi", "di"))), title = title,
             year = suppressWarnings(as.integer(substr(yr, 1, 4))),
             source = col(c("source", "journal", "so", "source title", "publication title", "source_title", "journal title")),
             type = col(c("type", "document type", "dt", "publication type")), cited = NA_real_, stringsAsFactors = FALSE)
}

read_import_file <- function(file, db) {
  ext <- tolower(tools::file_ext(file))
  d <- switch(ext, ris = , txt = import_from_ris(file, db), bib = import_from_bib(file, db), csv = import_from_csv(file, db),
              sr_abort("%s: unsupported format (use .ris, .bib or .csv).", basename(file)))
  if (is.null(d)) return(NULL)
  d$title[!is.na(d$title)] <- trimws(gsub("\\s+", " ", d$title[!is.na(d$title)]))
  d <- d[!is.na(d$title) & nzchar(d$title), , drop = FALSE]
  d[!duplicated(d$id_db), , drop = FALSE]
}

#' Read an export file from another database
#'
#' Reads the records of an RIS, BibTeX or CSV export into the table sysrevR merges. Declare such files in
#' the `imports:` section of sysrev.yml (one file per search, with the database label and the export
#' date); [sr_merge()] then de-duplicates them with the downloaded records and [sr_prisma()] counts them
#' as one more database. This function shows what will be read.
#' @param file Path of a .ris, .bib or .csv file.
#' @param db Short name of the database (letters, digits, _).
#' @return A data frame: db, id_db, doi, title, year, source, type, cited.
#' @examples
#' f <- tempfile(fileext = ".ris")
#' writeLines(c("TY  - JOUR", "TI  - Investor sentiment and stock returns", "PY  - 2020",
#'              "JO  - Journal of Examples", "DO  - 10.5555/ex.9", "ER  -"), f)
#' sr_import(f, "ebsco")
#' @export
sr_import <- function(file, db = "import") {
  if (!file.exists(file)) sr_abort("Import file not found: %s", file)
  read_import_file(file, db) %||% data.frame(db = character(0), id_db = character(0), doi = character(0), title = character(0),
                                             year = integer(0), source = character(0), type = character(0), cited = numeric(0))
}
