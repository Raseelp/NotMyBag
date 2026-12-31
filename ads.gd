extends Node
## Ads from Google AdMob, two kinds:
##   refill = the player chooses to watch it and gets all lives back
##   full   = a full-screen ad between two runs, now and then
## An ad is loaded long before it is needed and shown later. Each one works once and lasts an hour.
## Any trouble means no ad, never an error message and never a stuck game.

signal refilled         # the player watched to the end and the ad is gone
signal full_done        # the full-screen ad is gone, or never came

enum Kind { REFILL, FULL }
enum Ad { NONE, LOADING, READY, SHOWING }

## True = Google's test ads: safe to tap, pay nothing. For real ads, change this, UNITS and the
## app ID in addons/admob_android/plugin.gd together. Never tap your own real ads.
const TEST := false
const UNITS := ["ca-app-pub-7034788807201169/1381883208", "ca-app-pub-7034788807201169/5351193008"]     # rewarded "Refill lives", full-screen "Between runs"
## Google's test units, for going back to test ads: "ca-app-pub-3940256099942544/5224354917", "ca-app-pub-3940256099942544/1033173712"
const RATING := "G"             # only ads that suit everyone

const PLUGINS := ["PoingGodotAdMobRewardedAd", "PoingGodotAdMobInterstitialAd"]
const MAIN := "PoingGodotAdMob"
const CONSENT := "PoingGodotAdMobConsentInformation"
const FORMS := "PoingGodotAdMobUserMessagingPlatform"
const NAMES := ["on_rewarded_ad_", "on_interstitial_ad_"]

const REFILLS := 2              # refills in one run
const FREE_RUNS := 3            # a new player's first runs never end in a full-screen ad
const EVERY_RUNS := 3           # runs from one full-screen ad (or refill) to the next
const GAP := 180.0              # and at least this many seconds
const LIFETIME := 3300.0        # Google's ads expire after an hour
const LOAD_LIMIT := 60.0        # no answer to a request for this long: it failed
const RETRY := 30.0             # wait after a failed load, doubles up to SLOWEST
const SLOWEST := 480.0
const OPEN_LIMIT := 8.0         # an ad that isn't on the screen after this is given up
const BACK_LIMIT := 5.0         # the game is in front again but nobody said the ad was closed
const SHOW_LIMIT := 180.0

# Google's numbers for the answer about consent.
const NOT_REQUIRED := 1
const REQUIRED := 2
const OBTAINED := 3

var full_on := true             # a later "remove ads" purchase only has to turn this off
var runs_since := 0             # runs since the last ad, saved

var _api := {}                  # plugin name -> object; empty = no ads on this device
var _ads := [{}, {}]
var _now: Callable = func(): return Time.get_ticks_msec() / 1000.0
var _asked := false             # about consent, once per launch
var _form := -1                 # a consent form that waits for the title screen
var _init_sent := false
var _ready_to_load := false
var _last := 0.0                # when an ad last left the screen; the launch counts as one

var _earned := false
var _seen := false              # the showing ad reached the screen
var _left := false              # the game went to the back because of it
var _back := false              # and is in front again
var _show_t := 0.0


func start(api: Dictionary) -> void:
	_api = api
	_last = _now.call()
	for kind in 2:
		_ads[kind] = {"state": Ad.NONE, "uid": -1, "at": 0.0, "wait": 0.0, "gap": RETRY}
		var ad: Object = api[PLUGINS[kind]]
		var on := func(what: String, call: Callable): ad.connect(NAMES[kind] + what, call)
		on.call("loaded", _on_loaded.bind(kind))
		on.call("failed_to_load", _on_load_failed.bind(kind))
		on.call("showed_full_screen_content", _on_showed.bind(kind))
		on.call("failed_to_show_full_screen_content", _on_show_failed.bind(kind))
		on.call("dismissed_full_screen_content", _on_dismissed.bind(kind))
	api[PLUGINS[Kind.REFILL]].connect("on_rewarded_ad_user_earned_reward", _on_earned)
	api[MAIN].connect("on_initialization_complete", _on_started)
	api[CONSENT].connect("on_consent_info_updated_success", _on_consent)
	api[CONSENT].connect("on_consent_info_updated_failure", _on_consent_failed)
	api[FORMS].connect("on_consent_form_load_success_listener", _on_form)
	api[FORMS].connect("on_consent_form_load_failure_listener", _on_consent_failed)
	api[FORMS].connect("on_consent_form_dismissed", _on_form_closed)


