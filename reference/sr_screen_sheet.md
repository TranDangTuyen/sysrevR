# Worksheet for the authors' reading of screening decisions

Writes (or updates) \`review_sheet.csv\` in \`\<output_dir\>/prisma/\`:
one row per record to be read, the decision of the rule, an optional
suggestion, and one decision and one note column per reviewer. Decisions
already typed in an existing worksheet are kept.

## Usage

``` r
sr_screen_sheet(
  s,
  cfg,
  which = c("rule_only", "rule", "all"),
  reviewers = c("R1", "R2"),
  suggestions = NULL,
  file = NULL,
  ids = NULL
)
```

## Arguments

- s:

  Output of \[sr_screen()\].

- cfg:

  The \`sr_config\`.

- which:

  Records to include: \`"rule_only"\` (found only outside OpenAlex and
  decided by the rule alone, plus titles matching both patterns),
  \`"rule"\` (every record decided by the rule) or \`"all"\`.

- reviewers:

  Reviewer codes, one decision column each (e.g. \`c("R1", "R2")\`).

- suggestions:

  Optional data frame with columns \`id\`, \`suggestion\` (1/0) and
  \`reason\`, e.g. a proposal prepared by an assistant; it is shown,
  never applied.

- file:

  Path of the worksheet (default
  \`\<output_dir\>/prisma/review_sheet.csv\`).

- ids:

  Optional record IDs to put in the worksheet instead of \`which\` (e.g.
  the new intersection records of an update, \`u\$new_intersection\$id\`
  from \[sr_update()\]).

## Value

The worksheet as a data frame (invisible); its path is in \`attr(,
"file")\`.

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
s <- sr_screen(sr_merge(cfg), cfg)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
w <- sr_screen_sheet(s, cfg)
#> Worksheet for the authors: /tmp/RtmpLoJnP8/sysrevR_example_1e83326d2cb2/sysrev_output/openalex_wos_scopus/prisma/review_sheet.csv (3 records). Fill decision_R1 ... with 1 (keep) or 0 (exclude).
w[, c("title", "rule_decision", "decision_R1", "decision_R2")]
#>                                                               title
#> 1 Prospect-theoretic reinforcement learning for electricity trading
#> 2 Sentiment-aware reinforcement learning for traffic signal control
#> 3    LOSS-AVERSE AGENTS AND REINFORCEMENT LEARNING IN STOCK MARKETS
#>   rule_decision decision_R1 decision_R2
#> 1             0                        
#> 2             0                        
#> 3             1                        
```
