# Run the searches in every source

Sources run independently: a quota or entitlement error in one source
stops that source only. Progress is saved after every page; run again to
continue.

## Usage

``` r
sr_search(cfg, sources = cfg$sources, refresh = FALSE, check_keys = TRUE)
```

## Arguments

- cfg:

  An \`sr_config\` (see \[sr_config()\]).

- sources:

  Sources to search (default \`cfg\$sources\`).

- refresh:

  \`TRUE\` to download again from scratch (all sources), or a vector of
  sources.

- check_keys:

  Run \[sr_check_keys()\] first and skip sources whose key does not work
  today.

## Value

The progress table (invisible); see \[sr_progress()\].

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml")
sr_search(cfg)               # resumes where the previous run stopped
sr_search(cfg, sources = "scopus", refresh = "scopus")
} # }
```
