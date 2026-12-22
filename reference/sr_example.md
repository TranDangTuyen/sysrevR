# A small offline example project

Copies an example project to \`dir\`: a \`sysrev.yml\` with three block
searches and two intersection searches in OpenAlex, Web of Science and
Scopus, a short LaTeX manuscript with its \`.bib\`, and a cache of
downloaded records, so that every step after \[sr_search()\] runs
without network or keys. All records are invented for the illustration
(DOIs use the reserved test prefix 10.5555).

## Usage

``` r
sr_example(dir = tempfile("sysrevR_example_"), overwrite = FALSE)
```

## Arguments

- dir:

  Folder of the project (default: a new temporary folder).

- overwrite:

  Allow a non-empty \`dir\`?

## Value

Path to the example \`sysrev.yml\` (invisible).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
m <- sr_merge(cfg)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
m
#> sysrevR merge (OpenAlex + Web of Science Core Collection + Scopus)
#>   block hits 20 -> duplicates 7 (within 1, across 6) -> unique 13 -> not retrieved 1 -> corpus 12
#>   intersection hits 8 -> unique 7
```
