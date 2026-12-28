# The standard 'bibliometrix' report (Aria & Cuccurullo, "Science Mapping Analysis with bibliometrix
# R-package: an example", 2022), sections 1-6, for one or more corpora of a sysrevR project:
#   1  descriptive analysis (biblioAnalysis, summary, plot -> 1a-1e) and most cited references (1f)
#   2  co-citation of references (2a) and of sources (2b)
#   3  historiograph (3)
#   4  keyword co-occurrences (4a) and conceptual structure, MCA (4b)
#   5  thematic map and its clusters (5)
#   6  collaboration of authors (6a), institutions (6b) and countries (6c)
# The data are the bibliometrix data frame built by sr_biblio() (OpenAlex works, convert2df with
# dbsource = "openalex_api"). There the field CR holds the OpenAlex IDs of the cited works, so the most
# cited of them are labelled "AUTHOR I, YEAR, SOURCE" (from the corpus itself, else from OpenAlex, cached
# in <cache_dir>/enrich/openalex_by_id.rds) and CR_SO gets their sources; the historiograph uses the IDs.
# Output: <output_dir>/biblio/report/<CORPUS>/ (file names as in the bibliometrix report).

# Upper-case ASCII text (labels and sources as in Web of Science).
ascii_up <- function(x) toupper(iconv(ifelse(is.na(x), "", as.character(x)), to = "ASCII//TRANSLIT", sub = ""))

# "SURNAME I" from a display name ("Daniel Kahneman" -> "KAHNEMAN D").
wos_short_name <- function(full) {
  p <- strsplit(trimws(ascii_up(full)), "\\s+")[[1]]
  p <- p[nzchar(p)]
  if (!length(p)) return("")
  if (length(p) == 1) return(p)
  paste(p[length(p)], paste(substr(p[-length(p)], 1, 1), collapse = ""))
}

# Lists of cited OpenAlex IDs, one per document of M.
report_refs <- function(M) {
  cr <- if ("CR" %in% names(M)) M$CR else rep(NA_character_, nrow(M))
  lapply(strsplit(ifelse(is.na(cr), "", cr), ";"), function(r) { r <- toupper(W_of(trimws(r))); unique(r[nzchar(r)]) })
}

# Labels "AUTHOR I, YEAR, SOURCE" and sources of the `n` most cited works. Works of the corpus are labelled
# from M; the others from `lookup` (a list of OpenAlex works by ID, or NULL). Unresolved IDs keep the ID.
report_ref_labels <- function(refs, M, n = 2000L, lookup = NULL) {
  tb <- sort(table(unlist(refs)), decreasing = TRUE)
  top <- names(utils::head(tb, n))
  lab <- stats::setNames(top, top); src <- stats::setNames(rep("", length(top)), top)
  Wm <- if ("W" %in% names(M)) toupper(M$W) else character(0)
  i <- match(top, Wm)
  for (k in which(!is.na(i))) {
    r <- M[i[k], ]
    au <- trimws(sub(";.*", "", r$AU %||% ""))
    au <- if (grepl(",", au)) { p <- strsplit(au, ",")[[1]]; paste(trimws(p[1]), substr(trimws(p[2] %||% ""), 1, 1)) } else wos_short_name(au)
    src[k] <- ascii_up(r$SO %||% "")
    lab[k] <- paste(c(ascii_up(au), if (is.na(r$PY %||% NA)) "" else r$PY, src[k]), collapse = ", ")
  }
  if (length(lookup)) for (k in which(is.na(i))) {
    w <- lookup[[top[k]]]
    if (!is_found(w)) next
    a <- w$authorships %||% list()
    au <- if (length(a)) wos_short_name(a[[1]]$author$display_name %||% "") else ""
    src[k] <- ascii_up(w_source(w))
    lab[k] <- paste(c(au, w$publication_year %||% "", ascii_up(src[k])), collapse = ", ")
  }
  # identical labels (same author, year and source) stay distinct
  dup <- duplicated(lab) | duplicated(lab, fromLast = TRUE)
  lab[dup] <- paste0(lab[dup], ", ", top[dup])
  list(label = lab, source = src, counts = tb, top = top)
}

