# Write a short Markdown report of the run

Write a short Markdown report of the run

## Usage

``` r
sr_report(cfg, m, counts)
```

## Arguments

- cfg:

  An \`sr_config\`.

- m:

  An \`sr_merge\`.

- counts:

  Output of \[sr_prisma()\].

## Value

Path to \`REPORT.md\` (invisible).

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg)
sr_report(cfg, m, sr_prisma(m, cfg, draw = FALSE))
} # }
```
