#' Pull a table reference from the reddit_data database
#' @export
db_pull <- function(schema = "reddit_data",
                    table,
                    host = Sys.getenv("REDDIT_DATA_DB_HOST", unset = "localhost"),
                    port = 5432,
                    dbname = Sys.getenv("REDDIT_DATA_DB_NAME", unset = "reddit_db"),
                    user = Sys.getenv("REDDIT_DATA_DB_USERNAME"),
                    password = Sys.getenv("REDDIT_DATA_DB_PW")) {

  con <- DBI::dbConnect(
    RPostgres::Postgres(),
    host = host,
    port = port,
    dbname = dbname,
    user = user,
    password = password
  )

  table <- dplyr::tbl(con, dbplyr::in_schema(schema, table))

  return(table)

}

#' Collect a database table reference into a local tibble (optionally to CST)
#' @export
db_collect <- function(table,
                           .convert_to_cst = TRUE){
  
  result_raw <- table |>
    dplyr::collect()
  
  if (.convert_to_cst){
    result <- result_raw |>
      dplyr::mutate(
        dplyr::across(
          .cols = tidyr::ends_with("_timestamp"),
          .fns =  ~lubridate::with_tz(.x, tzone = "America/Chicago")
        )
      )
  }
  
  return(result)
}
