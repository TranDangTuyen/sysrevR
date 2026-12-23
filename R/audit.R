# Citation audit of a LaTeX manuscript (.tex + .bib), generalised from Part A of the paper8 scripts
# (01_kiem_tra_trich_dan.R). Thirteen checks:
#   A1  cited key missing from the .bib            A8  one DOI under several keys
#   A2  .bib entry never cited                     A9  secondary citation ("as cited in")
#   A3  cited work without DOI                     A10 long citation cluster
#   A4  DOI not found in OpenAlex                  A11 paragraph that lists studies ("X (2001) ... Y (2003) ...")
#   A5  title / year / first author differ         A12 self-citation without DOI (possibly unpublished)
#   A6  retracted work                             A13 citation typed by hand, "(Author, 2020)", outside \cite
#   A7  preprint or work without a source
# A4-A7 need the OpenAlex look-up (check_doi = TRUE); without network they are NA, never "not found".

# ---- reading .bib and .tex -------------------------------------------------------------------------
bib_field <- function(body, field) {
  m <- regexpr(paste0("(?i)\\b", field, "\\s*=\\s*"), body, perl = TRUE)
  if (m < 0) return(NA_character_)
  chars <- strsplit(substring(body, m + attr(m, "match.length")), "")[[1]]
  if (!length(chars)) return(NA_character_)
  if (chars[1] == "{") {
    depth <- 0; i <- 1
    for (i in seq_along(chars)) {
      if (chars[i] == "{") depth <- depth + 1
      if (chars[i] == "}") { depth <- depth - 1; if (depth == 0) break }
    }
    val <- if (i > 2) paste(chars[2:(i - 1)], collapse = "") else ""
  } else if (chars[1] == "\"") {
    j <- which(chars[-1] == "\"")[1] + 1
    val <- if (!is.na(j) && j > 2) paste(chars[2:(j - 1)], collapse = "") else ""
  } else {
    val <- sub("[,\n].*$", "", paste(chars, collapse = ""))
  }
  val <- gsub("[{}]", "", val)
  val <- gsub("\\\\&", "&", val)
  trimws(gsub("\\s+", " ", val))
}

