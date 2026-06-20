#' Parse team names 
#' @export
parse_team <- function(full_name, teams_df) {
  match <- teams_df |>
    dplyr::filter(
      display_name == full_name |
        short_name   == full_name |
        nickname     == full_name |
        team         == full_name
    )
  if (nrow(match) == 0) {
    match <- teams_df |>
      dplyr::filter(stringr::str_detect(display_name, stringr::fixed(full_name, ignore_case = TRUE)))
  }
  if (nrow(match) == 0) {
    warning("parse_team(): no match for '", full_name, "'", call. = FALSE)
    blank <- teams_df[1, ]
    blank[] <- NA
    return(blank)
  }
  match[1, ]
}

#' quantify difference between two colors (to determine if we need alts)
#' @export
color_distance <- function(c1, c2) {
  r1 <- grDevices::col2rgb(c1) / 255
  r2 <- grDevices::col2rgb(c2) / 255
  sqrt(sum((r1 - r2)^2))
}

#' arbitrary ref complaint scale
#' @export
rate_complaints <- function(p) {
  dplyr::case_when(
    p <  0.030              ~ "Clear",
    p >= 0.030 & p <  0.045 ~ "Chill",
    p >= 0.045 & p <  0.060 ~ "Mixed",
    p >= 0.060 & p <  0.075 ~ "Testy",
    p >= 0.075 & p <  0.090 ~ "Heated",
    p >= 0.090              ~ "Toxic"
  )
}

#' ggplot theme 
#' @export
theme_report <- function(base_size = 16) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      plot.title          = ggplot2::element_text(face = "bold", hjust = 0.5,
                                                  size = base_size + 6, color = "#111827",
                                                  margin = ggplot2::margin(b = 4)),
      plot.subtitle       = ggplot2::element_text(hjust = 0.5, color = "#6b7280",
                                                  size = base_size,
                                                  margin = ggplot2::margin(b = 10)),
      plot.title.position = "plot",
      plot.margin         = ggplot2::margin(t = 8, r = 12, b = 0, l = 10),
      panel.grid.minor    = ggplot2::element_blank(),
      panel.grid.major    = ggplot2::element_line(color = "#f3f4f6", linewidth = 0.4),
      panel.background    = ggplot2::element_rect(fill = "white", color = NA),
      plot.background     = ggplot2::element_rect(fill = "white", color = NA),
      strip.text          = ggplot2::element_text(face = "bold", size = base_size,
                                                  color = "#374151"),
      strip.background    = ggplot2::element_rect(fill = "#f9fafb", color = NA),
      axis.title          = ggplot2::element_text(color = "#6b7280", size = base_size - 1),
      axis.text           = ggplot2::element_text(color = "#6b7280",
                                                  size = base_size - 1,
                                                  family = "Roboto Mono"),
      legend.position     = "bottom",
      legend.direction    = "horizontal",
      legend.margin       = ggplot2::margin(t = 6, b = 0),
      legend.title        = ggplot2::element_text(size = base_size - 1, color = "#374151"),
      legend.text         = ggplot2::element_text(size = base_size - 1)
    )
}

#' Render card UI
#' @export
kpi_card <- function(label, num, sub, accent, num_class = "") {
  classes <- paste(c("kpi-num", num_class), collapse = " ") |> trimws()
  sprintf(
    '<div class="kpi-card" style="--kpi-accent: %s;"><div class="kpi-label">%s</div><div class="%s">%s</div><div class="kpi-sub">%s</div></div>',
    accent, label, classes, num, sub
  )
}

#' Render faction card (logo + name + count + percent)
#' @export
faction_card <- function(label, count, pct, accent, logo = NULL) {
  img_html <- if (!is.null(logo)) sprintf('<img src="%s" alt="%s logo">', logo, label) else ""
  sprintf(
    '<div class="faction-card" style="--faction-accent: %s;">%s<div><div class="faction-name">%s</div><div class="faction-count">%s<span class="faction-pct">(%s)</span></div></div></div>',
    accent, img_html, label,
    format(count, big.mark = ","),
    scales::percent(pct, accuracy = 0.1)
  )
}

