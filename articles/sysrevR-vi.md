# Từ chuỗi tìm kiếm đến báo cáo PRISMA 2020 với sysrevR

sysrevR chạy **một thiết kế tìm kiếm ghi trước** trên OpenAlex, Web of
Science và Scopus; gộp và bỏ trùng bản ghi theo quy tắc công bố trước;
sàng lọc tiêu đề; và xuất mọi con số của sơ đồ PRISMA 2020 nhiều cơ sở
dữ liệu (Page và cộng sự, 2021). Hướng dẫn này dùng một dự án mẫu có sẵn
dữ liệu đã tải, nên mọi bước chạy được khi không có mạng và không cần
khoá API. Các bản ghi trong dự án mẫu là dữ liệu bịa để minh hoạ.

Muốn xem thông báo của gói bằng tiếng Việt, đặt `language: vi` trong
`sysrev.yml` hoặc `options(sysrevR.lang = "vi")`.

## 1. Dự án

Một dự án là một thư mục có tệp `sysrev.yml`.
[`sr_init()`](https://trandangtuyen.github.io/sysrevR/reference/sr_init.md)
tạo tệp mẫu có chú thích;
[`sr_example()`](https://trandangtuyen.github.io/sysrevR/reference/sr_example.md)
chép dự án mẫu vào một thư mục tạm.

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
#>   output:    /tmp/Rtmpt67iN8/sysrevR_example_1f5a2ed47429/sysrev_output/openalex_wos_scopus
cfg$searches[, c("qid", "role", "query")]
#>           qid         role                                              query
#> 1    B1_cpt_1        block                    "prospect theory" AND portfolio
#> 2   B2_sent_1        block           "investor sentiment" AND "stock returns"
#> 3     B3_rl_1        block             "reinforcement learning" AND portfolio
#> 4  X_cpt_rl_1 intersection     "prospect theory" AND "reinforcement learning"
#> 5 X_sent_rl_1 intersection sentiment AND "reinforcement learning" AND trading
```

Chuỗi boolean lõi giống nhau ở mọi cơ sở dữ liệu; gói tự thêm cú pháp
trường và bộ lọc:

``` r

q <- cfg$searches$query[1]
sr_translate(q, "wos", cfg)
#> [1] "TS=(\"prospect theory\" AND portfolio) AND DT=(\"Article\" OR \"Proceedings Paper\")"
sr_translate(q, "scopus", cfg)
#> [1] "TITLE-ABS-KEY(\"prospect theory\" AND portfolio) AND DOCTYPE(ar OR cp) AND PUBYEAR > 1989"
```

Với dự án thật:
[`sr_set_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_set_key.md)
lưu khoá API một lần; `sr_search(cfg)` tải mọi chuỗi và tải tiếp từ chỗ
dừng khi hết hạn mức. Ở đây dữ liệu đã có sẵn trong bộ nhớ đệm.

## 2. Gộp và bỏ trùng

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

Trùng được loại trước trong từng cơ sở dữ liệu (một bản ghi do nhiều
chuỗi trả về), rồi giữa các cơ sở dữ liệu (DOI; bản ghi thiếu DOI thì so
tiêu đề chuẩn hoá và năm). Mỗi bản ghi gộp được nối với tác phẩm
OpenAlex để có siêu dữ liệu đầy đủ; bản ghi không nối được là “không
truy xuất được”.

## 3. Sàng lọc tiêu đề và phần đọc của tác giả

Các chuỗi giao đo mức gặp nhau của các nhánh tài liệu. Kết quả của chúng
được sàng lọc bằng quy tắc tiêu đề khai báo trước cộng quyết định đọc
tay:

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

Bản ghi chỉ có ngoài OpenAlex, và tiêu đề khớp cả mẫu giữ lẫn mẫu loại,
vẫn cần người đọc (PRISMA 2020 mục 8).
[`sr_screen_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_sheet.md)
tạo phiếu đọc, mỗi người đọc một cột quyết định; ghi lại phiếu không xoá
quyết định đã điền.

``` r

w <- sr_screen_sheet(s, cfg)
w[, c("title", "rule_decision", "conflict")]
#>                                                               title rule_decision conflict
#> 1 Prospect-theoretic reinforcement learning for electricity trading             0        1
#> 2 Sentiment-aware reinforcement learning for traffic signal control             0        0
#> 3    LOSS-AVERSE AGENTS AND REINFORCEMENT LEARNING IN STOCK MARKETS             1        0
```

Hai người đọc mở `review_sheet.csv` bằng Excel và điền 1 (giữ) hoặc 0
(loại). Ở đây ta giả lập hai người đọc bất đồng ở một tiêu đề:

``` r

w$decision_R1 <- c("0", "0", "1")
w$decision_R2 <- c("1", "0", "1")
utils::write.csv(w, attr(w, "file"), row.names = FALSE)
sr_screen_agreement(attr(w, "file"))
#> Agreement R1 vs R2: 3 records decided by both, 2 agree (66.7%), Cohen's kappa = 0.40
#>   1 disagreements: fill `final` in the worksheet
```

Quyết định đã thống nhất được ghi vào tệp quyết định tay; trường hợp bất
đồng chờ cột `final`:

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

## 4. Số liệu và bảng kiểm PRISMA 2020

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

Khi đã cài gói ‘PRISMA2020’, `draw = TRUE` vẽ thêm sơ đồ.
[`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md)
điền các mục suy ra được từ cấu hình và số liệu, đánh dấu các mục không
áp dụng cho bản đồ trắc lượng, phần còn lại để tác giả điền (hoặc ghi
sẵn trong mục `checklist:` của `sysrev.yml`):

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

## 5. Kiểm tra trích dẫn của bản thảo LaTeX

Mục `manuscripts:` của `sysrev.yml` khai báo tệp `.tex` và `.bib`.
[`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md)
chạy mười ba phép kiểm tra A1–A13; với `check_doi = TRUE` gói còn đối
chiếu từng DOI với OpenAlex.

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

## 6. Bản thảo Word

Gói đọc được tệp `.docx` (cần gói ‘xml2’): trích dẫn chèn bằng Zotero,
Mendeley hoặc EndNote được lấy từ trường (field) của phần mềm; trích dẫn
gõ tay như “(Smith, 2016)” hay “Brook and Ek (2006)” được ghép với danh
mục tài liệu tham khảo theo tác giả đầu và năm. Danh mục là trường
bibliography của phần mềm quản lý, hoặc các đoạn sau tiêu đề
“References” / “Tài liệu tham khảo”.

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

## 7. Độ phủ lĩnh vực

Các công trình được corpus trích nhiều nhất, và được chính corpus trích
nhiều nhất, đã có trong danh mục tài liệu tham khảo của bài chưa?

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

Danh sách “chưa trích” là gợi ý để tác giả cân nhắc, không phải lỗi.

## 8. Cụm đồng trích dẫn

Hai tài liệu được đồng trích khi một bài trong corpus trích cả hai. Các
cụm của những tài liệu được trích nhiều nhất cho thấy các nhánh của lĩnh
vực; kèm kết quả kiểm tra trích dẫn, mỗi cụm cho biết bài đã trích bao
nhiêu tài liệu của cụm đó.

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

Báo cáo mẫu bibliometrix (Aria và Cuccurullo 2022) – hình mô tả 1a–1f,
đồng trích dẫn tài liệu và tạp chí, historiograph, đồng xuất hiện từ
khoá và MCA, bản đồ chủ đề, hợp tác tác giả, cơ sở và quốc gia – do
[`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md)
ghi cho toàn corpus, các bản ghi giao đã giữ và (nếu yêu cầu) từng khối,
ở `biblio/report/<corpus>/`. Hàm cần gói ‘bibliometrix’ và chạy chậm với
corpus lớn nên không nằm trong các bước mặc định của
[`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md).

``` r

r <- sr_biblio_report(cfg, corpus = c("all", "kept"))   # hoặc sr_run(path, steps = c(..., "report"))
r$corpora
```

**Tổng quan hệ thống đầy đủ (1.3.0).** Khi các truy vấn giao là tập bằng
chứng của một tổng quan hệ thống, mỗi người đọc sàng lọc tiêu đề và tóm
tắt trên phiếu mù riêng; quyết định được gộp (kappa Cohen) và áp dụng
như trên; tiếp theo là đánh giá toàn văn, trích xuất và đánh giá chất
lượng trên các phiếu khai báo ở mục `review:` của `sysrev.yml`, và
[`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md)
vẽ luồng PRISMA của tổng quan.

``` r

sr_screen_blind(s, cfg)                     # prisma/blind/screen_R1.xlsx, screen_R2.xlsx
sr_screen_collect(cfg, s); sr_screen_apply(cfg)
sr_fulltext_sheet(cfg); sr_fulltext_apply(cfg)
sr_extract_sheet(cfg); sr_extract_collect(cfg)
cand <- sr_snowball(cfg); sr_screen_blind(cand, cfg, name = "snowball")
sr_prisma_review(cfg)
```

## 9. Cập nhật tìm kiếm

Vài tháng sau, `sr_update(cfg)` chạy lại đúng thiết kế cũ: lưu bản tải
trước vào thư mục `rounds/`, tải tiếp qua nhiều ngày nếu hết hạn mức,
rồi báo bản ghi mới, bản ghi không còn được trả về và bản ghi giao mới
cần sàng lọc; đợt cập nhật được ghi vào nhật ký để điền PRISMA mục 24c.

``` r

u <- sr_update(cfg, to_date = "today")
u$new_records
w <- sr_screen_sheet(u$screening, cfg, ids = u$new_intersection$id)
```

## 10. PubMed, cơ sở dữ liệu khác và phần mềm quản lý tài liệu

PubMed là nguồn tìm kiếm thứ tư: thêm `pubmed` vào `sources:`; mỗi từ
của chuỗi lõi được gắn `[tiab]` và loại tài liệu chuyển thành loại ấn
phẩm `[pt]`. Cơ sở dữ liệu không có API (EBSCOhost, ProQuest,
Dimensions…) đi vào cùng quy trình qua tệp xuất khai báo ở mục
`imports:`, mỗi chuỗi tìm kiếm một tệp;
[`sr_import()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import.md)
cho xem trước những gì sẽ được đọc:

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
    date: 2027-01-15          # ngày xuất dữ liệu
    files: {B1_cpt: ebsco_B1.ris}
```

Xuất bản ghi sang Zotero, EndNote (RIS) hoặc BibTeX bằng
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

## 11. Một lệnh cho cả quy trình

`sr_run("sysrev.yml")` chạy nối tiếp: tìm, gộp, sàng lọc, mô tả trắc
lượng (cần ‘bibliometrix’), số liệu và sơ đồ PRISMA, hình (cần
‘ggplot2’), macro và bảng LaTeX, kiểm tra trích dẫn, độ phủ, cụm đồng
trích dẫn, bảng kiểm và báo cáo ngắn. Dữ liệu thô của Web of Science và
Scopus chỉ nằm trong bộ nhớ đệm trên máy: điều khoản của nhà cung cấp
không cho phân phối lại.

## Tài liệu tham khảo

Page MJ, McKenzie JE, Bossuyt PM, et al. (2021). The PRISMA 2020
statement: an updated guideline for reporting systematic reviews. *BMJ*
372:n71. <doi:10.1136/bmj.n71>

Haddaway NR, Page MJ, Pritchard CC, McGuinness LA (2022). PRISMA2020: An
R package and Shiny app for producing PRISMA 2020-compliant flow
diagrams. *Campbell Systematic Reviews* 18:e1230. <doi:10.1002/cl2.1230>

Cohen J (1960). A coefficient of agreement for nominal scales.
*Educational and Psychological Measurement* 20(1):37-46.
<doi:10.1177/001316446002000104>
