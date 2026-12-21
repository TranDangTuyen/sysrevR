# Figures F01-F11 (generalised from the paper8 script 07_hinh_F01_F11.R). Grey scale, PNG 300 dpi + PDF.
#   F01 records per year by block (log)            F06 most cited records of each block
#   F02 records shared by two blocks               F07 leading sources of each block
#   F03 intersections: hits/included; per year     F08 first-author countries
#   F04 citation flows between blocks; Jaccard     F09 keyword network; thematic map (bibliometrix)
#   F05 coverage of the corpus by database         F10 timeline of included intersection records
#   F11 PRISMA 2020 diagram (copy of sr_prisma output)
# Each figure is drawn independently: a failure is reported and the others continue.

# Typographic dashes and quotes -> ASCII: the PDF device cannot encode some of them (e.g. U+2010).
ascii_punct <- function(t) {
  t <- gsub("[\u2010-\u2015\u2212]", "-", t, perl = TRUE)
  t <- gsub("[\u2018\u2019\u201A\u2032]", "'", t, perl = TRUE)
  t <- gsub("[\u201C\u201D\u201E\u2033]", "\"", t, perl = TRUE)
  gsub("\u2026", "...", t, perl = TRUE)
}
pdf_device <- function() if (isTRUE(capabilities("cairo"))) grDevices::cairo_pdf else grDevices::pdf

shorten <- function(t, n = 70) {
  t <- ascii_punct(trimws(sub("\\.$", "", ifelse(is.na(t), "", as.character(t)))))
  up <- t == toupper(t) & nchar(t) > 0
  t[up] <- paste0(substr(t[up], 1, 1), tolower(substring(t[up], 2)))
  ifelse(nchar(t) <= n, t, paste0(substr(t, 1, n - 1), "..."))
}
title_case <- function(x) src_case(ascii_punct(x))