#' Logo for a flair 
#' @export
flair_logo_for <- function(flair, teams_df) {
  m <- teams_df |> dplyr::filter(mascot == flair)
  if (nrow(m)) m$logo[1] else NA_character_
}

#' Hex color for flair with # prefix
#' @export
flair_color_for <- function(flair, teams_df) {
  m <- teams_df |> dplyr::filter(mascot == flair)
  if (nrow(m)) paste0("#", m$color[1]) else "#9ca3af"
}

#' Inline logo + team name for use inside a kpi
#' @export
kpi_flair_inline <- function(flair, teams_df) {
  logo <- flair_logo_for(flair, teams_df)
  img_html <- if (!is.na(logo)) {
    sprintf('<img src="%s" alt="%s logo" style="height:34px;width:34px;object-fit:contain;flex-shrink:0;">', logo, flair)
  } else ""
  sprintf(
    '<span style="display:inline-flex;align-items:center;gap:7px;flex-wrap:nowrap;max-width:100%%;">%s<span style="font-family:\'Inter\',sans-serif;font-size:15px;font-weight:700;white-space:normal;line-height:1.2;">%s</span></span>',
    img_html, flair
  )
}

#' handle the chip rows
#' @export
chip_row <- function(sublabel, chip_html) {
  cat(sprintf('<div class="section-sublabel">%s</div>', sublabel))
  cat(sprintf('<div class="flair-chip-row">%s</div>', paste(chip_html, collapse = "")))
}

#' Build the entire report scoreboard HTML
#' @export
scoreboard_html <- function(team1_info, team2_info,
                            team1_color, team2_color,
                            team1_logo, team2_logo,
                            team1_name, team2_name,
                            t1_wins, t2_wins, series_won_by,
                            n_games, round, date_str) {
  accent_css <- sprintf(
    '<style>\n:root { --report-accent: %s; --report-accent-2: %s; }\nheader.quarto-title-block .title, h1.title {\n  display: inline-block;\n  padding-bottom: 6px;\n  border-bottom: 4px solid;\n  border-image: linear-gradient(90deg, %s 0%%, %s 100%%) 1;\n}\n</style>',
    team1_color, team2_color, team1_color, team2_color
  )

  score_block <- if (!is.na(t1_wins) && !is.na(t2_wins)) {
    t1_class  <- if (!is.null(series_won_by) && series_won_by != team1_name) ' class="loser"' else ""
    t2_class  <- if (!is.null(series_won_by) && series_won_by != team2_name) ' class="loser"' else ""
    t1_trophy <- if (!is.null(series_won_by) && series_won_by == team1_name) '<span class="scoreboard-trophy">🏆</span>' else ""
    t2_trophy <- if (!is.null(series_won_by) && series_won_by == team2_name) '<span class="scoreboard-trophy">🏆</span>' else ""
    sprintf(
      '<div class="scoreboard-score">%s<span style="color:%s"%s>%d</span><span class="dash">—</span><span style="color:%s"%s>%d</span>%s</div>',
      t1_trophy, team1_color, t1_class, t1_wins, team2_color, t2_class, t2_wins, t2_trophy
    )
  } else {
    sprintf('<div class="scoreboard-dates">%d game(s) scraped</div>', n_games)
  }

  round_pill <- if (!is.null(round) && nzchar(round)) {
    sprintf('<span class="round-pill">%s</span>', round)
  } else ""

  scoreboard <- sprintf(
    '<div class="scoreboard">\n<div class="scoreboard-accent" style="background: linear-gradient(90deg, %s, %s);"></div>\n<div class="scoreboard-body">\n<div class="scoreboard-row">\n<div class="scoreboard-team">\n<img src="%s" alt="%s logo">\n<div class="scoreboard-team-name">%s</div>\n<div class="scoreboard-team-city">%s</div>\n</div>\n%s\n<div class="scoreboard-team">\n<img src="%s" alt="%s logo">\n<div class="scoreboard-team-name">%s</div>\n<div class="scoreboard-team-city">%s</div>\n</div>\n</div>\n<div class="scoreboard-meta">\n%s\n<div class="scoreboard-dates">%s</div>\n</div>\n</div>\n</div>\n',
    team1_color, team2_color,
    team1_logo, team1_name, team1_name, team1_info$nickname[1],
    score_block,
    team2_logo, team2_name, team2_name, team2_info$nickname[1],
    round_pill,
    date_str
  )

  paste0(accent_css, scoreboard)
}

