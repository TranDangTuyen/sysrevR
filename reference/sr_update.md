# Update the searches (living review)

Runs the same search design again. The first call archives the current
downloads in \`\<cache_dir\>/rounds/\<date\>/\`, records the current
merge as the baseline and starts the new downloads; when a quota stops a
source, call it again later to continue. When every query is downloaded
again, the new merge is compared with the baseline: new records, records
no longer returned, and new intersection records (to be screened); the
update is logged in \`\<output_dir\>/updates/updates_log.csv\`, which
\[sr_checklist()\] reports under PRISMA item 24c.

## Usage

``` r
sr_update(cfg, to_date = NULL, search = TRUE, draw = TRUE)
```

## Arguments

- cfg:

  The \`sr_config\`.

- to_date:

  End of the publication window of the new round (\`"today"\` or
  \`YYYY-MM-DD\`). Needed when \`to_date\` is fixed in sysrev.yml; by
  default the date of the new searches.

- search:

  Run (or continue) the downloads? \`FALSE\` only finishes an update
  whose downloads are complete.

- draw:

  Draw the updated PRISMA diagram?

## Value

An object of class \`sr_update\` (invisible), or the download progress
while the update is pending.

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- sr_config("sysrev.yml")
u <- sr_update(cfg)          # run again until it reports the comparison
u$new_records
} # }
```
