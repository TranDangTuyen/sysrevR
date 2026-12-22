# Check the API keys with one request per source

Check the API keys with one request per source

## Usage

``` r
sr_check_keys(cfg, print = TRUE)
```

## Arguments

- cfg:

  An \`sr_config\`, or a character vector of sources.

- print:

  Print a line per source?

## Value

A data frame: source, status (HTTP code; -1 = no key; NA = no
connection), conclusion, usable.

## Examples

``` r
if (FALSE) { # \dontrun{
sr_check_keys(c("openalex", "scopus"))   # one request per source; needs keys and network
} # }
```
