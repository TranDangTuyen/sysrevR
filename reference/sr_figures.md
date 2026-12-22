# Draw the figures F01-F11

Needs 'ggplot2'; F09 also needs 'bibliometrix'.

## Usage

``` r
sr_figures(cfg, m, b, screening = NULL, which = sprintf("F%02d", 1:11))
```

## Arguments

- cfg:

  The \`sr_config\`.

- m:

  An \`sr_merge\` object.

- b:

  An \`sr_biblio\` object (from \[sr_biblio()\]).

- screening:

  Output of \[sr_screen()\] (optional; needed for F03 and F10).

- which:

  Figures to draw, e.g. \`c("F01", "F05")\`; default all.

## Value

Paths of the PNG files written (invisible); notes in
\`figures/F_notes.md\`.

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg); b <- sr_biblio(m, cfg)
sr_figures(cfg, m, b, which = c("F01", "F05"))
} # }
```
