# sysrevR 0.2.1 (development, 2026-12-21)

* Messages: the R code is now ASCII only (CRAN portability). Messages are written in English and translated at
  run time from `inst/i18n/vi.json` (106 messages; keys are the English templates). `tr()`, `say()` and
  `sr_abort()` take the English text only; a missing translation falls back to English.
* CRAN readiness: the project language is kept inside the package (user options() are no longer changed);
  graph layouts use a seed helper that restores the user's random state; console output of `sr_run()` goes
  through message(); every exported function has an example (runnable ones use tempdir(), web calls are in
  \dontrun{}); `sr_set_key()` documents what it writes; `cran-comments.md`.
* Tests: placeholders (`%s`, `%d`, ...) are identical in every translation; language switch; ASCII-only R code.
* Authors: Phan DK (first author, thesis advisor) and Tran DT (author, maintainer), Can Tho University (copyright holder,
  funder); `inst/CITATION`; GitHub URL/BugReports; R-CMD-check workflow.

# sysrevR 0.2.0 (development, 2026-12-21)

* `sr_biblio()`: bibliometric description of the merged corpus with bibliometrix (`convert2df(dbsource =
  "openalex_api")`, as in paper8): records, block profiles, citation flows and bridges between blocks,
  Jaccard overlap of reference lists, intersection summary, optional `mentions` (Table 1 Panel C),
  keyword network and thematic map.
* `sr_figures()`: generic F01-F11 (F05 is new: corpus coverage by database combination).
* `sr_latex()`: every PRISMA and bibliometric number as `\newcommand` macros (prefix from `latex: prefix:`),
  search-string table (PRISMA item 7), positioning table, `macros_index.csv`; optional `latex: copy_to:`.
* `sr_run()` runs biblio -> PRISMA (corpus = records kept by bibliometrix) -> figures -> LaTeX when the
  packages are installed. New sysrev.yml sections: `biblio`, `mentions`, `latex`.
* `sr_import_keys()`: one-key files are identified by their file name.
* `inst/validation/tai_lap_paper8_v02.R`: compares with paper8 Part D (Table 1 data and macros): 46/46 match.
* Fixes after the first run on paper8: no DOI to look up no longer breaks `sr_merge()`; apostrophes in PRISMA
  box texts are made typographic (Graphviz single-quoted labels broke the PDF/PNG/SVG export); figure PDFs
  use cairo and ASCII dashes/quotes; the Graphviz source is kept as `prisma/prisma_flow.gv`.

# sysrevR 0.1.0 (development, 2026-12-20)

* First version, generalised from the paper8 (JBEF) bibliometric scripts.
* `sysrev.yml`: declarative, validated configuration (never evaluated as R code).
* Keys kept apart: environment variables, system keyring (`sr_set_key()`), or `.env`;
  `sr_import_keys()` moves keys out of old text files.
* `sr_search()`: OpenAlex, Web of Science Starter API and Scopus Search API with resumable caches,
  quota handling and automatic fallback to the key's Scopus service level (25 per page, `start` paging).
* `sr_merge()`: pre-registered de-duplication (ID, DOI, title + year) and OpenAlex enrichment
  (existing record, DOI, title), with every count of the PRISMA flow.
* `sr_screen()`: declared title rule plus hand decisions; flags records found only outside OpenAlex.
* `sr_prisma()`: multi-database PRISMA 2020 counts and diagram (PRISMA2020 package).
* `inst/validation/tai_lap_paper8.R`: reproduces the paper8 two-source merge from its downloaded data.
