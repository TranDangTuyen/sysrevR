# Bài R Journal về sysrevR — khung bài và cơ sở toán học (bản 26/12/2026)

**Tạp chí:** The R Journal (Scopus Q2 năm 2025). Tối đa 20 trang, viết bằng `rjtools`, tóm tắt tối đa 250 từ.
**Điều kiện nộp:** gói phải có trên CRAN và đã "trưởng thành". Dự kiến nộp giữa đến cuối năm 2027.

## Tệp trong thư mục này

| Tệp | Nội dung |
|---|---|
| `sysrevR.Rmd` | Bản thảo theo mẫu `rjtools`. Đủ khung các mục; **mục "A formal model of the workflow" đã viết trọn**; các mục khác ghi [TODO] kèm ý chính. Mọi đoạn code chạy offline bằng `sr_example()`. |
| `sysrevR.bib` | 17 tài liệu, chỉ gồm những tài liệu được trích. DOI cần kiểm lại trước khi nộp. |
| `_Rpackages.txt` | Danh sách gói cần để dựng bài. |
| `BAN_XEM_TRUOC_pandoc.pdf` | Bản xem nhanh dựng bằng pandoc, không chạy code R, chỉ để đọc phần toán. Bản thật dựng bằng `rjtools`. |

Dựng bài trên Mac (R):

```r
install.packages("rjtools")
rmarkdown::render("sysrevR.Rmd")     # sinh HTML + PDF theo khuôn R Journal
rjtools::initial_check_article(".")  # kiểm tên tệp, chính tả, tiêu đề, gói có trên CRAN
```

## Khung bài (≈ 20 trang)

1. **Introduction** (~1 tr). Tìm kiếm nhiều cơ sở dữ liệu khó tái lập; PRISMA 2020/PRISMA-S đòi báo cáo chuỗi tìm kiếm và mọi con số; khoảng trống công cụ; năm đóng góp.
2. **Related software** (~1 tr + bảng). litsearchr, revtools, synthesisr, openalexR, rscopus, bibliometrix, PRISMA2020; bảng so tám tiêu chí.
3. **Design** (~2 tr). Trả lời đúng các câu tạp chí hỏi: viết cho ai; vì sao dùng tệp khai báo; dịch chuỗi tìm kiếm; bộ đệm như máy trạng thái; lớp S3; 9 phụ thuộc bắt buộc; kiểm thử bằng HTTP giả lập.
4. **A formal model of the workflow** (~5 tr, **đã viết**). Xem mục dưới.
5. **Typical workflow** (~3 tr). `sr_example()` → `sr_config` → `sr_translate` → `sr_merge` (kiểm hai đẳng thức của Mệnh đề 2 ngay trong code) → `sr_screen` → `sr_prisma` → phiếu đọc và kappa → `sr_checklist` → `sr_latex` → `sr_audit`/`sr_cite_sheet`.
6. **Case study** (~3 tr). Tìm kiếm ba nguồn của paper8: 10.178 → 6.024 → 5.839; 1.110 → 785. Chỉ báo cáo số đếm, vì dữ liệu thô WoS/Scopus không được phân phối lại.
7. **Performance and limitations** (~1 tr). Thời gian theo số bản ghi, giới hạn đã biết.
8. **Summary.**

## Cơ sở toán học (tóm tắt, đúng với code hiện tại)

1. **Thiết kế và dịch chuỗi tìm kiếm.** Một chuỗi lõi q được dịch thành τ_d(q) = φ_d(q) ∧ δ_d(T) ∧ π_d(t₀, t₁), lần lượt là trường tìm, loại tài liệu và thời kỳ của từng cơ sở dữ liệu. Chuỗi lõi giữ nguyên ở mọi nguồn.
2. **Chuẩn hoá.** ν(x) là tiêu đề chuyển ASCII, viết thường, bỏ ký tự đặc biệt; κ(x) là 200 ký tự đầu của ν(x). Độ giống tiêu đề: s = 1 − Levenshtein / độ dài tiêu đề dài hơn.
3. **Bỏ trùng = thành phần liên thông.** Đồ thị có cạnh giữa hai bản ghi khi trùng DOI, hoặc khi trùng κ (dài ≥ 20 ký tự), ít nhất một bản ghi thiếu DOI và năm lệch ≤ 1. Tính bằng union–find, thời gian gần tuyến tính.
   - **Mệnh đề 1:** kết quả gộp không phụ thuộc thứ tự nguồn, chuỗi hay bản ghi.
   - **Nhận xét:** tính bắc cầu có thể nhập hai bản ghi khác DOI thông qua một bản ghi không có DOI.
