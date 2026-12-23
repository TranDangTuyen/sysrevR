# Read an export file from another database

Reads the records of an RIS, BibTeX or CSV export into the table sysrevR
merges. Declare such files in the \`imports:\` section of sysrev.yml
(one file per search, with the database label and the export date);
\[sr_merge()\] then de-duplicates them with the downloaded records and
\[sr_prisma()\] counts them as one more database. This function shows
what will be read.

## Usage

``` r
sr_import(file, db = "import")
```

## Arguments

- file:

  Path of a .ris, .bib or .csv file.

- db:

  Short name of the database (letters, digits, \_).

## Value

A data frame: db, id_db, doi, title, year, source, type, cited.

## Examples

``` r
f <- tempfile(fileext = ".ris")
writeLines(c("TY  - JOUR", "TI  - Investor sentiment and stock returns", "PY  - 2020",
             "JO  - Journal of Examples", "DO  - 10.5555/ex.9", "ER  -"), f)
sr_import(f, "ebsco")
#>      db                  id_db          doi
#> 1 ebsco file1c87153eb4c7.ris:1 10.5555/ex.9
#>                                  title year              source type cited
#> 1 Investor sentiment and stock returns 2020 Journal of Examples JOUR    NA
```
