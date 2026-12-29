# Thiết kế tệp sysrev.yml: hướng dẫn đầy đủ

`sysrev.yml` là **bản thiết kế tìm kiếm ghi trước** của một dự án. Mọi
hàm của sysrevR đọc tệp này: tìm kiếm ở đâu, bằng chuỗi nào, trong thời
kỳ nào, loại tài liệu nào, gộp và bỏ trùng theo quy tắc nào, sàng lọc
tiêu đề ra sao, và xuất số liệu cho bản thảo nào. Tệp được viết xong và
đóng băng trước khi xem kết quả, nên nó đóng vai trò protocol của phần
tìm kiếm (PRISMA 2020, mục 5–8; Page và cộng sự, 2021). Bản thảo, bảng
PRISMA và mọi con số đều lấy từ tệp này cộng với dữ liệu đã tải.

Ba nguyên tắc:

1.  **Tệp là dữ liệu, không phải code.** sysrevR đọc YAML với
    `eval.expr = FALSE`, kiểm tra từng trường và không chạy lệnh nào ghi
    trong tệp. Nhận tệp của người khác không có rủi ro thực thi.
2.  **Không có khoá API trong tệp.** Khoá được lưu riêng bằng
    [`sr_set_key()`](https://trandangtuyen.github.io/sysrevR/reference/sr_set_key.md)
    (trong kho mật khẩu của hệ điều hành) hoặc biến môi trường. Nhờ đó
    có thể nộp tệp kèm bài báo để người khác tái lập.
3.  **Thiết kế trước, dữ liệu sau.** Một chuỗi tìm kiếm đã tải không
    được sửa âm thầm. Nếu sửa chuỗi trong tệp, sysrevR dừng và yêu cầu
    đặt tên tìm kiếm mới hoặc tải lại có chủ ý (mục 4.5).

## 1. Thiết kế trên giấy trước khi viết YAML

Nên trả lời bảy câu hỏi sau, theo thứ tự, rồi mới mở tệp.

| Bước | Câu hỏi | Ghi vào mục |
|----|----|----|
| 1 | Bài viết cần định vị giữa những mạch tài liệu nào? | `blocks` |
| 2 | Các mạch giao nhau ở đâu, và câu hỏi nghiên cứu nằm ở giao điểm nào? | `intersections` |
| 3 | Tìm ở cơ sở dữ liệu nào, từ năm nào? | `sources`, `from_date`, `to_date` |
| 4 | Loại tài liệu nào được tính? | `doc_types` |
| 5 | Tiêu đề thế nào thì được giữ ở các tìm kiếm giao? | `screening` |
| 6 | Kết quả đi vào bản thảo nào, dưới dạng gì? | `latex`, `manuscripts`, `biblio` |
| 7 | Phần nào của bảng kiểm PRISMA cần tác giả tự viết? | `checklist` |
| 8 | Với tổng quan hệ thống đầy đủ: lý do loại nào, trích xuất dữ liệu gì, câu hỏi đánh giá chất lượng nào? | `review` |

**Khối (block)** là một mạch tài liệu: hợp của các khối, sau khi bỏ
trùng, là tập tài liệu (corpus) được mô tả. Mỗi khối nên tương ứng với
một lý thuyết, một phương pháp hay một bối cảnh mà bài viết dựa vào. Ba
đến sáu khối là đủ cho một bài báo. Một bản ghi có thể thuộc nhiều khối.

**Tìm kiếm giao (intersection)** đo mức độ các mạch đã gặp nhau. Kết quả
của tìm kiếm giao được sàng lọc theo tiêu đề và báo cáo riêng (số tìm
thấy, số giữ, số loại kèm lý do). Câu hỏi nghiên cứu thường nằm ở một
giao điểm còn ít bài. Ví dụ ở paper8: chỉ 2 bài giao cả ba mạch (lý
thuyết triển vọng × tâm lý nhà đầu tư × học tăng cường).

Tìm kiếm giao không làm thay đổi corpus. Corpus chỉ là hợp của các khối.

## 2. Cấu trúc tệp

| Mục | Bắt buộc | Mặc định | Dùng bởi |
|----|----|----|----|
| `project` | có | — | mọi hàm (tên dự án, tiêu đề báo cáo) |
| `title`, `language` | không | `""`, theo `options(sysrevR.lang)` | báo cáo, thông báo |
| `sources` | không | `openalex` | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md) |
| `from_date`, `to_date` | không | `1900-01-01`, ngày tải | [`sr_translate()`](https://trandangtuyen.github.io/sysrevR/reference/sr_translate.md), [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md) |
| `output_dir`, `cache_dir` | không | `sysrev_output`, `sysrev_cache` | mọi hàm |
| `doc_types` | không | `article` | [`sr_translate()`](https://trandangtuyen.github.io/sysrevR/reference/sr_translate.md) |
| `blocks` | **có** (≥ 1) | — | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md), [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md) |
| `intersections` | không | không có | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md), [`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md) |
| `screening` | không | giữ mọi tiêu đề | [`sr_screen()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen.md), [`sr_prisma()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma.md) |
| `merge` | không | 20 / 1 / 0,95 | [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md) |
| `wos`, `scopus`, `openalex` | không | xem mục 7 | [`sr_search()`](https://trandangtuyen.github.io/sysrevR/reference/sr_search.md) |
| `imports` | không | không có | [`sr_records()`](https://trandangtuyen.github.io/sysrevR/reference/sr_records.md), [`sr_merge()`](https://trandangtuyen.github.io/sysrevR/reference/sr_merge.md) |
| `biblio`, `mentions` | không | xem mục 9 | [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md), [`sr_figures()`](https://trandangtuyen.github.io/sysrevR/reference/sr_figures.md) |
| `latex` | không | `prefix: Sr` | [`sr_latex()`](https://trandangtuyen.github.io/sysrevR/reference/sr_latex.md) |
| `manuscripts` | không | không có | [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md), [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md), [`sr_cocitation()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cocitation.md), [`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md) |
| `checklist` | không | không có | [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md) |
| `review` | không | lý do E1–E7, không có trường, mẫu kiểm 20% | [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md), [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md), [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md), [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md) (mục 11) |
| `notes` | không | — | không hàm nào đọc; ghi chú tự do cho người đọc tệp |

Một trường ngoài danh sách trên bị bỏ qua kèm cảnh báo
`Unknown field(s) ignored`. Cảnh báo này thường do gõ sai tên (`block:`
thay vì `blocks:`).

Tệp mẫu có chú thích đầy đủ được tạo bằng
`sr_init("thu_muc", language = "vi")`.

## 3. Thông tin dự án, nguồn và thời kỳ

``` yaml
project: paper8_JBEF                 # bắt buộc; dùng trong tên tệp và báo cáo
title: "When sentiment enters the state: ..."
language: vi                         # vi | en: ngôn ngữ thông báo
sources: [openalex, wos, scopus]     # openalex, wos, scopus, pubmed
from_date: 1990-01-01                # YYYY-MM-DD
# to_date: 2026-12-18                # bỏ trống = ngày tải; "today" cũng được
output_dir: sysrev_output
cache_dir: sysrev_cache
```

- `sources` nhận bốn nguồn tải trực tiếp. Cơ sở dữ liệu khác (EBSCOhost,
  ProQuest, Dimensions…) vào qua `imports` (mục 8). Thứ tự ghi không
  quan trọng: gói luôn xếp OpenAlex, WoS, Scopus, PubMed.
- Kết quả được ghi vào `output_dir/<nguồn nối bằng _>`, ví dụ
  `sysrev_output/openalex_wos_scopus`. Vì vậy bản chạy thử chỉ với
  OpenAlex không ghi đè bản chạy đủ ba nguồn.
- Đường dẫn tương đối tính từ thư mục chứa `sysrev.yml`.
- `cache_dir` chứa dữ liệu thô của từng chuỗi. Dữ liệu thô WoS và Scopus
  phải ở lại máy này vì điều khoản của Clarivate và Elsevier không cho
  phân phối lại.
  [`sr_init()`](https://trandangtuyen.github.io/sysrevR/reference/sr_init.md)
  đã thêm thư mục này vào `.gitignore`.

Thời kỳ được áp dụng khác nhau ở mỗi nguồn. Phần Phương pháp nên ghi
đúng như sau:

| Nguồn | Cận dưới | Cận trên |
|----|----|----|
| OpenAlex | `from_publication_date` (ngày) | `to_publication_date` = `to_date` hoặc ngày tải |
| Web of Science | `publishTimeSpan` (ngày) | `to_date` hoặc ngày tải |
| Scopus | `PUBYEAR >` năm trước `from_date` (chỉ theo năm) | không có; là ngày tải |
| PubMed | `[dp]` (ngày) | `to_date` hoặc ngày tải |

## 4. Khối tìm kiếm (`blocks`)

### 4.1 Ba cách viết

``` yaml
blocks:
  B1_cpt:                              # dạng đầy đủ: nhãn + nhiều chuỗi
    label: Prospect theory in finance
    queries:
      - '("prospect theory" OR "loss aversion") AND (portfolio OR "asset pricing")'
      - '"probability weighting" AND (portfolio OR "asset pricing")'
  B2_sentiment:                        # dạng đầy đủ, một chuỗi (query: hoặc queries:)
    label: Investor sentiment
    query: '"investor sentiment" AND "stock returns"'
  B3_rl: '"reinforcement learning" AND portfolio'   # dạng gọn: nhãn = tên
```

- **Tên** bắt đầu bằng chữ cái, chỉ gồm chữ, số và `_`. Tên khối và tên
  tìm kiếm giao không được trùng nhau. Tiền tố `B1_`, `X_` là quy ước,
  không bắt buộc. Tên ngắn, ổn định và có nghĩa giúp đọc kết quả dễ hơn.
- **Nhãn** (`label`) xuất hiện trong bảng tìm kiếm, Bảng 1 và hình. Nên
  đặt trong dấu nháy nếu có dấu hai chấm, ví dụ
  `label: "Vietnam: sentiment and behaviour"`.
- **Nhiều chuỗi trong một khối** được tải riêng rồi hợp lại. Mỗi chuỗi
  có mã `tên_số`, ví dụ `B1_cpt_1` và `B1_cpt_2`. Tách chuỗi khi một
  chuỗi dài quá giới hạn của nguồn, hoặc khi muốn báo cáo riêng số kết
  quả của từng nhánh.

### 4.2 Viết chuỗi boolean lõi

Chỉ viết **chuỗi lõi**: từ khoá, cụm từ trong `"..."`, `AND`, `OR`,
`NOT` và ngoặc tròn. sysrevR tự thêm trường tìm kiếm, loại tài liệu và
thời kỳ của từng nguồn:

``` r

library(sysrevR)
cfg <- sr_config(system.file("templates", "sysrev_vi.yml", package = "sysrevR"))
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

Khi đọc tệp,
[`sr_config()`](https://trandangtuyen.github.io/sysrevR/reference/sr_config.md)
dừng với thông báo rõ ràng nếu chuỗi:

- rỗng;
- có ngoặc tròn không cân;
- có số dấu nháy kép lẻ;
- có dấu phẩy khi dùng OpenAlex (OpenAlex dùng dấu phẩy để ngăn các bộ
  lọc);
- đã chứa thẻ trường như `TS=`, `TITLE-ABS-KEY(`, `DOCTYPE(`, `PUBYEAR`.

Lời khuyên để cùng một chuỗi cho kết quả so sánh được giữa các nguồn:

- **Viết rõ các biến thể** thay vì dùng ký tự đại diện, vì cú pháp ký tự
  đại diện không giống nhau giữa các cơ sở dữ liệu. Ví dụ:
  `"behavioral finance" OR "behavioural finance"`,
  `herding OR "herd behavior" OR "herd behaviour"`.
- **Dùng cụm từ trong nháy kép** cho khái niệm nhiều chữ
  (`"loss aversion"`). Từ rời được nối bằng AND ngầm định, nên lấy cả
  những bài chỉ tình cờ chứa hai chữ.
- **Đặt ngoặc rõ ràng** khi trộn AND và OR. Thứ tự ưu tiên của toán tử
  không giống nhau ở mọi nguồn.
- **Hạn chế NOT.** NOT loại cả những bài liên quan có nhắc đến từ bị
  loại. Nên để việc loại cho quy tắc sàng lọc (`screening`) để phần bị
  loại được đếm và báo cáo.
- PubMed gắn `[tiab]` cho từng từ hoặc cụm từ, vì PubMed không nhận thẻ
  trường cho cả một nhóm.

### 4.3 YAML: luôn dùng nháy đơn cho chuỗi

Trong YAML, nháy đơn `'...'` giữ nguyên mọi ký tự, kể cả `"` và `\`. Đây
là cách an toàn nhất cho chuỗi tìm kiếm và biểu thức chính quy. Trong
nháy kép `"..."`, dấu `\` phải viết thành `\\`.

``` yaml
query: '"investor sentiment" AND "stock returns"'   # đúng
query: "\"investor sentiment\" AND \"stock returns\"" # cũng đúng nhưng khó đọc
```

### 4.4 Loại tài liệu (`doc_types`)

``` yaml
doc_types:
  blocks: [article, proceedings]
  intersections: [article, proceedings, preprint, book-chapter]   # bỏ trống = như blocks
```

Tên chung và mã tương ứng ở từng nguồn (`—`: nguồn không có loại này, bị
bỏ khỏi bộ lọc):

| Tên chung | OpenAlex | Web of Science | Scopus | PubMed |
|----|----|----|----|----|
| `article` | article | Article | ar | Journal Article |
| `proceedings` | — (OpenAlex xếp vào article) | Proceedings Paper | cp | Congress |
| `review` | review | Review | re | Review |
| `book-chapter` | book-chapter | Book Chapter | ch | — |
| `book` | book | Book | bk | — |
| `preprint` | preprint | — | — | Preprint |
| `editorial` | editorial | Editorial Material | ed | Editorial |
| `letter` | letter | Letter | le | Letter |

Nên giữ khối hẹp (bài báo, kỷ yếu) để corpus có chất lượng đồng đều. Tìm
kiếm giao có thể rộng hơn (thêm preprint, chương sách) vì chúng đo một
mảng còn mới, nơi bài chưa kịp đăng tạp chí.

### 4.5 Sửa chuỗi sau khi đã tải

Mỗi chuỗi đã tải được lưu trong `cache_dir/<nguồn>/<mã>.rds`, kèm nguyên
văn chuỗi lõi. Nếu chuỗi trong tệp khác chuỗi đã tải, sysrevR dừng với
thông báo
`the query in sysrev.yml differs from the one already downloaded`. Có
hai cách xử lý:

- **thêm tìm kiếm mới** với tên mới. Cách này giữ được bản cũ để so sánh
  và nên dùng khi thiết kế đã đóng băng; ghi thay đổi vào Phương pháp
  như một sai lệch so với thiết kế;
- **tải lại có chủ ý** bằng `sr_run(..., refresh = TRUE)`, chỉ trong
  giai đoạn thử nghiệm.

Mã chuỗi phụ thuộc vào thứ tự trong `queries`. Vì vậy chỉ thêm chuỗi mới
**vào cuối** danh sách, không chèn vào giữa và không đổi thứ tự.

## 5. Tìm kiếm giao (`intersections`)

``` yaml
intersections:
  X_cpt_rl:
    label: Prospect theory x RL
    query: '("prospect theory" OR "loss aversion") AND "reinforcement learning"'
  X_all3:
    label: All three
    query: '("prospect theory" OR "loss aversion") AND sentiment AND "reinforcement learning"'
```

Cú pháp giống khối. Khác biệt nằm ở vai trò:

- kết quả **không** vào corpus mà được sàng lọc tiêu đề và đếm riêng
  trong sơ đồ PRISMA (tìm thấy → bỏ trùng → sàng lọc → giữ/loại kèm lý
  do);
- [`sr_biblio()`](https://trandangtuyen.github.io/sysrevR/reference/sr_biblio.md)
  báo cáo cho mỗi tìm kiếm giao: số tìm thấy, số giữ, năm đầu tiên và số
  bài gần đây. Một tìm kiếm giao (`biblio$timeline_intersection`) được
  vẽ thành dòng thời gian ở hình F10.

Mỗi giao điểm nên là một cặp, hoặc bộ ba, khái niệm lấy từ các khối. Có
thể viết lại phần lõi của các khối cho gọn. Tìm kiếm giao có thể bao
trùm nhau: một bản ghi có trong nhiều tìm kiếm giao được đếm một lần sau
khi bỏ trùng.

## 6. Quy tắc sàng lọc tiêu đề (`screening`)

``` yaml
screening:
  include: '\b(portfolio\w*|stocks?|trading|financ\w*|invest\w*|assets?|markets?)\b'
  exclude: '\b(energy|electric\w*|traffic|vehic\w*|patients?)\b'
  include_label: no financial object in the title     # lý do loại khi không khớp include
  exclude_label: non-financial domain                 # lý do loại khi khớp exclude
  overrides: screening_overrides.csv                  # quyết định của tác giả
```

**Quy tắc:** tiêu đề được giữ khi khớp `include` **và** không khớp
`exclude`. Cả hai là biểu thức chính quy Perl, không phân biệt hoa
thường. Bỏ `include` nghĩa là mọi tiêu đề đều qua bước này. Bỏ `exclude`
nghĩa là không loại tiêu đề nào. Hai nhãn là lý do loại được in trong sơ
đồ PRISMA, nên viết ngắn, đúng nội dung và bằng ngôn ngữ của bài.

**Quyết định của tác giả** (PRISMA 2020, mục 8) nằm trong tệp
`overrides`, cột `id,query,decision,note`. `decision` là 1 (giữ) hoặc 0
(loại). `id` là mã OpenAlex (`W123…`, có hoặc không có tiền tố
`https://openalex.org/`). `query` là tên tìm kiếm giao. Quyết định tay
thay quy tắc cho đúng cặp (bản ghi, tìm kiếm) đó. Một bản ghi được giữ
nếu được giữ ở ít nhất một tìm kiếm giao của nó. Không nên ghi tay vào
tệp này. Quy trình nên dùng là:

``` r

s <- sr_screen(m, cfg)                       # quy tắc + quyết định đã có
sr_screen_sheet(s, cfg, reviewers = c("R1", "R2"))   # phiếu cho hai người đọc
# ... hai tác giả điền phiếu ...
sr_screen_apply(cfg)                         # ghi quyết định đã thống nhất + kappa
```

Thử quy tắc trên vài tiêu đề trước khi đóng băng:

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

Viết quy tắc:

- dùng `\b` ở hai đầu để `stock` không khớp `stockholm`; dùng `\w*` cho
  đuôi từ (`invest\w*` khớp invest, investor, investment);
- mục tiêu của quy tắc là **xếp loại minh bạch**, không phải thay người
  đọc. Bản ghi chỉ có ở WoS hoặc Scopus và chỉ được quy tắc quyết định
  sẽ được đánh dấu để tác giả đọc (`rule_only_outside_openalex`);
- ghi nguyên văn quy tắc vào Phụ lục.
  [`sr_checklist()`](https://trandangtuyen.github.io/sysrevR/reference/sr_checklist.md)
  tự điền mục 5 (loại tài liệu, thời kỳ, hai nhãn) và mục 8 (số quyết
  định tay, số bản ghi chỉ do quy tắc quyết định, kappa nếu có hai người
  đọc).

## 7. Gộp, bỏ trùng và tham số của từng nguồn

``` yaml
merge:
  title_min_chars: 20            # tiêu đề ngắn hơn không dùng để ghép
  year_tolerance: 1              # chênh lệch năm tối đa khi ghép theo tiêu đề
  enrich_title_similarity: 0.95  # ngưỡng giống nhau khi tra tiêu đề trên OpenAlex
wos:
  db: WOS                        # Web of Science Core Collection
  editions: ""                   # "" = mọi ấn bản trong gói đăng ký; ví dụ "WOS+SSCI,WOS+SCI"
  requests_per_second: 1         # gói Free Trial: 1; gói Institutional: tối đa 5
scopus:
  count: 200                     # tự hạ xuống 25 nếu mức dịch vụ của khoá không cho 200
openalex:
  per_page: 200
```

Quy tắc gộp cố định:

1.  trong một nguồn, mỗi mã bản ghi giữ một dòng;
2.  giữa các nguồn, ghép theo DOI chuẩn hoá. Bản ghi thiếu DOI được ghép
    theo tiêu đề chuẩn hoá (≥ `title_min_chars` ký tự) và năm chênh ≤
    `year_tolerance`;
3.  mỗi nhóm được nối với một bản ghi OpenAlex: bản ghi OpenAlex có sẵn,
    nếu không thì tra DOI, nếu không thì tra tiêu đề (độ giống ≥
    `enrich_title_similarity`);
4.  nhóm không tìm được bản ghi OpenAlex là “không truy xuất được” trong
    sơ đồ PRISMA.

Nên giữ giá trị mặc định. Nếu đổi, ghi lý do vào Phương pháp. Mục
`pubmed:` được chấp nhận nhưng chưa có tham số; khoá PubMed (không bắt
buộc) lưu bằng `sr_set_key("pubmed")`.

## 8. Cơ sở dữ liệu không có API (`imports`)

``` yaml
imports:
  ebsco:                                   # tên: chữ, số, _; không trùng nguồn có sẵn
    label: EBSCOhost Business Source Complete
    short: EBSCOhost                       # tên ngắn trong bảng và hình (không bắt buộc)
    date: 2027-01-15                       # bắt buộc: ngày xuất tệp
    files:
      B1_cpt: exports/ebsco_B1.ris         # một tệp cho mỗi tìm kiếm (tên khối hoặc giao)
      X_cpt_rl: exports/ebsco_X1.ris
```

Tệp xuất dạng RIS (`.ris`, `.txt`), BibTeX (`.bib`) hoặc CSV (`.csv`).
Chuỗi chạy trên cơ sở dữ liệu đó phải là chuỗi lõi của tìm kiếm tương
ứng, dịch sang cú pháp của nơi đó. Bản ghi nhập vào được gộp, bỏ trùng
và đếm trong sơ đồ PRISMA như một nguồn riêng. Xem trước bằng
`sr_import("exports/ebsco_B1.ris", "ebsco")`.

## 9. Mô tả trắc lượng thư mục (`biblio`, `mentions`)

``` yaml
biblio:
  recent_year: 2020                # Bảng 1: % bản ghi từ năm này
  first_year: 2000                 # năm đầu trục hoành hình F01
  top_n: 8                         # số bản ghi / nguồn mỗi khối ở F06, F07
  keywords_n: 40                   # số từ khoá trong mạng đồng xuất hiện (F09a)
  thematic_n: 250                  # số thuật ngữ của bản đồ chủ đề (F09b)
  thematic_minfreq: 5
  timeline_intersection: X_cpt_rl  # tìm kiếm giao vẽ thành dòng thời gian (F10)
  short_labels: {B1_cpt: CPT, B2_sentiment: Sentiment, B3_rlport: RL}

mentions:                          # tỉ lệ bản ghi của MỘT khối nhắc tới từng chủ đề
  block: B3_rlport
  terms:
    cost: {label: "Trading costs or turnover", pattern: "TRANSACTION COST|TRADING COST|TURNOVER"}
    oos:  {label: "Out-of-sample or walk-forward", pattern: "OUT[- ]OF[- ]SAMPLE|WALK[- ]FORWARD"}
```

`mentions` trả lời câu hỏi kiểu “bao nhiêu phần trăm bài RL cho danh mục
có xét chi phí giao dịch?” trên tiêu đề, tóm tắt và từ khoá. Đây là Bảng
1, Panel C của paper8. Mẫu tìm kiếm là biểu thức chính quy. Mỗi khoá
(`cost`, `oos`) trở thành một phần tên macro LaTeX.

## 10. Đầu ra cho bản thảo (`latex`, `manuscripts`, `checklist`)

``` yaml
latex:
  prefix: Pe                        # chỉ chữ cái: \PePrUnion, \PeBibHitsXCptRl, ...
  copy_to: ../tables/biblio         # chép tệp .tex vào thư mục bản thảo (không bắt buộc)

manuscripts:
  paper8:
    tex: [manuscript_JBEF.tex, "tables/*.tex"]   # được dùng ký tự đại diện của tệp
    bib: references.bib
    self_authors: ['tran,? *dang tuyen']          # tên tác giả: tự trích dẫn thiếu DOI (A12)
    section: sec:lit                              # nhãn mục được phân tích từng đoạn
    max_cluster: 5                                # lệnh \cite có từ 5 khoá trở lên bị báo (A10)
  paper8_word:
    docx: paper8.docx                             # bản thảo Word (Zotero/Mendeley/EndNote hoặc gõ tay)
    section: Literature                           # chữ trong tiêu đề mục được phân tích

checklist:                                        # mục PRISMA mà gói không thể biết
  "24a": "Not registered."
  "25": "Funding statement on the title page."
  "26": "Declaration of competing interests (separate file)."
```

- Macro PRISMA có dạng `\<prefix>Pr<khoá>`, macro trắc lượng thư mục có
  dạng `\<prefix>Bib<khoá>`. Tên tìm kiếm được đổi thành chữ cái, chữ số
  thành chữ: `X_cpt_rl` → `XCptRl`, `B1_cpt` → `BOneCpt`. Danh mục đầy
  đủ (macro, giá trị, ý nghĩa) nằm trong `latex/macros_index.csv` của
  thư mục kết quả. Dùng tiền tố khác nhau cho mỗi bài để hai bài trong
  cùng luận án không đè macro của nhau.
- Mỗi mục trong `manuscripts` được
  [`sr_audit()`](https://trandangtuyen.github.io/sysrevR/reference/sr_audit.md)
  kiểm tra trích dẫn, được
  [`sr_coverage()`](https://trandangtuyen.github.io/sysrevR/reference/sr_coverage.md)
  so với các bài được trích nhiều nhất của corpus, và là bản thảo mặc
  định của
  [`sr_cite_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_cite_sheet.md).
- Khoá của `checklist` là số mục PRISMA 2020 viết trong nháy kép
  (`"24a"`). Mục được ghi ở đây thay cho phần gói tự điền.

## 11. Tổng quan hệ thống đầy đủ (`review`)

Mục `review:` chỉ được các bước của tổng quan hệ thống đầy đủ đọc (hướng
dẫn `sysrevR-vi`, mục 10). Mục này tuỳ chọn: khi không có, lý do loại là
E1–E7, không có trường trích xuất hay câu hỏi đánh giá, và người đọc thứ
hai kiểm 20% toàn văn và phiếu trích xuất.

``` yaml
review:
  reasons:                          # mã lý do loại (tiêu đề/tóm tắt và toàn văn)
    E1: không thuộc quyết định tài chính / đầu tư
    E2: không có tài sản tài chính
    E3: thành phần của câu hỏi nghiên cứu không dùng trong mô hình
    E4: không phải nghiên cứu định lượng
    E5: loại tài liệu không phù hợp (chỉ tóm tắt / luận văn / bản trùng)
    E6: ngoài cửa sổ thời gian
    E7: ngôn ngữ không đọc được
  extraction:                       # mỗi trường là một cột của phiếu trích xuất
    algorithm: {label: Thuật toán RL, options: [DQN, PPO, A2C, DDPG, SAC, other, none]}
    cpt_place: {label: CPT nằm ở đâu, options: [reward, constraint, objective, none]}
    market: Thị trường và giai đoạn dữ liệu   # văn bản tự do: chỉ có nhãn
  appraisal:                        # trả lời yes / no / unclear
    Q1: Kiểm định ngoài mẫu tách theo thời gian?
    Q2: Có tính chi phí giao dịch?
    Q3: Có so với chuẩn đơn giản (1/N hoặc mua và giữ)?
  check_share: 0.2                  # tỷ lệ người thứ hai kiểm lại (toàn văn, trích xuất)
  calibration: 50                   # số bản ghi đầu sàng lọc chung để hiệu chuẩn
  seed: 2026                        # thứ tự phiếu mù và mẫu kiểm
```

| Khoá | Mặc định | Ý nghĩa | Hàm dùng |
|----|----|----|----|
| `reasons` | E1–E7 như trên | mã: nhãn; mã là danh sách chọn của cột `reason`; nhãn hiện trên sơ đồ PRISMA | [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md), [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md), [`sr_fulltext_apply()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_apply.md), [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md) |
| `extraction` | không có | trường: nhãn, hoặc trường: {label, options}; options thành danh sách chọn | [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md), [`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md) |
| `appraisal` | không có | mã câu hỏi: câu hỏi; trả lời yes / no / unclear | [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md), [`sr_extract_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_collect.md) |
| `check_share` | 0.2 | tỷ lệ (0–1) bản ghi người thứ hai đánh giá lại; mẫu rút một lần và giữ nguyên | [`sr_fulltext_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_fulltext_sheet.md), [`sr_extract_sheet()`](https://trandangtuyen.github.io/sysrevR/reference/sr_extract_sheet.md) |
| `calibration` | 50 | số bản ghi đầu phiếu mù được đánh dấu để hiệu chuẩn chung; kappa trên phần này báo riêng | [`sr_screen_blind()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_blind.md), [`sr_screen_collect()`](https://trandangtuyen.github.io/sysrevR/reference/sr_screen_collect.md) |
| `seed` | 2026 | hạt giống của thứ tự ngẫu nhiên và các mẫu kiểm | như trên |

Quy tắc:

- Tên trường và mã câu hỏi theo quy tắc tên tìm kiếm (chữ, số, `_`; ký
  tự đầu là chữ) và không trùng nhau giữa `extraction` và `appraisal`;
  chúng thành tên cột.
- Đặt trong nháy các lựa chọn YAML có thể hiểu là giá trị logic:
  `options: ["no", reward, constraint]`.
- Có thể đổi nhãn hoặc thêm mã (`E8: bài bị rút`), nhưng không nên đổi
  mã khi đã bắt đầu sàng lọc: phiếu lưu mã, không lưu nhãn.
- Lấy lý do loại từ tiêu chí đủ điều kiện của đề cương (PRISMA 2020 mục
  5), để mỗi lần loại ở bước toàn văn ứng với đúng một tiêu chí (mục
  16b).
- Mẫu kiểm rút một lần và lưu ở `*_check_sample.csv`; bản ghi thêm sau
  (ví dụ từ tìm theo trích dẫn) được rút theo `check_share` hiện hành,
  bản ghi đã rút không rút lại.

Nơi ghi tệp:

| Bước | Thư mục (trong `output_dir`) | Tệp |
|----|----|----|
| Sàng lọc mù | `prisma/blind/` | `screen_R1.xlsx`, `screen_R2.xlsx`, `screen_collected.csv`; `review_sheet.csv` ở `prisma/` |
| Toàn văn | `fulltext/` | `fulltext_R1.xlsx`, `fulltext_R2.xlsx`, `fulltext_check_sample.csv`, `fulltext_disagreements.csv`, `fulltext_counts.csv`, `fulltext_excluded.csv`, `included_studies.csv` |
| Trích xuất | `extraction/` | `codebook.csv`, `extraction_R1.xlsx`, `extraction_R2.xlsx`, `extraction.csv`, `discrepancies.csv` |
| Luồng tổng quan | `review/` | `prisma_review_counts.csv`, `PRISMA2020_review_data.csv`, `prisma_review.html`, `.pdf`, `.png`, `.svg` |

## 12. Những lỗi YAML thường gặp

| Hiện tượng | Nguyên nhân | Cách sửa |
|----|----|----|
| `Cannot read … as YAML` | thụt lề bằng Tab, hoặc lệch thụt lề | chỉ dùng dấu cách, mỗi cấp 2 dấu cách |
| nhãn bị cắt sau dấu `:` | `label: Vietnam: sentiment` | đặt nhãn trong nháy kép |
| `label: No` thành `FALSE` | YAML hiểu `yes/no/on/off` là giá trị logic | đặt trong nháy: `label: "No"` |
| biểu thức chính quy hỏng | `\b` trong nháy kép | dùng nháy đơn `'\b…'` |
| `Unknown field(s) ignored` | gõ sai tên mục | so với bảng ở mục 2 |
| `must be a date YYYY-MM-DD` | `2026-1-5` hoặc `05/01/2026` | viết đủ `2026-01-05` |
| `Invalid search name(s)` | tên có dấu `-`, dấu cách hoặc bắt đầu bằng số | `B1_cpt`, không phải `1-cpt` |
| `unknown search(es)` trong `imports` | tên trong `files` không phải khối hay giao | dùng đúng tên khối hoặc tên giao |
| `review$reasons must map codes to labels` | viết lý do dạng danh sách (`- không về tài chính`) | `E1: không về tài chính` |
| `Invalid field name(s) in review` | tên trường có `-`, dấu cách hoặc bắt đầu bằng số | `cpt_place`, `Q1` |
| `review$check_share must be between 0 and 1` | `check_share: 20` | `check_share: 0.2` |

## 13. Kiểm tra, chạy thử và đóng băng

``` r

cfg <- sr_config("sysrev.yml")        # 1. đọc và kiểm tra; lỗi được báo bằng lời
cfg                                   #    tóm tắt: nguồn, thời kỳ, số khối, số chuỗi
cfg$searches[, c("qid", "role", "query")]
sr_translate(cfg$searches$query[1], "scopus", cfg)   # 2. xem chuỗi gửi đi
sr_check_keys(cfg)                    # 3. mỗi nguồn một yêu cầu để kiểm tra khoá
sr_run("sysrev.yml", sources = "openalex")           # 4. chạy thử miễn phí với OpenAlex
sr_progress(cfg)                      #    số kết quả từng chuỗi: chuỗi nào quá rộng hay quá hẹp?
```

Đọc lướt 20–30 tiêu đề của mỗi chuỗi ở bản chạy thử. Thu hẹp chuỗi trả
về quá nhiều kết quả lạc đề, nới rộng chuỗi thiếu những bài kinh điển mà
tác giả biết phải có. Khi đã ổn:

1.  ghi `to_date` nếu muốn khoá thời kỳ;
2.  commit `sysrev.yml` vào git kèm ngày (đây là bằng chứng “ghi
    trước”);
3.  chạy đủ nguồn: `sr_run("sysrev.yml")`. WoS và Scopus có hạn mức theo
    ngày hoặc theo tuần. Lệnh dừng sạch khi hết hạn mức; chạy lại hôm
    sau sẽ tải tiếp từ chỗ dừng.

Về sau, cập nhật tìm kiếm định kỳ bằng `sr_update(cfg)` với **cùng** tệp
này. Lần tải trước được lưu nguyên để so sánh.

## 14. Ghi vào phần Phương pháp

| Mục PRISMA 2020 | Lấy từ |
|----|----|
| 6 Nguồn thông tin | `sources`, `imports`, ngày tải (`\<prefix>PrDate…`) |
| 7 Chiến lược tìm kiếm | `blocks`, `intersections`, `doc_types`, `from_date`/`to_date`: bảng `tab_search.tex` |
| 8 Quy trình chọn lọc | `screening` (nguyên văn quy tắc + nhãn), tệp quyết định, số người đọc, kappa |
| 5 Tiêu chí đủ điều kiện | `doc_types`, thời kỳ, quy tắc sàng lọc |
| 9 Quy trình thu thập dữ liệu | `review$check_share`: một người trích xuất, người thứ hai kiểm một mẫu; `extraction/discrepancies.csv` |
| 10a–b Các biến dữ liệu | `review$extraction`: `extraction/codebook.csv` |
| 11 Đánh giá nguy cơ sai lệch | `review$appraisal` (trả lời yes / no / unclear) |
| 16a Chọn nghiên cứu | [`sr_prisma_review()`](https://trandangtuyen.github.io/sysrevR/reference/sr_prisma_review.md): `review/prisma_review_counts.csv` và sơ đồ |
| 16b Nghiên cứu bị loại | `review$reasons`: `fulltext/fulltext_excluded.csv` |
| 24a Đăng ký protocol | `checklist`; có thể dẫn commit chứa `sysrev.yml` |

Nộp `sysrev.yml` làm tài liệu bổ sung: người phản biện đọc được toàn bộ
thiết kế, và người khác có khoá của riêng mình tải lại được đúng các
chuỗi đó.

## Tài liệu tham khảo

Page, M. J., McKenzie, J. E., Bossuyt, P. M., et al. (2021). The PRISMA
2020 statement: an updated guideline for reporting systematic reviews.
*BMJ*, 372, n71. <https://doi.org/10.1136/bmj.n71>