read_bib <- function(paths) {
  out <- list()
  head_re <- "@([A-Za-z]+)\\s*\\{\\s*([^,\\s]+)\\s*,"
  for (p in paths[file.exists(paths)]) {
    txt <- paste(readLines(p, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    heads <- gregexpr(head_re, txt, perl = TRUE)[[1]]
    if (heads[1] < 0) next
    starts <- as.integer(heads); ends <- c(starts[-1] - 1L, nchar(txt))
    for (i in seq_along(starts)) {
      ent <- substr(txt, starts[i], ends[i])
      hd <- regmatches(ent, regexec(head_re, ent, perl = TRUE))[[1]]
      typ <- tolower(hd[2])
      if (typ %in% c("string", "comment", "preamble")) next
      jr <- bib_field(ent, "journal")
      if (is.na(jr)) jr <- bib_field(ent, "booktitle")
      if (is.na(jr)) jr <- bib_field(ent, "publisher")
      out[[length(out) + 1]] <- data.frame(key = hd[3], type = typ, author = bib_field(ent, "author"),
                                           year = bib_field(ent, "year"), title = bib_field(ent, "title"),
                                           journal = jr, doi = clean_doi(bib_field(ent, "doi")), file = basename(p),
                                           stringsAsFactors = FALSE)
    }
  }
  if (!length(out)) return(data.frame(key = character(0), type = character(0), author = character(0), year = character(0),
                                      title = character(0), journal = character(0), doi = character(0), file = character(0)))
  b <- do.call(rbind, out)
  b[!duplicated(b$key), , drop = FALSE]          # the first entry wins, as in BibTeX
}

strip_tex_comments <- function(lines) sub("(^|[^\\\\])%.*$", "\\1", lines)

# One row per citation command: file, line, cmd, keys (list), n_keys, context.
read_tex_cites <- function(tex_files) {
  pat <- "\\\\([A-Za-z]*cite[A-Za-z]*)\\*?(?:\\[[^\\]]*\\]){0,2}\\{([^}]*)\\}"
  fl <- character(0); pa <- character(0); li <- integer(0); cm_ <- character(0); ky <- list(); cx <- character(0)
  for (f in tex_files[file.exists(tex_files)]) {
    lines <- strip_tex_comments(readLines(f, warn = FALSE, encoding = "UTF-8"))
    for (ln in seq_along(lines)) {
      m <- gregexpr(pat, lines[ln], perl = TRUE)[[1]]
      if (m[1] < 0) next
      for (h in regmatches(lines[ln], list(m))[[1]]) {
        cm <- regmatches(h, regexec(pat, h, perl = TRUE))[[1]]
        keys <- trimws(strsplit(cm[3], ",")[[1]])
        keys <- keys[keys != "" & !grepl("^#", keys)]       # macro parameters (#1) in \\newcommand
        if (!length(keys) || grepl("^(newcommand|renewcommand|def)", cm[2])) next
        fl <- c(fl, basename(f)); pa <- c(pa, f); li <- c(li, ln); cm_ <- c(cm_, cm[2])
        ky[[length(ky) + 1]] <- keys; cx <- c(cx, substr(lines[ln], 1, 300))
      }
    }
  }
  d <- data.frame(file = fl, path = pa, line = li, cmd = cm_, n_keys = lengths(ky), context = cx, stringsAsFactors = FALSE)
  d$keys <- ky
  d
}

read_bibitems <- function(tex_files) {
  pat <- "\\\\bibitem(?:\\[[^\\]]*\\])?\\{([^}]+)\\}"
  out <- character(0)
  for (f in tex_files[file.exists(tex_files)]) {
    txt <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    m <- regmatches(txt, gregexpr(pat, txt, perl = TRUE))[[1]]
    out <- c(out, sub(pat, "\\1", m, perl = TRUE))
  }
  unique(trimws(out))
}

tex_text <- function(tex_files) paste(unlist(lapply(tex_files[file.exists(tex_files)], function(f)
  strip_tex_comments(readLines(f, warn = FALSE, encoding = "UTF-8")))), collapse = "\n")

first_surname_bib <- function(a) {
  a <- strsplit(ifelse(is.na(a), "", a), "\\s+and\\s+")[[1]][1]
  if (is.na(a) || a == "") return(NA_character_)
  s <- if (grepl(",", a)) sub(",.*$", "", a) else utils::tail(strsplit(trimws(a), "\\s+")[[1]], 1)
  norm_txt(s)
}
w_authors <- function(w) vapply(w$authorships %||% list(), function(a) a$author$display_name %||% "", "")

# File names: globs relative to `base` (the folder of sysrev.yml or the working directory).
expand_paths <- function(x, base = ".") {
  x <- unlist(x)
  if (!length(x)) return(character(0))
  full <- ifelse(grepl("^(/|~|[A-Za-z]:)", x), path.expand(x), file.path(base, x))
  unique(unlist(lapply(full, function(p) { g <- Sys.glob(p); if (length(g)) sort(g) else p })))
}

# LaTeX manuscript: reference list, citation commands, text and the patterns used by A11 and A13.
ms_read_tex <- function(tex, bib) {
  lines_all <- unlist(lapply(tex, function(f) {
    l <- strip_tex_comments(readLines(f, warn = FALSE, encoding = "UTF-8")); paste0(basename(f), ":", seq_along(l), ": ", l)
  }))
  pat13 <- "\\((?:[^()]*?;\\s*)?\\p{Lu}[^()]{0,60}?(?:19|20)\\d{2}[a-z]?\\)"
  list(format = "tex", B = read_bib(bib), cites = read_tex_cites(tex), txt = tex_text(tex), lines = lines_all,
       bibitems = read_bibitems(tex), narr = "^\\s*(\\\\(textcite|citet|citeauthor|Textcite|Citet)\\{)",
       A13 = data.frame(where = substr(grep(pat13, lines_all, perl = TRUE, value = TRUE), 1, 250), stringsAsFactors = FALSE),
       paras = NULL)
}

# Default phrases of a secondary citation (A9); non-ASCII written as escapes (CRAN), kept out of the
# usage section so that the PDF manual builds with plain LaTeX.
SECONDARY_PHRASES <- c("as cited in", "cited in", "quoted in", "d\u1eabn theo", "tr\u00edch theo")

AUDIT_LABELS <- c(A1 = "cited key missing from the .bib", A2 = ".bib entry never cited", A3 = "cited work without DOI",
                  A4 = "DOI not found in OpenAlex", A5 = "title, year or first author differ from OpenAlex",
                  A6 = "retracted work", A7 = "preprint or work without a source", A8 = "one DOI under several keys",
                  A9 = "secondary citation", A10 = "long citation cluster", A11 = "paragraph listing studies",
                  A12 = "self-citation without DOI", A13 = "citation typed by hand outside \\cite")

#' Citation audit of a LaTeX or Word manuscript
#'
#' Thirteen checks of the citations and the reference list (A1-A13, see Details) and the age profile
#' of the cited works. A4-A7 compare each DOI with OpenAlex (network; cached).
#'
#' Word manuscripts (.docx; needs the 'xml2' package): citations inserted by Zotero, Mendeley or
#' EndNote are read from their fields; citations typed by hand, "(Smith, 2020)" or "Smith (2020)", are
#' matched to the reference list by first author and year. The reference list is the bibliography
#' field of the reference manager or, without one, the paragraphs after a heading "References" (or
#' "Bibliography", "Tai lieu tham khao"). For Word files A13 lists the citations typed by hand.
#'
#' A1 cited key missing from the .bib; A2 .bib entry never cited; A3 cited work without DOI; A4 DOI not
#' found in OpenAlex; A5 title, year or first author differ from OpenAlex; A6 retracted work; A7 preprint
#' or work without a source; A8 one DOI under several keys; A9 secondary citation ("as cited in");
#' A10 citation command with `max_cluster` keys or more; A11 paragraph with three or more sentences that
#' open with a narrative citation (a list of studies rather than a synthesis); A12 self-citation without
#' DOI; A13 citation typed by hand, e.g. "(Smith, 2020)", which cannot be checked against the reference list.
#' @param x Either an `sr_config` whose `manuscripts:` section lists the documents (one audit per
#'   document), or the path(s) of the .tex files (globs allowed, e.g. `"tables/*.tex"`) or of one .docx file.
#' @param bib Path(s) of the .bib files (when `x` is a path; optional for .docx).
#' @param name Name of the document (folder of the results).
#' @param out_dir Folder for the CSV files and `AUDIT.md` (`NULL`: nothing is written).
#' @param check_doi Look up the DOIs in OpenAlex (A4-A7)?
#' @param cache_file Cache of the OpenAlex look-ups (default: in `out_dir`, else a temporary file).
#' @param self_authors Regular expressions matching the authors' own names in the .bib (A12), e.g.
#'   `"tran,? *dang tuyen"`.
#' @param max_cluster Keys in one citation command from which A10 reports it.
#' @param title_sim_min,year_tol Thresholds of A5.
#' @param secondary Phrases that mark a secondary citation (A9); `NULL` (default) uses "as cited in",
#'   "cited in", "quoted in" and the two Vietnamese phrases with the same meaning.
#' @param preprint_sources Source names treated as preprint servers (A7).
#' @return An object of class `sr_audit` (a list of `sr_audit` when `x` is a configuration): `summary`,
#'   `checks` (one data frame per check), `refs` (cited works with number of citations, DOI and
#'   OpenAlex ID) and `cites` (citation commands).
#' @examples
#' f <- sr_example()
#' d <- dirname(f)
#' a <- sr_audit(file.path(d, "manuscript.tex"), file.path(d, "references.bib"), check_doi = FALSE)
#' a
#' a$checks$A1
#' @export
sr_audit <- function(x, bib = NULL, name = "manuscript", out_dir = NULL, check_doi = TRUE, cache_file = NULL,
                     self_authors = NULL, max_cluster = 5L, title_sim_min = 0.80, year_tol = 1L,
                     secondary = NULL,
                     preprint_sources = c("arxiv", "ssrn", "research square", "preprints", "zenodo", "researchgate")) {
  secondary <- secondary %||% SECONDARY_PHRASES
  if (inherits(x, "sr_config")) {
    ms <- x$manuscripts
    if (!length(ms)) sr_abort("No `manuscripts:` section in %s.", basename(x$path))
    cf <- file.path(sr_dirs(x)$enrich, "openalex_by_doi.rds")
    res <- lapply(names(ms), function(n) {
      s <- ms[[n]]
      tryCatch(sr_audit(expand_paths(s$tex, x$dir), expand_paths(s$bib, x$dir), name = n,
                        out_dir = file.path(x$output_dir, "audit", n), check_doi = check_doi, cache_file = cf,
                        self_authors = s$self_authors, max_cluster = s$max_cluster %||% max_cluster,
                        title_sim_min = title_sim_min, year_tol = year_tol, secondary = secondary,
                        preprint_sources = preprint_sources),
               sr_error = function(e) { say("Citation audit of %s skipped: %s", n, conditionMessage(e)); NULL })
    })
    names(res) <- names(ms)
    return(invisible(res[!vapply(res, is.null, TRUE)]))
  }
  tex <- expand_paths(x); bib <- expand_paths(bib)
  miss <- c(tex, bib)[!file.exists(c(tex, bib))]
  if (length(miss)) sr_abort("File(s) not found: %s", paste(miss, collapse = ", "))
  say("Citation audit: %s", name)
  MS <- if (all(grepl("\\.docx$", tex, ignore.case = TRUE))) read_docx_ms(tex, bib) else ms_read_tex(tex, bib)
  B <- MS$B; cites <- MS$cites; txt <- MS$txt
  keys_used <- setdiff(unique(unlist(cites$keys)), c("*", ""))
  nocite_all <- grepl("\\\\nocite\\{\\*\\}", txt)
  has_key <- function(k) vapply(cites$keys, function(z) k %in% z, TRUE)

  A1 <- data.frame(key = setdiff(keys_used, c(B$key, MS$bibitems)), stringsAsFactors = FALSE)
  A1$where <- vapply(A1$key, function(k) { r <- cites[has_key(k), , drop = FALSE]
    paste(unique(paste0(r$file, ":", r$line)), collapse = "; ") }, "")
  A2 <- B[!B$key %in% keys_used, c("key", "author", "year", "title"), drop = FALSE]
  ref <- B[B$key %in% keys_used, , drop = FALSE]
  ref$n_cited <- vapply(ref$key, function(k) sum(has_key(k)), 0L)
  A3 <- ref[is.na(ref$doi), c("key", "type", "author", "year", "title", "journal"), drop = FALSE]

  # A4-A7: OpenAlex look-up by DOI
  ref$W <- NA_character_
  online <- FALSE
  chk <- NULL
  if (check_doi && any(!is.na(ref$doi))) {
    cache_file <- cache_file %||% if (!is.null(out_dir)) file.path(out_dir, "openalex_by_doi.rds") else tempfile("sr_doi_", fileext = ".rds")
    dir.create(dirname(cache_file), showWarnings = FALSE, recursive = TRUE)
    C <- tryCatch(oa_lookup_doi(ref$doi[!is.na(ref$doi)], cache_file), error = function(e) {
      say("  OpenAlex not reachable (%s): A4-A7 skipped.", conditionMessage(e)); NULL })
    if (!is.null(C)) {
      online <- TRUE
      chk <- lapply(seq_len(nrow(ref)), function(i) {
        r <- ref[i, ]
        if (is.na(r$doi)) return(NULL)
        w <- C[[r$doi]]
        if (!is_found(w)) return(data.frame(check = "A4", key = r$key, doi = r$doi, detail = r$title %||% ""))
        ref$W[i] <<- W_of(w$id)
        out <- list()
        sim <- title_similarity(r$title, w_title(w))
        if (!is.na(sim) && sim < title_sim_min)
          out[[length(out) + 1]] <- data.frame(check = "A5", key = r$key, doi = r$doi,
                                               detail = sprintf("title: bib '%s' | OpenAlex '%s' | similarity %.2f", r$title, w_title(w), sim))
        yb <- suppressWarnings(as.integer(substr(r$year, 1, 4))); yo <- w_year(w)
        if (!is.na(yb) && !is.na(yo) && abs(yb - yo) > year_tol)
          out[[length(out) + 1]] <- data.frame(check = "A5", key = r$key, doi = r$doi, detail = sprintf("year: bib %s | OpenAlex %s", r$year, yo))
        s_bib <- first_surname_bib(r$author); au <- w_authors(w)
        if (!is.na(s_bib) && nzchar(s_bib) && length(au) && !grepl(s_bib, norm_txt(paste(au, collapse = " ")), fixed = TRUE))
          out[[length(out) + 1]] <- data.frame(check = "A5", key = r$key, doi = r$doi,
                                               detail = sprintf("first author: bib '%s' | OpenAlex '%s'", r$author, paste(utils::head(au, 3), collapse = "; ")))
        if (isTRUE(w$is_retracted))
          out[[length(out) + 1]] <- data.frame(check = "A6", key = r$key, doi = r$doi, detail = w_title(w))
        src <- tolower(w_source(w) %||% "")
        if (identical(w$type, "preprint") || grepl(paste(preprint_sources, collapse = "|"), src) || is.na(w_source(w)))
          out[[length(out) + 1]] <- data.frame(check = "A7", key = r$key, doi = r$doi,
                                               detail = sprintf("type %s | source %s", w$type %||% "?", w_source(w) %||% "none"))
        if (length(out)) do.call(rbind, out) else NULL
      })
    }
  }
  A4_7 <- if (length(chk)) do.call(rbind, chk) else NULL
  if (is.null(A4_7)) A4_7 <- data.frame(check = character(0), key = character(0), doi = character(0), detail = character(0))

  dd <- ref$doi[!is.na(ref$doi)]
  dups <- unique(dd[duplicated(dd)])
  A8 <- data.frame(doi = dups, keys = vapply(dups, function(d) paste(ref$key[ref$doi %in% d], collapse = ", "), ""),
                   stringsAsFactors = FALSE, row.names = NULL)

  lines_all <- MS$lines
  A9 <- data.frame(where = grep(paste(secondary, collapse = "|"), lines_all, ignore.case = TRUE, value = TRUE), stringsAsFactors = FALSE)
  big <- cites$n_keys >= max_cluster
  A10 <- data.frame(file = cites$file[big], line = cites$line[big], n_keys = cites$n_keys[big],
                    keys = vapply(cites$keys[big], paste, "", collapse = ", "), stringsAsFactors = FALSE)
  paras <- strsplit(txt, "\n\\s*\n")[[1]]
  narr <- MS$narr
  A11 <- do.call(rbind, lapply(seq_along(paras), function(i) {
    sents <- unlist(strsplit(gsub("\\s+", " ", paras[i]), "(?<=[.!?])\\s+", perl = TRUE))
    n <- sum(grepl(narr, sents, perl = TRUE))
    if (n >= 3) data.frame(paragraph = i, narrative_openings = n, sentences = length(sents), start = substr(paras[i], 1, 200),
                           stringsAsFactors = FALSE) else NULL
  }))
  if (is.null(A11)) A11 <- data.frame(paragraph = integer(0), narrative_openings = integer(0), sentences = integer(0), start = character(0))
  A12 <- if (length(self_authors)) {
    self <- grepl(paste(self_authors, collapse = "|"), norm_txt(ifelse(is.na(ref$author), "", ref$author)))
    ref[self & is.na(ref$doi), c("key", "author", "year", "title"), drop = FALSE]
  } else ref[0, c("key", "author", "year", "title"), drop = FALSE]
  A13 <- MS$A13

  yrs <- suppressWarnings(as.integer(substr(ref$year, 1, 4)))
  this_year <- as.integer(format(Sys.Date(), "%Y"))
  n4 <- function(code) if (online) sum(A4_7$check == code) else NA_integer_
  summary <- data.frame(document = name, citation_commands = nrow(cites), cited_works = length(keys_used),
                        A1 = nrow(A1), A2 = nrow(A2), nocite_all = nocite_all, A3 = nrow(A3),
                        A4 = n4("A4"), A5 = n4("A5"), A6 = n4("A6"), A7 = n4("A7"),
                        A8 = nrow(A8), A9 = nrow(A9), A10 = nrow(A10), A11 = nrow(A11),
                        A12 = if (length(self_authors)) nrow(A12) else NA_integer_, A13 = nrow(A13),
                        share_doi = if (nrow(ref)) round(mean(!is.na(ref$doi)), 3) else NA_real_,
                        share_5y = if (any(!is.na(yrs))) round(mean(yrs >= this_year - 5, na.rm = TRUE), 3) else NA_real_,
                        share_10y = if (any(!is.na(yrs))) round(mean(yrs >= this_year - 10, na.rm = TRUE), 3) else NA_real_,
                        median_year = if (any(!is.na(yrs))) stats::median(yrs, na.rm = TRUE) else NA_real_,
                        stringsAsFactors = FALSE)
  checks <- list(A1 = A1, A2 = A2, A3 = A3, A4_A7 = A4_7, A8 = A8, A9 = A9, A10 = A10, A11 = A11, A12 = A12, A13 = A13)
  res <- structure(list(name = name, tex = tex, bib = bib, format = MS$format, paras = MS$paras, summary = summary, checks = checks,
                        refs = ref[order(-ref$n_cited), c("key", "author", "year", "title", "journal", "doi", "W", "n_cited")],
                        cites = cites, online = online), class = "sr_audit")
  if (!is.null(out_dir)) audit_write(res, out_dir)
  res
}

audit_write <- function(a, out_dir) {
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  for (k in names(a$checks)) if (nrow(a$checks[[k]])) write_csv_utf8(a$checks[[k]], file.path(out_dir, paste0(k, ".csv")))
  write_csv_utf8(a$refs, file.path(out_dir, "cited_works.csv"))
  write_csv_utf8(a$summary, file.path(out_dir, "summary.csv"))
  s <- a$summary
  val <- function(k) { v <- s[[k]]; if (is.na(v)) "not checked" else as.character(v) }
  L <- c(sprintf("# Citation audit: %s", a$name), "",
         sprintf("%d citation commands, %d cited works; %s with DOI; median year %s; %s from the last 10 years.",
                 s$citation_commands, s$cited_works, if (is.na(s$share_doi)) "-" else sprintf("%.0f%%", 100 * s$share_doi),
                 if (is.na(s$median_year)) "-" else s$median_year, if (is.na(s$share_10y)) "-" else sprintf("%.0f%%", 100 * s$share_10y)),
         "", "| Check | Meaning | Count |", "|---|---|---:|",
         sprintf("| %s | %s | %s |", names(AUDIT_LABELS), AUDIT_LABELS, vapply(names(AUDIT_LABELS), val, "")), "",
         if (isTRUE(s$nocite_all)) "Note: `\\nocite{*}` lists every .bib entry; A2 is then expected." else NULL,
         "Every list is a prompt for checking by the authors, not an error by itself. Files: one CSV per check in this folder.")
  writeLines(L, file.path(out_dir, "AUDIT.md"), useBytes = TRUE)
  invisible(out_dir)
}

#' @export
print.sr_audit <- function(x, ...) {
  s <- x$summary
  cat(sprintf(tr("Citation audit %s: %d citation commands, %d cited works\n"), x$name, s$citation_commands, s$cited_works))
  for (k in names(AUDIT_LABELS)) {
    v <- s[[k]]
    if (!is.na(v) && v > 0) cat(sprintf("  %-4s %-48s %d\n", k, tr(AUDIT_LABELS[[k]]), as.integer(v)))
  }
  if (!x$online) cat(tr("  (A4-A7 not checked: no OpenAlex look-up)\n"))
  invisible(x)
}
