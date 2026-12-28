# Collect the extraction

Writes \`extraction/extraction.csv\` (the first reviewer's table) and
\`extraction/discrepancies.csv\` (every field where a checking reviewer
differs), and returns the share of agreeing fields.

## Usage

``` r
sr_extract_collect(
  cfg,
  reviewers = c("R1", "R2")
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- reviewers:

  Reviewer codes used in \[sr_extract_sheet()\].

## Value

A list (invisible): \`data\`, \`discrepancies\`, \`agreement\` (share of
agreeing filled fields).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
cfg$review$appraisal <- c(Q1 = "Out-of-sample test?")
p <- sr_extract_sheet(cfg, studies = data.frame(id = "W1", title = "A"), format = "csv")
#> Extraction worksheets: 1 studies, 1 fields; check sample of 1.
sr_extract_collect(cfg)$agreement
#> Extraction: 1 studies; check sample 0 fields compared, NA agree.
#> [1] NA
```
