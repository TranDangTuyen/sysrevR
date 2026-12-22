# Move keys from an old text file into the keyring

Reads a plain-text file in which each key follows a comment line naming
its source, for example


    # Scopus key
    0123abcd...
    # OpenAlex key
    ...
    # WoS key
    ...

(the layout of the key files used before sysrevR), or a one-key file
named after the variable (\`ELSEVIER_API_KEY.txt\`). Lines after the
first non-key line (e.g. R code) are ignored. Keys are stored with
\[sr_set_key()\]; nothing is printed. Delete the text file afterwards.

## Usage

``` r
sr_import_keys(file, store = c("keyring", "renviron"))
```

## Arguments

- file:

  Path to the text file.

- store:

  Passed to \[sr_set_key()\].

## Value

Names of the keys imported (invisible).

## Examples

``` r
if (FALSE) { # \dontrun{
sr_import_keys("ELSEVIER_API_KEY.txt", store = "renviron")
file.remove("ELSEVIER_API_KEY.txt")
} # }
```
