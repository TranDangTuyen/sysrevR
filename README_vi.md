# sysrevR 1.3.1 (tiếng Việt)

*English:
[README.md](https://trandangtuyen.github.io/sysrevR/README.md).*

Gói R chạy **cùng một thiết kế tìm kiếm ghi trước** trên OpenAlex, Web
of Science (Starter API), Scopus (Search API) và PubMed (E-utilities),
nhận thêm bản ghi xuất từ cơ sở dữ liệu khác (RIS, BibTeX, CSV), gộp kết
quả theo quy tắc bỏ trùng công bố trước, nối mọi bản ghi với OpenAlex để
có siêu dữ liệu đầy đủ, sàng lọc tiêu đề theo quy tắc khai báo + quyết
định đọc tay, và xuất **mọi con số của sơ đồ PRISMA 2020 nhiều cơ sở dữ
liệu** (vẽ bằng gói PRISMA2020).

Tác giả: Phan Đình Khôi (ORCID 0000-0001-9097-1043), Trần Đăng Tuyên
(người duy trì; ORCID 0009-0000-1493-067X) — Trường Đại học Cần Thơ.
Trích dẫn: `citation("sysrevR")`.

*English summary below.*

## Cài đặt (R ≥ 4.1)

``` r

install.packages("remotes")
remotes::install_github("TranDangTuyen/sysrevR")
# tuỳ chọn: bibliometrix (Bảng 1, F09), ggplot2 (hình), PRISMA2020 + rsvg (sơ đồ PRISMA), keyring (lưu khoá)
install.packages(c("bibliometrix", "ggplot2", "PRISMA2020", "rsvg", "keyring"))
```

## Dùng

``` r

library(sysrevR)
sr_init("~/NghienCuu/luoc_khao_moi", language = "vi")  # tạo sysrev.yml mẫu (có chú thích)
sr_set_key("scopus")     # hỏi khoá bằng ô nhập ẩn, lưu vào Keychain của macOS — chỉ làm 1 lần
sr_set_key("wos")
sr_set_key("openalex")
sr_run("~/NghienCuu/luoc_khao_moi/sysrev.yml")
```

Đã có tệp khoá dạng cũ (`# Khoá Scopus` / khoá / `# Khoá OpenAlex` / …)?
Chuyển một lần rồi xoá tệp:

``` r

sr_import_keys("~/.../ELSEVIER_API_KEY.txt")
```

Từng bước riêng:
[`sr_config()`](https://trandangtuyen.github.io/sysrevR/reference/sr_config.md),
[`sr_check_keys()`](https://trandangtuyen.github.io/sysrevR/reference/sr_check_keys.md),
[`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md),
[`sr_progress()`](https://trandangtuyen.github.io/sysrevR/reference/sr_progress.md),
[`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md),
[`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md),
[`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md),
[`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md),
[`sr_prisma()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma.md),
[`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md),
[`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md),
[`sr_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_report.md).

Mới ở v1.2 — báo cáo mẫu bibliometrix (bộ hình 1a–6c):

``` r

cfg <- sr_config("~/NghienCuu/luoc_khao_moi/sysrev.yml")
sr_biblio_report(cfg, corpus = "kept")                    # nhanh: các bản ghi giao đã giữ sau sàng lọc
r <- sr_biblio_report(cfg, corpus = c("all", "blocks"))   # toàn corpus + từng khối truy vấn
r$corpora                                                 # số tài liệu và số tệp của mỗi corpus
sr_run("~/NghienCuu/luoc_khao_moi/sysrev.yml", steps = c("biblio", "figures", "latex", "report"))
```

Kết quả ở `biblio/report/<corpus>/` (`ALL`, `KEPT`, mỗi khối một thư
mục), theo sáu mục của báo cáo mẫu (Aria & Cuccurullo): 1 mô tả
(`1_summary.txt`, 1a–1e, `1f_most_cited_references.csv`); 2 đồng trích
dẫn tài liệu và tạp chí (2a, 2b); 3 historiograph; 4 đồng xuất hiện từ
khoá và MCA (4a, 4b); 5 bản đồ chủ đề; 6 hợp tác tác giả, cơ sở, quốc
gia (6a–6c). 2.000 tài liệu được trích nhiều nhất được gắn nhãn “TÁC
GIẢ, NĂM, NGUỒN” (từ corpus hoặc OpenAlex, có bộ nhớ đệm). Corpus dưới
100 tài liệu dùng ngưỡng nới, ghi trong `log.txt`. Bản ghi chỉ có ở
WoS/Scopus (không nối được OpenAlex) không vào báo cáo. Không nằm trong
các bước mặc định của
[`sr_run()`](https://trandangtuyen.github.io/sysrevR/reference/sr_run.md)
vì chạy lâu với corpus lớn.

Mới ở v0.3:

``` r

f <- sr_example()                      # dự án mẫu chạy offline (dữ liệu bịa, không cần khoá)
cfg <- sr_config(f); m <- sr_merge(cfg); s <- sr_screen(m, cfg)
w <- sr_screen_sheet(s, cfg)           # phiếu đọc tiêu đề cho tác giả: cột decision_R1, decision_R2
# ... hai người đọc điền 1 (giữ) / 0 (loại) trong review_sheet.csv ...
sr_screen_agreement(attr(w, "file"))   # kappa Cohen
sr_screen_apply(cfg)                   # ghi quyết định đã thống nhất vào screening_overrides.csv
a <- sr_audit(cfg)                     # kiểm tra trích dẫn bản thảo A1–A13 (mục manuscripts: trong sysrev.yml)
cv <- sr_coverage(cfg, a[[1]], m, s)   # các công trình được trích nhiều nhất của corpus đã có trong bài chưa?
w <- sr_cite_sheet(cfg, top_x = c(X_cpt_rl = Inf, default = 20))   # phiếu chọn tài liệu nên trích thêm (.xlsx)
r <- sr_cite_apply(cfg)                 # mục BibTeX cho các dòng decision = cite (cite_new.bib)
ck <- sr_checklist(cfg)                # bảng kiểm PRISMA 2020 (md, csv, docx)
vignette("sysrevR")                    # hướng dẫn đầy đủ
```

Mới ở v1.0:

``` r

# PubMed: thêm "pubmed" vào sources: trong sysrev.yml (khoá NCBI tuỳ chọn: sr_set_key("pubmed"))
# Bản ghi xuất từ cơ sở dữ liệu khác (EBSCO, ProQuest, Dimensions...): mục imports: trong sysrev.yml
#   imports:
#     ebsco:
#       label: EBSCOhost Business Source Complete
#       date: 2027-01-15            # ngày xuất dữ liệu
#       files: {B1_cpt: ebsco_B1.ris, B2_sentiment: ebsco_B2.ris}
sr_import("ebsco_B1.ris", "ebsco")     # xem trước bản ghi sẽ được đọc
sr_export(cfg, "corpus", "ris")        # xuất corpus sang Zotero/EndNote (RIS) hoặc "bib", "csv"
```

Mới ở v0.4:

``` r

a <- sr_audit("bai_bao.docx")          # bản thảo Word: trích dẫn Zotero/Mendeley/EndNote + gõ tay (cần xml2)
cc <- sr_cocitation(cfg, audit = a)    # cụm đồng trích dẫn của lĩnh vực; bài đã phủ cụm nào (cần igraph)
u <- sr_update(cfg, to_date = "today") # chạy lại cùng thiết kế sau vài tháng: bản ghi mới / mất, nhật ký 24c
vignette("sysrevR-vi")                 # hướng dẫn tiếng Việt
vignette("sysrev-yml-vi")              # thiết kế tệp sysrev.yml từng mục
```

| Việc | Nơi lưu |
|----|----|
| Thiết kế tìm kiếm, bộ lọc, quy tắc gộp | `sysrev.yml` (văn bản, chia sẻ/nộp kèm bài được) |
| Khoá API | Keychain/keyring của hệ điều hành, hoặc `~/.Renviron`, hoặc `.env` — **không** nằm trong `sysrev.yml` |
| Dữ liệu thô của từng chuỗi tìm kiếm (tải tiếp được khi hết hạn mức) | `sysrev_cache/` — chỉ trên máy này |
| Kết quả theo tổ hợp nguồn | `sysrev_output/<openalex_wos_scopus>/` gồm `merge/`, `biblio/`, `prisma/` (số liệu, phiếu đọc, bảng kiểm), `figures/` (F01–F11), `latex/` (macro + bảng), `audit/`, `coverage/`, `REPORT.md` |

## Quy tắc (ghi trước, giống bộ script của paper8)

1.  Trong mỗi nguồn: một dòng cho mỗi mã bản ghi (W / UT / EID).
2.  Giữa các nguồn: khớp DOI chuẩn hoá; nếu một bên thiếu DOI thì khớp
    tiêu đề chuẩn hoá (≥ 20 ký tự) và năm lệch ≤ 1.
3.  Làm giàu: (a) đã có bản ghi OpenAlex trong nhóm, (b) tra DOI, (c)
    tra tiêu đề (tương đồng ≥ 0,95, năm lệch ≤ 1).
4.  Nhóm không nối được với OpenAlex = “Reports not retrieved” trong
    PRISMA.

Dữ liệu thô của Clarivate/Elsevier chỉ lưu cục bộ, không phân phối lại
(điều khoản nhà cung cấp).

## Kiểm định v0.1 bằng dữ liệu paper8

``` r

LEGACY <- "<thư mục 03_Bibliometrix_Luoc_khao của paper8>"
source(system.file("validation", "tai_lap_paper8.R", package = "sysrevR"))
```

Script dựng lại cache từ dữ liệu OpenAlex + Scopus đã tải, gộp bằng
sysrevR và so từng con số với `luong_gop.csv` / `prisma_counts.csv` của
bộ script cũ. Mục tiêu: mọi dòng `khop = TRUE`.

Kiểm định v0.2 (Bảng 1, macro, hình) — cần `bibliometrix` và `ggplot2`:

``` r

source(system.file("validation", "tai_lap_paper8_v02.R", package = "sysrevR"))
```

Kiểm định v0.3 (kiểm tra trích dẫn so với Phần A; cần mạng tới
OpenAlex):

``` r

source(system.file("validation", "tai_lap_paper8_v03.R", package = "sysrevR"))
```

## Lộ trình

- v0.1 — cấu hình yml, khoá, tìm 3 nguồn, gộp, sàng lọc, PRISMA, báo cáo
  ngắn. **Xong (45/45 khớp paper8).**
- v0.2 —
  [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md)
  (bibliometrix),
  [`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md)
  F01–F11,
  [`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md)
  macro + bảng. **Xong (46/46 khớp Phần D paper8).**
- v1.2 —
  [`sr_biblio_report()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio_report.md):
  báo cáo mẫu bibliometrix (Aria và Cuccurullo, 2017), sáu mục, bộ hình
  1a–6c cho toàn corpus (`"all"`), các bản ghi giao đã giữ (`"kept"`) và
  từng khối (`"blocks"`); kết quả ở `biblio/report/<corpus>/`.
- v0.2.1 — câu thông báo tiếng Việt chuyển ra `inst/i18n/vi.json`; mã R
  chỉ còn ký tự ASCII (yêu cầu của CRAN). **Xong.**
- v0.3 — phiếu đọc tiêu đề cho tác giả + kappa Cohen,
  [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md)
  (A1–A13),
  [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md),
  [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md)
  (PRISMA 2020),
  [`sr_example()`](https://trandangtuyen.github.io/sysrevR/reference/sr_example.md),
  vignette. **Xong (R CMD check 0 lỗi/0 note; 20/20 khớp Phần A
  paper8).**
- v0.4 — bản thảo .docx (Zotero/Mendeley/EndNote + gõ tay),
  [`sr_cocitation()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cocitation.md)
  (C3),
  [`sr_update()`](https://trandangtuyen.github.io/sysrevR/reference/sr_update.md)
  (cập nhật định kỳ), vignette tiếng Việt. **Xong (test 207/207; R CMD
  check –as-cran không lỗi, không cảnh báo).**
- v1.1 —
  [`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md)
  (phiếu chọn tài liệu nên trích thêm, .xlsx có ô chọn) và
  [`sr_cite_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_apply.md)
  (mục BibTeX cho các tài liệu được chọn). Chỉ đưa lên GitHub.
- v1.0 — PubMed,
  [`sr_import()`](https://trandangtuyen.github.io/sysrevR/reference/sr_import.md)/[`sr_export()`](https://trandangtuyen.github.io/sysrevR/reference/sr_export.md),
  test HTTP giả lập cho 4 nguồn, README tiếng Anh, pkgdown,
  CONTRIBUTING, codemeta, bản thảo bài JOSS. Nộp CRAN sau khi 0.2.1 được
  nhận.
- v1.3 — tổng quan hệ thống đầy đủ:
  [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md)/[`sr_screen_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_collect.md)
  (sàng lọc mù hai người đọc, kappa),
  [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md)/[`sr_fulltext_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_apply.md)
  (toàn văn, mẫu kiểm),
  [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md)/[`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md)
  (trích xuất, đánh giá chất lượng),
  [`sr_snowball()`](https://trandangtuyen.github.io/sysrevR/reference/sr_snowball.md)
  (tìm theo trích dẫn),
  [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md)
  (luồng PRISMA của tổng quan); mục `review:` trong `sysrev.yml`. Chỉ
  đưa lên GitHub.
- v1.3.1 — hoàn thiện hướng dẫn
  [`vignette("sysrevR")`](https://trandangtuyen.github.io/sysrevR/articles/sysrevR.md)
  và
  [`vignette("sysrev-yml")`](https://trandangtuyen.github.io/sysrevR/articles/sysrev-yml.md)
  (cả bản tiếng Việt) cho tổng quan đầy đủ; tiêu đề và
  `citation("sysrevR")` theo phạm vi mới; thêm `CITATION.cff`.

------------------------------------------------------------------------

## English summary

sysrevR runs one pre-registered boolean search design in OpenAlex, Web
of Science (Starter API) and Scopus (Search API) with resumable,
quota-aware caches; merges the hits with documented rules (record ID,
DOI, normalised title + year); links every merged record to an OpenAlex
work; screens titles with a declared rule plus hand decisions; and
reports every count of a multi-database PRISMA 2020 flow, drawn with the
PRISMA2020 package. Searches live in a plain YAML file that can be
archived with the paper; API keys live in the system keyring or
environment variables, never in the configuration. Install with
`remotes::install_github("TranDangTuyen/sysrevR")`. Related packages:
synthesisr / ASySD (de-duplication of exported files), LitFetchR (saved
searches in WoS, Scopus and PubMed), openalexR and rscopus
(single-source clients), bibliometrix (analysis), PRISMA2020 (diagrams).
sysrevR adds OpenAlex as the enrichment hub, pre-registered merge rules
and the complete multi-database PRISMA bookkeeping. Version 0.3 adds a
reviewers’ worksheet with Cohen’s kappa, a citation audit of LaTeX
manuscripts, coverage of the field by the manuscript’s references, a
PRISMA 2020 checklist filled in from the run, and an offline example
project used by the vignette. Version 0.4 reads Word manuscripts
(Zotero, Mendeley, EndNote fields and typed citations), maps co-citation
clusters of the field, updates the searches with the same design (living
review), and adds a Vietnamese vignette.
