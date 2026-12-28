# Project configuration: a declarative YAML file (sysrev.yml). It is read as data and validated; it is
# never evaluated as R code, so a configuration received from someone else cannot run commands.

SOURCES <- c("openalex", "wos", "scopus", "pubmed")
SOURCE_LABEL <- c(openalex = "OpenAlex", wos = "Web of Science Core Collection", scopus = "Scopus", pubmed = "PubMed")
SOURCE_SHORT <- c(openalex = "OpenAlex", wos = "Web of Science", scopus = "Scopus", pubmed = "PubMed")

# Databases whose records are imported from export files (section `imports:` of sysrev.yml) are named by
# the user; their labels are registered when the configuration is read.
src_label <- function(x) {
  L <- c(SOURCE_LABEL, unlist(.sr$import_label)); v <- unname(L[x]); v[is.na(v)] <- x[is.na(v)]
  stats::setNames(v, x)
}
src_short <- function(x) {
  L <- c(SOURCE_SHORT, unlist(.sr$import_short)); v <- unname(L[x]); v[is.na(v)] <- x[is.na(v)]
  stats::setNames(v, x)
}
# Known databases first, in their fixed order, then imported databases in the order given.
src_order <- function(x) { x <- unique(x[!is.na(x)]); c(intersect(SOURCES, x), setdiff(x, SOURCES)) }
all_sources <- function(cfg) src_order(c(cfg$sources, names(cfg$imports)))

# Generic document types and their name in each database (NA = no equivalent; dropped for that source).
# OpenAlex types conference papers as "article", hence proceedings -> NA there.
DOC_TYPES <- list(
  article        = c(openalex = "article",      wos = "Article",            scopus = "ar", pubmed = "Journal Article"),
  proceedings    = c(openalex = NA,             wos = "Proceedings Paper",  scopus = "cp", pubmed = "Congress"),
  review         = c(openalex = "review",       wos = "Review",             scopus = "re", pubmed = "Review"),
  `book-chapter` = c(openalex = "book-chapter", wos = "Book Chapter",       scopus = "ch", pubmed = NA),
  book           = c(openalex = "book",         wos = "Book",               scopus = "bk", pubmed = NA),
  preprint       = c(openalex = "preprint",     wos = NA,                   scopus = NA, pubmed = "Preprint"),
  editorial      = c(openalex = "editorial",    wos = "Editorial Material", scopus = "ed", pubmed = "Editorial"),
  letter         = c(openalex = "letter",       wos = "Letter",             scopus = "le", pubmed = "Letter"))

KNOWN_FIELDS <- c("project", "title", "language", "from_date", "to_date", "sources", "output_dir", "cache_dir",
                  "doc_types", "blocks", "intersections", "screening", "merge", "wos", "scopus", "openalex", "pubmed", "imports",
                  "biblio", "mentions", "latex", "manuscripts", "checklist", "review", "notes")

# Optional "mentions" section: share of the records of one block whose title, abstract or keywords match
# each pattern (paper8 Table 1, Panel C). Returns NULL when absent.
parse_mentions <- function(x, blocks) {
  if (is.null(x)) return(NULL)
  b <- as.character(x$block %||% "")
  if (!b %in% blocks) sr_abort("mentions$block must be one of the block names (%s).", paste(blocks, collapse = ", "))
  terms <- x$terms %||% list()
  if (!length(terms) || is.null(names(terms))) sr_abort("mentions$terms must be a named list.")
  pat <- vapply(terms, function(t) as.character(if (is.list(t)) t$pattern else t), "")
  lab <- vapply(names(terms), function(n) { t <- terms[[n]]; as.character(if (is.list(t)) t$label %||% n else n) }, "")
  for (n in names(pat)) check_regex(pat[[n]], paste0("mentions/", n))
  list(block = b, label = as.character(x$label %||% b), pattern = pat, term_label = lab)
}

