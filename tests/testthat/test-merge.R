test_that("collapse_within and link_records follow the pre-registered rules", {
  L <- data.frame(db = c("scopus", "openalex", "openalex", "scopus", "wos"),
                  id_db = c("2-s2", "W1", "W1", "2-s3", "UT1"),
                  doi = c("10.1/a", "10.1/a", "10.1/a", NA, NA),
                  title = c("A study of loss aversion in portfolios", "A study of loss aversion in portfolios",
                            "A study of loss aversion in portfolios", "Short", "Investor sentiment and stock returns today"),
                  year = c(2020L, 2020L, 2020L, 2019L, 2018L), source = "J", type = "article", cited = c(1, 5, 5, NA, 2),
                  search = c("B1", "B1", "B2", "B1", "B2"), stringsAsFactors = FALSE)
  U <- sysrevR:::collapse_within(L)
  expect_equal(nrow(U), 4)                                   # W1 found by two searches -> one row
  expect_equal(U$blocks[U$id_db == "W1"], "B1;B2")
  expect_equal(U$db, c("openalex", "scopus", "scopus", "wos")) # C-locale order of (db, id)
  g <- sysrevR:::link_records(U)
  expect_equal(g[U$id_db == "W1"], g[U$id_db == "2-s2"])     # same DOI
  expect_false(g[U$id_db == "2-s3"] == g[U$id_db == "UT1"])
  # title + year rule: only when one DOI is missing, titles >= 20 chars, years within 1
  U2 <- data.frame(db = c("openalex", "wos", "scopus", "wos"), id_db = c("W9", "UT9", "E9", "UT8"),
                   doi = c("10.9/x", NA, "10.9/y", NA), title = rep("Deep reinforcement learning for trading", 4),
                   year = c(2021L, 2022L, 2021L, 2024L), stringsAsFactors = FALSE)
  g2 <- sysrevR:::link_records(U2)
  expect_equal(g2[1], g2[2])                                 # DOI vs no DOI, 1 year apart
  expect_equal(g2[3], g2[2])                                 # chained through the record without DOI
  expect_false(g2[4] == g2[1])                               # 3 years apart
})

test_that("sr_merge reproduces hand-computed flow counts offline", {
  cfg <- fx_cfg()
  # OpenAlex: W1 (doi a) in B1_1 and B2_1; W2 (doi b) in B1_2.  Scopus: E1 (doi a), E2 (doi c), E3 (no doi, title of W2).
  put_state(cfg, "openalex", "B1_1", list(oa_work("W1", "10.1/a", "Loss aversion and portfolio choice revisited", 2020)))
  put_state(cfg, "openalex", "B1_2", list(oa_work("W2", "10.1/b", "Probability weighting in asset pricing models", 2019)))
  put_state(cfg, "openalex", "B2_1", list(oa_work("W1", "10.1/a", "Loss aversion and portfolio choice revisited", 2020)))
  put_state(cfg, "scopus", "B1_1", list(sc_rec("E1", "10.1/A", "Loss aversion and portfolio choice revisited", 2020),
                                       sc_rec("E2", "10.1/c", "Something only Scopus indexes about stocks", 2015)))
  put_state(cfg, "scopus", "B1_2", list(sc_rec("E3", NA, "Probability weighting in asset pricing models", 2020)))
  put_state(cfg, "scopus", "B2_1", list())
  put_state(cfg, "openalex", "X1_1", list(oa_work("W5", NA, "Loss aversion in robot trading agents", 2022, "preprint")))
  put_state(cfg, "scopus", "X1_1", list(sc_rec("E7", "10.7/z", "Prospect theory meets reinforcement learning for portfolio control", 2021)))
  # enrichment cache: doi c resolves to W3; no network call is needed
  dir.create(file.path(cfg$cache_dir, "enrich"), recursive = TRUE, showWarnings = FALSE)
  saveRDS(list(`10.1/c` = oa_work("W3", "10.1/c", "Something only Scopus indexes about stocks", 2015)),
          file.path(cfg$cache_dir, "enrich", "openalex_by_doi.rds"))
  m <- sr_merge(cfg)
  k <- stats::setNames(m$flow$n, m$flow$key)
  expect_equal(k[["hits_b_openalex"]], 3); expect_equal(k[["hits_b_scopus"]], 3)
  expect_equal(k[["uniq_b_openalex"]], 2); expect_equal(k[["uniq_b_scopus"]], 3)
  expect_equal(k[["union"]], 3)                              # {W1,E1}, {W2,E3}, {E2->W3}
  expect_equal(k[["dup_within"]], 1); expect_equal(k[["dup_across"]], 2); expect_equal(k[["dup_total"]], 3)
  expect_equal(k[["retrieved"]], 3); expect_equal(k[["not_retrieved"]], 0)
  expect_equal(k[["match_a_openalex"]], 2); expect_equal(k[["match_b_doi"]], 1)
  expect_equal(k[["hits_x"]], 2); expect_equal(k[["unique_x"]], 2)
  expect_equal(sort(m$coverage$sources), c("openalex;scopus", "scopus"))
  expect_true(all(c("W1", "W2", "W3") %in% names(m$works)))
  s <- sr_screen(m, cfg)
  expect_equal(nrow(s$sheet), 2)
  expect_equal(s$sheet$reason[s$sheet$id == "https://openalex.org/W5"], "non-financial domain")
  expect_equal(s$sheet$rule_only_outside_openalex[s$sheet$id == "doi:10.7/z"], 1L)
  pc <- sr_prisma(m, cfg, s, draw = FALSE)
  K <- stats::setNames(pc$n, pc$key)
  expect_equal(K[["included_x"]], 1); expect_equal(K[["excluded_x_exclude_rule"]], 1)
  expect_true(file.exists(file.path(cfg$output_dir, "prisma", "prisma_counts.csv")))
})

test_that("an incomplete download stops the merge with a clear message", {
  cfg <- fx_cfg(intersections = FALSE)
  put_state(cfg, "openalex", "B1_1", list())
  expect_error(sr_records(cfg), "not been downloaded")
})
