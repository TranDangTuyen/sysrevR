# PRISMA 2020 flow of the systematic review

Counts and diagram of the review arm: records identified by the
intersection searches in each database, duplicates removed, records
screened and excluded at title/abstract, reports sought, not retrieved,
assessed, excluded with reasons, and studies included (from
\[sr_fulltext_apply()\]). An optional "other methods" arm reports
citation searching. The bibliometric map (block searches) is reported by
\[sr_prisma()\]. Files in \`\<output_dir\>/review/\`.

## Usage

``` r
sr_prisma_review(
  cfg,
  m = NULL,
  s = NULL,
  fulltext = NULL,
  other = NULL,
  draw = TRUE
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- m:

  An \`sr_merge\` (computed when \`NULL\`).

- s:

  Output of \[sr_screen()\] after the decisions are applied (computed
  when \`NULL\`).

- fulltext:

  Output of \[sr_fulltext_apply()\]; default read from
  \`fulltext/fulltext_counts.csv\`.

- other:

  Optional list for the other-methods arm: \`identified\`, \`sought\`,
  \`not_retrieved\`, \`assessed\`, \`excluded\` (named counts by reason)
  and \`included\`.

- draw:

  Draw the diagram (needs 'PRISMA2020'; PDF/PNG also need 'rsvg')?

## Value

The counts (data frame, invisible).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
sr_prisma_review(cfg, draw = FALSE)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
#> Review flow: 8 identified -> 7 screened -> 4 sought -> ? included.
```
