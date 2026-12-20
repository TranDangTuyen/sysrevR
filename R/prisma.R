# PRISMA 2020 flow (Page et al. 2021, BMJ 372:n71) for a multi-database search, drawn with the PRISMA2020
# package (Haddaway et al. 2022). Left arm: block searches -> corpus. Right arm ("other methods" in the
# template): intersection searches -> title screening.

#' Counts and diagram of the PRISMA 2020 flow
#'
#' @param m An `sr_merge` object.
#' @param cfg The `sr_config` used for the merge.
#' @param screening Output of [sr_screen()] (computed if `NULL` and there are intersection searches).
#' @param analysed Number of corpus records finally analysed, when later steps drop some (for example
#'   records lost in a bibliometrix conversion). Default: every record with OpenAlex metadata.
#' @param draw Draw the diagram (needs the 'PRISMA2020' package; PDF/PNG also need 'rsvg')?
#' @return A data frame of every count with its definition (invisible); files in `<output_dir>/prisma/`.
#' @export
sr_prisma <- function(m, cfg, screening = NULL, analysed = NULL, draw = TRUE) {
  stopifnot(inherits(m, "sr_merge"))
  d <- sr_dirs(cfg)
  K0 <- stats::setNames(m$flow$n, m$flow$key)
  k0 <- function(k) if (k %in% names(K0)) K0[[k]] else 0
  dbs <- intersect(SOURCES, names(m$meta$sources))
  has_x <- length(cfg$intersections) > 0 && !is.null(m$intersections)
  if (has_x && is.null(screening)) screening <- sr_screen(m, cfg)
  n_got <- k0("retrieved")
  n_an <- as.integer(analysed %||% n_got)
  extra <- data.frame(key = c("excluded_after_retrieval", "corpus"), n = c(n_got - n_an, n_an),
                      definition = c("records dropped after retrieval (e.g. bibliometrix conversion)", "records analysed"),
                      stringsAsFactors = FALSE)
  if (has_x) {
    u <- screening$sheet
    n_xu <- nrow(u); n_in <- sum(u$decision == 1)
    n_ex_inc <- sum(u$decision != 1 & u$reason == cfg$screening$include_label)
    n_ex_exc <- sum(u$decision != 1 & u$reason == cfg$screening$exclude_label)
    extra <- rbind(extra, data.frame(
      key = c("dup_x", "screened_x", "excluded_x", "excluded_x_include_rule", "excluded_x_exclude_rule", "hand_decisions",
              "rule_only_outside_openalex", "included_x", "included_x_in_corpus"),
      n = c(k0("hits_x") - n_xu, n_xu, n_xu - n_in, n_ex_inc, n_ex_exc, sum(u$decided_by == "hand"),
            sum(u$rule_only_outside_openalex), n_in, sum(u$in_corpus[u$decision == 1])),
      definition = c("duplicates within and across databases (intersection searches)", "unique intersection records screened",
                     "records excluded at title screening", paste("excluded:", cfg$screening$include_label),
                     paste("excluded:", cfg$screening$exclude_label), "decisions taken by reading the title (overrides file)",
                     "records found only outside OpenAlex and decided by the rule alone (to be read by the authors)",
                     "intersection records included", "included intersection records that are also in the corpus"),
      stringsAsFactors = FALSE))
    if (n_xu != k0("unique_x")) warning("unique intersection records differ between screening and merge", call. = FALSE)
  }
  counts <- rbind(m$flow, extra)
  write_csv_utf8(counts, file.path(d$prisma, "prisma_counts.csv"))
  K <- stats::setNames(counts$n, counts$key); kk <- function(k) if (k %in% names(K)) K[[k]] else 0

  ok <- FALSE
  if (draw) ok <- tryCatch({ suppressWarnings(prisma_draw(cfg, m, kk, dbs, has_x, d$prisma)); TRUE }, error = function(e) {
    say("PRISMA2020 diagram skipped: %s", "Bỏ qua sơ đồ PRISMA2020: %s", conditionMessage(e)); FALSE })
  say("PRISMA: %s block hits -> %s duplicates removed -> %s unique -> %s not retrieved -> corpus %s%s; diagram %s",
      "PRISMA: %s kết quả khối -> bỏ %s trùng -> %s duy nhất -> %s không lấy được -> corpus %s%s; sơ đồ %s",
      fmt_int(kk("hits_blocks")), fmt_int(kk("dup_total")), fmt_int(kk("union")), fmt_int(kk("not_retrieved")), fmt_int(kk("corpus")),
      if (has_x) sprintf(tr("; intersections %s -> %s unique -> %s included (%s outside OpenAlex decided by rule only)",
                            "; giao %s -> %s duy nhất -> giữ %s (%s bản ghi ngoài OpenAlex mới quyết định bằng quy tắc)"),
                         fmt_int(kk("hits_x")), fmt_int(kk("screened_x")), fmt_int(kk("included_x")), fmt_int(kk("rule_only_outside_openalex"))) else "",
      if (ok) tr("drawn", "đã vẽ") else tr("not drawn", "chưa vẽ"))
  invisible(counts)
}

