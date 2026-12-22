# Bibliometric description of the merged corpus

Needs the 'bibliometrix' package. Keyword network and thematic map are
descriptive and skipped (with a message) when bibliometrix cannot build
them.

## Usage

``` r
sr_biblio(m, cfg, screening = NULL, maps = TRUE, write = TRUE)
```

## Arguments

- m:

  An \`sr_merge\` object.

- cfg:

  The \`sr_config\`.

- screening:

  Output of \[sr_screen()\] (for the intersection summary); computed
  when \`NULL\`.

- maps:

  Build the keyword network and thematic map?

- write:

  Write the files to \`\<output_dir\>/biblio/\`?

## Value

An object of class \`sr_biblio\` with \`M\` (bibliometrix data frame),
\`records\`, \`profiles\`, \`flows\`, \`jaccard\`, \`xsum\`,
\`mentions\` and \`numbers\` (named values used by \[sr_latex()\]).

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml"); m <- sr_merge(cfg)
b <- sr_biblio(m, cfg)
b$profiles
} # }
```
