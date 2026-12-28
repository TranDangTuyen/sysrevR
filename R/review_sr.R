# Full systematic-review stages after the searches (sysrevR 1.3.0):
#   sr_screen_blind()    one blinded title/abstract worksheet per reviewer (abstracts from OpenAlex)
#   sr_screen_collect()  gathers the blinded worksheets, Cohen's kappa, writes the decisions to review_sheet.csv
#   sr_fulltext_sheet()  full-text eligibility worksheets (all records for R1, a check sample for R2)
#   sr_fulltext_apply()  full-text counts, reasons for exclusion, list of included studies
#   sr_extract_sheet()   data-extraction and appraisal worksheets declared in sysrev.yml (section `review:`)
#   sr_extract_collect() extraction table and the discrepancies of the check sample
#   sr_snowball()        one round of backward and forward citation searching in OpenAlex
#   sr_prisma_review()   PRISMA 2020 flow of the review (intersection searches -> included studies)
# The worksheets are never overwritten: values already typed are kept when they are written again.
# Reviewers' worksheets never show the rule decision, suggestions or the other reviewer's decisions.

DEFAULT_REASONS <- c(
  E1 = "not about financial or investment decisions",
  E2 = "no financial asset",
  E3 = "component of the review question not used in the model",
  E4 = "not a quantitative study",
  E5 = "ineligible publication type (abstract only / thesis / duplicate version)",
  E6 = "outside the time window",
  E7 = "language not readable")

APPRAISAL_LEVELS <- c("yes", "no", "unclear")

# `review:` section of sysrev.yml: reasons for exclusion, extraction fields, appraisal items, check share.
parse_review <- function(x) {
  x <- x %||% list()
  rs <- unlist(x$reasons %||% list())
  if (!length(rs)) rs <- DEFAULT_REASONS
  if (is.null(names(rs)) || any(!nzchar(names(rs)))) sr_abort("review$reasons must map codes to labels (E1: ...).")
  fields <- x$extraction %||% list()
  if (length(fields) && is.null(names(fields))) sr_abort("review$extraction must be a named list of fields.")
  ex <- lapply(names(fields), function(n) {
    f <- fields[[n]]
    if (is.character(f)) list(label = f[1], options = NULL)
    else list(label = as.character(f$label %||% n), options = as.character(unlist(f$options)))
  })
  names(ex) <- names(fields)
  ap <- unlist(x$appraisal %||% list())
  if (length(ap) && is.null(names(ap))) sr_abort("review$appraisal must map item codes to questions (Q1: ...).")
  nm <- c(names(ex), names(ap))
  bad <- nm[!valid_name(nm)]
  if (length(bad)) sr_abort("Invalid field name(s) in review: %s (letters, digits, _; start with a letter).", paste(bad, collapse = ", "))
  if (anyDuplicated(nm)) sr_abort("Field names repeated in review$extraction / review$appraisal.")
  share <- as.numeric(x$check_share %||% 0.2)
  if (is.na(share) || share < 0 || share > 1) sr_abort("review$check_share must be between 0 and 1.")
  list(reasons = rs, extraction = ex, appraisal = ap, check = share,
       seed = as.integer(x$seed %||% 2026L), calibration = as.integer(x$calibration %||% 50L))
}

review_dirs <- function(cfg) {
  d <- list(blind = file.path(sr_dirs(cfg)$prisma, "blind"), fulltext = file.path(cfg$output_dir, "fulltext"),
            extraction = file.path(cfg$output_dir, "extraction"), review = file.path(cfg$output_dir, "review"))
  for (p in d) dir.create(p, showWarnings = FALSE, recursive = TRUE)
  d
}
rv_cfg <- function(cfg) cfg$review %||% parse_review(NULL)

# Existing worksheet with this stem (xlsx or csv), or NA.
sheet_path <- function(dir, stem) {
  for (e in c("xlsx", "csv")) { f <- file.path(dir, paste0(stem, ".", e)); if (file.exists(f)) return(f) }
  NA_character_
}
sheet_old <- function(dir, stem) { f <- sheet_path(dir, stem); if (is.na(f)) NULL else cite_read(f) }

# Copy values already typed in `old` (same id) into `w`.
keep_typed <- function(w, old, cols) {
  if (is.null(old) || !nrow(old) || !"id" %in% names(old)) return(w)
  i <- match(w$id, old$id)
  for (cn in intersect(cols, names(old))) {
    v <- old[[cn]][i]
    ok <- !is.na(i) & nzchar(ifelse(is.na(v), "", v))
    w[[cn]][ok] <- v[ok]
  }
  w
}

# Worksheet as .xlsx (drop-down lists for the columns named in `lists`, a visible `codes` sheet) or .csv.
sheet_write <- function(w, dir, stem, format = "xlsx", lists = list(), codes = NULL) {
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  w[] <- lapply(w, function(v) { v <- as.character(v); v[is.na(v)] <- ""; v })
  if (format == "xlsx" && !requireNamespace("openxlsx", quietly = TRUE)) {
    say("Package 'openxlsx' not installed: worksheet written as CSV (%s).", paste0(stem, ".csv"))
    format <- "csv"
  }
  other <- file.path(dir, paste0(stem, if (format == "xlsx") ".csv" else ".xlsx"))
  if (file.exists(other)) unlink(other)                      # one current file per worksheet
  file <- file.path(dir, paste0(stem, ".", format))
  if (format == "csv") {
    write_csv_bom(w, file)
    if (!is.null(codes)) write_csv_bom(codes, file.path(dir, paste0(stem, "_codes.csv")))
    return(file)
  }
  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "sheet")
  if (!is.null(codes)) { openxlsx::addWorksheet(wb, "codes"); openxlsx::writeData(wb, "codes", codes) }
  lists <- lists[names(lists) %in% names(w) & lengths(lists) > 0]
  if (length(lists)) {
    openxlsx::addWorksheet(wb, "lists", visible = FALSE)
    for (k in seq_along(lists)) openxlsx::writeData(wb, "lists", data.frame(v = lists[[k]]), startCol = k, colNames = FALSE)
  }
  openxlsx::writeData(wb, "sheet", w, withFilter = TRUE)
  openxlsx::addStyle(wb, "sheet", openxlsx::createStyle(textDecoration = "bold", fgFill = "#DDDDDD"),
                     rows = 1, cols = seq_along(w), gridExpand = TRUE)
  n <- nrow(w)
  if (n) for (k in seq_along(lists)) {
    j <- match(names(lists)[k], names(w)); L <- openxlsx::int2col(k)
    openxlsx::dataValidation(wb, "sheet", cols = j, rows = 2:(n + 1), type = "list",
                             value = sprintf("'lists'!$%s$1:$%s$%d", L, L, length(lists[[k]])))
    openxlsx::addStyle(wb, "sheet", openxlsx::createStyle(fgFill = "#FFF2CC"), rows = 2:(n + 1), cols = j, gridExpand = TRUE)
  }
  wide <- c(title = 60, abstract = 90, note = 30, final_note = 30)
  j <- match(names(wide), names(w))
  if (any(!is.na(j))) openxlsx::setColWidths(wb, "sheet", cols = j[!is.na(j)], widths = unname(wide[!is.na(j)]))
  openxlsx::freezePane(wb, "sheet", firstRow = TRUE)
  openxlsx::saveWorkbook(wb, file, overwrite = TRUE)
  file
}

