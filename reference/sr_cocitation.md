# Co-citation clusters of the field

Builds the co-citation network of the works the corpus cites most
(OpenAlex reference lists), divides it into clusters and, with a
citation audit, reports which clusters the manuscript covers.

## Usage

``` r
sr_cocitation(
  cfg,
  m = NULL,
  audit = NULL,
  n = 60L,
  min_cocit = 2L,
  lookup = TRUE,
  plot = TRUE,
  write = TRUE
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- m:

  An \`sr_merge\` (computed from the cache when \`NULL\`).

- audit:

  Optional \`sr_audit\` of the manuscript (marks the works it cites).

- n:

  Number of most cited works in the network.

- min_cocit:

  Minimum number of co-citations for an edge.

- lookup:

  Look up in OpenAlex the titles of cited works outside the corpus
  (network; cached)?

- plot:

  Draw the network (needs 'igraph')?

- write:

  Write the tables, \`COCITATION.md\` and the figure to
  \`\<output_dir\>/cocitation/\`?

## Value

A list of class \`sr_cocitation\`: \`nodes\` (work, title, year, local
citations, strength, cluster, in_manuscript), \`edges\`, \`clusters\`
(summary) and \`method\`.

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
cc <- sr_cocitation(cfg, min_cocit = 1, lookup = FALSE, plot = FALSE, write = FALSE)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
cc$clusters
#>   cluster works local_citations median_year cited_in_manuscript
#> 1       1     3               8        2012                  NA
#> 2       2     2               6        2011                  NA
#>                                                                                                       central_works
#> 1 Prospect theory and portfolio (2005) | Deep reinforcement learning for (2017) | Loss aversion in portfolio (2012)
#> 2                                      Investor sentiment and stock (2006) | Retail sentiment, attention and (2016)
```
