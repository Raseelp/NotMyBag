extends Node
## The world leaderboards of this week and of all time, through Google Play Games.
##
## Talks straight to the Android part of the GodotPlayGameServices add-on. Without the add-on, or
## without a BOARD_ID, it stays switched off and the game shows no trace of it.
## One question is asked at a time, because the answers don't say which question they belong to,
## and every question has a time limit, because an answer may never come.

signal pending_changed          # a score is waiting to be sent, or was sent: time to save

enum View { LOADING, SIGNED_OUT, FAILED, READY }

const BOARD_ID := "CgkI5P_E2acMEAIQAA"            # from Play Console, looks like CgkI...
const PLUGIN := "GodotPlayGameServices"
const WEEKLY := 1               # numbers from Google's LeaderboardVariant
const ALL_TIME := 2
const PUBLIC := 0
const SPANS := [WEEKLY, ALL_TIME]
const ENDS := ["", "_all"]    # the same questions, for each of the two boards
const TOP := 10
const LIMITS := {"auth": 12.0, "signin": 180.0, "submit": 15.0, "mine": 15.0, "near": 15.0, "top": 15.0,
		"mine_all": 15.0, "near_all": 15.0, "top_all": 15.0}
const FRESH := 20.0             # seconds before opening the board loads it again
const RETRY := 30.0             # first wait before sending a score again; doubles up to RETRY_MAX
const RETRY_MAX := 600.0
const RANK_WAITS := [3.0, 6.0, 12.0]      # Google can be slow with a rank: ask again after these
const SYNC_TIME := 1.5          # the sync button rests at least this long
const WATCH := 90.0             # Google can finish signing in late: keep checking this long
const WATCH_GAP := 2.0
const PICKER_OPENS := 10.0      # Google's account picker comes up this soon after the start
const GIVES_UP := 5.0           # Google's sign-in fails if its servers need longer than this
const LATE := 60.0              # how long an answer that missed its time limit may still turn up

var plugin: Object = null
var board_id := BOARD_ID
var signed_in := false
var opened := false             # the player is looking at the board
var tab := 0                    # the board being looked at: 0 = this week, 1 = all time
var boards := [_empty(), _empty()]
var record := 0                 # best score of all time, of everyone; 0 = not known
var signed_out := false         # known for sure, not just unanswered
var note := ""                  # why signing in didn't work

var pending := 0                # best score not confirmed by Google yet, saved with the game
var pending_week := 0

var _jobs: Array = []
var _job := ""
var _job_t := 0.0
var _wait := 0.0                # pause before the next job
var _late := {}                 # questions that ran out of time: seconds left to expect the answer
var _unanswered: Array = []     # scores sent without an answer yet, oldest first
var _me_week := -1
var _expect := 0                # my weekly score should be at least this
var _expect_week := 0
var _again := 0                 # times my score was asked again because Google was behind
var _rank_tries := 0            # how often a missing rank was asked again
var _rank_t := 0.0
var _sync_t := 0.0
var _watch := 0.0               # seconds left to check for a late sign-in
var _watch_t := 0.0
var _started := 0.0             # these three in seconds since the app started
var _left := -1.0
var _now := func() -> float: return Time.get_ticks_msec() / 1000.0
var _resumed := false           # only the first return to the game can come from the picker
var _second_try := false        # opening the leaderboard signs in right away
var _quiet := false             # this check was not asked for by the player
var _load_after_auth := false
var _rows_week := -1
var _retry_t := 0.0
var _retry_gap := RETRY


func start(with: Object, id: String = BOARD_ID) -> void:
	board_id = id
	if with == null or id == "":
		return
	plugin = with
	_started = _now.call()
	plugin.connect("userAuthenticated", _on_auth)
	plugin.connect("scoreSubmitted", _on_submitted)
	plugin.connect("scoreLoaded", _on_mine)
	plugin.connect("playerCenteredScoresLoaded", _on_near)
	plugin.connect("topScoresLoaded", _on_top)
	plugin.connect("imageStored", _on_image)
	plugin.call("initialize")
	_ask_auth()                 # only asks; never opens a sign-in window by itself


func enabled() -> bool:
	return plugin != null and board_id != ""


