# Package index

## Project and keys

- [`sr_init()`](https://trandangtuyen.github.io/sysrevR/reference/sr_init.md)
  : Create a new sysrevR project
- [`sr_config()`](https://trandangtuyen.github.io/sysrevR/reference/sr_config.md)
  : Read and validate a sysrev.yml configuration
- [`sr_example()`](https://trandangtuyen.github.io/sysrevR/reference/sr_example.md)
  : A small offline example project
- [`sr_set_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_set_key.md)
  : Store an API key in the system keyring (or in ~/.Renviron)
- [`sr_get_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_get_key.md)
  : Get an API key (internal use by the search functions)
- [`sr_key_status()`](https://trandangtuyen.github.io/sysrevR/reference/sr_key_status.md)
  : Which API keys are available (values are never shown)
- [`sr_import_keys()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import_keys.md)
  : Move keys from an old text file into the keyring
- [`sr_check_keys()`](https://trandangtuyen.github.io/sysrevR/reference/sr_check_keys.md)
  : Check the API keys with one request per source

## Searching and importing

- [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md)
  : Run the searches in every source
- [`sr_progress()`](https://trandangtuyen.github.io/sysrevR/reference/sr_progress.md)
  : Download progress of every query and source
- [`sr_translate()`](https://trandangtuyen.github.io/sysrevR/reference/sr_translate.md)
  : Translate a core boolean query into the syntax of one database
- [`sr_records()`](https://trandangtuyen.github.io/sysrevR/reference/sr_records.md)
  : Normalised record table from the downloaded data
- [`sr_import()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import.md)
  : Read an export file from another database
- [`sr_update()`](https://trandangtuyen.github.io/sysrevR/reference/sr_update.md)
  : Update the searches (living review)

## Merging, screening and PRISMA 2020

- [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md)
  : Merge the sources: de-duplicate and link every record to OpenAlex
- [`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md)
  : Screen the intersection hits by title
- [`sr_screen_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_sheet.md)
  : Worksheet for the authors' reading of screening decisions
- [`sr_screen_agreement()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_agreement.md)
  : Agreement between two reviewers
- [`sr_screen_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_apply.md)
  : Apply the authors' screening decisions
- [`sr_prisma()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma.md)
  : Counts and diagram of the PRISMA 2020 flow
- [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md)
  : PRISMA 2020 checklist filled in from the run

## Full systematic review

- [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md)
  : Blinded title and abstract worksheets, one per reviewer
- [`sr_screen_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_collect.md)
  : Gather the blinded worksheets
- [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md)
  : Full-text eligibility worksheets
- [`sr_fulltext_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_apply.md)
  : Apply the full-text assessments
- [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md)
  : Data-extraction and appraisal worksheets
- [`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md)
  : Collect the extraction
- [`sr_snowball()`](https://trandangtuyen.github.io/sysrevR/reference/sr_snowball.md)
  : One round of citation searching (snowballing) in OpenAlex
- [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md)
  : PRISMA 2020 flow of the systematic review

## Bibliometrics, figures and LaTeX

- [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md)
  : Bibliometric description of the merged corpus
- [`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md)
  : Standard bibliometrix report (figures 1a-6c) for the corpus and the
  kept records
- [`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md)
  : Draw the figures F01-F11
- [`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md)
  : Write LaTeX macros and tables
- [`sr_cocitation()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cocitation.md)
  : Co-citation clusters of the field

## Manuscript checks

- [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md)
  : Citation audit of a LaTeX or Word manuscript
- [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md)
  : Coverage of the field by the manuscript's references
- [`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md)
  : Worksheet of mapped works the manuscript could still cite
- [`sr_cite_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_apply.md)
  : BibTeX entries for the works the authors chose to cite

## Running and exporting

- [`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
  : Run the whole pipeline from a sysrev.yml file
- [`sr_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_report.md)
  : Write a short Markdown report of the run
- [`sr_export()`](https://trandangtuyen.github.io/sysrevR/reference/sr_export.md)
  : Export a set of records for a reference manager

## Package

- [`sysrevR`](https://trandangtuyen.github.io/sysrevR/reference/sysrevR-package.md)
  [`sysrevR-package`](https://trandangtuyen.github.io/sysrevR/reference/sysrevR-package.md)
  : sysrevR: multi-database literature searches, de-duplication and
  PRISMA 2020 flows