## The real plugins, or {} where there are none (on a computer).
static func find() -> Dictionary:
	var found := {}
	for key: String in PLUGINS + [MAIN, CONSENT, FORMS]:
		if not Engine.has_singleton(key):
			return {}
		found[key] = Engine.get_singleton(key)
	return found


func enabled() -> bool:
	return not _api.is_empty()


## calm = the title screen with nothing open: the only place where a consent form may appear.
func tick(d: float, calm: bool) -> void:
	if not enabled():
		return
	if not _asked and calm:
		_asked = true
		_api[CONSENT].update({"tag_for_under_age_of_consent": false, "consent_debug_settings": null})
		_begin()                # an answer from an earlier launch still counts
	if _form >= 0 and calm:
		_api[FORMS].show(_form)
		_form = -1
	if busy():
		_show_t += d
		# The game keeps running behind an ad, so while it is covered there is no limit.
		var limit := OPEN_LIMIT if not _seen else SHOW_LIMIT
		if _left:
			limit = BACK_LIMIT if _back else INF
		if _show_t > limit:
			_close(_showing())
	if not _ready_to_load:
		return
	for kind in 2:
		var ad: Dictionary = _ads[kind]
		ad.wait = maxf(ad.wait - d, 0.0)
		if ad.state == Ad.LOADING and ad.wait <= 0.0:
			_drop(kind, true)
		elif ad.state == Ad.READY and _now.call() - ad.at > LIFETIME:
			_drop(kind)
		if ad.state == Ad.NONE and ad.wait <= 0.0 and _wanted(kind):
			_load(kind)


func on_pause() -> void:
	if busy():
		_left = true
		_back = false


func on_resume() -> void:
	if busy() and _left:
		_back = true
		_show_t = 0.0


# ---------- the rules ----------

## A run is over. Runs with a refill don't count: that player just watched an ad.
func count_run(total: int) -> void:
	if total > FREE_RUNS:
		runs_since += 1


func refill_ready() -> bool:
	return enabled() and _ads[Kind.REFILL].state == Ad.READY


func refill_loading() -> bool:
	return enabled() and _ads[Kind.REFILL].state == Ad.LOADING


func full_due() -> bool:
	return enabled() and full_on and runs_since >= EVERY_RUNS and _now.call() - _last >= GAP \
			and _ads[Kind.FULL].state == Ad.READY


## A full-screen ad is only asked for during the run before it may show, so few are wasted.
func _wanted(kind: int) -> bool:
	return kind == Kind.REFILL or (full_on and runs_since >= EVERY_RUNS - 1)


# ---------- showing ----------

func busy() -> bool:
	return enabled() and _showing() >= 0


func show_refill() -> void:
	_show(Kind.REFILL)


func show_full() -> void:
	_show(Kind.FULL)


func _showing() -> int:
	for kind in 2:
		if _ads[kind].state == Ad.SHOWING:
			return kind
	return -1


func _show(kind: int) -> void:
	if busy() or _ads[kind].state != Ad.READY:
		return
	_ads[kind].state = Ad.SHOWING
	_earned = false
	_seen = false
	_left = false
	_back = false
	_show_t = 0.0
	_api[PLUGINS[kind]].show(_ads[kind].uid)


## The one way out of every ad, however it ended.
func _close(kind: int) -> void:
	_drop(kind)
	if _seen or _earned:        # otherwise the player saw nothing, so nothing changes
		_last = _now.call()
		runs_since = 0
	if kind == Kind.FULL:
		full_done.emit()
	elif _earned:
		refilled.emit()


