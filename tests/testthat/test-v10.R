# v1.0: PubMed, imports from export files, exports, and mocked HTTP for the four sources.

test_that("PubMed translation tags every term and adds types and dates", {
  cfg <- fx_cfg()
  q <- sr_translate('"loss aversion" AND (portfolio OR "stock returns")', "pubmed", cfg)
  expect_equal(q, paste0('("loss aversion"[tiab] AND (portfolio[tiab] OR "stock returns"[tiab])) AND ',
                         '("Journal Article"[pt] OR "Congress"[pt]) AND 1990/01/01:2026/12/18[dp]'))
  expect_equal(sysrevR:::doc_codes(c("article", "book-chapter"), "pubmed"), "Journal Article")
  expect_equal(sysrevR:::doc_codes("article", "ebsco"), character(0))
})

test_that("the four searchers download, page and merge with mocked APIs", {
  skip_if_not(utils::packageVersion("httr2") >= "1.0.0")
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old), add = TRUE)
  vars <- c("WOS_API_KEY", "ELSEVIER_API_KEY", "ELSEVIER_INSTTOKEN", "NCBI_API_KEY", "OPENALEX_API_KEY", "OPENALEX_MAILTO")
  prev <- Sys.getenv(vars, unset = NA)
  on.exit(for (v in vars) if (is.na(prev[[v]])) Sys.unsetenv(v) else do.call(Sys.setenv, stats::setNames(list(prev[[v]]), v)), add = TRUE)
  Sys.setenv(WOS_API_KEY = "test-wos-key-000000", ELSEVIER_API_KEY = "test-els-key-000000", ELSEVIER_INSTTOKEN = "",
             NCBI_API_KEY = "", OPENALEX_API_KEY = "", OPENALEX_MAILTO = "")
  d <- withr_tempdir()
  y <- list(project = "mock", language = "en", sources = c("openalex", "wos", "scopus", "pubmed"), from_date = "1990-01-01",
            to_date = "2026-12-18", doc_types = list(blocks = "article"), blocks = list(B1 = '"loss aversion" AND portfolio'))
  yaml::write_yaml(y, file.path(d, "sysrev.yml"))
  cfg <- sr_config(file.path(d, "sysrev.yml"))
  oa <- function(W, doi, ti) list(id = paste0("https://openalex.org/", W), doi = paste0("https://doi.org/", doi), title = ti,
                                  display_name = ti, publication_year = 2020L, type = "article", cited_by_count = 3L,
                                  primary_location = list(source = list(display_name = "J")), authorships = list(),
                                  referenced_works = list())
  pm <- function(uid, doi, ti) list(uid = uid, title = paste0(ti, "."), sortpubdate = "2020/01/01 00:00", fulljournalname = "J",
                                    pubtype = list("Journal Article"), articleids = list(list(idtype = "doi", value = doi)))
  mock <- function(req) {
    u <- req$url
    body <- if (grepl("api.openalex.org/works\\?filter=title_and_abstract", u))
      list(meta = list(count = 2L), results = list(oa("W1", "10.5555/m.1", "Loss aversion and portfolio choice"),
                                                   oa("W2", "10.5555/m.2", "Probability weighting in portfolios")))
    else if (grepl("api.openalex.org", u)) list(meta = list(count = 0L), results = list())
    else if (grepl("clarivate", u))
      list(metadata = list(total = 1L), hits = list(list(uid = "WOS:1", title = "LOSS AVERSION AND PORTFOLIO CHOICE", types = list("Article"),
                                                         source = list(sourceTitle = "J", publishYear = 2020L),
                                                         identifiers = list(doi = "10.5555/m.1"), citations = list(list(db = "WOS", count = 2L)))))
    else if (grepl("elsevier", u))
      list(`search-results` = list(`opensearch:totalResults` = "1",
                                   entry = list(list(eid = "2-s2.0-1", `prism:doi` = "10.5555/m.2", `dc:title` = "Probability weighting in portfolios",
                                                     `prism:coverDate` = "2020-01-01", `prism:publicationName` = "J",
                                                     subtypeDescription = "Article", `citedby-count` = "1"))))
    else if (grepl("esearch.fcgi", u)) list(esearchresult = list(count = "2", webenv = "MOCK", querykey = "1"))
    else if (grepl("esummary.fcgi", u))
      list(result = list(uids = list("111", "222"), `111` = pm("111", "10.5555/m.1", "Loss aversion and portfolio choice"),
                         `222` = pm("222", "10.5555/m.3", "A PubMed-only study of loss aversion in portfolios")))
    else stop("unexpected request: ", u)
    httr2::response_json(body = body)
  }
  httr2::local_mocked_responses(mock)
  pr <- sr_search(cfg, check_keys = FALSE)
  expect_true(all(pr$done[pr$source %in% cfg$sources]))
  expect_equal(pr$retrieved[pr$source == "pubmed"], 2)
  st <- readRDS(file.path(cfg$cache_dir, "pubmed", "B1_1.rds"))
  expect_match(st$sent, "[tiab]", fixed = TRUE)
  m <- sr_merge(cfg)
  k <- stats::setNames(m$flow$n, m$flow$key)
  expect_equal(k[["hits_blocks"]], 6)
  expect_equal(k[["hits_b_pubmed"]], 2)
  expect_equal(k[["union"]], 3)                  # {W1, WOS:1, 111}, {W2, 2-s2.0-1}, {222}
  expect_equal(k[["not_retrieved"]], 1)          # 222: DOI unknown to OpenAlex
  expect_equal(k[["dup_across"]], 3)
  expect_true(all(c("openalex", "wos", "scopus", "pubmed") %in% names(m$meta$sources)))
})

