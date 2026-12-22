# Store an API key in the system keyring (or in ~/.Renviron)

Asks for the key with a masked prompt and stores it under the service
name \`"sysrevR"\` in the system keyring. Without the 'keyring' package,
or with \`store = "renviron"\`, the key is appended to \`~/.Renviron\`
(restart R afterwards). The key is never echoed.

## Usage

``` r
sr_set_key(name, value = NULL, store = c("keyring", "renviron"))
```

## Arguments

- name:

  Which key: \`"openalex"\`, \`"openalex_mailto"\`, \`"wos"\`,
  \`"scopus"\`, \`"scopus_insttoken"\`, \`"pubmed"\`.

- value:

  The key. Leave \`NULL\` to be asked interactively (recommended: the
  key then does not end up in your R history).

- store:

  \`"keyring"\` (default when available) or \`"renviron"\`.

## Value

\`TRUE\` (invisible) when stored.

## Details

Nothing is written unless the user calls this function. With \`store =
"renviron"\` the user's \`~/.Renviron\` is modified (one \`NAME=value\`
line per key, file permissions 600); remove the line to undo. With the
keyring, delete the entry with \`keyring::key_delete("sysrevR",
"\<NAME\>")\`.

## Examples

``` r
if (FALSE) { # \dontrun{
sr_set_key("scopus")                       # system keyring, masked prompt
sr_set_key("wos", store = "renviron")      # appends WOS_API_KEY=... to ~/.Renviron
} # }
```
