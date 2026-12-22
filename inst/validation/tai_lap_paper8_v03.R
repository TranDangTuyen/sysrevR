## =====================================================================================
## tai_lap_paper8_v03.R — KIỂM ĐỊNH sysrevR v0.3: sr_audit() so với Phần A (01_kiem_tra_trich_dan.R)
## của bộ script paper8, chạy trên CÙNG bản thảo, cùng ngưỡng và cùng mẫu tự trích.
## Cách chạy (cần mạng tới OpenAlex cho A4–A7; Phần A cũ chạy lại và ghi đè output/A_*):
##   LEGACY <- "~/PycharmProjects/REnEPM/papers/paper8-vn-csi-cpt/JBEF_submission/20261219_Paper8_JBEF_PDK_Review/03_Bibliometrix_Luoc_khao"
##   source(system.file("validation", "tai_lap_paper8_v03.R", package = "sysrevR"))
## Kết quả: bảng so sánh, mọi dòng khop = TRUE.
## =====================================================================================
if (!exists("LEGACY")) stop("Đặt LEGACY <- đường dẫn tới thư mục 03_Bibliometrix_Luoc_khao trước khi chạy.")
LEGACY <- path.expand(LEGACY)
owd <- setwd(LEGACY)
tryCatch({
  source("01_kiem_tra_trich_dan.R", encoding = "UTF-8")            # Phần A cũ -> DOCS, ngưỡng, A_TONG_HOP
  old <- read.csv(file.path("output", "A_TONG_HOP_KIEM_TRA_TRICH_DAN.csv"), stringsAsFactors = FALSE)
  old <- old[old$van_ban == "paper8_JBEF", ]
  spec <- DOCS$paper8_JBEF
  a <- sysrevR::sr_audit(spec$tex, spec$bib, name = "paper8_JBEF",
                         out_dir = file.path(tempdir(), "sysrevR_audit_paper8"),
                         check_doi = isTRUE(CO_MANG), cache_file = file.path(tempdir(), "sysrevR_doi_paper8.rds"),
                         self_authors = SELF_AUTHOR_PATTERNS, max_cluster = MAX_CLUSTER,
                         title_sim_min = TITLE_SIM_MIN, year_tol = YEAR_TOL,
                         secondary = SECONDARY_PATTERNS, preprint_sources = PREPRINT_SOURCES)
}, finally = setwd(owd))

map <- c(so_lenh_trich = "citation_commands", so_tai_lieu_duoc_trich = "cited_works",
         A1_thieu_trong_bib = "A1", A2_bib_khong_trich = "A2", co_nocite_sao = "nocite_all", A3_khong_DOI = "A3",
         A4_DOI_khong_tim_thay = "A4", A5_sai_sieu_du_lieu = "A5", A6_bi_rut = "A6", A7_nguon_can_can_nhac = "A7",
         A8_trung_DOI = "A8", A9_trich_thu_cap = "A9", A10_trich_cum = "A10", A11_doan_liet_ke = "A11",
         A12_tu_trich_chua_CB = "A12", A13_trich_go_tay = "A13", ty_le_co_DOI = "share_doi",
         ty_le_5_nam = "share_5y", ty_le_10_nam = "share_10y", nam_trung_vi = "median_year")
ss <- a$summary
cmp <- data.frame(muc = names(map), cu = vapply(names(map), function(k) format(old[[k]]), ""),
                  sysrevR = vapply(map, function(k) format(ss[[k]]), ""), stringsAsFactors = FALSE, row.names = NULL)
cmp$khop <- mapply(function(o, n) isTRUE(all.equal(suppressWarnings(as.numeric(o)), suppressWarnings(as.numeric(n)))) ||
                     identical(toupper(o), toupper(n)), cmp$cu, cmp$sysrevR)
print(cmp, row.names = FALSE)
cat(sprintf("\nKHỚP %d/%d mục của Phần A.\n", sum(cmp$khop), nrow(cmp)))