# Optional "manuscripts" section (sr_audit, sr_coverage): name -> tex (globs) and bib, or docx; self_authors, section.
parse_manuscripts <- function(x) {
  if (is.null(x)) return(NULL)
  if (!is.list(x) || is.null(names(x)) || any(!nzchar(names(x))))
    sr_abort("`manuscripts` must be a named list (name: {tex: ..., bib: ...}).")
  out <- lapply(names(x), function(n) {
    e <- x[[n]]
    if (is.list(e) && is.null(e$tex) && !is.null(e$docx)) e$tex <- e$docx
    is_docx <- is.list(e) && all(grepl("\\.docx$", unlist(e$tex), ignore.case = TRUE))
    if (!is.list(e) || is.null(e$tex) || (is.null(e$bib) && !is_docx)) sr_abort("manuscripts$%s needs `tex` and `bib` (or `docx`).", n)
    for (p in unlist(e$self_authors)) check_regex(p, paste0("manuscripts/", n, "/self_authors"))
    list(tex = as.character(unlist(e$tex)), bib = if (!is.null(e$bib)) as.character(unlist(e$bib)) else NULL,
         self_authors = if (!is.null(e$self_authors)) as.character(unlist(e$self_authors)) else NULL,
         section = if (!is.null(e$section)) as.character(e$section) else NULL,
         max_cluster = if (!is.null(e$max_cluster)) as.integer(e$max_cluster) else NULL)
  })
  names(out) <- names(x)
  out
}

# Optional "imports" section: records exported from other databases (RIS, BibTeX or CSV files), one file
# per search, merged like the downloaded ones. name -> label, short, date (of the export), files.
parse_imports <- function(x, searches, rel) {
  if (is.null(x)) return(NULL)
  if (!is.list(x) || is.null(names(x)) || any(!nzchar(names(x))))
    sr_abort("`imports` must be a named list (database: {label, date, files}).")
  bad <- intersect(names(x), SOURCES)
  if (length(bad)) sr_abort("Import names cannot be built-in sources: %s.", paste(bad, collapse = ", "))
  bad <- names(x)[!valid_name(names(x))]
  if (length(bad)) sr_abort("Invalid search name(s): %s (letters, digits, _; start with a letter).", paste(bad, collapse = ", "))
  out <- lapply(names(x), function(n) {
    e <- x[[n]]
    fl <- e$files
    if (!is.list(fl) || is.null(names(fl))) sr_abort("imports$%s$files must map search names to files.", n)
    unk <- setdiff(names(fl), unique(searches$search))
    if (length(unk)) sr_abort("imports$%s: unknown search(es) %s.", n, paste(unk, collapse = ", "))
    if (is.null(e$date)) sr_abort("imports$%s needs `date` (the date of the export).", n)
    list(label = as.character(e$label %||% n), short = as.character(e$short %||% e$label %||% n),
         date = as_date_chr(e$date, paste0("imports$", n, "$date")),
         files = vapply(fl, function(f) rel(as.character(f), NULL), ""))
  })
  names(out) <- names(x)
  out
}

parse_checklist <- function(x) {
  if (is.null(x)) return(NULL)
  if (!is.list(x) || is.null(names(x))) sr_abort("`checklist` must map PRISMA item numbers to text, e.g. \"24a\": Not registered.")
  lapply(x, function(v) paste(as.character(unlist(v)), collapse = " "))
}

