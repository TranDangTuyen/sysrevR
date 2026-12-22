# Contributing to sysrevR

Thank you for considering a contribution. sysrevR is maintained by Tran
Dang Tuyen (Can Tho University).

## Reporting a problem

Open an [issue](https://github.com/TranDangTuyen/sysrevR/issues) with

- the output of
  [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html) and
  `packageVersion("sysrevR")`;
- the smallest `sysrev.yml` that shows the problem (remove anything
  confidential);
- the messages printed by the function that failed.

**Never paste API keys** (Scopus, Web of Science, OpenAlex, NCBI) in an
issue. sysrevR never prints them; if a key appears in a log you share,
revoke it and create a new one. Do not attach raw Web of Science or
Scopus records: the providers’ terms do not allow redistribution. Record
identifiers are enough.

## Proposing a change

1.  Fork the repository and create a branch from `main`.
2.  Keep the R code ASCII only (CRAN); user messages are written in
    English through `say()`, `tr()` or `sr_abort()` and translated in
    `inst/i18n/vi.json` (keep the same `%s`/`%d` placeholders).
3.  Add or update tests in `tests/testthat/`. Tests must run offline:
    use
    [`sr_example()`](https://trandangtuyen.github.io/sysrevR/reference/sr_example.md),
    the fixtures in `helper-fixtures.R`, or
    [`httr2::local_mocked_responses()`](https://httr2.r-lib.org/reference/with_mocked_responses.html)
    for web APIs.
4.  Run `devtools::document()`, `devtools::test()` and
    `devtools::check()`; describe the change in `NEWS.md`.
5.  Open a pull request that explains the motivation and links the
    related issue.

Changes to the de-duplication or screening rules alter published counts:
they need a clear rationale, a test with hand-computed expectations, and
a note in `NEWS.md`.

## Adding a database

A source needs: a translation of the core boolean string
(`R/translate.R`), a resumable searcher that saves its state after every
page (`R/search.R`), a record normaliser (`R/records.R`), a key entry if
any (`R/keys.R`) and a mocked test. Databases without an API can already
be used through `imports:` (RIS, BibTeX or CSV exports).

## Code of conduct

Please note that this project is released with a Contributor Code of
Conduct. By contributing to this project you agree to abide by its
terms.
