# Counts and diagram of the PRISMA 2020 flow

Counts and diagram of the PRISMA 2020 flow

## Usage

``` r
sr_prisma(m, cfg, screening = NULL, analysed = NULL, draw = TRUE)
```

## Arguments

- m:

  An \`sr_merge\` object.

- cfg:

  The \`sr_config\` used for the merge.

- screening:

  Output of \[sr_screen()\] (computed if \`NULL\` and there are
  intersection searches).

- analysed:

  Number of corpus records finally analysed, when later steps drop some
  (for example records lost in a bibliometrix conversion). Default:
  every record with OpenAlex metadata.

- draw:

  Draw the diagram (needs the 'PRISMA2020' package; PDF/PNG also need
  'rsvg')?

## Value

A data frame of every count with its definition (invisible); files in
\`\<output_dir\>/prisma/\`.

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg)
counts <- sr_prisma(m, cfg)
} # }
```
