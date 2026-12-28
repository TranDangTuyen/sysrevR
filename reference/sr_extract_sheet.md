# Data-extraction and appraisal worksheets

One row per included study (\`fulltext/included_studies.csv\` by
default) and one column per field of \`review\$extraction\` and item of
\`review\$appraisal\` in \`sysrev.yml\` (appraisal answers: yes, no,
unclear). The first reviewer extracts every study; the other reviewers
check a sample (share \`review\$check_share\`). A codebook
(\`extraction/codebook.csv\`) lists the fields.

## Usage

``` r
sr_extract_sheet(
  cfg,
  studies = NULL,
  reviewers = c("R1", "R2"),
  format = c("xlsx", "csv")
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- studies:

  Data frame of studies (columns \`id\`, \`title\`, ...); default the
  included studies.

- reviewers:

  Reviewer codes.

- format:

  \`"xlsx"\` or \`"csv"\`.

## Value

The paths of the worksheets (invisible).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
cfg$review$extraction <- list(method = list(label = "Model family", options = c("RL", "other")))
cfg$review$appraisal <- c(Q1 = "Out-of-sample test separated in time?")
st <- data.frame(id = c("W1", "W2"), title = c("A", "B"))
p <- sr_extract_sheet(cfg, studies = st, format = "csv")
#> Extraction worksheets: 2 studies, 2 fields; check sample of 1.
names(read.csv(p[["R1"]]))
#> [1] "id"      "year"    "title"   "doi_url" "method"  "Q1"      "note"   
```
