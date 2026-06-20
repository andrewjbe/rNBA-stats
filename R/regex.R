#' Swears
#' @export
swear_strings <- paste(
  # fuck variants
  "(?i)\\b(f+u+(c+k+|q+|k+|))(s|z|ing|er|ed|head|)\\b",
  # shit variants -- sh+e{3,}t+ requires 3+ e's to avoid matching real word "sheet"
  "\\b(s+h+i+t+|sh+e{3,}t+)(s|z|ing|er|ed|head|)\\b",
  # ass / asshole / asses
  "\\b(a+s+s+(hole(s)*|es|hat|wipe|ish|face)*)\\b",
  # damn variants
  "\\b(d+a+m+n+)(s|ing|er|ed|)\\b",
  "\\b(dayum)\\b",
  # bitch variants
  "\\b(b+i+t+c+h+(es|ing|y)*)",
  # bastard
  "\\b(b+a+s+t+a+r+d+)\\b",
  # cunt variants
  "\\b(c+u+n+t+(s|y|ish)*)\\b",
  # dick variants
  "\\b(d+i+c+k+(head|s|hole)*)\\b",
  # pussy variants
  "\\b(p+u+s+s+y+(ies)*)\\b",
  # hell
  "\\b(hell+)(s|ish|)\\b",
  # piss
  "\\b(p+i+s+s+(ed|er|ing|head)*)\\b",
  # bullshit -- own pattern because shit's word-boundary blocks "bull" prefix
  "(?i)\\bbull(s+h+i+t+|crap|sht)\\b",
  # goddamn / god damn(it) -- space-separated form misses the damn boundary
  "(?i)\\bgod[- ]?da+m+n?(it)?\\b",
  # motherfucker / mf / mfer
  "(?i)\\bm(other)?f(uckers?|uckings?|ers?|ings?|s)?\\b",
  # slang/abbreviations
  "\\b(wtf|gtfo|stfu|lmao+|lmfao+|omfg|fml|fu|foh|lfg|af|jfc|bs)\\b",
  sep = "|"
)

#' Ref complaints (NBA)
#' @export
ref_strings_nba <- paste(
  "(?i)\\b(ref(s|erees|effing|efball|))\\b", # ref, refs, referees, reffing, refball, etc.
  "\\b(officials)\\b", # officials (singular has too many FPs)
  "\\b(whistle(s|))\\b", # whistle(s)
  "\\b(rigging|rig|rigged)\\b", # rig, rigged, rigging
  "\\bfix(ed)?\\s+(is|was)\\s+in\\b", # "fix is in", "fix was in" 
  "\\bhosed\\b", # hosed
  "\\bzebras?\\b", # zebra(s) 
  "\\bmake[- ]?up\\s+(no[- ]?)?calls?\\b", # makeup call / make-up no call
  "\\bno[- ]?calls?\\b", # no call / no-calls
  "(?i)\\b(terrible|awful|worst|garbage|bullshit|bs|horrible|horrendous)\\b[^.!?\\n]{0,30}(?<!play[- ])(?<!play )\\b(call|whistle)s?\\b", # eg "terrible call"
  "(?i)\\b(reffing|refereeing|officiating|referee)\\s+crew\\b", # reffing/officiating crew
  "(?i)\\bref[- ]?ball\\b", # ref ball / ref-ball / refball
  "(?i)\\bflop(s|ped|ping|per|pers|py)?\\b", # flop, flopping, flopper
  "(?i)\\bfoul[- ]?bait(s|ing|ed|er|ers)?\\b", # foul baiting 
  "(?i)\\bbait(ed|ing|s)?\\b[^.!?\\n]{0,15}\\b(foul|call|ref)", # broader "bait a foul / bait calls"
  "(?i)\\b(ft|free[- ]?throw)s?\\s+(disparity|advantage|differential|gap)\\b", # FT disparity 
  "(?i)\\b(swallow(ed|ing|s)?|blow(ing|s|n)?)\\b[^.!?\\n]{0,15}\\bwhistle", # swallowed/blew the whistle
  sep = "|"
)