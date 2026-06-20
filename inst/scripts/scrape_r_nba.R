devtools::load_all()

redditR::scrape_all_new(subreddit = "NBA",
                        log_path = "./logs/scrape_r_nba_logs.txt",
                        lock_file = "/tmp/redditR_nba_lock")
