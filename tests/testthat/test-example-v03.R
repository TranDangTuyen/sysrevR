# v0.3: the offline example project, the authors' worksheet, the citation audit, coverage and checklist.

ex <- function() { old <- options(sysrevR.quiet = TRUE); on.exit(options(old)); sysrevR::sr_config(sysrevR::sr_example()) }

test_that("the example project merges offline with hand-computed counts", {
  cfg <- ex()
  m <- sr_merge(cfg)
  k <- stats::setNames(m$flow$n, m$flow$key)
  expect_equal(k[["hits_blocks"]], 20)
  expect_equal(k[["dup_within"]], 1); expect_equal(k[["dup_across"]], 6)
  expect_equal(k[["union"]], 13); expect_equal(k[["not_retrieved"]], 1); expect_equal(k[["retrieved"]], 12)
  expect_equal(k[["match_a_openalex"]], 10); expect_equal(k[["match_b_doi"]], 2)
  expect_equal(k[["hits_x"]], 8); expect_equal(k[["unique_x"]], 7)
  s <- sr_screen(m, cfg)
  expect_equal(sum(s$sheet$decision), 4)
  expect_equal(sum(s$sheet$rule_only_outside_openalex), 3)
})

test_that("the worksheet keeps typed decisions and sr_screen_apply writes the overrides", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex()
  m <- sr_merge(cfg); s <- sr_screen(m, cfg)
  w <- sr_screen_sheet(s, cfg)
  f <- attr(w, "file")
  expect_equal(nrow(w), 3)
  expect_true(all(c("decision_R1", "note_R1", "decision_R2", "final") %in% names(w)))
  expect_equal(w$conflict[grepl("electricity", w$title)], "1")
  # R1 and R2 agree on two records and disagree on the electricity-trading title
  w$decision_R1 <- c("1", "0", "0")[seq_len(nrow(w))]
  w$decision_R2 <- w$decision_R1
  i <- grep("electricity", w$title)
  w$decision_R1[i] <- "0"; w$decision_R2[i] <- "1"
  utils::write.csv(w, f, row.names = FALSE)
  w2 <- sr_screen_sheet(s, cfg)                       # written again: typed decisions survive
  expect_equal(w2$decision_R2[i], "1")
  ag <- sr_screen_agreement(f)
  expect_equal(ag$n, 3); expect_equal(ag$agree, 2)
  r <- sr_screen_apply(cfg)
  expect_equal(nrow(r$unresolved), 1)
  expect_equal(length(unique(r$applied$id)), 2)
  ov <- utils::read.csv(cfg$screening$overrides, stringsAsFactors = FALSE)
  expect_true(all(c("id", "query", "decision", "note") %in% names(ov)))
  expect_true(all(grepl("^authors", ov$note)))
  s2 <- sr_screen(m, cfg)
  expect_equal(sum(s2$sheet$decided_by == "hand"), 2)
  expect_equal(sum(s2$sheet$rule_only_outside_openalex), 1)
  # resolving the disagreement with `final`
  w3 <- utils::read.csv(f, colClasses = "character", fileEncoding = "UTF-8-BOM")
  w3$final[grep("electricity", w3$title)] <- "0"
  utils::write.csv(w3, f, row.names = FALSE)
  r2 <- sr_screen_apply(cfg)
  expect_equal(nrow(r2$unresolved), 0)
  expect_equal(sum(sr_screen(m, cfg)$sheet$decided_by == "hand"), 3)
})

test_that("Cohen's kappa matches a hand computation", {
  w <- data.frame(decision_R1 = c(1, 1, 1, 0, 0, 0, 1, 0), decision_R2 = c(1, 1, 0, 0, 0, 1, 1, 0))
  a <- sr_screen_agreement(w)
  # po = 6/8; p1 = p2 = 0.5 -> pe = 0.5; kappa = 0.5
  expect_equal(a$agree, 6); expect_equal(a$kappa, 0.5)
  expect_equal(sysrevR:::parse_decision(c("Yes", "0", "giu", "", "x")), c(1L, 0L, 1L, NA, NA))
})

test_that("the citation audit finds the planted problems (offline)", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex()
  a <- sr_audit(cfg, check_doi = FALSE)[[1]]
  expect_s3_class(a, "sr_audit")
  s <- a$summary
  expect_equal(a$checks$A1$key, "missingKey2020")
  expect_equal(a$checks$A2$key, "Unused2019")
  expect_setequal(a$checks$A3$key, c("Smith2016", "Doe2024"))
  expect_true(is.na(s$A4))                            # not checked offline
  expect_equal(nrow(a$checks$A8), 1)                  # DupA2012 / DupB2012
  expect_equal(s$A9, 1); expect_equal(s$A10, 1); expect_equal(s$A11, 1); expect_equal(s$A12, 1)
  expect_gte(s$A13, 1)
  expect_true(file.exists(file.path(cfg$output_dir, "audit", "example_paper", "AUDIT.md")))
  expect_true("Chen2023" %in% a$refs$key)              # cited only in tables/tab_one.tex and the text
})

test_that("coverage compares the corpus with the references", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex()
  cv <- sr_coverage(cfg, check_doi = FALSE)
  expect_equal(nrow(cv$global), 12)
  expect_equal(sum(cv$global$in_manuscript), 7)       # 6 by DOI + Smith2016 by title
  expect_true(cv$global$in_manuscript[cv$global$W == "W900202"])
  expect_equal(cv$local$W[1:2][order(cv$local$W[1:2])], c("W900101", "W900201"))
  expect_true(all(c("1 Introduction", "2 Related literature", "3 Data") %in% cv$by_section$section))
  expect_true(all(c("Prospect theory", "Sentiment", "Reinforcement learning") %in% cv$by_paragraph$paragraph))
  expect_true(file.exists(file.path(cfg$output_dir, "coverage", "example_paper", "COVERAGE.md")))
})

test_that("the PRISMA checklist is filled from the run and from sysrev.yml", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex()
  m <- sr_merge(cfg); pc <- sr_prisma(m, cfg, draw = FALSE)
  ck <- sr_checklist(cfg, pc, m)
  expect_equal(nrow(ck), 42)
  expect_match(ck$text[ck$item == "6"], "3 databases")
  expect_match(ck$text[ck$item == "16a"], "20 records")
  expect_equal(ck$text[ck$item == "24a"], "Not registered.")
  expect_equal(ck$source[ck$item == "24a"], "config")
  expect_equal(ck$source[ck$item == "11"], "not applicable")
  expect_true(file.exists(file.path(cfg$output_dir, "prisma", "PRISMA2020_checklist.md")))
})
