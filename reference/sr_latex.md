# Write LaTeX macros and tables

Write LaTeX macros and tables

## Usage

``` r
sr_latex(cfg, m, counts, b = NULL)
```

## Arguments

- cfg:

  The \`sr_config\` (macro prefix in \`latex: prefix:\`; optional
  \`latex: copy_to:\` folder).

- m:

  An \`sr_merge\` object.

- counts:

  Output of \[sr_prisma()\].

- b:

  Optional \`sr_biblio\` object for the bibliometric numbers and Table
  1-style positioning table.

## Value

Paths of the files written (invisible), in \`\<output_dir\>/latex/\`.

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg)
sr_latex(cfg, m, sr_prisma(m, cfg, draw = FALSE))
} # }
```