## rows = [{rank, name, score, me}]
## me = {rank, name, score, id}; empty = no score; rank < 1 = no rank known
## offline = rows are from an earlier load
static func _empty() -> Dictionary:
	return {"rows": [], "me": {}, "view": View.LOADING, "offline": false, "age": INF}


## The board on screen.
func cur() -> Dictionary:
	return boards[tab]


func view() -> View:
	if signed_in:
		return cur().view
	return View.SIGNED_OUT if signed_out else View.LOADING


## Is my own place on this board still being looked up?
func looking() -> bool:
	return busy(["mine" + ENDS[tab], "near" + ENDS[tab], "top" + ENDS[tab]])


## I have a score on this board, but Google didn't say which place it has.
func _rankless(i: int) -> bool:
	return not boards[i].me.is_empty() and boards[i].me.rank < 1


## Is my rank on the board on screen still on its way?
func rank_coming() -> bool:
	return looking() or _rank_tries < RANK_WAITS.size()


## A missing rank alone proves nothing: Google may be late. Only a player it still doesn't list on
## either board after asking again is private.
func hidden(i: int) -> bool:
	return _rankless(i) and boards[i].me.has("checked") and _rankless(1 - i) and _rank_tries >= RANK_WAITS.size()


func syncing() -> bool:
	return _sync_t > 0.0 or busy(LIMITS.keys())


## Scores of last week are worth nothing on this week's board.
func _in_time(i: int) -> bool:
	return i == 1 or _rows_week == week()


func busy(kinds: Array) -> bool:
	return kinds.any(func(k): return k == _job or k in _jobs)


## Google's weeks start on Sunday at midnight, UTC-7, all year.
static func week_of(unix: float) -> int:
	return floori((unix - (3 * 86400 + 7 * 3600)) / 604800.0)


func week() -> int:
	return week_of(Time.get_unix_time_from_system())


# ---------- called by the game ----------

func open() -> void:
	opened = true
	note = ""
	if signed_in:
		_load_old()
	elif _second_try:
		signed_out = false
		sign_in()
	else:
		signed_out = false
		_load_after_auth = true
		_ask_auth()


func show_tab(i: int) -> void:
	tab = i
	if signed_in:
		_load_old()


## Loads both boards if needed, the one on screen first.
func _load_old() -> void:
	for i in [tab, 1 - tab]:
		if boards[i].view != View.READY or boards[i].age > FRESH or not _in_time(i):
			_load(i)


func close() -> void:
	opened = false


## The sync button: both boards again, however fresh they are.
func sync() -> void:
	if not enabled() or syncing():
		return
	_sync_t = SYNC_TIME
	if not signed_in:
		open()
		return
	_ask_rank_again()
	_load(tab)
	_load(1 - tab)


func _ask_rank_again() -> void:
	_rank_tries = 0
	_rank_t = RANK_WAITS[0]


func retry() -> void:
	cur().view = View.LOADING
	open()


func sign_in() -> void:
	if enabled() and not busy(["signin"]):
		note = ""
		_second_try = false
		_load_after_auth = true
		_jobs.erase("auth")
		_add("signin")


## A run ended. The score is kept until Google has confirmed it.
func report(score: int, best: int) -> void:
	if not enabled() or score <= 0:
		return
	_drop_old(best)
	if score > pending:
		pending = score
		pending_week = week()
		pending_changed.emit()
	_retry_gap = RETRY
	if signed_in:
		_add("submit")
		_add("mine")
		_add("mine_all")
		_add("top_all")


## An unsent score from an earlier week would count for the wrong week. Only a best ever is
## still worth sending, for the all-time board.
func _drop_old(best: int) -> void:
	if pending > 0 and pending_week != week() and pending < best:
		pending = 0
		pending_changed.emit()


## Another window is about to cover the game: coming back from it is not coming from the picker.
func other_window() -> void:
	_resumed = true


func on_pause() -> void:
	_left = _now.call()


## Google's sign-in at the start often fails after the player picked an account, because its servers
## answer too slowly. Signing in again then works at once, without the picker. But a player who cancels
## slowly looks the same, so the game never tries by itself: it waits until they open the leaderboard.
func _picker_failed() -> bool:
	var left := _left if _left >= 0.0 else _started
	return left - _started < PICKER_OPENS and _now.call() - left >= GIVES_UP


