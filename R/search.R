# Searching OpenAlex, Web of Science (Starter API), Scopus (Search API) and PubMed (E-utilities).
# Every query keeps a resumable state file  <cache_dir>/<source>/<qid>.rds  saved after each page, so a
# daily or weekly quota only pauses the download: running sr_search() again continues where it stopped.
# A finished query is never requested again unless refresh = TRUE.
#
# State: list(source, qid, search, role, query, sent, date, total, records, done, page, cursor, start, count)
#   sent    the exact string (WoS, Scopus) or filter (OpenAlex) sent to the API - reported in the methods
#   date    date of the first request; also the end of the publication window when to_date is empty
#   records raw records as returned by the provider (kept locally only)

state_file <- function(cfg, source, qid) file.path(cfg$cache_dir, source, paste0(qid, ".rds"))

new_state <- function(cfg, source, row) {
  date <- format(Sys.Date(), "%Y-%m-%d")
  cfg2 <- cfg; if (is.null(cfg2$to_date)) cfg2$to_date <- date
  list(source = source, qid = row$qid, search = row$search, role = row$role, query = row$query,
       sent = sr_translate(row$query, source, cfg2, row$role), date = date, total = NA_integer_,
       records = list(), done = FALSE, page = 0L, cursor = NA_character_, start = 0L, count = NA_integer_)
}

load_state <- function(cfg, source, row, refresh = FALSE) {
  f <- state_file(cfg, source, row$qid)
  if (file.exists(f) && !refresh) {
    st <- readRDS(f)
    if (!identical(st$query, row$query))
      sr_abort("%s/%s: the query in sysrev.yml differs from the one already downloaded. Use a new search name, or refresh = TRUE to download again.",
               source, row$qid)
    return(st)
  }
  new_state(cfg, source, row)
}

n_got <- function(st) if (!is.null(st$n_hits)) as.integer(st$n_hits) else length(st$records)

# ---- OpenAlex ------------------------------------------------------------------------------------
openalex_tail <- function() {
  k <- if (isTRUE(.sr$openalex_nokey)) "" else sr_get_key("openalex"); m <- sr_get_key("openalex_mailto")
  paste0(if (nzchar(k)) paste0("&api_key=", enc(k)) else "", if (nzchar(m)) paste0("&mailto=", enc(m)) else "")
}

search_openalex_one <- function(cfg, st) {
  f <- state_file(cfg, "openalex", st$qid)
  if (is.na(st$cursor) && !length(st$records)) st$cursor <- "*"
  tail <- openalex_tail()
  repeat {
    u <- paste0("https://api.openalex.org/works?filter=", enc(st$sent), "&per-page=", cfg$openalex$per_page,
                "&cursor=", enc(st$cursor), tail)
    res <- http_get_json(u, label = paste0("[OpenAlex ", st$qid, "]"), max_429 = 3)
    st$total <- as.integer(res$meta$count %||% 0L)
    got <- res$results %||% list()
    st$records <- c(st$records, got); st$page <- st$page + 1L
    st$cursor <- res$meta$next_cursor %||% NA_character_
    saveRDS(st, f)
    if (is.na(st$cursor) || !length(got) || length(st$records) >= st$total) { st$done <- TRUE; saveRDS(st, f); break }
    Sys.sleep(0.12)
  }
  st
}

