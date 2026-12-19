extends Node
## Is there a newer version on the Play Store? Never opens anything by itself: the player starts it
## with the button on the title. Any trouble means no button, never an error message.

enum Step { NONE, FOUND, WINDOW, DOWNLOADING, READY, INSTALLING }

const NOTES_FILE := "whats-new.txt"
const NO_NOTES := ["SMOOTHER, WITH FEWER BUGS"]
const MAX_NOTES := 4
const LIMIT := 20.0             # seconds Google gets to answer
const WINDOW_LIMIT := 300.0     # and the player to decide in Google's window
const EVERY := 1.0              # between two looks at the download
const SLOWEST := 10.0           # the same while nothing moves, for example without Wi-Fi
const STUCK := 300.0            # nothing moved for this long: stop looking, give the button back
const GRACE := 15.0             # a download may take this long to show up after the player said yes
const CHECK_AGAIN := 1800.0     # coming back to the game looks for an update again after this
const MAX_FAILS := 5
# Numbers from Google's UpdateAvailability and InstallStatus.
const AVAILABLE := [2, 3]
const LOADING := [1, 2, 3]
const DOWNLOADED := 11

var api: Object = null
var site := ""
var step := Step.NONE
var code := 0                   # the version waiting on the Play Store
var progress := 0.0
var notes: Array = []           # what's new in that version; empty = not loaded

var _http: HTTPRequest = null
var _loading := false           # the text is on its way
var _asking := false
var _t := 0.0                   # time in the question or the step
var _grace := 0.0
var _every := EVERY
var _bytes := -1
var _still := 0.0                # time since the download last moved
var _fails := 0
var _checked := -1.0            # when Google was last asked, in seconds since the app started


func start(with: Object, where: String) -> void:
	api = with
	site = where


## Called on the title only, so a run never has to share its time with this.
func tick(d: float) -> void:
	if api == null:
		return
	_t += d
	_grace = maxf(_grace - d, 0.0)
	_still += d
	if _asking:
		var info: Variant = api.answer()
		if info != null or _t > LIMIT:
			_asking = false
			_t = 0.0
			_take(info if info != null else {})
	elif _checked < 0.0:
		_ask()
	elif step == Step.WINDOW:
		var yes: Variant = api.window_result()
		if yes != null or _t > WINDOW_LIMIT:
			_grace = GRACE if yes else 0.0
			_ask()
	elif (step == Step.DOWNLOADING and _t > _every) or (step == Step.INSTALLING and _t > LIMIT):
		_ask()


func on_resume() -> void:
	if api and not _asking and _checked >= 0.0 and step == Step.NONE and _now() - _checked > CHECK_AGAIN:
		_ask()


## The player wants it: Google asks once more in its own window.
func accept() -> void:
	if step != Step.FOUND:
		return
	step = Step.WINDOW
	_t = 0.0
	progress = 0.0
	_fails = 0
	_bytes = -1
	api.open_window()


## Closes the game, installs and opens it again.
func install() -> void:
	if step != Step.READY:
		return
	step = Step.INSTALLING
	_t = 0.0
	api.install()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _ask() -> void:
	_asking = true
	_t = 0.0
	_checked = _now()
	api.ask()


func _take(info: Dictionary) -> void:
	if info.is_empty():
		_fails += 1
		if step == Step.WINDOW:
			step = Step.DOWNLOADING if _grace > 0.0 else Step.FOUND
		elif step == Step.INSTALLING:
			step = Step.READY
		elif step == Step.DOWNLOADING and _fails >= MAX_FAILS:
			step = Step.NONE
		return
	_fails = 0
	if info.status == DOWNLOADED:
		step = Step.READY
	elif info.status in LOADING or _grace > 0.0:
		step = Step.DOWNLOADING
		progress = clampf(float(info.bytes) / info.total, 0.0, 1.0) if info.total > 0 else 0.0
		if info.bytes != _bytes:
			_bytes = info.bytes
			_still = 0.0
			_every = EVERY
		elif _still > STUCK:
			_bytes = -1
			step = Step.FOUND
		else:
			_every = minf(_every * 1.5, SLOWEST)
	elif info.availability in AVAILABLE and info.allowed:
		step = Step.FOUND
	else:
		step = Step.NONE
	if step == Step.FOUND and info.code != code:
		code = info.code
		notes = []
		load_notes()


# ---------- what's new ----------

## Google's library doesn't say what is new, so the lines come from the game's own web page.
func load_notes() -> void:
	if not notes.is_empty() or site == "" or _loading:
		return
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 10.0
		_http.use_threads = true    # no stutter while it connects
		_http.body_size_limit = 65536
		_http.request_completed.connect(_on_notes)
		add_child(_http)
	_loading = _http.request(site + NOTES_FILE) == OK


func _on_notes(result: int, response: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_loading = false
	if result == HTTPRequest.RESULT_SUCCESS and response == 200:
		notes = read_notes(body.get_string_from_utf8(), code)


## The file has a line "[4]" for version code 4, and below it one line for each thing that is new.
static func read_notes(text: String, version: int) -> Array:
	var found := []
	var mine := false
	for line in text.split("\n"):
		line = line.strip_edges()
		if line.begins_with("["):
			mine = line == "[%d]" % version
		elif mine and line != "" and found.size() < MAX_NOTES:
			found.append(line.trim_prefix("- ").to_upper())
	return found


func shown_notes() -> Array:
	return notes if not notes.is_empty() else NO_NOTES
