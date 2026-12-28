# v1.3: full systematic-review stages (blinded screening, full text, extraction, PRISMA of the review), offline.

ex13 <- function() { old <- options(sysrevR.quiet = TRUE); on.exit(options(old)); sysrevR::sr_config(sysrevR::sr_example()) }

test_that("the review section has defaults and validates custom fields", {
  r <- sysrevR:::parse_review(NULL)
  expect_equal(names(r$reasons), paste0("E", 1:7))
  expect_equal(r$check, 0.2); expect_equal(r$calibration, 50L)
  r2 <- sysrevR:::parse_review(list(reasons = list(X1 = "off topic"), check_share = 0.5,
                                    extraction = list(algo = list(label = "Algorithm", options = c("PPO", "DQN")), market = "Market"),
                                    appraisal = list(Q1 = "Out of sample?")))
  expect_equal(unname(r2$reasons), "off topic")
  expect_equal(r2$extraction$algo$options, c("PPO", "DQN"))
  expect_equal(r2$extraction$market$label, "Market")
  expect_equal(unname(r2$appraisal), "Out of sample?")
  expect_error(sysrevR:::parse_review(list(check_share = 2)), "between 0 and 1")
  expect_error(sysrevR:::parse_review(list(appraisal = list(`1bad` = "x"))), "Invalid field")
})

test_that("blinded worksheets hide the rule and keep typed decisions; collect computes kappa", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex13()
  s <- sr_screen(sr_merge(cfg, write = FALSE), cfg, write = FALSE)
  p <- sr_screen_blind(s, cfg, abstracts = FALSE, format = "csv")
  expect_equal(names(p), c("R1", "R2"))
  a <- read.csv(p[["R1"]], colClasses = "character"); b <- read.csv(p[["R2"]], colClasses = "character")
  expect_equal(nrow(a), nrow(s$sheet))
  expect_equal(a$id, b$id)                                  # same order for both reviewers
  expect_false(any(c("rule_decision", "reason_rule", "suggestion", "decision_R2", "decided_by") %in% names(a)))
  expect_true(all(c("decision", "reason", "note", "abstract", "calibration") %in% names(a)))
  expect_true(file.exists(sub("\\.csv$", "_codes.csv", p[["R1"]])))
  a$decision <- "1"; b$decision <- c("0", rep("1", nrow(b) - 1)); a$note[1] <- "kept"
  write.csv(a, p[["R1"]], row.names = FALSE); write.csv(b, p[["R2"]], row.names = FALSE)
  p2 <- sr_screen_blind(s, cfg, abstracts = FALSE, format = "csv")        # rewrite keeps typed values and order
  a2 <- read.csv(p2[["R1"]], colClasses = "character")
  expect_equal(a2$id, a$id); expect_equal(a2$note[1], "kept"); expect_true(all(a2$decision == "1"))
  r <- sr_screen_collect(cfg, s)
  expect_equal(r$agreement$n, nrow(a))
  expect_equal(nrow(r$agreement$disagreements), 1)
  w <- read.csv(file.path(cfg$output_dir, "prisma", "review_sheet.csv"), colClasses = "character")
  expect_true(all(w$decision_R1[w$id %in% a$id] == "1"))
  expect_equal(sum(w$decision_R2 == "0"), 1)
})

test_that("snowball-style records can be screened under another name", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex13()
  cand <- data.frame(id = c("https://openalex.org/W91", "https://openalex.org/W92"), title = c("A portfolio", "B trading"),
                     year = c(2020, 2021), stringsAsFactors = FALSE)
  p <- sr_screen_blind(cand, cfg, name = "snowball", abstracts = FALSE, format = "csv", reviewers = "R1")
  expect_match(p[["R1"]], "snowball_R1\\.csv$")
  r <- sr_screen_collect(cfg, reviewers = "R1", name = "snowball")
  expect_equal(nrow(r$collected), 2); expect_null(r$agreement)
})

