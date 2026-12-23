# Worksheet of mapped works the manuscript could still cite

Lists the included intersection records (every record of a search, or
the most cited ones) and, optionally, the most cited works of each
block, one row per work. Works the manuscript already cites are marked
(\`in_manuscript\`, same matching as \[sr_coverage()\]: DOI, OpenAlex ID
or a nearly identical title). Optional suggestions (for example a
proposal prepared by an assistant) are shown in their own columns and
never applied. The authors fill \`decision\` with \`cite\` or \`skip\`;
decisions and notes already typed in an existing worksheet are kept when
it is written again. Apply the decisions with \[sr_cite_apply()\].

## Usage

``` r
sr_cite_sheet(
  cfg,
  audit = NULL,
  m = NULL,
  screening = NULL,
  top_x = 20,
  top_block = 0L,
  suggestions = NULL,
  file = NULL,
  format = c("xlsx", "csv"),
  check_doi = TRUE
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- audit:

  An \`sr_audit\` object (default: the first document of
  \`manuscripts:\`).

- m:

  An \`sr_merge\` (computed from the cache when \`NULL\`).

- screening:

  Output of \[sr_screen()\] (computed when \`NULL\`).

- top_x:

  Included records per intersection search: one number (\`Inf\` = all)
  or a named vector, e.g. \`c(X_cpt_rl = Inf, default = 20)\`.

- top_block:

  Most cited corpus works per block to add (0 = none).

- suggestions:

  Optional data frame with \`id\` (OpenAlex ID, \`doi:...\` key or DOI),
  \`suggestion\` and optionally \`reason\`.

- file:

  Output file (default
  \`\<output_dir\>/coverage/\<document\>/cite_sheet.xlsx\`).

- format:

  \`"xlsx"\` (needs the package 'openxlsx'; a drop-down list in the
  decision column) or \`"csv"\`.

- check_doi:

  Passed to \[sr_audit()\] when \`audit\` is \`NULL\`.

## Value

The worksheet as a data frame (invisible); its path is in \`attr(,
"file")\`.

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
w <- sr_cite_sheet(cfg, top_x = Inf, format = "csv", check_doi = FALSE)
#> Citation audit: example_paper
#> Citation audit: example_word
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
#> Citation worksheet: /tmp/RtmpeWLOX2/sysrevR_example_1d621a312422/sysrev_output/openalex_wos_scopus/coverage/example_paper/cite_sheet.csv (4 works, 1 already cited). Fill `decision` with cite or skip, then run sr_cite_apply().
w[, c("origin", "title", "in_manuscript", "decision")]
#>      origin                                                              title
#> 1 X_sent_rl   News sentiment and deep reinforcement learning for stock trading
#> 2  X_cpt_rl     Risk-sensitive reinforcement learning for portfolio allocation
#> 3  X_cpt_rl     LOSS-AVERSE AGENTS AND REINFORCEMENT LEARNING IN STOCK MARKETS
#> 4 X_sent_rl Reinforcement learning portfolios with investor sentiment features
#>   in_manuscript decision
#> 1         FALSE         
#> 2         FALSE         
#> 3         FALSE         
#> 4          TRUE         
```