#' Create a new sysrevR project
#'
#' Writes a commented `sysrev.yml` template, an empty `screening_overrides.csv` and a `.gitignore`
#' that keeps caches and keys out of version control.
#' @param path Project folder (created if needed).
#' @param language `"vi"` or `"en"`: language of the template comments and of messages.
#' @param overwrite Overwrite an existing `sysrev.yml`?
#' @return Path to the configuration file (invisible).
#' @examples
#' d <- file.path(tempdir(), "sysrev_demo")
#' f <- sr_init(d, language = "en", overwrite = TRUE)
#' readLines(f, n = 3)
#' @export
sr_init <- function(path = ".", language = c("vi", "en"), overwrite = FALSE) {
  language <- match.arg(language)
  set_lang(language)
  dir.create(path, showWarnings = FALSE, recursive = TRUE)
  tpl <- system.file("templates", paste0("sysrev_", language, ".yml"), package = "sysrevR")
  if (!nzchar(tpl)) sr_abort("Template not found; reinstall sysrevR.")
  f <- file.path(path, "sysrev.yml")
  if (file.exists(f) && !overwrite)
    sr_abort("%s already exists (use overwrite = TRUE).", f)
  file.copy(tpl, f, overwrite = TRUE)
  ov <- file.path(path, "screening_overrides.csv")
  if (!file.exists(ov)) writeLines("id,query,decision,note", ov)
  gi <- file.path(path, ".gitignore")
  add <- c("# sysrevR: raw provider data and keys stay on this computer", "sysrev_cache/", ".env",
           "*_API_KEY.txt", "*INSTTOKEN*.txt")
  old <- if (file.exists(gi)) readLines(gi, warn = FALSE) else character(0)
  writeLines(c(old, setdiff(add, old)), gi)
  say("Created %s. Next: edit it, then sr_set_key(\"scopus\") / sr_set_key(\"wos\") / sr_set_key(\"openalex\"), then sr_run(\"%s\").",
      f, f)
  invisible(f)
}

# ---- query checks --------------------------------------------------------------------------------
check_query <- function(q, where, sources) {
  if (!is.character(q) || length(q) != 1 || !nzchar(trimws(q)))
    sr_abort("%s: empty or invalid query.", where)
  ch <- strsplit(gsub('"[^"]*"', "", q), "")[[1]]      # ignore parentheses inside quoted phrases
  depth <- cumsum((ch == "(") - (ch == ")"))
  if (length(depth) && (any(depth < 0) || depth[length(depth)] != 0))
    sr_abort("%s: unbalanced parentheses in\n  %s", where, q)
  if (lengths(regmatches(q, gregexpr('"', q))) %% 2 != 0)
    sr_abort("%s: odd number of double quotes in\n  %s", where, q)
  if ("openalex" %in% sources && grepl(",", q, fixed = TRUE))
    sr_abort("%s: OpenAlex filters cannot contain a comma:\n  %s", where, q)
  if (grepl("\\b(TS|TITLE-ABS-KEY|DOCTYPE|PUBYEAR)\\s*[=(]", q))
    sr_abort("%s: write only the core boolean string; sysrevR adds the field tags of each database:\n  %s", where, q)
  invisible(TRUE)
}

valid_name <- function(x) grepl("^[A-Za-z][A-Za-z0-9_]*$", x)

parse_searches <- function(lst, role, sources) {
  if (is.null(lst)) return(NULL)
  if (!is.list(lst) || is.null(names(lst)) || any(!nzchar(names(lst))))
    sr_abort("`%s` must be a named list of searches.", role)
  bad <- names(lst)[!valid_name(names(lst))]
  if (length(bad)) sr_abort("Invalid search name(s): %s (letters, digits, _; start with a letter).", paste(bad, collapse = ", "))
  rows <- list(); labels <- character(0)
  for (nm in names(lst)) {
    e <- lst[[nm]]
    if (is.character(e)) { qs <- e; lab <- nm } else if (is.list(e)) {
      qs <- unlist(e$queries %||% e$query); lab <- e$label %||% nm
    } else sr_abort("%s: give a string, a list of strings, or {label, queries}.", nm)
    if (!length(qs)) sr_abort("%s: no query.", nm)
    for (i in seq_along(qs)) check_query(qs[[i]], sprintf("%s[%d]", nm, i), sources)
    labels[nm] <- as.character(lab)
    rows[[nm]] <- data.frame(qid = paste0(nm, "_", seq_along(qs)), search = nm, role = role, idx = seq_along(qs),
                             query = unname(as.character(qs)), stringsAsFactors = FALSE)
  }
  list(table = do.call(rbind, unname(rows)), labels = labels)
}

parse_doc_types <- function(x, default) {
  x <- unlist(x %||% default)
  bad <- setdiff(x, names(DOC_TYPES))
  if (length(bad)) sr_abort("Unknown document type(s): %s. Known: %s.",
                            paste(bad, collapse = ", "), paste(names(DOC_TYPES), collapse = ", "))
  x
}