# Row indices of M for each requested corpus: "all", "kept" (intersection records kept by the screening
# that are linked to an OpenAlex work of M) and "blocks" (one corpus per block).
report_corpora <- function(M, cfg, corpus, screening = NULL) {
  out <- list()
  if ("all" %in% corpus) out$ALL <- seq_len(nrow(M))
  if ("kept" %in% corpus) {
    if (is.null(screening)) say("No screening of intersections: corpus 'kept' skipped.")
    else {
      u <- screening$sheet[screening$sheet$decision == 1, , drop = FALSE]
      dM <- clean_doi(if ("DI" %in% names(M)) M$DI else rep(NA, nrow(M)))
      k <- which(toupper(M$W) %in% toupper(W_of(u$id)) | (!is.na(dM) & dM %in% clean_doi(u$doi)))
      say("Corpus 'kept': %s records kept, %s of them linked to OpenAlex (in the report).", fmt_int(nrow(u)), fmt_int(length(k)))
      out$KEPT <- k
    }
  }
  if ("blocks" %in% corpus && "blk" %in% names(M))
    for (b in cfg$blocks) out[[b]] <- which(vapply(strsplit(ifelse(is.na(M$blk), "", M$blk), ";"), function(z) b %in% trimws(z), NA))
  out[lengths(out) > 0]
}

#' Standard bibliometrix report (figures 1a-6c) for the corpus and the kept records
#'
#' Runs the six sections of the bibliometrix report (Aria and Cuccurullo 2022): descriptive analysis,
#' co-citation of references and sources, historiograph, keyword co-occurrences and conceptual structure
#' (MCA), thematic map, and collaboration of authors, institutions and countries. Uses the data frame of
#' [sr_biblio()]; the most cited references are labelled "AUTHOR I, YEAR, SOURCE". Corpora with fewer than
#' `small` documents use the lower thresholds of the bibliometrix example for small collections
#' (`edges.min` 2, `minDegree` 3, `minfreq` 2), recorded in each `log.txt`. Every step that fails is
#' skipped with a message. Needs 'bibliometrix' and 'ggplot2'.
#' @param cfg An `sr_config`.
#' @param b An `sr_biblio` object; `NULL` reads `<output_dir>/biblio/bibliometrix_M.rds`.
#' @param screening Output of [sr_screen()] (needed for `corpus = "kept"`); `NULL` screens again when the
#'   configuration has intersections.
#' @param corpus Any of `"all"` (every document), `"kept"` (intersection records kept by the screening)
#'   and `"blocks"` (one report per block).
#' @param n_refs Number of most cited references to label (and to use in the co-citation networks).
#' @param lookup Look up cited works outside the corpus in OpenAlex for their labels?
#' @param small Corpora below this size use the small-collection thresholds.
#' @return An object of class `sr_biblio_report`: `dir` and a table `corpora` (name, documents, files),
#'   invisible.
#' @examples
#' \dontrun{
#' cfg <- sr_config("sysrev.yml")
#' sr_biblio_report(cfg, corpus = "kept")            # quick: the kept records only
#' sr_biblio_report(cfg, corpus = c("all", "blocks"))
#' }
#' @export
sr_biblio_report <- function(cfg, b = NULL, screening = NULL, corpus = c("all", "kept"), n_refs = 2000L,
                             lookup = TRUE, small = 100L) {
  stopifnot(inherits(cfg, "sr_config"))
  corpus <- match.arg(corpus, c("all", "kept", "blocks"), several.ok = TRUE)
  for (p in c("bibliometrix", "ggplot2"))
    if (!requireNamespace(p, quietly = TRUE)) sr_abort("Package '%s' is needed: install.packages('%s').", p, p)
  d <- sr_dirs(cfg)
  if (!is.null(b)) { stopifnot(inherits(b, "sr_biblio")); M0 <- b$M } else {
    f <- file.path(d$biblio, "bibliometrix_M.rds")
    if (!file.exists(f)) sr_abort("%s not found: run sr_biblio() (or sr_run()) first.", f)
    M0 <- readRDS(f)
  }
  if ("kept" %in% corpus && is.null(screening) && length(cfg$intersections))
    screening <- sr_screen(sr_merge(cfg, write = FALSE), cfg, write = FALSE)

  refs <- report_refs(M0)
  tb <- table(unlist(refs))
  top <- names(utils::head(sort(tb, decreasing = TRUE), n_refs))
  L <- NULL
  if (lookup && length(top)) {
    out <- setdiff(top, toupper(M0$W))
    L <- tryCatch(oa_lookup_ids(out, file.path(d$enrich, "openalex_by_id.rds")), error = function(e) {
      say("  OpenAlex not reachable (%s): cited works outside the corpus keep their IDs.", conditionMessage(e)); NULL })
  }
  RL <- report_ref_labels(refs, M0, n = n_refs, lookup = L)
  say("Cited works: %s distinct; the %s most cited are labelled (%s resolved).",
      fmt_int(length(tb)), fmt_int(length(RL$top)), fmt_int(sum(RL$label != RL$top)))

  root <- file.path(d$biblio, "report")
  dir.create(root, showWarnings = FALSE, recursive = TRUE)
  C <- report_corpora(M0, cfg, corpus, screening)
  rows <- lapply(names(C), function(nm) {
    od <- tryCatch(biblio_report_one(M0[C[[nm]], , drop = FALSE], refs[C[[nm]]], RL, file.path(root, nm), nm, small),
                   error = function(e) { say("  ! %s skipped: %s", nm, conditionMessage(e)); NA_character_ })
    data.frame(corpus = nm, documents = length(C[[nm]]),
               files = if (is.na(od)) 0L else length(list.files(od)), stringsAsFactors = FALSE)
  })
  tab <- if (length(rows)) do.call(rbind, rows) else data.frame(corpus = character(0), documents = integer(0), files = integer(0))
  say("Bibliometrix report (1a-6c) in %s.", root)
  invisible(structure(list(dir = root, corpora = tab), class = "sr_biblio_report"))
}