#' Draw the figures F01-F11
#'
#' Needs 'ggplot2'; F09 also needs 'bibliometrix'.
#' @param cfg The `sr_config`.
#' @param m An `sr_merge` object.
#' @param b An `sr_biblio` object (from [sr_biblio()]).
#' @param screening Output of [sr_screen()] (optional; needed for F03 and F10).
#' @param which Figures to draw, e.g. `c("F01", "F05")`; default all.
#' @return Paths of the PNG files written (invisible); notes in `figures/F_notes.md`.
#' @examples
#' \dontrun{
#' cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg); b <- sr_biblio(m, cfg)
#' sr_figures(cfg, m, b, which = c("F01", "F05"))
#' }
#' @export
sr_figures <- function(cfg, m, b, screening = NULL, which = sprintf("F%02d", 1:11)) {
  if (!requireNamespace("ggplot2", quietly = TRUE))
    sr_abort("Package 'ggplot2' is needed for the figures.")
  stopifnot(inherits(m, "sr_merge"), inherits(b, "sr_biblio"))
  gg <- asNamespace("ggplot2")
  d <- sr_dirs(cfg); od <- d$figures
  B <- cfg$blocks; nb <- length(B)
  LAB <- cfg$labels[B]
  SHORT <- stats::setNames(B, B)
  if (length(cfg$biblio$short)) SHORT[intersect(names(cfg$biblio$short), B)] <- cfg$biblio$short[intersect(names(cfg$biblio$short), B)]
  GREYS <- grDevices::grey.colors(max(nb, 2), start = 0, end = 0.72)[seq_len(nb)]
  LTY <- rep(c("solid", "dashed", "dotdash", "dotted", "longdash", "twodash"), length.out = nb)
  rec <- b$records[!is.na(b$records$year), ]
  last_year <- as.integer(substr(m$meta$retrieved, 1, 4))
  first_year <- cfg$biblio$first_year
  top_n <- cfg$biblio$top_n
  in_blk <- function(x, blk) grepl(blk, ifelse(is.na(x$blocks), "", x$blocks), fixed = TRUE)
  th <- gg$theme_minimal(base_size = 9) +
    gg$theme(panel.grid.minor = gg$element_blank(), plot.title = gg$element_text(face = "bold", size = 9.5, hjust = 0),
             plot.title.position = "plot", legend.key.width = grid::unit(1.4, "lines"))
  out <- character(0)
  save1 <- function(p, name, w, h) {
    gg$ggsave(file.path(od, paste0(name, ".png")), p, width = w, height = h, dpi = 300, bg = "white")
    gg$ggsave(file.path(od, paste0(name, ".pdf")), p, width = w, height = h, device = pdf_device())
    out <<- c(out, file.path(od, paste0(name, ".png")))
  }
  save2 <- function(p1, p2, name, w, h, widths = c(1, 1)) {
    draw <- function() {
      grid::grid.newpage()
      grid::pushViewport(grid::viewport(layout = grid::grid.layout(1, 2, widths = grid::unit(widths, "null"))))
      print(p1, vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 1))
      print(p2, vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 2))
    }
    grDevices::png(file.path(od, paste0(name, ".png")), width = w, height = h, units = "in", res = 300, bg = "white"); draw(); grDevices::dev.off()
    pdf_device()(file.path(od, paste0(name, ".pdf")), width = w, height = h); draw(); grDevices::dev.off()
    out <<- c(out, file.path(od, paste0(name, ".png")))
  }
  notes <- c(sprintf("# Figures F01-F11 - %s", cfg$project), "",
             sprintf("Data: %s, retrieved up to %s; corpus %s records (%d blocks). Drawn by sysrevR %s.",
                     paste(unlist(m$meta$sources), collapse = " + "), m$meta$retrieved, fmt_int(nrow(rec)), nb, m$meta$sysrevR), "")
  note <- function(...) notes <<- c(notes, paste0(...))
  step <- function(id, expr) if (id %in% which) tryCatch(expr, error = function(e)
    say("  ! %s skipped: %s", id, conditionMessage(e)))
  X <- screening$hits
  if (is.null(X) && length(cfg$intersections) && !is.null(m$intersections)) X <- sr_screen(m, cfg, write = FALSE)$hits

  step("F01", {
    dd <- do.call(rbind, lapply(B, function(bk) {
      s <- rec[in_blk(rec, bk), ]
      data.frame(year = first_year:last_year, block = sprintf("%s (N=%s)", LAB[[bk]], fmt_int(nrow(s))),
                 n = as.integer(table(factor(s$year, levels = first_year:last_year))))
    }))
    dd$block <- factor(dd$block, levels = unique(dd$block))
    p <- gg$ggplot(dd, gg$aes(year, pmax(n, 0.8), linetype = block, colour = block)) + gg$geom_line(linewidth = 0.6) +
      gg$scale_y_log10() + gg$scale_colour_manual(values = GREYS) + gg$scale_linetype_manual(values = LTY) +
      gg$labs(x = NULL, y = "Records per year (log)", colour = NULL, linetype = NULL, title = "F1. Annual output of the block searches") +
      th + gg$theme(legend.position = "bottom", legend.direction = "vertical")
    save1(p, "F01_annual_by_block", 6.4, 3.4 + 0.15 * nb)
    note("- **F01** Records per year in each block (log scale). ", last_year, " counts records up to the retrieval date.")
  })

  step("F02", {
    co <- matrix(0L, nb, nb, dimnames = list(B, B))
    for (bl in stats::na.omit(rec$blocks)) { p <- intersect(strsplit(bl, ";")[[1]], B); co[p, p] <- co[p, p] + 1L }
    dd <- as.data.frame(as.table(co)); names(dd) <- c("r", "c", "n")
    dd$r <- factor(SHORT[as.character(dd$r)], levels = rev(SHORT[B])); dd$c <- factor(SHORT[as.character(dd$c)], levels = SHORT[B])
    p <- gg$ggplot(dd, gg$aes(c, r, fill = log10(n + 1))) + gg$geom_tile(colour = "white") +
      gg$geom_text(gg$aes(label = fmt_int(n), colour = n > stats::quantile(n, 0.75)), size = 3) +
      gg$scale_fill_gradient(low = "grey95", high = "grey20", guide = "none") +
      gg$scale_colour_manual(values = c(`FALSE` = "black", `TRUE` = "white"), guide = "none") +
      gg$labs(x = NULL, y = NULL, title = "F2. Records shared by two blocks (diagonal: block size)") + th +
      gg$theme(panel.grid = gg$element_blank())
    save1(p, "F02_block_overlap", 1.2 + 0.9 * nb, 1 + 0.75 * nb)
    note("- **F02** Records shared by two blocks; diagonal = block size. Records in two or more blocks: ", sum(grepl(";", rec$blocks)), ".")
  })

  step("F03", {
    if (is.null(X)) stop("no intersection searches")
    Q <- cfg$intersections
    s1 <- data.frame(q = Q, hits = vapply(Q, function(q) sum(X$query == q), 0), inc = vapply(Q, function(q) sum(X$query == q & X$decision == 1), 0))
    d1 <- rbind(data.frame(q = cfg$labels[Q], kind = "All hits", n = s1$hits), data.frame(q = cfg$labels[Q], kind = "Included", n = s1$inc))
    d1$q <- factor(d1$q, levels = rev(cfg$labels[Q]))
    p1 <- gg$ggplot(d1, gg$aes(n, q, fill = kind)) + gg$geom_col(position = gg$position_dodge(0.8), width = 0.75) +
      gg$geom_text(gg$aes(label = n), position = gg$position_dodge(0.8), hjust = -0.2, size = 2.6) +
      gg$scale_fill_manual(values = c("grey80", "grey20")) + gg$scale_x_continuous(expand = gg$expansion(c(0, 0.15))) +
      gg$labs(x = NULL, y = NULL, fill = NULL, title = "F3a. Intersection searches") + th + gg$theme(legend.position = "bottom")
    inc <- X[X$decision == 1 & !is.na(X$year), ]
    y0 <- max(first_year, min(c(inc$year, last_year)))
    d2 <- do.call(rbind, lapply(Q, function(q) data.frame(year = y0:last_year, q = cfg$labels[[q]],
                                                         n = as.integer(table(factor(inc$year[inc$query == q], levels = y0:last_year))))))
    d2$q <- factor(d2$q, levels = cfg$labels[Q])
    nq <- length(Q)
    p2 <- gg$ggplot(d2, gg$aes(year, n, linetype = q, colour = q)) + gg$geom_line(linewidth = 0.6) + gg$geom_point(size = 0.9) +
      gg$scale_colour_manual(values = grDevices::grey.colors(max(nq, 2), 0, 0.72)[seq_len(nq)]) +
      gg$scale_linetype_manual(values = rep(c("solid", "dashed", "dotdash", "dotted"), length.out = nq)) +
      gg$labs(x = NULL, y = "Included records", colour = NULL, linetype = NULL, title = "F3b. Included intersection records per year") +
      th + gg$theme(legend.position = "bottom", legend.direction = "vertical")
    save2(p1, p2, "F03_intersections", 8.6, 3.6, c(1, 1.3))
    note("- **F03** (a) Hits and included records of each intersection search (",
         paste(sprintf("%s: %d/%d", Q, s1$inc, s1$hits), collapse = "; "), "); (b) included records per year.")
  })

  step("F04", {
    fl <- b$flows[B, B, drop = FALSE]
    share <- 100 * fl / pmax(rowSums(fl), 1)
    mk <- function(mat, fmt, ttl, diag_na = FALSE) {
      dd <- as.data.frame(as.table(mat)); names(dd) <- c("r", "c", "v")
      dd$lab <- sprintf(fmt, dd$v)
      if (diag_na) { dd$lab[dd$r == dd$c] <- "-"; dd$v[dd$r == dd$c] <- NA }
      dd$r <- factor(SHORT[as.character(dd$r)], levels = rev(SHORT[B])); dd$c <- factor(SHORT[as.character(dd$c)], levels = SHORT[B])
      vmax <- max(dd$v, na.rm = TRUE)
      gg$ggplot(dd, gg$aes(c, r, fill = v)) + gg$geom_tile(colour = "white") +
        gg$geom_text(gg$aes(label = lab, colour = !is.na(v) & v > 0.6 * vmax), size = 2.8) +
        gg$scale_fill_gradient(low = "grey95", high = "grey20", na.value = "grey97", guide = "none") +
        gg$scale_colour_manual(values = c(`FALSE` = "black", `TRUE` = "white"), guide = "none") +
        gg$labs(x = NULL, y = NULL, title = ttl) + th + gg$theme(panel.grid = gg$element_blank())
    }
    save2(mk(share, "%.1f%%", "F4a. Where each block's citations go\n(row cites column, % of row)"),
          mk(b$jaccard[B, B, drop = FALSE], "%.3f", "F4b. Overlap of reference lists (Jaccard)", diag_na = TRUE),
          "F04_citation_flows_jaccard", 8.0, 1.6 + 0.6 * nb)
    note("- **F04** (a) Share of each block's citations that go to each block (", fmt_int(sum(fl)), " citations inside the corpus; ",
         round(100 * sum(diag(fl)) / max(sum(fl), 1)), "% stay inside the block); (b) Jaccard overlap of reference lists.")
  })

  step("F05", {
    cv <- m$coverage
    cv$label <- vapply(strsplit(cv$sources, ";"), function(s) paste(SOURCE_SHORT[s], collapse = " + "), "")
    cv$label <- factor(cv$label, levels = rev(cv$label))
    p1 <- gg$ggplot(cv, gg$aes(n, label)) + gg$geom_col(fill = "grey35", width = 0.7) +
      gg$geom_text(gg$aes(label = fmt_int(n)), hjust = -0.15, size = 2.6) + gg$scale_x_continuous(expand = gg$expansion(c(0, 0.15))) +
      gg$labs(x = "Records", y = NULL, title = "F5a. Corpus by database combination") + th
    dbs <- intersect(SOURCES, names(m$meta$sources))
    d2 <- do.call(rbind, lapply(B, function(bk) {
      s <- rec[in_blk(rec, bk), ]
      data.frame(block = SHORT[[bk]], db = SOURCE_SHORT[dbs],
                 pct = vapply(dbs, function(x) 100 * mean(grepl(x, ifelse(is.na(s$dbs), "", s$dbs), fixed = TRUE)), 0))
    }))
    d2$block <- factor(d2$block, levels = rev(SHORT[B]))
    p2 <- gg$ggplot(d2, gg$aes(pct, block, fill = db)) + gg$geom_col(position = gg$position_dodge(0.8), width = 0.75) +
      gg$scale_fill_manual(values = grDevices::grey.colors(max(length(dbs), 2), 0.15, 0.8)[seq_along(dbs)]) +
      gg$labs(x = "% of the block's records found in the database", y = NULL, fill = NULL, title = "F5b. Coverage of each block by database") +
      th + gg$theme(legend.position = "bottom")
    save2(p1, p2, "F05_database_coverage", 8.6, 1.8 + 0.35 * max(nrow(cv), nb * length(dbs) / 2), c(1, 1.2))
    note("- **F05** (a) Corpus records by the combination of databases that returned them; (b) share of each block found in each database.")
  })

  label_rec <- function(r) {
    # OpenAlex names are "GIVEN SURNAME"; WoS-style names are "SURNAME I". Take the last word unless it is initials.
    sur <- vapply(ifelse(is.na(r$first_author), "", r$first_author), function(a) {
      w <- strsplit(trimws(a), "\\s+")[[1]]
      if (!length(w) || !nzchar(w[1])) return("?")
      title_case(if (nchar(gsub("[^A-Za-z]", "", w[length(w)])) <= 2 && length(w) > 1) w[1] else w[length(w)])
    }, "", USE.NAMES = FALSE)
    sprintf("%s (%d): %s", sur, as.integer(r$year), shorten(r$title, 46))
  }
  facet_bars <- function(dd, xlab, ttl, fill) {
    dd$block <- factor(dd$block, levels = LAB[B])
    dd$lab <- factor(dd$lab, levels = unique(dd$lab[order(dd$block, dd$v)]))
    gg$ggplot(dd, gg$aes(v, lab)) + gg$geom_col(fill = fill, width = 0.7) +
      gg$facet_wrap(~block, ncol = 2, scales = "free") + gg$scale_y_discrete(labels = function(x) sub("___.*$", "", x)) +
      gg$labs(x = xlab, y = NULL, title = ttl) + th +
      gg$theme(axis.text.y = gg$element_text(size = 6), strip.text = gg$element_text(hjust = 0, face = "bold"))
  }
  step("F06", {
    dd <- do.call(rbind, lapply(B, function(bk) {
      s <- rec[in_blk(rec, bk), ]; s <- utils::head(s[order(-s$cited_by), ], top_n)
      if (!nrow(s)) return(NULL)
      data.frame(block = LAB[[bk]], lab = paste0(label_rec(s), "___", bk), v = s$cited_by)
    }))
    save1(facet_bars(dd, "Citations (OpenAlex)", "F6. Most cited records in each block", "grey35"), "F06_top_cited", 10, 1.6 * ceiling(nb / 2) * top_n / 4)
    note("- **F06** The ", top_n, " records with the most OpenAlex citations in each block.")
  })
  step("F07", {
    dd <- do.call(rbind, lapply(B, function(bk) {
      s <- rec[in_blk(rec, bk) & !is.na(rec$source) & rec$source != "", ]
      t <- utils::head(sort(table(title_case(s$source)), decreasing = TRUE), top_n)
      if (!length(t)) return(NULL)
      data.frame(block = LAB[[bk]], lab = paste0(shorten(names(t), 48), "___", bk), v = as.integer(t))
    }))
    save1(facet_bars(dd, "Records", "F7. Leading sources in each block", "grey55"), "F07_top_sources", 10, 1.45 * ceiling(nb / 2) * top_n / 4)
    note("- **F07** The ", top_n, " sources (journals, proceedings) with the most records in each block.")
  })

  step("F08", {
    r <- rec[!is.na(rec$au1_country) & !rec$au1_country %in% c("NA", ""), ]
    r$ctry <- title_case(sub("UNITED KINDOM", "UNITED KINGDOM", toupper(r$au1_country), fixed = TRUE))
    r$ctry[r$ctry == "Usa"] <- "USA"; r$ctry[r$ctry == "Viet Nam"] <- "Vietnam"
    top <- names(utils::head(sort(table(r$ctry), decreasing = TRUE), 15))
    dd <- do.call(rbind, lapply(B, function(bk) { s <- r[in_blk(r, bk) & r$ctry %in% top, ]
      if (!nrow(s)) NULL else data.frame(ctry = s$ctry, block = SHORT[[bk]]) }))
    dd <- as.data.frame(table(ctry = dd$ctry, block = dd$block), stringsAsFactors = FALSE); names(dd)[3] <- "n"
    dd$ctry <- factor(dd$ctry, levels = rev(top)); dd$block <- factor(dd$block, levels = SHORT[B])
    p <- gg$ggplot(dd, gg$aes(n, ctry, fill = block)) + gg$geom_col(width = 0.75) + gg$scale_fill_manual(values = GREYS) +
      gg$labs(x = "Records (first-author country)", y = NULL, fill = NULL, title = "F8. Countries of first authors (15 most frequent)") +
      th + gg$theme(legend.position = "bottom")
    save1(p, "F08_countries", 6.4, 4.0)
    note("- **F08** First-author country (15 most frequent), by block. Unknown country: ",
         sum(is.na(rec$au1_country) | rec$au1_country %in% c("NA", "")), " records.")
  })

  step("F09", {
    if (!requireNamespace("bibliometrix", quietly = TRUE)) stop("bibliometrix not installed")
    kw <- if (!is.na(b$kw_field)) b$kw_field else "keywords"
    net <- b$network %||% bibliometrix::biblioNetwork(b$M, analysis = "co-occurrences", network = kw, sep = ";")
    for (dev in c("png", "pdf")) {
      f <- file.path(od, paste0("F09a_keyword_network.", dev))
      if (dev == "png") grDevices::png(f, width = 7.5, height = 6, units = "in", res = 300, bg = "white") else grDevices::pdf(f, width = 7.5, height = 6)
      graphics::par(mar = c(0.5, 1, 0.5, 3), xpd = NA)
      with_seed(2026, tryCatch(bibliometrix::networkPlot(net, normalize = "association", n = cfg$biblio$keywords_n, type = "fruchterman",
                                         cluster = "louvain", Title = "", labelsize = 0.8, label.cex = TRUE, size.cex = TRUE,
                                         edgesize = 2, community.repulsion = 0.8, remove.isolates = TRUE, verbose = TRUE),
               finally = grDevices::dev.off()))
    }
    out <- c(out, file.path(od, "F09a_keyword_network.png"))
    tm <- b$thematic %||% bibliometrix::thematicMap(b$M, field = if (kw == "author_keywords") "DE" else "ID", n = cfg$biblio$thematic_n,
                                                    minfreq = cfg$biblio$thematic_minfreq, stemming = FALSE, size = 0.5, n.labels = 3, repel = TRUE)
    save1(tm$map + gg$theme(text = gg$element_text(size = 8)), "F09b_thematic_map", 6.5, 4.8)
    note("- **F09** (a) Co-occurrence network of ", cfg$biblio$keywords_n, " keywords (", kw, ", association, Louvain clusters); ",
         "(b) thematic map (", cfg$biblio$thematic_n, " terms, frequency >= ", cfg$biblio$thematic_minfreq, "). Descriptive only.")
  })

  step("F10", {
    if (is.null(X)) stop("no intersection searches")
    q <- cfg$biblio$timeline %||% cfg$intersections[1]
    dd <- X[X$query == q & X$decision == 1 & !is.na(X$year), ]
    if (!nrow(dd)) stop("no included record for ", q)
    if (nrow(dd) > 60) { dd <- utils::head(dd[order(-dd$cited_by), ], 60); note("- F10 shows the 60 most cited records of ", q, ".") }
    dd <- dd[order(dd$year, dd$cited_by), ]; dd$k <- seq_len(nrow(dd))
    dd$cited_by[is.na(dd$cited_by)] <- 0
    dd$lab <- sprintf("%s  [%s, %d cit.]", shorten(dd$title, 70), dd$type, as.integer(dd$cited_by))
    p <- gg$ggplot(dd, gg$aes(year, k)) + gg$geom_point(gg$aes(size = sqrt(pmax(cited_by, 0))), colour = "grey20") +
      gg$geom_text(gg$aes(label = lab), hjust = 0, nudge_x = 0.12, size = 2.3) +
      gg$scale_size_continuous(range = c(1, 4), guide = "none") +
      gg$scale_x_continuous(breaks = min(dd$year):max(dd$year),
                            limits = c(min(dd$year) - 0.4, max(dd$year) + max(4.5, 0.55 * (max(dd$year) - min(dd$year) + 1)))) +
      gg$labs(x = NULL, y = NULL, title = sprintf("F10. Included records of the search \"%s\"", cfg$labels[[q]])) +
      th + gg$theme(axis.text.y = gg$element_blank(), panel.grid.major.y = gg$element_blank())
    save1(p, "F10_timeline", 12, 0.32 * nrow(dd) + 1.2)
    note("- **F10** ", nrow(dd), " included records of the intersection search ", q, " by year (point size: citations).")
  })

  step("F11", {
    src <- file.path(d$prisma, c("prisma_flow.png", "prisma_flow.pdf"))
    if (!any(file.exists(src))) stop("no PRISMA diagram yet (run sr_prisma() with draw = TRUE)")
    for (f in src[file.exists(src)]) file.copy(f, file.path(od, sub("prisma_flow", "F11_prisma_flow", basename(f))), overwrite = TRUE)
    out <- c(out, file.path(od, "F11_prisma_flow.png"))
    note("- **F11** PRISMA 2020 flow diagram (PRISMA2020 package); counts in prisma/prisma_counts.csv.")
  })

  writeLines(notes, file.path(od, "F_notes.md"), useBytes = TRUE)
  say("Figures: %d PNG files in %s", length(out), od)
  invisible(out)
}
