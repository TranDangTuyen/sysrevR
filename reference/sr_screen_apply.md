# Apply the authors' screening decisions

Reads the worksheet and writes the agreed decisions to the overrides
file of \`sysrev.yml\` (one row per record and intersection search). A
record is applied when \`final\` is filled, when every reviewer who
filled the record agrees, or (with \`require_all = FALSE\`) when only
one reviewer filled it. Disagreements without \`final\` are listed and
not applied. The previous overrides file is copied to
\`\*.bak-\<time\>\` first. Run \[sr_run()\] with \`search = FALSE\`
afterwards to update the counts.

## Usage

``` r
sr_screen_apply(
  cfg,
  file = NULL,
  reviewers = c("R1", "R2"),
  require_all = TRUE,
  dry_run = FALSE
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- file:

  The worksheet (default \`\<output_dir\>/prisma/review_sheet.csv\`).

- reviewers:

  Reviewer codes used in the worksheet.

- require_all:

  Require a decision from every reviewer (or \`final\`) before applying?

- dry_run:

  Report what would be written without changing the overrides file?

## Value

A list (invisible): \`applied\` (rows written), \`unresolved\`
(disagreements), \`pending\` (no decision yet), \`agreement\` (if two
reviewers) and \`overrides\` (path).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
s <- sr_screen(sr_merge(cfg), cfg)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
w <- sr_screen_sheet(s, cfg)
#> Worksheet for the authors: /tmp/RtmpRQk8QQ/sysrevR_example_1e5d68195996/sysrev_output/openalex_wos_scopus/prisma/review_sheet.csv (3 records). Fill decision_R1 ... with 1 (keep) or 0 (exclude).
w$decision_R1 <- w$decision_R2 <- "1"
write.csv(w, attr(w, "file"), row.names = FALSE)
r <- sr_screen_apply(cfg, dry_run = TRUE)
#> Authors' decisions: 3 records applied (3 rows), 0 disagreements to resolve, 0 without a decision.
nrow(r$applied)
#> [1] 3
```
