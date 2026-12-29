# Changelog

## sysrevR 1.3.1 (2026-12-29)

- Documentation.
  [`vignette("sysrevR")`](https://trandangtuyen.github.io/sysrevR/articles/sysrevR.md)
  (and the Vietnamese
  [`vignette("sysrevR-vi")`](https://trandangtuyen.github.io/sysrevR/articles/sysrevR-vi.md))
  now runs the whole full-review workflow offline on the example
  project: blinded screening by two reviewers with Cohen’s kappa and the
  settling of disagreements, full-text assessment with a check sample,
  extraction and appraisal, citation searching and the PRISMA 2020 flow
  of the review; new sections on installation and citation and on the
  bibliometric description and the standard bibliometrix report.
  [`vignette("sysrev-yml")`](https://trandangtuyen.github.io/sysrevR/articles/sysrev-yml.md)
  (and `sysrev-yml-vi`) has a new section 11 on the `review:` section of
  `sysrev.yml` (keys, defaults, rules, output files), new YAML error
  messages and the PRISMA 2020 items 9, 10, 11, 16a and 16b in the
  reporting table.
- Title and citation reflect the scope of the package since 1.3.0:
  “Multi-Database Systematic Reviews and Bibliometric Maps”.
  `citation("sysrevR")` gives the installed version and the repository
  URL; `CITATION.cff` added for GitHub’s “Cite this repository”.

## sysrevR 1.3.0 (2026-12-29)

- **Full systematic review** after the searches, with the intersection
  searches as evidence base:
  - [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md):
    one title/abstract worksheet per reviewer
    (`prisma/blind/screen_<R>.xlsx`), same random order for all,
    abstracts and open-access links from OpenAlex (looked up by OpenAlex
    ID or DOI, cached), DOI links, drop-down lists for decisions and
    reason codes, the first `calibration` rows marked for a joint
    calibration exercise. The worksheets never show the title rule,
    suggestions or the other reviewer’s decisions. Also for other record
    sets (e.g. `name = "snowball"`).
  - [`sr_screen_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_collect.md):
    gathers the blinded worksheets, Cohen’s kappa overall and on the
    calibration rows, `final` for disagreements, and copies the
    decisions to `review_sheet.csv` for
    [`sr_screen_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_apply.md).
  - [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md)
    /
    [`sr_fulltext_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_apply.md):
    full-text eligibility (retrieved, decision, reason code) by the
    first reviewer and an independent check sample by the second (stable
    sample, `check_share`), disagreements settled in
    `fulltext_disagreements.csv`; counts, excluded reports with reasons
    (PRISMA item 16b) and `included_studies.csv`.
  - [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md)
    /
    [`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md):
    extraction fields and appraisal items declared in `sysrev.yml`,
    codebook, check sample, discrepancies and agreement.
  - [`sr_snowball()`](https://trandangtuyen.github.io/sysrevR/reference/sr_snowball.md):
    one round of backward and forward citation searching in OpenAlex,
    restricted to the review window and to records not yet screened.
  - [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md):
    PRISMA 2020 flow of the review (identification by database,
    duplicates, screening, reports sought / not retrieved / assessed /
    excluded with reasons, included; optional citation-searching arm),
    drawn with PRISMA2020 in `review/`.
- New optional `review:` section of `sysrev.yml` (`reasons`,
  `extraction`, `appraisal`, `check_share`, `seed`, `calibration`);
  default reasons E1-E7.

## sysrevR 1.2.0 (2026-12-28)

- **Standard bibliometrix report**
  [`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md):
  the six sections of the bibliometrix example report (Aria and
  Cuccurullo 2022) – descriptive analysis (1a-1e, `1_summary.txt`) and
  most cited references (1f), co-citation of references (2a) and sources
  (2b), historiograph (3), keyword co-occurrences (4a) and MCA
  conceptual structure (4b), thematic map and clusters (5),
  collaboration of authors, institutions and countries (6a-6c) – for the
  whole corpus (`"all"`), the intersection records kept by the screening
  (`"kept"`, those linked to OpenAlex) and each block (`"blocks"`).
  Output in `<output_dir>/biblio/report/<corpus>/` with a `log.txt` per
  corpus. The most cited references (`n_refs`, default 2,000) are
  labelled “AUTHOR I, YEAR, SOURCE” from the corpus or from OpenAlex
  (cached with
  [`sr_cocitation()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cocitation.md)),
  which also gives the sources needed for 2b; corpora below `small`
  documents use the small-collection thresholds. Until now these figures
  had to come from separate scripts;
  [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md)
  and
  [`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md)
  are unchanged.
- [`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
  gains the optional step `"report"` (not in the default steps: slow on
  large corpora).
- The report keeps the console and the working folder clean: the
  historiograph legend is not printed (it is saved as
  `3_historiograph_LCS_GCS.csv`) and plots that ‘bibliometrix’ draws on
  the current device go to a null device instead of a stray
  `Rplots.pdf`.
- Tested on the TLTQ project (three sources, 11,904 documents; corpora
  all, kept and six blocks).
- New vignettes
  [`vignette("sysrev-yml")`](https://trandangtuyen.github.io/sysrevR/articles/sysrev-yml.md)
  and
  [`vignette("sysrev-yml-vi")`](https://trandangtuyen.github.io/sysrevR/articles/sysrev-yml-vi.md):
  how to design `sysrev.yml`, section by section (blocks and
  intersections, core boolean strings and their translation, document
  types, period per database, screening rule and overrides, merge rules,
  imports, bibliometric and LaTeX outputs, manuscripts, checklist,
  common YAML mistakes, piloting and freezing, reporting under PRISMA
  2020). The templates written by
  [`sr_init()`](https://trandangtuyen.github.io/sysrevR/reference/sr_init.md)
  point to them.

## sysrevR 1.1.0 (2026-12-24)

- **Citation worksheet**
  [`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md):
  the included intersection records (all, or the most cited per search
  with `top_x = c(X_a = Inf, default = 20)`) and optionally the most
  cited works of each block, one row per work, with the works the
  manuscript already cites marked (same matching as
  [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md)),
  optional suggestions (shown, never applied) and a `decision` column
  (`cite` / `skip`). Written as `.xlsx` with a drop-down list when
  ‘openxlsx’ is installed, otherwise as CSV; decisions already typed are
  kept on rewrite.
- [`sr_cite_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_apply.md):
  BibTeX entries for the works marked `cite` that the manuscript does
  not cite yet (OpenAlex metadata where available), new keys that never
  repeat a key of the manuscript’s `.bib`, and the existing keys of
  chosen works already in the `.bib`.
- `bib_key()` and `write_bib()` (internal) accept keys to avoid and
  given keys.
- New suggested package: ‘openxlsx’.

## sysrevR 1.0.0 (2026-12-24)

First stable release: the functions, arguments and output files
documented below are the public interface; later 1.x versions keep them
compatible.

- **PubMed** is a fourth searchable source (`sources: [..., pubmed]`):
  NCBI E-utilities with the History server (ESearch + ESummary JSON, 500
  records per request), every term of the core string tagged `[tiab]`,
  document types as publication types `[pt]`, the period as a `[dp]`
  range; optional NCBI key (`sr_set_key("pubmed")`, 10 instead of 3
  requests per second); queries above 9,999 hits are flagged.
- **Imports** (`imports:` in sysrev.yml,
  [`sr_import()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import.md)):
  records exported from any other database (RIS, BibTeX, CSV; one file
  per search, with the database label and export date) are merged,
  de-duplicated, linked to OpenAlex and counted in the PRISMA flow, the
  checklist and the LaTeX tables as further databases.
- **Exports**
  ([`sr_export()`](https://trandangtuyen.github.io/sysrevR/reference/sr_export.md)):
  the corpus, the included, excluded or screened intersection records,
  or the records not retrieved, to RIS (Zotero, EndNote, Mendeley),
  BibTeX or CSV, with OpenAlex metadata (authors, journal, volume,
  pages, DOI, abstract, keywords) where available.
- Source handling is generic (`src_label()`, `src_order()`): labels,
  tables, figures and macros cover built-in and imported databases
  alike.
- Tests: the four web APIs are exercised offline with mocked responses
  ([`httr2::local_mocked_responses()`](https://httr2.r-lib.org/reference/with_mocked_responses.html));
  imports and exports have their own tests.
- Documentation: English README (Vietnamese in README_vi.md), pkgdown
  site configuration and workflow, CONTRIBUTING, codemeta.json, an
  upgrade guide; JOSS paper draft in `paper/` (not part of the package).

### Upgrading from 0.2.x - 0.4.x

- Install from GitHub:
  `remotes::install_github("TranDangTuyen/sysrevR")` (after a restart of
  R).
- Existing projects keep working: sysrev.yml, the cache and stored keys
  are unchanged; new sections are optional.
- [`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
  runs more steps by default (audit and coverage when `manuscripts:` is
  present, co-citation clusters, checklist). For the 0.2 behaviour:
  `sr_run(path, steps = c("biblio", "figures", "latex"))`.
- The output folder of a project with `imports:` is named after all its
  databases (e.g. `openalex_wos_scopus_ebsco`).

## sysrevR 0.4.0 (development, 2026-12-24)

- Word manuscripts:
  [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md)
  and
  [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md)
  read .docx files (package ‘xml2’, in Suggests). Citations inserted by
  Zotero, Mendeley or EndNote are read from their fields (CSL JSON,
  EndNote XML, including the base64 `EN.CITE.DATA` variant); citations
  typed by hand, “(Smith, 2020; Lee et al., 2019)” and “Smith (2020)”,
  are matched to the reference list by first author and year. The
  reference list is the reference manager’s bibliography field or the
  paragraphs after a “References” / “Tai lieu tham khao” heading.
  Sections come from the heading styles. In sysrev.yml:
  `manuscripts: <name>: docx: paper.docx` (no .bib needed).
- [`sr_cocitation()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cocitation.md):
  co-citation clusters of the field (Part C3) from the OpenAlex
  reference lists: the `n` works the corpus cites most, edges with at
  least `min_cocit` co-citations, Louvain clusters (package ‘igraph’, in
  Suggests; connected components otherwise), titles of cited works
  outside the corpus looked up by OpenAlex ID (cached), which clusters
  the manuscript cites, figure and `COCITATION.md`. New
  [`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
  step “cocitation”.
- [`sr_update()`](https://trandangtuyen.github.io/sysrevR/reference/sr_update.md):
  periodic update of the searches with the same design (living review).
  Archives the previous downloads in `<cache_dir>/rounds/<date>/`,
  resumes across quota limits, then reports new records, records no
  longer returned and new intersection records, logs the round in
  `updates/updates_log.csv`;
  [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md)
  reports it under item 24c.
  [`sr_screen_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_sheet.md)
  gains `ids =` to put chosen records (e.g. the new ones) in the
  worksheet.
- Vietnamese vignette “Tu chuoi tim kiem den bao cao PRISMA 2020 voi
  sysrevR”; the English vignette covers the new steps.
- Example project: a Word manuscript with Zotero, Mendeley and EndNote
  fields and typed citations.

## sysrevR 0.3.0 (development, 2026-12-23)

- Authors’ reading of the screening (PRISMA 2020 item 8):
  [`sr_screen_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_sheet.md)
  writes `prisma/review_sheet.csv` (records decided by the rule alone
  outside OpenAlex, and titles matching both patterns; one decision and
  one note column per reviewer; optional suggestions shown, never
  applied; decisions already typed are kept);
  [`sr_screen_agreement()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_agreement.md)
  gives Cohen’s kappa between two reviewers;
  [`sr_screen_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_apply.md)
  writes the agreed decisions to the overrides file (backup first;
  disagreements wait for a `final` decision) and
  `prisma/review_agreement.json`.
- [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md):
  citation audit of a LaTeX manuscript (checks A1-A13 of the paper8
  scripts, Part A): keys missing from the .bib, uncited entries, missing
  DOIs, DOIs not in OpenAlex, title/year/first-author mismatches,
  retracted works, preprints, duplicate DOIs, secondary citations, long
  clusters, paragraphs that list studies, self-citations without DOI,
  citations typed by hand. Reads a new `manuscripts:` section of
  sysrev.yml (globs allowed).
- [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md):
  coverage of the field by the manuscript’s references (Part C):
  citations by section and by paragraph of one section; most cited works
  of the corpus, works most cited by the corpus (OpenAlex reference
  lists, no bibliometrix needed), leading works per block, included
  intersection records.
- [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md):
  PRISMA 2020 checklist (42 rows) filled in from the configuration and
  the counts; items that do not apply to a bibliometric map are marked;
  others are left to the authors or written in a new `checklist:`
  section of sysrev.yml. Markdown, CSV and (with rmarkdown + pandoc)
  Word.
- [`sr_example()`](https://trandangtuyen.github.io/sysrevR/reference/sr_example.md):
  offline example project (invented records in three databases, a short
  manuscript with planted citation problems); used by the examples, the
  tests and the new vignette “From searches to a PRISMA 2020 report with
  sysrevR”.
- [`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
  gains the steps “audit”, “coverage” and “checklist”; `REPORT.md`
  points to the worksheet when records are still decided by the rule
  alone.
- `inst/validation/tai_lap_paper8_v03.R`: compares
  [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md)
  with Part A of the paper8 scripts.

## sysrevR 0.2.1 (development, 2026-12-21)

- Messages: the R code is now ASCII only (CRAN portability). Messages
  are written in English and translated at run time from
  `inst/i18n/vi.json` (106 messages; keys are the English templates).
  `tr()`, `say()` and `sr_abort()` take the English text only; a missing
  translation falls back to English.
- CRAN readiness: the project language is kept inside the package (user
  options() are no longer changed); graph layouts use a seed helper that
  restores the user’s random state; console output of
  [`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
  goes through message(); every exported function has an example
  (runnable ones use tempdir(), web calls are in );
  [`sr_set_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_set_key.md)
  documents what it writes; `cran-comments.md`.
- Tests: placeholders (`%s`, `%d`, …) are identical in every
  translation; language switch; ASCII-only R code.
- Authors: Phan DK (first author, thesis advisor) and Tran DT (author,
  maintainer), Can Tho University (copyright holder, funder);
  `inst/CITATION`; GitHub URL/BugReports; R-CMD-check workflow.

## sysrevR 0.2.0 (development, 2026-12-21)

- [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md):
  bibliometric description of the merged corpus with bibliometrix
  (`convert2df(dbsource = "openalex_api")`, as in paper8): records,
  block profiles, citation flows and bridges between blocks, Jaccard
  overlap of reference lists, intersection summary, optional `mentions`
  (Table 1 Panel C), keyword network and thematic map.
- [`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md):
  generic F01-F11 (F05 is new: corpus coverage by database combination).
- [`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md):
  every PRISMA and bibliometric number as `\newcommand` macros (prefix
  from `latex: prefix:`), search-string table (PRISMA item 7),
  positioning table, `macros_index.csv`; optional `latex: copy_to:`.
- [`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
  runs biblio -\> PRISMA (corpus = records kept by bibliometrix) -\>
  figures -\> LaTeX when the packages are installed. New sysrev.yml
  sections: `biblio`, `mentions`, `latex`.
- [`sr_import_keys()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import_keys.md):
  one-key files are identified by their file name.
- `inst/validation/tai_lap_paper8_v02.R`: compares with paper8 Part D
  (Table 1 data and macros): 46/46 match.
- Fixes after the first run on paper8: no DOI to look up no longer
  breaks
  [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md);
  apostrophes in PRISMA box texts are made typographic (Graphviz
  single-quoted labels broke the PDF/PNG/SVG export); figure PDFs use
  cairo and ASCII dashes/quotes; the Graphviz source is kept as
  `prisma/prisma_flow.gv`.

## sysrevR 0.1.0 (development, 2026-12-20)

- First version, generalised from the paper8 (JBEF) bibliometric
  scripts.
- `sysrev.yml`: declarative, validated configuration (never evaluated as
  R code).
- Keys kept apart: environment variables, system keyring
  ([`sr_set_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_set_key.md)),
  or `.env`;
  [`sr_import_keys()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import_keys.md)
  moves keys out of old text files.
- [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md):
  OpenAlex, Web of Science Starter API and Scopus Search API with
  resumable caches, quota handling and automatic fallback to the key’s
  Scopus service level (25 per page, `start` paging).
- [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md):
  pre-registered de-duplication (ID, DOI, title + year) and OpenAlex
  enrichment (existing record, DOI, title), with every count of the
  PRISMA flow.
- [`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md):
  declared title rule plus hand decisions; flags records found only
  outside OpenAlex.
- [`sr_prisma()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma.md):
  multi-database PRISMA 2020 counts and diagram (PRISMA2020 package).
- `inst/validation/tai_lap_paper8.R`: reproduces the paper8 two-source
  merge from its downloaded data.
