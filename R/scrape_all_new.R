#' Scrape All New Submissions and Comments from a sub
#' @export
scrape_all_new <- function(subreddit,
                           log_path,
                           sort_by = "new",
                           timeframe = "all",
                           db_table_comments = paste0("r_", tolower(subreddit), "_comments"),
                           db_table_submissions = paste0("r_", tolower(subreddit), "_submissions"),
                           lock_file = paste0("/tmp/redditR_", tolower(subreddit), "_lock")) {

  # set up logs
  if(!fs::file_exists(log_path)){
    tryCatch({
      fs::file_create(path = log_path)
    }, error = function(e) {
      message(paste("Failed to create log file:", e$message))
      stop("Cannot continue without log file")
    })
  }
  
  logger::log_appender(logger::appender_tee(file = log_path, max_lines = 100000))
  
  # Check for lock file to prevent multiple from going at once
  if (fs::file_exists(lock_file)) {
    lock_file_age <- difftime(Sys.time(), fs::file_info(lock_file)$modification_time, units = "hours")
    
    # 16 hour timeout
    if (lock_file_age < 16) {
      message(paste0("Another instance appears to be running. Lock file exists at ", lock_file))
      logger::log_warn(paste0("[!!!] Another instance appears to be running (lock file created ", 
                             round(lock_file_age, 1), " hours ago). Exiting."))
      return(invisible(NULL))
    } else {
      logger::log_warn(paste0("Found stale lock file (", round(lock_file_age, 1), 
                             " hours old). Removing and continuing."))
      fs::file_delete(lock_file)
    }
  }

  tryCatch({
    fs::file_create(lock_file)
    on.exit(if(fs::file_exists(lock_file)) fs::file_delete(lock_file), add = TRUE)
  }, error = function(e) {
    logger::log_error(paste0("Failed to create lock file: ", e$message))
  })
  
  start_time <- Sys.time()
  
  logger::log_info("\n\n\n")
  logger::log_info(paste0("Script starting up at ", lubridate::now(), "...\n",
                          "========================================================================="))
  
  if (Sys.getenv("REDDIT_CLIENT_ID") == "" || Sys.getenv("REDDIT_SECRET") == "") {
    logger::log_error("Missing required environment variables: REDDIT_CLIENT_ID and/or REDDIT_SECRET")
    stop("Missing required environment variables: REDDIT_CLIENT_ID and/or REDDIT_SECRET")
  }
  
  if (Sys.getenv("REDDIT_USERNAME") == "" || Sys.getenv("REDDIT_PASSWORD") == "") {
    logger::log_warn("Missing authentication credentials: REDDIT_USERNAME and/or REDDIT_PASSWORD. This may result in rate limiting.")
  } else {
    logger::log_info(paste0("Attempting to scrape as 'u/", Sys.getenv("REDDIT_USERNAME"), "'..."))
  }
  
  # Scrape submissions
  logger::log_info(paste0("Scraping latest 1,000 submissions from r/", subreddit, "..."))
  submissions <- tryCatch({
    redditR::scrape_reddit_submissions(
      subreddit = subreddit,
      sort_by = sort_by,
      timeframe = timeframe,
      save_to_db = TRUE,
      save_to_db_table = db_table_submissions
    )
  }, error = function(e) {
    logger::log_error(paste0("Failed to scrape submissions: ", e$message))
    stop(paste0("Fatal error scraping submissions: ", e$message))
  })
  
  logger::log_success(paste0("Submissions retrieved from r/", subreddit, "! Total count: ", nrow(submissions)))
  
  if (nrow(submissions) == 0) {
    logger::log_warn("No submissions retrieved. Ending process early.")
    stop_time <- Sys.time()
    total_time <- format(stop_time - start_time)
    logger::log_info(paste0("Script completed at ", lubridate::now(), " in ", total_time, " with no submissions.\n",
                            "========================================================================="))
    return(invisible(NULL))
  }
  
  # Process all submissions
  for (i in 1:nrow(submissions)) {
    submission_url <- paste0("https://www.reddit.com", submissions$permalink[i])
    
    logger::log_info(
      "{msg}",
      msg = sprintf(
        "\n---------------------------------------------------------\nProcessing submission %s of %s:\n'%s' > %s",
        format(i, big.mark = ","),
        format(nrow(submissions), big.mark = ","),
        submissions$title[i],
        submissions$url[i]
      )
    )
    
    tryCatch({
      redditR::scrape_reddit_comments(
        thread_url = submission_url,
        save_to_db = TRUE,
        subreddit = subreddit
      )
    }, error = function(e) {
      logger::log_error(paste0("Failed to scrape comments for submission ", i, "/", nrow(submissions), ": ", e$message))
      logger::log_info("Continuing to next submission")
    })

    logger::log_debug(paste0("Waiting 3 seconds before next submission..."))
    Sys.sleep(3)
  }
  
  stop_time <- Sys.time()
  total_time <- format(stop_time - start_time)
  
  logger::log_info(paste0("Script completed at ", lubridate::now(), " in ", total_time, "!\n",
                          "========================================================================="))
  
  invisible(NULL)
}