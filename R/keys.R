# API keys are never part of sysrev.yml. They are looked up, in this order, in
#   1. environment variables (for example set in ~/.Renviron),
#   2. the system keyring (macOS Keychain, Windows Credential Manager) through the 'keyring' package,
#   3. a `.env` file in the project folder or one of its parents (KEY=value lines).
# Keys are never printed, written to logs, or put in URLs other than OpenAlex's own `api_key` parameter.

.sr_keys <- data.frame(
  name = c("openalex", "openalex_mailto", "wos", "scopus", "scopus_insttoken", "pubmed"),
  var = c("OPENALEX_API_KEY", "OPENALEX_MAILTO", "WOS_API_KEY", "ELSEVIER_API_KEY", "ELSEVIER_INSTTOKEN", "NCBI_API_KEY"),
  source = c("openalex", "openalex", "wos", "scopus", "scopus", "pubmed"),
  required = c(FALSE, FALSE, TRUE, TRUE, FALSE, FALSE),
  label = c("OpenAlex API key", "OpenAlex contact e-mail (polite pool)", "Web of Science Starter API key",
            "Elsevier (Scopus) API key", "Elsevier institutional token", "NCBI (PubMed) API key"),
  stringsAsFactors = FALSE)

KEYRING_SERVICE <- "sysrevR"

key_var <- function(name) {
  i <- match(name, .sr_keys$name)
  if (is.na(i)) i <- match(name, .sr_keys$var)
  if (is.na(i)) sr_abort("Unknown key '%s'. Use one of: %s.",
                         name, paste(.sr_keys$name, collapse = ", "))
  .sr_keys$var[i]
}

has_keyring <- function() requireNamespace("keyring", quietly = TRUE)

read_dotenv <- function(var, start) {
  d <- normalizePath(start, mustWork = FALSE)
  for (i in 1:7) {
    f <- file.path(d, ".env")
    if (file.exists(f)) {
      line <- grep(paste0("^\\s*(export\\s+)?", var, "\\s*="), readLines(f, warn = FALSE), value = TRUE)
      if (length(line)) return(gsub("^['\"]|['\"]$", "", trimws(sub("^[^=]*=", "", line[1]))))
    }
    up <- dirname(d)
    if (identical(up, d)) break
    d <- up
  }
  ""
}

key_lookup <- function(var, start = getwd()) {
  v <- Sys.getenv(var, "")
  if (nzchar(v)) return(list(value = v, where = "environment"))
  if (has_keyring()) {
    v <- tryCatch(keyring::key_get(KEYRING_SERVICE, var), error = function(e) "")
    if (nzchar(v)) return(list(value = v, where = "keyring"))
  }
  v <- read_dotenv(var, start)
  if (nzchar(v)) return(list(value = v, where = ".env"))
  list(value = "", where = "")
}

#' Get an API key (internal use by the search functions)
#'
#' Returns the key as a string, or `""` when it is not set. The value is never printed.
#' @param name One of `"openalex"`, `"openalex_mailto"`, `"wos"`, `"scopus"`, `"scopus_insttoken"`, `"pubmed"`
#'   (or the environment-variable name, e.g. `"ELSEVIER_API_KEY"`).
#' @param start Folder from which a `.env` file is searched upwards.
#' @return A character string (invisible).
#' @examples
#' \dontrun{
#' nchar(sr_get_key("scopus")) > 0   # TRUE when a Scopus key is available; the key itself is not shown
#' }
#' @export
sr_get_key <- function(name, start = getwd()) invisible(key_lookup(key_var(name), start)$value)

#' Store an API key in the system keyring (or in ~/.Renviron)
#'
#' Asks for the key with a masked prompt and stores it under the service name `"sysrevR"` in the
#' system keyring. Without the 'keyring' package, or with `store = "renviron"`, the key is appended to
#' `~/.Renviron` (restart R afterwards). The key is never echoed.
#' @details Nothing is written unless the user calls this function. With `store = "renviron"` the user's
#'   `~/.Renviron` is modified (one `NAME=value` line per key, file permissions 600); remove the line to undo.
#'   With the keyring, delete the entry with `keyring::key_delete("sysrevR", "<NAME>")`.
#' @param name Which key: `"openalex"`, `"openalex_mailto"`, `"wos"`, `"scopus"`, `"scopus_insttoken"`, `"pubmed"`.
#' @param value The key. Leave `NULL` to be asked interactively (recommended: the key then does not end
#'   up in your R history).
#' @param store `"keyring"` (default when available) or `"renviron"`.
#' @return `TRUE` (invisible) when stored.
#' @examples
#' \dontrun{
#' sr_set_key("scopus")                       # system keyring, masked prompt
#' sr_set_key("wos", store = "renviron")      # appends WOS_API_KEY=... to ~/.Renviron
#' }
#' @export
sr_set_key <- function(name, value = NULL, store = c("keyring", "renviron")) {
  var <- key_var(name)
  store <- match.arg(store)
  if (store == "keyring" && !has_keyring()) {
    say("Package 'keyring' is not installed; storing in ~/.Renviron instead.")
    store <- "renviron"
  }
  lab <- .sr_keys$label[.sr_keys$var == var]
  if (is.null(value)) {
    if (!interactive()) sr_abort("Pass `value` or run interactively.")
    prompt <- paste0(lab, tr(" (input hidden): "))
    value <- if (requireNamespace("askpass", quietly = TRUE)) askpass::askpass(prompt) else readline(prompt)
  }
  value <- trimws(value %||% "")
  if (!nzchar(value)) sr_abort("Empty key: nothing stored.")
  if (store == "keyring") {
    keyring::key_set_with_value(KEYRING_SERVICE, var, password = value)
    say("%s stored in the system keyring (service 'sysrevR', name %s).", lab, var)
  } else {
    f <- path.expand("~/.Renviron")
    old <- if (file.exists(f)) readLines(f, warn = FALSE) else character(0)
    old <- old[!grepl(paste0("^\\s*", var, "\\s*="), old)]
    writeLines(c(old, paste0(var, "=", value)), f)
    Sys.chmod(f, "600")
    do.call(Sys.setenv, stats::setNames(list(value), var))
    say("%s written to ~/.Renviron (permissions 600). It is active in this session; restart R in new ones.", lab)
  }
  invisible(TRUE)
}

