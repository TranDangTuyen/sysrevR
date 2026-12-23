# Export a set of records for a reference manager

Writes the corpus, the included or excluded intersection records, the
screened intersection records or the records without an OpenAlex work to
RIS (Zotero, EndNote, Mendeley), BibTeX or CSV. Records with an OpenAlex
work are exported with its metadata (authors, journal, volume, pages,
DOI, abstract, keywords); the others with the fields of the database
that returned them.

## Usage

``` r
sr_export(
  cfg,
  what = c("corpus", "included", "excluded", "screened", "not_retrieved"),
  format = c("ris", "bib", "csv"),
  m = NULL,
  screening = NULL,
  file = NULL
)
```

## Arguments

- cfg:

  The \`sr_config\`.

- what:

  \`"corpus"\`, \`"included"\`, \`"excluded"\`, \`"screened"\` (all
  intersection records) or \`"not_retrieved"\`.

- format:

  \`"ris"\`, \`"bib"\` or \`"csv"\`.

- m:

  An \`sr_merge\` (computed from the cache when \`NULL\`).

- screening:

  Output of \[sr_screen()\] (computed when needed).

- file:

  Output file (default \`\<output_dir\>/export/\<what\>.\<format\>\`).

## Value

Path of the file (invisible).

## Examples

``` r
f <- sr_example()
cfg <- sr_config(f)
out <- sr_export(cfg, "corpus", "ris")
#> Merge: 20 block hits -> 13 unique -> 12 with OpenAlex metadata, 1 not retrieved.
#> Exported 12 records to /tmp/RtmpLoJnP8/sysrevR_example_1e831aa0e7b4/sysrev_output/openalex_wos_scopus/export/corpus.ris.
readLines(out, n = 8)
#> [1] "TY  - JOUR"                                                       
#> [2] "TI  - Prospect theory and portfolio choice: an illustrative model"
#> [3] "AU  - Author, Example"                                            
#> [4] "PY  - 2005"                                                       
#> [5] "JO  - Journal of Examples"                                        
#> [6] "DO  - 10.5555/ex.101"                                             
#> [7] "UR  - https://openalex.org/W900101"                               
#> [8] "N1  - sysrevR id: W900101"                                        
```
