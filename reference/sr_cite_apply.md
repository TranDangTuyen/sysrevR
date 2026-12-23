# BibTeX entries for the works the authors chose to cite

Reads the worksheet of \[sr_cite_sheet()\] and writes a BibTeX file with
the works marked \`cite\` that the manuscript does not cite yet. Works
with an OpenAlex record get its metadata (authors, journal, volume,
pages, DOI); the others keep the fields of the database that returned
them. Works whose DOI is already in the manuscript's \`.bib\` are not
written again: their existing keys are listed instead. New keys never
repeat a key of the manuscript's \`.bib\`. Check every entry before
pasting it into the manuscript's \`.bib\`.

## Usage

``` r
sr_cite_apply(
  cfg,
  file = NULL,
  out = NULL,
  m = NULL,
  bib = NULL,
  dry_run = FALSE
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- file:

  The worksheet (default: \`cite_sheet.xlsx\`, else \`cite_sheet.csv\`,
  of the first manuscript).

- out:

  Output \`.bib\` file (default \`cite_new.bib\` next to the worksheet).

- m:

  An \`sr_merge\` (computed from the cache when \`NULL\`).

- bib:

  The manuscript's \`.bib\` file(s) (default: from \`manuscripts:\` in
  sysrev.yml).

- dry_run:

  Report without writing the \`.bib\` file?

## Value

A data frame (invisible) of the chosen works with \`key\` (new or
existing) and \`status\` (\`new\` or \`already_in_bib\`); the path of
the \`.bib\` file is in \`attr(, "file")\`.

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
w <- sr_cite_sheet(cfg, top_x = Inf, format = "csv", check_doi = FALSE)
#> Citation audit: example_paper
#> Citation audit: example_word
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
#> Citation worksheet: /tmp/RtmpeWLOX2/sysrevR_example_1d622e639dd4/sysrev_output/openalex_wos_scopus/coverage/example_paper/cite_sheet.csv (4 works, 1 already cited). Fill `decision` with cite or skip, then run sr_cite_apply().
w$decision[!w$in_manuscript][1] <- "cite"
write.csv(w, attr(w, "file"), row.names = FALSE)
r <- sr_cite_apply(cfg, file = attr(w, "file"))
#> Worksheet cite_sheet.csv: 1 to cite, 0 skipped, 2 undecided, 1 already cited.
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
#> Wrote 1 BibTeX entries to /tmp/RtmpeWLOX2/sysrevR_example_1d622e639dd4/sysrev_output/openalex_wos_scopus/coverage/example_paper/cite_new.bib. Check them, paste them into the manuscript's .bib and cite: anon2022news
#>   1 entries carry metadata from Web of Science, Scopus or imported files: complete them from the publisher's page.
r[, c("key", "status", "title")]
#>            key status
#> 1 anon2022news    new
#>                                                              title
#> 1 News sentiment and deep reinforcement learning for stock trading
```
