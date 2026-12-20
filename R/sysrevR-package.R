#' sysrevR: multi-database literature searches, de-duplication and PRISMA 2020 flows
#'
#' Typical use:
#' \enumerate{
#'   \item `sr_init("my_review")` writes a commented `sysrev.yml`;
#'   \item `sr_set_key("scopus")`, `sr_set_key("wos")`, `sr_set_key("openalex")` store keys once per computer
#'     (or `sr_import_keys("old_keys.txt")`);
#'   \item `sr_run("my_review/sysrev.yml")` searches, merges, screens and writes the PRISMA flow.
#' }
#' Each stage is also a function: [sr_config()], [sr_check_keys()], [sr_search()], [sr_progress()],
#' [sr_records()], [sr_merge()], [sr_screen()], [sr_prisma()], [sr_report()].
#'
#' Set `options(sysrevR.lang = "vi")` (or `language: vi` in sysrev.yml) for Vietnamese messages.
#' @keywords internal
"_PACKAGE"
