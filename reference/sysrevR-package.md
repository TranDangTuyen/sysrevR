# sysrevR: multi-database systematic reviews and bibliometric maps

Typical use:

1.  \`sr_init("my_review")\` writes a commented \`sysrev.yml\`;

2.  \`sr_set_key("scopus")\`, \`sr_set_key("wos")\`,
    \`sr_set_key("openalex")\` store keys once per computer (or
    \`sr_import_keys("old_keys.txt")\`);

3.  \`sr_run("my_review/sysrev.yml")\` searches, merges, screens and
    writes the PRISMA flow.

Each stage is also a function: \[sr_config()\], \[sr_check_keys()\],
\[sr_search()\], \[sr_progress()\], \[sr_records()\], \[sr_merge()\],
\[sr_screen()\], \[sr_biblio()\], \[sr_biblio_report()\],
\[sr_prisma()\], \[sr_figures()\], \[sr_latex()\], \[sr_report()\].

For a full systematic review: \[sr_screen_blind()\] and
\[sr_screen_collect()\] (blinded title/abstract screening by two
reviewers, Cohen's kappa), \[sr_fulltext_sheet()\] and
\[sr_fulltext_apply()\] (full text), \[sr_extract_sheet()\] and
\[sr_extract_collect()\] (extraction and appraisal), \[sr_snowball()\]
(citation searching) and \[sr_prisma_review()\] (PRISMA 2020 flow of the
review).

Guides: \`vignette("sysrevR")\` (workflow) and
\`vignette("sysrev-yml")\` (every field of sysrev.yml); Vietnamese
versions \`vignette("sysrevR-vi")\` and \`vignette("sysrev-yml-vi")\`.
Cite with \`citation("sysrevR")\`.

## Details

Set \`options(sysrevR.lang = "vi")\` (or \`language: vi\` in sysrev.yml)
for Vietnamese messages.

## See also

Useful links:

- <https://github.com/TranDangTuyen/sysrevR>

- Report bugs at <https://github.com/TranDangTuyen/sysrevR/issues>

## Author

**Maintainer**: Dang Tuyen Tran <tuyenp1525004@gstudent.ctu.edu.vn>
([ORCID](https://orcid.org/0009-0000-1493-067X)) \[copyright holder\]

Authors:

- Dang Tuyen Tran <tuyenp1525004@gstudent.ctu.edu.vn>
  ([ORCID](https://orcid.org/0009-0000-1493-067X)) \[copyright holder\]

- Dinh Khoi Phan <pdkhoi@ctu.edu.vn>
  ([ORCID](https://orcid.org/0000-0001-9097-1043)) \[thesis advisor\]

Other contributors:

- Can Tho University \[copyright holder, funder\]