4. **Nối với OpenAlex.** Theo ba quy tắc: (a) có sẵn bản ghi OpenAlex, (b) tra theo DOI, (c) tra theo tiêu đề với s ≥ 0,95 và năm lệch ≤ 1. Các nhóm trỏ cùng một work được nhập lại, nên phân hoạch cuối là phân hoạch thô hơn.
5. **Đẳng thức luồng (Mệnh đề 2).**
   - D_within + D_across = Σh_d − N;
   - N = số lấy được + số không lấy được;
   - U_X = số giữ + số loại; số loại = loại theo lý do I + loại theo lý do E.
   Đây là cơ sở để người đọc tự kiểm các ô của sơ đồ PRISMA.
6. **Quy tắc sàng lọc.** ρ(x) = 1[khớp mẫu include] · (1 − 1[khớp mẫu exclude]). Quyết định tay o(i, q) thay ρ nếu có. Quyết định của bản ghi D(i) = max theo các tìm kiếm giao đã trả về nó.
7. **Kappa Cohen**, tính trên các bản ghi cả hai người đã quyết.
8. **Chỉ báo trắc lượng.** Ma trận dòng trích dẫn giữa các khối F_ab, tỷ lệ trích trong cùng khối, tỷ lệ cầu nối β_ab, Jaccard của danh mục tham khảo, tỷ lệ nhắc chủ đề.
9. **Độ phủ của bản thảo.** |T_k ∩ M| / k, khớp theo DOI, mã OpenAlex hoặc s ≥ 0,90.
10. **Đồng trích dẫn.** C = AᵀA trên n tài liệu được trích nhiều nhất, cắt ngưỡng m, chia cụm Louvain (tối đa modularity, seed cố định).
11. **Tải tiếp sau khi dừng (Mệnh đề 3).** Nếu thứ tự kết quả của nguồn không đổi trong lúc tải, tải bị ngắt bao nhiêu lần rồi tải tiếp vẫn cho đúng tập bản ghi của một lần tải liền.

## Cần làm trong gói trước khi nộp (để phần toán khớp với code)

1. **Lý do loại khi tác giả loại tay một tiêu đề mà quy tắc giữ.** Hiện code gắn nhãn lý do "include"; nên gắn "exclude" hoặc thêm nhãn thứ ba "excluded on reading". Đã đánh dấu [TODO] trong bài; dự kiến sửa ở bản 1.1.1.
2. **Chẩn đoán bắc cầu.** Thêm vào `sr_merge()` danh sách các thành phần chứa hơn một DOI khác nhau, rồi báo con số trong ca thực tế.
3. **Scopus chưa có cận trên của thời kỳ** (chỉ lọc `PUBYEAR >`). Thêm `PUBYEAR <` hoặc nêu rõ trong bảng dịch chuỗi.
4. **Kappa:** thêm sai số chuẩn (tuỳ chọn).
5. **Bằng chứng gói "trưởng thành":** gói đã lên CRAN, có vài bản phát hành, có người dùng ngoài nhóm (issue, trích dẫn trong luận án, Tiểu luận tổng quan, Chuyên đề 1–2).

## Lựa chọn giữa JOSS và R Journal

R Journal yêu cầu bài chưa đăng và chưa gửi nơi khác. Nên chọn một: R Journal (có Scopus) hoặc JOSS. Bản nháp JOSS trong `paper/paper.md` chỉ dùng nếu bỏ R Journal.
