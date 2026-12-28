# Full-text eligibility worksheets

Writes \`\<output_dir\>/fulltext/fulltext\_\<reviewer\>.xlsx\`: the
first reviewer assesses every record kept at title/abstract screening;
the other reviewers assess an independent check sample (share
\`review\$check_share\` of \`sysrev.yml\`, default 20%, drawn once and
kept). Columns to fill: \`retrieved\` (1 full text obtained, 0 not
retrieved), \`decision\` (1 include, 0 exclude), \`reason\` (code of
\`review\$reasons\`) and \`note\`.

## Usage

``` r
sr_fulltext_sheet(
  cfg,
  s = NULL,
  m = NULL,
  extra = NULL,
  reviewers = c("R1", "R2"),
  lookup = TRUE,
  format = c("xlsx", "csv")
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- s:

  Output of \[sr_screen()\] after the screening decisions are applied
  (computed when \`NULL\`).

- m:

  An \`sr_merge\` (computed when needed).

- extra:

  Optional data frame of further records to assess (columns \`id\`,
  \`title\`, ...), e.g. the snowballing records kept at screening; they
  are marked \`origin = "other"\`.

- reviewers:

  Reviewer codes; the first assesses every record.

- lookup:

  Look up open-access links in OpenAlex?

- format:

  \`"xlsx"\` or \`"csv"\`.

## Value

The paths of the worksheets (invisible).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
p <- sr_fulltext_sheet(cfg, lookup = FALSE, format = "csv")
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
#> Full-text worksheets: 4 records for R1, check sample of 1 for R2.
read.csv(p[["R1"]])[, c("id", "retrieved", "decision", "reason")]
#>                                                                  id retrieved
#> 1 ti:loss averse agents and reinforcement learning in stock markets        NA
#> 2                                      https://openalex.org/W900304        NA
#> 3                                      https://openalex.org/W900303        NA
#> 4                                      https://openalex.org/W900502        NA
#>   decision reason
#> 1       NA     NA
#> 2       NA     NA
#> 3       NA     NA
#> 4       NA     NA
```
