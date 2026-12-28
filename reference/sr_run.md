# Run the whole pipeline from a sysrev.yml file

search -\> (when every query of every source is downloaded) merge -\>
screen -\> bibliometric description (if 'bibliometrix' is installed) -\>
PRISMA -\> figures (if 'ggplot2' is installed) -\> LaTeX -\> citation
audit and coverage of the manuscripts listed in \`manuscripts:\` -\>
PRISMA 2020 checklist -\> short report. If a source is still downloading
(quota), the progress table is printed and the run stops cleanly; run it
again later, or pass \`sources =\` to preview the sources already
complete.

## Usage

``` r
sr_run(
  path = "sysrev.yml",
  sources = NULL,
  search = TRUE,
  refresh = FALSE,
  draw = TRUE,
  steps = c("biblio", "figures", "latex", "audit", "coverage", "cocitation", "checklist"),
  check_doi = search
)
```

## Arguments

- path:

  Path to sysrev.yml.

- sources:

  Optional override of the sources (e.g. \`c("openalex", "scopus")\`).

- search:

  Download (or continue downloading) first? \`FALSE\` uses the cache
  only.

- refresh:

  Passed to \[sr_search()\].

- draw:

  Draw the PRISMA diagram?

- steps:

  Optional steps after the merge: any of \`"biblio"\`, \`"figures"\`,
  \`"latex"\`, \`"audit"\`, \`"coverage"\` (both need a \`manuscripts:\`
  section), \`"cocitation"\`, \`"checklist"\` and \`"report"\` (the
  standard bibliometrix report of \[sr_biblio_report()\] for the corpus
  and the kept records; not run by default because it is slow on large
  corpora).

- check_doi:

  Look up the manuscripts' DOIs in OpenAlex during the audit?

## Value

A list with \`cfg\`, \`progress\`, \`merge\`, \`screening\`, \`biblio\`,
\`prisma\`, \`figures\`, \`latex\`, \`audit\`, \`coverage\`,
\`cocitation\`, \`checklist\` and \`report\` (invisible).

## Examples

``` r
if (FALSE) { # \dontrun{
sr_init("my_review")                       # template
sr_set_key("scopus"); sr_set_key("wos")    # once per computer
sr_run("my_review/sysrev.yml")
} # }
```
