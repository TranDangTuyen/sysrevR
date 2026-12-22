# Word manuscripts (.docx) for sr_audit() and sr_coverage(). A .docx file is a zip archive; the text is in
# word/document.xml. Citations inserted by a reference manager are fields:
#   Zotero    { ADDIN ZOTERO_ITEM CSL_CITATION {json} }      bibliography { ADDIN ZOTERO_BIBL ... }
#   Mendeley  { ADDIN CSL_CITATION {json} }                  bibliography { ADDIN Mendeley Bibliography CSL_BIBLIOGRAPHY }
#   EndNote   { ADDIN EN.CITE <EndNote>...</EndNote> }       bibliography { ADDIN EN.REFLIST }
#             (or the XML in a nested EN.CITE.DATA field, base64 in w:fldData)
# A field is fldChar begin -> instrText (instruction) -> fldChar separate -> runs (displayed result) ->
# fldChar end; fields nest and may span paragraphs. Text outside citation results is "typed" text, where
# hand-typed citations "(Smith, 2020; Lee et al., 2019)" and "Smith (2020)" are recognised.

W_NS <- c(w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main")
REF_HEADINGS <- c("references", "reference list", "bibliography", "literature cited", "works cited",
                  "tai lieu tham khao", "danh muc tai lieu tham khao")
SURNAME_RE <- "\\p{Lu}[\\p{L}'\\-]+"

# Citation items of one field instruction: list of list(author, year, title, journal, doi, type).
csl_items <- function(instr) {
  i <- regexpr("\\{", instr); j <- max(gregexpr("\\}", instr)[[1]])
  if (i < 0 || j < i) return(list())
  x <- tryCatch(jsonlite::fromJSON(substr(instr, i, j), simplifyVector = FALSE), error = function(e) NULL)
  lapply(x$citationItems %||% list(), function(it) {
    d <- it$itemData %||% list()
    au <- vapply(d$author %||% list(), function(a) {
      f <- a$family %||% a$literal %||% ""; g <- a$given %||% ""
      if (nzchar(g)) paste0(f, ", ", g) else f }, "")
    yr <- tryCatch(as.character(d$issued$`date-parts`[[1]][[1]]), error = function(e) NA_character_)
    list(author = if (length(au)) paste(au, collapse = " and ") else NA_character_, year = yr %||% NA_character_,
         title = d$title %||% NA_character_, journal = d$`container-title` %||% NA_character_,
         doi = clean_doi(d$DOI %||% NA_character_), type = d$type %||% NA_character_)
  })
}

strip_tags <- function(x) trimws(gsub("\\s+", " ", gsub("<[^>]+>", "", x)))
xml_tag <- function(x, tag) {
  m <- regmatches(x, regexpr(paste0("(?s)<", tag, "(?:\\s[^>]*)?>.*?</", tag, ">"), x, perl = TRUE))
  if (length(m)) strip_tags(m) else NA_character_
}
endnote_items <- function(xml) {
  cites <- regmatches(xml, gregexpr("(?s)<Cite>.*?</Cite>", xml, perl = TRUE))[[1]]
  lapply(cites, function(c) {
    aus <- regmatches(c, gregexpr("(?s)<author>.*?</author>", c, perl = TRUE))[[1]]
    au <- if (length(aus)) paste(strip_tags(aus), collapse = " and ") else xml_tag(c, "Author")
    list(author = au, year = xml_tag(c, "Year"), title = xml_tag(c, "title"),
         journal = xml_tag(c, "secondary-title"), doi = clean_doi(xml_tag(c, "electronic-resource-num")), type = NA_character_)
  })
}

# Key of a cited work: DOI when known, else first author + year + first title words.
item_key <- function(it) {
  if (!is.na(it$doi)) return(paste0("doi:", it$doi))
  s <- first_surname_bib(it$author); y <- substr(it$year %||% "", 1, 4)
  t <- paste(utils::head(strsplit(norm_txt(ifelse(is.na(it$title), "", it$title)), " ")[[1]], 3), collapse = "_")
  paste(c(ifelse(is.na(s), "anon", s), y, t), collapse = "_")
}
sy_of <- function(author, year) paste0(ifelse(is.na(author), "", vapply(author, first_surname_bib, "")), "_",
                                       substr(ifelse(is.na(year), "", year), 1, 4))

# One reference typed as a paragraph: DOI, year, first author, title (heuristic).
parse_ref_string <- function(s) {
  doi <- regmatches(s, regexpr("10\\.\\d{4,9}/[^\\s,;]+", s, perl = TRUE))
  doi <- if (length(doi)) clean_doi(sub("[.)\\]]+$", "", doi, perl = TRUE)) else NA_character_
  ym <- regexpr("(19|20)\\d{2}[a-z]?", s, perl = TRUE)
  year <- if (ym > 0) regmatches(s, ym) else NA_character_
  head <- if (ym > 0) substr(s, 1, ym - 1) else s
  author <- trimws(sub("[,(.\\s]+$", "", head, perl = TRUE))
  rest <- if (ym > 0) substring(s, ym + attr(ym, "match.length")) else ""
  rest <- sub("^[a-z]?\\)?[.,:]?\\s*", "", rest)
  title <- trimws(sub("([.?!])\\s.*$", "\\1", rest))
  title <- sub("[.]$", "", title)
  list(author = if (nzchar(author)) author else NA_character_, year = year,
       title = if (nzchar(title)) title else NA_character_, journal = NA_character_, doi = doi, type = "typed")
}

# Hand-typed citations in a text: list of character vectors "surname_year" (one per citation).
typed_citations <- function(txt) {
  out <- list()
  par <- regmatches(txt, gregexpr("\\(([^()]*?(?:19|20)\\d{2}[a-z]?[^()]*?)\\)", txt, perl = TRUE))[[1]]
  for (p in par) {
    inner <- substr(p, 2, nchar(p) - 1)
    keys <- character(0)
    for (part in strsplit(inner, ";", fixed = TRUE)[[1]]) {
      sn <- regmatches(part, regexpr(SURNAME_RE, part, perl = TRUE))
      yr <- regmatches(part, regexpr("(19|20)\\d{2}[a-z]?", part, perl = TRUE))
      if (length(sn) && length(yr) && !grepl("^(Table|Figure|Fig|Section|Appendix|Eq|B\u1ea3ng|H\u00ecnh)$", sn))
        keys <- c(keys, paste0(norm_txt(sn), "_", substr(yr, 1, 4)))
    }
    if (length(keys)) out[[length(out) + 1]] <- keys
  }
  nar <- regmatches(txt, gregexpr(paste0("(", SURNAME_RE, ")(?:\\s+et\\s+al\\.?|\\s+(?:and|&|v\u00e0)\\s+", SURNAME_RE,
                                         ")?\\s+\\(((?:19|20)\\d{2})[a-z]?\\)"), txt, perl = TRUE))[[1]]
  for (n in nar) {
    sn <- regmatches(n, regexpr(SURNAME_RE, n, perl = TRUE)); yr <- regmatches(n, regexpr("(19|20)\\d{2}", n, perl = TRUE))
    out[[length(out) + 1]] <- paste0(norm_txt(sn), "_", yr)
  }
  out
}

# Walk the paragraphs of document.xml: full text, typed text (outside citation fields), style level,
# bibliography flag, and the citation fields with their instruction.
docx_walk <- function(file) {
  tmp <- tempfile("sr_docx_"); on.exit(unlink(tmp, recursive = TRUE))
  utils::unzip(file, files = "word/document.xml", exdir = tmp)
  f <- file.path(tmp, "word", "document.xml")
  if (!file.exists(f)) sr_abort("%s is not a Word document (word/document.xml missing).", basename(file))
  doc <- xml2::read_xml(f)
  ps <- xml2::xml_find_all(doc, "//w:body//w:p", W_NS)
  n <- length(ps)
  full <- character(n); typed <- character(n); in_bib <- logical(n); level <- rep(NA_integer_, n)
  stack <- list(); fields <- list()
  kind_of <- function(instr) {
    if (grepl("ZOTERO_BIBL|CSL_BIBLIOGRAPHY|EN\\.REFLIST", instr)) return("bib")
    if (grepl("ADDIN\\s+(ZOTERO_ITEM|CSL_CITATION|EN\\.CITE)", instr)) return("cite")
    "other"
  }
  for (i in seq_len(n)) {
    p <- ps[[i]]
    st <- xml2::xml_attr(xml2::xml_find_first(p, "./w:pPr/w:pStyle", W_NS), "w:val", ns = W_NS)
    ol <- xml2::xml_attr(xml2::xml_find_first(p, "./w:pPr/w:outlineLvl", W_NS), "w:val", ns = W_NS)
    if (!is.na(st) && grepl("^[Hh]eading\\s*[1-9]$", st)) level[i] <- as.integer(sub("^\\D*", "", st))
    else if (!is.na(st) && grepl("^Title$", st)) level[i] <- 0L
    else if (!is.na(ol) && grepl("^[0-8]$", ol)) level[i] <- as.integer(ol) + 1L
    nodes <- xml2::xml_find_all(p, ".//w:fldSimple | .//w:r", W_NS)
    ft <- character(0); tt <- character(0)
    for (nd in nodes) {
      nm <- xml2::xml_name(nd)
      if (nm == "fldSimple") {
        ins <- xml2::xml_attr(nd, "w:instr", ns = W_NS)
        k <- kind_of(ins %||% "")
        res <- paste(xml2::xml_text(xml2::xml_find_all(nd, ".//w:t", W_NS)), collapse = "")
        if (k == "cite") fields[[length(fields) + 1]] <- list(para = i, instr = ins, data = "", result = res)
        if (k == "bib") in_bib[i] <- TRUE
        next
      }
      if (!is.na(xml2::xml_find_first(nd, "ancestor::w:fldSimple", W_NS))) {   # result of a simple field
        txt <- paste(xml2::xml_text(xml2::xml_find_all(nd, "./w:t", W_NS)), collapse = "")
        ft <- c(ft, txt)
        anc <- xml2::xml_attr(xml2::xml_find_first(nd, "ancestor::w:fldSimple", W_NS), "w:instr", ns = W_NS)
        if (kind_of(anc %||% "") != "cite") tt <- c(tt, txt)
        next
      }
      for (ch in xml2::xml_children(nd)) {
        cn <- xml2::xml_name(ch)
        if (cn == "fldChar") {
          ty <- xml2::xml_attr(ch, "w:fldCharType", ns = W_NS)
          if (identical(ty, "begin")) {
            fd <- xml2::xml_text(xml2::xml_find_first(ch, "./w:fldData", W_NS))
            stack[[length(stack) + 1]] <- list(instr = "", phase = "instr", para = i, kind = NA_character_, result = "",
                                               data = if (is.na(fd)) "" else fd)
          } else if (identical(ty, "separate") && length(stack)) {
            top <- stack[[length(stack)]]; top$phase <- "result"; top$kind <- kind_of(top$instr)
            stack[[length(stack)]] <- top
          } else if (identical(ty, "end") && length(stack)) {
            top <- stack[[length(stack)]]; stack[[length(stack)]] <- NULL
            if (is.na(top$kind)) top$kind <- kind_of(top$instr)
            if (top$kind == "cite") fields[[length(fields) + 1]] <- top
            if (grepl("EN\\.CITE\\.DATA", top$instr) && nzchar(top$data) && length(stack)) {   # EndNote data for the parent
              par <- stack[[length(stack)]]; par$data <- top$data; stack[[length(stack)]] <- par
            }
          }
        } else if (cn == "instrText" && length(stack)) {
          top <- stack[[length(stack)]]
          if (top$phase == "instr") { top$instr <- paste0(top$instr, xml2::xml_text(ch)); stack[[length(stack)]] <- top }
        } else if (cn %in% c("t", "tab", "br")) {
          txt <- if (cn == "t") xml2::xml_text(ch) else " "
          kinds <- vapply(stack, function(z) if (z$phase == "result") z$kind %||% "" else "", "")
          if (any(kinds == "bib")) in_bib[i] <- TRUE
          ft <- c(ft, txt)
          if (!any(kinds == "cite")) tt <- c(tt, txt)
          if (length(stack) && stack[[length(stack)]]$phase == "result") {
            top <- stack[[length(stack)]]; top$result <- paste0(top$result, txt); stack[[length(stack)]] <- top
          }
        }
      }
    }
    full[i] <- paste(ft, collapse = ""); typed[i] <- paste(tt, collapse = "")
  }
  list(full = full, typed = typed, in_bib = in_bib, level = level, fields = fields)
}

# Items of a citation field (CSL JSON or EndNote XML).
field_items <- function(fl) {
  ins <- fl$instr
  if (grepl("CSL_CITATION", ins)) return(list(manager = if (grepl("ZOTERO", ins)) "zotero" else "mendeley", items = csl_items(ins)))
  if (grepl("EN\\.CITE", ins)) {
    xml <- if (grepl("<EndNote>", ins, fixed = TRUE)) ins else {
      d <- tryCatch(rawToChar(jsonlite::base64_dec(gsub("\\s", "", fl$data %||% ""))), error = function(e) "")
      if (grepl("<EndNote>", d, fixed = TRUE)) d else ""
    }
    return(list(manager = "endnote", items = endnote_items(xml)))
  }
  list(manager = "other", items = list())
}

#' @noRd
read_docx_ms <- function(files, bib = NULL) {
  if (!requireNamespace("xml2", quietly = TRUE))
    sr_abort("Package 'xml2' is needed to read .docx manuscripts: install.packages('xml2').")
  if (length(files) != 1) sr_abort("Give one .docx file per manuscript.")
  D <- docx_walk(files)
  fname <- basename(files); n <- length(D$full)
  norm_head <- norm_txt(sub("^(?:[0-9][0-9.]*|[IVX]+[.)])\\s*", "", trimws(D$full), perl = TRUE))
  # reference list: bibliography field, else the paragraphs after a "References" heading
  ref_idx <- which(D$in_bib)
  if (!length(ref_idx)) {
    h <- which(norm_head %in% REF_HEADINGS)
    if (length(h)) {
      h <- h[length(h)]; stop_at <- n
      nxt <- which(seq_len(n) > h & (!is.na(D$level) | grepl("^(appendix|phu luc)\\b", norm_head)))
      if (length(nxt)) stop_at <- nxt[1] - 1L
      ref_idx <- if (stop_at > h) (h + 1L):stop_at else integer(0)
      ref_idx <- ref_idx[nzchar(trimws(D$full[ref_idx]))]
    }
  }
  body <- setdiff(seq_len(n), c(ref_idx, which(norm_head %in% REF_HEADINGS)))

  # cited works from the reference manager
  items <- list(); rows_f <- list()
  for (fl in D$fields) {
    fi <- field_items(fl)
    keys <- vapply(fi$items, item_key, "")
    for (k in seq_along(keys)) if (is.null(items[[keys[k]]])) items[[keys[k]]] <- fi$items[[k]]
    if (length(keys)) rows_f[[length(rows_f) + 1]] <- list(line = fl$para, cmd = fi$manager, keys = unname(keys),
                                                         context = substr(D$full[fl$para], 1, 300))
  }
  mk_bib <- function(lst, keys, type) {
    if (!length(lst)) return(NULL)
    g <- function(f) vapply(lst, function(it) as.character(it[[f]] %||% NA_character_)[1], "")
    data.frame(key = keys, type = ifelse(is.na(g("type")), type, g("type")), author = g("author"), year = g("year"),
               title = g("title"), journal = g("journal"), doi = g("doi"), file = fname, stringsAsFactors = FALSE)
  }
  B1 <- mk_bib(unname(items), names(items), "csl")
  # references typed in the list
  B2 <- NULL
  if (length(ref_idx)) {
    rl <- lapply(D$full[ref_idx], parse_ref_string)
    B2 <- mk_bib(rl, rep("", length(rl)), "typed")
    B2$key <- sy_of(B2$author, B2$year)
    B2$key <- ifelse(nzchar(sub("_.*$", "", B2$key)), B2$key, paste0("ref", seq_along(ref_idx)))
    B2$key <- make.unique(B2$key, sep = "_")
    if (!is.null(B1)) {                                    # generated by the reference manager: keep one copy
      dup <- (!is.na(B2$doi) & B2$doi %in% B1$doi) | sy_of(B2$author, B2$year) %in% sy_of(B1$author, B1$year)
      B2 <- B2[!dup, , drop = FALSE]
    }
  }
  B <- rbind(B1, B2)
  if (length(bib)) B <- rbind(B, read_bib(bib))
  if (is.null(B)) B <- read_bib(character(0))
  B <- B[!duplicated(B$key), , drop = FALSE]
  B_sy <- sy_of(B$author, B$year)

  # citations typed by hand (outside the reference manager's fields)
  rows_t <- list()
  for (i in body) for (k in typed_citations(D$typed[i])) {
    kk <- vapply(k, function(z) { j <- match(z, B_sy); if (is.na(j)) z else B$key[j] }, "")
    rows_t[[length(rows_t) + 1]] <- list(line = i, cmd = "typed", keys = unname(kk), context = substr(D$full[i], 1, 300))
  }
  rows <- c(rows_f, rows_t)
  cites <- data.frame(file = rep(fname, length(rows)), path = rep(files, length(rows)),
                      line = vapply(rows, function(r) as.integer(r$line), 0L), cmd = vapply(rows, function(r) r$cmd, ""),
                      n_keys = vapply(rows, function(r) length(r$keys), 0L),
                      context = vapply(rows, function(r) r$context, ""), stringsAsFactors = FALSE)
  cites$keys <- lapply(rows, function(r) r$keys)
  cites <- cites[order(cites$line), , drop = FALSE]
  typed_rows <- cites$cmd == "typed"
  lines <- paste0(fname, ":", body, ": ", D$full[body])
  narr <- paste0("^\\s*", SURNAME_RE, "(\\s+et\\s+al\\.?|\\s+(and|&)\\s+", SURNAME_RE, ")?\\s+\\((19|20)\\d{2}")
  list(format = "docx", B = B, cites = cites, txt = paste(D$full[body], collapse = "\n\n"), lines = lines,
       bibitems = character(0), narr = narr,
       A13 = if (any(typed_rows)) data.frame(where = paste0(fname, ":", cites$line[typed_rows], ": ", substr(cites$context[typed_rows], 1, 250)),
                                             keys = vapply(cites$keys[typed_rows], paste, "", collapse = ", "), stringsAsFactors = FALSE)
             else data.frame(where = character(0), keys = character(0)),
       paras = data.frame(i = seq_len(n), level = D$level, text = D$full, reference = seq_len(n) %in% ref_idx,
                          stringsAsFactors = FALSE))
}

# Sections of a Word manuscript from its heading styles (sr_coverage C1). `label` selects the section
# analysed paragraph by paragraph: a heading whose text contains it (case-insensitive).
docx_sections <- function(paras, label = NULL) {
  h <- which(!is.na(paras$level) & paras$level >= 1)
  top <- if (length(h)) min(paras$level[h]) else 1L
  sec_of <- function(i) { j <- max(c(0, h[h <= i & paras$level[h] == top])); if (j == 0) "Front matter" else trimws(paras$text[j]) }
  para_of <- function(i) NA_character_
  if (!is.null(label)) {
    st <- h[paras$level[h] == top & grepl(label, paras$text[h], ignore.case = TRUE, fixed = FALSE)][1]
    if (!is.na(st)) {
      en <- min(c(h[h > st & paras$level[h] <= top], nrow(paras) + 1)) - 1
      sub_h <- h[h > st & h <= en]
      para_of <- function(i) {
        if (i < st || i > en) return(NA_character_)
        j <- max(c(0, sub_h[sub_h <= i])); if (j == 0) "(opening)" else trimws(paras$text[j])
      }
    }
  }
  list(sec_of = sec_of, para_of = para_of, input_line = function(f) NA_integer_, main = NA_character_)
}
