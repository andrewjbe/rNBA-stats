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

def scrape_reddit_comments(thread_url, 
                           client_id, 
                           client_secret, 
                           username=None, 
                           password=None, 
                           user_agent="redditR:v1.0"):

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

    submission = reddit.submission(url=thread_url)

    post_date = str(datetime.datetime.utcfromtimestamp(submission.created_utc).date())

    start_time = time.time()
    max_runtime_seconds = 4 * 60 * 60  # only spend 4 hours (in seconds) trying to get all comments from a given thread
    
    while True:
        try:
            submission.comments.replace_more(limit=None)
            time.sleep(0.5) # trying to cut down on 429 errors
            break
        except Exception as e:
            error_message = str(e).lower()
            runtime = time.time() - start_time
            runtime_hours = runtime / 3600
            
            # Break if we've exceeded the max runtime or if duplicate comment error
            if runtime >= max_runtime_seconds:
                logger.warning(f'Reached maximum runtime ({runtime_hours:.2f} hours), continuing with available comments')
                break
            elif "duplicate comment" in error_message:
                logger.warning(f'Duplicate comment error detected, continuing with available comments: {e}')
                break
                
            logger.warning(f'Handling replace_more exception (runtime: {runtime_hours:.2f} hours): {e}')
            time.sleep(3)

    logger.info(f'Scraping {len(submission.comments.list())} comments...')

    comments = submission.comments.list()
    
    comment_rows = []

    for comment in comments:
        author_name = na_or_val(comment.author.name) if comment.author is not None else pd.NA
        edited_val = None if comment.edited is False else comment.edited
        comment_data = {
            'title': na_or_val(submission.title),
            'body': na_or_val(comment.body),
            'author': author_name,
            'flair': na_or_val(comment.author_flair_text),
            'time_unix': na_or_val(comment.created_utc),
            'score': na_or_val(comment.score),
            'comment_id': na_or_val(comment.id),
            'permalink': na_or_val(comment.permalink),
            'is_submitter': na_or_val(comment.is_submitter),
            'parent_id': na_or_val(comment.parent_id),
            'depth': na_or_val(comment.depth),
            'stickied': na_or_val(comment.stickied),
            'edited': edited_val,
            'is_root': na_or_val(comment.is_root),
            'subreddit': na_or_val(submission.subreddit.display_name),
            'submission_id': na_or_val(submission.id),
            'submission_permalink': na_or_val(submission.permalink),
            'scrape_timestamp': datetime.datetime.now().timestamp()
        }
        comment_rows.append(comment_data)

    df = pd.DataFrame(comment_rows)
    return df
