test_that("the Vietnamese dictionary keeps the sprintf placeholders of every message", {
  d <- jsonlite::fromJSON(system.file("i18n", "vi.json", package = "sysrevR"))
  expect_gt(length(d), 100)
  ph <- function(x) regmatches(x, gregexpr("%[-0-9.]*[sdf]", x))[[1]]
  bad <- names(d)[vapply(names(d), function(k) !identical(ph(k), ph(d[[k]])), TRUE)]
  expect_equal(bad, character(0))
})

test_that("messages switch language through the option and fall back to English", {
  old <- options(sysrevR.lang = "vi"); on.exit(options(old))
  expect_equal(sysrevR:::tr("usable"), "d\u00f9ng \u0111\u01b0\u1ee3c")
  expect_equal(sysrevR:::tr("a message that has no translation"), "a message that has no translation")
  options(sysrevR.lang = "en")
  expect_equal(sysrevR:::tr("usable"), "usable")
  expect_error(sysrevR:::sr_abort("Unknown source(s): %s. Use openalex, wos, scopus.", "x"), "Unknown source")
})

test_that("the R code is ASCII only (CRAN portability)", {
  rdir <- system.file("R", package = "sysrevR")
  skip_if(!nzchar(rdir) || !length(list.files(rdir, pattern = "\\.R$")), "installed package has no R sources")
  for (f in list.files(rdir, pattern = "\\.R$", full.names = TRUE))
    expect_false(any(grepl("[^\\x01-\\x7F]", readLines(f, warn = FALSE), perl = TRUE)), info = basename(f))
})