test_that("full text: check sample, disagreements settled by final, counts and included studies", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex13()
  cfg$review$check <- 1                                       # second reviewer checks every record
  p <- sr_fulltext_sheet(cfg, lookup = FALSE, format = "csv")
  a <- read.csv(p[["R1"]], colClasses = "character"); b <- read.csv(p[["R2"]], colClasses = "character")
  n <- nrow(a); expect_equal(nrow(b), n)
  skip_if(n < 3, "example has fewer than three included records")
  a$retrieved <- c("0", rep("1", n - 1)); a$decision <- c("", "0", rep("1", n - 2)); a$reason <- c("", "E4", rep("", n - 2))
  b$decision <- a$decision; b$decision[n] <- "0"; b$reason[n] <- "E1"
  write.csv(a, p[["R1"]], row.names = FALSE); write.csv(b, p[["R2"]], row.names = FALSE)
  r <- sr_fulltext_apply(cfg)
  k <- stats::setNames(r$counts$n, r$counts$key)
  expect_equal(k[["sought"]], n); expect_equal(k[["not_retrieved"]], 1)
  expect_equal(nrow(r$disagreements), 1); expect_equal(k[["pending"]], 1)       # unsettled disagreement
  d <- read.csv(file.path(cfg$output_dir, "fulltext", "fulltext_disagreements.csv"), colClasses = "character")
  d$final <- "0"; d$final_reason <- "E1"
  write.csv(d, file.path(cfg$output_dir, "fulltext", "fulltext_disagreements.csv"), row.names = FALSE)
  r <- sr_fulltext_apply(cfg)
  k <- stats::setNames(r$counts$n, r$counts$key)
  expect_equal(k[["pending"]], 0); expect_equal(k[["excluded"]], 2)
  expect_equal(k[["excluded_E4"]], 1); expect_equal(k[["excluded_E1"]], 1)
  expect_equal(k[["included"]], n - 3)
  expect_equal(nrow(read.csv(file.path(cfg$output_dir, "fulltext", "included_studies.csv"))), n - 3)
  pr <- sr_prisma_review(cfg, draw = FALSE)
  q <- stats::setNames(pr$n, pr$key)
  expect_equal(q[["included"]], n - 3); expect_equal(q[["sought"]], n)
  expect_equal(q[["screened"]] - q[["excluded_screening"]], q[["sought"]])
})

test_that("extraction worksheets follow the codebook and report discrepancies", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex13()
  expect_error(sr_extract_sheet(cfg, studies = data.frame(id = "W1", title = "A")), "No extraction fields")
  cfg$review$extraction <- list(algo = list(label = "Algorithm", options = c("PPO", "DQN")))
  cfg$review$appraisal <- c(Q1 = "Out of sample?")
  cfg$review$check <- 1
  st <- data.frame(id = c("W1", "W2"), title = c("A", "B"), stringsAsFactors = FALSE)
  p <- sr_extract_sheet(cfg, studies = st, format = "csv")
  a <- read.csv(p[["R1"]], colClasses = "character"); b <- read.csv(p[["R2"]], colClasses = "character")
  expect_true(all(c("algo", "Q1", "note") %in% names(a)))
  a$algo <- c("PPO", "DQN"); a$Q1 <- c("yes", "no"); b$algo <- c("PPO", "PPO"); b$Q1 <- c("yes", "no")
  write.csv(a, p[["R1"]], row.names = FALSE); write.csv(b, p[["R2"]], row.names = FALSE)
  r <- sr_extract_collect(cfg)
  expect_equal(nrow(r$discrepancies), 1); expect_equal(r$agreement, 3 / 4)
  expect_true(file.exists(file.path(cfg$output_dir, "extraction", "codebook.csv")))
})

test_that("labels for the PRISMA template contain no list separators", {
  expect_equal(sysrevR:::prisma_label("abstract only, thesis; duplicate"), "abstract only / thesis / duplicate")
})

test_that("full-text counts work when nothing is excluded", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex13()
  p <- sr_fulltext_sheet(cfg, lookup = FALSE, format = "csv")
  w <- read.csv(p[["R1"]], colClasses = "character"); w$retrieved <- "1"; w$decision <- "1"
  write.csv(w, p[["R1"]], row.names = FALSE)
  r <- sr_fulltext_apply(cfg)
  k <- stats::setNames(r$counts$n, r$counts$key)
  expect_equal(k[["excluded"]], 0); expect_equal(k[["included"]], nrow(w)); expect_equal(k[["pending"]], 0)
})