# ---- Web of Science Starter API ------------------------------------------------------------------
search_wos_one <- function(cfg, st) {
  f <- state_file(cfg, "wos", st$qid)
  key <- sr_get_key("wos")
  pause <- 1 / max(cfg$wos$requests_per_second, 0.1) + 0.1
  to <- cfg$to_date %||% st$date
  repeat {
    u <- paste0("https://api.clarivate.com/apis/wos-starter/v1/documents?db=", cfg$wos$db, "&q=", enc(st$sent),
                "&limit=50&page=", st$page + 1L, "&sortField=LD%2BA", "&publishTimeSpan=", cfg$from_date, "+", to,
                if (nzchar(cfg$wos$editions)) paste0("&edition=", enc(cfg$wos$editions)) else "")
    res <- http_get_json(u, headers = c(`X-ApiKey` = key, Accept = "application/json"),
                         label = paste0("[WoS ", st$qid, "]"), max_429 = 2)
    st$total <- as.integer(res$metadata$total %||% 0L)
    got <- res$hits %||% list()
    st$records <- c(st$records, got); st$page <- st$page + 1L
    saveRDS(st, f)
    if (length(st$records) >= st$total || !length(got)) { st$done <- TRUE; saveRDS(st, f); break }
    Sys.sleep(pause)
  }
  st
}

# ---- Scopus Search API ---------------------------------------------------------------------------
# The key's service level decides the page size (200 with a full subscription, 25 at the basic level) and
# whether `cursor` may be used. sysrevR starts with 200 + cursor and falls back to 25 and/or `start`
# paging (at most 5,000 records per query) when the server says so.
search_scopus_one <- function(cfg, st) {
  f <- state_file(cfg, "scopus", st$qid)
  key <- sr_get_key("scopus"); tok <- sr_get_key("scopus_insttoken")
  hd <- c(`X-ELS-APIKey` = key, Accept = "application/json")
  if (nzchar(tok)) hd <- c(hd, `X-ELS-Insttoken` = tok)
  if (is.null(.sr$scopus_count)) .sr$scopus_count <- cfg$scopus$count
  if (is.null(.sr$scopus_cursor)) .sr$scopus_cursor <- TRUE
  if (is.na(st$count)) st$count <- .sr$scopus_count
  if (!length(st$records)) st$cursor <- if (.sr$scopus_cursor) "*" else NA_character_
  repeat {
    u <- paste0("https://api.elsevier.com/content/search/scopus?query=", enc(st$sent), "&view=STANDARD&count=", st$count,
                if (!is.na(st$cursor)) paste0("&cursor=", enc(st$cursor)) else paste0("&start=", st$start))
    res <- tryCatch(http_get_json(u, headers = hd, label = paste0("[Scopus ", st$qid, "]"), max_429 = 2),
                    sr_http_error = function(e) e)
    if (inherits(res, "sr_http_error")) {
      em <- conditionMessage(res)
      if (grepl("Exceeds the maximum number allowed", em) && st$count > 25) {
        say("  [Scopus] the key's service level allows at most 25 records per page - switching to 25.")
        st$count <- 25L; .sr$scopus_count <- 25L; next
      }
      if ((grepl("cursor parameter is restricted", em, ignore.case = TRUE) || res$status %in% c(400, 403)) &&
          !is.na(st$cursor) && !length(st$records)) {
        if (isTRUE(.sr$scopus_cursor))
          say("  [Scopus] the key's service level does not allow cursor paging - using start (at most 5,000 records per query).")
        .sr$scopus_cursor <- FALSE; st$cursor <- NA_character_; st$start <- 0L; next
      }
      stop(res)
    }
    sr <- res$`search-results`
    st$total <- as.integer(sr$`opensearch:totalResults` %||% 0L)
    got <- sr$entry %||% list()
    if (length(got) == 1 && !is.null(got[[1]]$error)) got <- list()      # "Result set was empty"
    st$records <- c(st$records, got); st$page <- st$page + 1L
    nxt <- sr$cursor$`@next`
    if (is.null(nxt)) { st$cursor <- NA_character_; st$start <- length(st$records) } else st$cursor <- nxt
    saveRDS(st, f)
    if (length(st$records) >= st$total || !length(got)) { st$done <- TRUE; saveRDS(st, f); break }
    if (is.na(st$cursor) && st$start >= 5000) {
      warning(sprintf(tr("[Scopus] %s: more than 5,000 hits without cursor paging - only the first 5,000 were retrieved; split the query."),
                      st$qid), call. = FALSE)
      st$done <- TRUE; st$truncated <- TRUE; saveRDS(st, f); break
    }
    Sys.sleep(0.15)                                   # <= 9 requests per second
  }
  st
}

