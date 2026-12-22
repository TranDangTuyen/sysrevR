# Co-citation clusters of the field (Part C3 of the paper8 scripts), built from the OpenAlex reference
# lists of the corpus: two works are co-cited when a corpus work cites both. The `n` works the corpus
# cites most form the network; edges with at least `min_cocit` co-citations are kept; clusters come from
# the Louvain method (package 'igraph') or, without it, from the connected components. With an audit,
# each cluster shows how many of its works the manuscript cites.

# OpenAlex works by ID, cached (labels of cited works outside the corpus).
oa_lookup_ids <- function(ids, cache_file) {
  C <- if (file.exists(cache_file)) readRDS(cache_file) else list()
  todo <- setdiff(unique(ids[!is.na(ids)]), names(C))
  if (!length(todo)) return(C)
  say("  OpenAlex: looking up %d works by ID...", length(todo))
  tail <- openalex_tail()
  for (b in split(todo, ceiling(seq_along(todo) / 50))) {
    u <- paste0("https://api.openalex.org/works?filter=openalex:", paste(b, collapse = "%7C"), "&per-page=50", tail)
    res <- http_get_json(u, label = "[OpenAlex ID]")
    for (w in res$results %||% list()) C[[W_of(w$id)]] <- w
    for (d in setdiff(b, names(C))) C[[d]] <- list(.not_found = TRUE)
    saveRDS(C, cache_file); Sys.sleep(0.12)
  }
  C
}

# Connected components (fallback when 'igraph' is not installed).
components_base <- function(A) {
  n <- nrow(A); memb <- rep(NA_integer_, n); k <- 0L
  for (s in seq_len(n)) {
    if (!is.na(memb[s])) next
    k <- k + 1L; queue <- s; memb[s] <- k
    while (length(queue)) {
      v <- queue[1]; queue <- queue[-1]
      nb <- which(A[v, ] > 0 & is.na(memb))
      memb[nb] <- k; queue <- c(queue, nb)
    }
  }
  memb
}

short_label <- function(title, year, n = 4) {
  w <- strsplit(ifelse(is.na(title), "?", title), "\\s+")
  paste0(vapply(w, function(x) paste(utils::head(x, n), collapse = " "), ""), ifelse(is.na(year), "", paste0(" (", year, ")")))
}

