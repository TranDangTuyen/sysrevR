# Merging the sources (rules fixed before the data were seen; paper8 design note, section 3):
#   1. Within a source: one row per record ID (W / UT / EID); its blocks = all searches that returned it.
#   2. Across sources: union-find on the normalised DOI; records without a DOI on one side are joined by
#      normalised title (>= title_min_chars characters) and publication years at most year_tolerance apart.
#   3. Enrichment: every merged group is linked to one OpenAlex work - (a) an OpenAlex record already in the
#      group, (b) a look-up by DOI (batches of 50), (c) for groups without any DOI, a title search accepted at
#      similarity >= enrich_title_similarity and year difference <= year_tolerance. Groups pointing to the same
#      W are merged (counted as duplicates).
#   4. Groups with no OpenAlex work are "reports not retrieved" in the PRISMA flow.

# One row per (db, id_db); groups follow C-locale order of (db, id_db), rows inside a group keep their order.
collapse_within <- function(L) {
  L <- L[c_order(L$db, L$id_db), , drop = FALSE]
  key <- paste(L$db, L$id_db, sep = "\001")
  g <- match(key, unique(key))
  ix <- split(seq_len(nrow(L)), g)
  data.frame(
    db = L$db[vapply(ix, `[`, 0L, 1)], id_db = L$id_db[vapply(ix, `[`, 0L, 1)],
    doi = vapply(ix, function(i) first_non_na(L$doi[i]), NA_character_),
    title = L$title[vapply(ix, `[`, 0L, 1)], year = L$year[vapply(ix, `[`, 0L, 1)],
    source = L$source[vapply(ix, `[`, 0L, 1)], type = L$type[vapply(ix, `[`, 0L, 1)],
    cited = vapply(ix, function(i) max(L$cited[i], na.rm = FALSE), NA_real_),
    blocks = vapply(ix, function(i) paste(sort(unique(L$search[i])), collapse = ";"), ""),
    stringsAsFactors = FALSE, row.names = NULL)
}

# Union-find over DOI, then title + year for pairs where at least one DOI is missing. Returns the group root.
link_records <- function(U, title_min_chars = 20L, year_tolerance = 1L) {
  n <- nrow(U); par <- seq_len(n)
  find <- function(i) { while (par[i] != i) { par[i] <<- par[par[i]]; i <- par[i] }; i }
  unite <- function(i, j) { a <- find(i); b <- find(j); if (a != b) par[max(a, b)] <<- min(a, b) }
  for (ix in split(seq_len(n), U$doi)) if (length(ix) > 1) for (j in ix[-1]) unite(ix[1], j)
  kt <- title_key(U$title)
  ok <- nchar(kt) >= title_min_chars
  for (ix in split(seq_len(n)[ok], kt[ok])) {
    if (length(ix) < 2) next
    for (a in ix) for (b in ix)
      if (a < b && (is.na(U$doi[a]) || is.na(U$doi[b])) && !is.na(U$year[a]) && !is.na(U$year[b]) &&
          abs(U$year[a] - U$year[b]) <= year_tolerance) unite(a, b)
  }
  vapply(seq_len(n), find, 0L)
}

