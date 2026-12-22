---
title: 'sysrevR: Reproducible multi-database literature searches, de-duplication and PRISMA 2020 reporting in R'
tags:
  - R
  - systematic review
  - bibliometrics
  - PRISMA 2020
  - OpenAlex
  - reproducibility
authors:
  - name: Dinh Khoi Phan
    orcid: 0000-0001-9097-1043
    affiliation: 1
  - name: Dang Tuyen Tran
    orcid: 0009-0000-1493-067X
    corresponding: true
    affiliation: 1
affiliations:
  - name: Can Tho University, Viet Nam
    index: 1
date: 24 December 2026
bibliography: paper.bib
---

<!-- DRAFT for the authors. JOSS requires at least six months of public development history before
submission (repository public since December 2026: earliest submission June 2027), evidence of research use,
and an AI usage disclosure written and confirmed by the authors. Word count target: 750-1750. -->

# Summary

Literature reviews in economics, finance and the social sciences increasingly search several
bibliographic databases, because each covers a different part of the literature [@visser2021; @martinmartin2021].
Doing so reproducibly is laborious: the same boolean search has to be rewritten in each database's syntax,
downloads stop at daily or weekly quotas, the records must be de-duplicated across databases, and every count
of the PRISMA 2020 flow diagram [@page2021] has to be traced back to the data. `sysrevR` is an R package that
does this bookkeeping. A review is declared once in a plain YAML file: the search blocks, optional
intersection searches, document types, period, screening rule and manuscript to check. `sysrevR` then
searches OpenAlex [@priem2022], Web of Science, Scopus and PubMed, reads records exported from any other
database, merges and de-duplicates them with documented rules, links every record to an OpenAlex work for
complete metadata, screens titles, and writes every number of a multi-database PRISMA 2020 flow, the diagram
[@haddaway2022], a filled-in PRISMA checklist, LaTeX macros and tables, bibliometric figures
[@aria2017], and checks of the manuscript's own citations.

# Statement of need

Reporting guidelines ask authors to give the full search strategy for each database, the dates of the
searches and the number of records at each step [@page2021; @rethlefsen2021]. In practice, multi-database
searches are run by hand in web interfaces, exported, combined in a reference manager and counted in a
spreadsheet. The counts cannot be regenerated when a reviewer asks for a change, and the rules used to remove
duplicates are rarely stated. The problem is acute for bibliometric work, where the corpus is the set the
searches return and a small change in de-duplication changes every downstream statistic.

`sysrevR` targets researchers who use systematic searches to position a study or to map a field, and
reviewers who want the numbers they report to be reproducible from a configuration file and a cache of
downloads. It was developed for a doctoral project in finance at Can Tho University, where the decision
to extend an OpenAlex-only bibliometric map to Web of Science and Scopus required rebuilding every
count of the paper; the package now does so in one call.

# State of the field

Several R packages cover parts of this workflow. `openalexR` [@aria2024], `rscopus` and `rentrez`
[@winter2017] are clients for single databases. `synthesisr` and ASySD [@hair2023] de-duplicate records
exported from several databases; `litsearchr` [@grames2019] helps build search strings; `revtools`
[@westgate2019] and `metagear` [@lajeunesse2016] support screening; `bibliometrix` [@aria2017] analyses a
corpus exported from one database; `PRISMA2020` [@haddaway2022] draws the flow diagram from counts entered by
the user. None of them keeps the search design, the downloads, the de-duplication and the PRISMA counts in
one reproducible chain across databases. `sysrevR` builds on these tools rather than replacing them: it uses
`PRISMA2020` to draw the diagram and `bibliometrix` for the bibliometric description, and it reads the
export formats that other tools write. Its contribution is the layer between them: one declared design,
resumable multi-database retrieval, explicit merge rules with OpenAlex as the metadata hub, and the complete
bookkeeping of a multi-database PRISMA flow.

# Software design

Four decisions shape the package. First, the configuration is data, not code: `sysrev.yml` is parsed and
validated but never evaluated, so it can be shared and archived with a paper, and API keys are kept apart in
the system keyring or environment variables. Second, the core boolean string is identical in every database;
`sysrevR` adds only the field and filter syntax of each database and records the exact string sent and its
date. Third, every download is a resumable state saved after each page, because institutional quotas
(for example 50 Web of Science requests per day on a trial key) routinely stop a search; running the same
command again continues where it stopped. Fourth, de-duplication follows fixed, reported rules: within a
database by record identifier; across databases by DOI and, when a DOI is missing, by normalised title and
publication year; each merged record is then linked to its OpenAlex work (existing record, DOI or
near-identical title), so that references and citation counts come from one open source. Records that
cannot be linked are reported as "not retrieved", which is the PRISMA category they belong to.

Around this core, the screening step combines a declared title rule with reviewers' decisions recorded in a
worksheet, with agreement measured by Cohen's kappa [@cohen1960]; `sr_update()` re-runs the design months
later and reports new and vanished records for living reviews; and `sr_audit()`, `sr_coverage()` and
`sr_cocitation()` check a LaTeX or Word manuscript against its reference list and against the most cited
works and co-citation clusters of the corpus. Raw Web of Science and Scopus records never leave the local
cache, in line with the providers' terms. The package ships an offline example project, so that every step
can be tested and taught without keys; the four web APIs are tested with mocked responses.

# Research impact statement

`sysrevR` was extracted from, and validated against, the bibliometric analysis of an empirical finance
paper by the authors on sentiment-dependent prospect theory in reinforcement-learning portfolios, which
merges 10,178 records from OpenAlex, Web of Science and Scopus into a corpus of 5,839 works. Run on the same
downloads, the package reproduces that analysis number for number: 45 of 45 merge and PRISMA counts, 46 of
46 descriptive statistics and LaTeX macros, and 20 of 20 citation-audit results; the validation scripts are
distributed with the package (`inst/validation/`). It is used for the literature reviews of the corresponding
author's doctoral dissertation at Can Tho University. [Authors: update with publications, preprints and
external users at the time of submission.]

# AI usage disclosure

[Authors: write and confirm this statement. A factual draft follows.] The package code, tests,
documentation and a first draft of this paper were written with substantial assistance from a generative
AI assistant (Anthropic Claude, used through the Claude desktop application, December 2026), working on the
authors' instructions and on the authors' earlier analysis scripts. The authors specified the research use,
the search design and the de-duplication and screening rules; ran every test, R CMD check and validation on
their own computers; compared all results with their independent analysis; and reviewed and edited the code
and text. The authors take full responsibility for the software and this paper.

# Acknowledgements

We thank Can Tho University for supporting the doctoral research from which this package grew.
[Authors: add funding details and the sponsor's role, if any.]

# References