# ---- PubMed (NCBI E-utilities) -------------------------------------------------------------------
# ESearch posts the result set on the History server (usehistory=y); ESummary (JSON) then pages through it,
# 500 records per request. Without an NCBI key E-utilities allow 3 requests per second, with one 10.
# ESearch can address only the first 9,999 PubMed records of a query: larger sets are flagged as
# truncated (split the query, e.g. by period). A History session expires after some hours; the download
# then restarts the session and continues at the next record.
pubmed_tail <- function() { k <- sr_get_key("pubmed"); paste0("&tool=sysrevR", if (nzchar(k)) paste0("&api_key=", enc(k)) else "") }
PUBMED_MAX <- 9999L

search_pubmed_one <- function(cfg, st) {
  f <- state_file(cfg, "pubmed", st$qid)
  base <- "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"
  tail <- pubmed_tail()
  pause <- if (nzchar(sr_get_key("pubmed"))) 0.12 else 0.35
  repeat {
    if (is.null(st$webenv) || is.na(st$webenv)) {
      res <- http_get_json(paste0(base, "esearch.fcgi?db=pubmed&retmode=json&usehistory=y&retmax=0&term=", enc(st$sent), tail),
                           label = paste0("[PubMed ", st$qid, "]"))
      es <- res$esearchresult
      if (!is.null(es$ERROR)) stop(sr_http_error(paste0("[PubMed ", st$qid, "]"), 400, es$ERROR))
      st$total <- as.integer(es$count %||% 0L); st$webenv <- es$webenv %||% NA_character_; st$query_key <- es$querykey %||% "1"
      if (st$total > PUBMED_MAX && !isTRUE(st$truncated)) {
        warning(sprintf(tr("[PubMed] %s: %s hits; E-utilities return only the first 9,999 - split the query (e.g. by period)."),
                        st$qid, fmt_int(st$total)), call. = FALSE)
        st$truncated <- TRUE
      }
      saveRDS(st, f); Sys.sleep(pause)
    }
    lim <- min(st$total, PUBMED_MAX)
    if (length(st$records) >= lim) { st$done <- TRUE; st$webenv <- NA_character_; saveRDS(st, f); break }
    u <- paste0(base, "esummary.fcgi?db=pubmed&retmode=json&query_key=", st$query_key, "&WebEnv=", enc(st$webenv),
                "&retstart=", length(st$records), "&retmax=", min(500L, lim - length(st$records)), tail)
    res <- http_get_json(u, label = paste0("[PubMed ", st$qid, "]"))
    r <- res$result
    if (is.null(r)) {                                   # expired or unknown History session: start again
      st$webenv <- NA_character_; saveRDS(st, f); Sys.sleep(pause); next
    }
    got <- lapply(unlist(r$uids), function(id) r[[id]])
    if (!length(got)) { st$done <- TRUE; st$webenv <- NA_character_; saveRDS(st, f); break }
    st$records <- c(st$records, got); st$page <- st$page + 1L
    saveRDS(st, f)
    Sys.sleep(pause)
  }
  st
}

SEARCHERS <- list(openalex = search_openalex_one, wos = search_wos_one, scopus = search_scopus_one, pubmed = search_pubmed_one)

