# Render game-thread-summary.qmd for every NBA playoff series so far

suppressMessages({
  library(dplyr)
  library(stringr)
})

devtools::load_all(".")

SEASON <- 2026

round_label <- function(headline) {
  prefix <- sub(" - Game.*$", "", headline)
  dplyr::case_when(
    grepl("1st Round", prefix)   ~ "First Round",
    grepl("Semifinals", prefix)  ~ "Conference Semifinals",
    grepl("Conf(\\.| ) Finals|East Finals|West Finals", prefix) ~ "Conference Finals",
    grepl("NBA Finals", prefix)  ~ "NBA Finals",
    TRUE                         ~ prefix
  )
}

round_order <- c("First Round", "Conference Semifinals", "Conference Finals", "NBA Finals")

playoff_series <- hoopR::load_nba_schedule(SEASON) |>
  dplyr::filter(season_type == 3, status_type_completed) |>
  dplyr::mutate(
    round = round_label(notes_headline),
    pair  = purrr::map2_chr(home_display_name, away_display_name,
                            ~paste(sort(c(.x, .y)), collapse = " vs. "))
  ) |>
  dplyr::group_by(round, pair) |>
  dplyr::summarise(games = dplyr::n(), last_game = max(game_date), .groups = "drop") |>
  dplyr::arrange(factor(round, levels = round_order), last_game) |>
  dplyr::transmute(series = pair, round) |>
  dplyr::filter(round == "NBA Finals") # pick round here to render just one

qmd_path <- here::here("inst", "reports", "nba", "game-thread-summary.qmd")
out_dir  <- here::here("inst", "reports", "nba", "playoff_series")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

for (i in seq_len(nrow(playoff_series))) {
  s <- playoff_series[i, ]
  cli::cli_alert_info("Rendering: {s$series} ({s$round})")

  slug <- str_replace_all(s$series, "[^A-Za-z0-9]+", "_") |> str_replace_all("_+$", "")
  out_html <- paste0(slug, ".html")

  tryCatch(
    quarto::quarto_render(
      input = qmd_path,
      output_file = out_html,
      execute_params = list(
        series    = s$series,
        round     = s$round,
        alt_color = FALSE
      )
    ),
    error = function(e) { cli::cli_alert_warning("  failed: {conditionMessage(e)}") }
  )

  rendered <- file.path(dirname(qmd_path), out_html)
  if (file.exists(rendered)) {
    file.rename(rendered, file.path(out_dir, out_html))
  }
}
