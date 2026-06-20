# rNBA-stats

This is my code I've been using to crape [r/NBA](https://www.reddit.com/r/nba) submissions and comments, store them in PostgreSQL, and render the playoff series reports.

It's set up as a small R package (`redditR`). It has scraping functions that wrap the Python [PRAW](https://praw.readthedocs.io/) Reddit API client (with the [`reticulate`](https://rstudio.github.io/reticulate/) package for using Python and R together). Then that data goes into a postgers db (I have my own server that I used, you'd have to set up your own somewhere), and that data is then pulled into the `game-thread-summary` Quarto template in `inst/reports/nba/` to create the reports.

---

## How it works

1. **Scraping** — `scrape_all_new("NBA")` pulls the latest submissions from r/NBA and ALL comments on each, then upserts both of those into Postgres.
2. **Report** — `game-thread-summary.qmd` pulls from the DB with `db_pull()` / `db_collect()`, joins comments to a flair→team lookup, tags profanity and ref complaints with the regexes in `R/regex.R`, and renders a per-series HTML summary.

## Repo layout

```
R/                              #   the R code is in here
  scrape_all_new.R              #   full scrape workflow for one subreddit
  scrape_reddit_submissions.R   #   scrape submissions via PRAW
  scrape_reddit_comments.R      #   scrape all comments on one thread via PRAW
  save_to_db.R                  #   upsert results into Postgres
  database_utils.R              #   db_pull() / db_collect() to get data from the db into R
  create_db_table.R             #   used to set up the db easily
  report_utils.R                #   plotting + HTML helpers used by the report
  regex.R                       #   regex to detect swears, ref complaints, etc.
inst/python/                    #   Python comment + submission scrapers
inst/scripts/
  scrape_r_nba.R                #   this is a wrapper easily called by cron job (just schedule it to execute this one function)
inst/reports/nba/
  game-thread-summary.qmd       #   The series playoff report (renders to html)
  data/r_nba_flair_lookup.csv   #   flair text -> team mascot lookup table (I manually edited a few of them for better accuracy)
  www/report.css                #   css stuff for the report
  scripts/
    playoff-series-reports.R    #   renders the report for every series so far
```

## Setup

### 1. Credentials

First you'll have to set up your `~/.Renviron` and fill it in your Reddit API and PostgreSQL login info:

```sh
cp .Renviron.example ~/.Renviron
```

You also have to set up a Reddit "app" at <https://www.reddit.com/prefs/apps> to get a client ID and secret. The database host/name/user/password you'll save as `REDDIT_DATA_DB_HOST` / `REDDIT_DATA_DB_NAME` / `REDDIT_DATA_DB_USERNAME` / `REDDIT_DATA_DB_PW`.

### 2. Setting up R + Python 

1. Install the R packages listed under `Imports` in `DESCRIPTION` (DBI, dbplyr, dplyr, ggplot2, reticulate, RPostgres, stringr, etc). I didn't include my actual renv in this because there's a bunch of superfluous stuff in it.

2. Python (`praw`, `pandas`) should get set up by `reticulate`, so no separate venv setup is required. This can be kinda tricky though

### 3. Database

Point `REDDIT_DATA_DB_*` at your db, then create the tables with the helpers:

```r
devtools::load_all()
create_db_table(subreddit = "NBA", .dry_run = FALSE)
```

That should set the table up in a reddit_data schema for you.

### 4. Scrape

You can use the wrapper to easily scrape the lastest ~1,000 posts from a given subreddit, including all their comments:

```sh
Rscript inst/scripts/scrape_r_nba.R
```

I was running it on a schedule w/ cron to keep everything fresh. It also creates a lock file at `/tmp/redditR_nba_lock` prevents overlapping runs which were a problem for me at one point.

### 5. Render the report

`game-thread-summary.qmd` is a parameterized quarto template, so you can feed it which series you want in the params and then render any of them.

For example:

```r
quarto::quarto_render(
  "inst/reports/nba/game-thread-summary.qmd",
  execute_params = list(series = "Phoenix Suns vs. Oklahoma City Thunder")
)
```

Or you can just use the `inst/reports/nba/scripts/playoff-series-reports.R` wrapper to render every playoff series thus far.

## The report

`game-thread-summary.qmd` produces a single-series HTML summary: a scoreboard, per-game comment timelines, fan-faction breakdown, top words, ref-complaint rates, and most-upvoted / most-downvoted comment spotlights.