## The app is in front again: the player may have signed in, or have internet again.
func on_resume() -> void:
	if not enabled():
		return
	if not signed_in:
		_second_try = _second_try or (not _resumed and _picker_failed())
		_ask_auth()
	else:
		if pending > 0:
			_retry_t = 0.0
			_retry_gap = RETRY
			_add("submit")
		for b in boards:
			b.age = INF         # the player may have changed accounts
		if opened:
			_load(tab)
			_load(1 - tab)
		else:
			_load(1)
	_resumed = true


## One line for the result screen.
func rank_line() -> String:
	if not signed_in:
		return ""
	if busy(["submit", "mine", "near"]):
		return "CHECKING YOUR RANK..."
	if pending > 0:
		return "NO CONNECTION: SCORE WILL BE SENT LATER"
	var me: Dictionary = boards[0].me
	if me.is_empty() or _behind():
		return "SCORE SENT!"
	if me.rank < 1:
		return "SCORE SENT! YOUR PROFILE IS PRIVATE" if hidden(0) else "SCORE SENT!"
	return "YOU'RE #%s THIS WEEK" % commas(me.rank)


## The number for the title screen.
func record_line() -> String:
	if record > 0:
		return commas(record)
	if signing_in() or busy(["top_all"]):
		return "..."
	return "-" if signed_in else "SIGN IN"


func in_top() -> bool:
	return cur().rows.any(func(r): return r.me)


static func commas(n: int) -> String:
	var s := str(n)
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return s


# ---------- one question at a time ----------

func tick(d: float) -> void:
	if not enabled():
		return
	_sync_t = maxf(_sync_t - d, 0.0)
	for b in boards:
		b.age += d
	for kind in _late.keys():
		_late[kind] -= d
		if _late[kind] <= 0.0:
			_late.erase(kind)
	if _job != "":
		_job_t += d
		if _job_t > LIMITS[_job]:
			_timed_out()
		return
	if _wait > 0.0:
		_wait -= d
		return
	if _jobs.size() > 0:
		_begin(_jobs.pop_front())
		return
	if not signed_in and _watch > 0.0:
		_watch -= d
		_watch_t -= d
		if _watch_t <= 0.0:
			_watch_t = WATCH_GAP
			_quiet = true
			_add("auth")
	if pending > 0 and signed_in:
		_retry_t -= d
		if _retry_t <= 0.0:
			_add("submit")
			_add("mine")
	if opened and boards[0].view == View.READY and _rows_week != week():
		_load(0)                # a new week began while looking at the board
	if opened and signed_in and _rank_tries < RANK_WAITS.size() and (_rankless(0) or _rankless(1)):
		_rank_t -= d
		if _rank_t <= 0.0:
			_rank_tries += 1
			_rank_t = RANK_WAITS[mini(_rank_tries, RANK_WAITS.size() - 1)]
			for i in [tab, 1 - tab]:
				if _rankless(i):
					_load(i)


## Google says "no" while its own sign-in is still on the way, and doesn't tell when it is done.
## Asking only reads what it knows, so the question can be repeated.
func _ask_auth() -> void:
	_watch = WATCH
	_watch_t = WATCH_GAP
	_quiet = false
	_add("auth")


## Is signing in under way? A quick check in the background doesn't count.
func signing_in() -> bool:
	return busy(["signin"]) or (busy(["auth"]) and (not _quiet or _job_t > 0.5))


func _add(kind: String) -> void:
	if enabled() and not busy([kind]):
		_jobs.append(kind)


func _load(i: int) -> void:
	var b: Dictionary = boards[i]
	if b.rows.is_empty() or not _in_time(i):
		b.rows = []
		b.view = View.LOADING
	if pending > 0:
		_add("submit")
	_add("mine" + ENDS[i])
	_add("top" + ENDS[i])


