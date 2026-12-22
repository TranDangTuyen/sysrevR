# Screen the intersection hits by title

Screen the intersection hits by title

## Usage

``` r
sr_screen(m, cfg, write = TRUE)
```

## Arguments

- m:

  An \`sr_merge\` object.

- cfg:

  The \`sr_config\` used for the merge.

- write:

  Write \`screening_sheet.csv\` to \`\<output_dir\>/prisma/\`?

## Value

A list: \`hits\` (one row per record and query, with the decision) and
\`sheet\` (one row per record, with two empty columns for the authors'
check).

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg)
s <- sr_screen(m, cfg)
table(s$sheet$decision, s$sheet$decided_by)
} # }
```