as_date_chr <- function(x, field) {
  if (is.null(x)) return(NULL)
  x <- as.character(x)
  if (identical(tolower(x), "today")) return(format(Sys.Date(), "%Y-%m-%d"))
  # strict YYYY-MM-DD; suppressWarnings: macOS strptime warns for years before 1902
  d <- if (grepl("^\\d{4}-\\d{2}-\\d{2}$", x)) suppressWarnings(as.Date(x, format = "%Y-%m-%d")) else NA
  if (is.na(d)) sr_abort("%s must be a date YYYY-MM-DD (got '%s').", field, x)
  format(d, "%Y-%m-%d")
}

check_regex <- function(p, field) {
  if (is.null(p) || !nzchar(p)) return(NULL)
  ok <- tryCatch({ grepl(p, "", perl = TRUE); TRUE }, error = function(e) FALSE)
  if (!ok) sr_abort("screening$%s is not a valid regular expression.", field)
  p
}

#' Read and validate a sysrev.yml configuration
#'
#' @param path Path to the YAML file.
#' @param sources Optional override of `sources` in the file, e.g. `c("openalex", "scopus")` for a
#'   preview while another database is still downloading.
#' @return An object of class `sr_config`.
#' @examples
#' f <- system.file("templates", "sysrev_en.yml", package = "sysrevR")
#' cfg <- sr_config(f)
#' cfg
#' cfg$searches[, c("qid", "role", "query")]
#' @export
sr_config <- function(path = "sysrev.yml", sources = NULL) {
  if (!file.exists(path)) sr_abort("Configuration not found: %s (create one with sr_init()).", path)
  y <- tryCatch(yaml::read_yaml(path, eval.expr = FALSE), error = function(e)
    sr_abort("Cannot read %s as YAML: %s", path, conditionMessage(e)))
  if (!is.list(y)) sr_abort("%s is empty.", path)
  set_lang(y$language)
  unk <- setdiff(names(y), KNOWN_FIELDS)
  if (length(unk)) warning(tr("Unknown field(s) ignored in sysrev.yml: "),
                           paste(unk, collapse = ", "), call. = FALSE)
  dir <- normalizePath(dirname(path), mustWork = TRUE)
  rel <- function(p, default) { p <- p %||% default; if (grepl("^(/|~|[A-Za-z]:)", p)) path.expand(p) else file.path(dir, p) }

  project <- as.character(y$project %||% "")
  if (!nzchar(project)) sr_abort("`project` is required.")
  src <- unlist(sources %||% y$sources %||% "openalex")
  bad <- setdiff(src, SOURCES)
  if (length(bad)) sr_abort("Unknown source(s): %s. Use openalex, wos, scopus, pubmed.",
                            paste(bad, collapse = ", "))
  src <- intersect(SOURCES, src)
  from <- as_date_chr(y$from_date %||% "1900-01-01", "from_date")
  to <- as_date_chr(y$to_date, "to_date")

  b <- parse_searches(y$blocks, "block", src)
  if (is.null(b)) sr_abort("At least one block search is required (`blocks`).")
  x <- parse_searches(y$intersections, "intersection", src)
  dup <- intersect(names(b$labels), names(x$labels))
  if (length(dup)) sr_abort("Names used both as block and intersection: %s.", paste(dup, collapse = ", "))

  dt <- y$doc_types %||% list()
  scr <- y$screening %||% list()
  mg <- y$merge %||% list()
  cfg <- structure(list(
    path = normalizePath(path), dir = dir, project = project, title = y$title %||% "",
    language = sr_lang(), sources = src, tag = paste(src, collapse = "_"),
    from_date = from, to_date = to,
    doc_types = list(block = parse_doc_types(dt$blocks, "article"),
                     intersection = parse_doc_types(dt$intersections, dt$blocks %||% "article")),
    searches = rbind(b$table, x$table),
    labels = c(b$labels, x$labels),
    blocks = names(b$labels), intersections = names(x$labels) %||% character(0),
    screening = list(include = check_regex(scr$include, "include"), exclude = check_regex(scr$exclude, "exclude"),
                     include_label = scr$include_label %||% tr("no inclusion term in the title"),
                     exclude_label = scr$exclude_label %||% tr("matches an exclusion term"),
                     overrides = if (!is.null(scr$overrides)) rel(scr$overrides, NULL) else file.path(dir, "screening_overrides.csv")),
    merge = list(title_min_chars = as.integer(mg$title_min_chars %||% 20L), year_tolerance = as.integer(mg$year_tolerance %||% 1L),
                 enrich_title_similarity = as.numeric(mg$enrich_title_similarity %||% 0.95)),
    wos = list(db = y$wos$db %||% "WOS", editions = y$wos$editions %||% "",
               requests_per_second = as.numeric(y$wos$requests_per_second %||% 1)),
    scopus = list(count = as.integer(y$scopus$count %||% 200L)),
    openalex = list(per_page = as.integer(y$openalex$per_page %||% 200L)),
    biblio = list(recent_year = as.integer(y$biblio$recent_year %||% 2020L), top_n = as.integer(y$biblio$top_n %||% 8L),
                  first_year = as.integer(y$biblio$first_year %||% 2000L),
                  keywords_n = as.integer(y$biblio$keywords_n %||% 40L), thematic_n = as.integer(y$biblio$thematic_n %||% 250L),
                  thematic_minfreq = as.integer(y$biblio$thematic_minfreq %||% 5L),
                  short = unlist(y$biblio$short_labels %||% list()), timeline = y$biblio$timeline_intersection %||% NULL),
    mentions = NULL,
    latex = list(prefix = as.character(y$latex$prefix %||% "Sr"), copy_to = if (!is.null(y$latex$copy_to)) rel(y$latex$copy_to, NULL) else NULL),
    cache_dir = rel(y$cache_dir, "sysrev_cache"),
    output_root = rel(y$output_dir, "sysrev_output")), class = "sr_config")
  cfg$mentions <- parse_mentions(y$mentions, cfg$blocks)
  cfg$manuscripts <- parse_manuscripts(y$manuscripts)
  cfg$checklist <- parse_checklist(y$checklist)
  cfg$review <- parse_review(y$review)
  cfg$imports <- parse_imports(y$imports, cfg$searches, rel)
  .sr$import_label <- lapply(cfg$imports, function(e) e$label)
  .sr$import_short <- lapply(cfg$imports, function(e) e$short)
  if (length(cfg$imports)) cfg$tag <- paste(c(cfg$sources, names(cfg$imports)), collapse = "_")
  if (!grepl("^[A-Za-z]+$", cfg$latex$prefix))
    sr_abort("latex$prefix must contain letters only.")
  cfg$output_dir <- file.path(cfg$output_root, cfg$tag)
  cfg
}

