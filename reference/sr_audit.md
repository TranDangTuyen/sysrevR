# Citation audit of a LaTeX or Word manuscript

Thirteen checks of the citations and the reference list (A1-A13, see
Details) and the age profile of the cited works. A4-A7 compare each DOI
with OpenAlex (network; cached).

## Usage

``` r
sr_audit(
  x,
  bib = NULL,
  name = "manuscript",
  out_dir = NULL,
  check_doi = TRUE,
  cache_file = NULL,
  self_authors = NULL,
  max_cluster = 5L,
  title_sim_min = 0.8,
  year_tol = 1L,
  secondary = NULL,
  preprint_sources = c("arxiv", "ssrn", "research square", "preprints", "zenodo",
    "researchgate")
)
```

## Arguments

- x:

  Either an \`sr_config\` whose \`manuscripts:\` section lists the
  documents (one audit per document), or the path(s) of the .tex files
  (globs allowed, e.g. \`"tables/\*.tex"\`) or of one .docx file.

- bib:

  Path(s) of the .bib files (when \`x\` is a path; optional for .docx).

- name:

  Name of the document (folder of the results).

- out_dir:

  Folder for the CSV files and \`AUDIT.md\` (\`NULL\`: nothing is
  written).

- check_doi:

  Look up the DOIs in OpenAlex (A4-A7)?

- cache_file:

  Cache of the OpenAlex look-ups (default: in \`out_dir\`, else a
  temporary file).

- self_authors:

  Regular expressions matching the authors' own names in the .bib (A12),
  e.g. \`"tran,? \*dang tuyen"\`.

- max_cluster:

  Keys in one citation command from which A10 reports it.

- title_sim_min, year_tol:

  Thresholds of A5.

- secondary:

  Phrases that mark a secondary citation (A9); \`NULL\` (default) uses
  "as cited in", "cited in", "quoted in" and the two Vietnamese phrases
  with the same meaning.

- preprint_sources:

  Source names treated as preprint servers (A7).

## Value

An object of class \`sr_audit\` (a list of \`sr_audit\` when \`x\` is a
configuration): \`summary\`, \`checks\` (one data frame per check),
\`refs\` (cited works with number of citations, DOI and OpenAlex ID) and
\`cites\` (citation commands).

## Details

Word manuscripts (.docx; needs the 'xml2' package): citations inserted
by Zotero, Mendeley or EndNote are read from their fields; citations
typed by hand, "(Smith, 2020)" or "Smith (2020)", are matched to the
reference list by first author and year. The reference list is the
bibliography field of the reference manager or, without one, the
paragraphs after a heading "References" (or "Bibliography", "Tai lieu
tham khao"). For Word files A13 lists the citations typed by hand.

A1 cited key missing from the .bib; A2 .bib entry never cited; A3 cited
work without DOI; A4 DOI not found in OpenAlex; A5 title, year or first
author differ from OpenAlex; A6 retracted work; A7 preprint or work
without a source; A8 one DOI under several keys; A9 secondary citation
("as cited in"); A10 citation command with \`max_cluster\` keys or more;
A11 paragraph with three or more sentences that open with a narrative
citation (a list of studies rather than a synthesis); A12 self-citation
without DOI; A13 citation typed by hand, e.g. "(Smith, 2020)", which
cannot be checked against the reference list.

## Examples

``` r
f <- sr_example()
d <- dirname(f)
a <- sr_audit(file.path(d, "manuscript.tex"), file.path(d, "references.bib"), check_doi = FALSE)
#> Citation audit: manuscript
a
#> Citation audit manuscript: 15 citation commands, 11 cited works
#>   A1   cited key missing from the .bib                  1
#>   A2   .bib entry never cited                           1
#>   A3   cited work without DOI                           2
#>   A8   one DOI under several keys                       1
#>   A9   secondary citation                               1
#>   A10  long citation cluster                            1
#>   A11  paragraph listing studies                        1
#>   A13  citation typed by hand outside \cite             1
#>   (A4-A7 not checked: no OpenAlex look-up)
a$checks$A1
#>              key             where
#> 1 missingKey2020 manuscript.tex:22
```
