# Citation worksheet (v1.1): which mapped works could the manuscript still cite?
# sr_cite_sheet() lists the included intersection records (all of them, or the most cited per search) and,
# optionally, the most cited works of each block; it marks the works the manuscript already cites (same
# matcher as sr_coverage(): DOI, OpenAlex ID or a nearly identical title), shows optional suggestions
# (e.g. a proposal prepared by an assistant: shown, never applied) and leaves a decision column for the
# authors ("cite" or "skip"). sr_cite_apply() turns the "cite" rows into BibTeX entries for the manuscript.

CITE_YES <- c("cite", "yes", "y", "1", "x", "trich")
CITE_NO <- c("skip", "no", "n", "0", "khong")
CITE_TYPED <- c("decision", "note", "suggestion", "suggestion_note")

cite_file <- function(cfg, name, format) file.path(cfg$output_dir, "coverage", name, paste0("cite_sheet.", format))

# top_x: one number for every intersection search, or a named vector (search names and/or "default").
per_query_top <- function(top_x, queries) {
  top_x <- unlist(top_x)
  if (!length(top_x)) top_x <- 20
  if (is.null(names(top_x)) || all(!nzchar(names(top_x))))
    return(stats::setNames(rep(as.numeric(top_x[1]), length(queries)), queries))
  def <- if ("default" %in% names(top_x)) as.numeric(top_x[["default"]]) else 20
  unk <- setdiff(names(top_x), c(queries, "default"))
  if (length(unk)) sr_abort("top_x: unknown intersection search(es) %s.", paste(unk, collapse = ", "))
  out <- stats::setNames(rep(def, length(queries)), queries)
  k <- intersect(names(top_x), queries)
  out[k] <- as.numeric(top_x[k])
  out
}

cite_read <- function(file) {
  if (grepl("\\.xlsx$", file, ignore.case = TRUE)) {
    if (!requireNamespace("openxlsx", quietly = TRUE))
      sr_abort("Reading %s needs the package 'openxlsx': install.packages(\"openxlsx\").", basename(file))
    x <- openxlsx::read.xlsx(file, sheet = 1, colNames = TRUE, check.names = FALSE)
    x[] <- lapply(x, function(v) { v <- as.character(v); v[is.na(v)] <- ""; v })
    return(x)
  }
  read_csv_any(file)
}

cite_write <- function(w, file, format) {
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  if (format == "xlsx" && !requireNamespace("openxlsx", quietly = TRUE)) {
    file <- sub("\\.xlsx$", ".csv", file)
    say("Package 'openxlsx' not installed: worksheet written as CSV (%s).", file)
    format <- "csv"
  }
  if (format == "csv") { write_csv_bom(w, file); return(file) }
  n <- nrow(w); j <- match("decision", names(w))
  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "cite")
  openxlsx::addWorksheet(wb, "lists", visible = FALSE)
  openxlsx::writeData(wb, "lists", data.frame(decision = c("cite", "skip")), colNames = FALSE)
  openxlsx::writeData(wb, "cite", w, withFilter = TRUE)
  openxlsx::addStyle(wb, "cite", openxlsx::createStyle(textDecoration = "bold", fgFill = "#DDDDDD"),
                     rows = 1, cols = seq_along(w), gridExpand = TRUE)
  if (n) {
    openxlsx::dataValidation(wb, "cite", cols = j, rows = 2:(n + 1), type = "list", value = "'lists'!$A$1:$A$2")
    openxlsx::addStyle(wb, "cite", openxlsx::createStyle(fgFill = "#FFF2CC"), rows = 2:(n + 1), cols = j, gridExpand = TRUE)
    done <- which(w$in_manuscript %in% c(TRUE, "TRUE")) + 1L
    if (length(done)) openxlsx::addStyle(wb, "cite", openxlsx::createStyle(fontColour = "#808080"), rows = done,
                                         cols = seq_along(w), gridExpand = TRUE, stack = TRUE)
  }
  wide <- match(c("title", "origin_label", "suggestion_note", "note"), names(w))
  openxlsx::setColWidths(wb, "cite", cols = wide[!is.na(wide)], widths = c(70, 30, 40, 30)[!is.na(wide)])
  openxlsx::freezePane(wb, "cite", firstRow = TRUE)
  openxlsx::saveWorkbook(wb, file, overwrite = TRUE)
  file
}

