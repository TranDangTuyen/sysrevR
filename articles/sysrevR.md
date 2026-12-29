# From searches to a PRISMA 2020 report with sysrevR

sysrevR runs one search design, written in advance, in OpenAlex, Web of
Science, Scopus and PubMed (and reads exports from databases without an
API); merges and de-duplicates the records with declared rules; screens
titles; reports every count of a multi-database PRISMA 2020 flow (Page
et al. 2021); describes the field with bibliometrix (Aria and Cuccurullo
2017); checks a manuscript against its references; and, for a full
systematic review, runs blinded title/abstract screening, full-text
assessment, data extraction and appraisal, and the PRISMA 2020 flow of
the review.

This vignette uses a small example project whose downloaded records are
shipped with the package, so every step runs offline and without API
keys. The records are invented for the illustration. The companion
vignette
[`vignette("sysrev-yml", package = "sysrevR")`](https://trandangtuyen.github.io/sysrevR/articles/sysrev-yml.md)
explains every field of the configuration file.

| Use | Sections |
|----|----|
| Bibliometric map that positions a paper (searches, merge, title rule, PRISMA counts) | 1-4, 9 |
| Checking a manuscript | 5-8 |
| Full systematic review (two reviewers, full text, extraction, review flow) | 10 |
| Keeping the searches up to date, other databases, one command | 11-13 |

## 0. Installation and citation

``` r

install.packages("remotes")
remotes::install_github("TranDangTuyen/sysrevR", build_vignettes = TRUE)
packageVersion("sysrevR")       # 1.3.1
citation("sysrevR")
```

Optional packages: ‘bibliometrix’ (section 9), ‘ggplot2’ (figures),
‘PRISMA2020’ and ‘rsvg’ (diagrams), ‘openxlsx’ (worksheets with
drop-down lists), ‘xml2’ (Word manuscripts), ‘keyring’ (API keys).

## 1. The project

A project is a folder with a `sysrev.yml` file.
[`sr_init()`](https://trandangtuyen.github.io/sysrevR/reference/sr_init.md)
writes a commented template;
[`sr_example()`](https://trandangtuyen.github.io/sysrevR/reference/sr_example.md)
copies the example project to a temporary folder.

``` r

library(sysrevR)
f <- sr_example()
cfg <- sr_config(f)
cfg
#> sysrevR project: sysrevR_example
#>   sources:   OpenAlex + Web of Science + Scopus
#>   period:    1990-01-01 - 2026-12-20
#>   blocks:    3 (3 queries)
#>   intersect: 2
#>   output:    /tmp/Rtmpv8XH7t/sysrevR_example_20521fc9d516/sysrev_output/openalex_wos_scopus
cfg$searches[, c("qid", "role", "query")]
#>           qid         role                                              query
#> 1    B1_cpt_1        block                    "prospect theory" AND portfolio
#> 2   B2_sent_1        block           "investor sentiment" AND "stock returns"
#> 3     B3_rl_1        block             "reinforcement learning" AND portfolio
#> 4  X_cpt_rl_1 intersection     "prospect theory" AND "reinforcement learning"
#> 5 X_sent_rl_1 intersection sentiment AND "reinforcement learning" AND trading
```

The core boolean string is the same in every database; sysrevR adds the
field and filter syntax:

``` r

q <- cfg$searches$query[1]
sr_translate(q, "wos", cfg)
#> [1] "TS=(\"prospect theory\" AND portfolio) AND DT=(\"Article\" OR \"Proceedings Paper\")"
sr_translate(q, "scopus", cfg)
#> [1] "TITLE-ABS-KEY(\"prospect theory\" AND portfolio) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989"
```

In a real project,
[`sr_set_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_set_key.md)
stores the API keys once and `sr_search(cfg)` downloads every query,
continuing where a quota stopped. Here the downloads are already in the
cache.

## 2. Merge and de-duplicate

``` r

m <- sr_merge(cfg)
m
#> sysrevR merge (OpenAlex + Web of Science Core Collection + Scopus)
#>   block hits 20 -> duplicates 7 (within 1, across 6) -> unique 13 -> not retrieved 1 -> corpus 12
#>   intersection hits 8 -> unique 7
m$coverage
#>           sources n
#> 1        openalex 4
#> 2 openalex;scopus 3
#> 3    openalex;wos 3
#> 4          scopus 1
#> 5             wos 1
```

Duplicates are removed first within each database (the same record
returned by several searches) and then across databases (DOI; for
records without DOI, normalised title and year). Every merged record is
linked to its OpenAlex work for full metadata; records without one are
“not retrieved”.

## 3. Title screening and the authors’ reading

Intersection searches measure how often the literatures meet. Their hits
are screened by a declared title rule plus hand decisions:

``` r

s <- sr_screen(m, cfg)
s$sheet[, c("title", "dbs", "decision", "reason", "rule_only_outside_openalex")]
#>                                                                title             dbs decision
#> 1  Prospect-theoretic reinforcement learning for electricity trading          scopus        0
#> 2     Prospect theory and reinforcement learning in robot navigation        openalex        0
#> 3  Sentiment-aware reinforcement learning for traffic signal control          scopus        0
#> 4     LOSS-AVERSE AGENTS AND REINFORCEMENT LEARNING IN STOCK MARKETS             wos        1
#> 5     Risk-sensitive reinforcement learning for portfolio allocation        openalex        1
#> 6 Reinforcement learning portfolios with investor sentiment features        openalex        1
#> 7   News sentiment and deep reinforcement learning for stock trading openalex;scopus        1
#>                 reason rule_only_outside_openalex
#> 1 non-financial domain                          1
#> 2 non-financial domain                          0
#> 3 non-financial domain                          1
#> 4             included                          1
#> 5             included                          0
#> 6             included                          0
#> 7             included                          0
```

Records found only outside OpenAlex, and titles that match both the
inclusion and the exclusion pattern, still need a person (PRISMA 2020
item 8).
[`sr_screen_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_sheet.md)
writes a worksheet with one decision column per reviewer; it never
overwrites decisions already typed.

``` r

w <- sr_screen_sheet(s, cfg)
w[, c("title", "rule_decision", "conflict")]
#>                                                               title rule_decision conflict
#> 1 Prospect-theoretic reinforcement learning for electricity trading             0        1
#> 2 Sentiment-aware reinforcement learning for traffic signal control             0        0
#> 3    LOSS-AVERSE AGENTS AND REINFORCEMENT LEARNING IN STOCK MARKETS             1        0
```

The reviewers open `review_sheet.csv` in a spreadsheet and type 1 (keep)
or 0 (exclude). Here we simulate two reviewers who disagree on one
title:

``` r

w$decision_R1 <- c("0", "0", "1")
w$decision_R2 <- c("1", "0", "1")
utils::write.csv(w, attr(w, "file"), row.names = FALSE)
sr_screen_agreement(attr(w, "file"))
#> Agreement R1 vs R2: 3 records decided by both, 2 agree (66.7%), Cohen's kappa = 0.40
#>   1 disagreements: fill `final` in the worksheet
```

Agreed decisions go to the overrides file; the disagreement waits for a
`final` decision:

``` r

r <- sr_screen_apply(cfg)
r$unresolved[, c("title", "decision_R1", "decision_R2")]
#>                                                               title decision_R1 decision_R2
#> 1 Prospect-theoretic reinforcement learning for electricity trading           0           1
s <- sr_screen(m, cfg)
table(decided_by = s$sheet$decided_by)
#> decided_by
#> hand rule 
#>    2    5
```

## 4. PRISMA 2020 counts and checklist

``` r

pc <- sr_prisma(m, cfg, s, draw = FALSE)
pc[pc$key %in% c("hits_blocks", "dup_within", "dup_across", "union", "not_retrieved", "corpus",
                 "screened_x", "included_x"), c("key", "n")]
#>              key  n
#> 7    hits_blocks 20
#> 8     dup_within  1
#> 10    dup_across  6
#> 12         union 13
#> 13 not_retrieved  1
#> 42        corpus 12
#> 44    screened_x  7
#> 50    included_x  4
```

With the ‘PRISMA2020’ package installed, `draw = TRUE` also draws the
diagram.
[`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md)
fills in the items that follow from the configuration and the counts,
marks the items that do not apply to a bibliometric map, and leaves the
rest to the authors:

``` r

ck <- sr_checklist(cfg, pc, m)
ck[ck$item %in% c("6", "13b", "16a", "24a"), c("item", "topic", "text")]
#>    item                                topic
#> 6     6                  Information sources
#> 15  13b Synthesis methods (data preparation)
#> 22  16a               Study selection (flow)
#> 37  24a                         Registration
#>                                                                                                                                                                                                                                                                           text
#> 6                                                                                     3 databases searched through their APIs: OpenAlex (2026-12-20), Web of Science Core Collection (2026-12-20), Scopus (2026-12-20). No register, website, organisation or citation search.
#> 15 De-duplication within each database by record identifier (1 duplicates), then across databases by DOI and, without a DOI, by normalised title (>= 20 characters) and publication year (+/- 1) (6 duplicates); 1 merged records without an OpenAlex work were not retrieved.
#> 22                Block searches: 20 records (OpenAlex 11, Web of Science 4, Scopus 5); 7 duplicates removed (1 within, 6 across databases); 13 unique records; 1 not retrieved; 12 analysed. Intersection searches: 8 hits; 1 duplicates; 7 screened; 3 excluded; 4 included.
#> 37                                                                                                                                                                                                                                                             Not registered.
table(ck$source)
#> 
#>        authors           auto         config not applicable 
#>             12             12              3             15
```

## 5. Citation audit of the manuscript

The `manuscripts:` section of `sysrev.yml` names the LaTeX files and the
`.bib`.
[`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md)
runs thirteen checks (A1-A13); with `check_doi = TRUE` it also compares
each DOI with OpenAlex.

``` r

a <- sr_audit(cfg, check_doi = FALSE)[[1]]
a
#> Citation audit example_paper: 16 citation commands, 11 cited works
#>   A1   cited key missing from the .bib                  1
#>   A2   .bib entry never cited                           1
#>   A3   cited work without DOI                           2
#>   A8   one DOI under several keys                       1
#>   A9   secondary citation                               1
#>   A10  long citation cluster                            1
#>   A11  paragraph listing studies                        1
#>   A12  self-citation without DOI                        1
#>   A13  citation typed by hand outside \cite             1
#>   (A4-A7 not checked: no OpenAlex look-up)
a$checks$A1
#>              key             where
#> 1 missingKey2020 manuscript.tex:22
a$checks$A8
#>              doi               keys
#> 1 10.5555/ex.102 DupA2012, DupB2012
```

## 6. Coverage of the field

Are the most cited works of the corpus, and the works the corpus itself
cites most, in the manuscript’s references?

``` r

cv <- sr_coverage(cfg, a, m, screening = s)
cv
#> Coverage of the field by example_paper (10 cited works)
#>   most cited works of the corpus cited: 7/12; locally most cited: 5/5; per block: 8/13; intersections: 1/4
cv$global[, c("title", "cited_by", "in_manuscript")]
#>                                                                 title cited_by in_manuscript
#> 4                Investor sentiment and stock returns: a simple index      900          TRUE
#> 7                Deep reinforcement learning for portfolio management      500          TRUE
#> 1         Prospect theory and portfolio choice: an illustrative model      420          TRUE
#> 2                              Loss aversion in portfolio rebalancing      150          TRUE
#> 5   Retail sentiment, attention and stock returns in emerging markets      120          TRUE
#> 8        Transaction costs in reinforcement learning portfolio agents       80          TRUE
#> 3    Probability weighting and the cross-section of portfolio returns       60         FALSE
#> 11      A Scopus-only study of prospect theory in portfolio insurance       33         FALSE
#> 6              Sentiment indices and expected stock returns revisited       30         FALSE
#> 9  Reinforcement learning portfolios with investor sentiment features       25          TRUE
#> 12                 HERDING AND SENTIMENT ON A FRONTIER STOCK EXCHANGE       12         FALSE
#> 10     Risk-sensitive reinforcement learning for portfolio allocation        5         FALSE
cv$by_paragraph
#>                paragraph citations works median_year share_10y newest
#> 1        Prospect theory         4     4      2008.5       0.0   2012
#> 2              Sentiment        10     5      2018.5       0.8   2024
#> 3 Reinforcement learning         3     3      2019.0       1.0   2021
```

The lists of works not cited are prompts for the authors, not errors.

## 7. Word manuscripts

The same audit reads a Word file (package ‘xml2’): citations inserted by
Zotero, Mendeley or EndNote come from their fields; citations typed by
hand, “(Smith, 2016)” or “Brook and Ek (2006)”, are matched to the
reference list by first author and year.

``` r

aw <- sr_audit(cfg, check_doi = FALSE)[["example_word"]]
aw
#> Citation audit example_word: 9 citation commands, 7 cited works
#>   A1   cited key missing from the .bib                  1
#>   A2   .bib entry never cited                           1
#>   A3   cited work without DOI                           2
#>   A9   secondary citation                               1
#>   A11  paragraph listing studies                        1
#>   A13  citation typed by hand outside \cite             6
#>   (A4-A7 not checked: no OpenAlex look-up)
table(aw$cites$cmd)
#> 
#>  endnote mendeley    typed   zotero 
#>        1        1        6        1
aw$checks$A1
#>           key             where
#> 1 nobody_2011 manuscript.docx:8
```

## 8. Co-citation clusters

Two works are co-cited when a corpus work cites both. The clusters of
the most cited works show the strands of the field; with the audit, each
cluster shows how many of its works the manuscript cites.

``` r

cc <- sr_cocitation(cfg, m, audit = a, min_cocit = 1, lookup = FALSE, plot = FALSE)
cc
#> Co-citation network: 5 works, 4 edges (>= 1 co-citations), 2 clusters (louvain)
cc$clusters[, c("cluster", "works", "cited_in_manuscript", "central_works")]
#>   cluster works cited_in_manuscript
#> 1       1     3                   3
#> 2       2     2                   2
#>                                                                                                       central_works
#> 1 Prospect theory and portfolio (2005) | Deep reinforcement learning for (2017) | Loss aversion in portfolio (2012)
#> 2                                      Investor sentiment and stock (2006) | Retail sentiment, attention and (2016)
```

## 9. Bibliometric description and the standard report

[`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md)
converts the corpus to a ‘bibliometrix’ data frame and writes the block
profiles, the cross-citation between blocks, the intersections and the
topic mentions declared in `mentions:`;
[`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md)
draws figures F01-F11 and
[`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md)
writes the LaTeX macros and tables (Table 1 of a paper). The standard
bibliometrix report – descriptive figures 1a-1f, co-citation of
references and sources, historiograph, keyword co-occurrences and MCA,
thematic map, collaboration of authors, institutions and countries
(sections 1-6, figures 1a-6c) – is written by
[`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md)
for the whole corpus (`"all"`), the intersection records kept by the
screening (`"kept"`) and, if asked, each block (`"blocks"`), in
`biblio/report/<corpus>/`. These steps need ‘bibliometrix’ and ‘ggplot2’
and are slow on large corpora; the report is not part of the default
[`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
steps.

``` r

b <- sr_biblio(m, cfg, screening = s)
sr_figures(cfg, m, b, screening = s)
sr_latex(cfg, m, pc, b)
r <- sr_biblio_report(cfg, b, screening = s, corpus = c("all", "kept"))
r$corpora
```

## 10. Full systematic review

When the intersection searches are the evidence base of a full review,
the records kept go through the stages of PRISMA 2020 items 8-11 and 16:
two reviewers screen titles and abstracts independently, full texts are
assessed (with a check sample by the second reviewer), data are
extracted and studies appraised, and the flow of the review is reported.
The reasons for exclusion, the extraction fields and the appraisal items
are declared in the `review:` section of `sysrev.yml`
([`vignette("sysrev-yml")`](https://trandangtuyen.github.io/sysrevR/articles/sysrev-yml.md),
section 11). Every worksheet is a spreadsheet (`.xlsx` with drop-down
lists when ‘openxlsx’ is installed; `.csv` here), and rewriting a
worksheet keeps what has been typed.

We start from a fresh copy of the example project:

``` r

cfg2 <- sr_config(sr_example())
m2 <- sr_merge(cfg2)
s2 <- sr_screen(m2, cfg2)
nrow(s2$sheet)                         # intersection records to screen
#> [1] 7
```

### 10.1 Blinded title and abstract screening

[`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md)
writes one worksheet per reviewer, in the same random order, with
titles, abstracts and links from OpenAlex. It never shows the title
rule, any suggestion or the other reviewer’s decisions; the first
`calibration` records are marked for a joint calibration exercise. Here
abstracts are skipped to stay offline.

``` r

p <- sr_screen_blind(s2, cfg2, abstracts = FALSE, format = "csv")
basename(p)
#> [1] "screen_R1.csv" "screen_R2.csv"
a <- read.csv(p[["R1"]], colClasses = "character")
names(a)
#>  [1] "seq"         "id"          "calibration" "year"        "type"        "source"     
#>  [7] "title"       "abstract"    "doi_url"     "oa_url"      "decision"    "reason"     
#> [13] "note"
```

Each reviewer types 1 (keep) or 0 (exclude) in `decision`, and a reason
code (E1-E7 by default) for an exclusion. We simulate two reviewers who
disagree on one record:

``` r

b <- read.csv(p[["R2"]], colClasses = "character")
a$decision <- "1"
b$decision <- "1"; b$decision[1] <- "0"; b$reason[1] <- "E1"
write.csv(a, p[["R1"]], row.names = FALSE)
write.csv(b, p[["R2"]], row.names = FALSE)
r <- sr_screen_collect(cfg2, s2)
r$agreement
#> Agreement R1 vs R2: 7 records decided by both, 6 agree (85.7%), Cohen's kappa = 0.00
#>   1 disagreements: fill `final` in the worksheet
```

[`sr_screen_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_collect.md)
reports Cohen’s kappa (overall and on the calibration rows), writes
`screen_collected.csv` with a `final` column for the disagreements, and
copies the decisions to `review_sheet.csv`. After the reviewers settle
the disagreement,
[`sr_screen_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_apply.md)
turns the decisions into the overrides file, as in section 3:

``` r

cl <- read.csv(r$file, colClasses = "character", fileEncoding = "UTF-8-BOM")
cl$final[cl$decision_R1 != cl$decision_R2] <- "1"
write.csv(cl, r$file, row.names = FALSE)
r <- sr_screen_collect(cfg2, s2)
invisible(sr_screen_apply(cfg2))
s2 <- sr_screen(m2, cfg2)
table(kept = s2$sheet$decision)
#> kept
#> 1 
#> 7
```

### 10.2 Full-text eligibility

The first reviewer assesses every record kept; the second assesses a
check sample (`check_share`, default 20%, drawn once and kept). Columns:
`retrieved` (1 obtained, 0 not retrieved), `decision` (1 include, 0
exclude) and `reason`.

``` r

p <- sr_fulltext_sheet(cfg2, s2, lookup = FALSE, format = "csv")
a <- read.csv(p[["R1"]], colClasses = "character")
a$retrieved <- "1"; a$decision <- "1"
if (nrow(a) > 1) { a$decision[1] <- "0"; a$reason[1] <- "E4" }
write.csv(a, p[["R1"]], row.names = FALSE)
b <- read.csv(p[["R2"]], colClasses = "character")
if (nrow(b)) {
  i <- match(b$id, a$id)
  b$retrieved <- a$retrieved[i]; b$decision <- a$decision[i]; b$reason <- a$reason[i]
  write.csv(b, p[["R2"]], row.names = FALSE)
}
ft <- sr_fulltext_apply(cfg2)
ft$counts[, c("key", "n")]
#>             key n
#> 1        sought 7
#> 2 not_retrieved 0
#> 3      assessed 7
#> 4      excluded 1
#> 5   excluded_E4 1
#> 6      included 6
#> 7       pending 0
```

Disagreements between the reviewers go to
`fulltext/fulltext_disagreements.csv` and are settled in its `final` and
`final_reason` columns; the excluded reports with their reasons (PRISMA
item 16b) are in `fulltext_excluded.csv`, the included studies in
`included_studies.csv`.

### 10.3 Data extraction and appraisal

Extraction fields and appraisal items come from `review:` in
`sysrev.yml`. For the illustration we add them to the configuration in
memory:

``` r

cfg2$review$extraction <- list(algorithm = list(label = "RL algorithm", options = c("PPO", "DQN", "other")),
                               market = list(label = "Market and data period", options = NULL))
cfg2$review$appraisal <- c(Q1 = "Out-of-sample test separated in time?")
p <- sr_extract_sheet(cfg2, format = "csv")
e <- read.csv(p[["R1"]], colClasses = "character")
names(e)
#> [1] "id"        "year"      "title"     "doi_url"   "algorithm" "market"    "Q1"        "note"
e$algorithm <- "PPO"; e$market <- "US equities, 2010-2020"; e$Q1 <- "yes"
write.csv(e, p[["R1"]], row.names = FALSE)
x <- sr_extract_collect(cfg2)
x$data[, c("id", "algorithm", "Q1")]
#>                             id algorithm  Q1
#> 1 https://openalex.org/W900304       PPO yes
#> 2           doi:10.5555/ex.503       PPO yes
#> 3 https://openalex.org/W900501       PPO yes
#> 4 https://openalex.org/W900303       PPO yes
#> 5 https://openalex.org/W900502       PPO yes
#> 6           doi:10.5555/ex.505       PPO yes
```

The codebook (`extraction/codebook.csv`) lists every field with its
label and options; fields checked by the second reviewer that differ are
listed in `extraction/discrepancies.csv`.

### 10.4 Citation searching and the flow of the review

[`sr_snowball()`](https://trandangtuyen.github.io/sysrevR/reference/sr_snowball.md)
runs one round of backward and forward citation searching in OpenAlex
from the included studies, keeps records within the review window that
have not been screened, and returns candidates that are screened like
the database records (it needs the network):

``` r

cand <- sr_snowball(cfg2)
sr_screen_blind(cand, cfg2, name = "snowball")
sr_screen_collect(cfg2, name = "snowball")
```

[`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md)
reports the PRISMA 2020 flow of the review – records identified by
database, duplicates, screened, excluded, reports sought, not retrieved,
assessed, excluded with reasons, included – and, with ‘PRISMA2020’,
draws it in `review/`:

``` r

pr <- sr_prisma_review(cfg2, draw = FALSE)
pr[, c("key", "n")]
#>                    key n
#> 1           identified 8
#> 2  identified_openalex 4
#> 3       identified_wos 1
#> 4    identified_scopus 3
#> 5           duplicates 1
#> 6             screened 7
#> 7   excluded_screening 0
#> 8               sought 7
#> 9        not_retrieved 0
#> 10            assessed 7
#> 11   excluded_fulltext 1
#> 12            included 6
#> 13    pending_fulltext 0
#> 14         excluded_E4 1
```

## 11. Updating the searches

Months later, `sr_update(cfg)` runs the same design again: it archives
the previous downloads, continues across quota limits, and reports the
new records, the records no longer returned and the new intersection
records to screen; the update is logged for PRISMA item 24c.

``` r

u <- sr_update(cfg, to_date = "today")
u$new_records
w <- sr_screen_sheet(u$screening, cfg, ids = u$new_intersection$id)
```

## 12. PubMed, other databases and reference managers

PubMed is a fourth searchable source: add `pubmed` to `sources:`; every
term of the core string is tagged `[tiab]` and the document types become
publication types. Databases without an API (EBSCOhost, ProQuest,
Dimensions…) enter the same flow through export files declared in
`imports:`, one file per search;
[`sr_import()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import.md)
shows what will be read:

``` r

ris <- file.path(dirname(f), "ebsco_B1.ris")
writeLines(c("TY  - JOUR", "TI  - Investor sentiment and stock returns: a simple index", "PY  - 2006",
             "DO  - 10.5555/ex.201", "ER  - "), ris)
sr_import(ris, "ebsco")
#>      db          id_db            doi                                                title year
#> 1 ebsco ebsco_B1.ris:1 10.5555/ex.201 Investor sentiment and stock returns: a simple index 2006
#>   source type cited
#> 1   <NA> JOUR    NA
```

``` yaml
imports:
  ebsco:
    label: EBSCOhost Business Source Complete
    date: 2027-01-15          # date of the export
    files: {B1_cpt: ebsco_B1.ris}
```

Record sets go to reference managers with
[`sr_export()`](https://trandangtuyen.github.io/sysrevR/reference/sr_export.md):

``` r

out <- sr_export(cfg, "corpus", "ris", m = m)
head(readLines(out), 9)
#> [1] "TY  - JOUR"                                                       
#> [2] "TI  - Prospect theory and portfolio choice: an illustrative model"
#> [3] "AU  - Author, Example"                                            
#> [4] "PY  - 2005"                                                       
#> [5] "JO  - Journal of Examples"                                        
#> [6] "DO  - 10.5555/ex.101"                                             
#> [7] "UR  - https://openalex.org/W900101"                               
#> [8] "N1  - sysrevR id: W900101"                                        
#> [9] "ER  - "
```

## 13. One command

`sr_run("sysrev.yml")` chains the steps of a bibliometric map: search,
merge, screening, bibliometric description (with ‘bibliometrix’), PRISMA
counts and diagram, figures (with ‘ggplot2’), LaTeX macros and tables,
citation audit, coverage, co-citation clusters, checklist and a short
report; `steps = c(..., "report")` adds the standard bibliometrix
report. The stages of a full review (section 10) wait for the reviewers
and are run one by one. Raw Web of Science and Scopus records stay in
the local cache: the providers’ terms do not allow redistribution.

## References

Page MJ, McKenzie JE, Bossuyt PM, et al. (2021). The PRISMA 2020
statement: an updated guideline for reporting systematic reviews. *BMJ*
372:n71. <doi:10.1136/bmj.n71>

Haddaway NR, Page MJ, Pritchard CC, McGuinness LA (2022). PRISMA2020: An
R package and Shiny app for producing PRISMA 2020-compliant flow
diagrams. *Campbell Systematic Reviews* 18:e1230. <doi:10.1002/cl2.1230>

Cohen J (1960). A coefficient of agreement for nominal scales.
*Educational and Psychological Measurement* 20(1):37-46.
<doi:10.1177/001316446002000104>

Aria M, Cuccurullo C (2017). bibliometrix: An R-tool for comprehensive
science mapping analysis. *Journal of Informetrics* 11(4):959-975.
<doi:10.1016/j.joi.2017.08.007>