#' @export
print.sr_biblio_report <- function(x, ...) {
  cat(tr("sysrevR bibliometrix report: "), x$dir, "\n", sep = "")
  print(x$corpora, row.names = FALSE)
  invisible(x)
}

# One corpus: the six sections; returns the output folder.
biblio_report_one <- function(M, refs, RL, od, name, small = 100L) {
  bx <- function(f) getExportedValue("bibliometrix", f)
  dir.create(od, showWarnings = FALSE, recursive = TRUE)
  log <- file(file.path(od, "log.txt"), open = "wt", encoding = "UTF-8")
  # plots that bibliometrix draws on the current device go to a null device (no stray Rplots.pdf)
  grDevices::pdf(NULL); dv <- grDevices::dev.cur()
  on.exit({ close(log); if (dv %in% grDevices::dev.list()) grDevices::dev.off(dv) })
  note <- function(...) { m <- paste0(...); say("%s", m); writeLines(m, log) }
  step <- function(label, expr) tryCatch(expr, error = function(e) note("  ! skipped ", label, ": ", conditionMessage(e)))
  png_base <- function(file, expr, w = 2400, h = 1800) {
    grDevices::png(file, width = w, height = h, res = 220); on.exit(grDevices::dev.off())
    with_seed(2026, force(expr))
  }
  gg <- function(p, file, w = 11, h = 7) if (inherits(p, "ggplot")) ggplot2::ggsave(file, p, width = w, height = h, dpi = 300)
  stat_txt <- function(net, file, k) writeLines(utils::capture.output(summary(bx("networkStat")(net), k = k)), file)

  sm <- nrow(M) < small
  note("==== ", name, ": ", nrow(M), " documents ====")
  if (sm) note("Small corpus (< ", small, "): edges.min 2 (example: 5), minDegree 3 (15), minfreq 2 (4).")
  M_hist <- M
  keep <- function(r) r[r %in% RL$top]
  M$CR <- vapply(refs, function(r) paste(unname(RL$label[keep(r)]), collapse = ";"), "")
  M$CR_SO <- vapply(refs, function(r) { s <- unname(RL$source[keep(r)]); paste(unique(s[nzchar(s)]), collapse = ";") }, "")
  saveRDS(M, file.path(od, "M.rds"))

  note("\n## 1. Descriptive analysis")
  res <- bx("biblioAnalysis")(M, sep = ";")
  writeLines(utils::capture.output(summary(res, k = 10, pause = FALSE, width = 130)), file.path(od, "1_summary.txt"))
  pl <- step("plot(results)", plot(x = res, k = 10, pause = FALSE))
  nm <- c("1a_most_productive_authors", "1b_most_productive_countries", "1c_annual_production",
          "1d_average_citations_per_year", "1e_average_article_citations")
  if (is.list(pl)) for (i in seq_along(pl)) gg(pl[[i]], file.path(od, paste0(nm[min(i, 5)], "_", i, ".png")))
  t1 <- utils::head(sort(table(unlist(refs)), decreasing = TRUE), 20)
  write_csv_utf8(data.frame(reference = unname(ifelse(names(t1) %in% RL$top, RL$label[names(t1)], names(t1))),
                            openalex = names(t1), local_citations = as.integer(t1)),
                 file.path(od, "1f_most_cited_references.csv"))

  em <- if (sm) 2 else 5
  note("\n## 2. Intellectual structure: co-citation (edges.min = ", em, ")")
  step("co-citation of references", {
    net <- bx("biblioNetwork")(M, analysis = "co-citation", network = "references", sep = ";")
    png_base(file.path(od, "2a_cocitation_references.png"),
             bx("networkPlot")(net, n = 50, Title = "Co-Citation Network", type = "fruchterman", size.cex = TRUE,
                               size = 20, remove.multiple = FALSE, labelsize = 1, edgesize = 10, edges.min = em))
  })
  step("co-citation of sources", {
    net <- bx("biblioNetwork")(M, analysis = "co-citation", network = "sources", sep = ";")
    png_base(file.path(od, "2b_cocitation_sources.png"),
             bx("networkPlot")(net, n = 50, Title = "Co-Citation Network", type = "auto", size.cex = TRUE,
                               size = 15, remove.multiple = FALSE, labelsize = 1, edgesize = 10, edges.min = em))
    stat_txt(net, file.path(od, "2b_networkStat_sources.txt"), 10)
  })

  note("\n## 3. Historiograph (direct citations inside the corpus)")
  step("historiograph", {
    h <- bx("histNetwork")(M_hist, sep = ";")
    png_base(file.path(od, "3_historiograph.png"), {
      invisible(utils::capture.output(g <- bx("histPlot")(h, n = min(20, nrow(M_hist)), size = 5, labelsize = 4)))
      if (!is.null(g$g)) print(g$g) }, w = 3000, h = 1800)
    if (!is.null(h$histData)) write_csv_utf8(h$histData, file.path(od, "3_historiograph_LCS_GCS.csv"))
  })

  md <- if (sm) 3 else 15
  note("\n## 4. Conceptual structure: keywords (ID), MCA minDegree = ", md)
  step("keyword co-occurrences", {
    net <- bx("biblioNetwork")(M, analysis = "co-occurrences", network = "keywords", sep = ";")
    png_base(file.path(od, "4a_keyword_cooccurrences.png"),
             bx("networkPlot")(net, normalize = "association", n = 50, Title = "Keyword Co-occurrences",
                               type = "fruchterman", size.cex = TRUE, size = 20, remove.multiple = FALSE, edgesize = 10,
                               labelsize = 5, label.cex = TRUE, label.n = 30, edges.min = 2))
    stat_txt(net, file.path(od, "4a_networkStat_keywords.txt"), 10)
  })
  step("conceptual structure (MCA)", {
    CS <- with_seed(2026, suppressWarnings(bx("conceptualStructure")(M, method = "MCA", field = "ID", minDegree = md,
                                             clust = 5, stemming = FALSE, labelsize = 15, documents = 20, graph = FALSE)))
    for (g in intersect(names(CS), c("graph_terms", "graph_dendogram", "graph_documents_Contrib", "graph_documents_TC")))
      gg(CS[[g]], file.path(od, paste0("4b_MCA_", g, ".png")))
  })

  mf <- if (sm) 2 else 4
  note("\n## 5. Thematic map (minfreq = ", mf, ")")
  step("thematic map", {
    tm <- with_seed(2026, bx("thematicMap")(M, field = "ID", n = 250, minfreq = mf, stemming = FALSE, size = 0.7,
                                            n.labels = 5, repel = TRUE))
    gg(tm$map, file.path(od, "5_thematic_map.png"))
    w <- tm$words[order(tm$words$Cluster, -tm$words$Occurrences), , drop = FALSE]
    write_csv_utf8(do.call(rbind, lapply(split(w, w$Cluster_Label), function(x) utils::head(x, 5))),
                   file.path(od, "5_thematic_clusters.csv"))
  })

  note("\n## 6. Social structure: collaboration")
  step("author collaboration", {
    net <- bx("biblioNetwork")(M, analysis = "collaboration", network = "authors", sep = ";")
    png_base(file.path(od, "6a_collaboration_authors.png"),
             bx("networkPlot")(net, n = 50, Title = "Author collaboration", type = "auto", size = 10, size.cex = TRUE,
                               edgesize = 3, labelsize = 1))
    stat_txt(net, file.path(od, "6a_networkStat.txt"), 15)
  })
  step("institution collaboration", {
    net <- bx("biblioNetwork")(M, analysis = "collaboration", network = "universities", sep = ";")
    png_base(file.path(od, "6b_collaboration_institutions.png"),
             bx("networkPlot")(net, n = 50, Title = "Edu collaboration", type = "auto", size = 4, size.cex = FALSE,
                               edgesize = 3, labelsize = 1))
    stat_txt(net, file.path(od, "6b_networkStat.txt"), 15)
  })
  step("country collaboration", {
    if (!"AU_CO" %in% names(M) || all(is.na(M$AU_CO) | M$AU_CO %in% c("", "NA")))
      M <- bx("metaTagExtraction")(M, Field = "AU_CO", sep = ";")
    net <- bx("biblioNetwork")(M, analysis = "collaboration", network = "countries", sep = ";")
    png_base(file.path(od, "6c_collaboration_countries.png"),
             bx("networkPlot")(net, n = min(dim(net)[1], if (sm) 1000L else 40L), Title = "Country collaboration",
                               type = "circle", size = 10, size.cex = TRUE, edgesize = 1, labelsize = 0.6, cluster = "none"))
    stat_txt(net, file.path(od, "6c_networkStat.txt"), 15)
  })
  note("\nDone: ", od)
  od
}
