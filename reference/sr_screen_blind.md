# Blinded title and abstract worksheets, one per reviewer

Writes \`\<output_dir\>/prisma/blind/\<name\>\_\<reviewer\>.xlsx\` (or
\`.csv\`): every record to screen, in the same random order for all
reviewers, with its title, abstract (from OpenAlex, looked up by
OpenAlex ID or DOI) and links to the DOI and to an open-access copy. The
worksheets do not show the decision of the title rule, suggestions, or
the other reviewers' decisions. The first \`calibration\` rows (see the
\`review:\` section of \`sysrev.yml\`, default 50) are marked for a
joint calibration exercise. Each reviewer fills \`decision\` (1 keep, 0
exclude), optionally \`reason\` (codes of \`review\$reasons\`) and
\`note\`. Values already typed are kept when the worksheets are written
again; new records are added at the end.

## Usage

``` r
sr_screen_blind(
  x,
  cfg,
  m = NULL,
  reviewers = c("R1", "R2"),
  name = "screen",
  ids = NULL,
  abstracts = TRUE,
  lookup = TRUE,
  format = c("xlsx", "csv")
)
```

## Arguments

- x:

  Output of \[sr_screen()\] (intersection records) or a data frame of
  records with columns \`id\` and \`title\` (and optionally \`year\`,
  \`type\`, \`source\`, \`doi\`), e.g. the candidates of
  \[sr_snowball()\].

- cfg:

  The \`sr_config\`.

- m:

  An \`sr_merge\` (for the OpenAlex works of the corpus; computed when
  needed).

- reviewers:

  Reviewer codes, one worksheet each.

- name:

  Stem of the worksheets (\`"screen"\` for the intersection records,
  e.g. \`"snowball"\` otherwise).

- ids:

  Optional record IDs to restrict the worksheets to.

- abstracts:

  Add abstracts and open-access links from OpenAlex?

- lookup:

  Look up in OpenAlex the records not yet in the local caches?

- format:

  \`"xlsx"\` (needs 'openxlsx'; drop-down lists) or \`"csv"\`.

## Value

The paths of the worksheets (invisible).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
s <- sr_screen(sr_merge(cfg), cfg)
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
p <- sr_screen_blind(s, cfg, abstracts = FALSE, format = "csv")
#> Blinded worksheets (screen): 7 records, 0 with an abstract, first 7 for calibration; screen_R1.csv, screen_R2.csv.
names(read.csv(p[["R1"]]))
#>  [1] "seq"         "id"          "calibration" "year"        "type"       
#>  [6] "source"      "title"       "abstract"    "doi_url"     "oa_url"     
#> [11] "decision"    "reason"      "note"       
```
