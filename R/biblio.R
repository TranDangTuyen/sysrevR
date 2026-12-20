# Bibliometric description of the merged corpus (generalised from the paper8 script 05_dinh_vi_bang_bai.R).
# The corpus records are the OpenAlex works linked by sr_merge(); bibliometrix reads them with
# convert2df(dbsource = "openalex_api"), exactly as in paper8, so the numbers are comparable.
#   records.csv              one row per record: year, citations, source, first author, countries, blocks, databases
#   block_profiles.csv       per block: N, median year, % published since recent_year, median citations, top source
#   block_citation_flows.csv citations from records of a block (row) to records of a block (column), inside the corpus
#   block_reference_jaccard.csv  overlap of the reference lists of two blocks (Jaccard)
#   intersection_summary.csv per intersection search: hits, included, first year, included since recent_year
#   mentions.csv             (optional) share of a block's records whose title/abstract/keywords match each pattern
#   keyword_clusters.csv, thematic_clusters.csv, keywords.pdf, thematic.pdf   (bibliometrix maps; descriptive only)

safely <- function(label, expr) tryCatch(expr, error = function(e) {
  say("  %s skipped: %s", "  bỏ qua %s: %s", label, conditionMessage(e)); NULL })

# Source names in title case, keeping common acronyms.
src_case <- function(x) vapply(strsplit(tolower(ifelse(is.na(x), "", x)), " "), function(w) {
  if (!length(w)) return("")
  small <- c("and", "of", "the", "in", "on", "for", "to", "de")
  keep_up <- c(ieee = "IEEE", acm = "ACM", ssrn = "SSRN", arxiv = "arXiv", aaai = "AAAI")
  w <- ifelse(w %in% names(keep_up), keep_up[w], ifelse(w %in% small, w, paste0(toupper(substr(w, 1, 1)), substring(w, 2))))
  w[1] <- paste0(toupper(substr(w[1], 1, 1)), substring(w[1], 2)); paste(w, collapse = " ")
}, "")