# Stable check sample: ids already drawn keep their status; new ids are drawn with the same share.
stable_sample <- function(ids, share, seed, file) {
  old <- if (file.exists(file)) read_csv_any(file) else data.frame(id = character(0), check = character(0), stringsAsFactors = FALSE)
  new <- setdiff(ids, old$id)
  if (length(new)) {
    k <- min(length(new), ceiling(share * length(new)))
    pick <- if (k > 0) with_seed(seed + nrow(old), new[sample.int(length(new), k)]) else character(0)
    old <- rbind(old, data.frame(id = new, check = ifelse(new %in% pick, "1", "0"), stringsAsFactors = FALSE))
    write_csv_bom(old, file)
  }
  old$id[old$check == "1" & old$id %in% ids]
}

# ---- OpenAlex works of review records (abstracts, open-access links) ----------------------------------
x_pool <- function(cfg, m = NULL) {
  pool <- if (!is.null(m)) m$works else list()
  if ("openalex" %in% cfg$sources) for (q in cfg$searches$qid[cfg$searches$role == "intersection"]) {
    f <- state_file(cfg, "openalex", q)
    if (file.exists(f)) for (w in readRDS(f)$records) {
      k <- W_of(chr1(w$id)); if (!is.na(k) && is.null(pool[[k]])) pool[[k]] <- w
    }
  }
  pool
}

x_works <- function(cfg, ids, dois, pool, lookup = TRUE) {
  d <- sr_dirs(cfg)
  ids <- as.character(ids)
  W <- ifelse(grepl("openalex\\.org/W|^W[0-9]+$", ids), W_of(ids), NA_character_)
  dois <- clean_doi(ifelse(is.na(dois) | !nzchar(dois), ifelse(grepl("^doi:", ids), sub("^doi:", "", ids), NA), dois))
  out <- lapply(W, function(k) if (!is.na(k)) pool[[k]] else NULL)
  miss_w <- unique(W[!is.na(W) & vapply(out, is.null, TRUE)])
  if (length(miss_w)) {
    f <- file.path(d$enrich, "openalex_by_id.rds")
    L <- if (lookup) tryCatch(oa_lookup_ids(miss_w, f), error = function(e) {
      say("  OpenAlex not reachable (%s): abstracts left empty.", conditionMessage(e)); NULL }) else NULL
    if (is.null(L) && file.exists(f)) L <- readRDS(f)
    for (i in which(!is.na(W) & vapply(out, is.null, TRUE))) out[i] <- list(L[[W[i]]])
  }
  need <- which(vapply(out, function(w) !is_found(w), TRUE) & !is.na(dois))
  if (length(need)) {
    f <- file.path(d$enrich, "openalex_by_doi.rds")
    C <- if (lookup) tryCatch(oa_lookup_doi(unique(dois[need]), f), error = function(e) {
      say("  OpenAlex not reachable (%s): abstracts left empty.", conditionMessage(e)); NULL }) else NULL
    if (is.null(C) && file.exists(f)) C <- readRDS(f)
    for (i in need) out[i] <- list(C[[dois[i]]])
  }
  out
}

w_abs <- function(w) if (is_found(w)) { a <- oa_abstract(w); if (is.na(a)) "" else a } else ""
w_oa <- function(w) if (is_found(w)) as.character(w$open_access$oa_url %||% w$best_oa_location$landing_page_url %||% "")[1] else ""
doi_url <- function(doi) ifelse(is.na(doi) | !nzchar(doi), "", paste0("https://doi.org/", doi))

records_of <- function(x) {
  u <- if (is.data.frame(x)) x else { if (is.null(x$sheet)) sr_abort("No screening records (no intersection searches?)."); x$sheet }
  if (!all(c("id", "title") %in% names(u))) sr_abort("Records need columns id and title.")
  col <- function(n) if (n %in% names(u)) as.character(u[[n]]) else rep("", nrow(u))
  data.frame(id = as.character(u$id), year = col("year"), type = col("type"), source = col("source"), title = col("title"),
             doi = clean_doi(col("doi")), stringsAsFactors = FALSE)
}