#' @export
print.sr_config <- function(x, ...) {
  cat(tr("sysrevR project: "), x$project, "\n", sep = "")
  cat(tr("  sources:   "), paste(src_short(x$sources), collapse = " + "), "\n", sep = "")
  cat(tr("  period:    "), x$from_date, " - ", x$to_date %||% tr("search date"), "\n", sep = "")
  s <- x$searches
  cat(tr("  blocks:    "), length(x$blocks), " (", sum(s$role == "block"), tr(" queries)"), "\n", sep = "")
  cat(tr("  intersect: "), length(x$intersections), "\n", sep = "")
  cat(tr("  output:    "), x$output_dir, "\n", sep = "")
  invisible(x)
}

# Folders used by the pipeline.
sr_dirs <- function(cfg) {
  d <- list(cache = cfg$cache_dir, enrich = file.path(cfg$cache_dir, "enrich"), out = cfg$output_dir,
            merge = file.path(cfg$output_dir, "merge"), prisma = file.path(cfg$output_dir, "prisma"),
            biblio = file.path(cfg$output_dir, "biblio"), figures = file.path(cfg$output_dir, "figures"),
            latex = file.path(cfg$output_dir, "latex"))
  for (p in d) dir.create(p, showWarnings = FALSE, recursive = TRUE)
  for (s in SOURCES) dir.create(file.path(cfg$cache_dir, s), showWarnings = FALSE, recursive = TRUE)
  d
}
