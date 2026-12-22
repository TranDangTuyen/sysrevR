# Bài phần mềm cho sysrevR — kế hoạch và việc còn lại

Thư mục này **không** thuộc gói R (bị loại khi build qua `.Rbuildignore`). Bản thảo: `paper.md` + `paper.bib`
theo định dạng JOSS 2026 (1.070 từ; giới hạn 750–1.750). GitHub Action `draft-pdf` tự dựng PDF khi thư mục
`paper/` thay đổi (xem tab Actions → Artifacts).

## 1. JOSS (Journal of Open Source Software) — miễn phí, bình duyệt công khai trên GitHub

Điều kiện bắt buộc trước khi nộp (kiểm tra lại trang hướng dẫn của JOSS ngay trước khi nộp):

| Điều kiện | Tình trạng sysrevR (12/2026) | Việc cần làm |
|---|---|---|
| Kho mã công khai **trên 6 tháng**, phát triển đều, không dồn vào vài tuần | Công khai từ 22/12/2026 | Sớm nhất **cuối 06/2027**; tiếp tục commit đều, gắn tag phát hành (v0.2.1 … v1.0.0, v1.0.x) |
| Bằng chứng **đã dùng trong nghiên cứu** | paper8 (kiểm định 45/45, 46/46, 20/20); luận án | Khi paper8 có preprint/được nhận, ghi DOI vào mục *Research impact*; thu thập người dùng ngoài nhóm (NCS, học viên CTU) |
| Thực hành mã nguồn mở: issue, CI, CONTRIBUTING, tài liệu, changelog | CI R-CMD-check, CONTRIBUTING, NEWS, pkgdown, vignette | Dùng issue tracker công khai cho lỗi/đề xuất; nhận góp ý từ người ngoài |
| Tuyên bố sử dụng AI (bắt buộc) | Có bản nháp trung thực trong `paper.md` | **Tác giả tự viết lại và xác nhận** (công cụ, phạm vi, cách kiểm chứng) |
| Tác giả: đóng góp thực chất (không tính hướng dẫn chung/tài trợ) | PGS.TS Phan Đình Khôi đứng đầu | Thầy và NCS thống nhất thứ tự và vai trò; ghi rõ đóng góp |

Sau khi được nhận: gắn tag phiên bản, lưu bản sao trên Zenodo (lấy DOI phần mềm), cập nhật `inst/CITATION`.

## 2. SoftwareX (Elsevier) — phương án nếu muốn nộp sớm hơn

- Loại bài: *Original Software Publication*; **bắt buộc dùng mẫu (template) của SoftwareX**, tối đa
  **4.000 từ** (gồm tóm tắt, thân bài, chú thích; không tính tài liệu tham khảo và bảng metadata).
- Có bảng *Code metadata* (phiên bản, đường dẫn kho mã, giấy phép, hệ quản lý phiên bản, ngôn ngữ…) và
  mã phải công khai miễn phí.
- Không có quy định 6 tháng như JOSS; là tạp chí truy cập mở — **kiểm tra phí APC** trên trang tạp chí trước khi nộp.
- Có thể chuyển nội dung `paper.md` sang mẫu SoftwareX, bổ sung phần *Illustrative examples* (dùng `sr_example()`
  và ví dụ paper8) và *Impact*.

## 3. Việc của tác giả trước khi nộp (bất kỳ tạp chí nào)

1. Đọc lại toàn văn, sửa văn phong; điền các chỗ `[Authors: ...]`.
2. Kiểm tra lại DOI trong `paper.bib` (đã đối chiếu Crossref cho openalexR và Visser et al. 2021; các DOI khác
   là DOI quen thuộc nhưng nên kiểm lại một lượt).
3. Thống nhất danh sách tác giả, ORCID, đơn vị (ROR của Đại học Cần Thơ nếu muốn).
4. Không nêu kết quả nghiên cứu mới của paper8 trong bài phần mềm (JOSS không nhận) — chỉ nêu việc dùng phần mềm.
