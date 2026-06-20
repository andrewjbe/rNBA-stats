import praw
import time
import datetime
import pandas as pd
import logging

logger = logging.getLogger()
for handler in logger.handlers[:]:
    logger.removeHandler(handler)

handler = logging.StreamHandler()
formatter = logging.Formatter('%(levelname)s [%(asctime)s] %(message)s', 
                             datefmt='%Y-%m-%d %H:%M:%S')
handler.setFormatter(formatter)
logger.addHandler(handler)
logger.setLevel(logging.INFO)


def na_or_val(val):
    return None if val is None else val


def scrape_reddit_submissions(subreddit_name, 
                              client_id, 
                              client_secret, 
                              username=None, 
                              password=None, 
                              user_agent="redditR:v1.0", 
                              sort="new", 
                              limit=1000, 
                              timeframe="all"):
    
    reddit_config = {
        'client_id': client_id,
        'client_secret': client_secret,
        'user_agent': user_agent
    }
    
    # log in as specific user if username / pw is provided
    if username and password:
        reddit_config['username'] = username
        reddit_config['password'] = password
    
    reddit = praw.Reddit(**reddit_config)
    try:
        logger.info(f"Scraping as u/{reddit.user.me()}")
    except Exception:
        logger.info("Scraping anonymously (no user credentials provided or authentication failed)")
    subreddit = reddit.subreddit(subreddit_name)

    max_retries = 3
    retry_count = 0
    submissions = []
    
    while retry_count < max_retries:
        try:
            if sort == "new":
                submissions = list(subreddit.new(limit=limit))
            elif sort == "hot":
                submissions = list(subreddit.hot(limit=limit))
            elif sort == "top":
                submissions = list(subreddit.top(time_filter=timeframe, limit=limit))
            elif sort == "rising":
                submissions = list(subreddit.rising(limit=limit))
            elif sort == "controversial":
                submissions = list(subreddit.controversial(time_filter=timeframe, limit=limit))
            else:
                submissions = list(subreddit.new(limit=limit))  # Default to new
            break
        except Exception as e:
            logger.warning(f'Handling submission fetch exception: {e}')
            retry_count += 1
            time.sleep(1)
            if retry_count == max_retries:
                submissions = []
                logger.error("Failed to fetch submissions after maximum retries")
    
    submission_rows = []

    for submission in submissions:
        author_name = na_or_val(submission.author.name) if submission.author is not None else pd.NA
        submission_data = {
            'url': na_or_val(submission.url),
            'author': author_name,
            'submission_timestamp': na_or_val(submission.created_utc),
            'scrape_timestamp': datetime.datetime.now().timestamp(),
            'title': na_or_val(submission.title),
            'text': na_or_val(submission.selftext),
            'subreddit': na_or_val(submission.subreddit.display_name),
            'score': na_or_val(submission.score),
            'n_upvotes': na_or_val(submission.ups),
            'upvote_ratio': na_or_val(submission.upvote_ratio),
            'n_comments': na_or_val(submission.num_comments),
            'id': na_or_val(submission.id),
            'permalink': na_or_val(submission.permalink),
            'is_self': na_or_val(submission.is_self),
            'is_video': na_or_val(submission.is_video),
            'stickied': na_or_val(submission.stickied),
            'locked': na_or_val(submission.locked)
        }
        submission_rows.append(submission_data)

    df = pd.DataFrame(submission_rows, columns=[
        'url', 'author', 'submission_timestamp', 'scrape_timestamp',
        'title', 'text', 'subreddit', 'score', 'n_upvotes',
        'upvote_ratio', 'n_comments', 'id', 'permalink', 'is_self',
        'is_video', 'stickied', 'locked'
    ])
    
    return df