#' Blinded title and abstract worksheets, one per reviewer
#'
#' Writes `<output_dir>/prisma/blind/<name>_<reviewer>.xlsx` (or `.csv`): every record to screen, in the
#' same random order for all reviewers, with its title, abstract (from OpenAlex, looked up by OpenAlex ID
#' or DOI) and links to the DOI and to an open-access copy. The worksheets do not show the decision of
#' the title rule, suggestions, or the other reviewers' decisions. The first `calibration` rows (see the
#' `review:` section of `sysrev.yml`, default 50) are marked for a joint calibration exercise. Each
#' reviewer fills `decision` (1 keep, 0 exclude), optionally `reason` (codes of `review$reasons`) and
#' `note`. Values already typed are kept when the worksheets are written again; new records are added
#' at the end.
#' @param x Output of [sr_screen()] (intersection records) or a data frame of records with columns `id`
#'   and `title` (and optionally `year`, `type`, `source`, `doi`), e.g. the candidates of [sr_snowball()].
#' @param cfg The `sr_config`.
#' @param m An `sr_merge` (for the OpenAlex works of the corpus; computed when needed).
#' @param reviewers Reviewer codes, one worksheet each.
#' @param name Stem of the worksheets (`"screen"` for the intersection records, e.g. `"snowball"` otherwise).
#' @param ids Optional record IDs to restrict the worksheets to.
#' @param abstracts Add abstracts and open-access links from OpenAlex?
#' @param lookup Look up in OpenAlex the records not yet in the local caches?
#' @param format `"xlsx"` (needs 'openxlsx'; drop-down lists) or `"csv"`.
#' @return The paths of the worksheets (invisible).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' s <- sr_screen(sr_merge(cfg), cfg)
#' p <- sr_screen_blind(s, cfg, abstracts = FALSE, format = "csv")
#' names(read.csv(p[["R1"]]))
#' @export
sr_screen_blind <- function(x, cfg, m = NULL, reviewers = c("R1", "R2"), name = "screen", ids = NULL,
                            abstracts = TRUE, lookup = TRUE, format = c("xlsx", "csv")) {
  format <- match.arg(format)
  if (!length(reviewers) || any(!valid_name(reviewers))) sr_abort("Reviewer codes must start with a letter (e.g. R1, R2).")
  if (!valid_name(name)) sr_abort("`name` must start with a letter (letters, digits, _).")
  rv <- rv_cfg(cfg); dd <- review_dirs(cfg)
  u <- records_of(x)
  if (!is.null(ids)) u <- u[W_of(u$id) %in% W_of(ids), , drop = FALSE]
  if (!nrow(u)) sr_abort("No records to screen.")
  abs <- oa <- rep("", nrow(u))
  if (abstracts) {
    if (is.null(m) && !is.data.frame(x)) m <- sr_merge(cfg, write = FALSE)
    W <- x_works(cfg, u$id, u$doi, x_pool(cfg, m), lookup)
    abs <- vapply(W, w_abs, ""); oa <- vapply(W, w_oa, "")
  }
  # one order for every reviewer: the order of an existing worksheet, new records shuffled at the end
  old1 <- sheet_old(dd$blind, paste0(name, "_", reviewers[1]))
  known <- if (!is.null(old1)) intersect(old1$id[order(suppressWarnings(as.integer(old1$seq)))], u$id) else character(0)
  rest <- setdiff(u$id, known)
  rest <- if (length(rest) > 1) with_seed(rv$seed + length(known), rest[sample.int(length(rest))]) else rest
  o <- match(c(known, rest), u$id)
  w <- data.frame(seq = seq_along(o), id = u$id[o], calibration = ifelse(seq_along(o) <= rv$calibration, "1", ""),
                  year = u$year[o], type = u$type[o], source = u$source[o], title = u$title[o], abstract = abs[o],
                  doi_url = doi_url(u$doi[o]), oa_url = oa[o], decision = "", reason = "", note = "", stringsAsFactors = FALSE)
  codes <- data.frame(code = c("1", "0", names(rv$reasons)),
                      meaning = c("keep (read the full text)", "exclude", unname(rv$reasons)), stringsAsFactors = FALSE)
  files <- character(0)
  for (r in reviewers) {
    wr <- keep_typed(w, sheet_old(dd$blind, paste0(name, "_", r)), c("decision", "reason", "note"))
    files[r] <- sheet_write(wr, dd$blind, paste0(name, "_", r), format,
                            lists = list(decision = c("1", "0"), reason = names(rv$reasons)), codes = codes)
  }
  say("Blinded worksheets (%s): %d records, %d with an abstract, first %d for calibration; %s.",
      name, nrow(w), sum(nzchar(abs)), min(rv$calibration, nrow(w)), paste(basename(files), collapse = ", "))
  invisible(files)
}

#' Gather the blinded worksheets
#'
#' Reads the worksheets of [sr_screen_blind()], writes `<name>_collected.csv` (one row per record, the
#' reviewers' decisions side by side, `final` and `final_note` for the disagreements, kept on rewrite) and
#' reports Cohen's kappa overall and on the calibration rows. With `name = "screen"`, the decisions are
#' also written to `review_sheet.csv` (columns `decision_<reviewer>`, `note_<reviewer>`, `final`), so that
#' [sr_screen_apply()] turns them into the overrides file as before.
#' @param cfg The `sr_config`.
#' @param s Output of [sr_screen()] (used with `name = "screen"`; computed when `NULL`).
#' @param reviewers Reviewer codes.
#' @param name Stem of the worksheets.
#' @return A list (invisible): `collected` (data frame), `agreement` and `calibration` (`sr_agreement`
#'   objects when two reviewers), `file`.
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' s <- sr_screen(sr_merge(cfg), cfg)
#' p <- sr_screen_blind(s, cfg, abstracts = FALSE, format = "csv")
#' for (r in names(p)) {
#'   w <- read.csv(p[[r]]); w$decision <- 1
#'   write.csv(w, p[[r]], row.names = FALSE)
#' }
#' sr_screen_collect(cfg, s)$agreement
#' @export
sr_screen_collect <- function(cfg, s = NULL, reviewers = c("R1", "R2"), name = "screen") {
  dd <- review_dirs(cfg)
  W <- lapply(reviewers, function(r) sheet_old(dd$blind, paste0(name, "_", r)))
  names(W) <- reviewers
  miss <- reviewers[vapply(W, is.null, TRUE)]
  if (length(miss)) sr_abort("Worksheet not found for %s (write it with sr_screen_blind()).", paste(miss, collapse = ", "))
  base <- W[[1]]
  C <- data.frame(id = base$id, seq = base$seq, calibration = base$calibration, title = base$title, stringsAsFactors = FALSE)
  for (r in reviewers) {
    i <- match(C$id, W[[r]]$id)
    g <- function(cn) { v <- W[[r]][[cn]][i]; v[is.na(v)] <- ""; v }
    C[[paste0("decision_", r)]] <- g("decision")
    C[[paste0("reason_", r)]] <- g("reason")
    C[[paste0("note_", r)]] <- g("note")
  }
  C$final <- ""; C$final_note <- ""
  f <- file.path(dd$blind, paste0(name, "_collected.csv"))
  if (file.exists(f)) C <- keep_typed(C, read_csv_any(f), c("final", "final_note"))
  write_csv_bom(C, f)
  ag <- cal <- NULL
  if (length(reviewers) >= 2) {
    ag <- sr_screen_agreement(C, reviewers[1:2])
    k <- C$calibration == "1"
    if (any(k)) cal <- sr_screen_agreement(C[k, , drop = FALSE], reviewers[1:2])
  }
  if (identical(name, "screen")) {
    s <- s %||% sr_screen(sr_merge(cfg, write = FALSE), cfg, write = FALSE)
    rs <- sr_screen_sheet(s, cfg, which = "all", reviewers = reviewers)
    w <- read_csv_any(attr(rs, "file"))
    i <- match(w$id, C$id)
    for (r in reviewers) {
      dv <- C[[paste0("decision_", r)]][i]
      nt <- paste0(C[[paste0("reason_", r)]][i], ifelse(nzchar(C[[paste0("reason_", r)]][i]) & nzchar(C[[paste0("note_", r)]][i]), ": ", ""),
                   C[[paste0("note_", r)]][i])
      ok <- !is.na(i) & nzchar(ifelse(is.na(dv), "", dv))
      w[[paste0("decision_", r)]][ok] <- dv[ok]
      w[[paste0("note_", r)]][ok] <- nt[ok]
    }
    fv <- C$final[i]; ok <- !is.na(i) & nzchar(ifelse(is.na(fv), "", fv))
    w$final[ok] <- fv[ok]; w$final_note[ok] <- C$final_note[i][ok]
    write_csv_bom(w, attr(rs, "file"))
    say("Decisions copied to %s; apply them with sr_screen_apply(cfg).", attr(rs, "file"))
  }
  n_dec <- vapply(reviewers, function(r) sum(!is.na(parse_decision(C[[paste0("decision_", r)]]))), 0L)
  say("Collected %s: %d records; decided %s.", name, nrow(C), paste(sprintf("%s %d", reviewers, n_dec), collapse = ", "))
  invisible(list(collected = C, agreement = ag, calibration = cal, file = f))
}

