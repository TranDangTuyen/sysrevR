# Merge the sources: de-duplicate and link every record to OpenAlex

Merge the sources: de-duplicate and link every record to OpenAlex

## Usage

``` r
sr_merge(cfg, records = NULL, write = TRUE)
```

## Arguments

- cfg:

  An \`sr_config\`.

- records:

  Output of \[sr_records()\] (computed if \`NULL\`).

- write:

  Write the result files to \`\<output_dir\>/merge/\`?

## Value

An object of class \`sr_merge\`: \`flow\` (every count of the PRISMA
flow, with definitions), \`corpus\` (merged records linked to OpenAlex),
\`records\` (all merged records), \`not_retrieved\`, \`coverage\`
(records by combination of sources), \`intersections\` (merged
intersection hits, one row per record and query), \`works\` (OpenAlex
works of the corpus) and \`meta\`.

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml")
m <- sr_merge(cfg)
m$flow
} # }
```