#' Bibliometric description of the merged corpus
#'
#' Needs the 'bibliometrix' package. Keyword network and thematic map are descriptive and skipped (with a
#' message) when bibliometrix cannot build them.
#' @param m An `sr_merge` object.
#' @param cfg The `sr_config`.
#' @param screening Output of [sr_screen()] (for the intersection summary); computed when `NULL`.
#' @param maps Build the keyword network and thematic map?
#' @param write Write the files to `<output_dir>/biblio/`?
#' @return An object of class `sr_biblio` with `M` (bibliometrix data frame), `records`, `profiles`,
#'   `flows`, `jaccard`, `xsum`, `mentions` and `numbers` (named values used by [sr_latex()]).
#' @export
sr_biblio <- function(m, cfg, screening = NULL, maps = TRUE, write = TRUE) {
  stopifnot(inherits(m, "sr_merge"))
  if (!requireNamespace("bibliometrix", quietly = TRUE))
    sr_abort("Package 'bibliometrix' is needed: install.packages('bibliometrix').",
             "Cần gói 'bibliometrix': install.packages('bibliometrix').")
  d <- sr_dirs(cfg)
  bp <- cfg$biblio
  B <- cfg$blocks
  lab <- cfg$labels[B]

  # bibliometrix reads a saved list of OpenAlex works (object `works`), as in paper8
  f_works <- file.path(d$biblio, "works.RData")
  works <- unname(m$works)
  save(works, file = f_works)
  M <- suppressWarnings(bibliometrix::convert2df(file = f_works, dbsource = "openalex_api", format = "api"))
  M <- M[!is.na(M$PY), , drop = FALSE]
  idcol <- if ("id_oa" %in% names(M)) M$id_oa else M$UT
  M$W <- toupper(W_of(idcol))
  key <- toupper(m$corpus$W)
  M$blk <- unname(stats::setNames(m$corpus$blocks, key)[M$W])
  M$dbs <- unname(stats::setNames(m$corpus$dbs, key)[M$W])
  say("bibliometrix data frame: %s documents (%s dropped without year).", "bibliometrix: %s tài liệu (%s bị bỏ vì thiếu năm).",
      fmt_int(nrow(M)), fmt_int(length(works) - nrow(M)))

  col <- function(f) if (f %in% names(M)) M[[f]] else rep(NA, nrow(M))
  rec <- data.frame(id = M$W, year = M$PY, cited_by = M$TC, source = col("SO"), title = col("TI"),
                    first_author = trimws(sub(";.*", "", col("AU"))), au1_country = col("AU1_CO"),
                    countries = col("AU_CO"), blocks = M$blk, dbs = M$dbs,
                    has_abstract = as.integer(nchar(ifelse(is.na(col("AB")), "", col("AB"))) > 50),
                    author_keywords = col("DE"), doi = col("DI"), stringsAsFactors = FALSE)
  in_blk <- function(b) grepl(b, ifelse(is.na(M$blk), "", M$blk), fixed = TRUE)

  top_source <- function(so) {
    so <- so[!is.na(so) & nzchar(so)]
    if (!length(so)) return("--")
    src_case(names(sort(table(so), decreasing = TRUE))[1])
  }
  prof <- do.call(rbind, lapply(B, function(b) {
    x <- M[in_blk(b), , drop = FALSE]
    data.frame(block = b, label = lab[[b]], n = nrow(x), med_year = stats::median(x$PY),
               recent = 100 * mean(x$PY >= bp$recent_year), med_tc = stats::median(x$TC),
               top_src = top_source(x$SO), stringsAsFactors = FALSE)
  }))

  # citation bridges inside the corpus (CR holds the OpenAlex IDs of the references)
  refs_of <- lapply(strsplit(ifelse(is.na(col("CR")), "", col("CR")), ";"), function(r) toupper(trimws(r[nzchar(trimws(r))])))
  w2b <- stats::setNames(M$blk, M$W)
  nb <- length(B)
  flow <- matrix(0L, nb, nb, dimnames = list(B, B))
  cites_blk <- matrix(FALSE, nrow(M), nb, dimnames = list(NULL, B))
  for (i in seq_len(nrow(M))) {
    hit <- w2b[refs_of[[i]]]; hit <- hit[!is.na(hit)]
    for (h in hit) for (b in strsplit(h, ";")[[1]]) if (b %in% B) cites_blk[i, b] <- TRUE
    if (is.na(M$blk[i])) next
    for (a in strsplit(M$blk[i], ";")[[1]]) for (h in hit) for (b in strsplit(h, ";")[[1]])
      if (a %in% B && b %in% B) flow[a, b] <- flow[a, b] + 1L
  }
  bridge <- outer(B, B, Vectorize(function(from, to) 100 * mean(cites_blk[in_blk(from), to])))
  dimnames(bridge) <- list(B, B)
  ref_sets <- lapply(B, function(b) unique(unlist(refs_of[in_blk(b)])))
  jac <- outer(seq_len(nb), seq_len(nb), Vectorize(function(i, j)
    length(intersect(ref_sets[[i]], ref_sets[[j]])) / max(1, length(union(ref_sets[[i]], ref_sets[[j]])))))
  dimnames(jac) <- list(B, B)

  # intersections
  xsum <- NULL
  if (length(cfg$intersections) && !is.null(m$intersections)) {
    if (is.null(screening)) screening <- sr_screen(m, cfg, write = write)
    X <- screening$hits
    xsum <- do.call(rbind, lapply(cfg$intersections, function(q) {
      z <- X[X$query == q, , drop = FALSE]; f <- z[z$decision == 1, , drop = FALSE]
      data.frame(query = q, label = cfg$labels[[q]], n = nrow(z), included = nrow(f),
                 first = if (nrow(f)) min(f$year, na.rm = TRUE) else NA,
                 recent = sum(f$year >= bp$recent_year, na.rm = TRUE),
                 last2 = sum(f$year >= as.integer(substr(m$meta$retrieved, 1, 4)) - 1L, na.rm = TRUE),
                 stringsAsFactors = FALSE)
    }))
  }

  # optional mentions (title, abstract, keywords)
  men <- NULL
  if (!is.null(cfg$mentions)) {
    mt <- cfg$mentions
    txt <- toupper(paste(col("TI"), col("AB"), col("DE")))
    sel <- in_blk(mt$block)
    men <- data.frame(item = names(mt$pattern), label = unname(mt$term_label[names(mt$pattern)]),
                      pct = vapply(mt$pattern, function(p) 100 * mean(grepl(p, txt[sel], ignore.case = TRUE, perl = TRUE)), 0),
                      pct_recent = vapply(mt$pattern, function(p)
                        100 * mean(grepl(p, txt[sel & M$PY >= bp$recent_year], ignore.case = TRUE, perl = TRUE)), 0),
                      stringsAsFactors = FALSE, row.names = NULL)
  }

  n_local <- sum(flow); jo <- jac; diag(jo) <- NA
  numbers <- list(retrieved = m$meta$retrieved, docs = nrow(M), multi_block = sum(grepl(";", m$corpus$blocks)),
                  local_cites = n_local, within_pct = if (n_local) 100 * sum(diag(flow)) / n_local else NA,
                  jaccard_max = if (nb > 1) max(jo, na.rm = TRUE) else NA)
  res <- structure(list(M = M, records = rec, profiles = prof, flows = flow, bridge = bridge, jaccard = jac,
                        xsum = xsum, mentions = men, numbers = numbers, kw_field = NA_character_, dir = d$biblio),
                   class = "sr_biblio")

  if (write) {
    write_csv_utf8(rec, file.path(d$biblio, "records.csv"))
    write_csv_utf8(prof, file.path(d$biblio, "block_profiles.csv"))
    utils::write.csv(as.data.frame(flow), file.path(d$biblio, "block_citation_flows.csv"))
    utils::write.csv(as.data.frame(bridge), file.path(d$biblio, "block_citation_bridges_pct.csv"))
    utils::write.csv(as.data.frame(jac), file.path(d$biblio, "block_reference_jaccard.csv"))
    if (!is.null(xsum)) write_csv_utf8(xsum, file.path(d$biblio, "intersection_summary.csv"))
    if (!is.null(men)) write_csv_utf8(men, file.path(d$biblio, "mentions.csv"))
    saveRDS(M, file.path(d$biblio, "bibliometrix_M.rds"))
  }

  if (maps) {
    kw <- if ("DE" %in% names(M) && mean(!is.na(M$DE) & nchar(M$DE) > 0) > 0.3) "author_keywords" else "keywords"
    res$kw_field <- kw
    safely("keyword network", {
      net <- bibliometrix::biblioNetwork(M, analysis = "co-occurrences", network = kw, sep = ";")
      grDevices::pdf(file.path(d$biblio, "keywords.pdf"), width = 7.5, height = 6)
      graphics::par(mar = c(0.5, 1, 0.5, 3), xpd = NA)
      set.seed(2026)
      np <- tryCatch(bibliometrix::networkPlot(net, normalize = "association", n = bp$keywords_n, type = "fruchterman",
                                               cluster = "louvain", Title = "", labelsize = 0.8, label.cex = TRUE,
                                               size.cex = TRUE, edgesize = 2, community.repulsion = 0.8,
                                               remove.isolates = TRUE, verbose = TRUE), finally = grDevices::dev.off())
      res$network <- net
      if (!is.null(np$cluster_res)) write_csv_utf8(np$cluster_res, file.path(d$biblio, "keyword_clusters.csv"))
    })
    safely("thematic map", {
      tm <- bibliometrix::thematicMap(M, field = if (kw == "author_keywords") "DE" else "ID", n = bp$thematic_n,
                                      minfreq = bp$thematic_minfreq, stemming = FALSE, size = 0.5, n.labels = 3, repel = TRUE)
      res$thematic <- tm
      if (requireNamespace("ggplot2", quietly = TRUE))
        ggplot2::ggsave(file.path(d$biblio, "thematic.pdf"), tm$map + ggplot2::theme(text = ggplot2::element_text(size = 8)),
                        width = 6.5, height = 4.8)
      write_csv_utf8(tm$clusters, file.path(d$biblio, "thematic_clusters.csv"))
    })
  }
  res
}

#' @export
print.sr_biblio <- function(x, ...) {
  cat(tr("sysrevR bibliometric description: ", "Mô tả trắc lượng thư mục sysrevR: "), fmt_int(nrow(x$M)), tr(" documents\n", " tài liệu\n"), sep = "")
  print(x$profiles[, c("block", "n", "med_year", "recent", "med_tc")], row.names = FALSE)
  invisible(x)
}