func _begin(kind: String) -> void:
	if kind == "submit" and (pending <= 0 or not signed_in):
		return
	if kind not in ["auth", "signin"] and not signed_in:
		return
	_job = kind
	_job_t = 0.0
	match kind:
		"auth":
			plugin.call("isAuthenticated")
		"signin":
			plugin.call("signIn")
		"submit":
			_unanswered.append(pending)
			plugin.call("submitScore", board_id, pending)
		_:
			var i := _which(kind)
			match kind.trim_suffix("_all"):
				"mine":
					plugin.call("loadPlayerScore", board_id, SPANS[i], PUBLIC)
				"near":
					plugin.call("loadPlayerCenteredScores", board_id, SPANS[i], PUBLIC, 5, true)
				"top":
					plugin.call("loadTopScores", board_id, SPANS[i], PUBLIC, TOP, true)


func _which(kind: String) -> int:
	return 1 if kind.ends_with("_all") else 0


func _timed_out() -> void:
	var kind := _job
	_job = ""
	if kind in ["auth", "signin"]:
		# Silence is a bad connection, not proof that the player signed out.
		_signed(signed_in and kind == "auth", kind)
		return
	if kind == "submit":
		_send_later()
	else:
		_late[kind] = LATE
	# Nobody answers: don't make the player wait for the other questions too.
	var wanted := [0, 1].filter(func(i): return kind == "top" + ENDS[i] or "top" + ENDS[i] in _jobs)
	_jobs.clear()
	for i in wanted:
		_load_failed(i)


func _send_later() -> void:
	_retry_t = _retry_gap
	_retry_gap = minf(_retry_gap * 2.0, RETRY_MAX)


func _load_failed(i: int) -> void:
	# Scores from earlier are better than an error, as long as it is the same week.
	var b: Dictionary = boards[i]
	b.offline = not b.rows.is_empty() and _in_time(i)
	b.view = View.READY if b.offline else View.FAILED
	_add("auth")                # perhaps the player signed out


func _behind() -> bool:
	return _expect_week == week() and boards[0].me.get("score", 0) < _expect


# ---------- answers ----------

## Is this the answer to the question being asked? A late one about the other board looks the same,
## and would put this week's scores on the all-time board.
func _expected(base: String) -> bool:
	for end in ENDS:
		if base + end != _job and _late.erase(base + end):
			return false
	return _job.trim_suffix("_all") == base


func _on_auth(ok: bool) -> void:
	var kind := _job
	if kind in ["auth", "signin"]:
		_job = ""
	elif signed_in and not ok:
		_add("auth")            # an old answer: ask how things are now
		return
	_signed(ok, kind)


func _signed(ok: bool, kind: String) -> void:
	if ok and not signed_in:
		_second_try = false
		_ask_rank_again()
	signed_in = ok
	signed_out = not ok
	if not ok:
		boards = [_empty(), _empty()]
		_expect = 0             # the next player may be someone else
		_jobs = _jobs.filter(func(k): return k in ["auth", "signin"])
		_load_after_auth = busy(["signin"])
		if kind == "signin":
			note = "SIGN-IN DIDN'T WORK. TRY AGAIN?"
		return
	note = ""
	if pending > 0 and _retry_t <= 0.0:
		_add("submit")
		_add("mine")
	if _load_after_auth or opened:
		_load_after_auth = false
		_load_old()
	elif boards[1].view == View.LOADING:
		_load(1)                # for the number on the title; tried once, so a failure can't loop


func _on_submitted(ok: bool, _id: String) -> void:
	if _unanswered.is_empty():
		return
	# Answers don't say which score they are for. Counting them for the oldest one can only
	# lead to sending a score twice, never to losing it.
	var sent: int = _unanswered.pop_front()
	if _job == "submit":
		_job = ""
	if not ok:
		_send_later()
		return
	_retry_t = 0.0
	_retry_gap = RETRY
	_expect = maxi(sent, _expect if _expect_week == week() else 0)
	_expect_week = week()
	_again = 0
	_ask_rank_again()
	for b in boards:
		b.age = INF
	if pending <= sent:
		pending = 0
		_jobs.erase("submit")
		pending_changed.emit()
		# However late it was sent, the rank and the world's best have to follow.
		_add("mine")
		_add("mine_all")
		_add("top_all")
	elif not busy(["submit"]):
		_jobs.push_front("submit")      # a better run ended in the meantime


