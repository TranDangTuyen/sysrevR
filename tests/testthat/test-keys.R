test_that("sr_import_keys reads the old multi-key layout and stops at R code", {
  f <- tempfile(fileext = ".txt")
  writeLines(c("# Khoa Scopus", strrep("a", 32), "# Khoa OpenAlex", strrep("b", 22), "#Khoa WoS", strrep("c", 40),
               "## Khai bao cac nguon", "DOCS <- list(", strrep("d", 32)), f)
  got <- list()
  testthat::local_mocked_bindings(sr_set_key = function(name, value = NULL, store = "keyring") { got[[name]] <<- value; invisible(TRUE) })
  res <- sr_import_keys(f)
  expect_equal(res, c("scopus", "openalex", "wos"))
  expect_equal(nchar(got$scopus), 32); expect_equal(nchar(got$wos), 40)
  expect_false(any(vapply(got, function(v) grepl("d", v), TRUE)))   # nothing after the R code is read
})

test_that("environment variables have priority and values are never returned visibly", {
  withr_env <- Sys.getenv("WOS_API_KEY", unset = NA)
  Sys.setenv(WOS_API_KEY = "x123")
  on.exit(if (is.na(withr_env)) Sys.unsetenv("WOS_API_KEY") else Sys.setenv(WOS_API_KEY = withr_env))
  expect_invisible(sr_get_key("wos"))
  st <- sr_key_status()
  expect_true(st$found[st$name == "wos"]); expect_equal(st$where[st$name == "wos"], "environment")
  expect_false("value" %in% names(st))
})
