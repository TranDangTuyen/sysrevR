# Coverage of the field by the manuscript's references, generalised from Part C of the paper8 scripts
# (04_doi_chieu_luoc_khao.R):
#   C1  citations by section (and by \paragraph inside one section, e.g. the literature review);
#   C2a the most cited works of the corpus (OpenAlex citation counts): cited in the manuscript or not?
#   C2b the works most cited by the corpus itself (local citations, from the OpenAlex reference lists);
#   C2c the most cited works of each block;
#   C2d the included records of each intersection search.
# A work counts as cited when its DOI or OpenAlex ID is in the manuscript's references, or (records
# without DOI) when its title is nearly identical (similarity >= 0.90) to a cited title. The lists of
# works not cited are prompts for the authors, not errors: a paper need not cite every famous work.

# Map every line of the main .tex to its section number and title, and lines inside `label`'s section
# to their \paragraph{} title.
tex_sections <- function(main, label = NULL) {
  lines <- readLines(main, warn = FALSE, encoding = "UTF-8")
  hd <- grep("^\\s*\\\\(sub)?section\\*?\\{", lines)
  title <- sub("^\\s*\\\\(sub)?section\\*?\\{([^}]*)\\}.*$", "\\2", lines[hd])
  level <- ifelse(grepl("^\\s*\\\\subsection", lines[hd]), 2L, 1L)
  starred <- grepl("^\\s*\\\\(sub)?section\\*", lines[hd])
  app <- grep("^\\s*\\\\appendix", lines)[1]
  no <- character(length(hd)); s <- 0; ss <- 0
  for (i in seq_along(hd)) {
    if (!is.na(app) && hd[i] > app) { no[i] <- "Appendix"; next }
    if (starred[i]) { no[i] <- "-"; next }
    if (level[i] == 1) { s <- s + 1; ss <- 0; no[i] <- as.character(s) } else { ss <- ss + 1; no[i] <- paste0(s, ".", ss) }
  }
  sec_of <- function(ln) { j <- max(c(0, which(hd <= ln))); if (j == 0) "Front matter" else paste(no[j], title[j]) }
  para_of <- function(ln) NA_character_
  if (!is.null(label)) {
    st <- grep(paste0("\\\\label\\{", label, "\\}"), lines)[1]
    if (!is.na(st)) {
      en <- min(c(hd[hd > st], length(lines) + 1)) - 1
      pg <- grep("^\\s*\\\\paragraph\\{", lines); pg <- pg[pg > st & pg <= en]
      pt <- sub("^\\s*\\\\paragraph\\{([^}]*)\\}.*$", "\\1", lines[pg])
      para_of <- function(ln) {
        if (ln < st || ln > en) return(NA_character_)
        j <- max(c(0, which(pg <= ln))); if (j == 0) "(opening)" else pt[j]
      }
    }
  }
  input_line <- function(f) {
    stem <- sub("\\.tex$", "", basename(f))
    i <- grep(paste0("\\\\(input|include)\\{[^}]*", stem, "(\\.tex)?\\}"), lines)
    if (length(i)) i[1] else NA_integer_
  }
  list(sec_of = sec_of, para_of = para_of, input_line = input_line, main = basename(main))
}

# Is a work cited in the manuscript? DOI, OpenAlex ID (from the audit's look-up, or a corpus record with
# the same DOI), or a nearly identical title (>= 0.90) for works without DOI.
ms_matcher <- function(audit, m) {
  ref <- audit$refs
  ref_doi <- unique(stats::na.omit(ref$doi))
  ref_W <- unique(c(stats::na.omit(ref$W), m$corpus$W[!is.na(m$corpus$doi) & m$corpus$doi %in% ref_doi]))
  ref_tt <- norm_txt(ifelse(is.na(ref$title), "", ref$title)); ref_tt <- ref_tt[nzchar(ref_tt)]
  in_ms <- function(doi, W, title) {
    hit <- (!is.na(doi) & clean_doi(doi) %in% ref_doi) | (!is.na(W) & W_of(W) %in% ref_W)
    tt <- norm_txt(ifelse(is.na(title), "", title))
    for (i in which(!hit & nzchar(tt))) if (length(ref_tt)) {
      sim <- 1 - as.numeric(utils::adist(tt[i], ref_tt)) / pmax(nchar(tt[i]), nchar(ref_tt))
      hit[i] <- any(sim >= 0.90)
    }
    hit
  }
  list(doi = ref_doi, W = ref_W, in_ms = in_ms)
}

