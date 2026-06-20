#' Scrape all comments from a thread by URL
#' @export
scrape_reddit_comments <- function(thread_url,
                                   subreddit,
                                   save_local = FALSE,
                                   save_local_directory,
                                   save_to_db = FALSE) {

  # TODO: add check to see if the file already exists at save_local_directory maybe?

  thread_short_name <- gsub(".*/r/", "r/", thread_url)
  logger::log_debug(paste0("Scraping comments from ", substr(thread_short_name, 1, 60), "..."))

  client_id <- Sys.getenv("REDDIT_CLIENT_ID")
  secret <- Sys.getenv("REDDIT_SECRET")
  username <- Sys.getenv("REDDIT_USERNAME")
  password <- Sys.getenv("REDDIT_PASSWORD")
  user_agent <- Sys.getenv("REDDIT_USER_AGENT", unset = paste0("redditR:v1.0"))

  py_script_path <- system.file("python", "reddit_comment_scraper.py", package = "redditR")
  reticulate::source_python(py_script_path)
  
  result <- reticulate::py$scrape_reddit_comments(
    thread_url = thread_url,
    client_id = client_id,
    client_secret = secret,
    username = username,
    password = password,
    user_agent = user_agent
  )

  if(length(result) == 0) {
    logger::log_warn("This thread had no non-removed comments.")
    return(tibble::tibble())
  }

  result <- result |>
    dplyr::as_tibble() |>
    dplyr::mutate(
      edited_timestamp = as.POSIXct(edited, tz = "America/Chicago"),
      comment_timestamp = as.POSIXct(time_unix, tz = "America/Chicago"),
      scrape_timestamp = as.POSIXct(scrape_timestamp, tz = "America/Chicago")
    ) |>
    dplyr::select(-c(time_unix, edited))

  logger::log_debug("Thread scraped successfully!")

  # Save locally if needed...
  if(save_local){
    submission_title <- result$title[1]
    post_date <- format(min(result$comment_timestamp, na.rm = TRUE), "%Y-%m-%d")
    
    local_name <- paste0(save_local_directory,
                         gsub("\\.|\\/\amp;", "", substr(submission_title,
                                                         start = 1, stop = 60)),
                         "-", post_date, ".rds")

    readr::write_rds(result, file = local_name)

    logger::log_success(paste0("Saved to '", local_name, "'!"))
  }

  # Save to db if needed...
  save_to_db_table <- paste0("r_", tolower(subreddit), "_comments")
  if(save_to_db){
    redditR::save_to_db(data = result,
                        table_name = save_to_db_table,
                        primary_key = "comment_id")
  }

  return(result)

}
