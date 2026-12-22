# v0.4: Word manuscripts, co-citation clusters, search updates.

ex4 <- function() { old <- options(sysrevR.quiet = TRUE); on.exit(options(old)); sysrevR::sr_config(sysrevR::sr_example()) }

test_that("a Word manuscript is audited: Zotero, Mendeley, EndNote fields and typed citations", {
  skip_if_not_installed("xml2")
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex4()
  a <- sr_audit(cfg, check_doi = FALSE)[["example_word"]]
  expect_equal(a$format, "docx")
  s <- a$summary
  expect_equal(s$citation_commands, 9)
  expect_equal(s$cited_works, 7)
  expect_setequal(unique(a$cites$cmd), c("zotero", "mendeley", "endnote", "typed"))
  expect_equal(a$checks$A1$key, "nobody_2011")          # typed citation with no reference
  expect_equal(a$checks$A2$key, "kim_2019")             # reference never cited
  expect_equal(s$A3, 2); expect_equal(s$A9, 1); expect_equal(s$A11, 1); expect_equal(s$A13, 6)
  expect_true("doi:10.5555/ex.302" %in% a$refs$key)     # EndNote item with its DOI
  cv <- sr_coverage(cfg, a, check_doi = FALSE)
  expect_true(all(c("Introduction", "Literature review") %in% cv$by_section$section))
  expect_true(all(c("Reinforcement learning", "Sentiment") %in% cv$by_paragraph$paragraph))
  expect_equal(sum(cv$global$in_manuscript), 5)
})

test_that("typed citations and reference strings are parsed", {
  k <- sysrevR:::typed_citations("As shown (Smith, 2020; Lee et al., 2019a) and by Nguyen and Tran (2021), see Table 2 (2020).")
  expect_equal(k, list(c("smith_2020", "lee_2019"), "nguyen_2021"))
  r <- sysrevR:::parse_ref_string("Doe, J. (2024). Sentiment on a frontier stock exchange. Working paper. https://doi.org/10.5555/ex.1.")
  expect_equal(r$year, "2024"); expect_equal(r$doi, "10.5555/ex.1"); expect_equal(r$title, "Sentiment on a frontier stock exchange")
})

test_that("the co-citation network is built from the OpenAlex reference lists", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex4()
  cc <- sr_cocitation(cfg, min_cocit = 1, lookup = FALSE, plot = FALSE)
  expect_s3_class(cc, "sr_cocitation")
  expect_equal(nrow(cc$nodes), 5)
  expect_equal(nrow(cc$edges), 4)
  expect_equal(cc$nodes$local_citations[cc$nodes$W == "W900101"], 4)
  expect_equal(max(cc$edges$cocitations), 2)             # W900201 and W900202, co-cited twice
  expect_equal(sum(cc$clusters$works), 5)
  cc2 <- sr_cocitation(cfg, min_cocit = 2, lookup = FALSE, plot = FALSE, write = FALSE)
  expect_equal(nrow(cc2$edges), 1)
  a <- sr_audit(cfg, check_doi = FALSE)[[1]]
  cc3 <- sr_cocitation(cfg, audit = a, min_cocit = 1, lookup = FALSE, plot = FALSE, write = FALSE)
  expect_equal(sum(cc3$nodes$in_manuscript), 5)          # 101, 102, 201, 301 by DOI; 202 by title
  expect_true(file.exists(file.path(cfg$output_dir, "cocitation", "COCITATION.md")))
})

test_that("an update archives the round, compares the merges and is logged", {
  old <- options(sysrevR.quiet = TRUE); on.exit(options(old))
  cfg <- ex4()
  p <- sysrevR:::update_begin(cfg)
  rd <- file.path(cfg$cache_dir, "rounds", "2026-12-20")
  expect_true(file.exists(file.path(rd, "openalex", "B1_cpt_1.rds")))
  expect_false(file.exists(file.path(cfg$cache_dir, "openalex", "B1_cpt_1.rds")))
  expect_identical(sysrevR:::update_begin(cfg)$round, "2026-12-20")      # resumes, does not archive twice
  # simulated new round: the same records plus one new OpenAlex work in B1
  for (s in cfg$sources) file.copy(list.files(file.path(rd, s), full.names = TRUE), file.path(cfg$cache_dir, s), overwrite = TRUE)
  f <- file.path(cfg$cache_dir, "openalex", "B1_cpt_1.rds")
  st <- readRDS(f)
  st$records <- c(st$records, list(list(id = "https://openalex.org/W900105", doi = "https://doi.org/10.5555/ex.105",
    title = "A new study of prospect theory and portfolios", display_name = "A new study of prospect theory and portfolios",
    publication_year = 2027L, type = "article", cited_by_count = 0, primary_location = list(source = list(display_name = "J")),
    authorships = list(), referenced_works = list())))
  st$total <- length(st$records); st$date <- "2027-03-01"
  saveRDS(st, f)
  u <- sysrevR:::update_finish(cfg)
  expect_s3_class(u, "sr_update")
  expect_equal(nrow(u$new_records), 1)
  expect_equal(u$new_records$W, "W900105")
  expect_equal(nrow(u$no_longer_returned), 0)
  expect_equal(u$summary$corpus_updated - u$summary$corpus_previous, 1)
  expect_false(file.exists(file.path(cfg$cache_dir, "update_pending.rds")))
  expect_true(file.exists(file.path(cfg$output_dir, "updates", "updates_log.csv")))
  ck <- sr_checklist(cfg, write = FALSE)
  expect_match(ck$text[ck$item == "24c"], "Searches re-run")
  expect_error(sr_update(cfg), "to_date is fixed")
})
