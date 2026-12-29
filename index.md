# sysrevR ![version 1.3.1](https://img.shields.io/badge/version-1.3.1-blue)

**sysrevR** runs one search design, written in advance, in several
bibliographic databases and turns the results into a documented,
reproducible literature corpus with every count of the PRISMA 2020 flow
diagram. *Phiên bản tiếng Việt:
[README_vi.md](https://trandangtuyen.github.io/sysrevR/README_vi.md).*

- **Search** OpenAlex, Web of Science (Starter API), Scopus (Search API)
  and PubMed (E-utilities) with the same core boolean strings; downloads
  are cached and resume where a quota stopped.
- **Import** records exported from any other database (RIS, BibTeX, CSV)
  into the same flow.
- **Merge** with declared de-duplication rules (record identifier, DOI,
  normalised title and year) and link every record to its OpenAlex work
  for full metadata.
- **Screen** titles with a declared rule, record two reviewers’
  decisions in a worksheet, measure their agreement (Cohen’s kappa) and
  apply the agreed decisions.
- **Report** every PRISMA 2020 count, the diagram (with the PRISMA2020
  package), a filled-in PRISMA checklist, LaTeX macros and tables, and
  bibliometric figures (with bibliometrix).
- **Describe the field** with the standard bibliometrix report (figures
  1a-6c: production, citations, co-citation, historiograph, keywords,
  thematic map, collaboration) for the whole corpus, the kept records
  and each search block – new in 1.2.0,
  [`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md).
- **Run a full systematic review** on the records found – new in 1.3.0:
  blinded title/abstract screening by two reviewers (Cohen’s kappa,
  calibration), full-text assessment with a check sample, data
  extraction and appraisal declared in `sysrev.yml`, citation searching
  in OpenAlex, and the PRISMA 2020 flow of the review.
- **Check a manuscript** (LaTeX or Word): thirteen citation checks,
  coverage of the most cited works of the field, co-citation clusters.
- **Update** the searches months later with the same design, and
  **export** record sets to Zotero, EndNote or BibTeX.

Authors: Phan Dinh Khoi ([ORCID](https://orcid.org/0000-0001-9097-1043))
and Tran Dang Tuyen (maintainer,
[ORCID](https://orcid.org/0009-0000-1493-067X)), Can Tho University.
Cite with `citation("sysrevR")`. Documentation site:
<https://trandangtuyen.github.io/sysrevR/>.

## Installation

``` r

install.packages("remotes")
remotes::install_github("TranDangTuyen/sysrevR", build_vignettes = TRUE)
# optional, for the corresponding steps:
install.packages(c("bibliometrix", "ggplot2", "PRISMA2020", "rsvg", "keyring", "xml2", "igraph", "rmarkdown"))
```

## Try it without keys

``` r

library(sysrevR)
f   <- sr_example()            # offline example project (invented records)
cfg <- sr_config(f)
m   <- sr_merge(cfg)           # de-duplication and OpenAlex linking
s   <- sr_screen(m, cfg)       # title screening
pc  <- sr_prisma(m, cfg, s, draw = FALSE)
sr_checklist(cfg, pc, m)       # PRISMA 2020 checklist
vignette("sysrevR")            # the whole workflow, step by step
vignette("sysrev-yml")         # designing sysrev.yml, section by section
```

## Your own project

``` r

sr_init("~/review", language = "en")   # commented sysrev.yml template
sr_set_key("scopus"); sr_set_key("wos") # once per computer (system keyring); optional: "openalex", "pubmed"
sr_run("~/review/sysrev.yml")           # search -> merge -> screen -> PRISMA -> figures -> LaTeX -> report
```

| Step | Function | Output (in `sysrev_output/<sources>/`) |
|----|----|----|
| Search, resume, check keys | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md), [`sr_progress()`](https://trandangtuyen.github.io/sysrevR/reference/sr_progress.md), [`sr_check_keys()`](https://trandangtuyen.github.io/sysrevR/reference/sr_check_keys.md) | `sysrev_cache/` (raw records, local only) |
| Import export files | `imports:` in sysrev.yml, [`sr_import()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import.md) | merged as additional databases |
| Merge and link to OpenAlex | [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md) | `merge/` |
| Screen, reviewers’ worksheet, kappa | [`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md), [`sr_screen_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_sheet.md), [`sr_screen_agreement()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_agreement.md), [`sr_screen_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_apply.md) | `prisma/review_sheet.csv` |
| PRISMA counts, diagram, checklist | [`sr_prisma()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma.md), [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md) | `prisma/` |
| Bibliometrics, figures, LaTeX | [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md), [`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md), [`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md) | `biblio/`, `figures/`, `latex/` |
| Standard bibliometrix report (1a-6c) | [`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md), or `sr_run(steps = c(..., "report"))` | `biblio/report/<corpus>/` |
| Blinded screening, full text, extraction, review flow (1.3.0) | [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md), [`sr_screen_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_collect.md), [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md), [`sr_fulltext_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_apply.md), [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md), [`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md), [`sr_snowball()`](https://trandangtuyen.github.io/sysrevR/reference/sr_snowball.md), [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md) | `prisma/blind/`, `fulltext/`, `extraction/`, `review/` |
| Manuscript checks | [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md), [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md), [`sr_cocitation()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cocitation.md) | `audit/`, `coverage/`, `cocitation/` |
| Choosing works to cite | [`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md), [`sr_cite_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_apply.md) | `coverage/<document>/cite_sheet.xlsx`, `cite_new.bib` |
| Living review, export | [`sr_update()`](https://trandangtuyen.github.io/sysrevR/reference/sr_update.md), [`sr_export()`](https://trandangtuyen.github.io/sysrevR/reference/sr_export.md) | `updates/`, `export/` |

## Standard bibliometrix report (new in 1.2.0)

[`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md)
runs the six sections of the bibliometrix example report (Aria and
Cuccurullo, 2017; “Science Mapping Analysis with bibliometrix R-package:
an example”, 2022) on the corpus that sysrevR built, so the descriptive
figures no longer need separate scripts.

``` r

cfg <- sr_config("~/review/sysrev.yml")
sr_biblio_report(cfg, corpus = "kept")                     # quick: intersection records kept by the screening
r <- sr_biblio_report(cfg, corpus = c("all", "blocks"))    # whole corpus and one report per search block
r$corpora                                                  # documents and files per corpus
sr_run("~/review/sysrev.yml", steps = c("biblio", "figures", "latex", "report"))   # as a pipeline step
```

Each corpus gets its own folder `biblio/report/<corpus>/` (`ALL`,
`KEPT`, one per block):

| Section | Files |
|----|----|
| 1\. Descriptive analysis | `1_summary.txt`; `1a`-`1e` most productive authors and countries, annual production, average citations per year and per article; `1f_most_cited_references.csv` |
| 2\. Intellectual structure | `2a_cocitation_references.png`, `2b_cocitation_sources.png` (+ network statistics) |
| 3\. Historiograph | `3_historiograph.png`, `3_historiograph_LCS_GCS.csv` |
| 4\. Conceptual structure | `4a_keyword_cooccurrences.png`, `4b_MCA_*.png` (terms, documents) |
| 5\. Thematic map | `5_thematic_map.png`, `5_thematic_clusters.csv` |
| 6\. Social structure | `6a`-`6c` collaboration of authors, institutions and countries (+ network statistics) |

The data are the OpenAlex works of the corpus (the bibliometrix data
frame of
[`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md)).
The `n_refs` most cited references (default 2,000) are labelled “AUTHOR
I, YEAR, SOURCE” from the corpus or from OpenAlex (cached), which also
gives the sources for journal co-citation. Corpora below `small`
documents (default 100) use the lower thresholds of the example for
small collections, recorded in each `log.txt`; a step that fails is
skipped with a message. Kept records that exist only in Web of Science
or Scopus have no OpenAlex work and are not in the report (the count is
printed). The report is not in the default
[`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
steps because it is slow on large corpora.

## Full systematic review (new in 1.3.0)

The intersection searches can be the evidence base of a full systematic
review. Declare the reasons for exclusion, the extraction fields and the
appraisal items in a `review:` section of `sysrev.yml`:

``` yaml
review:
  reasons: {E1: not about investment decisions, E4: not a quantitative study, E6: outside the time window}
  extraction:
    algorithm: {label: RL algorithm, options: [DQN, PPO, A2C, DDPG, SAC, other]}
    market: Market and period
  appraisal: {Q1: Out-of-sample test separated in time?, Q3: Transaction costs included?}
  check_share: 0.2      # share checked by the second reviewer at full text and extraction
  calibration: 50       # first records screened jointly before independent screening
```

``` r

s <- sr_screen(sr_merge(cfg), cfg)
sr_screen_blind(s, cfg)          # prisma/blind/screen_R1.xlsx, screen_R2.xlsx: titles, abstracts, links; no rule, no other reviewer
sr_screen_collect(cfg, s)        # kappa (overall and calibration) -> review_sheet.csv
sr_screen_apply(cfg)             # agreed decisions -> overrides file
sr_fulltext_sheet(cfg)           # fulltext/fulltext_R1.xlsx (all), fulltext_R2.xlsx (check sample)
sr_fulltext_apply(cfg)           # counts, reasons, included_studies.csv
sr_extract_sheet(cfg); sr_extract_collect(cfg)
cand <- sr_snowball(cfg)         # backward and forward citations in OpenAlex
sr_prisma_review(cfg)            # review/prisma_review.pdf
```

## Design choices

- The search design lives in a plain YAML file that is read as data,
  never evaluated, and can be archived with the paper. API keys never
  enter it: they stay in the system keyring, `~/.Renviron` or a local
  `.env`.
- The core boolean string is identical in every database; sysrevR adds
  each database’s field and filter syntax (`TS=`, `TITLE-ABS-KEY()`,
  `[tiab]`, `title_and_abstract.search`) and records the exact string
  sent, with its date, for PRISMA item 7.
- De-duplication rules are fixed and reported: within a database by
  record identifier; across databases by DOI, else normalised title (at
  least 20 characters) and year (within one year); every merged record
  is then linked to OpenAlex (existing record, DOI, or near-identical
  title) so that references and citations come from one metadata source.
  Records that cannot be linked are reported as “not retrieved”.
- Raw Web of Science and Scopus records stay in the local cache: the
  providers’ terms do not allow redistribution. Exports of records that
  carry their metadata are for the authors’ own use.

## Validation

The package reproduces, number for number, the multi-database
bibliometric analysis of an empirical finance paper (paper8 of the
authors’ project): 45/45 merge and PRISMA counts, 46/46 descriptive
statistics and macros, and 20/20 citation-audit results
(`inst/validation/`).

## Upgrading from 0.2.x

``` r

remotes::install_github("TranDangTuyen/sysrevR")
```

Existing projects keep working: `sysrev.yml`, `sysrev_cache/` and stored
keys are unchanged. New sections (`manuscripts:`, `checklist:`,
`imports:`) are optional.
[`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
now also runs the co-citation clusters and the checklist; use
`steps = c("biblio", "figures", "latex")` for the 0.2 behaviour. See
`NEWS.md`.

## Related software

synthesisr and ASySD de-duplicate exported files; litsearchr builds
search strings; openalexR, rscopus and rentrez are single-database
clients; bibliometrix analyses one exported corpus; PRISMA2020 draws the
diagram; revtools and metagear support screening. sysrevR adds the
multi-database search with one declared design, OpenAlex as the metadata
hub, the complete multi-database PRISMA bookkeeping and the link from
the corpus back to the manuscript.

## Contributing

Bug reports and suggestions are welcome in the [issue
tracker](https://github.com/TranDangTuyen/sysrevR/issues); see
[CONTRIBUTING](https://trandangtuyen.github.io/sysrevR/CONTRIBUTING.md).
Please note that this project is released with a Contributor Code of
Conduct; by contributing you agree to abide by its terms.

## License

MIT © Tran Dang Tuyen; Can Tho University.
