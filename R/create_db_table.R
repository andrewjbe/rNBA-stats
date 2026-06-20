#' Create empty submissions/comments tables for a subreddit
#' @export
create_db_table <- function(subreddit, .dry_run = TRUE, con = NULL) {

  if (is.null(con)) {
    con <- DBI::dbConnect(
      RPostgres::Postgres(),
      dbname = Sys.getenv("REDDIT_DATA_DB_NAME", unset = "reddit_db"),
      host = Sys.getenv("REDDIT_DATA_DB_HOST", unset = "localhost"),
      port = 5432,
      user = Sys.getenv("REDDIT_DATA_DB_USERNAME"),
      password = Sys.getenv("REDDIT_DATA_DB_PW")
    )
  }
  
  sub_tbl <- paste0("r_", tolower(subreddit), "_submissions")
  com_tbl <- paste0("r_", tolower(subreddit), "_comments")
  
  if (DBI::dbExistsTable(con, DBI::Id(schema = "reddit_data", table = sub_tbl))) {
    stop(sprintf("Table %s already exists!", sub_tbl))
  }
  if (DBI::dbExistsTable(con, DBI::Id(schema = "reddit_data", table = com_tbl))) {
    stop(sprintf("Table %s already exists!", com_tbl))
  }
  
  submissions <- redditR::scrape_reddit_submissions(subreddit = subreddit, save_to_db = FALSE) |>
    dplyr::select(id, title, text, url, author, subreddit, submission_timestamp,
                  score, n_upvotes, upvote_ratio, n_comments,
                  permalink, is_self, is_video, stickied, locked,
                  scrape_timestamp)
  logger::log_info(paste0("Scraped submissions for r/", subreddit, ": ", nrow(submissions), " rows."))
  
  # test:
  perma <- submissions |> dplyr::slice_max(order_by = n_comments, n = 1, with_ties = FALSE) |> dplyr::pull(permalink)
  link <- paste0("https://www.reddit.com", perma)
  
  comments <- redditR::scrape_reddit_comments(link, subreddit = subreddit) |>
    dplyr::select(comment_id, body, author, flair, score, permalink, comment_timestamp,
                  title, subreddit, submission_id, submission_permalink,
                  depth, parent_id,
                  is_submitter, is_root, stickied, edited_timestamp,
                  scrape_timestamp)
  logger::log_info(paste0("Scraped comments for r/", subreddit, ": ", nrow(comments), " rows."))
  
  submissions_empty <- submissions[0, ]
  comments_empty <- comments[0, ]
  
  if (.dry_run) {
    logger::log_info(paste0("Submissions table: ", sub_tbl))
    print(str(submissions_empty))
    logger::log_info(paste0("Comments table: ", com_tbl))
    print(str(comments_empty))
    return(invisible(list(submissions = submissions_empty, comments = comments_empty)))
  }
  
  DBI::dbWriteTable(
    conn = con,
    name = DBI::Id(schema = "reddit_data", table = sub_tbl),
    value = submissions_empty,
    overwrite = !.dry_run
  )
  DBI::dbWriteTable(
    conn = con,
    name = DBI::Id(schema = "reddit_data", table = com_tbl),
    value = comments_empty,
    overwrite = !.dry_run
  )
  
  # Set pks
  pk_sql_sub <- sprintf(
    "ALTER TABLE reddit_data.%s ADD PRIMARY KEY (id);",
    sub_tbl
  )
  pk_sql_com <- sprintf(
    "ALTER TABLE reddit_data.%s ADD PRIMARY KEY (comment_id);",
    com_tbl
  )
  DBI::dbExecute(con, pk_sql_sub)
  DBI::dbExecute(con, pk_sql_com)
  
  logger::log_success(paste0("Created tables: ", sub_tbl, " and ", com_tbl, " with primary keys."))
  
  invisible(TRUE)

  }