# ---- full text ---------------------------------------------------------------------------------------
included_after_screening <- function(cfg, s = NULL, m = NULL) {
  s <- s %||% sr_screen(m %||% sr_merge(cfg, write = FALSE), cfg, write = FALSE)
  u <- records_of(s)
  u[s$sheet$decision == 1, , drop = FALSE]
}

#' Full-text eligibility worksheets
#'
#' Writes `<output_dir>/fulltext/fulltext_<reviewer>.xlsx`: the first reviewer assesses every record kept
#' at title/abstract screening; the other reviewers assess an independent check sample (share
#' `review$check_share` of `sysrev.yml`, default 20%, drawn once and kept). Columns to fill: `retrieved`
#' (1 full text obtained, 0 not retrieved), `decision` (1 include, 0 exclude), `reason` (code of
#' `review$reasons`) and `note`.
#' @param cfg The `sr_config`.
#' @param s Output of [sr_screen()] after the screening decisions are applied (computed when `NULL`).
#' @param m An `sr_merge` (computed when needed).
#' @param extra Optional data frame of further records to assess (columns `id`, `title`, ...), e.g. the
#'   snowballing records kept at screening; they are marked `origin = "other"`.
#' @param reviewers Reviewer codes; the first assesses every record.
#' @param lookup Look up open-access links in OpenAlex?
#' @param format `"xlsx"` or `"csv"`.
#' @return The paths of the worksheets (invisible).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' p <- sr_fulltext_sheet(cfg, lookup = FALSE, format = "csv")
#' read.csv(p[["R1"]])[, c("id", "retrieved", "decision", "reason")]
#' @export
sr_fulltext_sheet <- function(cfg, s = NULL, m = NULL, extra = NULL, reviewers = c("R1", "R2"),
                              lookup = TRUE, format = c("xlsx", "csv")) {
  format <- match.arg(format)
  rv <- rv_cfg(cfg); dd <- review_dirs(cfg)
  if (is.null(m) && is.null(s)) m <- sr_merge(cfg, write = FALSE)
  u <- included_after_screening(cfg, s, m)
  u$origin <- rep("database", nrow(u))
  if (!is.null(extra) && nrow(extra)) {
    e <- records_of(extra); e$origin <- "other"
    u <- rbind(u, e[!e$id %in% u$id, , drop = FALSE])
  }
  if (!nrow(u)) sr_abort("No record was kept at screening.")
  W <- x_works(cfg, u$id, u$doi, x_pool(cfg, m), lookup)
  w <- data.frame(seq = seq_len(nrow(u)), id = u$id, origin = u$origin, year = u$year, type = u$type, source = u$source,
                  title = u$title, doi_url = doi_url(u$doi), oa_url = vapply(W, w_oa, ""),
                  retrieved = "", decision = "", reason = "", note = "", stringsAsFactors = FALSE)
  codes <- data.frame(code = c("retrieved 1", "retrieved 0", "decision 1", "decision 0", names(rv$reasons)),
                      meaning = c("full text obtained", "full text not retrieved", "include", "exclude", unname(rv$reasons)),
                      stringsAsFactors = FALSE)
  chk <- stable_sample(w$id, rv$check, rv$seed, file.path(dd$fulltext, "fulltext_check_sample.csv"))
  files <- character(0)
  for (k in seq_along(reviewers)) {
    r <- reviewers[k]
    wr <- if (k == 1) w else w[w$id %in% chk, , drop = FALSE]
    wr <- keep_typed(wr, sheet_old(dd$fulltext, paste0("fulltext_", r)), c("retrieved", "decision", "reason", "note"))
    files[r] <- sheet_write(wr, dd$fulltext, paste0("fulltext_", r), format,
                            lists = list(retrieved = c("1", "0"), decision = c("1", "0"), reason = names(rv$reasons)), codes = codes)
  }
  say("Full-text worksheets: %d records for %s, check sample of %d for %s.", nrow(w), reviewers[1], length(chk),
      paste(reviewers[-1], collapse = ", "))
  invisible(files)
}

