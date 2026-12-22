# Get an API key (internal use by the search functions)

Returns the key as a string, or \`""\` when it is not set. The value is
never printed.

## Usage

``` r
sr_get_key(name, start = getwd())
```

## Arguments

- name:

  One of \`"openalex"\`, \`"openalex_mailto"\`, \`"wos"\`, \`"scopus"\`,
  \`"scopus_insttoken"\`, \`"pubmed"\` (or the environment-variable
  name, e.g. \`"ELSEVIER_API_KEY"\`).

- start:

  Folder from which a \`.env\` file is searched upwards.

## Value

A character string (invisible).

## Examples

``` r
if (FALSE) { # \dontrun{
nchar(sr_get_key("scopus")) > 0   # TRUE when a Scopus key is available; the key itself is not shown
} # }
```