test_that("RIS, BibTeX and CSV exports from other databases are read", {
  d <- withr_tempdir()
  ris <- file.path(d, "x.ris")
  writeLines(c("TY  - JOUR", "TI  - Investor sentiment and", "  stock returns", "AU  - Lee, K.", "PY  - 2019///",
               "JO  - Journal of Examples", "DO  - https://doi.org/10.5555/EX.9", "AN  - 12345", "ER  - ",
               "TY  - CONF", "T1  - A second record", "Y1  - 2021", "UR  - https://doi.org/10.5555/ex.10", "ER  - "), ris)
  r <- sr_import(ris, "ebsco")
  expect_equal(nrow(r), 2)
  expect_equal(r$title[1], "Investor sentiment and stock returns")
  expect_equal(r$doi, c("10.5555/ex.9", "10.5555/ex.10"))
  expect_equal(r$year, c(2019L, 2021L))
  expect_equal(r$id_db[1], "12345")
  csv <- file.path(d, "x.csv")
  utils::write.csv(data.frame(`Article Title` = c("One", "Two"), `Publication Year` = c("2020", "2021"), DOI = c("10.5555/a", ""),
                              check.names = FALSE), csv, row.names = FALSE)
  c2 <- sr_import(csv, "proquest")
  expect_equal(c2$title, c("One", "Two")); expect_equal(c2$year, c(2020L, 2021L))
  expect_error(sr_import(file.path(d, "x.xlsx")), "not found")
})

test_that("imported records join the merge and the PRISMA counts", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  f <- sysrevR::sr_example(); d <- dirname(f)
  writeLines(c("TY  - JOUR", "TI  - Prospect theory and portfolio choice: an illustrative model", "PY  - 2005", "DO  - 10.5555/ex.101", "ER  - ",
               "TY  - JOUR", "TI  - An EBSCO-only study of loss aversion and portfolio risk", "PY  - 2015", "DO  - 10.5555/ex.701", "ER  - "),
             file.path(d, "ebsco_B1.ris"))
  y <- yaml::read_yaml(f)
  y$imports <- list(ebsco = list(label = "EBSCOhost Business Source Complete", short = "EBSCO", date = "2026-12-20",
                                 files = list(B1_cpt = "ebsco_B1.ris")))
  yaml::write_yaml(y, f)
  cfg <- sr_config(f)
  expect_true("ebsco" %in% names(cfg$imports))
  C <- readRDS(file.path(cfg$cache_dir, "enrich", "openalex_by_doi.rds"))
  C[["10.5555/ex.701"]] <- list(.not_found = TRUE)
  saveRDS(C, file.path(cfg$cache_dir, "enrich", "openalex_by_doi.rds"))
  m <- sr_merge(cfg)
  k <- stats::setNames(m$flow$n, m$flow$key)
  expect_equal(k[["hits_b_ebsco"]], 2)
  expect_equal(k[["union"]], 14)
  expect_equal(k[["not_retrieved"]], 2)
  expect_equal(unname(sysrevR:::src_short("ebsco")), "EBSCO")
  pc <- sr_prisma(m, cfg, draw = FALSE)
  ck <- sr_checklist(cfg, pc, m, write = FALSE)
  expect_match(ck$text[ck$item == "6"], "EBSCOhost")
})

test_that("record sets are exported to RIS, BibTeX and CSV", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- sr_config(sysrevR::sr_example())
  m <- sr_merge(cfg)
  r <- readLines(sr_export(cfg, "corpus", "ris", m = m))
  expect_equal(sum(grepl("^TY  - ", r)), 12)
  expect_true(any(r == "DO  - 10.5555/ex.101"))
  b <- readLines(sr_export(cfg, "corpus", "bib", m = m))
  expect_equal(sum(grepl("^@", b)), 12)
  inc <- utils::read.csv(sr_export(cfg, "included", "csv", m = m))
  expect_equal(nrow(inc), 4)
  expect_equal(sysrevR:::inverted_name(c("Ann Berg", "Lee, K.")), c("Berg, Ann", "Lee, K."))
})
