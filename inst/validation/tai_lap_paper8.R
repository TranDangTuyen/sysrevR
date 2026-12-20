## =====================================================================================
## tai_lap_paper8.R — KIỂM ĐỊNH sysrevR: gộp lại dữ liệu đã tải của paper8 (OpenAlex + Scopus) bằng
## sysrevR và so từng con số với luong_gop.csv / prisma_counts.csv do bộ script cũ tạo ngày 19/12/2026.
## Không gọi mạng nếu cache làm giàu (oa_full_by_doi.rds, oa_full_by_title.rds) đầy đủ.
##
## Cách chạy (RStudio):
##   LEGACY <- "~/PycharmProjects/REnEPM/papers/paper8-vn-csi-cpt/JBEF_submission/20261219_Paper8_JBEF_PDK_Review/03_Bibliometrix_Luoc_khao"
##   source(system.file("validation", "tai_lap_paper8.R", package = "sysrevR"))
## Kết quả: bảng so sánh in ra màn hình và ghi vào <thư mục tạm>/so_sanh_paper8.csv.
## =====================================================================================
library(sysrevR)
if (!exists("LEGACY")) LEGACY <- "~/PycharmProjects/REnEPM/papers/paper8-vn-csi-cpt/JBEF_submission/20261219_Paper8_JBEF_PDK_Review/03_Bibliometrix_Luoc_khao"
LEGACY <- normalizePath(LEGACY, mustWork = TRUE)
CC <- file.path(LEGACY, "output", "C_corpus")
for (f in c("openalex_works.RData", "openalex_corpus.rds", "retrieval_meta.json", "intersection_hits.csv", "gop_openalex_scopus/luong_gop.csv"))
  if (!file.exists(file.path(CC, f))) stop("Thiếu ", file.path(CC, f))

WD <- if (exists("WORKDIR")) WORKDIR else file.path(tempdir(), "sysrevR_paper8")
unlink(WD, recursive = TRUE); dir.create(WD, recursive = TRUE)
y <- yaml::read_yaml(system.file("templates", "sysrev_en.yml", package = "sysrevR"))
y$sources <- c("openalex", "scopus"); y$language <- "vi"
y$cache_dir <- file.path(WD, "cache"); y$output_dir <- file.path(WD, "out")
y$screening$overrides <- file.path(LEGACY, "screening_overrides.csv")
yaml::write_yaml(y, file.path(WD, "sysrev.yml"))
cfg <- sr_config(file.path(WD, "sysrev.yml"))
for (s in c("openalex", "scopus", "enrich")) dir.create(file.path(cfg$cache_dir, s), recursive = TRUE, showWarnings = FALSE)

mk <- function(qid, records, sent, date, n_hits = NULL) {
  r <- cfg$searches[cfg$searches$qid == qid, ]
  st <- list(source = NA, qid = qid, search = r$search, role = r$role, query = r$query, sent = sent, date = date,
             total = n_hits %||% length(records), records = records, done = TRUE, page = NA, cursor = NA_character_,
             start = 0L, count = NA_integer_)
  if (!is.null(n_hits)) st$n_hits <- n_hits
  st
}
`%||%` <- function(a, b) if (is.null(a) || !length(a)) b else a