#' Worksheet of mapped works the manuscript could still cite
#'
#' Lists the included intersection records (every record of a search, or the most cited ones) and,
#' optionally, the most cited works of each block, one row per work. Works the manuscript already cites
#' are marked (`in_manuscript`, same matching as [sr_coverage()]: DOI, OpenAlex ID or a nearly identical
#' title). Optional suggestions (for example a proposal prepared by an assistant) are shown in their own
#' columns and never applied. The authors fill `decision` with `cite` or `skip`; decisions and notes
#' already typed in an existing worksheet are kept when it is written again. Apply the decisions with
#' [sr_cite_apply()].
#' @param cfg The `sr_config`.
#' @param audit An `sr_audit` object (default: the first document of `manuscripts:`).
#' @param m An `sr_merge` (computed from the cache when `NULL`).
#' @param screening Output of [sr_screen()] (computed when `NULL`).
#' @param top_x Included records per intersection search: one number (`Inf` = all) or a named vector,
#'   e.g. `c(X_cpt_rl = Inf, default = 20)`.
#' @param top_block Most cited corpus works per block to add (0 = none).
#' @param suggestions Optional data frame with `id` (OpenAlex ID, `doi:...` key or DOI), `suggestion`
#'   and optionally `reason`.
#' @param file Output file (default `<output_dir>/coverage/<document>/cite_sheet.xlsx`).
#' @param format `"xlsx"` (needs the package 'openxlsx'; a drop-down list in the decision column) or `"csv"`.
#' @param check_doi Passed to [sr_audit()] when `audit` is `NULL`.
#' @return The worksheet as a data frame (invisible); its path is in `attr(, "file")`.
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' w <- sr_cite_sheet(cfg, top_x = Inf, format = "csv", check_doi = FALSE)
#' w[, c("origin", "title", "in_manuscript", "decision")]
#' @export
sr_cite_sheet <- function(cfg, audit = NULL, m = NULL, screening = NULL, top_x = 20, top_block = 0L,
                          suggestions = NULL, file = NULL, format = c("xlsx", "csv"), check_doi = TRUE) {
  stopifnot(inherits(cfg, "sr_config"))
  format <- match.arg(format)
  if (is.null(audit)) {
    if (!length(cfg$manuscripts)) sr_abort("No `manuscripts:` section in %s.", basename(cfg$path))
    a <- sr_audit(cfg, check_doi = check_doi)
    if (!length(a)) sr_abort("The citation audit of the manuscript failed; see the messages above.")
    audit <- a[[1]]
  }
  stopifnot(inherits(audit, "sr_audit"))
  m <- m %||% sr_merge(cfg, write = FALSE)
  if (is.null(screening) && length(cfg$intersections) && !is.null(m$intersections)) screening <- sr_screen(m, cfg, write = FALSE)
  in_ms <- ms_matcher(audit, m)$in_ms
  num <- function(v) { v <- suppressWarnings(as.numeric(v)); ifelse(is.na(v), -1, v) }

  rows <- list()
  if (!is.null(screening) && length(cfg$intersections)) {
    X <- screening$hits
    top <- per_query_top(top_x, cfg$intersections)
    for (q in cfg$intersections) {
      x <- X[X$query == q & X$decision == 1, , drop = FALSE]
      if (!nrow(x)) next
      x <- x[order(-num(x$cited_by), -num(x$year)), , drop = FALSE]
      if (is.finite(top[[q]])) x <- utils::head(x, max(0, top[[q]]))
      if (nrow(x)) rows[[length(rows) + 1]] <- data.frame(
        id = x$id, origin = q, title = x$title, year = x$year, source = x$source, type = x$type, dbs = x$dbs,
        doi = x$doi, cited_by = x$cited_by, stringsAsFactors = FALSE)
    }
  }
  if (top_block > 0 && !is.null(m$corpus) && nrow(m$corpus)) {
    C <- m$corpus
    C$cited_by <- vapply(C$W, function(w) as.numeric(m$works[[w]]$cited_by_count %||% NA), 0)
    for (b in cfg$blocks) {
      x <- C[grepl(b, ifelse(is.na(C$blocks), "", C$blocks), fixed = TRUE), , drop = FALSE]
      x <- utils::head(x[order(-num(x$cited_by)), , drop = FALSE], top_block)
      if (nrow(x)) rows[[length(rows) + 1]] <- data.frame(
        id = x$W, origin = b, title = x$title, year = x$year, source = x$source, type = NA_character_, dbs = x$dbs,
        doi = x$doi, cited_by = x$cited_by, stringsAsFactors = FALSE)
    }
  }
  if (!length(rows)) sr_abort("Nothing to list: no included intersection record and top_block = 0.")
  w <- do.call(rbind, rows)
  key <- W_of(w$id)
  orig <- vapply(split(w$origin, factor(key, levels = unique(key))), function(v) paste(unique(v), collapse = ";"), "")
  w <- w[!duplicated(key), , drop = FALSE]
  w$origin <- unname(orig[W_of(w$id)])
  w$origin_label <- vapply(strsplit(w$origin, ";", fixed = TRUE),
                           function(o) paste(vapply(o, function(k) as.character(cfg$labels[[k]] %||% k), ""), collapse = "; "), "")
  w$in_manuscript <- in_ms(w$doi, w$id, w$title)
  w$suggestion <- ""; w$suggestion_note <- ""
  if (!is.null(suggestions)) {
    if (!all(c("id", "suggestion") %in% names(suggestions))) sr_abort("`suggestions` needs columns id and suggestion.")
    sid <- W_of(as.character(suggestions$id))
    i <- match(W_of(w$id), sid)
    j <- match(clean_doi(w$doi), clean_doi(sub("^doi:", "", sid)), incomparables = NA)
    i[is.na(i) & !is.na(w$doi)] <- j[is.na(i) & !is.na(w$doi)]
    w$suggestion[!is.na(i)] <- as.character(suggestions$suggestion[i[!is.na(i)]])
    if ("reason" %in% names(suggestions)) w$suggestion_note[!is.na(i)] <- as.character(suggestions$reason[i[!is.na(i)]])
  }
  w$decision <- ""; w$note <- ""
  cols <- c("id", "origin", "origin_label", "year", "title", "source", "type", "dbs", "doi", "cited_by",
            "in_manuscript", "suggestion", "suggestion_note", "decision", "note")
  w <- w[, cols, drop = FALSE]
  w[] <- lapply(w, function(v) { if (is.logical(v)) return(v); v <- as.character(v); v[is.na(v)] <- ""; v })

  file <- file %||% cite_file(cfg, audit$name, format)
  old_f <- c(file, sub("\\.(xlsx|csv)$", ".csv", file), sub("\\.(xlsx|csv)$", ".xlsx", file))
  old_f <- old_f[file.exists(old_f)][1]
  if (!is.na(old_f)) {                                  # keep what the authors typed
    old <- cite_read(old_f)
    i <- match(W_of(w$id), W_of(old$id))
    for (cn in intersect(CITE_TYPED, names(old))) {
      v <- old[[cn]][i]; ok <- !is.na(i) & nzchar(ifelse(is.na(v), "", v))
      w[[cn]][ok] <- v[ok]
    }
    say("Worksheet updated; %d decisions already typed were kept.", as.integer(sum(nzchar(w$decision))))
  }
  w <- w[order(w$in_manuscript, !nzchar(w$suggestion), w$suggestion, -num(w$cited_by)), , drop = FALSE]
  rownames(w) <- NULL
  file <- cite_write(w, file, format)
  say("Citation worksheet: %s (%d works, %d already cited). Fill `decision` with cite or skip, then run sr_cite_apply().",
      file, nrow(w), as.integer(sum(w$in_manuscript)))
  attr(w, "file") <- file
  invisible(w)
}

