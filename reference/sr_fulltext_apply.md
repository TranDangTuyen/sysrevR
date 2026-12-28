# Apply the full-text assessments

Combines the full-text worksheets: the first reviewer's assessment
stands unless a checking reviewer disagrees; disagreements are listed in
\`fulltext/fulltext_disagreements.csv\`, where \`final\` and
\`final_reason\` settle them (kept on rewrite). Writes
\`fulltext_counts.csv\` (records sought, not retrieved, assessed,
excluded by reason, included, still pending), \`fulltext_excluded.csv\`
(PRISMA 2020 item 16b) and \`included_studies.csv\`.

## Usage

``` r
sr_fulltext_apply(
  cfg,
  reviewers = c("R1", "R2")
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- reviewers:

  Reviewer codes used in \[sr_fulltext_sheet()\].

## Value

An object of class \`sr_fulltext\` (invisible): \`counts\`,
\`included\`, \`excluded\`, \`disagreements\`, \`pending\`,
\`agreement\`.

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
p <- sr_fulltext_sheet(cfg, lookup = FALSE, format = "csv")
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
#> Full-text worksheets: 4 records for R1, check sample of 1 for R2.
w <- read.csv(p[["R1"]]); w$retrieved <- 1; w$decision <- 1
write.csv(w, p[["R1"]], row.names = FALSE)
sr_fulltext_apply(cfg)
#> Full text: 4 sought, 0 not retrieved, 4 assessed, 0 excluded, 4 included, 0 pending.
```