## --- OpenAlex (bản tải 18/12/2026): mỗi khối một tệp trạng thái mang toàn bộ bản ghi của khối;
##     số kết quả từng chuỗi lấy từ retrieval_meta.json (n_by_query), đúng như luồng PRISMA cũ.
load(file.path(CC, "openalex_works.RData"))            # -> works
oa_corp <- readRDS(file.path(CC, "openalex_corpus.rds"))
meta <- jsonlite::fromJSON(file.path(CC, "retrieval_meta.json"), simplifyVector = TRUE)
nq <- as.data.frame(meta$n_by_query)
W_of <- function(x) sub("^https://openalex.org/", "", x)
blk <- stats::setNames(oa_corp$blocks, W_of(oa_corp$id))
wW <- vapply(works, function(w) W_of(w$id), "")
for (b in cfg$blocks) {
  qids <- cfg$searches$qid[cfg$searches$search == b]
  nb <- nq$n[nq$block == b]
  inb <- vapply(wW, function(W) { v <- unname(blk[W]); !is.na(v) && b %in% strsplit(v, ";")[[1]] }, TRUE)
  for (i in seq_along(qids)) {
    st <- mk(qids[i], if (i == 1) works[inb] else list(), sent = paste("legacy OpenAlex", meta$retrieved), date = meta$retrieved, n_hits = nb[i])
    st$source <- "openalex"; saveRDS(st, file.path(cfg$cache_dir, "openalex", paste0(qids[i], ".rds")))
  }
}
xh <- utils::read.csv(file.path(CC, "intersection_hits.csv"), stringsAsFactors = FALSE)
xmeta <- if (file.exists(file.path(LEGACY, "cache", "oa_x_meta.rds"))) readRDS(file.path(LEGACY, "cache", "oa_x_meta.rds")) else list()
for (q in cfg$intersections) {
  d <- xh[xh$query == q, ]
  recs <- lapply(seq_len(nrow(d)), function(i) {
    W <- W_of(d$id[i]); full <- xmeta[[W]]
    list(id = d$id[i], doi = if (!is.null(full) && is.null(full$.not_found)) full$doi else NULL,
         display_name = d$title[i], publication_year = d$year[i], type = d$type[i], cited_by_count = d$cited_by[i],
         primary_location = list(source = list(display_name = d$source[i])))
  })
  st <- mk(paste0(q, "_1"), recs, sent = paste("legacy OpenAlex", meta$retrieved), date = meta$retrieved)
  st$source <- "openalex"; saveRDS(st, file.path(cfg$cache_dir, "openalex", paste0(q, "_1.rds")))
}
## --- Scopus (bản tải 19/12/2026)
for (qid in cfg$searches$qid) {
  old <- readRDS(file.path(CC, "scopus", paste0(qid, ".rds")))
  st <- mk(qid, old$entries, sent = old$q, date = old$ngay); st$source <- "scopus"; st$done <- isTRUE(old$xong)
  saveRDS(st, file.path(cfg$cache_dir, "scopus", paste0(qid, ".rds")))
}
## --- cache làm giàu
file.copy(file.path(LEGACY, "cache", "oa_full_by_doi.rds"), file.path(cfg$cache_dir, "enrich", "openalex_by_doi.rds"))
file.copy(file.path(LEGACY, "cache", "oa_full_by_title.rds"), file.path(cfg$cache_dir, "enrich", "openalex_by_title.rds"))

## --- gộp bằng sysrevR
m <- sr_merge(cfg)
s <- sr_screen(m, cfg)
pc <- sr_prisma(m, cfg, s, draw = FALSE)
NEW <- stats::setNames(pc$n, pc$key)

## --- so sánh
old <- utils::read.csv(file.path(CC, "gop_openalex_scopus", "luong_gop.csv"), stringsAsFactors = FALSE)
OLD <- stats::setNames(old$n, old$key)
ten <- c(match_a_ket_qua_openalex = "match_a_openalex", match_c_tieu_de = "match_c_title")
names(OLD) <- ifelse(names(OLD) %in% names(ten), ten[names(OLD)], names(OLD))
pe <- file.path(LEGACY, "output", "E_PRISMA2020__openalex_scopus", "prisma_counts.csv")
if (file.exists(pe)) {
  e <- utils::read.csv(pe, stringsAsFactors = FALSE)
  map <- c(dup_x = "dup_x", excluded_x = "excluded_x", excluded_nofin = "excluded_x_include_rule",
           excluded_nonfin = "excluded_x_exclude_rule", hand_decisions = "hand_decisions",
           rule_only_new_records = "rule_only_outside_openalex", included_x = "included_x",
           included_x_in_corpus = "included_x_in_corpus", corpus = "corpus")
  e <- e[e$key %in% names(map), ]
  OLD[unname(map[e$key])] <- e$n
}
## Bản cũ (trước sửa 19/12) tính dup_within = hits - uniq, chưa gồm "hai mã của cùng một công trình trong một nguồn".
if (!"dup_within_ids" %in% old$key) {
  OLD["dup_within"] <- OLD[["dup_within"]] + NEW[["dup_within_ids"]]
  OLD["dup_across"] <- OLD[["dup_across"]] - NEW[["dup_within_ids"]]
  message("Ghi chú: luong_gop.csv là bản trước khi sửa cách chia trùng trong/giữa nguồn; đã quy đổi (", NEW[["dup_within_ids"]], " bản ghi).")
}
k <- intersect(names(OLD), names(NEW))
cmp <- data.frame(key = k, cu = unname(OLD[k]), sysrevR = unname(NEW[k]), stringsAsFactors = FALSE)
cmp$khop <- cmp$cu == cmp$sysrevR
print(cmp, row.names = FALSE)
utils::write.csv(cmp, file.path(WD, "so_sanh_paper8.csv"), row.names = FALSE)
cat(sprintf("\nKHỚP %d/%d con số%s\nThư mục kiểm định: %s\n", sum(cmp$khop), nrow(cmp),
            if (all(cmp$khop)) " — sysrevR tái lập đúng luồng gộp hai nguồn của paper8." else " — xem các dòng khop = FALSE.", WD))