# ---- OpenAlex look-ups with a persistent cache -----------------------------------------------------
oa_lookup_doi <- function(dois, cache_file) {
  C <- if (file.exists(cache_file)) readRDS(cache_file) else list()
  dois <- as.character(dois)                       # NULL (nothing to look up) -> character(0)
  todo <- setdiff(unique(dois[!is.na(dois)]), names(C))
  if (!length(todo)) return(C)
  if (length(todo)) say("  OpenAlex: looking up %d DOIs...", "  OpenAlex: tra %d DOI...", length(todo))
  tail <- openalex_tail()
  one <- function(d) {
    r <- tryCatch(http_get_json(paste0("https://api.openalex.org/works?filter=doi:", enc(d), "&per-page=5", tail),
                                label = "[OpenAlex DOI]"), sr_http_error = function(e) e)
    if (inherits(r, "sr_http_error")) { if (isTRUE(r$status %in% c(400, 404))) return(list()) else stop(r) }
    r$results %||% list()
  }
  for (b in split(todo, ceiling(seq_along(todo) / 50))) {
    u <- paste0("https://api.openalex.org/works?filter=doi:", paste(vapply(b, enc, ""), collapse = "%7C"), "&per-page=50", tail)
    res <- tryCatch(http_get_json(u, label = "[OpenAlex DOI]"), sr_http_error = function(e) e)
    found <- if (!inherits(res, "sr_http_error")) res$results %||% list() else {
      if (!isTRUE(res$status %in% c(400, 404))) stop(res)
      unlist(lapply(b, one), recursive = FALSE)          # one malformed DOI spoils a batch: look up one by one
    }
    for (w in found) { d <- clean_doi(chr1(w$doi)); if (!is.na(d)) C[[d]] <- w }
    for (d in setdiff(b, names(C))) C[[d]] <- list(.not_found = TRUE)
    saveRDS(C, cache_file); Sys.sleep(0.12)
  }
  C
}

oa_lookup_title <- function(ti, yr, C, cache_file, sim_min, year_tol) {
  k <- paste0(title_key(ti), "|", yr)
  if (!is.null(C[[k]])) return(list(w = C[[k]], C = C))
  q <- paste(utils::head(strsplit(norm_txt(ti), " ")[[1]], 20), collapse = " ")
  res <- tryCatch(http_get_json(paste0("https://api.openalex.org/works?filter=title.search:", enc(q), "&per-page=5", openalex_tail()),
                                label = "[OpenAlex title]"), sr_http_error = function(e) e)
  if (inherits(res, "sr_http_error")) { if (isTRUE(res$status %in% c(400, 404))) res <- list() else stop(res) }
  best <- list(.not_found = TRUE)
  for (w in res$results %||% list()) {
    s <- title_similarity(ti, w_title(w)); y <- w_year(w)
    if (!is.na(s) && s >= sim_min && !is.na(y) && !is.na(yr) && abs(y - yr) <= year_tol) { best <- w; break }
  }
  C[[k]] <- best; saveRDS(C, cache_file); Sys.sleep(0.12)
  list(w = best, C = C)
}

