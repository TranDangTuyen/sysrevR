# Coverage of the field by the manuscript's references

Compares the references of a manuscript (from \[sr_audit()\]) with the
merged corpus: citations by section (C1), and whether the most cited
works of the corpus (C2a), the works the corpus itself cites most (C2b),
the leading works of each block (C2c) and the included intersection
records (C2d) are cited.

## Usage

``` r
sr_coverage(
  cfg,
  audit = NULL,
  m = NULL,
  screening = NULL,
  top_n = 30L,
  top_block = 10L,
  top_x = 20L,
  section = NULL,
  check_doi = TRUE,
  write = TRUE
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- audit:

  An \`sr_audit\` object (default: the first document of
  \`manuscripts:\`, audited without network look-ups when \`check_doi =
  FALSE\`).

- m:

  An \`sr_merge\` (computed from the cache when \`NULL\`).

- screening:

  Output of \[sr_screen()\] (computed when \`NULL\` and there are
  intersection searches).

- top_n:

  Works listed in C2a and C2b.

- top_block:

  Works per block in C2c.

- top_x:

  Included records per intersection search in C2d.

- section:

  Section analysed paragraph by paragraph: its LaTeX label (e.g.
  \`"sec:lit"\`) or, for a Word manuscript, words of its heading (e.g.
  \`"Literature"\`); default from \`manuscripts: \<name\>: section:\`.

- check_doi:

  Passed to \[sr_audit()\] when \`audit\` is \`NULL\`.

- write:

  Write the tables and \`COVERAGE.md\` to
  \`\<output_dir\>/coverage/\<document\>/\`?

## Value

A list of class \`sr_coverage\` with \`by_section\`, \`by_paragraph\`,
\`global\`, \`local\`, \`blocks\`, \`intersections\` and \`summary\`.

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
cv <- sr_coverage(cfg, check_doi = FALSE)
#> Citation audit: example_paper
#> Citation audit: example_word
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
cv
#> Coverage of the field by example_paper (10 cited works)
#>   most cited works of the corpus cited: 7/12; locally most cited: 5/5; per block: 8/13; intersections: 1/4
cv$global[, c("title", "cited_by", "in_manuscript")]
#>                                                                 title cited_by
#> 4                Investor sentiment and stock returns: a simple index      900
#> 7                Deep reinforcement learning for portfolio management      500
#> 1         Prospect theory and portfolio choice: an illustrative model      420
#> 2                              Loss aversion in portfolio rebalancing      150
#> 5   Retail sentiment, attention and stock returns in emerging markets      120
#> 8        Transaction costs in reinforcement learning portfolio agents       80
#> 3    Probability weighting and the cross-section of portfolio returns       60
#> 11      A Scopus-only study of prospect theory in portfolio insurance       33
#> 6              Sentiment indices and expected stock returns revisited       30
#> 9  Reinforcement learning portfolios with investor sentiment features       25
#> 12                 HERDING AND SENTIMENT ON A FRONTIER STOCK EXCHANGE       12
#> 10     Risk-sensitive reinforcement learning for portfolio allocation        5
#>    in_manuscript
#> 4           TRUE
#> 7           TRUE
#> 1           TRUE
#> 2           TRUE
#> 5           TRUE
#> 8           TRUE
#> 3          FALSE
#> 11         FALSE
#> 6          FALSE
#> 9           TRUE
#> 12         FALSE
#> 10         FALSE
```