prisma_draw <- function(cfg, m, kk, dbs, has_x, out) {
  if (!requireNamespace("PRISMA2020", quietly = TRUE))
    stop(tr("package PRISMA2020 is not installed (install.packages('PRISMA2020'); PDF/PNG also need 'rsvg')",
            "chưa cài gói PRISMA2020 (install.packages('PRISMA2020'); xuất PDF/PNG cần thêm 'rsvg')"))
  tpl <- utils::read.csv(system.file("extdata", "PRISMA.csv", package = "PRISMA2020"), stringsAsFactors = FALSE)
  set <- function(key, n = NULL, text = NULL, tip = NULL, url = NULL, col = "data") {
    i <- which(tpl[[col]] == key)
    if (!length(i)) return(invisible())
    # PRISMA2020 writes labels and tooltips inside single-quoted Graphviz strings: an apostrophe breaks the
    # PDF/PNG/SVG export ("syntax error ... near ')'"), so it is replaced by a typographic one.
    q <- function(x) if (is.character(x)) gsub("'", "\u2019", x, fixed = TRUE) else x
    n <- q(n); text <- q(text); tip <- q(tip)
    if (!is.null(n)) tpl$n[i] <<- as.character(n)
    if (!is.null(text)) tpl$boxtext[i] <<- text
    if (!is.null(tip)) tpl$tooltips[i] <<- tip
    if (!is.null(url)) tpl$url[i] <<- url
  }
  nB <- sum(cfg$searches$role == "block")
  per_db <- function(pre) paste(sprintf("%s, %s", SOURCE_LABEL[dbs], vapply(dbs, function(s) kk(paste0(pre, s)), 0)), collapse = "; ")
  set("newstud", col = "box", text = "Block searches: analysed corpus",
      tip = sprintf("%d searches in each of %d databases", nB, length(dbs)))
  set("database_results", n = kk("hits_blocks"), text = sprintf("%d databases, %d block searches each", length(dbs), nB),
      tip = paste("Retrieved:", paste(sprintf("%s %s", SOURCE_SHORT[dbs], unlist(m$meta$retrieved_by[dbs])), collapse = "; ")),
      url = "../merge/flow.csv")
  set("database_specific_results", n = per_db("hits_b_"))
  set("register_results", n = NA)
  set("duplicates", n = kk("dup_total"),
      text = sprintf("Duplicate records: %s within and %s across databases", fmt_int(kk("dup_within")), fmt_int(kk("dup_across"))),
      tip = "Within a database: same record ID or two IDs of one work; across databases: DOI, title and year, or the same OpenAlex work",
      url = "prisma_counts.csv")
  set("excluded_automatic", n = NA); set("excluded_other", n = NA)
  set("records_screened", n = kk("union"), text = "Unique records\n(corpus defined by the searches;\nno relevance screening)",
      url = "../merge/records_merged.csv")
  set("records_excluded", n = 0, text = "Records excluded")
  set("dbr_sought_reports", n = kk("union"), text = "Records sought in OpenAlex\n(metadata, abstracts, references)")
  set("dbr_notretrieved_reports", n = kk("not_retrieved"), text = "Records without an\nOpenAlex record", url = "../merge/not_retrieved.csv")
  set("dbr_assessed", n = kk("retrieved"), text = "Records with OpenAlex metadata")
  set("dbr_excluded", n = sprintf("Dropped after retrieval, %d", kk("excluded_after_retrieval")), text = "Records excluded")
  set("new_studies", n = kk("corpus"), text = "Corpus analysed", url = "../merge/corpus.csv")
  if (has_x) {
    xs <- cfg$intersections
    lab <- function(q) cfg$labels[[q]]
    xq <- function(q) paste(sprintf("%s %s", SOURCE_SHORT[dbs], vapply(dbs, function(s) kk(paste0("hits_", q, "_", s)), 0)), collapse = ", ")
    nx <- function(qs) sum(vapply(qs, function(q) sum(vapply(dbs, function(s) kk(paste0("hits_", q, "_", s)), 0)), 0))
    boxes <- list(xs[1], if (length(xs) >= 2) xs[2], if (length(xs) >= 3) xs[-(1:2)])
    keys <- c("website_results", "organisation_results", "citations_results")
    for (b in 1:3) if (length(boxes[[b]]))
      set(keys[b], n = nx(boxes[[b]]), text = paste(vapply(boxes[[b]], function(q) sprintf("%s (%s)", lab(q), xq(q)), ""), collapse = "\nand "))
    set("new_reports", n = kk("included_x"), text = "Intersection records included")
    set("othstud", col = "box", text = "Intersection searches: title screening",
        tip = sprintf("%d searches in each database", length(xs)))
    set("other_sought_reports", n = kk("screened_x"), text = "Unique records after removing\nduplicates within and across databases",
        url = "screening_sheet.csv")
    set("other_notretrieved_reports", n = kk("dup_x"), text = "Duplicates removed\n(within and across databases)")
    nn <- kk("rule_only_outside_openalex")
    set("other_assessed", n = kk("screened_x"),
        text = sprintf("Titles screened (declared rule;\n%d decisions taken by hand%s)", kk("hand_decisions"),
                       if (nn > 0) sprintf(";\n%d records outside OpenAlex\nawaiting a check by the authors", nn) else ""),
        url = "screening_sheet.csv")
    set("other_excluded", n = sprintf("%s, %d; %s, %d", cfg$screening$include_label, kk("excluded_x_include_rule"),
                                      cfg$screening$exclude_label, kk("excluded_x_exclude_rule")),
        text = "Records excluded", url = "screening_sheet.csv")
  }
  utils::write.csv(tpl, file.path(out, "PRISMA2020_data.csv"), row.names = FALSE)
  dat <- PRISMA2020::PRISMA_data(tpl)
  args <- list(data = dat, previous = FALSE, other = has_x, detail_databases = TRUE, fontsize = 10)
  PRISMA2020::PRISMA_save(do.call(PRISMA2020::PRISMA_flowdiagram, c(args, interactive = TRUE)),
                          file.path(out, "prisma_flow.html"), overwrite = TRUE)
  static <- do.call(PRISMA2020::PRISMA_flowdiagram, c(args, interactive = FALSE))
  # keep the Graphviz source: lets a failed PDF/PNG export be traced to the offending line
  dot <- tryCatch(static$x$diagram, error = function(e) NULL)
  if (is.character(dot)) writeLines(dot, file.path(out, "prisma_flow.gv"), useBytes = TRUE)
  for (ext in c("pdf", "png", "svg"))
    tryCatch(PRISMA2020::PRISMA_save(static, file.path(out, paste0("prisma_flow.", ext)), overwrite = TRUE),
             error = function(e) say("  prisma_flow.%s not written: %s", "  không ghi được prisma_flow.%s: %s", ext, conditionMessage(e)))
  invisible(TRUE)
}