#' Co-citation clusters of the field
#'
#' Builds the co-citation network of the works the corpus cites most (OpenAlex reference lists),
#' divides it into clusters and, with a citation audit, reports which clusters the manuscript covers.
#' @param cfg The `sr_config`.
#' @param m An `sr_merge` (computed from the cache when `NULL`).
#' @param audit Optional `sr_audit` of the manuscript (marks the works it cites).
#' @param n Number of most cited works in the network.
#' @param min_cocit Minimum number of co-citations for an edge.
#' @param lookup Look up in OpenAlex the titles of cited works outside the corpus (network; cached)?
#' @param plot Draw the network (needs 'igraph')?
#' @param write Write the tables, `COCITATION.md` and the figure to `<output_dir>/cocitation/`?
#' @return A list of class `sr_cocitation`: `nodes` (work, title, year, local citations, strength,
#'   cluster, in_manuscript), `edges`, `clusters` (summary) and `method`.
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' cc <- sr_cocitation(cfg, min_cocit = 1, lookup = FALSE, plot = FALSE, write = FALSE)
#' cc$clusters
#' @export
sr_cocitation <- function(cfg, m = NULL, audit = NULL, n = 60L, min_cocit = 2L, lookup = TRUE, plot = TRUE, write = TRUE) {
  stopifnot(inherits(cfg, "sr_config"))
  m <- m %||% sr_merge(cfg, write = FALSE)
  works <- m$works[intersect(m$corpus$W, names(m$works))]
  refs <- lapply(works, function(w) unique(W_of(unlist(w$referenced_works %||% list()))))
  refs <- refs[lengths(refs) > 0]
  if (!length(refs)) sr_abort("The corpus has no OpenAlex reference lists: no co-citation network.")
  tb <- sort(table(unlist(refs)), decreasing = TRUE)
  top <- names(utils::head(tb, n))
  X <- t(vapply(refs, function(r) as.numeric(top %in% r), numeric(length(top))))
  if (length(top) == 1) X <- matrix(X, ncol = 1)
  Co <- crossprod(X); dimnames(Co) <- list(top, top)
  A <- Co; diag(A) <- 0; A[A < min_cocit] <- 0

  method <- "components"
  memb <- NULL
  if (requireNamespace("igraph", quietly = TRUE)) {
    g <- igraph::graph_from_adjacency_matrix(A, mode = "undirected", weighted = TRUE, diag = FALSE)
    memb <- tryCatch(as.integer(igraph::membership(with_seed(2026, igraph::cluster_louvain(g)))), error = function(e) NULL)
    if (!is.null(memb)) method <- "louvain"
  }
  if (is.null(memb)) memb <- components_base(A)
  # number clusters by size (1 = largest)
  sz <- table(memb); rk <- match(memb, as.integer(names(sz)[order(-sz, as.integer(names(sz)))]))

  C <- m$corpus
  i <- match(top, C$W)
  title <- C$title[i]; year <- C$year[i]
  if (lookup && any(is.na(i))) {
    L <- tryCatch(oa_lookup_ids(top[is.na(i)], file.path(sr_dirs(cfg)$enrich, "openalex_by_id.rds")),
                  error = function(e) { say("  OpenAlex not reachable (%s): titles of cited works outside the corpus left empty.", conditionMessage(e)); NULL })
    if (!is.null(L)) for (k in which(is.na(i))) { w <- L[[top[k]]]
      if (is_found(w)) { title[k] <- w_title(w); year[k] <- w_year(w) } }
  }
  nodes <- data.frame(W = top, title = title, year = year, local_citations = as.integer(tb[top]),
                      strength = as.numeric(rowSums(A)), cluster = rk, in_corpus = !is.na(i), stringsAsFactors = FALSE)
  nodes$in_manuscript <- if (!is.null(audit)) ms_matcher(audit, m)$in_ms(rep(NA_character_, nrow(nodes)), nodes$W, nodes$title) else NA
  nodes <- nodes[order(nodes$cluster, -nodes$strength, -nodes$local_citations), , drop = FALSE]
  rownames(nodes) <- NULL
  ut <- which(upper.tri(A) & A > 0, arr.ind = TRUE)
  edges <- data.frame(from = top[ut[, 1]], to = top[ut[, 2]], cocitations = A[ut], stringsAsFactors = FALSE)
  edges <- edges[order(-edges$cocitations), , drop = FALSE]
  clusters <- do.call(rbind, lapply(sort(unique(nodes$cluster)), function(k) {
    z <- nodes[nodes$cluster == k, , drop = FALSE]
    data.frame(cluster = k, works = nrow(z), local_citations = sum(z$local_citations),
               median_year = if (any(!is.na(z$year))) stats::median(z$year, na.rm = TRUE) else NA_real_,
               cited_in_manuscript = if (all(is.na(z$in_manuscript))) NA_integer_ else sum(z$in_manuscript, na.rm = TRUE),
               central_works = paste(short_label(utils::head(z$title, 3), utils::head(z$year, 3)), collapse = " | "),
               stringsAsFactors = FALSE)
  }))
  res <- structure(list(nodes = nodes, edges = edges, clusters = clusters, method = method,
                        n = length(top), min_cocit = min_cocit), class = "sr_cocitation")
  if (write) {
    od <- file.path(cfg$output_dir, "cocitation")
    dir.create(od, showWarnings = FALSE, recursive = TRUE)
    write_csv_utf8(nodes, file.path(od, "cocitation_nodes.csv"))
    write_csv_utf8(edges, file.path(od, "cocitation_edges.csv"))
    write_csv_utf8(clusters, file.path(od, "cocitation_clusters.csv"))
    if (plot && requireNamespace("igraph", quietly = TRUE) && nrow(edges)) cocitation_plot(res, file.path(od, "cocitation"))
    L <- c(sprintf("# Co-citation clusters: %s", cfg$project), "",
           sprintf("The %d works the corpus cites most; edges with >= %d co-citations; clusters: %s.", res$n, min_cocit, method), "",
           "| Cluster | Works | Local citations | Median year | Cited in manuscript | Central works |", "|---:|---:|---:|---:|---:|---|",
           sprintf("| %d | %d | %d | %s | %s | %s |", clusters$cluster, clusters$works, clusters$local_citations,
                   clusters$median_year, ifelse(is.na(clusters$cited_in_manuscript), "-", clusters$cited_in_manuscript),
                   gsub("|", "/", clusters$central_works, fixed = TRUE)), "",
           "A cluster the manuscript does not cite is a prompt to check whether that strand of the field matters for the paper.")
    writeLines(L, file.path(od, "COCITATION.md"), useBytes = TRUE)
  }
  res
}

cocitation_plot <- function(cc, stem) {
  nd <- cc$nodes; ed <- cc$edges
  g <- igraph::graph_from_data_frame(ed[, c("from", "to")], directed = FALSE, vertices = nd[, c("W", "cluster")])
  pal <- grDevices::hcl.colors(max(3, max(nd$cluster)), "Dark 3")
  lab <- ifelse(nd$strength >= stats::quantile(nd$strength, 0.8), short_label(nd$title, nd$year, 3), NA)
  draw <- function() {
    graphics::par(mar = c(0.5, 0.5, 0.5, 0.5))
    with_seed(2026, igraph::plot.igraph(g, layout = igraph::layout_with_fr(g, weights = ed$cocitations),
                                        vertex.color = pal[nd$cluster], vertex.size = 3 + 2 * sqrt(nd$local_citations),
                                        vertex.frame.color = ifelse(nd$in_manuscript %in% TRUE, "black", NA),
                                        vertex.label = lab, vertex.label.cex = 0.6, vertex.label.color = "black",
                                        edge.width = 0.4 + 0.3 * ed$cocitations, edge.color = "grey75"))
  }
  pdf_device()(paste0(stem, ".pdf"), width = 8, height = 7); tryCatch(draw(), finally = grDevices::dev.off())
  grDevices::png(paste0(stem, ".png"), width = 2000, height = 1750, res = 250); tryCatch(draw(), finally = grDevices::dev.off())
  invisible(stem)
}

#' @export
print.sr_cocitation <- function(x, ...) {
  cat(sprintf(tr("Co-citation network: %d works, %d edges (>= %d co-citations), %d clusters (%s)\n"),
              x$n, nrow(x$edges), as.integer(x$min_cocit), nrow(x$clusters), x$method))
  invisible(x)
}