#' BibTeX entries for the works the authors chose to cite
#'
#' Reads the worksheet of [sr_cite_sheet()] and writes a BibTeX file with the works marked `cite` that the
#' manuscript does not cite yet. Works with an OpenAlex record get its metadata (authors, journal, volume,
#' pages, DOI); the others keep the fields of the database that returned them. Works whose DOI is
#' already in the manuscript's `.bib` are not written again: their existing keys are listed instead. New
#' keys never repeat a key of the manuscript's `.bib`. Check every entry before pasting it into the
#' manuscript's `.bib`.
#' @param cfg The `sr_config`.
#' @param file The worksheet (default: `cite_sheet.xlsx`, else `cite_sheet.csv`, of the first manuscript).
#' @param out Output `.bib` file (default `cite_new.bib` next to the worksheet).
#' @param m An `sr_merge` (computed from the cache when `NULL`).
#' @param bib The manuscript's `.bib` file(s) (default: from `manuscripts:` in sysrev.yml).
#' @param dry_run Report without writing the `.bib` file?
#' @return A data frame (invisible) of the chosen works with `key` (new or existing) and `status`
#'   (`new` or `already_in_bib`); the path of the `.bib` file is in `attr(, "file")`.
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' w <- sr_cite_sheet(cfg, top_x = Inf, format = "csv", check_doi = FALSE)
#' w$decision[!w$in_manuscript][1] <- "cite"
#' write.csv(w, attr(w, "file"), row.names = FALSE)
#' r <- sr_cite_apply(cfg, file = attr(w, "file"))
#' r[, c("key", "status", "title")]
#' @export
sr_cite_apply <- function(cfg, file = NULL, out = NULL, m = NULL, bib = NULL, dry_run = FALSE) {
  stopifnot(inherits(cfg, "sr_config"))
  name <- if (length(cfg$manuscripts)) names(cfg$manuscripts)[1] else "manuscript"
  if (is.null(file)) {
    file <- cite_file(cfg, name, "xlsx")
    if (!file.exists(file)) file <- cite_file(cfg, name, "csv")
  }
  if (!file.exists(file)) sr_abort("Worksheet not found: %s (write it with sr_cite_sheet()).", file)
  w <- cite_read(file)
  if (!all(c("id", "decision") %in% names(w))) sr_abort("%s needs columns id and decision.", basename(file))
  d <- tolower(trimws(w$decision))
  bad <- !d %in% c("", CITE_YES, CITE_NO)
  if (any(bad)) sr_abort("Unknown decision(s) in %s: %s (use cite or skip).", basename(file),
                         paste(utils::head(unique(w$decision[bad]), 5), collapse = ", "))
  already <- toupper(as.character(w$in_manuscript %||% rep("", nrow(w)))) %in% c("TRUE", "1")
  pick <- d %in% CITE_YES & !already
  say("Worksheet %s: %d to cite, %d skipped, %d undecided, %d already cited.", basename(file),
      as.integer(sum(pick)), as.integer(sum(d %in% CITE_NO)), as.integer(sum(!nzchar(d) & !already)), as.integer(sum(already)))
  if (!any(pick)) { say("No new work to cite."); return(invisible(NULL)) }

  sel <- w[pick, , drop = FALSE]
  bib <- bib %||% (if (length(cfg$manuscripts)) expand_paths(cfg$manuscripts[[1]]$bib, cfg$dir) else character(0))
  B <- read_bib(bib)
  doi_sel <- clean_doi(ifelse(nzchar(sel$doi), sel$doi, NA))
  k_old <- B$key[match(doi_sel, B$doi, incomparables = NA)]
  sel$status <- ifelse(!is.na(k_old) & !is.na(doi_sel), "already_in_bib", "new")
  sel$key <- ifelse(sel$status == "already_in_bib", k_old, "")
  if (any(sel$status == "already_in_bib"))
    say("  %d chosen works are already in the .bib (only the \\cite is missing): %s", as.integer(sum(sel$status == "already_in_bib")),
        paste(sel$key[sel$status == "already_in_bib"], collapse = ", "))
  new <- sel$status == "new"
  out <- out %||% file.path(dirname(file), "cite_new.bib")
  if (any(new)) {
    m <- m %||% sr_merge(cfg, write = FALSE)
    fb <- data.frame(title = sel$title[new], year = suppressWarnings(as.integer(sel$year[new])), source = sel$source[new],
                     doi = ifelse(nzchar(sel$doi[new]), sel$doi[new], NA_character_), dbs = sel$dbs[new], stringsAsFactors = FALSE)
    rows <- export_rows(sel$id[new], m, fb)
    sel$key[new] <- bib_key(rows, taken = B$key)
    if (!dry_run) {
      dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
      write_bib(rows, out, note = "added with sr_cite_apply(); check before use", keys = sel$key[new])
      say("Wrote %d BibTeX entries to %s. Check them, paste them into the manuscript's .bib and cite: %s",
          as.integer(sum(new)), out, paste(sel$key[new], collapse = ", "))
      n_db <- sum(vapply(rows, function(r) !identical(r$metadata, "OpenAlex"), TRUE))
      if (n_db) say("  %d entries carry metadata from Web of Science, Scopus or imported files: complete them from the publisher's page.", as.integer(n_db))
    }
  }
  res <- sel[, intersect(c("key", "status", "id", "doi", "year", "title", "origin"), names(sel)), drop = FALSE]
  rownames(res) <- NULL
  attr(res, "file") <- if (any(new) && !dry_run) out else NA_character_
  invisible(res)
}