# ---- main ----------------------------------------------------------------------------------------
#' Merge the sources: de-duplicate and link every record to OpenAlex
#'
#' @param cfg An `sr_config`.
#' @param records Output of [sr_records()] (computed if `NULL`).
#' @param write Write the result files to `<output_dir>/merge/`?
#' @return An object of class `sr_merge`: `flow` (every count of the PRISMA flow, with definitions),
#'   `corpus` (merged records linked to OpenAlex), `records` (all merged records), `not_retrieved`,
#'   `coverage` (records by combination of sources), `intersections` (merged intersection hits, one row
#'   per record and query), `works` (OpenAlex works of the corpus) and `meta`.
#' @export
sr_merge <- function(cfg, records = NULL, write = TRUE) {
  stopifnot(inherits(cfg, "sr_config"))
  d <- sr_dirs(cfg)
  R <- records %||% sr_records(cfg)
  if (is.null(R$long) || !any(R$long$role == "block"))
    sr_abort("No block records to merge.", "Không có bản ghi khối nào để gộp.")
  dbs <- intersect(SOURCES, cfg$sources)
  mp <- cfg$merge
  BL <- R$long[R$long$role == "block", , drop = FALSE]
  XL <- R$long[R$long$role == "intersection", , drop = FALSE]

  # (1)-(2) within and across sources
  U <- collapse_within(BL)
  U$group <- link_records(U, mp$title_min_chars, mp$year_tolerance)
  uniq_db <- table(factor(U$db, levels = dbs))

  # (3) enrichment
  f_doi <- file.path(d$enrich, "openalex_by_doi.rds"); f_ti <- file.path(d$enrich, "openalex_by_title.rds")
  groups <- split(seq_len(nrow(U)), U$group)
  W_g <- vapply(groups, function(ix) { o <- U$id_db[ix][U$db[ix] == "openalex"]; if (length(o)) o[1] else NA_character_ }, "")
  how <- ifelse(is.na(W_g), NA_character_, "a_openalex")
  need <- names(groups)[is.na(W_g)]
  C_DOI <- oa_lookup_doi(unique(unlist(lapply(need, function(g) U$doi[groups[[g]]]))), f_doi)
  C_TI <- if (file.exists(f_ti)) readRDS(f_ti) else list()
  extra <- list()
  for (g in need) {
    ix <- groups[[g]]
    for (dd in unique(stats::na.omit(U$doi[ix]))) {
      w <- C_DOI[[dd]]
      if (is_found(w)) { W_g[[g]] <- W_of(w$id); extra[[W_g[[g]]]] <- w; how[[g]] <- "b_doi"; break }
    }
    if (is.na(W_g[[g]]) && all(is.na(U$doi[ix]))) {
      r <- oa_lookup_title(U$title[ix[1]], U$year[ix[1]], C_TI, f_ti, mp$enrich_title_similarity, mp$year_tolerance)
      C_TI <- r$C
      if (is_found(r$w)) { W_g[[g]] <- W_of(r$w$id); extra[[W_g[[g]]]] <- r$w; how[[g]] <- "c_title" }
    }
  }
  U$W <- unname(W_g[as.character(U$group)])
  U$key <- ifelse(is.na(U$W), paste0("g", U$group), U$W)
  extra <- lapply(extra, fix_authorships)

  # (4) merged records
  U2 <- U[c_order(U$key), , drop = FALSE]
  kx <- split(seq_len(nrow(U2)), match(U2$key, unique(U2$key)))
  mx <- function(v) { v <- v[!is.na(v)]; if (length(v)) max(v) else NA_real_ }
  G <- data.frame(
    key = U2$key[vapply(kx, `[`, 0L, 1)],
    W = vapply(kx, function(i) first_non_na(U2$W[i]), NA_character_),
    blocks = vapply(kx, function(i) paste(sort(unique(unlist(strsplit(U2$blocks[i], ";")))), collapse = ";"), ""),
    dbs = vapply(kx, function(i) paste(intersect(SOURCES, unique(U2$db[i])), collapse = ";"), ""),
    title = U2$title[vapply(kx, `[`, 0L, 1)], year = U2$year[vapply(kx, `[`, 0L, 1)],
    source = U2$source[vapply(kx, `[`, 0L, 1)],
    doi = vapply(kx, function(i) first_non_na(U2$doi[i]), NA_character_),
    cited_wos = vapply(kx, function(i) mx(U2$cited[i][U2$db[i] == "wos"]), NA_real_),
    cited_scopus = vapply(kx, function(i) mx(U2$cited[i][U2$db[i] == "scopus"]), NA_real_),
    ids = vapply(kx, function(i) paste(paste0(U2$db[i], ":", U2$id_db[i]), collapse = ";"), ""),
    stringsAsFactors = FALSE, row.names = NULL)
  got <- G[!is.na(G$W), , drop = FALSE]; miss <- G[is.na(G$W), , drop = FALSE]
  oa_w <- R$works
  works <- c(oa_w[intersect(got$W, names(oa_w))], extra[setdiff(got$W, names(oa_w))])
  works <- lapply(works, fix_authorships)
  cov <- as.data.frame(table(sources = got$dbs), stringsAsFactors = FALSE)
  cov <- cov[order(-cov$Freq), , drop = FALSE]; names(cov)[2] <- "n"

  # (5) intersections: same rules, no enrichment
  XH <- NULL; XU <- NULL
  if (nrow(XL)) {
    XU <- collapse_within(XL)
    XU$group <- link_records(XU, mp$title_min_chars, mp$year_tolerance)
    doi2W <- stats::setNames(got$W, got$doi)[!is.na(got$doi)]
    xk <- vapply(split(seq_len(nrow(XU)), XU$group), function(ix) {
      o <- XU$id_db[ix][XU$db[ix] == "openalex"]; if (length(o)) return(paste0("https://openalex.org/", o[1]))
      dd <- stats::na.omit(XU$doi[ix])
      if (length(dd) && !is.na(doi2W[dd[1]])) return(paste0("https://openalex.org/", doi2W[[dd[1]]]))
      if (length(dd)) paste0("doi:", dd[1]) else paste0("ti:", title_key(XU$title[ix[1]]))
    }, "")
    XU$key <- unname(xk[as.character(XU$group)])
    pri <- c(openalex = 1, wos = 2, scopus = 3)
    XH <- do.call(rbind, lapply(split(XU, XU$key), function(z) {
      z <- z[order(pri[z$db]), , drop = FALSE]
      qs <- sort(unique(unlist(strsplit(z$blocks, ";"))))
      cb <- if (any(z$db == "openalex")) z$cited[z$db == "openalex"][1] else mx(z$cited)
      data.frame(query = qs, id = z$key[1], year = z$year[1], type = z$type[1], cited_by = cb, source = z$source[1],
                 title = z$title[1], doi = first_non_na(z$doi), dbs = paste(intersect(names(pri), unique(z$db)), collapse = ";"),
                 stringsAsFactors = FALSE)
    }))
    rownames(XH) <- NULL
  }

  # (6) flow counts
  H <- R$hits
  hsum <- function(db, role, search = NULL) sum(H$n[H$db == db & H$role == role & (is.null(search) | H$search %in% search)])
  hits_b <- vapply(dbs, function(s) hsum(s, "block"), 0)
  same_db <- {
    t <- tapply(U$id_db, paste(U$key, U$db, sep = "\001"), function(v) length(unique(v)))
    sum(pmax(as.integer(t) - 1L, 0L))
  }
  fl <- list()
  add <- function(k, n, def) fl[[length(fl) + 1]] <<- data.frame(key = k, n = as.numeric(n), definition = def, stringsAsFactors = FALSE)
  for (s in dbs) add(paste0("hits_b_", s), hits_b[[s]], sprintf("block-search hits, %s", SOURCE_LABEL[[s]]))
  for (s in dbs) add(paste0("uniq_b_", s), uniq_db[[s]], sprintf("unique block records within %s", SOURCE_LABEL[[s]]))
  add("hits_blocks", sum(hits_b), "records identified by the block searches, all databases")
  add("dup_within", sum(hits_b) - sum(uniq_db) + same_db,
      "duplicates within a database (same record in several searches, or two IDs of the same work)")
  add("dup_within_ids", same_db, "of which: two IDs of the same work in one database")
  add("dup_across", sum(uniq_db) - nrow(G) - same_db, "duplicates across databases (DOI, title and year, or the same OpenAlex work)")
  add("dup_total", sum(hits_b) - nrow(G), "duplicates removed")
  add("union", nrow(G), "unique records after de-duplication")
  add("not_retrieved", nrow(miss), "records without an OpenAlex record (metadata not retrieved)")
  add("retrieved", nrow(got), "records with OpenAlex metadata")
  for (cn in c("a_openalex", "b_doi", "c_title"))
    add(paste0("match_", cn), sum(how[!is.na(how)] == cn), sprintf("groups linked to OpenAlex by rule %s", cn))
  if (!is.null(XH)) {
    hits_x <- vapply(dbs, function(s) hsum(s, "intersection"), 0)
    uniq_x <- table(factor(XU$db, levels = dbs))
    for (s in dbs) add(paste0("hits_x_", s), hits_x[[s]], sprintf("intersection-search hits, %s", SOURCE_LABEL[[s]]))
    for (s in dbs) add(paste0("uniq_x_", s), uniq_x[[s]], sprintf("unique intersection records within %s", SOURCE_LABEL[[s]]))
    add("hits_x", sum(hits_x), "records identified by the intersection searches, all databases")
    add("unique_x", length(unique(XH$id)), "unique intersection records after de-duplication")
  }
  for (q in c(cfg$intersections, cfg$blocks)) for (s in dbs) {
    role <- if (q %in% cfg$blocks) "block" else "intersection"
    add(paste0("hits_", q, "_", s), hsum(s, role, q), sprintf("hits of %s in %s", q, SOURCE_LABEL[[s]]))
  }
  flow <- do.call(rbind, fl)

  dates <- tapply(R$states$date, R$states$db, max)
  meta <- list(project = cfg$project, sources = as.list(SOURCE_LABEL[dbs]), retrieved = max(dates),
               retrieved_by = as.list(dates[dbs]), from = cfg$from_date, to = cfg$to_date,
               rules = mp, doc_types = cfg$doc_types, queries = R$states,
               sysrevR = as.character(utils::packageVersion("sysrevR")), merged_on = format(Sys.time(), "%Y-%m-%d %H:%M"))
  res <- structure(list(flow = flow, corpus = got, records = G, not_retrieved = miss, coverage = cov,
                        intersections = XH, works = works, meta = meta, tag = cfg$tag), class = "sr_merge")
  if (write) {
    write_csv_utf8(flow, file.path(d$merge, "flow.csv"))
    write_csv_utf8(G, file.path(d$merge, "records_merged.csv"))
    write_csv_utf8(got, file.path(d$merge, "corpus.csv"))
    write_csv_utf8(miss, file.path(d$merge, "not_retrieved.csv"))
    write_csv_utf8(cov, file.path(d$merge, "coverage.csv"))
    write_csv_utf8(R$states, file.path(d$merge, "queries_sent.csv"))
    if (!is.null(XH)) write_csv_utf8(XH, file.path(d$merge, "intersection_hits.csv"))
    saveRDS(works, file.path(d$merge, "works.rds"))
    jsonlite::write_json(meta, file.path(d$merge, "merge_meta.json"), auto_unbox = TRUE, pretty = TRUE, dataframe = "rows")
  }
  say("Merge: %s block hits -> %s unique -> %s with OpenAlex metadata, %s not retrieved.",
      "Gộp: %s kết quả khối -> %s bản ghi duy nhất -> %s có siêu dữ liệu OpenAlex, %s không lấy được.",
      fmt_int(sum(hits_b)), fmt_int(nrow(G)), fmt_int(nrow(got)), fmt_int(nrow(miss)))
  res
}

#' @export
print.sr_merge <- function(x, ...) {
  k <- stats::setNames(x$flow$n, x$flow$key)
  cat(tr("sysrevR merge (", "Kết quả gộp sysrevR ("), paste(unlist(x$meta$sources), collapse = " + "), ")\n", sep = "")
  cat(sprintf(tr("  block hits %s -> duplicates %s (within %s, across %s) -> unique %s -> not retrieved %s -> corpus %s\n",
                 "  kết quả khối %s -> trùng %s (trong nguồn %s, giữa nguồn %s) -> duy nhất %s -> không lấy được %s -> corpus %s\n"),
              fmt_int(k[["hits_blocks"]]), fmt_int(k[["dup_total"]]), fmt_int(k[["dup_within"]]), fmt_int(k[["dup_across"]]),
              fmt_int(k[["union"]]), fmt_int(k[["not_retrieved"]]), fmt_int(k[["retrieved"]])))
  if ("hits_x" %in% names(k))
    cat(sprintf(tr("  intersection hits %s -> unique %s\n", "  kết quả giao %s -> duy nhất %s\n"), fmt_int(k[["hits_x"]]), fmt_int(k[["unique_x"]])))
  invisible(x)
}