#' Apply the full-text assessments
#'
#' Combines the full-text worksheets: the first reviewer's assessment stands unless a checking reviewer
#' disagrees; disagreements are listed in `fulltext/fulltext_disagreements.csv`, where `final` and
#' `final_reason` settle them (kept on rewrite). Writes `fulltext_counts.csv` (records sought, not
#' retrieved, assessed, excluded by reason, included, still pending), `fulltext_excluded.csv` (PRISMA
#' 2020 item 16b) and `included_studies.csv`.
#' @param cfg The `sr_config`.
#' @param reviewers Reviewer codes used in [sr_fulltext_sheet()].
#' @return An object of class `sr_fulltext` (invisible): `counts`, `included`, `excluded`,
#'   `disagreements`, `pending`, `agreement`.
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' p <- sr_fulltext_sheet(cfg, lookup = FALSE, format = "csv")
#' w <- read.csv(p[["R1"]]); w$retrieved <- 1; w$decision <- 1
#' write.csv(w, p[["R1"]], row.names = FALSE)
#' sr_fulltext_apply(cfg)
#' @export
sr_fulltext_apply <- function(cfg, reviewers = c("R1", "R2")) {
  rv <- rv_cfg(cfg); dd <- review_dirs(cfg)
  A <- sheet_old(dd$fulltext, paste0("fulltext_", reviewers[1]))
  if (is.null(A)) sr_abort("Full-text worksheet not found (write it with sr_fulltext_sheet()).")
  ret <- parse_decision(A$retrieved); d1 <- parse_decision(A$decision)
  dec <- d1; why <- A$reason
  dis <- NULL; ag <- NULL
  for (r in reviewers[-1]) {
    B <- sheet_old(dd$fulltext, paste0("fulltext_", r))
    if (is.null(B)) next
    i <- match(A$id, B$id); d2 <- parse_decision(B$decision[i])
    both <- !is.na(d1) & !is.na(d2)
    if (is.null(ag) && any(both)) {
      P <- data.frame(id = A$id[both], title = A$title[both], a = d1[both], b = d2[both], stringsAsFactors = FALSE)
      names(P) <- c("id", "title", paste0("decision_", c(reviewers[1], r)))
      ag <- sr_screen_agreement(P, c(reviewers[1], r))
    }
    k <- which(both & d1 != d2)
    if (length(k)) dis <- rbind(dis, data.frame(id = A$id[k], title = A$title[k], checker = r,
                                                 decision_first = d1[k], reason_first = A$reason[k],
                                                 decision_check = d2[k], reason_check = B$reason[i][k], stringsAsFactors = FALSE))
  }
  ff <- file.path(dd$fulltext, "fulltext_disagreements.csv")
  if (!is.null(dis)) {
    dis$final <- ""; dis$final_reason <- ""; dis$final_note <- ""
    if (file.exists(ff)) dis <- keep_typed(dis, read_csv_any(ff), c("final", "final_reason", "final_note"))
    write_csv_bom(dis, ff)
    j <- match(A$id, dis$id); fin <- parse_decision(dis$final[j])
    open <- !is.na(j) & is.na(fin)
    dec[!is.na(j) & !is.na(fin)] <- fin[!is.na(j) & !is.na(fin)]
    fr <- dis$final_reason[j]; use <- !is.na(j) & !is.na(fin) & nzchar(ifelse(is.na(fr), "", fr))
    why[use] <- fr[use]
    dec[open] <- NA_integer_
  }
  nr <- !is.na(ret) & ret == 0
  ok <- !is.na(ret) & ret == 1
  pend <- is.na(ret) | (ok & is.na(dec))
  inc <- ok & !is.na(dec) & dec == 1
  exc <- ok & !is.na(dec) & dec == 0
  code <- ifelse(nzchar(why), why, "unspecified")
  lab <- ifelse(code %in% names(rv$reasons), unname(rv$reasons[code]), "reason not given")
  rtab <- table(factor(code[exc], levels = unique(c(names(rv$reasons), "unspecified"))))
  rtab <- rtab[rtab > 0]
  counts <- data.frame(
    key = c("sought", "not_retrieved", "assessed", "excluded", if (length(rtab)) paste0("excluded_", names(rtab)) else character(0),
            "included", "pending"),
    n = c(nrow(A), sum(nr), sum(ok & !pend), sum(exc), as.integer(rtab), sum(inc), sum(pend)),
    definition = c("reports sought for retrieval", "reports not retrieved", "reports assessed for eligibility",
                   "reports excluded",
                   if (length(rtab)) paste("excluded:", ifelse(names(rtab) %in% names(rv$reasons), rv$reasons[names(rtab)], "reason not given")) else character(0),
                   "studies included", "records still to be assessed (or disagreements to settle)"), stringsAsFactors = FALSE)
  keep <- c("id", "origin", "year", "type", "source", "title", "doi_url")
  incl <- A[inc, intersect(keep, names(A)), drop = FALSE]
  excl <- A[exc, intersect(keep, names(A)), drop = FALSE]
  if (nrow(excl)) { excl$reason <- code[exc]; excl$reason_label <- lab[exc] }
  write_csv_utf8(counts, file.path(dd$fulltext, "fulltext_counts.csv"))
  write_csv_bom(incl, file.path(dd$fulltext, "included_studies.csv"))
  write_csv_bom(excl, file.path(dd$fulltext, "fulltext_excluded.csv"))
  say("Full text: %d sought, %d not retrieved, %d assessed, %d excluded, %d included, %d pending.",
      nrow(A), sum(nr), sum(ok & !pend), sum(exc), sum(inc), sum(pend))
  if (!is.null(dis)) say("  %d disagreements with the check sample: settle them in %s.", nrow(dis), ff)
  invisible(structure(list(counts = counts, included = incl, excluded = excl, disagreements = dis,
                           pending = A[pend, intersect(keep, names(A)), drop = FALSE], agreement = ag), class = "sr_fulltext"))
}

#' @export
print.sr_fulltext <- function(x, ...) {
  cat(tr("sysrevR full-text assessment\n"))
  print(x$counts[, c("key", "n")], row.names = FALSE)
  if (!is.null(x$agreement)) print(x$agreement)
  invisible(x)
}

