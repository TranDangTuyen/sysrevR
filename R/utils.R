# Internal helpers shared by all stages. Text normalisation and title keys are kept identical to the
# scripts that produced the paper8 results (bibliometrix/R/helpers.R), so caches built there stay valid.

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

# Package-level state (adaptive Scopus settings etc.) for the current R session.
.sr <- new.env(parent = emptyenv())

# ---- language ------------------------------------------------------------------------------------
# Messages are written in English in the code and translated at run time from inst/i18n/<lang>.json
# (keys = the English message templates). The R code stays ASCII, as CRAN requires.
# Choose the language with options(sysrevR.lang = "vi"), or `language: vi` in sysrev.yml.
# The language of a project (sysrev.yml) is kept inside the package, not in the user's options();
# an explicit options(sysrevR.lang = ...) set by the user takes precedence.
sr_lang <- function() {
  l <- getOption("sysrevR.lang", .sr$lang %||% "en")
  if (identical(l, "vi")) "vi" else "en"
}
set_lang <- function(lang) if (!is.null(lang)) .sr$lang <- as.character(lang)[1]

# Run `code` with a fixed random seed (graph layouts) and restore the user's random state afterwards.
with_seed <- function(seed, code) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv()) else NULL
  on.exit(if (had) assign(".Random.seed", old, envir = globalenv())
          else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv()))
  set.seed(seed)
  code
}
sr_dict <- function(lang) {
  key <- paste0("dict_", lang)
  if (is.null(.sr[[key]])) {
    f <- system.file("i18n", paste0(lang, ".json"), package = "sysrevR")
    .sr[[key]] <- if (nzchar(f)) jsonlite::fromJSON(f, simplifyVector = TRUE) else list()
  }
  .sr[[key]]
}
tr <- function(en) {
  lang <- sr_lang()
  if (lang == "en") return(en)
  v <- sr_dict(lang)[[en]]
  if (is.null(v) || !nzchar(v)) en else v
}
say <- function(en, ...) {
  if (isTRUE(getOption("sysrevR.quiet", FALSE))) return(invisible())
  m <- tr(en)
  if (...length()) m <- sprintf(m, ...)
  message(m)
}
sr_abort <- function(en, ..., class = NULL) {
  m <- tr(en)
  if (...length()) m <- sprintf(m, ...)
  stop(structure(class = c(class, "sr_error", "error", "condition"),
                 list(message = m, call = NULL)))
}

# ---- identifiers and text ------------------------------------------------------------------------
clean_doi <- function(x) {
  if (is.null(x) || !length(x)) return(NA_character_)
  x <- tolower(trimws(as.character(x)))
  x <- sub("^https?://(dx\\.)?doi\\.org/", "", x)
  x <- sub("^doi:\\s*", "", x)
  x[is.na(x) | x %in% c("", "na", "none")] <- NA_character_
  x
}

norm_txt <- function(x) {
  x <- iconv(x, to = "ASCII//TRANSLIT", sub = "")
  x <- tolower(gsub("[^A-Za-z0-9 ]", " ", x))
  trimws(gsub("\\s+", " ", x))
}

# Normalised title used to match records across databases (first 200 characters).
title_key <- function(x) substr(norm_txt(ifelse(is.na(x), "", x)), 1, 200)

# Title similarity in [0, 1]: 1 - Levenshtein distance / length of the longer normalised title.
title_similarity <- function(a, b) {
  a <- norm_txt(a); b <- norm_txt(b)
  if (is.na(a) || is.na(b) || a == "" || b == "") return(NA_real_)
  1 - as.numeric(utils::adist(a, b)) / max(nchar(a), nchar(b))
}

W_of <- function(x) sub("^https://openalex.org/", "", x)
nz <- function(x) if (is.null(x) || !length(x)) NA else x[[1]]
fmt_int <- function(x) formatC(as.numeric(x), format = "d", big.mark = ",")

# First non-missing value (NA if none).
first_non_na <- function(x) { x <- x[!is.na(x)]; if (length(x)) x[[1]] else x[NA_integer_][1] }

# Ordering in the C locale, as dplyr::group_by() does; keeps "first record of a group" stable.
c_order <- function(...) order(..., method = "radix")

# OpenAlex work accessors
w_title  <- function(w) w$title %||% w$display_name %||% NA_character_
w_year   <- function(w) as.integer(w$publication_year %||% NA)
w_source <- function(w) w$primary_location$source$display_name %||% NA_character_
is_found <- function(w) !is.null(w) && is.null(w$.not_found)

# bibliometrix::convert2df() needs author_position on every authorship.
fix_authorships <- function(w) {
  a <- w$authorships
  if (length(a)) {
    for (j in seq_along(a)) if (is.null(a[[j]]$author_position)) a[[j]]$author_position <- "middle"
    if (!any(vapply(a, function(x) identical(x$author_position, "first"), logical(1))))
      a[[1]]$author_position <- "first"
    w$authorships <- a
  }
  w
}

write_csv_utf8 <- function(x, file) utils::write.csv(x, file, row.names = FALSE, fileEncoding = "UTF-8")
