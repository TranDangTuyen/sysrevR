# HTTP GET returning parsed JSON. Keys travel in headers (WoS, Scopus) and are redacted by httr2; the
# OpenAlex key is a URL parameter by design of that API, so URLs are never printed.
#   400/401/403/404 -> error of class sr_http_error (status kept in $status, server message in $body)
#   429             -> retried with back-off; after `max_429` replies, error of class sr_quota_error
#   5xx / network   -> retried with exponential back-off, then sr_http_error

sr_http_error <- function(label, status, body, class = NULL) {
  body <- substr(gsub("\\s+", " ", body %||% ""), 1, 400)
  structure(class = c(class, "sr_http_error", "sr_error", "error", "condition"),
            list(message = sprintf("%s HTTP %s: %s", label, status, body), call = NULL, status = status, body = body))
}

http_get_json <- function(url, headers = character(0), label = "", tries = 6, max_429 = tries, sleep = Sys.sleep) {
  n429 <- 0L
  redact <- intersect(names(headers), c("X-ApiKey", "X-ELS-APIKey", "X-ELS-Insttoken"))
  for (k in seq_len(tries)) {
    req <- httr2::request(url)
    if (length(headers)) req <- httr2::req_headers(req, !!!as.list(headers), .redact = redact)
    req <- httr2::req_error(req, is_error = function(resp) FALSE)
    req <- httr2::req_user_agent(req, paste0("sysrevR/", utils::packageVersion("sysrevR"), " (R package)"))
    resp <- tryCatch(httr2::req_perform(req), error = function(e) e)
    if (inherits(resp, "error")) {
      wait <- 2^k
      say("  %s network error (%s) - retrying in %ds", "  %s lỗi mạng (%s) - thử lại sau %ds",
          label, substr(conditionMessage(resp), 1, 80), wait)
      sleep(wait); next
    }
    st <- httr2::resp_status(resp)
    body <- tryCatch(httr2::resp_body_string(resp, encoding = "UTF-8"), error = function(e) "")
    if (st == 200) return(jsonlite::fromJSON(body, simplifyVector = FALSE))
    if (st %in% c(400, 401, 403, 404)) stop(sr_http_error(label, st, body))
    if (st == 429) {
      n429 <- n429 + 1L
      if (n429 > max_429) stop(sr_http_error(label, st, body, class = "sr_quota_error"))
    }
    wait <- if (st == 429) 15 * k else 2^k
    say("  %s HTTP %d - retrying in %ds", "  %s HTTP %d - thử lại sau %ds", label, st, wait)
    sleep(wait)
  }
  stop(sr_http_error(label, "?", tr(paste("no answer after", tries, "attempts"), paste("không có phản hồi sau", tries, "lần thử"))))
}

# One request, status code only (key checks).
http_status <- function(url, headers = character(0)) {
  redact <- intersect(names(headers), c("X-ApiKey", "X-ELS-APIKey", "X-ELS-Insttoken"))
  req <- httr2::request(url)
  if (length(headers)) req <- httr2::req_headers(req, !!!as.list(headers), .redact = redact)
  req <- httr2::req_error(req, is_error = function(resp) FALSE)
  resp <- tryCatch(httr2::req_perform(req), error = function(e) NULL)
  if (is.null(resp)) NA_integer_ else as.integer(httr2::resp_status(resp))
}

enc <- function(x) utils::URLencode(x, reserved = TRUE)