# ---- extraction and appraisal ------------------------------------------------------------------------
#' Data-extraction and appraisal worksheets
#'
#' One row per included study (`fulltext/included_studies.csv` by default) and one column per field of
#' `review$extraction` and item of `review$appraisal` in `sysrev.yml` (appraisal answers: yes, no,
#' unclear). The first reviewer extracts every study; the other reviewers check a sample (share
#' `review$check_share`). A codebook (`extraction/codebook.csv`) lists the fields.
#' @param cfg The `sr_config`.
#' @param studies Data frame of studies (columns `id`, `title`, ...); default the included studies.
#' @param reviewers Reviewer codes.
#' @param format `"xlsx"` or `"csv"`.
#' @return The paths of the worksheets (invisible).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' cfg$review$extraction <- list(method = list(label = "Model family", options = c("RL", "other")))
#' cfg$review$appraisal <- c(Q1 = "Out-of-sample test separated in time?")
#' st <- data.frame(id = c("W1", "W2"), title = c("A", "B"))
#' p <- sr_extract_sheet(cfg, studies = st, format = "csv")
#' names(read.csv(p[["R1"]]))
#' @export
sr_extract_sheet <- function(cfg, studies = NULL, reviewers = c("R1", "R2"), format = c("xlsx", "csv")) {
  format <- match.arg(format)
  rv <- rv_cfg(cfg); dd <- review_dirs(cfg)
  if (!length(rv$extraction) && !length(rv$appraisal))
    sr_abort("No extraction fields or appraisal items: add them to the `review:` section of sysrev.yml.")
  if (is.null(studies)) {
    f <- file.path(dd$fulltext, "included_studies.csv")
    if (!file.exists(f)) sr_abort("%s not found: run sr_fulltext_apply() first.", f)
    studies <- read_csv_any(f)
  }
  if (!nrow(studies)) sr_abort("No study to extract.")
  col <- function(n) if (n %in% names(studies)) as.character(studies[[n]]) else rep("", nrow(studies))
  w <- data.frame(id = col("id"), year = col("year"), title = col("title"),
                  doi_url = if ("doi_url" %in% names(studies)) col("doi_url") else doi_url(clean_doi(col("doi"))),
                  stringsAsFactors = FALSE)
  fields <- c(names(rv$extraction), names(rv$appraisal))
  for (fn in fields) w[[fn]] <- ""
  w$note <- ""
  lists <- c(lapply(rv$extraction, function(f) f$options), lapply(rv$appraisal, function(q) APPRAISAL_LEVELS))
  lists <- lists[lengths(lists) > 0]
  book <- data.frame(field = fields,
                     part = c(rep("extraction", length(rv$extraction)), rep("appraisal", length(rv$appraisal))),
                     label = c(vapply(rv$extraction, function(f) f$label, ""), unname(rv$appraisal)),
                     options = c(vapply(rv$extraction, function(f) paste(f$options, collapse = " | "), ""),
                                 rep(paste(APPRAISAL_LEVELS, collapse = " | "), length(rv$appraisal))),
                     stringsAsFactors = FALSE)
  write_csv_bom(book, file.path(dd$extraction, "codebook.csv"))
  chk <- stable_sample(w$id, rv$check, rv$seed, file.path(dd$extraction, "extraction_check_sample.csv"))
  files <- character(0)
  for (k in seq_along(reviewers)) {
    r <- reviewers[k]
    wr <- if (k == 1) w else w[w$id %in% chk, , drop = FALSE]
    wr <- keep_typed(wr, sheet_old(dd$extraction, paste0("extraction_", r)), c(fields, "note"))
    files[r] <- sheet_write(wr, dd$extraction, paste0("extraction_", r), format, lists = lists,
                            codes = book[, c("field", "label", "options")])
  }
  say("Extraction worksheets: %d studies, %d fields; check sample of %d.", nrow(w), length(fields), length(chk))
  invisible(files)
}

#' Collect the extraction
#'
#' Writes `extraction/extraction.csv` (the first reviewer's table) and `extraction/discrepancies.csv`
#' (every field where a checking reviewer differs), and returns the share of agreeing fields.
#' @param cfg The `sr_config`.
#' @param reviewers Reviewer codes used in [sr_extract_sheet()].
#' @return A list (invisible): `data`, `discrepancies`, `agreement` (share of agreeing filled fields).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' cfg$review$appraisal <- c(Q1 = "Out-of-sample test?")
#' p <- sr_extract_sheet(cfg, studies = data.frame(id = "W1", title = "A"), format = "csv")
#' sr_extract_collect(cfg)$agreement
#' @export
sr_extract_collect <- function(cfg, reviewers = c("R1", "R2")) {
  rv <- rv_cfg(cfg); dd <- review_dirs(cfg)
  A <- sheet_old(dd$extraction, paste0("extraction_", reviewers[1]))
  if (is.null(A)) sr_abort("Extraction worksheet not found (write it with sr_extract_sheet()).")
  fields <- intersect(c(names(rv$extraction), names(rv$appraisal)), names(A))
  D <- NULL; n_both <- 0L; n_same <- 0L
  for (r in reviewers[-1]) {
    B <- sheet_old(dd$extraction, paste0("extraction_", r))
    if (is.null(B)) next
    for (i in seq_len(nrow(B))) {
      a <- match(B$id[i], A$id); if (is.na(a)) next
      for (fn in intersect(fields, names(B))) {
        x1 <- trimws(A[[fn]][a]); x2 <- trimws(B[[fn]][i])
        if (!nzchar(x1) || !nzchar(x2)) next
        n_both <- n_both + 1L
        if (tolower(x1) == tolower(x2)) n_same <- n_same + 1L
        else D <- rbind(D, data.frame(id = B$id[i], field = fn, first = x1, check = x2, checker = r, stringsAsFactors = FALSE))
      }
    }
  }
  write_csv_bom(A, file.path(dd$extraction, "extraction.csv"))
  if (!is.null(D)) write_csv_bom(D, file.path(dd$extraction, "discrepancies.csv"))
  agr <- if (n_both) n_same / n_both else NA_real_
  say("Extraction: %d studies; check sample %d fields compared, %s agree.", nrow(A), n_both,
      if (is.na(agr)) "NA" else sprintf("%.0f%%", 100 * agr))
  invisible(list(data = A, discrepancies = D, agreement = agr))
}

# ---- snowballing -------------------------------------------------------------------------------------
oa_citing <- function(W, cache_file) {
  C <- if (file.exists(cache_file)) readRDS(cache_file) else list()
  todo <- setdiff(W, names(C))
  if (length(todo)) say("  OpenAlex: works citing %d studies...", length(todo))
  tail <- openalex_tail()
  for (k in todo) {
    got <- character(0); cur <- "*"
    repeat {
      u <- paste0("https://api.openalex.org/works?filter=cites:", k, "&per-page=200&select=id&cursor=", enc(cur), tail)
      res <- http_get_json(u, label = "[OpenAlex cites]")
      got <- c(got, vapply(res$results %||% list(), function(w) W_of(chr1(w$id)), ""))
      cur <- res$meta$next_cursor %||% NULL
      if (is.null(cur) || !length(res$results)) break
      Sys.sleep(0.12)
    }
    C[[k]] <- unique(got); saveRDS(C, cache_file)
  }
  C
}

