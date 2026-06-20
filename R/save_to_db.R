#' Upsert scraped data into a db table
#' @export
save_to_db <- function(data,
                       by = primary_key,
                       db_name = Sys.getenv("REDDIT_DATA_DB_NAME", unset = "reddit_db"),
                       db_host = Sys.getenv("REDDIT_DATA_DB_HOST", unset = "localhost"),
                       db_port = 5432,
                       table_name,
                       primary_key,
                       schema_name = "reddit_data") {

  tryCatch({

    logger::log_debug("Connecting to database...")

    con <- DBI::dbConnect(
      RPostgres::Postgres(),
      dbname = db_name,
      host = db_host,
      port = db_port,
      user = Sys.getenv("REDDIT_DATA_DB_USERNAME"),
      password = Sys.getenv("REDDIT_DATA_DB_PW")
    )

    table_ref <- dplyr::tbl(con, dbplyr::in_schema(schema_name, table_name))

    logger::log_debug("Writing data to database...")
    
    dplyr::rows_upsert(
      x = table_ref,
      y = data,
      by = primary_key,
      copy = TRUE,
      in_place = TRUE
    )

    DBI::dbDisconnect(con)

    logger::log_success("Data successfully saved to database!")

  }, error = function(e) {
    logger::log_error(paste0("Failed to save to database: ", e$message))
  })

  invisible(NULL)
}

