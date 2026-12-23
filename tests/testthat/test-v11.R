# v1.1: citation worksheet (sr_cite_sheet) and BibTeX entries for the chosen works (sr_cite_apply), offline.

ex11 <- function() { old <- options(sysrevR.quiet = TRUE); on.exit(options(old)); sysrevR::sr_config(sysrevR::sr_example()) }

test_that("the worksheet lists the included intersection records and marks the cited ones", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex11()
  w <- sr_cite_sheet(cfg, top_x = Inf, format = "csv", check_doi = FALSE)
  expect_equal(nrow(w), 4)                                   # 2 + 1 (WoS only) + 1 included records, one row each
  expect_equal(sum(w$in_manuscript), 1)                      # 10.5555/ex.303 is cited (Chen2023)
  expect_true(w$in_manuscript[w$doi == "10.5555/ex.303"])
  expect_false(any(grepl("robot|electricity|traffic", w$title, ignore.case = TRUE)))
  expect_true(all(c("decision", "note", "suggestion", "origin_label") %in% names(w)))
  expect_false(w$in_manuscript[1])                           # works not yet cited come first
  expect_true(file.exists(attr(w, "file")))
  expect_match(attr(w, "file"), "coverage/example_paper/cite_sheet\\.csv$")
})

test_that("top_x per search, suggestions and typed decisions are kept", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex11()
  w1 <- sr_cite_sheet(cfg, top_x = c(X_sent_rl = 1, default = Inf), format = "csv", check_doi = FALSE)
  expect_equal(nrow(w1), 3)                                  # only the most cited X_sent_rl record
  expect_false("10.5555/ex.303" %in% w1$doi)
  expect_error(sr_cite_sheet(cfg, top_x = c(X_nope = 1), format = "csv", check_doi = FALSE), "unknown intersection")
  sg <- data.frame(id = "W900502", suggestion = "A", reason = "closest study")
  w <- sr_cite_sheet(cfg, top_x = Inf, suggestions = sg, format = "csv", check_doi = FALSE)
  expect_equal(w$doi[1], "10.5555/ex.502")                   # suggested and not cited: first row
  expect_equal(w$suggestion_note[1], "closest study")
  w$decision[w$doi == "10.5555/ex.502"] <- "cite"
  w$note[w$doi == "10.5555/ex.502"] <- "discuss in Section 2"
  utils::write.csv(w, attr(w, "file"), row.names = FALSE)
  w2 <- sr_cite_sheet(cfg, top_x = Inf, format = "csv", check_doi = FALSE)
  expect_equal(w2$decision[w2$doi == "10.5555/ex.502"], "cite")
  expect_equal(w2$note[w2$doi == "10.5555/ex.502"], "discuss in Section 2")
  expect_equal(w2$suggestion[w2$doi == "10.5555/ex.502"], "A")   # kept although not passed again
})

test_that("sr_cite_apply writes BibTeX for the new choices and reuses existing keys", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex11()
  w <- sr_cite_sheet(cfg, top_x = Inf, format = "csv", check_doi = FALSE)
  f <- attr(w, "file")
  expect_null(sr_cite_apply(cfg, file = f))                  # nothing decided yet
  w$decision <- ifelse(w$in_manuscript, "cite", "cite")       # a cited work chosen again is ignored
  w$decision[grepl("^LOSS", toupper(w$title)) & !w$in_manuscript][1] <- "skip"
  utils::write.csv(w, f, row.names = FALSE)
  r <- sr_cite_apply(cfg, file = f)
  expect_equal(nrow(r), 2)
  expect_true(all(r$status == "new"))
  bib <- readLines(attr(r, "file"))
  expect_equal(sum(grepl("^@", bib)), 2)
  expect_true(any(grepl("10.5555/ex.502", bib, fixed = TRUE)))
  ex_keys <- sysrevR:::read_bib(file.path(cfg$dir, "references.bib"))$key
  expect_false(any(r$key %in% ex_keys))
  # a work already in the .bib (by DOI) is reported with its key, not written again
  b2 <- tempfile(fileext = ".bib")
  writeLines(c("@article{News2022,", "  title = {News sentiment and deep reinforcement learning for stock trading},",
               "  year = {2022}, doi = {10.5555/ex.502}}"), b2)
  r2 <- sr_cite_apply(cfg, file = f, bib = b2, out = tempfile(fileext = ".bib"))
  expect_equal(r2$key[r2$doi == "10.5555/ex.502"], "News2022")
  expect_equal(r2$status[r2$doi == "10.5555/ex.502"], "already_in_bib")
  expect_equal(sum(r2$status == "new"), 1)
  # invalid decisions stop with a clear message
  w$decision[1] <- "maybe"; utils::write.csv(w, f, row.names = FALSE)
  expect_error(sr_cite_apply(cfg, file = f), "Unknown decision")
})

test_that("BibTeX keys never repeat a taken key", {
  rows <- list(list(authors = "Ann Smith", title = "Loss aversion and portfolios", year = 2020L))
  expect_equal(sysrevR:::bib_key(rows), "Smith2020loss")
  expect_equal(sysrevR:::bib_key(rows, taken = "Smith2020loss"), "Smith2020loss1")
})

test_that("the worksheet is written as xlsx with a drop-down decision column", {
  skip_if_not_installed("openxlsx")
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex11()
  w <- sr_cite_sheet(cfg, top_x = Inf, format = "xlsx", check_doi = FALSE)
  f <- attr(w, "file")
  expect_match(f, "\\.xlsx$")
  x <- sysrevR:::cite_read(f)
  expect_equal(nrow(x), nrow(w))
  expect_equal(sort(x$doi), sort(w$doi))
  wb <- openxlsx::loadWorkbook(f)
  x$decision[x$doi == "10.5555/ex.304"] <- "cite"
  openxlsx::writeData(wb, "cite", x)
  openxlsx::saveWorkbook(wb, f, overwrite = TRUE)
  r <- sr_cite_apply(cfg, file = f, dry_run = TRUE)
  expect_equal(nrow(r), 1)
  expect_true(is.na(attr(r, "file")))                        # dry run: nothing written
})