#' One round of citation searching (snowballing) in OpenAlex
#'
#' For the included studies, collects the works they cite (backward) and the works citing them
#' (forward), keeps those published inside the review window that were not already screened, and writes
#' `review/snowball_candidates.csv`. Screen the candidates with
#' `sr_screen_blind(candidates, cfg, name = "snowball")` and [sr_screen_collect()]; report them in the
#' "other methods" arm of [sr_prisma_review()].
#' @param cfg The `sr_config`.
#' @param studies Data frame of studies (column `id`, OpenAlex URL or W number, or `doi`); default the
#'   included studies of [sr_fulltext_apply()].
#' @param direction `"backward"`, `"forward"` or both.
#' @param s Output of [sr_screen()] (records already screened; computed when `NULL`).
#' @param m An `sr_merge` (computed when needed).
#' @return The candidates (data frame, invisible) with attribute `counts`.
#' @examples
#' \dontrun{
#' cand <- sr_snowball(cfg)
#' sr_screen_blind(cand, cfg, name = "snowball")
#' }
#' @export
sr_snowball <- function(cfg, studies = NULL, direction = c("backward", "forward"), s = NULL, m = NULL) {
  direction <- match.arg(direction, c("backward", "forward"), several.ok = TRUE)
  dd <- review_dirs(cfg); d <- sr_dirs(cfg)
  if (is.null(studies)) {
    f <- file.path(dd$fulltext, "included_studies.csv")
    if (!file.exists(f)) sr_abort("%s not found: run sr_fulltext_apply() first.", f)
    studies <- read_csv_any(f)
  }
  if (is.null(m)) m <- sr_merge(cfg, write = FALSE)
  s <- s %||% sr_screen(m, cfg, write = FALSE)
  dois <- if ("doi" %in% names(studies)) studies$doi else sub("^https://doi.org/", "", studies$doi_url %||% rep("", nrow(studies)))
  ws <- x_works(cfg, studies$id, clean_doi(dois), x_pool(cfg, m), lookup = TRUE)
  ok <- vapply(ws, is_found, TRUE)
  Ws <- vapply(ws[ok], function(w) W_of(chr1(w$id)), "")
  if (!length(Ws)) sr_abort("No included study has an OpenAlex work.")
  found <- list()
  add <- function(v, dir, from) for (x in v) if (!is.na(x)) found[[length(found) + 1]] <<- c(x, dir, from)
  if ("backward" %in% direction) for (i in seq_along(Ws)) add(W_of(unlist(ws[ok][[i]]$referenced_works %||% list())), "backward", Ws[i])
  if ("forward" %in% direction) {
    C <- oa_citing(Ws, file.path(d$enrich, "openalex_citing.rds"))
    for (k in Ws) add(C[[k]], "forward", k)
  }
  if (!length(found)) sr_abort("No cited or citing works found.")
  F <- as.data.frame(do.call(rbind, found), stringsAsFactors = FALSE); names(F) <- c("W", "direction", "from")
  seen <- unique(c(W_of(s$sheet$id), Ws))
  n_all <- length(unique(F$W))
  F <- F[!F$W %in% seen, , drop = FALSE]
  agg <- function(v) paste(sort(unique(v)), collapse = ";")
  G <- data.frame(W = unique(F$W), stringsAsFactors = FALSE)
  G$direction <- vapply(G$W, function(k) agg(F$direction[F$W == k]), "")
  G$found_from <- vapply(G$W, function(k) agg(F$from[F$W == k]), "")
  L <- oa_lookup_ids(G$W, file.path(d$enrich, "openalex_by_id.rds"))
  meta <- lapply(G$W, function(k) L[[k]])
  G$title <- vapply(meta, function(w) if (is_found(w)) as.character(w_title(w)) else NA_character_, "")
  G$year <- vapply(meta, function(w) if (is_found(w)) w_year(w) else NA_integer_, 0L)
  G$date <- vapply(meta, function(w) if (is_found(w)) as.character(w$publication_date %||% NA) else NA_character_, "")
  G$type <- vapply(meta, function(w) if (is_found(w)) as.character(w$type %||% NA) else NA_character_, "")
  G$source <- vapply(meta, function(w) if (is_found(w)) as.character(w_source(w)) else NA_character_, "")
  G$doi <- vapply(meta, function(w) if (is_found(w)) clean_doi(chr1(w$doi)) else NA_character_, "")
  to <- cfg$to_date %||% format(Sys.Date(), "%Y-%m-%d")
  dt <- ifelse(is.na(G$date), ifelse(is.na(G$year), NA, paste0(G$year, "-07-01")), G$date)
  inwin <- !is.na(dt) & dt >= cfg$from_date & dt <= to & !is.na(G$title)
  out <- data.frame(id = paste0("https://openalex.org/", G$W), title = G$title, year = G$year, type = G$type, source = G$source,
                    doi = G$doi, direction = G$direction, found_from = G$found_from, stringsAsFactors = FALSE)[inwin, , drop = FALSE]
  counts <- c(studies_with_work = length(Ws), works_found = n_all, already_screened = n_all - nrow(G),
              outside_window = sum(!inwin), candidates = nrow(out))
  write_csv_bom(out, file.path(dd$review, "snowball_candidates.csv"))
  write_csv_utf8(data.frame(key = names(counts), n = as.integer(counts)), file.path(dd$review, "snowball_counts.csv"))
  say("Snowballing (%s): %d works found, %d already screened, %d outside the window, %d candidates.",
      paste(direction, collapse = " + "), n_all, n_all - nrow(G), sum(!inwin), nrow(out))
  attr(out, "counts") <- counts
  invisible(out)
}

# ---- PRISMA flow of the review -----------------------------------------------------------------------
prisma_label <- function(x) gsub("\\s*[,;]\\s*", " / ", x)