#' Coverage of the field by the manuscript's references
#'
#' Compares the references of a manuscript (from [sr_audit()]) with the merged corpus: citations by
#' section (C1), and whether the most cited works of the corpus (C2a), the works the corpus itself
#' cites most (C2b), the leading works of each block (C2c) and the included intersection records (C2d)
#' are cited.
#' @param cfg The `sr_config`.
#' @param audit An `sr_audit` object (default: the first document of `manuscripts:`, audited without
#'   network look-ups when `check_doi = FALSE`).
#' @param m An `sr_merge` (computed from the cache when `NULL`).
#' @param screening Output of [sr_screen()] (computed when `NULL` and there are intersection searches).
#' @param top_n Works listed in C2a and C2b.
#' @param top_block Works per block in C2c.
#' @param top_x Included records per intersection search in C2d.
#' @param section Section analysed paragraph by paragraph: its LaTeX label (e.g. `"sec:lit"`) or, for a Word
#'   manuscript, words of its heading (e.g. `"Literature"`); default from
#'   `manuscripts: <name>: section:`.
#' @param check_doi Passed to [sr_audit()] when `audit` is `NULL`.
#' @param write Write the tables and `COVERAGE.md` to `<output_dir>/coverage/<document>/`?
#' @return A list of class `sr_coverage` with `by_section`, `by_paragraph`, `global`, `local`,
#'   `blocks`, `intersections` and `summary`.
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' cv <- sr_coverage(cfg, check_doi = FALSE)
#' cv
#' cv$global[, c("title", "cited_by", "in_manuscript")]
#' @export
sr_coverage <- function(cfg, audit = NULL, m = NULL, screening = NULL, top_n = 30L, top_block = 10L, top_x = 20L,
                        section = NULL, check_doi = TRUE, write = TRUE) {
  stopifnot(inherits(cfg, "sr_config"))
  ms_name <- if (length(cfg$manuscripts)) names(cfg$manuscripts)[1] else NULL
  if (is.null(audit)) {
    if (is.null(ms_name)) sr_abort("No `manuscripts:` section in %s.", basename(cfg$path))
    audit <- sr_audit(cfg, check_doi = check_doi)[[1]]
  }
  stopifnot(inherits(audit, "sr_audit"))
  section <- section %||% (if (!is.null(cfg$manuscripts[[audit$name]])) cfg$manuscripts[[audit$name]]$section else NULL)
  m <- m %||% sr_merge(cfg, write = FALSE)
  if (is.null(screening) && length(cfg$intersections) && !is.null(m$intersections)) screening <- sr_screen(m, cfg, write = FALSE)

  ref <- audit$refs
  mt <- ms_matcher(audit, m)
  ref_doi <- mt$doi; ref_W <- mt$W; in_ms <- mt$in_ms

  # C1 citations by section / paragraph
  cites <- audit$cites
  by_section <- by_paragraph <- NULL
  if (nrow(cites)) {
    if (identical(audit$format, "docx")) {
      S <- docx_sections(audit$paras, section); at <- cites$line
    } else {
      S <- tex_sections(audit$tex[1], section)
      at <- ifelse(cites$file == S$main, cites$line, vapply(cites$path, S$input_line, 0L))
    }
    keep <- !is.na(at)
    long <- do.call(rbind, lapply(which(keep), function(i)
      data.frame(key = cites$keys[[i]], section = S$sec_of(at[i]), paragraph = S$para_of(at[i]), stringsAsFactors = FALSE)))
    if (!is.null(long)) {
      long$year <- suppressWarnings(as.integer(substr(audit$refs$year[match(long$key, audit$refs$key)], 1, 4)))
      this_year <- as.integer(format(Sys.Date(), "%Y"))
      summ <- function(d, g) {
        parts <- split(d, factor(d[[g]], levels = unique(d[[g]])))
        do.call(rbind, lapply(names(parts), function(k) { z <- parts[[k]]
          data.frame(group = k, citations = nrow(z), works = length(unique(z$key)),
                     median_year = if (any(!is.na(z$year))) stats::median(z$year, na.rm = TRUE) else NA_real_,
                     share_10y = if (any(!is.na(z$year))) round(mean(z$year >= this_year - 10, na.rm = TRUE), 2) else NA_real_,
                     newest = if (any(!is.na(z$year))) max(z$year, na.rm = TRUE) else NA_integer_, stringsAsFactors = FALSE) }))
      }
      by_section <- summ(long, "section"); names(by_section)[1] <- "section"
      lp <- long[!is.na(long$paragraph), , drop = FALSE]
      if (nrow(lp)) { by_paragraph <- summ(lp, "paragraph"); names(by_paragraph)[1] <- "paragraph" }
    }
  }

  # corpus table with OpenAlex citation counts
  works <- m$works
  C <- m$corpus
  C$cited_by <- vapply(C$W, function(w) as.numeric(works[[w]]$cited_by_count %||% NA), 0)
  C$in_manuscript <- in_ms(C$doi, C$W, C$title)
  cols <- c("W", "doi", "title", "year", "source", "blocks", "dbs", "cited_by", "in_manuscript")

  # C2a global
  global <- utils::head(C[order(-C$cited_by), cols, drop = FALSE], top_n)
  # C2b local: references of the corpus works (OpenAlex referenced_works)
  refs <- unlist(lapply(works[intersect(C$W, names(works))], function(w) W_of(unlist(w$referenced_works %||% list()))))
  local <- NULL
  if (length(refs)) {
    tb <- sort(table(refs), decreasing = TRUE)
    tb <- utils::head(tb, top_n)
    i <- match(names(tb), C$W)
    local <- data.frame(W = names(tb), local_citations = as.integer(tb), title = C$title[i], year = C$year[i],
                        in_corpus = !is.na(i), stringsAsFactors = FALSE)
    local$in_manuscript <- local$W %in% ref_W | (!is.na(i) & C$in_manuscript[i] %in% TRUE)
  }
  # C2c per block
  blocks <- do.call(rbind, lapply(cfg$blocks, function(b) {
    x <- C[grepl(b, ifelse(is.na(C$blocks), "", C$blocks), fixed = TRUE), cols, drop = FALSE]
    x <- utils::head(x[order(-x$cited_by), , drop = FALSE], top_block)
    if (nrow(x)) cbind(block = b, label = cfg$labels[[b]], x, stringsAsFactors = FALSE) else NULL
  }))
  # C2d intersections
  inter <- NULL
  if (!is.null(screening)) {
    X <- screening$hits
    inter <- do.call(rbind, lapply(cfg$intersections, function(q) {
      x <- X[X$query == q & X$decision == 1, , drop = FALSE]
      x <- utils::head(x[order(-x$cited_by), , drop = FALSE], top_x)
      if (!nrow(x)) return(NULL)
      data.frame(query = q, label = cfg$labels[[q]], id = x$id, title = x$title, year = x$year, type = x$type,
                 cited_by = x$cited_by, dbs = x$dbs, in_manuscript = in_ms(x$doi, x$id, x$title), stringsAsFactors = FALSE)
    }))
  }
  frac <- function(d) if (is.null(d) || !nrow(d)) NA_character_ else sprintf("%d/%d", sum(d$in_manuscript), nrow(d))
  summary <- data.frame(document = audit$name, cited_works = nrow(ref), with_doi = length(ref_doi),
                        global = frac(global), local = frac(local), blocks = frac(blocks), intersections = frac(inter),
                        stringsAsFactors = FALSE)
  res <- structure(list(name = audit$name, by_section = by_section, by_paragraph = by_paragraph, global = global,
                        local = local, blocks = blocks, intersections = inter, summary = summary,
                        top = c(n = top_n, block = top_block, x = top_x)), class = "sr_coverage")
  if (write) coverage_write(res, cfg)
  res
}