#' Which API keys are available (values are never shown)
#' @param start Folder from which a `.env` file is searched upwards.
#' @return A data frame: key, variable, required-for source, found, where.
#' @examples
#' \dontrun{
#' sr_key_status()
#' }
#' @export
sr_key_status <- function(start = getwd()) {
  out <- .sr_keys[, c("name", "var", "source", "required")]
  lk <- lapply(out$var, key_lookup, start = start)
  out$found <- vapply(lk, function(x) nzchar(x$value), logical(1))
  out$where <- vapply(lk, function(x) x$where, "")
  out
}

#' Move keys from an old text file into the keyring
#'
#' Reads a plain-text file in which each key follows a comment line naming its source, for example
#' \preformatted{
#' # Scopus key
#' 0123abcd...
#' # OpenAlex key
#' ...
#' # WoS key
#' ...
#' }
#' (the layout of the key files used before sysrevR), or a one-key file named after the variable
#' (`ELSEVIER_API_KEY.txt`). Lines after the first non-key line (e.g. R code) are ignored. Keys are
#' stored with [sr_set_key()]; nothing is printed. Delete the text file afterwards.
#' @param file Path to the text file.
#' @param store Passed to [sr_set_key()].
#' @return Names of the keys imported (invisible).
#' @examples
#' \dontrun{
#' sr_import_keys("ELSEVIER_API_KEY.txt", store = "renviron")
#' file.remove("ELSEVIER_API_KEY.txt")
#' }
#' @export
sr_import_keys <- function(file, store = c("keyring", "renviron")) {
  store <- match.arg(store)
  if (!file.exists(file)) sr_abort("File not found: %s", file)
  L <- trimws(readLines(file, warn = FALSE))
  guess <- function(txt) {
    t <- tolower(txt)
    if (grepl("insttoken|institutional", t)) return("scopus_insttoken")
    if (grepl("mailto|e-?mail", t)) return("openalex_mailto")
    if (grepl("scopus|elsevier", t)) return("scopus")
    if (grepl("openalex", t)) return("openalex")
    if (grepl("\\bwos\\b|web of science|clarivate", t)) return("wos")
    if (grepl("ncbi|pubmed|entrez", t)) return("pubmed")
    NA_character_
  }
  from_name <- {
    b <- toupper(tools::file_path_sans_ext(basename(file)))
    i <- match(b, .sr_keys$var); if (is.na(i)) NA_character_ else .sr_keys$name[i]
  }
  is_key <- function(s) nzchar(s) && !grepl("\\s", s) && nchar(s) >= 16 && !grepl("[<(=\"']", s) &&
    !grepl("PASTE|DAN_KHOA", s)
  # A one-key file named after its variable (WOS_API_KEY.txt) is identified by its name, not by its
  # comment lines (old templates carried a wrong comment); multi-key files are identified by comments.
  n_keys <- sum(vapply(L[!startsWith(L, "#")], is_key, TRUE))
  if (n_keys == 1 && !is.na(from_name)) {
    k <- L[!startsWith(L, "#")][vapply(L[!startsWith(L, "#")], is_key, TRUE)][1]
    sr_set_key(from_name, value = k, store = store)
    say("Imported: %s. You can now delete %s (it still contains the key).", from_name, basename(file))
    return(invisible(from_name))
  }
  got <- character(0); cur <- from_name
  for (s in L) {
    if (!nzchar(s)) next
    if (startsWith(s, "#")) { g <- guess(s); if (!is.na(g)) cur <- g; next }
    if (!is_key(s)) break                     # first line that is not a key (e.g. R code): stop
    if (is.na(cur) || cur %in% got) next
    sr_set_key(cur, value = s, store = store); got <- c(got, cur); cur <- NA_character_
  }
  if (!length(got)) say("No key recognised in %s.", basename(file)) else
    say("Imported: %s. You can now delete %s (it still contains the keys).", paste(got, collapse = ", "), basename(file))
  invisible(got)
}
