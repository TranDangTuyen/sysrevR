# One round of citation searching (snowballing) in OpenAlex

For the included studies, collects the works they cite (backward) and
the works citing them (forward), keeps those published inside the review
window that were not already screened, and writes
\`review/snowball_candidates.csv\`. Screen the candidates with
\`sr_screen_blind(candidates, cfg, name = "snowball")\` and
\[sr_screen_collect()\]; report them in the "other methods" arm of
\[sr_prisma_review()\].

## Usage

``` r
sr_snowball(
  cfg,
  studies = NULL,
  direction = c("backward", "forward"),
  s = NULL,
  m = NULL
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- studies:

  Data frame of studies (column \`id\`, OpenAlex URL or W number, or
  \`doi\`); default the included studies of \[sr_fulltext_apply()\].

- direction:

  \`"backward"\`, \`"forward"\` or both.

- s:

  Output of \[sr_screen()\] (records already screened; computed when
  \`NULL\`).

- m:

  An \`sr_merge\` (computed when needed).

## Value

The candidates (data frame, invisible) with attribute \`counts\`.

## Examples

``` r
if (FALSE) { # \dontrun{
cand <- sr_snowball(cfg)
sr_screen_blind(cand, cfg, name = "snowball")
} # }
```
