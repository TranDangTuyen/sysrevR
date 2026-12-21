## Submission

This is a new submission (sysrevR 0.2.1).

## Test environments

* local: macOS Sonoma 14.4 (aarch64), R 4.5.3 - R CMD check --as-cran: 0 errors, 0 warnings, 2 notes
  (new submission; HTML Tidy not installed locally)
* win-builder: R-devel (2026-12-18 r91115 ucrt), Windows Server 2022 x64: 0 errors, 0 warnings, 1 note
* GitHub Actions (r-lib/actions): macos-latest, windows-latest, ubuntu-latest, R release
* mac-builder could not be reached (HTTP 502) on 2026-12-22; macOS was checked locally and on GitHub Actions.

## R CMD check results

0 errors | 0 warnings | 1 note

* New submission.
* Possibly misspelled words in DESCRIPTION: "Haddaway" (author name of the cited PRISMA2020 paper) and
  "et al." are correct.
* The local check also lists the authors' ORCID pages (https://orcid.org/...) as "possibly invalid URLs"
  (HTTP 403); the iDs are valid, orcid.org refuses automated requests.

## Notes for the CRAN team

* Web services (OpenAlex, Web of Science Starter API, Scopus Search API) need network access and, for
  Web of Science and Scopus, personal API keys. Examples that call them are wrapped in \dontrun{}; all
  tests run offline on recorded/synthetic data.
* The package never writes to the user's home directory unless the user calls `sr_set_key(store = "renviron")`
  or `sr_import_keys(store = "renviron")`, which append the key to ~/.Renviron as documented. Caches and outputs
  are written to folders the user declares in the project file (examples use tempdir()).
* Graph layouts use a fixed seed through an internal helper that restores the user's random state.
* Messages are available in English and Vietnamese (inst/i18n/vi.json); the R code itself is ASCII.
