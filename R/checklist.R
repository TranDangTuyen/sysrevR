# PRISMA 2020 checklist (Page et al. 2021, BMJ 372:n71): the 27 items with their sub-items, filled in
# from the configuration and the counts of the run where sysrevR knows the answer (items 5-9, 13b,
# 16a-b, 23c, 27), "not applicable" for the items that do not apply to a bibliometric map, and a
# placeholder "[Authors: ...]" elsewhere. Any item can be written in sysrev.yml (section `checklist:`).

prisma_items <- function() {
  it <- c("1", "2", "3", "4", "5", "6", "7", "8", "9", "10a", "10b", "11", "12", "13a", "13b", "13c", "13d", "13e", "13f",
          "14", "15", "16a", "16b", "17", "18", "19", "20a", "20b", "20c", "20d", "21", "22", "23a", "23b", "23c", "23d",
          "24a", "24b", "24c", "25", "26", "27")
  topic <- c("Title", "Abstract", "Rationale", "Objectives", "Eligibility criteria", "Information sources", "Search strategy",
             "Selection process", "Data collection process", "Data items (outcomes)", "Data items (other variables)",
             "Study risk of bias assessment", "Effect measures", "Synthesis methods (eligibility for each synthesis)",
             "Synthesis methods (data preparation)", "Synthesis methods (tabulation and display)", "Synthesis methods (methods)",
             "Synthesis methods (heterogeneity)", "Synthesis methods (sensitivity analyses)", "Reporting bias assessment",
             "Certainty assessment", "Study selection (flow)", "Study selection (excluded records)", "Study characteristics",
             "Risk of bias in studies", "Results of individual studies", "Results of syntheses (summary)",
             "Results of syntheses (statistical syntheses)", "Results of syntheses (heterogeneity)",
             "Results of syntheses (sensitivity)", "Reporting biases", "Certainty of evidence", "Discussion (interpretation)",
             "Discussion (limitations of the evidence)", "Discussion (limitations of the review process)",
             "Discussion (implications)", "Registration", "Protocol", "Amendments", "Support", "Competing interests",
             "Availability of data, code and other materials")
  sec <- c("Title", "Abstract", "Introduction", "Introduction", rep("Methods", 17), rep("Results", 11),
           rep("Discussion", 4), rep("Other information", 6))
  data.frame(section = sec, item = it, topic = topic, stringsAsFactors = FALSE)
}

