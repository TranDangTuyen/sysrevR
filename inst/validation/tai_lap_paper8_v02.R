## =====================================================================================
## tai_lap_paper8_v02.R — KIỂM ĐỊNH sysrevR v0.2: mô tả trắc lượng (sr_biblio), macro LaTeX (sr_latex) và hình
## (sr_figures) trên corpus hai nguồn của paper8, so với Phần D của bộ script cũ
## (output/D_dinh_vi__openalex_scopus: block_profiles, block_citation_flows, block_reference_jaccard,
##  intersection_summary, rl_practice, bang_bai/biblio_numbers.tex).
## Chạy sau khi cài sysrevR >= 0.2.0 và bibliometrix, ggplot2:
##   LEGACY <- "~/PycharmProjects/REnEPM/papers/paper8-vn-csi-cpt/JBEF_submission/20261219_Paper8_JBEF_PDK_Review/03_Bibliometrix_Luoc_khao"
##   source(system.file("validation", "tai_lap_paper8_v02.R", package = "sysrevR"))
## =====================================================================================
source(system.file("validation", "tai_lap_paper8.R", package = "sysrevR"))   # -> cfg, m, s, pc, WD, LEGACY
cat("\n================ v0.2: sr_biblio / sr_latex / sr_figures ================\n")
DD <- file.path(LEGACY, "output", "D_dinh_vi__openalex_scopus")
if (!dir.exists(DD)) stop("Thiếu ", DD)

b <- sr_biblio(m, cfg, screening = s, maps = TRUE)
pc2 <- sr_prisma(m, cfg, s, analysed = nrow(b$M), draw = TRUE)
lx <- sr_latex(cfg, m, pc2, b)
fg <- tryCatch(sr_figures(cfg, m, b, screening = s), error = function(e) { message("sr_figures: ", conditionMessage(e)); character(0) })

rows <- list()
cmp <- function(what, old, new, tol = 1e-9) {
  ok <- if (is.numeric(old) && is.numeric(new)) isTRUE(all.equal(as.numeric(old), as.numeric(new), tolerance = tol)) else identical(as.character(old), as.character(new))
  rows[[length(rows) + 1]] <<- data.frame(muc = what, cu = paste(format(old), collapse = " | "),
                                          sysrevR = paste(format(new), collapse = " | "), khop = ok, stringsAsFactors = FALSE)
}
op <- read.csv(file.path(DD, "block_profiles.csv"), stringsAsFactors = FALSE)
np <- b$profiles[match(op$block, b$profiles$block), ]
for (v in c("n", "med_year", "recent", "med_tc", "top_src")) cmp(paste0("block_profiles$", v), op[[v]], np[[v]])
of <- as.matrix(read.csv(file.path(DD, "block_citation_flows.csv"), row.names = 1, check.names = FALSE))
cmp("block_citation_flows", of[cfg$blocks, cfg$blocks], b$flows[cfg$blocks, cfg$blocks])
oj <- as.matrix(read.csv(file.path(DD, "block_reference_jaccard.csv"), row.names = 1, check.names = FALSE))
cmp("block_reference_jaccard", oj[cfg$blocks, cfg$blocks], b$jaccard[cfg$blocks, cfg$blocks], tol = 1e-12)
ox <- read.csv(file.path(DD, "intersection_summary.csv"), stringsAsFactors = FALSE)
nx <- b$xsum[match(ox$query, b$xsum$query), ]
cmp("intersection_summary$n", ox$n, nx$n); cmp("intersection_summary$fin/included", ox$fin, nx$included)
cmp("intersection_summary$first", ox$first, nx$first); cmp("intersection_summary$recent", ox$recent, nx$recent)
cmp("intersection_summary$since2025/last2", ox$since2025, nx$last2)
orl <- read.csv(file.path(DD, "rl_practice.csv"), stringsAsFactors = FALSE)
nm <- b$mentions[match(orl$item, b$mentions$item), ]
cmp("rl_practice$pct / mentions$pct", orl$pct, nm$pct); cmp("rl_practice$pct_recent", orl$pct_recent, nm$pct_recent)
orc <- read.csv(file.path(DD, "corpus_records.csv"), stringsAsFactors = FALSE)
cmp("so ban ghi bibliometrix", nrow(orc), nrow(b$M))
cmp("PRISMA corpus (sau convert2df)", 4412, pc2$n[pc2$key == "corpus"])

