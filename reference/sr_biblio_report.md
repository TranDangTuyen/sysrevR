# Standard bibliometrix report (figures 1a-6c) for the corpus and the kept records

Runs the six sections of the bibliometrix report (Aria and Cuccurullo
2022): descriptive analysis, co-citation of references and sources,
historiograph, keyword co-occurrences and conceptual structure (MCA),
thematic map, and collaboration of authors, institutions and countries.
Uses the data frame of \[sr_biblio()\]; the most cited references are
labelled "AUTHOR I, YEAR, SOURCE". Corpora with fewer than \`small\`
documents use the lower thresholds of the bibliometrix example for small
collections (\`edges.min\` 2, \`minDegree\` 3, \`minfreq\` 2), recorded
in each \`log.txt\`. Every step that fails is skipped with a message.
Needs 'bibliometrix' and 'ggplot2'.

## Usage

``` r
sr_biblio_report(
  cfg,
  b = NULL,
  screening = NULL,
  corpus = c("all", "kept"),
  n_refs = 2000L,
  lookup = TRUE,
  small = 100L
)
```

## Arguments

- cfg:

  An \`sr_config\`.

- b:

  An \`sr_biblio\` object; \`NULL\` reads
  \`\<output_dir\>/biblio/bibliometrix_M.rds\`.

- screening:

  Output of \[sr_screen()\] (needed for \`corpus = "kept"\`); \`NULL\`
  screens again when the configuration has intersections.

- corpus:

  Any of \`"all"\` (every document), \`"kept"\` (intersection records
  kept by the screening) and \`"blocks"\` (one report per block).

- n_refs:

  Number of most cited references to label (and to use in the
  co-citation networks).

- lookup:

  Look up cited works outside the corpus in OpenAlex for their labels?

- small:

  Corpora below this size use the small-collection thresholds.

## Value

An object of class \`sr_biblio_report\`: \`dir\` and a table \`corpora\`
(name, documents, files), invisible.

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml")
sr_biblio_report(cfg, corpus = "kept")            # quick: the kept records only
sr_biblio_report(cfg, corpus = c("all", "blocks"))
} # }
```
