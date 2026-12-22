# Normalised record table from the downloaded data

Normalised record table from the downloaded data

## Usage

``` r
sr_records(cfg, sources = cfg$sources, allow_incomplete = FALSE)
```

## Arguments

- cfg:

  An \`sr_config\`.

- sources:

  Sources to include (default \`cfg\$sources\`).

- allow_incomplete:

  If \`FALSE\` (default), stop when a query is not completely
  downloaded.

## Value

A list: \`long\` (one row per source, record and query), \`hits\`
(records retrieved per query), \`states\` (dates and strings sent),
\`works\` (full OpenAlex records of the block searches, by W).

## Examples

``` r
if (FALSE) { # \dontrun{
R <- sr_records(sr_config("sysrev.yml"))
table(R$long$db, R$long$role)
} # }
```