func _on_mine(_id: String, json: String) -> void:
	if not _expected("mine"):
		return
	var i := _which(_job)
	_job = ""
	var b: Dictionary = boards[i]
	var data = _parse(json)
	# Google answers "no score" and "failed" the same way: keep what we knew this week.
	if data is Dictionary and data.get("rawScore") != null:
		var e := _entry(data)
		if _other_player(e):
			_forget_player()
		b.me = e
		if i == 0:
			_me_week = week()
	elif i == 0 and _me_week != week():
		b.me = {}
	if i == 0 and _behind() and _again < 2:
		_again += 1             # the new score hasn't arrived everywhere yet
		_wait = 2.0
		_jobs.push_front("mine")
		return
	if i == 0:
		_again = 2              # only worth repeating right after a score was sent
	if not b.me.is_empty() and b.me.rank < 1:
		_jobs.push_front("near" + ENDS[i])


func _other_player(e: Dictionary) -> bool:
	return e.id != "" and boards.any(func(b): return b.me.get("id", "") not in ["", e.id])


## Another account is signed in now: nothing of the last one may stay on either board.
func _forget_player() -> void:
	for b in boards:
		b.me = {}
		b.age = INF
		for row in b.rows:
			row.me = false
	_me_week = -1
	_expect = 0
	_ask_rank_again()


## Google can leave out the rank of a player who is listed, for example just after the profile was
## made public. Only a player missing from the scores around their own is really private.
func _on_near(_id: String, json: String) -> void:
	if not _expected("near"):
		return
	var i := _which(_job)
	_job = ""
	var data = _parse(json)
	if data is Dictionary and data.get("scores") is Array:
		if not boards[i].me.is_empty():
			boards[i].me.checked = true
		_find_rank(boards[i].me, data.scores.filter(func(s): return s is Dictionary and s.get("rawScore") != null).map(_entry))


func _find_rank(me: Dictionary, list: Array) -> void:
	if me.is_empty() or me.rank >= 1:
		return
	for e in list:
		if e.rank >= 1 and _is_me(me, e):
			me.rank = e.rank
			return


func _is_me(me: Dictionary, e: Dictionary) -> bool:
	if me.is_empty():
		return false
	if e.id != "" and me.id != "":
		return e.id == me.id
	return (me.rank < 1 or e.rank == me.rank) and e.score == me.score and e.name == me.name


func _on_top(_id: String, json: String) -> void:
	if not _expected("top"):
		return
	var i := _which(_job)
	_job = ""
	var data = _parse(json)
	if not data is Dictionary or not data.get("scores") is Array:
		_load_failed(i)
		return
	var b: Dictionary = boards[i]
	b.rows = []
	for s in data.scores:
		if s is Dictionary and s.get("rawScore") != null:
			var e := _entry(s)
			e.me = _is_me(b.me, e)
			b.rows.append(e)
	b.rows = b.rows.slice(0, TOP)
	_find_rank(b.me, b.rows)
	b.offline = false
	b.age = 0.0
	b.view = View.READY
	if i == 0:
		_rows_week = week()
	elif not b.rows.is_empty():
		record = b.rows[0].score


## The add-on stores every listed player's picture. We don't show them, so don't keep them.
func _on_image(path: String) -> void:
	if path.begins_with("user://scoreHolder"):
		DirAccess.remove_absolute(path)


func _parse(json: String) -> Variant:
	var j := JSON.new()
	return j.data if j.parse(json) == OK else null


func _entry(s: Dictionary) -> Dictionary:
	var holder = s.get("scoreHolder")
	var title = s.get("scoreHolderDisplayName")
	return {
		"rank": _whole(s.get("rank")),
		"score": _whole(s.get("rawScore")),
		"name": _clean(title if title is String else ""),
		"id": str(holder.get("playerId", "")) if holder is Dictionary else "",
		"me": false,
	}


func _whole(v: Variant) -> int:
	return int(v) if v is float or v is int else 0


## Names come from strangers: no line breaks or invisible direction marks that upset the row.
func _clean(text: String) -> String:
	var out := ""
	for i in text.length():
		var u := text.unicode_at(i)
		if u >= 32 and u != 127 and not (u >= 0x200E and u <= 0x200F) and not (u >= 0x2028 and u <= 0x202E) and not (u >= 0x2066 and u <= 0x2069):
			out += text[i]
	out = out.strip_edges()
	return out if out != "" else "PLAYER"
