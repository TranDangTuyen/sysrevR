#' sysrevR: multi-database systematic reviews and bibliometric maps
#'
#' Typical use:
#' \enumerate{
#'   \item `sr_init("my_review")` writes a commented `sysrev.yml`;
#'   \item `sr_set_key("scopus")`, `sr_set_key("wos")`, `sr_set_key("openalex")` store keys once per computer
#'     (or `sr_import_keys("old_keys.txt")`);
#'   \item `sr_run("my_review/sysrev.yml")` searches, merges, screens and writes the PRISMA flow.
#' }
#' Each stage is also a function: [sr_config()], [sr_check_keys()], [sr_search()], [sr_progress()],
#' [sr_records()], [sr_merge()], [sr_screen()], [sr_biblio()], [sr_biblio_report()], [sr_prisma()], [sr_figures()], [sr_latex()], [sr_report()].
#' 
#' For a full systematic review: [sr_screen_blind()] and [sr_screen_collect()] (blinded title/abstract
#' screening by two reviewers, Cohen's kappa), [sr_fulltext_sheet()] and [sr_fulltext_apply()] (full text),
#' [sr_extract_sheet()] and [sr_extract_collect()] (extraction and appraisal), [sr_snowball()] (citation
#' searching) and [sr_prisma_review()] (PRISMA 2020 flow of the review).
#' 
#' Guides: `vignette("sysrevR")` (workflow) and `vignette("sysrev-yml")` (every field of sysrev.yml);
#' Vietnamese versions `vignette("sysrevR-vi")` and `vignette("sysrev-yml-vi")`. Cite with `citation("sysrevR")`.
#'
#' Set `options(sysrevR.lang = "vi")` (or `language: vi` in sysrev.yml) for Vietnamese messages.
#' @keywords internal
"_PACKAGE"

# columns used inside ggplot2::aes() in sr_figures()
utils::globalVariables(c("year", "n", "block", "r", "c", "lab", "v", "q", "kind", "label", "pct", "db", "ctry", "k", "cited_by"))
