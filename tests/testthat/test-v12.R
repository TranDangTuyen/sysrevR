# v1.2: standard bibliometrix report (sr_biblio_report); the helpers are tested offline on a small M.

fake_M <- function() {
  data.frame(W = c("W1", "W2", "W3", "W4"),
             AU = c("KAHNEMAN, DANIEL;TVERSKY, AMOS", "BARBERIS, NICHOLAS", "NG, KIM WAH", NA),
             PY = c(1979L, 2013L, 2020L, NA), SO = c("ECONOMETRICA", "JOURNAL OF ECONOMIC PERSPECTIVES", "IRANIAN ECONOMIC REVIEW", NA),
             DI = c("10.2307/1914185", NA, "10.5555/x.3", "10.5555/X.4"),
             CR = c("W900; W901", "https://openalex.org/W1;W900;W902", "W1; W2; W900", ""),
             blk = c("B1", "B1;B2", "B2", NA), stringsAsFactors = FALSE)
}

test_that("cited works are read as upper-case OpenAlex IDs, once per document", {
  r <- sysrevR:::report_refs(fake_M())
  expect_equal(r[[2]], c("W1", "W900", "W902"))
  expect_equal(r[[4]], character(0))
  expect_equal(sysrevR:::wos_short_name("Daniel Kahneman"), "KAHNEMAN D")
  expect_equal(sysrevR:::wos_short_name("Nguy\u1ec5n V\u0103n An"), "AN NV")
  expect_equal(sysrevR:::wos_short_name(NA), "")
})

test_that("labels come from the corpus, then from the OpenAlex lookup, else keep the ID", {
  M <- fake_M(); r <- sysrevR:::report_refs(M)
  L <- list(W900 = list(authorships = list(list(author = list(display_name = "Amos Tversky"))),
                        publication_year = 1992L, primary_location = list(source = list(display_name = "Journal of Risk and Uncertainty"))),
            W901 = list(.not_found = TRUE))
  RL <- sysrevR:::report_ref_labels(r, M, n = 10, lookup = L)
  expect_equal(RL$top[1], "W900")                                     # cited by three documents
  expect_equal(unname(RL$label["W900"]), "TVERSKY A, 1992, JOURNAL OF RISK AND UNCERTAINTY")
  expect_equal(unname(RL$label["W1"]), "KAHNEMAN D, 1979, ECONOMETRICA")
  expect_equal(unname(RL$label["W2"]), "BARBERIS N, 2013, JOURNAL OF ECONOMIC PERSPECTIVES")
  expect_equal(unname(RL$label["W901"]), "W901")
  expect_equal(unname(RL$source["W900"]), "JOURNAL OF RISK AND UNCERTAINTY")
  expect_equal(length(sysrevR:::report_ref_labels(r, M, n = 2)$top), 2)
})

test_that("identical labels stay distinct", {
  M <- fake_M(); M$AU[2] <- M$AU[1]; M$PY[2] <- M$PY[1]; M$SO[2] <- M$SO[1]
  RL <- sysrevR:::report_ref_labels(sysrevR:::report_refs(M), M, n = 10)
  expect_false(anyDuplicated(RL$label) > 0)
  expect_match(RL$label["W1"], "W1$")
})

test_that("corpora: all, kept (by OpenAlex ID or DOI) and blocks", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  M <- fake_M()
  cfg <- list(blocks = c("B1", "B2"))
  scr <- list(sheet = data.frame(id = c("https://openalex.org/W2", "doi:10.5555/x.4", "W3"),
                                 doi = c(NA, "10.5555/x.4", "10.5555/x.3"), decision = c(1L, 1L, 0L), stringsAsFactors = FALSE))
  C <- sysrevR:::report_corpora(M, cfg, c("all", "kept", "blocks"), scr)
  expect_equal(names(C), c("ALL", "KEPT", "B1", "B2"))
  expect_equal(C$ALL, 1:4)
  expect_equal(C$KEPT, c(2L, 4L))                                     # W2 by ID, W4 by DOI (case-insensitive)
  expect_equal(C$B1, 1:2); expect_equal(C$B2, 2:3)
  expect_null(sysrevR:::report_corpora(M, cfg, "kept", NULL)$KEPT)
})

test_that("sr_biblio_report needs the data frame of sr_biblio()", {
  skip_if_not_installed("bibliometrix"); skip_if_not_installed("ggplot2")
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- sysrevR::sr_config(sysrevR::sr_example())
  f <- file.path(cfg$output_dir, "biblio", "bibliometrix_M.rds")
  if (file.exists(f)) unlink(f)
  expect_error(sr_biblio_report(cfg, corpus = "all", lookup = FALSE), "bibliometrix_M.rds")
})