#' PRISMA 2020 checklist filled in from the run
#'
#' @param cfg The `sr_config`.
#' @param counts Output of [sr_prisma()] (read from `<output_dir>/prisma/prisma_counts.csv` when `NULL`).
#' @param m An `sr_merge` (only its metadata is used; read from `merge/merge_meta.json` when `NULL`).
#' @param type `"map"` when the searches position a paper (bibliometric map; items on pooling study
#'   results do not apply) or `"review"` for a systematic review (those items are left to the authors).
#' @param agreement Output of [sr_screen_agreement()] (read from `prisma/review_agreement.json`, written by
#'   [sr_screen_apply()], when `NULL`).
#' @param write Write `PRISMA2020_checklist.md` and `.csv` (and `.docx` when 'rmarkdown' and pandoc are
#'   available) to `<output_dir>/prisma/`?
#' @return A data frame: section, item, topic, text, source (`auto`, `config`, `not applicable` or `authors`).
#' @examples
#' f <- sr_example()
#' cfg <- sr_config(f)
#' m <- sr_merge(cfg)
#' pc <- sr_prisma(m, cfg, draw = FALSE)
#' ck <- sr_checklist(cfg, pc, m, write = FALSE)
#' ck[ck$item %in% c("6", "16a"), c("item", "text")]
#' @export
sr_checklist <- function(cfg, counts = NULL, m = NULL, type = c("map", "review"), agreement = NULL, write = TRUE) {
  type <- match.arg(type)
  d <- sr_dirs(cfg)
  if (is.null(counts)) {
    f <- file.path(d$prisma, "prisma_counts.csv")
    if (!file.exists(f)) sr_abort("No PRISMA counts yet: run sr_prisma() (or sr_run()) first.")
    counts <- utils::read.csv(f, stringsAsFactors = FALSE)
  }
  meta <- if (!is.null(m)) m$meta else {
    f <- file.path(d$merge, "merge_meta.json")
    if (file.exists(f)) jsonlite::fromJSON(f, simplifyVector = FALSE) else list()
  }
  if (is.null(agreement)) {
    f <- file.path(d$prisma, "review_agreement.json")
    if (file.exists(f)) agreement <- jsonlite::fromJSON(f)
  }
  K <- stats::setNames(counts$n, counts$key)
  k <- function(x) if (x %in% names(K)) fmt_int(K[[x]]) else "0"
  kn <- function(x) if (x %in% names(K)) as.numeric(K[[x]]) else 0
  dbs <- all_sources(cfg)
  dates <- unlist(meta$retrieved_by %||% list())
  db_txt <- paste(vapply(dbs, function(s) if (!is.null(dates[s]) && !is.na(dates[s])) sprintf("%s (%s)", src_label(s), dates[[s]])
                         else src_label(s), ""), collapse = ", ")
  has_x <- "screened_x" %in% names(K)
  ver <- meta$sysrevR %||% as.character(utils::packageVersion("sysrevR"))
  mp <- cfg$merge
  A <- function(what) sprintf("[Authors: %s]", what)
  na_map <- "Not applicable: the searches position the paper and do not pool study results."

  txt <- list()
  txt[["5"]] <- paste0(sprintf("Block searches: %s, published from %s%s.", paste(cfg$doc_types$block, collapse = ", "),
                               substr(cfg$from_date, 1, 4), if (!is.null(cfg$to_date)) paste0(" to ", cfg$to_date) else " to the search date"),
                       if (has_x) sprintf(" Intersection searches: %s. An intersection record is kept when its title matches the declared inclusion rule and not the exclusion rule (excluded as '%s' or '%s'), unless a hand decision is listed in the overrides file.",
                                          paste(cfg$doc_types$intersection, collapse = ", "), cfg$screening$include_label, cfg$screening$exclude_label) else "")
  api <- intersect(dbs, SOURCES); imp <- setdiff(dbs, SOURCES)
  txt[["6"]] <- paste0(sprintf("%d database%s searched", length(dbs), if (length(dbs) > 1) "s" else ""),
                       if (length(api)) sprintf(" through %s APIs", if (length(api) > 1) "their" else "its") else "",
                       if (length(imp)) sprintf(" (%s through the database interface, records exported to files)",
                                                paste(src_label(imp), collapse = ", ")) else "",
                       sprintf(": %s. No register, website, organisation or citation search.", db_txt))
  txt[["7"]] <- sprintf("Full strings of the %d searches (the core boolean string is identical across databases; only field and filter syntax differ), as sent to each database, with dates and hits: search-string table and REPORT.md (sysrevR %s).",
                        length(unique(cfg$searches$qid)), ver)
  if (has_x) {
    ag <- if (!is.null(agreement) && !is.null(agreement$n) && agreement$n > 0)
      sprintf(" Titles read independently by two reviewers (%s) for %s records: agreement %.1f%%, Cohen's kappa %s; disagreements resolved by a final decision.",
              paste(unlist(agreement$reviewers), collapse = ", "), fmt_int(agreement$n), as.numeric(agreement$percent),
              if (is.null(agreement$kappa) || is.na(agreement$kappa)) "NA" else formatC(as.numeric(agreement$kappa), format = "f", digits = 2))
    else paste0(" ", A("who read the titles, and whether a second reviewer checked the decisions independently (sr_screen_sheet, sr_screen_agreement)"))
    txt[["8"]] <- paste0("Block records are not screened for relevance (the corpus is the set the searches return). Intersection records: every title classified by a keyword rule fixed before the hits were read; ",
                         sprintf("%s decisions taken by reading the title (overrides file).", k("hand_decisions")),
                         if (kn("rule_only_outside_openalex") > 0) sprintf(" %s records found only outside OpenAlex are decided by the rule alone.", k("rule_only_outside_openalex")) else "",
                         ag)
  } else txt[["8"]] <- "No screening: the corpus is the set of records the searches return."
  txt[["9"]] <- sprintf("Records downloaded automatically through the database APIs with sysrevR %s; each merged record is described with the metadata of its OpenAlex work (linked by DOI or by a near-identical title, similarity >= %.2f); no manual extraction.",
                        ver, mp$enrich_title_similarity)
  txt[["13b"]] <- sprintf("De-duplication within each database by record identifier (%s duplicates), then across databases by DOI and, without a DOI, by normalised title (>= %d characters) and publication year (+/- %d) (%s duplicates); %s merged records without an OpenAlex work were not retrieved.",
                          k("dup_within"), mp$title_min_chars, mp$year_tolerance, k("dup_across"), k("not_retrieved"))
  hb <- paste(vapply(dbs, function(s) sprintf("%s %s", src_short(s), k(paste0("hits_b_", s))), ""), collapse = ", ")
  txt[["16a"]] <- paste0(sprintf("Block searches: %s records (%s); %s duplicates removed (%s within, %s across databases); %s unique records; %s not retrieved; %s analysed.",
                                 k("hits_blocks"), hb, k("dup_total"), k("dup_within"), k("dup_across"), k("union"), k("not_retrieved"), k("corpus")),
                         if (has_x) sprintf(" Intersection searches: %s hits; %s duplicates; %s screened; %s excluded; %s included.",
                                            k("hits_x"), k("dup_x"), k("screened_x"), k("excluded_x"), k("included_x")) else "")
  txt[["16b"]] <- if (has_x) sprintf("Reasons for exclusion: %s (%s), %s (%s); every record with its decision and reason is in screening_sheet.csv.",
                                     cfg$screening$include_label, k("excluded_x_include_rule"), cfg$screening$exclude_label, k("excluded_x_exclude_rule"))
                  else "Not applicable: no record is excluded after the searches."
  txt[["23c"]] <- paste0(if (length(dbs) > 1) "The databases differ in coverage and in the fields searched; " else "One database; ",
                         sprintf("all records are described with OpenAlex metadata (%s not retrieved)", k("not_retrieved")),
                         if (has_x) "; intersection records are screened on titles only" else "",
                         if (kn("rule_only_outside_openalex") > 0) ", part of them by the rule alone" else "",
                         "; block records are not screened for relevance.")
  txt[["27"]] <- paste0("Search design (sysrev.yml), record identifiers, screening decisions, counts and code are available ",
                        A("where: repository or on request"), ". OpenAlex metadata are released under CC0",
                        if (any(c("wos", "scopus") %in% dbs)) "; Web of Science and Scopus records cannot be redistributed under the providers' terms." else ".",
                        if (length(setdiff(dbs, SOURCES))) " Records exported from other database interfaces are subject to those providers' terms." else "")
  txt[["24b"]] <- paste0("The search design is declared in sysrev.yml (archived with the paper); ", A("date it was fixed, and any protocol"), ".")
  txt[["24c"]] <- A("amendments to the search design after retrieval, with dates and reasons; or 'None'")
  ulog <- update_paths(cfg)$log
  if (file.exists(ulog)) {
    U <- utils::read.csv(ulog, stringsAsFactors = FALSE)
    txt[["24c"]] <- paste0(sprintf("Searches re-run with the same strings (sr_update) on %s: %s new records and %s no longer returned in total. ",
                                   paste(U$updated, collapse = ", "), fmt_int(sum(U$new_records)), fmt_int(sum(U$no_longer_returned))),
                           A("other amendments, with dates and reasons; or 'None'"))
  }
  if (type == "map") {
    for (i in c("1", "2")) txt[[i]] <- "Not applicable: the searches are one component of the paper, not a systematic review."
    for (i in c("11", "12", "13e", "13f", "14", "15", "18", "20b", "20c", "20d", "21", "22")) txt[[i]] <- na_map
    txt[["19"]] <- "Not applicable; record-level metadata are in the replication files."
    txt[["13d"]] <- "Descriptive bibliometrics: counts, shares, citation flows between blocks and overlap of reference lists."
  }

  it <- prisma_items()
  it$text <- vapply(it$item, function(i) txt[[i]] %||% A("where reported / how addressed"), "")
  it$source <- ifelse(grepl("^\\[Authors", it$text), "authors", ifelse(grepl("^Not applicable", it$text), "not applicable", "auto"))
  ov <- cfg$checklist
  if (length(ov)) for (i in intersect(names(ov), it$item)) { it$text[it$item == i] <- as.character(ov[[i]]); it$source[it$item == i] <- "config" }
  bad <- setdiff(names(ov), it$item)
  if (length(bad)) warning(tr("Unknown checklist item(s) in sysrev.yml: "), paste(bad, collapse = ", "), call. = FALSE)

  if (write) {
    md <- file.path(d$prisma, "PRISMA2020_checklist.md")
    L <- c(sprintf("# PRISMA 2020 checklist: %s", cfg$project), "",
           "Page MJ, McKenzie JE, Bossuyt PM, et al. The PRISMA 2020 statement: an updated guideline for reporting systematic reviews. BMJ 2021;372:n71. doi:10.1136/bmj.n71", "",
           "| Section | Item | Topic | Where reported / how addressed |", "|---|---|---|---|",
           sprintf("| %s | %s | %s | %s |", ifelse(duplicated(it$section), "", it$section), it$item, it$topic, gsub("|", "\\|", it$text, fixed = TRUE)), "",
           sprintf("Written by sysrevR %s on %s. Items marked [Authors: ...] are to be completed by the authors.", ver, format(Sys.Date())))
    writeLines(L, md, useBytes = TRUE)
    write_csv_utf8(it, file.path(d$prisma, "PRISMA2020_checklist.csv"))
    if (requireNamespace("rmarkdown", quietly = TRUE) && rmarkdown::pandoc_available())
      tryCatch(rmarkdown::pandoc_convert(md, to = "docx", output = "PRISMA2020_checklist.docx", wd = dirname(md)),
               error = function(e) say("Checklist .docx skipped: %s", conditionMessage(e)))
    say("PRISMA 2020 checklist: %s (%d items to complete by the authors).", md, sum(it$source == "authors"))
  }
  it
}
