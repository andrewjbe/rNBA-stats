#' Scrape ~1,000 latest submissions / posts from a given sub
#' @export
scrape_reddit_submissions <- function(subreddit,
                                      sort_by = "new",
                                      timeframe = "all",
                                      search_term = NA,
                                      save_to_db = FALSE,
                                      save_to_db_table = paste0("r_", tolower(subreddit), "_submissions")) {

  if (!is.character(subreddit) || length(subreddit) != 1) {
    stop("'subreddit' must be a single character string.", call. = FALSE)
  }

  valid_sort_options <- c("hot", "new", "top", "rising", "controversial")
  if (!sort_by %in% valid_sort_options) {
    stop("'sort_by' must be one of: ", paste(valid_sort_options, collapse = ", "), call. = FALSE)
  }

  valid_timeframe_options <- c("hour", "day", "week", "month", "year", "all")
  if (!timeframe %in% valid_timeframe_options) {
    stop("'timeframe' must be one of: ", paste(valid_timeframe_options, collapse = ", "), call. = FALSE)
  }

  logger::log_debug(paste0("Scraping submissions from r/", subreddit, " sorted by ", sort_by, "..."))

  client_id <- Sys.getenv("REDDIT_CLIENT_ID")
  secret <- Sys.getenv("REDDIT_SECRET")
  username <- Sys.getenv("REDDIT_USERNAME")
  password <- Sys.getenv("REDDIT_PASSWORD")
  user_agent <- Sys.getenv("REDDIT_USER_AGENT", unset = paste0("redditR:v1.0"))

  py_script_path <- system.file("python", "reddit_submission_scraper.py", package = "redditR")
  reticulate::source_python(py_script_path)

  result <- reticulate::py$scrape_reddit_submissions(
    subreddit_name = subreddit,
    client_id = client_id,
    client_secret = secret,
    username = username,
    password = password,
    user_agent = user_agent,
    sort = sort_by,
    timeframe = timeframe
  )
  
  result <- result |>
    dplyr::as_tibble() |>
    dplyr::mutate(
     submission_timestamp = as.POSIXct(submission_timestamp, tz = "America/Chicago"),
     scrape_timestamp = as.POSIXct(scrape_timestamp, tz = "America/Chicago")
    )

  if(nrow(result) == 0) {
    logger::log_warn("No submissions found for this request.")
    return(tibble::tibble())
  }

  logger::log_debug("Submissions scraped successfully!")

  if (save_to_db){
    redditR::save_to_db(data = result,
                        table_name = save_to_db_table,
                        primary_key = "id")
  }
  
  return(result)
  
}
