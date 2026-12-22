# PRISMA 2020 checklist filled in from the run

PRISMA 2020 checklist filled in from the run

## Usage

``` r
sr_checklist(
  cfg,
  counts = NULL,
  m = NULL,
  type = c("map", "review"),
  agreement = NULL,
  write = TRUE
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- counts:

  Output of \[sr_prisma()\] (read from
  \`\<output_dir\>/prisma/prisma_counts.csv\` when \`NULL\`).

- m:

  An \`sr_merge\` (only its metadata is used; read from
  \`merge/merge_meta.json\` when \`NULL\`).

- type:

  \`"map"\` when the searches position a paper (bibliometric map; items
  on pooling study results do not apply) or \`"review"\` for a
  systematic review (those items are left to the authors).

- agreement:

  Output of \[sr_screen_agreement()\] (read from
  \`prisma/review_agreement.json\`, written by \[sr_screen_apply()\],
  when \`NULL\`).

- write:

  Write \`PRISMA2020_checklist.md\` and \`.csv\` (and \`.docx\` when
  'rmarkdown' and pandoc are available) to \`\<output_dir\>/prisma/\`?

## Value

A data frame: section, item, topic, text, source (\`auto\`, \`config\`,
\`not applicable\` or \`authors\`).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
m <- sr_merge(cfg)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
pc <- sr_prisma(m, cfg, draw = FALSE)
#> PRISMA: 20 block hits -> 7 duplicates removed -> 13 unique -> 1 not retrieved -> corpus 12; intersections 8 -> 7 unique -> 4 included (3 outside OpenAlex decided by rule only); diagram not drawn
ck <- sr_checklist(cfg, pc, m, write = FALSE)
ck[ck$item %in% c("6", "16a"), c("item", "text")]
#>    item
#> 6     6
#> 22  16a
#>                                                                                                                                                                                                                                                            text
#> 6                                                                      3 databases searched through their APIs: OpenAlex (2026-12-20), Web of Science Core Collection (2026-12-20), Scopus (2026-12-20). No register, website, organisation or citation search.
#> 22 Block searches: 20 records (OpenAlex 11, Web of Science 4, Scopus 5); 7 duplicates removed (1 within, 6 across databases); 13 unique records; 1 not retrieved; 12 analysed. Intersection searches: 8 hits; 1 duplicates; 7 screened; 3 excluded; 4 included.
```