#' PRISMA 2020 flow of the systematic review
#'
#' Counts and diagram of the review arm: records identified by the intersection searches in each
#' database, duplicates removed, records screened and excluded at title/abstract, reports sought, not
#' retrieved, assessed, excluded with reasons, and studies included (from [sr_fulltext_apply()]). An
#' optional "other methods" arm reports citation searching. The bibliometric map (block searches) is
#' reported by [sr_prisma()]. Files in `<output_dir>/review/`.
#' @param cfg The `sr_config`.
#' @param m An `sr_merge` (computed when `NULL`).
#' @param s Output of [sr_screen()] after the decisions are applied (computed when `NULL`).
#' @param fulltext Output of [sr_fulltext_apply()]; default read from `fulltext/fulltext_counts.csv`.
#' @param other Optional list for the other-methods arm: `identified`, `sought`, `not_retrieved`,
#'   `assessed`, `excluded` (named counts by reason) and `included`.
#' @param draw Draw the diagram (needs 'PRISMA2020'; PDF/PNG also need 'rsvg')?
#' @return The counts (data frame, invisible).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' sr_prisma_review(cfg, draw = FALSE)
#' @export
sr_prisma_review <- function(cfg, m = NULL, s = NULL, fulltext = NULL, other = NULL, draw = TRUE) {
  rv <- rv_cfg(cfg); dd <- review_dirs(cfg)
  m <- m %||% sr_merge(cfg, write = FALSE)
  if (is.null(m$intersections)) sr_abort("No intersection searches: no review flow.")
  s <- s %||% sr_screen(m, cfg, write = FALSE)
  K <- stats::setNames(m$flow$n, m$flow$key); kk <- function(k) if (k %in% names(K)) K[[k]] else 0
  dbs <- src_order(names(m$meta$sources))
  ft <- if (!is.null(fulltext)) fulltext$counts else {
    f <- file.path(dd$fulltext, "fulltext_counts.csv"); if (file.exists(f)) utils::read.csv(f, stringsAsFactors = FALSE) else NULL }
  fk <- function(k) if (!is.null(ft) && k %in% ft$key) ft$n[ft$key == k][1] else NA
  u <- s$sheet
  scr <- nrow(u); kept <- sum(u$decision == 1)
  rows <- list(c("identified", kk("hits_x"), "records identified by the intersection searches, all databases"))
  for (b in dbs) rows[[length(rows) + 1]] <- c(paste0("identified_", b), kk(paste0("hits_x_", b)), paste("records identified in", src_label(b)))
  rows <- c(rows, list(
    c("duplicates", kk("hits_x") - scr, "duplicates removed"),
    c("screened", scr, "records screened (title and abstract)"),
    c("excluded_screening", scr - kept, "records excluded at title and abstract"),
    c("sought", kept, "reports sought for retrieval"),
    c("not_retrieved", fk("not_retrieved"), "reports not retrieved"),
    c("assessed", fk("assessed"), "reports assessed for eligibility"),
    c("excluded_fulltext", fk("excluded"), "reports excluded"),
    c("included", fk("included"), "studies included"),
    c("pending_fulltext", fk("pending"), "reports still to be assessed")))
  reasons <- if (!is.null(ft)) ft[grepl("^excluded_.", ft$key), , drop = FALSE] else NULL
  if (!is.null(reasons) && nrow(reasons))
    for (i in seq_len(nrow(reasons))) rows[[length(rows) + 1]] <- c(reasons$key[i], reasons$n[i], reasons$definition[i])
  counts <- data.frame(key = vapply(rows, `[`, "", 1), n = suppressWarnings(as.numeric(vapply(rows, `[`, "", 2))),
                       definition = vapply(rows, `[`, "", 3), stringsAsFactors = FALSE)
  write_csv_utf8(counts, file.path(dd$review, "prisma_review_counts.csv"))
  if (draw) tryCatch(prisma_draw_review(cfg, counts, reasons, other, dbs, dd$review, kk), error = function(e)
    say("PRISMA2020 diagram skipped: %s", conditionMessage(e)))
  say("Review flow: %d identified -> %d screened -> %d sought -> %s included.", kk("hits_x"), scr, kept,
      if (is.na(fk("included"))) "?" else as.character(fk("included")))
  invisible(counts)
}

prisma_draw_review <- function(cfg, counts, reasons, other, dbs, out, kk) {
  if (!requireNamespace("PRISMA2020", quietly = TRUE))
    stop(tr("package PRISMA2020 is not installed (install.packages('PRISMA2020'); PDF/PNG also need 'rsvg')"))
  rv <- rv_cfg(cfg)
  tpl <- utils::read.csv(system.file("extdata", "PRISMA.csv", package = "PRISMA2020"), stringsAsFactors = FALSE)
  set <- function(key, n = NULL, text = NULL, col = "data") {
    i <- which(tpl[[col]] == key); if (!length(i)) return(invisible())
    q <- function(x) if (is.character(x)) gsub("'", "\u2019", x, fixed = TRUE) else x
    if (!is.null(n)) tpl$n[i] <<- as.character(q(n))
    if (!is.null(text)) tpl$boxtext[i] <<- q(text)
  }
  C <- stats::setNames(counts$n, counts$key)
  cn <- function(k) { v <- if (k %in% names(C)) C[[k]] else NA; if (is.na(v)) "pending" else as.character(v) }
  set("database_results", n = cn("identified"),
      text = sprintf("%d databases, %d intersection searches each", length(dbs), length(cfg$intersections)))
  set("database_specific_results", n = paste(sprintf("%s, %s", src_label(dbs), vapply(dbs, function(b) cn(paste0("identified_", b)), "")), collapse = "; "))
  set("register_results", n = NA); set("excluded_automatic", n = NA); set("excluded_other", n = NA)
  set("duplicates", n = cn("duplicates"))
  set("records_screened", n = cn("screened"), text = "Records screened\n(title and abstract, two reviewers)")
  set("records_excluded", n = cn("excluded_screening"))
  set("dbr_sought_reports", n = cn("sought")); set("dbr_notretrieved_reports", n = cn("not_retrieved"))
  set("dbr_assessed", n = cn("assessed"))
  ex <- if (!is.null(reasons) && nrow(reasons)) {
    code <- sub("^excluded_", "", reasons$key)
    lab <- ifelse(code %in% names(rv$reasons), rv$reasons[code], "reason not given")
    paste(sprintf("%s %s, %d", code, prisma_label(lab), as.integer(reasons$n)), collapse = "; ")
  } else "pending, 0"
  set("dbr_excluded", n = ex)
  inc <- cn("included")
  set("new_studies", n = inc); set("new_reports", n = inc)
  has_o <- !is.null(other)
  if (has_o) {
    g <- function(k) { v <- other[[k]]; if (is.null(v)) NA else v }
    set("citations_results", n = g("identified"), text = "Citation searching")
    set("website_results", n = NA); set("organisation_results", n = NA)
    set("other_sought_reports", n = g("sought")); set("other_notretrieved_reports", n = g("not_retrieved"))
    set("other_assessed", n = g("assessed"))
    oe <- other$excluded
    set("other_excluded", n = if (length(oe)) paste(sprintf("%s, %d", prisma_label(names(oe)), as.integer(oe)), collapse = "; ") else "none, 0")
    set("new_studies", n = suppressWarnings(as.numeric(inc)) + as.numeric(g("included") %||% 0))
  }
  utils::write.csv(tpl, file.path(out, "PRISMA2020_review_data.csv"), row.names = FALSE)
  dat <- PRISMA2020::PRISMA_data(tpl)
  args <- list(data = dat, previous = FALSE, other = has_o, detail_databases = TRUE, fontsize = 10)
  PRISMA2020::PRISMA_save(do.call(PRISMA2020::PRISMA_flowdiagram, c(args, interactive = TRUE)),
                          file.path(out, "prisma_review.html"), overwrite = TRUE)
  static <- do.call(PRISMA2020::PRISMA_flowdiagram, c(args, interactive = FALSE))
  for (ext in c("pdf", "png", "svg"))
    tryCatch(PRISMA2020::PRISMA_save(static, file.path(out, paste0("prisma_review.", ext)), overwrite = TRUE),
             error = function(e) say("  prisma_review.%s not written: %s", ext, conditionMessage(e)))
  invisible(TRUE)
}
