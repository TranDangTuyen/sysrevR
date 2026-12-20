test_that("both templates parse and reproduce the paper8 design", {
  for (lang in c("vi", "en")) {
    f <- system.file("templates", paste0("sysrev_", lang, ".yml"), package = "sysrevR")
    cfg <- sr_config(f)
    expect_s3_class(cfg, "sr_config")
    expect_equal(cfg$sources, c("openalex", "wos", "scopus"))
    expect_equal(nrow(cfg$searches), 10)
    expect_equal(cfg$searches$qid[1:3], c("B1_cpt_1", "B1_cpt_2", "B2_sentiment_1"))
    expect_equal(cfg$intersections, c("X_cpt_rl", "X_sent_rl", "X_cpt_sent", "X_all3"))
  }
  options(sysrevR.lang = "en")
})

test_that("translations are exactly the paper8 strings", {
  cfg <- sr_config(system.file("templates", "sysrev_en.yml", package = "sysrevR"))
  q <- '"investor sentiment" AND ("stock returns" OR "asset pricing" OR "sentiment index")'
  expect_equal(sr_translate(q, "wos", cfg, "block"), paste0("TS=(", q, ') AND DT=("Article" OR "Proceedings Paper")'))
  expect_equal(sr_translate(q, "scopus", cfg, "block"), paste0("TITLE-ABS-KEY(", q, ") AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989"))
  expect_equal(sr_translate(q, "wos", cfg, "intersection"),
               paste0("TS=(", q, ') AND DT=("Article" OR "Proceedings Paper" OR "Book Chapter")'))
  expect_equal(sr_translate(q, "scopus", cfg, "intersection"), paste0("TITLE-ABS-KEY(", q, ") AND DOCTYPE(ar OR cp OR ch) AND PUBYEAR > 1989"))
  cfg$to_date <- "2026-12-18"
  expect_equal(sr_translate(q, "openalex", cfg, "intersection"),
               paste0("title_and_abstract.search:", q, ",type:article|preprint|book-chapter,from_publication_date:1990-01-01,to_publication_date:2026-12-18"))
  expect_equal(sr_translate(q, "openalex", cfg, "block"),
               paste0("title_and_abstract.search:", q, ",type:article,from_publication_date:1990-01-01,to_publication_date:2026-12-18"))
})

test_that("invalid queries and fields are rejected", {
  d <- tempfile(); dir.create(d); f <- file.path(d, "sysrev.yml")
  base <- list(project = "p", language = "en", sources = list("openalex"), blocks = list(B1 = "a AND b"))
  w <- function(y) { yaml::write_yaml(y, f); f }
  expect_s3_class(sr_config(w(base)), "sr_config")
  expect_error(sr_config(w(utils::modifyList(base, list(blocks = list(B1 = "(a AND b"))))), "parenthes")
  expect_error(sr_config(w(utils::modifyList(base, list(blocks = list(B1 = '"a AND b'))))), "quote")
  expect_error(sr_config(w(utils::modifyList(base, list(blocks = list(B1 = "a, b"))))), "comma")
  expect_error(sr_config(w(utils::modifyList(base, list(blocks = list(B1 = "TS=(a)"))))), "core boolean")
  # modifyList() does not replace unnamed lists element-wise, so set the field directly
  b2 <- base; b2$sources <- list("openalex", "pubmed")
  expect_error(sr_config(w(b2)), "Unknown source")
  expect_error(sr_config(w(utils::modifyList(base, list(doc_types = list(blocks = list("thesis")))))), "document type")
  expect_error(sr_config(w(utils::modifyList(base, list(from_date = "yesterday")))), "date")
  expect_warning(sr_config(w(utils::modifyList(base, list(sorces = "x")))), "Unknown field")
  expect_s3_class(sr_config(w(utils::modifyList(base, list(blocks = list(B1 = '"a (b)" AND c'))))), "sr_config")  # () inside quotes
})

test_that("sr_init writes the template and a .gitignore without keys", {
  d <- tempfile()
  f <- sr_init(d, language = "en")
  expect_true(file.exists(f))
  gi <- readLines(file.path(d, ".gitignore"))
  expect_true(all(c("sysrev_cache/", ".env") %in% gi))
  expect_error(sr_init(d, language = "en"), "exists")
  options(sysrevR.lang = "en")
})
