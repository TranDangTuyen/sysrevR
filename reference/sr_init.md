# Create a new sysrevR project

Writes a commented \`sysrev.yml\` template, an empty
\`screening_overrides.csv\` and a \`.gitignore\` that keeps caches and
keys out of version control.

## Usage

``` r
sr_init(path = ".", language = c("vi", "en"), overwrite = FALSE)
```

## Arguments

- path:

  Project folder (created if needed).

- language:

  \`"vi"\` or \`"en"\`: language of the template comments and of
  messages.

- overwrite:

  Overwrite an existing \`sysrev.yml\`?

## Value

Path to the configuration file (invisible).

## Examples

``` r
d <- file.path(tempdir(), "sysrev_demo")
f <- sr_init(d, language = "en", overwrite = TRUE)
#> Created /tmp/RtmpOeUVqu/sysrev_demo/sysrev.yml. Next: edit it, then sr_set_key("scopus") / sr_set_key("wos") / sr_set_key("openalex"), then sr_run("/tmp/RtmpOeUVqu/sysrev_demo/sysrev.yml").
readLines(f, n = 3)
#> [1] "# ====================================================================================="
#> [2] "# sysrev.yml — configuration of a multi-database literature search (R package sysrevR)" 
#> [3] "# -------------------------------------------------------------------------------------"
```