#' Build the strip of game outcomes
#' @export
game_strip_html <- function(series_games, team_color_by_id) {
  if (is.null(series_games) || nrow(series_games) == 0) return("")
  cards <- vapply(seq_len(nrow(series_games)), function(i) {
    g <- series_games[i, ]
    winner_id    <- if (isTRUE(g$home_winner)) g$home_id    else g$away_id
    winner_logo  <- if (isTRUE(g$home_winner)) g$home_logo  else g$away_logo
    winner_short <- if (isTRUE(g$home_winner)) g$home_short else g$away_short
    win_score    <- if (isTRUE(g$home_winner)) g$home_score else g$away_score
    lose_score   <- if (isTRUE(g$home_winner)) g$away_score else g$home_score
    accent       <- team_color_by_id[as.character(winner_id)]
    if (is.na(accent) || is.null(accent)) accent <- "#9ca3af"
    sprintf(
      '<div class="game-strip-card" style="--game-accent: %s;"><div class="game-num">Game %d</div><div class="game-winner-row"><img src="%s" alt="%s logo"><span class="game-score">%s–%s</span></div><div class="game-date">%s</div></div>',
      accent, g$game_num, winner_logo, winner_short,
      win_score, lose_score, format(g$game_date, "%b %d")
    )
  }, character(1))
  sprintf('<div class="game-strip game-strip-compact">%s</div>', paste(cards, collapse = ""))
}

#' most-upvoted / downvoted comments
#' @export
comment_spotlight_html <- function(spotlight_pool, teams_df, n = 1) {
  if (nrow(spotlight_pool) == 0) return("")
  fmt_one <- function(row, label, accent, sign) {
    body_clean <- row$body |>
      stringr::str_replace_all("\\s+", " ") |>
      stringr::str_trim() |>
      stringr::str_trunc(280, ellipsis = "…") |>
      htmltools::htmlEscape()
    flair     <- row$flair_final
    logo      <- flair_logo_for(flair, teams_df)
    flair_img <- if (!is.na(logo)) sprintf('<img src="%s" alt="%s logo">', logo, flair) else ""
    sprintf(
      '<div class="comment-spotlight" style="--spotlight-accent: %s;"><div class="comment-spotlight-label">%s</div><div class="comment-spotlight-meta"><span class="comment-vote">%s%s</span><span class="comment-author">%s/u/%s</span></div><div class="comment-spotlight-body">%s</div></div>',
      accent, label, sign, format(row$score, big.mark = ","),
      flair_img, htmltools::htmlEscape(row$author), body_clean
    )
  }
  most_up <- spotlight_pool |> dplyr::slice_max(order_by = score, n = n, with_ties = FALSE)
  most_dn <- spotlight_pool |> dplyr::slice_min(order_by = score, n = n, with_ties = FALSE)
  rows <- vapply(seq_len(max(nrow(most_up), nrow(most_dn))), function(i) {
    rank_lab <- if (n > 1) paste0(" #", i) else ""
    paste0(
      '<div class="comment-spotlight-row">',
      if (i <= nrow(most_up)) fmt_one(most_up[i, ], paste0("Most Upvoted", rank_lab),   "#16a34a", "▲ +") else "",
      if (i <= nrow(most_dn)) fmt_one(most_dn[i, ], paste0("Most Downvoted", rank_lab), "#dc2626", "▼ ") else "",
      '</div>'
    )
  }, character(1))
  paste(rows, collapse = "")
}