func _mine(uid: int, kind: int, state: int) -> bool:
	return _ads[kind].uid == uid and _ads[kind].state == state


func _on_showed(uid: int, kind: int) -> void:
	if _mine(uid, kind, Ad.SHOWING):
		_seen = true


func _on_earned(uid: int, _reward: Dictionary) -> void:
	if _mine(uid, Kind.REFILL, Ad.SHOWING):
		_earned = true


func _on_show_failed(uid: int, error: Dictionary, kind: int) -> void:
	_log("couldn't show", error)
	if _mine(uid, kind, Ad.SHOWING):
		_close(kind)


func _on_dismissed(uid: int, kind: int) -> void:
	if _mine(uid, kind, Ad.SHOWING):
		_seen = true
		_close(kind)


# ---------- loading ----------

func _load(kind: int) -> void:
	var ad: Dictionary = _ads[kind]
	ad.state = Ad.LOADING
	ad.wait = LOAD_LIMIT
	ad.uid = _api[PLUGINS[kind]].create()
	var words: Array[String] = []
	_api[PLUGINS[kind]].load(UNITS[kind], {"mediation_extras": {}, "extras": {}, "google_request_agent": "Godot-PoingStudios-5.1.0"}, words, ad.uid)


## Lets go of an ad. After a failed load the next one has to wait longer and longer.
func _drop(kind: int, load_failed := false) -> void:
	var ad: Dictionary = _ads[kind]
	if not load_failed:
		ad.gap = RETRY
	_api[PLUGINS[kind]].destroy(ad.uid)
	ad.state = Ad.NONE
	ad.uid = -1
	ad.wait = ad.gap if load_failed else 0.0
	if load_failed:
		ad.gap = minf(ad.gap * 2.0, SLOWEST)


func _on_loaded(uid: int, kind: int) -> void:
	if _mine(uid, kind, Ad.LOADING):
		_log("loaded " + Kind.keys()[kind], {})
		_ads[kind].state = Ad.READY
		_ads[kind].at = _now.call()
		_ads[kind].gap = RETRY


func _on_load_failed(uid: int, error: Dictionary, kind: int) -> void:
	if _mine(uid, kind, Ad.LOADING):
		_log("didn't load " + Kind.keys()[kind], error)
		_drop(kind, true)


# ---------- consent, then start ----------
# Some countries want the player's answer first. Google knows where, and brings the form.

func _on_consent() -> void:
	if _api[CONSENT].get_consent_status() == REQUIRED and _api[CONSENT].get_is_consent_form_available():
		_api[FORMS].load_consent_form()
	_begin()


func _on_consent_failed(error: Dictionary) -> void:
	_log("no consent form", error)
	_begin()


func _on_form(uid: int) -> void:
	_form = uid


func _on_form_closed(_uid: int, _error: Dictionary) -> void:
	_begin()


## Google's test app has no form of its own, so test ads don't wait for an answer.
func _allowed() -> bool:
	return TEST or _api[CONSENT].get_consent_status() in [NOT_REQUIRED, OBTAINED]


func _begin() -> void:
	if not _init_sent and _allowed():
		_init_sent = true
		_api[MAIN].initialize()


func _on_started(_status: Dictionary) -> void:
	if _ready_to_load:
		return
	_log("ready", {})
	var phones: Array[String] = []
	_api[MAIN].set_request_configuration({"max_ad_content_rating": RATING, "tag_for_child_directed_treatment": -1, "tag_for_under_age_of_consent": -1}, phones)
	_ready_to_load = true


## Where the law asks for it, the player can change their answer at any time.
func has_choices() -> bool:
	return enabled() and _api[CONSENT].get_privacy_options_requirement_status() == REQUIRED


func open_choices() -> void:
	_api[FORMS].show_privacy_options_form()


func _log(what: String, error: Dictionary) -> void:
	if OS.is_debug_build():
		print("Ads: ", what, " ", error.get("code", error.get("error_code", "")), " ", error.get("message", ""))