# ---- key check -----------------------------------------------------------------------------------
#' Check the API keys with one request per source
#'
#' @param cfg An `sr_config`, or a character vector of sources.
#' @param print Print a line per source?
#' @return A data frame: source, status (HTTP code; -1 = no key; NA = no connection), conclusion, usable.
#' @examples
#' \dontrun{
#' sr_check_keys(c("openalex", "scopus"))   # one request per source; needs keys and network
#' }
#' @export
sr_check_keys <- function(cfg, print = TRUE) {
  src <- if (inherits(cfg, "sr_config")) cfg$sources else intersect(SOURCES, cfg)
  meaning <- function(s, code) {
    if (is.na(code)) return(tr("no connection (check the Internet connection)"))
    switch(as.character(code),
      "200" = tr("usable"),
      "401" = tr("wrong key or incomplete paste - store it again with sr_set_key()"),
      "403" = if (s == "scopus")
        tr("valid key WITHOUT data entitlement: run inside the institution's network or add an institutional token (sr_set_key(\"scopus_insttoken\")); the institution must subscribe to Scopus")
        else tr("key not allowed for this API"),
      "429" = if (s == "wos") tr("quota used up for today (Free Trial plan: 50 requests/day) - run again tomorrow")
        else tr("quota used up or too many requests - run again later"),
      sprintf(tr("server error, try later (HTTP %s)"), code))
  }
  rows <- lapply(src, function(s) {
    code <- switch(s,
      openalex = http_status(paste0("https://api.openalex.org/works?per-page=1&select=id", openalex_tail())),
      wos = { k <- sr_get_key("wos"); if (!nzchar(k)) -1L else
        http_status("https://api.clarivate.com/apis/wos-starter/v1/documents?db=WOS&q=TS%3D(%22loss%20aversion%22)&limit=1",
                    c(`X-ApiKey` = k, Accept = "application/json")) },
      pubmed = http_status(paste0("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmax=0&term=asthma", pubmed_tail())),
      scopus = { k <- sr_get_key("scopus"); t <- sr_get_key("scopus_insttoken")
        hd <- c(`X-ELS-APIKey` = k, Accept = "application/json"); if (nzchar(t)) hd <- c(hd, `X-ELS-Insttoken` = t)
        if (!nzchar(k)) -1L else
          http_status("https://api.elsevier.com/content/search/scopus?query=TITLE-ABS-KEY(%22loss%20aversion%22)&count=1", hd) })
    concl <- if (isTRUE(code == -1L)) sprintf(tr("NO KEY - run sr_set_key(\"%s\")"), s) else meaning(s, code)
    data.frame(source = s, status = code, conclusion = concl, usable = isTRUE(code == 200L), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  if (print) for (i in seq_len(nrow(out)))
    message(sprintf("  %-8s %4s  %s", out$source[i], if (is.na(out$status[i]) || out$status[i] < 0) "---" else out$status[i], out$conclusion[i]))
  invisible(out)
}

# ---- progress ------------------------------------------------------------------------------------
#' Download progress of every query and source
#' @param cfg An `sr_config`.
#' @param sources Sources to report (default: all three, so a paused source stays visible).
#' @return A data frame with one row per (source, query).
#' @examples
#' d <- file.path(tempdir(), "sysrev_progress_demo")
#' cfg <- sr_config(sr_init(d, language = "en", overwrite = TRUE))
#' head(sr_progress(cfg, sources = "scopus"))   # nothing downloaded yet
#' @export
sr_progress <- function(cfg, sources = SOURCES) {
  rows <- list()
  for (s in sources) for (i in seq_len(nrow(cfg$searches))) {
    r <- cfg$searches[i, ]; f <- state_file(cfg, s, r$qid)
    st <- if (file.exists(f)) readRDS(f) else NULL
    rows[[length(rows) + 1]] <- data.frame(
      source = s, qid = r$qid, search = r$search, role = r$role,
      sent = if (is.null(st)) sr_translate(r$query, s, utils::modifyList(cfg, list(to_date = cfg$to_date %||% "<date>")), r$role) else st$sent,
      date = if (is.null(st)) NA_character_ else st$date,
      total = if (is.null(st) || is.na(st$total)) NA_integer_ else as.integer(st$total),
      retrieved = if (is.null(st)) 0L else n_got(st),
      done = !is.null(st) && isTRUE(st$done), stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}

# ---- main ----------------------------------------------------------------------------------------
#' Run the searches in every source
#'
#' Sources run independently: a quota or entitlement error in one source stops that source only.
#' Progress is saved after every page; run again to continue.
#' @param cfg An `sr_config` (see [sr_config()]).
#' @param sources Sources to search (default `cfg$sources`).
#' @param refresh `TRUE` to download again from scratch (all sources), or a vector of sources.
#' @param check_keys Run [sr_check_keys()] first and skip sources whose key does not work today.
#' @return The progress table (invisible); see [sr_progress()].
#' @examples
#' \dontrun{
#' cfg <- sr_config("sysrev.yml")
#' sr_search(cfg)               # resumes where the previous run stopped
#' sr_search(cfg, sources = "scopus", refresh = "scopus")
#' }
#' @export
sr_search <- function(cfg, sources = cfg$sources, refresh = FALSE, check_keys = TRUE) {
  stopifnot(inherits(cfg, "sr_config"))
  sr_dirs(cfg)
  sources <- intersect(c("openalex", "pubmed", "scopus", "wos"), sources)   # Scopus before WoS (weekly vs daily quota)
  skip <- character(0)
  if (check_keys) {
    say("Key check (one request per source):")
    kc <- sr_check_keys(sources)
    skip <- kc$source[!kc$usable & !(kc$source == "openalex" & kc$status %in% c(401, 403))]
    if ("openalex" %in% kc$source[kc$status %in% c(401, 403)]) {
      say("  OpenAlex key rejected - continuing without it.")
      .sr$openalex_nokey <- TRUE
    }
  }
  for (s in sources) {
    if (s %in% skip) {
      say("!! %s: skipped today (see the key check); downloaded data are kept.", src_short(s)); next
    }
    rf <- isTRUE(refresh) || s %in% refresh
    say("%s - %d queries", src_label(s), nrow(cfg$searches))
    for (i in seq_len(nrow(cfg$searches))) {
      row <- cfg$searches[i, ]
      st <- load_state(cfg, s, row, refresh = rf)
      if (isTRUE(st$done)) {
        say("  [%s] %-16s %d/%s (%s)", src_short(s), row$qid, n_got(st), st$total, st$date)
        next
      }
      res <- tryCatch(SEARCHERS[[s]](cfg, st), error = function(e) e)
      if (!inherits(res, "error")) {
        say("  [%s] %-16s %d/%d", src_short(s), row$qid, n_got(res), res$total)
        next
      }
      message("  !! ", conditionMessage(res))
      if (inherits(res, "sr_quota_error")) {
        say("  !! %s: quota used up (day/week). Progress saved - run again when the quota resets.", src_short(s)); break
      }
      if (inherits(res, "sr_http_error") && isTRUE(res$status %in% c(401, 403))) {
        say("  !! %s: access refused - see sr_check_keys().", src_short(s)); break
      }
    }
  }
  pr <- sr_progress(cfg, sources = SOURCES)
  pr <- pr[pr$source %in% sources | pr$retrieved > 0, ]
  write_csv_utf8(pr, file.path(cfg$cache_dir, "progress.csv"))
  wos_st <- pr$source == "wos" & pr$retrieved > 0
  if (any(wos_st)) {
    one <- readRDS(state_file(cfg, "wos", pr$qid[which(wos_st)[1]]))
    if (length(one$records) && !any(vapply(one$records, function(h) length(h$citations) > 0, TRUE)))
      say("  Note: WoS returns no citation counts - typical of the Free Trial plan (50 requests/day); the download will take several days.")
  }
  for (s in unique(pr$source)) {
    p <- pr[pr$source == s, ]
    say("%s: %d/%d queries done; %s records%s", src_short(s), sum(p$done), nrow(p),
        fmt_int(sum(p$retrieved)),
        if (all(p$done)) "" else paste0(tr(" - NOT FINISHED: "), paste(p$qid[!p$done], collapse = ", ")))
  }
  invisible(pr)
}
