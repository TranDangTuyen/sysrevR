# Translate a core boolean query into the syntax of one database

Translate a core boolean query into the syntax of one database

## Usage

``` r
sr_translate(
  query,
  source = c("openalex", "wos", "scopus", "pubmed"),
  cfg,
  role = c("block", "intersection")
)
```

## Arguments

- query:

  Core boolean string as written in sysrev.yml.

- source:

  \`"openalex"\`, \`"wos"\`, \`"scopus"\` or \`"pubmed"\`.

- cfg:

  An \`sr_config\` (for document types and dates).

- role:

  \`"block"\` or \`"intersection"\` (selects the document types).

## Value

For WoS, Scopus and PubMed the query string sent to the API; for
OpenAlex the value of the \`filter\` parameter (before URL encoding).
PubMed: every term is tagged \`\[tiab\]\`, document types become
publication types \`\[pt\]\` and the period a \`\[dp\]\` range.

## Examples

``` r
cfg <- sr_config(system.file("templates", "sysrev_en.yml", package = "sysrevR"))
sr_translate('"loss aversion" AND portfolio', "scopus", cfg)
#> [1] "TITLE-ABS-KEY(\"loss aversion\" AND portfolio) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989"
sr_translate('"loss aversion" AND portfolio', "wos", cfg)
#> [1] "TS=(\"loss aversion\" AND portfolio) AND DT=(\"Article\" OR \"Proceedings Paper\")"
sr_translate('"loss aversion" AND (portfolio OR "stock returns")', "pubmed", cfg)
#> [1] "(\"loss aversion\"[tiab] AND (portfolio[tiab] OR \"stock returns\"[tiab])) AND (\"Journal Article\"[pt] OR \"Congress\"[pt]) AND 1990/01/01:2026/12/23[dp]"
```
