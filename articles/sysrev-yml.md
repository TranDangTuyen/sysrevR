# Designing sysrev.yml: the complete guide

`sysrev.yml` is the **search design, written in advance,** of a project.
Every function of sysrevR reads it: where to search, with which strings,
over which period, for which document types, with which de-duplication
rules, how titles are screened, and for which manuscript the numbers are
written. The file is written and frozen before any result is seen, so it
is the protocol of the search (PRISMA 2020 items 5–8; Page et al.,
2021). The manuscript, the PRISMA flow and every number come from this
file plus the downloaded data.

Three principles:

1.  **The file is data, not code.** sysrevR reads the YAML with
    `eval.expr = FALSE`, validates each field and runs nothing written
    in it. A file received from someone else cannot execute commands.
2.  **No API key in the file.** Keys are stored apart with
    [`sr_set_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_set_key.md)
    (the operating system’s credential store) or environment variables,
    so the file can be published with the paper.
3.  **Design first, data second.** A downloaded string is never changed
    silently. If a string in the file changes, sysrevR stops and asks
    for a new search name or a deliberate re-download (4.5).

## 1. Design on paper before writing YAML

Answer these seven questions, in this order, before opening the file.

| Step | Question | Section |
|----|----|----|
| 1 | Among which strands of literature must the paper be positioned? | `blocks` |
| 2 | Where do the strands meet, and at which meeting point is the research question? | `intersections` |
| 3 | Which databases, from which year? | `sources`, `from_date`, `to_date` |
| 4 | Which document types count? | `doc_types` |
| 5 | Which titles are kept in the intersection searches? | `screening` |
| 6 | Which manuscript receives the results, in which form? | `latex`, `manuscripts`, `biblio` |
| 7 | Which PRISMA checklist items must the authors write themselves? | `checklist` |
| 8 | For a full systematic review: which reasons for exclusion, which data to extract, which appraisal questions? | `review` |

A **block** is one strand of literature: the union of the blocks, after
de-duplication, is the corpus that is described. Each block should
correspond to a theory, a method or a setting the paper builds on; three
to six blocks are enough for an article. A record can belong to several
blocks.

An **intersection** measures how far the strands have met. Its hits are
screened by title and reported separately (hits, kept, excluded with
reasons). The research question usually sits at a sparsely populated
intersection; in paper8, only 2 records join all three strands (prospect
theory × investor sentiment × reinforcement learning). Intersections
never change the corpus.

## 2. Structure of the file

| Section | Required | Default | Used by |
|----|----|----|----|
| `project` | yes | — | every function |
| `title`, `language` | no | `""`, `options(sysrevR.lang)` | reports, messages |
| `sources` | no | `openalex` | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md) |
| `from_date`, `to_date` | no | `1900-01-01`, date of the search | [`sr_translate()`](https://trandangtuyen.github.io/sysrevR/reference/sr_translate.md), [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md) |
| `output_dir`, `cache_dir` | no | `sysrev_output`, `sysrev_cache` | every function |
| `doc_types` | no | `article` | [`sr_translate()`](https://trandangtuyen.github.io/sysrevR/reference/sr_translate.md) |
| `blocks` | **yes** (≥ 1) | — | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md), [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md) |
| `intersections` | no | none | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md), [`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md) |
| `screening` | no | every title kept | [`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md), [`sr_prisma()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma.md) |
| `merge` | no | 20 / 1 / 0.95 | [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md) |
| `wos`, `scopus`, `openalex` | no | see section 7 | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md) |
| `imports` | no | none | [`sr_records()`](https://trandangtuyen.github.io/sysrevR/reference/sr_records.md), [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md) |
| `biblio`, `mentions` | no | see section 9 | [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md), [`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md) |
| `latex` | no | `prefix: Sr` | [`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md) |
| `manuscripts` | no | none | [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md), [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md), [`sr_cocitation()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cocitation.md), [`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md) |
| `checklist` | no | none | [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md) |
| `review` | no | reasons E1-E7, no fields, 20% check sample | [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md), [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md), [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md), [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md) (section 11) |
| `notes` | no | — | read by no function; free notes for readers of the file |

Any other field is ignored with the warning `Unknown field(s) ignored`,
usually a typo (`block:` for `blocks:`). A fully commented template is
written by `sr_init("folder", language = "en")`.

## 3. Project, sources and period

``` yaml
project: paper8_JBEF                 # required
title: "When sentiment enters the state: ..."
language: en                         # en | vi: language of messages
sources: [openalex, wos, scopus]     # openalex, wos, scopus, pubmed
from_date: 1990-01-01                # YYYY-MM-DD
# to_date: 2026-12-18                # empty = date of the search; "today" also accepted
output_dir: sysrev_output
cache_dir: sysrev_cache
```

- Other databases (EBSCOhost, ProQuest, Dimensions…) enter through
  `imports` (section 8). The order of `sources` does not matter.
- Results go to `output_dir/<sources joined by _>`,
  e.g. `sysrev_output/openalex_wos_scopus`, so an OpenAlex-only preview
  never overwrites the full run.
- Relative paths are relative to the folder of `sysrev.yml`.
- `cache_dir` holds the raw data of every string. Raw WoS and Scopus
  data must stay on this computer (Clarivate and Elsevier terms forbid
  redistribution);
  [`sr_init()`](https://trandangtuyen.github.io/sysrevR/reference/sr_init.md)
  adds the folder to `.gitignore`.

The period is applied differently by each database; report it as
follows:

| Database | Lower bound | Upper bound |
|----|----|----|
| OpenAlex | `from_publication_date` (day) | `to_date` or date of the search |
| Web of Science | `publishTimeSpan` (day) | `to_date` or date of the search |
| Scopus | `PUBYEAR >` year before `from_date` (year only) | none: date of the search |
| PubMed | `[dp]` (day) | `to_date` or date of the search |

## 4. Block searches (`blocks`)

### 4.1 Three ways to write a block

``` yaml
blocks:
  B1_cpt:                              # full form: label + several strings
    label: Prospect theory in finance
    queries:
      - '("prospect theory" OR "loss aversion") AND (portfolio OR "asset pricing")'
      - '"probability weighting" AND (portfolio OR "asset pricing")'
  B2_sentiment:                        # full form, one string (query: or queries:)
    label: Investor sentiment
    query: '"investor sentiment" AND "stock returns"'
  B3_rl: '"reinforcement learning" AND portfolio'   # short form: label = name
```

- **Names** start with a letter and contain letters, digits and `_`;
  block and intersection names must differ. Short, stable, meaningful
  names make every output easier to read.
- **Labels** appear in the search table, Table 1 and the figures. Quote
  a label that contains a colon.
- **Several strings in one block** are downloaded separately and united.
  Each string gets the code `name_number` (`B1_cpt_1`, `B1_cpt_2`).
  Split a string when it exceeds a database’s limit, or to report the
  hits of each branch.

### 4.2 The core boolean string

Write only the **core string**: terms, `"phrases"`, `AND`, `OR`, `NOT`
and parentheses. sysrevR adds the search field, document types and
period of each database:

``` r

library(sysrevR)
cfg <- sr_config(system.file("templates", "sysrev_en.yml", package = "sysrevR"))
q <- '("prospect theory" OR "loss aversion") AND "reinforcement learning"'
for (s in c("openalex", "wos", "scopus", "pubmed"))
  cat(s, ":\n  ", sr_translate(q, s, cfg, role = "intersection"), "\n", sep = "")
#> openalex:
#>   title_and_abstract.search:("prospect theory" OR "loss aversion") AND "reinforcement learning",type:article|preprint|book-chapter,from_publication_date:1990-01-01,to_publication_date:2026-12-29
#> wos:
#>   TS=(("prospect theory" OR "loss aversion") AND "reinforcement learning") AND DT=("Article" OR "Proceedings Paper" OR "Book Chapter")
#> scopus:
#>   TITLE-ABS-KEY(("prospect theory" OR "loss aversion") AND "reinforcement learning") AND DOCTYPE(ar OR cp OR ch) AND PUBYEAR > 1989
#> pubmed:
#>   (("prospect theory"[tiab] OR "loss aversion"[tiab]) AND "reinforcement learning"[tiab]) AND ("Journal Article"[pt] OR "Congress"[pt] OR "Preprint"[pt]) AND 1990/01/01:2026/12/29[dp]
```

[`sr_config()`](https://trandangtuyen.github.io/sysrevR/reference/sr_config.md)
stops with a plain message when a string is empty, has unbalanced
parentheses or an odd number of double quotes, contains a comma while
OpenAlex is a source (OpenAlex separates filters with commas), or
already contains field tags such as `TS=`, `TITLE-ABS-KEY(`, `DOCTYPE(`
or `PUBYEAR`.

So that one string gives comparable results across databases:

- **spell out variants** instead of wildcards, whose syntax differs
  between databases (`"behavioral finance" OR "behavioural finance"`);
- **quote multi-word concepts** (`"loss aversion"`); loose words are
  joined by an implicit AND;
- **use explicit parentheses** when mixing AND and OR;
- **avoid NOT**: it removes relevant records that mention the excluded
  word; leave exclusion to the screening rule, where it is counted and
  reported;
- PubMed tags every term or phrase with `[tiab]`, because it does not
  accept a field tag on a group.

### 4.3 YAML: single quotes for strings

Single quotes `'...'` keep every character, including `"` and `\`: the
safest choice for search strings and regular expressions. Inside double
quotes, `\` must be written `\\`.

### 4.4 Document types (`doc_types`)

``` yaml
doc_types:
  blocks: [article, proceedings]
  intersections: [article, proceedings, preprint, book-chapter]   # empty = same as blocks
```

| Generic name | OpenAlex | Web of Science | Scopus | PubMed |
|----|----|----|----|----|
| `article` | article | Article | ar | Journal Article |
| `proceedings` | — (typed as article) | Proceedings Paper | cp | Congress |
| `review` | review | Review | re | Review |
| `book-chapter` | book-chapter | Book Chapter | ch | — |
| `book` | book | Book | bk | — |
| `preprint` | preprint | — | — | Preprint |
| `editorial` | editorial | Editorial Material | ed | Editorial |
| `letter` | letter | Letter | le | Letter |

`—`: the database has no such type; it is dropped from that database’s
filter. Keep blocks narrow (articles, proceedings) for a homogeneous
corpus; intersections can be wider (preprints, chapters) because they
measure a young area where work may not yet be in journals.

### 4.5 Changing a string after download

Each downloaded string is stored in `cache_dir/<source>/<code>.rds` with
its core string. If the file now differs, sysrevR stops
(`the query in sysrev.yml differs from the one already downloaded`).
Either **add a new search** with a new name (keeps the old one; report
it as a deviation once the design is frozen), or **re-download on
purpose** with `sr_run(..., refresh = TRUE)`, during piloting only.
Codes depend on the order in `queries`: append new strings **at the
end**, never insert or reorder.

## 5. Intersection searches (`intersections`)

Same syntax as blocks. Their hits do **not** enter the corpus: they are
title-screened and counted separately in the PRISMA flow (hits →
duplicates → screened → kept/excluded with reasons).
[`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md)
reports, for each intersection, hits, kept records, first year and
recent records; `biblio$timeline_intersection` is drawn as a timeline in
F10. Each intersection should combine a pair or triple of concepts from
the blocks. A record found by several intersections is counted once.

## 6. Title screening rule (`screening`)

``` yaml
screening:
  include: '\b(portfolio\w*|stocks?|trading|financ\w*|invest\w*|assets?|markets?)\b'
  exclude: '\b(energy|electric\w*|traffic|vehic\w*|patients?)\b'
  include_label: no financial object in the title     # reason when include does not match
  exclude_label: non-financial domain                 # reason when exclude matches
  overrides: screening_overrides.csv                  # the authors' decisions
```

A title is kept when it matches `include` **and** does not match
`exclude` (Perl regular expressions, case-insensitive). Without
`include` every title passes; without `exclude` none is excluded. The
two labels are the exclusion reasons printed in the PRISMA diagram.

The **authors’ decisions** (PRISMA 2020 item 8) live in the overrides
file, columns `id,query,decision,note`: `decision` 1 (keep) or 0
(exclude), `id` the OpenAlex ID (with or without
`https://openalex.org/`), `query` the intersection name. A hand decision
replaces the rule for that (record, search) pair; a record is kept if it
is kept in at least one of its intersections. Do not edit this file by
hand; use
[`sr_screen_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_sheet.md)
→ reviewers fill the worksheet →
[`sr_screen_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_apply.md)
(which also computes Cohen’s kappa).

Test the rule on a few titles before freezing it:

``` r

inc <- cfg$screening$include; exc <- cfg$screening$exclude
ti <- c("Prospect theory and portfolio choice with reinforcement learning",
        "Deep reinforcement learning for electric vehicle charging under loss aversion",
        "Loss aversion in human reinforcement learning")
data.frame(title = ti,
           include = grepl(inc, ti, ignore.case = TRUE, perl = TRUE),
           exclude = grepl(exc, ti, ignore.case = TRUE, perl = TRUE))
#>                                                                           title include exclude
#> 1              Prospect theory and portfolio choice with reinforcement learning    TRUE   FALSE
#> 2 Deep reinforcement learning for electric vehicle charging under loss aversion   FALSE    TRUE
#> 3                                 Loss aversion in human reinforcement learning   FALSE    TRUE
```

Use `\b` at both ends (`stock` must not match `stockholm`) and `\w*` for
endings. The rule makes the classification transparent; it does not
replace reading: records found only in WoS or Scopus and decided by the
rule alone are flagged for the authors (`rule_only_outside_openalex`).
Report the rule verbatim in an appendix;
[`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md)
fills item 5 (document types, period, labels) and item 8 (hand
decisions, rule-only records, kappa with two reviewers).

## 7. Merging and database options

``` yaml
merge:
  title_min_chars: 20            # shorter titles are not used for matching
  year_tolerance: 1              # maximum year difference for title matches
  enrich_title_similarity: 0.95  # threshold for OpenAlex title look-ups
wos:
  db: WOS
  editions: ""                   # "" = every edition of the subscription
  requests_per_second: 1         # Free Trial: 1; Institutional: up to 5
scopus:
  count: 200                     # lowered to 25 automatically when the key's level requires it
openalex:
  per_page: 200
```

Fixed rules: (1) one row per record ID within a database; (2) across
databases, union by normalised DOI, and without a DOI by normalised
title (≥ `title_min_chars`) and year (± `year_tolerance`); (3) every
group is linked to one OpenAlex work (already present, else by DOI, else
by title at similarity ≥ `enrich_title_similarity`); (4) groups without
an OpenAlex work are “reports not retrieved”. Keep the defaults, or
justify any change in the methods. `pubmed:` is accepted but has no
option yet; an optional PubMed key is stored with
`sr_set_key("pubmed")`.

## 8. Databases without an API (`imports`)

``` yaml
imports:
  ebsco:
    label: EBSCOhost Business Source Complete
    short: EBSCOhost
    date: 2027-01-15                       # required: date of the export
    files:
      B1_cpt: exports/ebsco_B1.ris         # one file per search (block or intersection name)
      X_cpt_rl: exports/ebsco_X1.ris
```

RIS (`.ris`, `.txt`), BibTeX (`.bib`) or CSV (`.csv`). Run the same core
string, translated to that database’s syntax. Imported records are
merged, de-duplicated and counted as a separate database. Preview with
`sr_import("exports/ebsco_B1.ris", "ebsco")`.

## 9. Bibliometric description (`biblio`, `mentions`)

``` yaml
biblio:
  recent_year: 2020                # Table 1: % of records since this year
  first_year: 2000                 # first year on the x-axis of F01
  top_n: 8                         # records / sources per block in F06, F07
  keywords_n: 40                   # keywords in the co-occurrence network (F09a)
  thematic_n: 250                  # terms of the thematic map (F09b)
  thematic_minfreq: 5
  timeline_intersection: X_cpt_rl  # F10
  short_labels: {B1_cpt: CPT, B2_sentiment: Sentiment, B3_rlport: RL}

mentions:                          # share of ONE block's records mentioning each topic
  block: B3_rlport
  terms:
    cost: {label: "Trading costs or turnover", pattern: "TRANSACTION COST|TRADING COST|TURNOVER"}
    oos:  {label: "Out-of-sample or walk-forward", pattern: "OUT[- ]OF[- ]SAMPLE|WALK[- ]FORWARD"}
```

`mentions` answers questions such as “what share of RL-portfolio papers
mention trading costs?” on titles, abstracts and keywords (paper8 Table
1, Panel C). Patterns are regular expressions; each key becomes part of
a LaTeX macro name.

## 10. Outputs for the manuscript (`latex`, `manuscripts`, `checklist`)

``` yaml
latex:
  prefix: Pe                        # letters only: \PePrUnion, \PeBibHitsXCptRl, ...
  copy_to: ../tables/biblio
manuscripts:
  paper8:
    tex: [manuscript_JBEF.tex, "tables/*.tex"]
    bib: references.bib
    self_authors: ['tran,? *dang tuyen']
    section: sec:lit
    max_cluster: 5
  paper8_word:
    docx: paper8.docx
    section: Literature
checklist:
  "24a": "Not registered."
  "25": "Funding statement on the title page."
```

PRISMA macros are `\<prefix>Pr<key>`, bibliometric macros
`\<prefix>Bib<key>`; search names become letters (`X_cpt_rl` → `XCptRl`,
`B1_cpt` → `BOneCpt`). The full list (macro, value, meaning) is in
`latex/macros_index.csv`. Use a different prefix for each paper. Each
entry of `manuscripts` is checked by
[`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md),
compared with the most cited works of the corpus by
[`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md),
and is the default manuscript of
[`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md).
Keys of `checklist` are PRISMA 2020 item numbers in quotes; text given
there replaces what sysrevR would write.

## 11. Full systematic review (`review`)

The `review:` section is read only by the stages of a full systematic
review (vignette `sysrevR`, section 10). It is optional: without it the
reasons for exclusion are E1-E7, no extraction field or appraisal item
is defined, and the second reviewer checks 20% of the full texts and
extractions.

``` yaml
review:
  reasons:                          # codes for exclusion (title/abstract and full text)
    E1: not about financial or investment decisions
    E2: no financial asset
    E3: component of the review question not used in the model
    E4: not a quantitative study
    E5: ineligible publication type (abstract only / thesis / duplicate version)
    E6: outside the time window
    E7: language not readable
  extraction:                       # one column per field in the extraction worksheet
    algorithm: {label: RL algorithm, options: [DQN, PPO, A2C, DDPG, SAC, other, none]}
    cpt_place: {label: Where CPT enters, options: [reward, constraint, objective, none]}
    market: Market and data period  # free text: label only
  appraisal:                        # answered yes / no / unclear
    Q1: Out-of-sample test separated in time?
    Q2: Transaction costs included?
    Q3: Simple benchmark (1/N or buy-and-hold)?
  check_share: 0.2                  # share checked by the second reviewer (full text, extraction)
  calibration: 50                   # first records screened jointly before independent screening
  seed: 2026                        # order of the blinded worksheets and check samples
```

| Key | Default | Meaning | Used by |
|----|----|----|----|
| `reasons` | E1-E7 above | code: label; the codes are the drop-down list of the `reason` columns; the labels appear in the PRISMA diagram | [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md), [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md), [`sr_fulltext_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_apply.md), [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md) |
| `extraction` | none | field: label, or field: {label, options}; options become a drop-down list | [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md), [`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md) |
| `appraisal` | none | item: question; answers yes / no / unclear | [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md), [`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md) |
| `check_share` | 0.2 | share (0-1) of records assessed again by the second reviewer; the sample is drawn once and kept | [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md), [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md) |
| `calibration` | 50 | number of records, at the top of the blinded worksheets, marked for joint calibration; kappa is reported on them separately | [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md), [`sr_screen_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_collect.md) |
| `seed` | 2026 | seed of the random order and of the check samples | same |

Rules:

- Field and item names follow the search-name rule (letters, digits,
  `_`; first character a letter) and must be unique across `extraction`
  and `appraisal`; they become column names.
- Quote options that YAML would read as logical values:
  `options: ["no", reward, constraint]`.
- Codes in `reasons` can be renamed or added (`E8: retracted`), but
  should not change after screening has started: the worksheets store
  the codes, not the labels.
- Choose the reasons from the eligibility criteria of the protocol
  (PRISMA 2020 item 5), so that every exclusion at full text maps to one
  criterion (item 16b).
- The check sample is drawn once and kept in `*_check_sample.csv`;
  records added later (for example from citation searching) are sampled
  at the current `check_share`, and records already drawn are not drawn
  again.

Where the files go:

| Stage | Folder (under `output_dir`) | Files |
|----|----|----|
| Blinded screening | `prisma/blind/` | `screen_R1.xlsx`, `screen_R2.xlsx`, `screen_collected.csv`; `review_sheet.csv` in `prisma/` |
| Full text | `fulltext/` | `fulltext_R1.xlsx`, `fulltext_R2.xlsx`, `fulltext_check_sample.csv`, `fulltext_disagreements.csv`, `fulltext_counts.csv`, `fulltext_excluded.csv`, `included_studies.csv` |
| Extraction | `extraction/` | `codebook.csv`, `extraction_R1.xlsx`, `extraction_R2.xlsx`, `extraction.csv`, `discrepancies.csv` |
| Flow of the review | `review/` | `prisma_review_counts.csv`, `PRISMA2020_review_data.csv`, `prisma_review.html`, `.pdf`, `.png`, `.svg` |

## 12. Common YAML mistakes

| Symptom | Cause | Fix |
|----|----|----|
| `Cannot read … as YAML` | tab or uneven indentation | spaces only, two per level |
| label cut at `:` | `label: Vietnam: sentiment` | quote the label |
| `label: No` becomes `FALSE` | YAML reads `yes/no/on/off` as logical | `label: "No"` |
| broken regular expression | `\b` inside double quotes | single quotes `'\b…'` |
| `Unknown field(s) ignored` | misspelt section | compare with section 2 |
| `must be a date YYYY-MM-DD` | `2026-1-5` | `2026-01-05` |
| `Invalid search name(s)` | `-`, space, or leading digit | `B1_cpt` |
| `unknown search(es)` in `imports` | file mapped to a name that is not a search | use a block or intersection name |
| `review$reasons must map codes to labels` | reasons written as a list (`- not about finance`) | `E1: not about finance` |
| `Invalid field name(s) in review` | field name with `-`, space or a leading digit | `cpt_place`, `Q1` |
| `review$check_share must be between 0 and 1` | `check_share: 20` | `check_share: 0.2` |

## 13. Check, pilot and freeze

``` r

cfg <- sr_config("sysrev.yml")                       # 1. read and validate
cfg; cfg$searches[, c("qid", "role", "query")]
sr_translate(cfg$searches$query[1], "scopus", cfg)   # 2. strings as sent
sr_check_keys(cfg)                                   # 3. one request per database
sr_run("sysrev.yml", sources = "openalex")           # 4. free pilot with OpenAlex
sr_progress(cfg)                                     #    hits per string
```

Skim 20–30 titles per string in the pilot; narrow strings that return
many off-topic records, widen those that miss classics the authors know
must be there. Then: (1) set `to_date` if the period is to be fixed; (2)
commit `sysrev.yml` with its date — the evidence that the design came
before the results; (3) run every database with `sr_run("sysrev.yml")`.
WoS and Scopus have daily or weekly quotas: the run stops cleanly and
continues where it stopped the next day. Later, update with
`sr_update(cfg)` and the **same** file; the earlier round is archived
for comparison.

## 14. Reporting in the methods

| PRISMA 2020 item | From |
|----|----|
| 5 Eligibility criteria | `doc_types`, period, screening rule |
| 6 Information sources | `sources`, `imports`, dates (`\<prefix>PrDate…`) |
| 7 Search strategy | `blocks`, `intersections`, `doc_types`, dates: `tab_search.tex` |
| 8 Selection process | `screening` (rule verbatim + labels), overrides file, reviewers, kappa |
| 9 Data collection process | `review$check_share`: one reviewer extracts, a second checks a sample; `extraction/discrepancies.csv` |
| 10a-b Data items | `review$extraction`: `extraction/codebook.csv` |
| 11 Study risk of bias assessment | `review$appraisal` (answers yes / no / unclear) |
| 16a Study selection | [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md): `review/prisma_review_counts.csv` and diagram |
| 16b Excluded studies | `review$reasons`: `fulltext/fulltext_excluded.csv` |
| 24a Registration | `checklist`; the commit holding `sysrev.yml` can be cited |

Publish `sysrev.yml` as supplementary material: reviewers read the whole
design, and anyone with their own keys can download the same strings
again.

## References

Page, M. J., McKenzie, J. E., Bossuyt, P. M., et al. (2021). The PRISMA
2020 statement: an updated guideline for reporting systematic reviews.
*BMJ*, 372, n71. <https://doi.org/10.1136/bmj.n71>