## macro cũ \PeB... so với macro mới \SrBib...
rd <- function(f) { L <- readLines(f, warn = FALSE); L <- grep("^\\\\newcommand", L, value = TRUE)
  stats::setNames(sub("^\\\\newcommand\\{\\\\[A-Za-z]+\\}\\{(.*)\\}$", "\\1", L), sub("^\\\\newcommand\\{\\\\([A-Za-z]+)\\}.*$", "\\1", L)) }
old <- rd(file.path(DD, "bang_bai", "biblio_numbers.tex"))
new <- rd(file.path(cfg$output_dir, "latex", "biblio_numbers.tex"))
map <- c(PeBDocs = "SrBibDocs", PeBCPT = "SrBibNBOneCpt", PeBSent = "SrBibNBTwoSentiment", PeBRL = "SrBibNBThreeRlport",
         PeBVN = "SrBibNBFourVietnam", PeBRLRecent = "SrBibRecentBThreeRlport", PeBRLMedYear = "SrBibMedYearBThreeRlport",
         PeBXcptrl = "SrBibHitsXCptRl", PeBXsentrl = "SrBibHitsXSentRl", PeBXcptsent = "SrBibHitsXCptSent", PeBXall = "SrBibHitsXAllThree",
         PeBXcptrlFin = "SrBibInclXCptRl", PeBXsentrlFin = "SrBibInclXSentRl", PeBXcptsentFin = "SrBibInclXCptSent",
         PeBXallFin = "SrBibInclXAllThree", PeBXcptrlFinRecent = "SrBibInclLastTwoXCptRl", PeBXsentrlFinRecent = "SrBibInclRecentXSentRl",
         PeBRLcost = "SrBibMentionCost", PeBRLew = "SrBibMentionEw", PeBRLoos = "SrBibMentionOos", PeBRLsent = "SrBibMentionSent",
         PeBRLcpt = "SrBibMentionCpt", PeBLocalCites = "SrBibLocalCites", PeBWithinPct = "SrBibWithinPct",
         PeBRLcitesCPT = "SrBibCitesBThreeRlportToBOneCpt", PeBRLcitesSent = "SrBibCitesBThreeRlportToBTwoSentiment",
         PeBCPTcitesRL = "SrBibCitesBOneCptToBThreeRlport", PeBSentcitesRL = "SrBibCitesBTwoSentimentToBThreeRlport",
         PeBJaccardMax = "SrBibJaccardMax", PeBMultiBlock = "SrBibMultiBlock")
nn <- function(x) gsub(",", "", x)    # 17353 (cũ) và 17,353 (mới) cùng một số
for (k in names(map)) cmp(paste0("\\", k, " vs \\", map[[k]]), nn(old[[k]] %||% NA), nn(new[[map[[k]]]] %||% NA))

CMP <- do.call(rbind, rows)
print(CMP, row.names = FALSE, right = FALSE)
utils::write.csv(CMP, file.path(WD, "so_sanh_paper8_v02.csv"), row.names = FALSE)
cat(sprintf("\nKHỚP %d/%d mục%s\nHình: %d tệp PNG trong %s\nMacro: %s\n", sum(CMP$khop), nrow(CMP),
            if (all(CMP$khop)) " — sysrevR v0.2 tái lập đúng Phần D (Bảng 1, macro) của paper8 hai nguồn." else " — xem các dòng khop = FALSE.",
            length(fg), file.path(cfg$output_dir, "figures"), file.path(cfg$output_dir, "latex")))
