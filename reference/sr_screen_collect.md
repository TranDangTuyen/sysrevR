# Gather the blinded worksheets

Reads the worksheets of \[sr_screen_blind()\], writes
\`\<name\>\_collected.csv\` (one row per record, the reviewers'
decisions side by side, \`final\` and \`final_note\` for the
disagreements, kept on rewrite) and reports Cohen's kappa overall and on
the calibration rows. With \`name = "screen"\`, the decisions are also
written to \`review_sheet.csv\` (columns \`decision\_\<reviewer\>\`,
\`note\_\<reviewer\>\`, \`final\`), so that \[sr_screen_apply()\] turns
them into the overrides file as before.

## Usage

``` r
sr_screen_collect(
  cfg,
  s = NULL,
  reviewers = c("R1", "R2"),
  name = "screen"
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- s:

  Output of \[sr_screen()\] (used with \`name = "screen"\`; computed
  when \`NULL\`).

- reviewers:

  Reviewer codes.

- name:

  Stem of the worksheets.

## Value

A list (invisible): \`collected\` (data frame), \`agreement\` and
\`calibration\` (\`sr_agreement\` objects when two reviewers), \`file\`.

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
s <- sr_screen(sr_merge(cfg), cfg)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
p <- sr_screen_blind(s, cfg, abstracts = FALSE, format = "csv")
#> Blinded worksheets (screen): 7 records, 0 with an abstract, first 7 for calibration; screen_R1.csv, screen_R2.csv.
for (r in names(p)) {
  w <- read.csv(p[[r]]); w$decision <- 1
  write.csv(w, p[[r]], row.names = FALSE)
}
sr_screen_collect(cfg, s)$agreement
#> Worksheet for the authors: /tmp/RtmpxXbiZv/sysrevR_example_1cb67d6c27a9/sysrev_output/openalex_wos_scopus/prisma/review_sheet.csv (7 records). Fill decision_R1 ... with 1 (keep) or 0 (exclude).
#> Decisions copied to /tmp/RtmpxXbiZv/sysrevR_example_1cb67d6c27a9/sysrev_output/openalex_wos_scopus/prisma/review_sheet.csv; apply them with sr_screen_apply(cfg).
#> Collected screen: 7 records; decided R1 7, R2 7.
#> Agreement R1 vs R2: 7 records decided by both, 7 agree (100.0%), Cohen's kappa = NA
```
