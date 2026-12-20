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