coverage_write <- function(cv, cfg) {
  od <- file.path(cfg$output_dir, "coverage", cv$name)
  dir.create(od, showWarnings = FALSE, recursive = TRUE)
  for (k in c("by_section", "by_paragraph", "global", "local", "blocks", "intersections", "summary"))
    if (!is.null(cv[[k]]) && nrow(cv[[k]])) write_csv_utf8(cv[[k]], file.path(od, paste0(k, ".csv")))
  s <- cv$summary
  tab <- function(d, first) if (is.null(d) || !nrow(d)) "(none)" else
    c(sprintf("| %s | Citations | Works | Median year | Share <= 10 years | Newest |", first), "|---|---:|---:|---:|---:|---:|",
      sprintf("| %s | %d | %d | %s | %s | %s |", d[[1]], d$citations, d$works, d$median_year, d$share_10y, d$newest))
  miss <- cv$global[!cv$global$in_manuscript, , drop = FALSE]
  L <- c(sprintf("# Coverage of the field: %s", cv$name), "",
         sprintf("References cited: %d (%d with DOI).", s$cited_works, s$with_doi), "",
         "## C1. Citations by section", "", tab(cv$by_section, "Section"), "",
         if (!is.null(cv$by_paragraph)) c("### Paragraphs of the analysed section", "", tab(cv$by_paragraph, "Paragraph"), "") else NULL,
         "## C2. Are the most cited works of the field cited?", "",
         sprintf("- (a) %d most cited works of the corpus (OpenAlex counts): %s cited.", cv$top[["n"]], s$global),
         sprintf("- (b) works most cited by the corpus itself: %s cited.", s$local),
         sprintf("- (c) %d leading works per block: %s cited.", cv$top[["block"]], s$blocks),
         sprintf("- (d) included intersection records: %s cited.", s$intersections), "",
         "### Highly cited works not cited (prompts, not errors)", "",
         if (nrow(miss)) sprintf("- %s (%s), %s citations; blocks %s; %s", miss$title, miss$year, miss$cited_by, miss$blocks,
                                 ifelse(is.na(miss$doi), miss$W, paste0("doi:", miss$doi))) else "- (none)", "",
         "Matching: DOI, OpenAlex ID, or a nearly identical title (>= 0.90) for records without DOI.")
  writeLines(L, file.path(od, "COVERAGE.md"), useBytes = TRUE)
  invisible(od)
}

#' @export
print.sr_coverage <- function(x, ...) {
  s <- x$summary
  cat(sprintf(tr("Coverage of the field by %s (%d cited works)\n"), x$name, s$cited_works))
  cat(sprintf(tr("  most cited works of the corpus cited: %s; locally most cited: %s; per block: %s; intersections: %s\n"),
              s$global, s$local, s$blocks, s$intersections))
  invisible(x)
}
