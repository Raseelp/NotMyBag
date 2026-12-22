extends Node2D
## Not My Bag: swipe each suitcase left or right by the rules at the top.
## The top card wins. New rules go on top and the oldest one drops out.

const W := 720.0                # design width; height follows the screen (1280 or more)

# ---------- tuning ----------
const LIVES := 3
const TIME_START := 2.7         # seconds a bag takes to ride the belt at the start
const TIME_LATE := 1.15         # where it settles after a while
const TIME_N := 80.0            # bags it takes to get most of the way there
const TIME_CREEP := 0.002       # then this much less per bag, down to TIME_MIN
const TIME_MIN := 0.6
const FIRST_RULE := 8           # bags before the first new rule
const RULE_EVERY := 13          # bags between rules after that
const FIXED_CARDS := 2          # star and sleeping; the game invents every card after these
const MAX_EXTRA := 3            # extra rules on top of the colour card
const NEW_EXTRA := 2            # the same in a new player's first runs
const NEW_RUNS := 3             # how many runs that lasts; 0 = full board from the start
const EASY_BAGS := 2            # first bags after a new rule: they show only that rule's sign
const SLOW_BAGS := 3            # bags that ride slower after a new rule
const SLOW_MULT := 1.5
const AD_BAGS := 10             # bags that ride slower, with no new rule, after an ad gave the lives back
const SIDE_BAGS := 3            # first bags of a run: the arrow buttons show which colour goes where
const HARD_MULT := 1.25         # extra time for bags that need an extra thinking step
const LIFE_COMBO := 10          # right answers in a row that win a life back
const MAX_MULT := 8
const COMBO_STEP := 5           # right answers per extra multiplier
const RULE_TIME := 1.9
const OOPS_TIME := 1.5
const PLAY_DELAY := 0.4         # the title ignores taps this long after a card opens or closes
const RETRY_DELAY := 0.6
const SWIPE_DIST := 55.0
const RESUME_TIME := 1.8        # 3-2-1 after a pause
# The opening, in seconds: still picture, loading belt, the slash grows, the halves slide apart.
const INTRO_HOLD := 0.25
const INTRO_SPLIT := 1.75
const INTRO_OPEN := 1.9
const INTRO_END := 2.5

enum State { TITLE, PLAY, RULE, OOPS, DEAD }
# What a card looks for. The first SIGNS are drawn on bags; the rest are about the whole bag.
enum S { STAR, HEART, SLEEP, FLIP, MOON, BOLT, SHADES, HAT, PLAIN, MANY, SAME }
const SIGNS := 8
# What a card says to do: -1 left, 1 right, or one of these.
const LEAVE := 0
const OPPOSITE := 2

const OUT := Color("2B1D4A")
const YELLOW := Color("FFE14D")
const LILAC := Color("8C7CC4")
const BAG_COLS := [Color("F4485A"), Color("3A9BFF")]
const BAG_DARK := [Color("A81C3C"), Color("1B4C9E")]
const COL_NAMES := ["RED", "BLUE"]
const CARD_NAMES := ["STAR", "HEART", "SLEEPING", "UPSIDE DOWN", "MOON", "LIGHTNING", "SUNGLASSES", "PARTY HAT", "PLAIN BAG", "2 OR MORE SIGNS", "SAME COLOUR AS LAST"]
const SIDE_COLS := {-1: Color("FF7A1A"), 1: Color("2FB86A")}    # not the bag colours, on purpose
const UI_FONT := preload("res://fonts/LilitaOne-Regular.ttf")  # SIL Open Font License, see fonts/OFL.txt
const LAUNCH_PIC := preload("res://icons/launch_screen.png")   # the same picture Android shows at launch
const LAUNCH_COL := Color("6A55C8")     # same as the launch screen in both export presets and boot_splash/bg_color
const MUSIC_DB := -11.0
const TRIP := true              # the trip around the world; false takes it out of the game
const CityArt := preload("res://city_art.gd")
const Special := preload("res://special.gd")  # the city's own bag, with a switch for each
const SITE := "https://raseelp.github.io/NotMyBag/"      # the docs folder of the repo
# Made by tools/make_audio.py. The number is the volume in dB.
const SOUNDS := {
	"right": [preload("res://audio/right.wav"), -5.0],
	"wrong": [preload("res://audio/wrong.wav"), -11.0],
	"slow": [preload("res://audio/slow.wav"), -5.0],
	"sleeper": [preload("res://audio/sleeper.wav"), -5.0],
	"rule": [preload("res://audio/rule.wav"), -4.0],
	"levelup": [preload("res://audio/levelup.wav"), -6.0],
	"over": [preload("res://audio/over.wav"), -4.0],
	"best": [preload("res://audio/best.wav"), -4.0],
	"tap": [preload("res://audio/tap.wav"), -6.0],
}

var save_path := "user://save.cfg"

var state := State.TITLE
var rng := RandomNumberGenerator.new()
var clock := 0.0
var intro := 0.0                # time since the game opened, stops at INTRO_END
var intro_skip := false         # tapped: the rest of the loading part runs fast
var intro_signs: Array = []     # shapes on the wall behind the opening
var t := 0.0                    # time in the current state
var belt := 0.0

var red_side := -1              # where red goes; blue goes the other way
var sides_changed := false      # red and blue go the other way than at the end of the last run
var last_acts := {}             # what each card said the last time it came up, also in earlier runs
var changed := false            # the newest card says something else than last time
var max_extra := MAX_EXTRA      # for this run
var calm := 0                   # bags after an ad refill that stay simple: no new rule, no special bag
var rules: Array = []           # extra cards {sign, col, act}, oldest first, last = top card
var seen: Array = []            # signs that have appeared in this run
var recent: Array = []          # what the last few cards looked for
var banner := ""
var swapped := false            # the latest news was a colour swap, not a new card
var grew := false               # the latest card made the board taller
var rule_count := 0
var next_rule := FIRST_RULE
var coming := {}                # the next card, or {swap}; empty = not decided yet
var idea := {}                  # the card being tested right now
var lab := RandomNumberGenerator.new()      # dice for inventing and testing cards
var easy := 0                   # bags still to make that show only the new rule's sign

var cur := {}                   # {col, prev (colour of the bag before), signs}
var nxt := {}
var p := 0.0                    # ride position: below 0 arriving, 1 = end of the belt
var slow := 0
var gone: Array = []            # bags leaving {bag, side, t, pos, scale}

var score := 0
var shown_score := 0.0
var combo := 0
var lives := LIVES
var done := 0                   # bags dealt with
var best := 0
var new_best := false
var runs := 0
var oops_title := ""
var oops_text := ""
var oops_rule := -1             # index of the card to highlight, -1 = colour card

var presses := {}               # finger index (-1 = mouse) -> where it went down
var fingers := {}               # the same, but where it is now
var top_inset := 0.0            # height of a camera cutout, in design pixels
var drag := 0.0
var popups: Array = []
var boxes := {}
var bump_t := 1.0               # time since the score last went up
var life_t := 1.0               # time since a life was won back

var sfx_on := true
var music_on := true
var vib_on := true
var paused := false
var resume_t := 0.0             # above 0 = counting down to go on
var rewound := false            # this bag already got its extra time after a pause
var music: AudioStreamPlayer
var players := {}

var world := preload("res://leaderboard.gd").new()
var updater := preload("res://updater.gd").new()
var ads := preload("res://ads.gd").new()
var trip := preload("res://trip.gd").new()
var special := Special.new()
var meeting := false            # the belt stopped to show a special bag, not a rule
var sky := preload("res://scenery.gd").new()
var scene := preload("res://scenery.gd").new()
var city := 0                   # the city being drawn
var right := 0                  # right answers in this run
var right_added := 0            # how many of them the trip already has
var passport_open := false
var arrival := 0                # the stop being celebrated, 0 = none
var arrival_t := 0.0
var still := false              # the phone asks for less movement
var refills := 0                # ads watched for new lives in this run
var offer := false              # the result card has the refill button
var best_before := 0            # my best when this run started
var board_open := false
var about_open := false
var update_open := false
var update_fill := 0.0          # how full the update button is drawn, follows the download
var show_rank := false          # the result card has a line for the weekly rank


func _ready() -> void:
	rng.randomize()
	lab.randomize()
	sky.moving = true
	for layer in [sky, scene]:
		layer.game = self
		layer.show_behind_parent = true
		add_child(layer)
	add_child(world)
	_load()
	world.pending_changed.connect(_save)
	if Engine.has_singleton(world.PLUGIN):
		world.start(Engine.get_singleton(world.PLUGIN))
	add_child(updater)
	var play := preload("res://play_update.gd").new()
	if play.connect_to_play():
		updater.start(play, SITE)
	add_child(ads)
	ads.refilled.connect(_refill)
	ads.full_done.connect(_start_run)
	var google: Dictionary = ads.find()
	if not google.is_empty():
		ads.start(google)
	_setup_audio()
	_reset_run()
	state = State.TITLE
	_find_cutout()
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		intro = INTRO_END
		still = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_end_press()
		_pause()
		_save()     # Android may close the app without another word
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_find_cutout()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	# Android only: no music while the app is in the background.
	if what == NOTIFICATION_APPLICATION_PAUSED and music:
		music.stream_paused = true
		world.on_pause()
		ads.on_pause()
	elif what == NOTIFICATION_APPLICATION_RESUMED and music:
		music.stream_paused = not music_on
		world.on_resume()
		updater.on_resume()
		ads.on_resume()


# ---------- sound ----------

func _setup_audio() -> void:
	music = AudioStreamPlayer.new()
	var loop: AudioStreamOggVorbis = preload("res://audio/music.ogg")
	loop.loop = true
	music.stream = loop
	music.volume_db = MUSIC_DB - 4.0
	add_child(music)
	music.play()
	music.stream_paused = not music_on
	for key in SOUNDS:
		var a := AudioStreamPlayer.new()
		a.stream = SOUNDS[key][0]
		a.volume_db = SOUNDS[key][1]
		a.max_polyphony = 3
		add_child(a)
		players[key] = a


func _sound(key: String, pitch: float = 1.0) -> void:
	if sfx_on:
		players[key].pitch_scale = pitch * music.pitch_scale   # stays in tune with the music
		players[key].play()


func _buzz(ms: int) -> void:
	if vib_on:
		Input.vibrate_handheld(ms)      # does nothing on a computer


func _update_music(d: float) -> void:
	# Quieter on menus and after a mistake; slowly speeds up with the belt.
	var db := MUSIC_DB
	if state in [State.TITLE, State.DEAD]:
		db -= 4.0
	elif paused or state in [State.RULE, State.OOPS]:
		db -= 9.0
	music.volume_db = lerpf(music.volume_db, db, 1.0 - exp(-6.0 * d))
	var want := 1.0 + 0.12 * (1.0 - exp(-done / 45.0)) if state in [State.PLAY, State.RULE, State.OOPS] else 1.0
	music.pitch_scale = lerpf(music.pitch_scale, want, 1.0 - exp(-1.5 * d))


func _tap_switch(at: Vector2) -> bool:
	if _in_run() and not paused:
		return false
	for i in 3:
		if _switch(i).grow(8.0).has_point(at):
			if i == 0:
				sfx_on = not sfx_on
			elif i == 1:
				music_on = not music_on
				music.stream_paused = not music_on
			else:
				vib_on = not vib_on
				_buzz(40)
			_sound("tap")
			_save()
			return true
	return false


# ---------- input ----------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return      # copies of the first finger only; real touches are handled below
	if intro < INTRO_END:
		if event.is_pressed():
			intro_skip = true
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			_end_press()
		elif event.pressed:
			_press(event.index, make_input_local(event).position)
		else:
			_release(event.index, make_input_local(event).position)
	elif event is InputEventScreenDrag:
		_move(event.index, make_input_local(event).position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(-1, make_input_local(event).position)
		else:
			_release(-1, make_input_local(event).position)
	elif event is InputEventMouseMotion:
		_move(-1, make_input_local(event).position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A:
				_swipe(-1)
			KEY_RIGHT, KEY_D:
				_swipe(1)
			KEY_UP, KEY_W:
				if not _unwrap():
					_swipe(Special.UP)
			KEY_SPACE, KEY_ENTER:
				if paused:
					_resume()
				else:
					_tap_menu()
			KEY_ESCAPE, KEY_P:
				if _in_run() or board_open or about_open or update_open or passport_open or arrival > 0:
					_back()


func _press(finger: int, at: Vector2) -> void:
	if ads.busy():
		return      # an ad is on its way to the screen
	if state == State.TITLE and t < PLAY_DELAY:
		return      # the second half of a double tap, meant for what was there before
	if board_open:
		_tap_world(at)
	elif about_open:
		_tap_about(at)
	elif update_open:
		_tap_update(at)
	elif arrival > 0:
		_tap_arrival(at)
	elif passport_open:
		_tap_passport(at)
	elif paused:
		_tap_pause_menu(at)
	elif state == State.TITLE and _about_button().grow(8.0).has_point(at):
		_sound("tap")
		about_open = true
		t = 0.0
	elif state == State.TITLE and _update_shown() and _update_button().grow(8.0).has_point(at):
		_tap_update_button()
	elif TRIP and state == State.TITLE and _trip_button().has_point(at):
		_sound("tap")
		passport_open = true
		t = 0.0
	elif state == State.TITLE and world.enabled() and _best_chip(1).grow(8.0).has_point(at):
		_sound("tap")
		board_open = true
		t = 0.0
		world.open()
	elif _in_run() and _pause_button().grow(10.0).has_point(at):
		_sound("tap")
		_pause()
	elif state == State.DEAD:
		if not _tap_switch(at):
			_tap_result(at)
	elif not _tap_switch(at) and not _tap_menu():
		presses[finger] = at
		fingers[finger] = at
		drag = 0.0


func _move(finger: int, at: Vector2) -> void:
	if not presses.has(finger):
		return
	var d: Vector2 = at - presses[finger]
	drag = d.x
	fingers[finger] = at
	if absf(d.x) >= SWIPE_DIST and absf(d.x) > absf(d.y):
		presses.erase(finger)       # one swipe per touch, so it can't hit the next bag too
		drag = 0.0
		_swipe(-1 if d.x < 0.0 else 1)
	elif d.y <= -SWIPE_DIST and p >= 0.0 and Special.kind_of(cur) == Special.TAXI:
		presses.erase(finger)
		drag = 0.0
		_swipe(Special.UP)


func _release(finger: int, at: Vector2) -> void:
	if not presses.has(finger):
		return
	var from: Vector2 = presses[finger]
	presses.erase(finger)
	drag = 0.0
	if _unwrap():
		return
	# No swipe happened: a tap on a side button counts as one.
	for side in [-1, 1]:
		if _chute(side).has_point(from) and _chute(side).has_point(at):
			_swipe(side)


func _end_press() -> void:
	presses.clear()
	drag = 0.0


func _tap_world(at: Vector2) -> void:
	for i in 2:
		if _world_tab(i).grow_individual(0, 8, 0, 8).has_point(at):
			if world.tab != i:
				_sound("tap")
				world.show_tab(i)
			return
	if _sync_shown() and _world_sync().has_point(at):
		if not world.syncing():
			_sound("tap")
			world.sync()
	elif _world_close().has_point(at) or not _world_card().has_point(at):
		_sound("tap")
		_close_world()
	elif _world_action().has_point(at):
		if world.view() == world.View.SIGNED_OUT and not world.signing_in():
			_sound("tap")
			world.sign_in()
		elif world.view() == world.View.FAILED:
			_sound("tap")
			world.retry()


func _tap_about(at: Vector2) -> void:
	for i in 2:
		if _about_row(i).has_point(at):
			_sound("tap")
			OS.shell_open(SITE + ["privacy-policy.html", "licenses.txt"][i])
			return
	if ads.has_choices() and _about_row(3).has_point(at):
		_sound("tap")
		ads.open_choices()
	elif _about_row(2).has_point(at) or not _about_card().has_point(at):
		_sound("tap")
		about_open = false
		t = 0.0


func _close_world() -> void:
	board_open = false
	t = 0.0
	world.close()


func _tap_menu() -> bool:
	if arrival > 0:
		_close_arrival()
		return true
	if board_open or about_open or update_open or passport_open or ads.busy():
		return true
	if (state == State.TITLE and t >= PLAY_DELAY) or (state == State.DEAD and t >= RETRY_DELAY):
		_sound("tap")
		if TRIP and trip.waiting():
			trip.tick(0.0, true)
			_arrive()               # too quick for the bar: the new city comes first
		elif state == State.DEAD and ads.full_due():
			world.other_window()
			ads.show_full()         # the run starts when it closes
		else:
			_start_run()
		return true
	return state == State.DEAD


func _swipe(side: int) -> void:
	# Below 0 the bag is still behind the curtain, so this is a double swipe.
	if state != State.PLAY or paused or p < 0.0:
		return
	if side == Special.UP and Special.kind_of(cur) != Special.TAXI:
		return                  # only taxis go up
	if Special.holds(cur, side):
		_sound("tap")
		_buzz(15)
		_popup({Special.MUMMY: "TAP IT!", Special.SUMO: "AGAIN!"}.get(cur.kind, "WAIT!"), _bag_pos(p) - Vector2(0, 150), 54, Color.WHITE, 0.6)
		return
	_answer(side)


## A tap anywhere takes the bandages off a mummy bag.
func _unwrap() -> bool:
	if state != State.PLAY or paused or p < 0.0 or not Special.unwrap(cur):
		return false
	_sound("sleeper")
	_buzz(15)
	return true


# ---------- pause ----------

func _in_run() -> bool:
	return state in [State.PLAY, State.RULE, State.OOPS]


func _pause() -> void:
	if _in_run():
		paused = true
		resume_t = 0.0
		_end_press()


func _resume() -> void:
	if resume_t <= 0.0:
		resume_t = RESUME_TIME
		_sound("tap")


func _tap_pause_menu(at: Vector2) -> void:
	if resume_t > 0.0 or _tap_switch(at):
		return
	if _pause_row(0).has_point(at):
		_resume()
	elif _pause_row(1).has_point(at):
		_sound("tap")
		_record_run()
		_start_run()
	elif _pause_row(2).has_point(at):
		_sound("tap")
		_quit_run()


func _tap_update_button() -> void:
	if updater.step == updater.Step.FOUND:
		_sound("tap")
		update_open = true
		t = 0.0
		updater.load_notes()        # in case there was no internet the first time
	elif updater.step == updater.Step.READY:
		_sound("tap")
		_save()
		updater.install()


func _tap_update(at: Vector2) -> void:
	if _update_row(0).has_point(at):
		_sound("tap")
		update_open = false
		t = 0.0
		world.other_window()
		updater.accept()
	elif _update_row(1).has_point(at) or not _update_card().has_point(at):
		_sound("tap")
		update_open = false
		t = 0.0


func _tap_result(at: Vector2) -> void:
	if t < RETRY_DELAY:
		return
	if _result_row(0).has_point(at):
		_tap_menu()
	elif _result_row(1).has_point(at):
		_sound("tap")
		_go(State.TITLE)
	elif offer and ads.refill_ready() and _refill_button().has_point(at):
		_sound("tap")
		world.other_window()
		ads.show_refill()


## Android back button, or Esc on a computer.
func _back() -> void:
	if ads.busy():
		return
	if board_open:
		_close_world()
	elif about_open:
		about_open = false
	elif update_open:
		update_open = false
	elif arrival > 0:
		_close_arrival()
	elif passport_open:
		passport_open = false
	elif state == State.TITLE:
		get_tree().quit()
	elif state == State.DEAD:
		_go(State.TITLE)
	elif paused:
		_resume()
	else:
		_pause()


# ---------- the trip ----------

func _update_trip(d: float) -> void:
	arrival_t += d
	var menu := state == State.DEAD or (state == State.TITLE and intro >= INTRO_END)
	if not menu or t < 0.5 or arrival > 0 or board_open or about_open or update_open or passport_open or ads.busy():
		return
	if trip.tick(d, still):
		_arrive()


func _arrive() -> void:
	trip.arrive()
	arrival = trip.stop
	arrival_t = 0.0
	_sound("levelup")
	_buzz(60)
	_save()


func _close_arrival() -> void:
	if arrival_t < RETRY_DELAY:
		return
	_sound("tap")
	arrival = 0
	if state == State.TITLE:
		city = trip.place
		t = 0.0
	else:
		t = 0.25                # the buttons below wait a moment, so a double tap can't hit them


func _tap_arrival(at: Vector2) -> void:
	if _arrival_button().has_point(at) or not _arrival_card().has_point(at):
		_close_arrival()


func _tap_passport(at: Vector2) -> void:
	for i in trip.CITIES.size():
		if _passport_cell(i).has_point(at):
			if trip.reached(i) and trip.place != i:
				_sound("tap")
				trip.place = i
				city = i
				_save()
			return
	if _passport_close().has_point(at) or not _passport_card().has_point(at):
		_sound("tap")
		passport_open = false
		t = 0.0


func _quit_run() -> void:
	_record_run()
	paused = false
	_go(State.TITLE)


func _update_pause(d: float) -> void:
	clock += d
	if resume_t <= 0.0:
		return
	var before := ceili(resume_t / RESUME_TIME * 3.0)
	resume_t -= d
	if resume_t <= 0.0:
		paused = false
		if state == State.PLAY and p > 0.5 and not rewound:
			p = 0.5             # time to see the bag again, once per bag
			rewound = true
	elif ceili(resume_t / RESUME_TIME * 3.0) != before:
		_sound("tap")


# ---------- run ----------

func _reset_run() -> void:
	var before := red_side if done > 0 else 0
	red_side = -1 if rng.randf() < 0.5 else 1
	sides_changed = before != 0 and before != red_side
	max_extra = NEW_EXTRA if runs < NEW_RUNS else MAX_EXTRA
	changed = false
	rules.clear()
	seen.clear()
	recent.clear()
	coming = {}
	idea = {}
	gone.clear()
	popups.clear()
	rule_count = 0
	next_rule = FIRST_RULE
	score = 0
	shown_score = 0.0
	combo = 0
	lives = LIVES
	refills = 0
	best_before = best
	done = 0
	right = 0
	right_added = 0
	city = trip.place if TRIP else 0
	new_best = false
	slow = 0
	easy = 0
	calm = 0
	life_t = 1.0
	paused = false
	resume_t = 0.0
	rewound = false
	swapped = false
	meeting = false
	special.reset(rng)
	p = -0.3
	cur = _make_bag(rng, rules, -1)
	nxt = _make_bag(rng, rules, cur.col)


func _start_run() -> void:
	_find_cutout()
	_reset_run()
	_end_press()
	_go(State.PLAY)


func _go(s: State) -> void:
	state = s
	if s == State.TITLE:
		city = trip.place if TRIP else 0
	t = 0.0


## A random bag that has exactly one right answer on this board.
func _make_bag(dice: RandomNumberGenerator, board: Array, prev: int) -> Dictionary:
	for i in 20:
		var b := _roll_bag(dice, board, prev)
		if not _decide(b, board).clash:
			return b
	return {"col": 1 - maxi(prev, 0), "prev": prev, "signs": []}


func _roll_bag(dice: RandomNumberGenerator, board: Array, prev: int) -> Dictionary:
	var col := dice.randi_range(0, 1)
	var signs: Array = []
	var spare := seen.duplicate()
	var many := false
	for r in board:
		spare.erase(r.sign)
		if r.sign == S.MANY:
			many = true
		elif r.sign == S.SAME and prev >= 0:
			col = prev if dice.randf() < 0.3 else 1 - prev
		elif r.sign < SIGNS:
			var odds := 0.32 if r.col < 0 else 0.45
			if r.act == LEAVE:
				odds *= 0.7
			if dice.randf() < odds:
				signs.append(r.sign)
	if many:
		spare = _clear_signs(spare)
	# A dropped card's sign still turns up sometimes: the player has to forget it.
	if spare.size() > 0 and signs.size() < 3 and dice.randf() < 0.2:
		signs.append(spare.pop_at(dice.randi() % spare.size()))
	if many and dice.randf() < 0.28:
		while signs.size() < 2 and spare.size() > 0:
			signs.append(spare.pop_at(dice.randi() % spare.size()))
	if S.SLEEP in signs and (S.FLIP in signs or S.SHADES in signs):
		signs.erase(S.SLEEP)    # these hide each other
	return {"col": col, "prev": prev, "signs": signs}


## Signs nobody can argue about when counting them: asleep or upside down might not feel like one.
func _clear_signs(from: Array) -> Array:
	return from.filter(func(k): return k != S.SLEEP and k != S.FLIP)


## The first bags after a new card show only what that card is about.
func _easy_bag() -> Dictionary:
	var board := _board_after(coming)
	var spot := {}
	for i in 40:
		var b := {"col": rng.randi_range(0, 1), "prev": cur.col, "signs": []}
		if coming.has("swap"):
			if i >= 10:         # the plain bag has its own card here
				b.signs = [seen[rng.randi() % seen.size()]]
			if _decide(b, board).rule < 0:
				return b
			continue
		if coming.col >= 0:
			b.col = coming.col
		if coming.sign < SIGNS:
			b.signs = [coming.sign]
		elif coming.sign == S.SAME:
			b.col = b.prev
		elif coming.sign == S.MANY:
			var pool := _clear_signs(seen)
			while b.signs.size() < 2:
				b.signs.append(pool.pop_at(rng.randi() % pool.size()))
		if _decide(b, board).clash:
			continue
		spot = b
		if _decide(b, board, red_side, board.size() - 2).rule < 0:
			return b            # no other card has anything to say about it
	return spot if not spot.is_empty() else _make_bag(rng, board, cur.col)


func _matches(card: Dictionary, b: Dictionary) -> bool:
	if card.col >= 0 and card.col != b.col:
		return false
	match card.sign:
		S.PLAIN:
			return b.signs.is_empty()
		S.MANY:
			return b.signs.size() >= 2
		S.SAME:
			return b.col == b.prev
	return card.sign in b.signs


## Right answer for a bag: side -1 / 1, or 0 for don't touch, plus the card that decides.
## clash = "opposite of don't touch", which means nothing, so no such bag is ever used.
func _decide(b: Dictionary, board: Array = rules, red: int = red_side, from: int = 99) -> Dictionary:
	if Special.kind_of(b) == Special.TAXI:
		return {"side": Special.UP, "rule": -2, "hard": false, "clash": false}
	for i in range(mini(from, board.size() - 1), -1, -1):
		var card: Dictionary = board[i]
		if not _matches(card, b):
			continue
		if card.act == OPPOSITE:
			# Opposite of whatever the cards below it say.
			var below: int = _decide(b, board, red, i - 1).side
			return {"side": -below, "rule": i, "hard": true, "clash": below == 0}
		return {"side": card.act, "rule": i, "hard": card.sign == S.SAME, "clash": false}
	return {"side": red if b.col == 0 else -red, "rule": -1, "hard": false, "clash": false}


func _side_name(side: int) -> String:
	return "LEFT" if side < 0 else "RIGHT"


func _card_name(card: Dictionary) -> String:
	var what: String = CARD_NAMES[card.sign]
	return what if card.col < 0 else "%s + %s" % [COL_NAMES[card.col], what]


func _card_text(card: Dictionary) -> String:
	match card.act:
		LEAVE:
			return _card_name(card) + ": DON'T TOUCH"
		OPPOSITE:
			return _card_name(card) + ": OPPOSITE"
	return "%s: GO %s" % [_card_name(card), _side_name(card.act)]


func _explain(b: Dictionary, d: Dictionary) -> String:
	if d.rule < 0:
		return "%s GOES %s" % [COL_NAMES[b.col], _side_name(d.side)]
	var card: Dictionary = rules[d.rule]
	return _card_text(card) + (", SO %s" % _side_name(d.side) if card.act == OPPOSITE else "")


## side 0 = the bag reached the end without being touched.
func _answer(side: int) -> void:
	var d := _decide(cur)
	done += 1
	if side == d.side:
		right += Special.worth(cur)
		combo += 1
		bump_t = 0.0
		_buzz(15)
		if combo % COMBO_STEP == 0 and combo / COMBO_STEP < MAX_MULT:
			_sound("levelup")
		elif side == 0:
			_sound("sleeper")
		else:
			_sound("right", pow(2.0, [0, 2, 4, 7, 9][combo % COMBO_STEP] / 12.0))
		var pts := (20 if side == 0 else 5 + roundi(15.0 * (1.0 - Special.part(cur, p)))) * _mult()
		score += pts
		if combo % LIFE_COMBO == 0 and lives < LIVES:
			lives += 1
			life_t = 0.0
			_popup("+1 LIFE!", _bag_pos(p) - Vector2(0, 60), 60, Color.WHITE, 1.2)
		_popup("+%d" % pts, _bag_pos(p) - Vector2(0, 150), 54, YELLOW, 0.7)
		if Special.kind_of(cur) > 0:
			special.known |= 1 << Special.kind_of(cur)
			_popup("+%d BAGS" % Special.worth(cur), _bag_pos(p) - Vector2(0, 220), 44, Color.WHITE, 0.9)
		Special.reveal(cur)
		gone.append({"bag": cur, "side": side, "t": 0.0, "pos": _bag_pos(p), "scale": _bag_scale(p)})
		_advance()
		return
	combo = 0
	lives -= 1
	oops_title = "TOO SLOW!" if side == 0 else "WRONG BAG!"
	oops_text = Special.slip(cur, side)
	oops_rule = -2              # no card to blame
	if oops_text == "":
		oops_text = _explain(cur, d)
		oops_rule = d.rule
	Special.reveal(cur)
	_sound("slow" if side == 0 else "wrong")
	_buzz(140)
	_end_press()
	_go(State.OOPS)


func _mult() -> int:
	return mini(1 + combo / COMBO_STEP, MAX_MULT)


func _advance() -> void:
	p = maxf(p - 1.0, -0.3)
	cur = nxt
	if Special.kind_of(cur) == Special.TAXI:
		for f in presses:
			presses[f] = fingers[f]     # going up starts to count here, not on the bag before
	rewound = false
	if done == next_rule - 1:
		# The next bag is the first one after the new rule, so pick that rule now.
		if rule_count < FIXED_CARDS:
			coming = [_card(S.STAR, -1, _any_side(rng)), _card(S.SLEEP, -1, LEAVE)][rule_count]
		elif coming.is_empty():
			coming = _safe_card()
		easy = EASY_BAGS
	var simple := easy > 0
	if simple:
		easy -= 1
		nxt = _easy_bag()
	else:
		nxt = _make_bag(rng, rules, cur.col)
	nxt = special.dress(self, nxt, simple)
	slow = maxi(slow - 1, 0)
	calm = maxi(calm - 1, 0)
	if done >= next_rule:
		_new_rule()
	elif Special.kind_of(cur) > 0 and not special.met and not special.knows(cur.kind):
		_meet()
	elif state != State.PLAY:
		_go(State.PLAY)


## The first special bag: the belt stops and says what to do, until the player has got one right.
func _meet() -> void:
	special.met = true
	meeting = true
	_sound("rule")
	_buzz(40)
	_end_press()
	_go(State.RULE)


func _new_rule() -> void:
	meeting = false
	next_rule = done + RULE_EVERY
	rule_count += 1
	swapped = coming.has("swap")
	if swapped:
		red_side = -red_side
		banner = "RED AND BLUE SWAPPED!"
	else:
		grew = rules.size() < max_extra
		rules = _board_after(coming)
		recent.append(coming.sign)
		if recent.size() > 4:
			recent.pop_front()
		if coming.sign < SIGNS and coming.sign not in seen:
			seen.append(coming.sign)
		banner = _card_text(coming) + "!"
	var key := "" if swapped else _card_name(coming)
	changed = not swapped and last_acts.get(key, coming.act) != coming.act
	if not swapped:
		last_acts[key] = coming.act
	coming = {}
	idea = {}
	slow = maxi(slow, SLOW_BAGS)
	_sound("rule")
	_buzz(40)
	_end_press()
	_go(State.RULE)


# ---------- inventing cards ----------
# After the fixed ones, the game makes up its own cards: what to look for + what to do.
# Each idea is played on a few hundred imaginary bags first, and dropped if it isn't fair.

const TEST_BAGS := 400
const TEST_PER_FRAME := 10      # spread out, so a slow phone doesn't stutter

func _card(sign_id: int, col: int, act: int) -> Dictionary:
	return {"sign": sign_id, "col": col, "act": act}


func _any_side(dice: RandomNumberGenerator) -> int:
	return -1 if dice.randf() < 0.5 else 1


func _board_after(news: Dictionary) -> Array:
	var board := rules.duplicate()
	if not news.has("swap"):
		if board.size() >= max_extra:
			board.pop_front()
		board.append(news)
	return board


## How hard a card is to keep in mind: 1 easy, 3 or more = a brain-twister.
func _cost(card: Dictionary) -> int:
	var c := 1 + int(card.col >= 0) + int(card.act == OPPOSITE)
	if card.sign >= SIGNS:
		c += 2 if card.sign == S.SAME else 1
	return c


## Works on the next card a little every frame. Runs out of time = _safe_card().
func _invent() -> void:
	if rule_count < FIXED_CARDS or not coming.is_empty():
		return
	if idea.is_empty():
		idea = _new_idea({"swap": true} if rule_count > FIXED_CARDS and lab.randf() < 0.25 else _random_card())
	if idea.card.is_empty():
		for i in 8:
			idea.card = _random_card()
			if not idea.card.is_empty():
				break
		return
	var board := _board_after(idea.card)
	var red := -red_side if idea.card.has("swap") else red_side
	for i in TEST_PER_FRAME:
		var b := _make_bag(lab, board, idea.prev)
		var d := _decide(b, board, red)
		idea.prev = b.col
		idea.n += 1
		idea["leave" if d.side == 0 else ("left" if d.side < 0 else "right")] += 1
		if d.side == (red if b.col == 0 else -red):
			idea.colour += 1
		if d.rule >= 0 and d.side != _decide(b, board, red, d.rule - 1).side:
			idea.used[d.rule] += 1
	if idea.n >= TEST_BAGS and _is_fair(board, 0.0):
		coming = idea.card
	elif idea.n >= TEST_BAGS or (idea.n == 100 and not _is_fair(board, 0.05)):
		idea = _new_idea({})


func _new_idea(card: Dictionary) -> Dictionary:
	return {"card": card, "n": 0, "prev": -1, "used": [0, 0, 0], "left": 0, "right": 0, "leave": 0, "colour": 0}


## slack lets an early look drop only the hopeless ideas.
func _is_fair(board: Array, slack: float) -> bool:
	var n := float(idea.n)
	for i in board.size():
		# Every card has to change some answers, and a new one quite a few.
		var fresh: bool = i == board.size() - 1 and not idea.card.has("swap")
		if idea.used[i] / n < (0.12 if fresh else 0.07) - slack:
			return false
	return idea.leave / n <= 0.25 + slack and maxi(idea.left, idea.right) / n <= 0.67 + slack and idea.colour / n <= 0.75 + slack


func _random_card() -> Dictionary:
	var roll := lab.randf()
	var what := lab.randi() % SIGNS
	var col := -1
	if roll > 0.96:
		what = S.SAME
	elif roll > 0.90:
		what = S.MANY
	elif roll > 0.84:
		what = S.PLAIN
	elif roll > 0.50:
		col = lab.randi() % 2
	var card := _card(what, col, [-1, 1, LEAVE, OPPOSITE][lab.randi() % 4])
	var board := _board_after(card)
	var signs := board.map(func(r): return r.sign)
	if what in recent or signs.count(what) > 1:
		return {}
	if what == S.SAME and rule_count < 5:
		return {}
	if what == S.FLIP and rule_count <= FIXED_CARDS:
		return {}       # the hardest sign waits one more card
	if what in [S.PLAIN, S.SAME] and card.act == LEAVE:
		return {}       # too many bags at once: the player would mostly wait
	# Counting signs must never be a matter of opinion (see _clear_signs).
	if S.MANY in signs and (S.SLEEP in signs or S.FLIP in signs or _clear_signs(seen).size() < 3):
		return {}
	var total := 0
	var twisters := 0
	var opposites := 0
	var leaves := 0
	for r in board:
		total += _cost(r)
		twisters += int(_cost(r) >= 3)
		opposites += int(r.act == OPPOSITE)
		leaves += int(r.act == LEAVE)
	# Two of either would leave a board that hardly any later card could balance.
	if opposites > 1 or leaves > 1 or total > mini(4 + (rule_count - 1) / 2, 8) or (twisters > 1 and rule_count < 8):
		return {}
	return card


## In case no idea passed in time: a sign that isn't in use, going whichever way balances best.
func _safe_card() -> Dictionary:
	var free := _clear_signs(range(SIGNS)).filter(func(k): return k not in recent and not rules.any(func(r): return r.sign == k))
	var pick := {}
	var least := INF
	for k in free:
		for side in [-1, 1]:
			var card := _card(k, -1, side)
			var board := _board_after(card)
			var sum := 0
			for n in 60:
				sum += _decide(_make_bag(lab, board, n % 2), board).side
			if absi(sum) < least:
				least = absi(sum)
				pick = card
	return pick


func _record_run() -> void:
	if refills == 0:            # after a refill it is still the same run
		runs += 1
		ads.count_run(runs)
	new_best = score > best_before
	best = maxi(best, score)
	if TRIP:
		trip.add(right - right_added)
		right_added = right
	world.report(score, best)
	_save()


func _finish() -> void:
	_record_run()
	show_rank = world.signed_in and score > 0     # both decided once, so the card doesn't jump
	offer = refills < ads.REFILLS and ads.refill_ready()
	_sound("best" if new_best else "over")
	_go(State.DEAD)


## The player watched the ad: all lives back, and the same run goes on after 3-2-1.
func _refill() -> void:
	if state != State.DEAD or not offer:
		return
	refills += 1
	offer = false
	lives = LIVES
	life_t = 0.0
	popups.clear()
	if done < next_rule - 1:    # a rule that is already on its way still comes
		next_rule = maxi(next_rule, done + AD_BAGS)
	calm = AD_BAGS
	special.rush = 0            # a scooter rush cut short by the game over doesn't come back
	if Special.kind_of(nxt) > 0:
		nxt = _make_bag(rng, rules, cur.col)
	p = clampf(p, 0.7, 1.0)     # like after any mistake: the missed bag is cleared
	_advance()
	slow = AD_BAGS
	paused = true
	resume_t = RESUME_TIME
	_save()


# ---------- update ----------

func _process(delta: float) -> void:
	if intro < INTRO_END:
		var fast := 4.0 if intro_skip and intro < INTRO_SPLIT else 1.0
		intro = minf(intro + minf(delta, 0.034) * fast, INTRO_END)
	if paused:
		_update_pause(minf(delta, 0.05))
	else:
		_tick(minf(delta, 0.05))
	world.tick(minf(delta, 0.1))
	if state == State.TITLE and intro >= INTRO_END:
		updater.tick(minf(delta, 0.1))
	if updater.step == updater.Step.DOWNLOADING:
		update_fill = lerpf(update_fill, updater.progress, 1.0 - exp(-5.0 * minf(delta, 0.1)))
	else:
		update_fill = 0.0
	ads.tick(minf(delta, 0.1), state == State.TITLE and intro >= INTRO_END and not (board_open or about_open or update_open or passport_open or arrival > 0))
	if TRIP:
		_update_trip(minf(delta, 0.1))
	_update_music(delta)
	_show_city()
	queue_redraw()


func _show_city() -> void:
	var view := get_viewport_rect().size
	var area := Rect2((W - view.x) * 0.5, -top_inset, view.x, view.y)
	sky.show_city(city, area, 0.0 if still else clock)     # clouds stand still when the phone asks for less motion
	scene.show_city(city, area, clock)


func _ride_time() -> float:
	var s := TIME_LATE + (TIME_START - TIME_LATE) * exp(-done / TIME_N) - TIME_CREEP * done
	s = maxf(s, TIME_MIN) * (SLOW_MULT if slow > 0 else 1.0)
	return maxf(s * (HARD_MULT if _decide(cur).hard else 1.0) * Special.time(cur), TIME_MIN)


func _tick(d: float) -> void:
	clock += d
	t += d
	bump_t += d
	life_t += d
	shown_score = lerpf(shown_score, score, 1.0 - exp(-14.0 * d))
	for q in popups:
		q.t += d
	popups = popups.filter(func(q): return q.t < q.life)
	for g in gone:
		g.t += d
	gone = gone.filter(func(g): return g.t < 0.4)
	if state in [State.PLAY, State.RULE, State.OOPS]:
		_invent()
	match state:
		State.PLAY:
			# The next bag hurries out of the curtain; its clock starts at 0.
			var v := 1.0 / _ride_time()
			if p < 0.0:
				v = maxf(v, 2.2)
			elif _decide(cur).side == 0:
				v *= 1.35       # waiting for a sleeper shouldn't drag
			p += v * d
			belt += v * d
			Special.ride(cur, p, d)
			if p >= 1.0:
				_answer(0)
		State.RULE:
			if t >= RULE_TIME:
				_go(State.PLAY)
		State.OOPS:
			if t >= OOPS_TIME:
				if lives <= 0:
					_finish()
				else:
					p = clampf(p, 0.7, 1.0)     # the missed bag is cleared; the next one starts fresh
					_advance()


# ---------- saving ----------

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		best = int(cfg.get_value("score", "best", 0))
		runs = int(cfg.get_value("score", "runs", 0))
		sfx_on = bool(cfg.get_value("audio", "sfx", true))
		music_on = bool(cfg.get_value("audio", "music", true))
		vib_on = bool(cfg.get_value("audio", "vibration", true))
		world.pending = int(cfg.get_value("world", "pending", 0))
		world.pending_week = int(cfg.get_value("world", "week", 0))
		trip.read(int(cfg.get_value("trip", "bags", 0)), int(cfg.get_value("trip", "stop", 0)), int(cfg.get_value("trip", "place", 0)))
		special.known = int(cfg.get_value("trip", "known", 0))
		ads.runs_since = int(cfg.get_value("ads", "runs", 0))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best", maxi(best, score))     # counts a run that isn't over yet
	cfg.set_value("score", "runs", runs)
	cfg.set_value("audio", "sfx", sfx_on)
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("audio", "vibration", vib_on)
	cfg.set_value("world", "pending", world.pending)
	cfg.set_value("world", "week", world.pending_week)
	cfg.set_value("trip", "bags", trip.total + right - right_added)      # the same
	cfg.set_value("trip", "stop", trip.stop)
	cfg.set_value("trip", "place", trip.place)
	cfg.set_value("trip", "known", special.known)
	cfg.set_value("ads", "runs", ads.runs_since)
	# Written next to it first: if the phone stops the app halfway, the old file is still whole.
	if cfg.save(save_path + ".new") == OK:
		DirAccess.rename_absolute(save_path + ".new", save_path)


# ---------- layout ----------
# Everything lines up on one grid: 32 px side margins, gaps in steps of 8.

const M := 32.0
const ROW_H := 60.0
const ROW_GAP := 6.0
const BOARD_PAD := 12.0
const BOARD_Y := 112.0
const BELT_Y := 470.0
const RUN_H := 40.0              # the line with the bags of this run on the result card
const REFILL_H := 140.0         # the refill button with its gap

func _vh() -> float:
	return get_viewport_rect().size.y - top_inset


## Everything moves down below a camera cutout; only the sky goes behind it.
func _find_cutout() -> void:
	if not OS.has_feature("mobile"):
		return
	var view := get_viewport_rect().size.y
	var cut := float(DisplayServer.get_display_safe_area().position.y) / maxf(DisplayServer.window_get_size().y, 1.0) * view
	top_inset = clampf(cut, 0.0, maxf(view - 1200.0, 0.0))


func _bag_pos(k: float) -> Vector2:
	if k < 0.0:                 # still behind the curtain
		return Vector2(W * 0.5, 600.0 + k / 0.3 * 65.0)
	return Vector2(W * 0.5, lerpf(600.0, _vh() - 215.0, k))


func _bag_scale(k: float) -> float:
	return 0.5 + k * (0.6 if k < 0.0 else 0.45)


func _chute(side: int) -> Rect2:
	return Rect2(M - 8.0 if side < 0 else W - M + 8.0 - 120.0, _vh() - 560.0, 120, 160)


func _belt_half(y: float) -> float:
	return lerpf(96.0, 262.0, (y - BELT_Y) / (_vh() - BELT_Y))


func _switch(i: int) -> Rect2:      # 0 = sound effects, 1 = music, 2 = vibration
	if paused:
		return Rect2(W * 0.5 - 124.0 + i * 88.0, _pause_card().end.y - 104.0, 72, 72)
	return Rect2(W - M - 72.0 - (2 - i) * 88.0, 32, 72, 72)


func _pause_button() -> Rect2:
	return Rect2(W - M - 64.0, 32, 64, 68)


func _pause_card() -> Rect2:
	return Rect2(W * 0.5 - 232.0, _vh() * 0.5 - 296.0, 464, 592)


func _pause_row(i: int) -> Rect2:
	var r := _pause_card()
	return Rect2(r.position.x + 32, r.position.y + 136 + i * 112, r.size.x - 64, 96)


func _play_button() -> Rect2:
	return Rect2(W * 0.5 - 168.0, _vh() - (264.0 if world.enabled() else 208.0), 336, 112)


func _best_chip(i: int) -> Rect2:       # 0 = my best, 1 = the world's best, opens the leaderboard
	return Rect2(M + i * ((W - M * 2.0 + 16.0) * 0.5), _vh() - 128.0, (W - M * 2.0 - 16.0) * 0.5, 100)


func _result_card() -> Rect2:
	var more := (48.0 if show_rank else 0.0) + (REFILL_H if offer else 0.0) + (RUN_H if TRIP else 0.0)
	return Rect2(W * 0.5 - 272.0, _vh() * 0.5 - 352.0 - more * 0.5, 544, 672 + more)


func _result_row(i: int) -> Rect2:      # 0 = play again, 1 = quit
	var r := _result_card()
	return Rect2(r.position.x + 32, r.end.y - 240 + i * 112, r.size.x - 64, 96)


func _refill_button() -> Rect2:         # above the other two
	var r := _result_row(0)
	return Rect2(r.position.x, r.position.y - REFILL_H, r.size.x, 124)


func _trip_button() -> Rect2:
	return Rect2(M, _play_button().position.y - 120.0, W - M * 2.0, 104)


func _passport_card() -> Rect2:
	return Rect2(M, (_vh() - 1032.0) * 0.5, W - M * 2.0, 1032)


func _passport_cell(i: int) -> Rect2:
	var r := _passport_card()
	var half := (r.size.x - 48.0 - 16.0) * 0.5
	return Rect2(r.position.x + 24 + (i % 2) * (half + 16), r.position.y + 128 + (i / 2) * 192, half, 176)


func _passport_close() -> Rect2:
	var r := _passport_card()
	return Rect2(r.get_center().x - 168.0, r.end.y - 120, 336, 88)


func _arrival_card() -> Rect2:
	return Rect2(W * 0.5 - 272.0, _vh() * 0.5 - 404.0, 544, 808)


func _arrival_button() -> Rect2:
	var r := _arrival_card()
	return Rect2(r.position.x + 32, r.end.y - 128, r.size.x - 64, 96)


func _about_button() -> Rect2:
	return Rect2(M, 32, 72, 72)


func _update_shown() -> bool:
	return updater.step != updater.Step.NONE


func _update_button() -> Rect2:         # between the about button and the switches
	return Rect2(M + 88.0, 32, W - M * 2.0 - 88.0 - 264.0, 72)


func _update_card() -> Rect2:
	var high := 440.0 + _update_lines().size() * 44.0
	return Rect2(W * 0.5 - 272.0, (_vh() - high) * 0.5, 544, high)


func _update_row(i: int) -> Rect2:      # 0 = update, 1 = later
	var r := _update_card()
	return Rect2(r.position.x + 32, r.end.y - 240 + i * 112, r.size.x - 64, 96)


## What's new, cut into lines that fit the card: {text, first}.
func _update_lines() -> Array:
	var lines := []
	for note: String in updater.shown_notes():
		var line := ""
		var first := true
		for word in note.split(" ", false):
			var longer := word if line == "" else line + " " + word
			if line != "" and UI_FONT.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x > 440.0:
				lines.append({"text": line, "first": first})
				first = false
				longer = word
			line = longer
		lines.append({"text": line, "first": first})
	return lines.slice(0, 8)


func _about_card() -> Rect2:
	var high := 872.0 + (112.0 if ads.has_choices() else 0.0)
	return Rect2(W * 0.5 - 272.0, (_vh() - high) * 0.5, 544, high)


func _about_row(i: int) -> Rect2:       # 0 = privacy policy, 1 = licences, 2 = close, 3 = ad choices
	if ads.has_choices() and i >= 2:
		i = 5 - i               # close stays at the bottom
	var r := _about_card()
	return Rect2(r.position.x + 32, r.position.y + 512 + i * 112, r.size.x - 64, 96)


func _world_card() -> Rect2:
	return Rect2(M, (_vh() - 1056.0) * 0.5, W - M * 2.0, 1056)


func _world_tab(i: int) -> Rect2:       # 0 = this week, 1 = all time
	var r := _world_card()
	var half := (r.size.x - 48.0 - 16.0) * 0.5
	return Rect2(r.position.x + 24 + i * (half + 16), r.position.y + 120, half, 64)


func _world_close() -> Rect2:
	var r := _world_card()
	if _sync_shown():
		return Rect2(r.get_center().x + 8.0, r.end.y - 120, 296, 88)
	return Rect2(r.get_center().x - 168.0, r.end.y - 120, 336, 88)


func _world_sync() -> Rect2:
	var r := _world_card()
	return Rect2(r.get_center().x - 304.0, r.end.y - 120, 296, 88)


func _sync_shown() -> bool:
	return world.view() != world.View.SIGNED_OUT


func _world_action() -> Rect2:          # sign in or try again
	var r := _world_card()
	return Rect2(r.get_center().x - 168.0, r.position.y + 520, 336, 96)


# ---------- drawing ----------

func _draw() -> void:
	var view := get_viewport_rect().size
	position = Vector2((view.x - W) * 0.5, top_inset)     # centred on wide screens
	_draw_belt()
	match state:
		State.TITLE:
			_draw_title()       # also under the opening, so its letters are ready when it shows
			if intro < INTRO_END:
				_draw_intro(view)
			return
		State.DEAD:
			_draw_board()
			draw_rect(Rect2(-position, view), Color(OUT, 0.55 * minf(t / 0.2, 1.0)))
			_draw_result()
			if arrival > 0:
				draw_rect(Rect2(-position, view), Color(OUT, 0.55))
				_draw_arrival()
			return
	for side in [-1, 1]:
		_draw_chute(side)
	if paused:
		# The bag stays hidden, so a pause can't be used to study it.
		_draw_hud()
		_draw_board()
		draw_rect(Rect2(-position, view), Color(OUT, 0.55))
		_draw_pause()
		return
	if p - 1.0 > -0.3:
		_draw_bag(nxt, _bag_pos(p - 1.0), _bag_scale(p - 1.0), 0.0)
		_draw_curtain()
	var lean := clampf(drag, -SWIPE_DIST, SWIPE_DIST) if state == State.PLAY else 0.0
	var wob := sin(clock * 50.0) * 7.0 * maxf(0.0, 0.4 - t) / 0.4 if state == State.OOPS else 0.0
	_draw_bag(cur, _bag_pos(p) + Vector2(lean * 0.9 + wob, 0), _bag_scale(p), lean * 0.003)
	if p < 0.12:
		_draw_curtain()
	for g in gone:
		var k: float = g.t / 0.4
		var to := Vector2(W * 0.5, _vh() + 260.0)
		if g.side == Special.UP:
			_draw_bag(g.bag, g.pos.lerp(Vector2(W * 0.5, -260.0), k * k), g.scale * (1.0 - 0.4 * k), 0.0)
			continue
		if g.side != 0:
			to = _chute(g.side).get_center()
		var from: Vector2 = g.pos
		_draw_bag(g.bag, from.lerp(to, k) - Vector2(0, sin(k * PI) * (90.0 if g.side != 0 else 0.0)), g.scale * (1.0 - 0.75 * k if g.side != 0 else 1.0), g.side * k * 1.2)
	_draw_hud()
	_draw_board()
	for q in popups:
		var a: float = clampf((q.life - q.t) * 5.0, 0.0, 1.0)
		_label(q.text, Rect2(q.pos.x - 200, q.pos.y - 40 - q.t * 70.0, 400, 60), q.size, Color(q.col, a), 14)
	var kind := Special.kind_of(cur)
	if state == State.RULE and meeting:
		_draw_banner(Special.NAMES[kind], Special.HOW[kind], Color("1E7F86"))
	elif state == State.RULE:
		var other: bool = not swapped and rules[-1].act == OPPOSITE
		_draw_banner("THIS RULE CHANGED" if changed else "NEW RULE", banner, Color("4B3C9E"), other, 38 if changed else 28)
		if other and t >= 0.12:
			_swap_icon(_badge(Color("7C4DDB")), 20.0)
	elif state == State.OOPS:
		_draw_oops()
	elif done < 2:
		_label("RED AND BLUE SWAPPED!" if sides_changed else "SWIPE THE BAG!", Rect2(0, _vh() - 136, W, 56), 44, Color.WHITE, 14)
	elif kind > 0 and not special.knows(kind):
		_label(Special.HOW[kind], Rect2(M, _vh() - 136, W - M * 2.0, 56), 44, Color.WHITE, 14)


func _draw_belt() -> void:
	if city == 2:               # the only part of a city that moves
		draw_set_transform(Vector2(640, 262.0 + (0.0 if still else sin(clock * 0.7) * 7.0)), 0.0 if still else sin(clock * 0.5) * 0.04)
		CityArt.balloon(self)
		draw_set_transform(Vector2.ZERO)
	var h := _vh()
	# Belt with moving slats.
	var c := W * 0.5
	var a := _belt_half(BELT_Y)
	var b := _belt_half(h)
	_fill_outlined(PackedVector2Array([Vector2(c - a - 14, BELT_Y), Vector2(c + a + 14, BELT_Y), Vector2(c + b + 34, h + 20), Vector2(c - b - 34, h + 20)]), Color("FFC53D"), 8.0)
	_fill_outlined(PackedVector2Array([Vector2(c - a, BELT_Y), Vector2(c + a, BELT_Y), Vector2(c + b, h + 20), Vector2(c - b, h + 20)]), Color("5D5890"), 6.0)
	for i in 9:
		var y := lerpf(BELT_Y, h, pow(fposmod(belt * 0.9 + i / 9.0, 1.0), 1.25))
		draw_line(Vector2(c - _belt_half(y) + 5, y), Vector2(c + _belt_half(y) - 5, y), Color(OUT, 0.35), 6.0)
	# End of the belt: a bag that gets here untouched has been missed.
	if state != State.TITLE:
		var ey := h - 62.0
		var eh := _belt_half(ey)
		for i in 10:
			draw_rect(Rect2(c - eh + eh * 0.2 * i, ey, eh * 0.2, 22), YELLOW if i % 2 else OUT)
	_draw_curtain()


func _draw_curtain() -> void:
	for i in 6:
		draw_style_box(_box(Color("7A74B0") if i % 2 else Color("5D5890"), 4, 5), Rect2(W * 0.5 - 108 + i * 36, 486, 37, 62 - (i % 2) * 8))
	var head := Rect2(W * 0.5 - 126, 452, 252, 42)
	draw_style_box(_box(Color("FF5A7A"), 16), head)
	if city > 0:
		_label(trip.CITIES[city].name, head, 30, Color.WHITE, 8)


func _draw_chute(side: int) -> void:
	# The side a bag just went to dips like a pressed button.
	var down := gone.any(func(g): return g.side == side and g.t < 0.3)
	var r := _button(_chute(side), SIDE_COLS[side], down)
	_arrow(r.get_center(), side, 34.0, Color.WHITE, true)
	if done < SIDE_BAGS and state != State.DEAD:
		var c := 0 if side == red_side else 1
		var at := Vector2(r.get_center().x, r.position.y - 46.0)
		_mini_bag(at, BAG_COLS[c], false, 2.0)
		_pattern(c, at + Vector2(0, 6), Vector2(28, 16), 2, 2)


# ---------- top of the screen ----------

func _draw_hud() -> void:
	# Lives left, score centre, combo right, all centred on one line.
	var cy := 64.0
	for i in LIVES:
		var pop := maxf(0.0, 1.0 - life_t / 0.5) * 0.5 if i == lives - 1 else 0.0    # a life won back
		_mini_bag(Vector2(M + 24.0 + i * 56.0, cy), YELLOW if i < lives else Color("5E7FA0"), false, 1.25 + pop)
	var bump := maxf(0.0, 1.0 - bump_t / 0.18) * 12.0
	# Moving text is scaled, not resized: every new font size costs its own texture.
	draw_set_transform(Vector2(W * 0.5, cy), 0.0, Vector2.ONE * (1.0 + bump / 72.0))
	_label(_commas(roundi(shown_score)), Rect2(-150, -40, 300, 80), 72, Color.WHITE, 16)
	draw_set_transform(Vector2.ZERO)
	var b := _button(_pause_button(), Color.WHITE, false)
	for x in [-9.0, 9.0]:
		draw_line(b.get_center() + Vector2(x, -12), b.get_center() + Vector2(x, 12), OUT, 8.0)
	var c := Vector2(W - M - 64.0 - 16.0 - 40.0, cy)
	draw_circle(c, 40, OUT, true, -1.0, true)
	draw_circle(c, 33, Color("5E4FA8"), true, -1.0, true)
	var full := _mult() >= MAX_MULT
	var part := 1.0 if full else float(combo % COMBO_STEP) / COMBO_STEP
	if part > 0.0:
		draw_arc(c, 28.0, -PI / 2, -PI / 2 + TAU * part, 40, YELLOW, 9.0, true)
	_label("x%d" % _mult(), Rect2(c.x - 40, cy - 30, 80, 60), 32, YELLOW if _mult() > 1 else Color.WHITE, 0)


func _draw_board() -> void:
	var rows := rules.size() + 1
	var ruling := state == State.RULE and not meeting
	var k := 1.0
	if ruling:
		k = 1.0 - pow(1.0 - clampf(t / 0.35, 0.0, 1.0), 3.0)
	var is_new := ruling and not swapped
	var shown := rows - (1.0 - k if is_new and grew else 0.0)
	var head := 30.0 if rules.size() > 0 else 0.0
	var r := Rect2(M, BOARD_Y, W - M * 2.0, BOARD_PAD * 2.0 + head + shown * (ROW_H + ROW_GAP) - ROW_GAP)
	draw_style_box(_box(OUT, 28, 0), Rect2(r.position + Vector2(0, 8), r.size))
	draw_style_box(_box(Color("3A2C74"), 28, 6), r)
	if head > 0.0:
		_label("TOP RULE WINS", Rect2(r.position.x, r.position.y + 9, r.size.x, 28), 24, YELLOW, 0)
	for i in range(rules.size() - 1, -1, -1):
		var slot := rules.size() - 1 - i
		var fresh := is_new and slot == 0
		_draw_rule_row(_row(slot if not is_new or fresh else slot - 1.0 + k, head), rules[i], slot == 0, fresh, state == State.OOPS and oops_rule == i, k if fresh else 1.0)
	_draw_colour_row(_row(rows - 1 if not (is_new and grew) else rows - 2.0 + k, head), (ruling and swapped) or (sides_changed and done < SIDE_BAGS), state == State.OOPS and oops_rule == -1)


func _row(slot: float, head: float) -> Rect2:
	return Rect2(M + BOARD_PAD, BOARD_Y + BOARD_PAD + head + slot * (ROW_H + ROW_GAP), W - (M + BOARD_PAD) * 2.0, ROW_H)


func _row_col(top: bool, fresh: bool, hot: bool) -> Color:
	if hot:
		return Color("FFB3C0")
	if fresh:
		return YELLOW if still or fposmod(clock * 3.0, 1.0) < 0.5 else Color("FFF6C2")     # no blinking when the phone asks for less motion
	return Color("FFF0A8") if top else Color("EFEAFF")


func _draw_rule_row(r: Rect2, rule: Dictionary, top: bool, fresh: bool, hot: bool, k: float) -> void:
	if k < 1.0:
		r = r.grow_individual(-r.size.x * 0.5 * (1.0 - k), 0, -r.size.x * 0.5 * (1.0 - k), 0)
	draw_style_box(_box(_row_col(top, fresh, hot), 16, 0), r)
	if k < 0.95:
		return
	var icon := Vector2(r.position.x + 40.0, r.get_center().y)
	_card_icon(rule, icon)
	_label(_card_name(rule), Rect2(r.position.x + 80, r.position.y, r.size.x - 80 - 192, r.size.y), 34, OUT, 0, HORIZONTAL_ALIGNMENT_LEFT)
	var pill := Rect2(r.end.x - 176.0, r.position.y + 8, 168, r.size.y - 16)
	match rule.act:
		LEAVE:
			_pill(pill, Color("E0314B"), "DON'T TOUCH")
		OPPOSITE:
			_pill(pill, Color("7C4DDB"), "")
			_swap_icon(Vector2(pill.position.x + 26.0, pill.get_center().y), 13.0)
			_label("OPPOSITE", Rect2(pill.position.x + 46, pill.position.y, pill.size.x - 54, pill.size.y), 24, Color.WHITE, 0)
		_:
			_pill(pill, SIDE_COLS[rule.act], "", rule.act)


func _draw_colour_row(r: Rect2, fresh: bool, hot: bool) -> void:
	var half := (r.size.x - ROW_GAP) * 0.5
	for i in 2:
		var side := -1 if i == 0 else 1            # left-going colour on the left
		var c := 0 if side == red_side else 1
		var q := Rect2(r.position.x + i * (half + ROW_GAP), r.position.y, half, r.size.y)
		draw_style_box(_box(_row_col(false, fresh, hot), 16, 0), q)
		var icon := Vector2(q.position.x + 40.0, q.get_center().y + 3)
		_mini_bag(icon, BAG_COLS[c], false)
		_pattern(c, icon + Vector2(0, 3), Vector2(14, 8), 2, 2)
		_label(COL_NAMES[c], Rect2(q.position.x + 80, q.position.y, 110, q.size.y), 34, BAG_DARK[c], 0, HORIZONTAL_ALIGNMENT_LEFT)
		_pill(Rect2(q.end.x - 96.0, q.position.y + 8, 88, q.size.y - 16), SIDE_COLS[side], "", side)


func _card_icon(card: Dictionary, c: Vector2) -> void:
	match card.sign:
		S.FLIP:
			_mini_bag(c - Vector2(0, 3), BAG_COLS[card.col] if card.col >= 0 else Color("B79CF0"), true)
			if card.col >= 0:
				_pattern(card.col, c - Vector2(0, 6), Vector2(14, 8), 2, 2)
			return
		S.PLAIN:
			_mini_bag(c + Vector2(0, 3), Color("B79CF0"), false)
			return
		S.MANY:
			_label("2+", Rect2(c.x - 30, c.y - 30, 60, 60), 36, Color("5E4FA8"), 0)
			return
		S.SAME:
			for x in [-14.0, 14.0]:
				_mini_bag(c + Vector2(x, 3), Color("B79CF0"), false, 0.62)
			return
	if card.col < 0:
		_sign(card.sign, c, 22.0)
		return
	_mini_bag(c + Vector2(-16, 3), BAG_COLS[card.col], false, 0.8)
	_pattern(card.col, c + Vector2(-16, 5), Vector2(11, 6), 2, 2)
	_sign(card.sign, c + Vector2(13, 6), 14.0)


## A sign about u high and wide around c, for the board.
func _sign(id: int, c: Vector2, u: float) -> void:
	match id:
		S.STAR:
			_star(c, u)
		S.HEART:
			_heart(c, u * 0.9)
		S.SLEEP:
			_label("Zz", Rect2(c.x - 30, c.y - 30, 60, 60), int(u * 1.64), Color("5E4FA8"), 0)
		S.MOON:
			_moon(c, u)
		S.BOLT:
			_bolt(c, u)
		S.SHADES:
			_shades(c, u / 60.0)
		S.HAT:
			_hat(c + Vector2(0, u * 0.85), u / 58.0)


## A coloured tag saying what to do: a word, or an arrow.
func _pill(r: Rect2, col: Color, text: String, side: int = 0) -> void:
	draw_style_box(_box(col, 14, 0), r)
	if side == 0:
		_label(text, r, 24, Color.WHITE, 0)
	else:
		_arrow(r.get_center(), side, 15.0, Color.WHITE, false)


## Two arrows passing each other, u wide to each side: the other way round.
func _swap_icon(c: Vector2, u: float) -> void:
	for side in [-1, 1]:
		_arrow(c + Vector2(0, side * u * 0.55), side, u, Color.WHITE, false, 0.28, 0.5)


## Full-width strip for news and mistakes, always in the same place. badge = leave room for a sign on the left.
func _draw_banner(small: String, big: String, col: Color, badge := false, small_size := 28) -> void:
	var k := 1.0 - pow(1.0 - clampf(t / 0.2, 0.0, 1.0), 3.0)
	var r := Rect2(-position.x - 10.0, 540.0 - 64.0 * k, get_viewport_rect().size.x + 20.0, 128.0 * k)
	draw_rect(r.grow_individual(0, 6, 0, 6), OUT)
	draw_rect(r, col)
	if k > 0.9:
		var x := M + (100.0 if badge else 0.0)
		_label(small, Rect2(x, 490, W - M - x, 34), small_size, YELLOW, 0)
		_label(big, Rect2(x, 526, W - M - x, 64), 48, Color.WHITE, 0)


## The round sign at the left of the strip. Returns its middle.
func _badge(col: Color) -> Vector2:
	var c := Vector2(M + 40.0, 540.0)
	draw_circle(c, 42.0, OUT, true, -1.0, true)
	draw_circle(c, 35.0, col, true, -1.0, true)
	return c


## A mistake. Too slow and wrong side have their own colour and sign, so they can't be mixed up.
func _draw_oops() -> void:
	var late := oops_title == "TOO SLOW!"
	_draw_banner(oops_title, oops_text, Color("A85A00") if late else Color("C9304A"), true, 44)
	if t < 0.12:                # the strip is still opening
		return
	var c := _badge(Color.WHITE)
	if late:                    # a clock
		draw_line(c, c - Vector2(0, 22), OUT, 7.0, true)
		draw_line(c, c + Vector2(15, 8), OUT, 7.0, true)
		draw_circle(c, 5.0, OUT, true, -1.0, true)
	else:                       # a cross
		for x in [-14.0, 14.0]:
			draw_line(c + Vector2(x, -14), c + Vector2(-x, 14), Color("C9304A"), 10.0, true)


# ---------- opening ----------

## Starts as a copy of Android's launch screen, so the change from one to the other can't be seen.
func _draw_intro(view: Vector2) -> void:
	var c := view * 0.5 - position
	var size := 504.0
	if OS.has_feature("mobile"):        # Android draws the picture 288 dp wide
		size = 288.0 * DisplayServer.screen_get_dpi() / 160.0 * view.x / maxf(DisplayServer.window_get_size().x, 1.0)
	var u := size / 768.0
	var open := smoothstep(INTRO_OPEN, INTRO_END, intro)
	var gap := open * (view.x * 0.5 + view.y * 0.04 + 60.0)
	var dir := Vector2(-0.0733, 1.0)    # along the white slash, per pixel down
	var reach := lerpf(219.0 * u, view.y * 0.5 + 60.0, smoothstep(INTRO_SPLIT, INTRO_OPEN, intro))
	var far := view.y * 0.5 + 60.0
	for side in [-1.0, 1.0]:
		var at := c + Vector2(side * gap, 0)
		_draw_intro_wall(at, side, dir, far, view.x * 0.5 + 120.0)
		if intro >= INTRO_SPLIT:
			# Half of the picture, cut along the slash.
			var half := size * 0.5
			var pts := PackedVector2Array([-dir * half, dir * half, Vector2(side * half, half), Vector2(side * half, -half)])
			var uvs := PackedVector2Array()
			for i in 4:
				uvs.append(pts[i] / size + Vector2(0.5, 0.5))
				pts[i] += at
			draw_colored_polygon(pts, Color.WHITE, uvs, LAUNCH_PIC)
			for w in [[43.0, OUT], [20.0, Color.WHITE]]:
				draw_line(at - dir * reach, at + dir * reach, w[1], w[0] * u, true)
				for end in [-1.0, 1.0]:
					draw_circle(at + dir * reach * end, w[0] * u * 0.5, w[1], true, -1.0, true)
	if intro < INTRO_SPLIT:
		_draw_loading(c, size)


## One half of the purple wall with the game's signs drifting over it, cut along the slash.
func _draw_intro_wall(at: Vector2, side: float, dir: Vector2, far: float, wide: float) -> void:
	var wall := PackedVector2Array([-dir * far, dir * far, Vector2(side * wide, far), Vector2(side * wide, -far)])
	draw_set_transform(at)
	draw_colored_polygon(wall, LAUNCH_COL)
	var show := smoothstep(INTRO_HOLD, INTRO_HOLD + 0.4, intro)
	if show <= 0.0:
		draw_set_transform(Vector2.ZERO)
		return
	if intro_signs.is_empty():
		intro_signs = _make_intro_signs()
	var ink := Color(Color("7C68DA"), show)
	var drift := Vector2(-24.0, -24.0) * intro
	for y in range(-ceili(far / 138.0), ceili(far / 138.0) + 2):
		for x in range(-ceili(wide / 150.0) - 1, ceili(wide / 150.0) + 2):
			var pos := Vector2(x * 150.0 + (75.0 if posmod(y, 2) else 0.0), y * 138.0) + drift
			var inside := side * (pos.x - dir.x * pos.y)      # distance from the cut
			if inside < -50.0 or absf(pos.x) > wide:
				continue
			var turn := Transform2D(sin((x + y * 6) * 1.7) * 0.4, pos)
			for shape in intro_signs[posmod(x + y * 3, intro_signs.size())]:
				var pts: PackedVector2Array = turn * shape
				if inside > 50.0:
					draw_colored_polygon(pts, ink)
					continue
				for part in Geometry2D.intersect_polygons(pts, wall):
					if not Geometry2D.triangulate_polygon(part).is_empty():
						draw_colored_polygon(part, ink)
	for i in 6:                 # soft light behind the bag
		var glow := PackedVector2Array()
		for j in 25:
			glow.append(dir.normalized().rotated(-side * PI * j / 24.0) * (390.0 - i * 45.0))
		draw_colored_polygon(glow, Color(1, 1, 1, 0.035 * show))
	draw_set_transform(Vector2.ZERO)


## Star, heart, moon, lightning and bag as plain shapes, each a list of outlines.
func _make_intro_signs() -> Array:
	var r := 42.0
	var star := PackedVector2Array()
	for k in 10:
		star.append(Vector2.from_angle(-PI * 0.5 + PI * k / 5.0) * (r if k % 2 == 0 else r * 0.46))
	var heart := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		heart.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * r / 17.0)
	var moon := PackedVector2Array()
	for k in 17:
		moon.append(Vector2.from_angle(PI * 0.35 + PI * 1.3 * k / 16.0) * r * 0.9)
	for k in 11:
		moon.append(Vector2(r * 0.42, 0) + Vector2.from_angle(-PI * 0.52 - PI * 0.96 * k / 10.0) * r * 0.72)
	var bolt := PackedVector2Array([Vector2(0.25, -1), Vector2(-0.6, 0.15), Vector2(-0.05, 0.15), Vector2(-0.25, 1), Vector2(0.6, -0.2), Vector2(0.05, -0.2)])
	for k in bolt.size():
		bolt[k] *= r
	var body := PackedVector2Array()
	for k in 4:                 # rounded corners
		var corner := Vector2(24 if k in [0, 3] else -24, 22 if k < 2 else -7)
		for j in 5:
			body.append(corner + Vector2.from_angle(PI * 0.5 * (k + j / 4.0)) * 12.0)
	var handle := PackedVector2Array([Vector2(-19, -19), Vector2(-19, -40), Vector2(19, -40), Vector2(19, -19), Vector2(11, -19), Vector2(11, -32), Vector2(-11, -32), Vector2(-11, -19)])
	return [[star], [heart], [moon], [bolt], [body, handle]]


## The bag hops left, right, left, right while a small one rides the belt.
func _draw_loading(c: Vector2, size: float) -> void:
	var k := clampf((intro - INTRO_HOLD) / (INTRO_SPLIT - INTRO_HOLD), 0.0, 1.0)
	var show := smoothstep(0.0, 0.14, k) * (1.0 - smoothstep(0.88, 1.0, k))
	var foot := c + Vector2(0, size * 0.281)        # where the wheels stand
	# Four hops. Squares of sines: no speed at the start and the end, so nothing jerks.
	var air := pow(sin(k * PI * 4.0), 2.0)
	var squash := pow(sin(k * PI * 8.0), 2.0) * 0.025 * (1.0 if fposmod(k * 4.0, 1.0) < 0.5 else -1.0)
	var lean := sin(k * PI * 4.0) * air * -0.10
	draw_colored_polygon(_ell(foot + Vector2(0, 6), size * 0.25 * (1.0 - air * 0.25), size * 0.028), Color(OUT, 0.22 * show))
	draw_set_transform(foot - Vector2(0, air * size * 0.085), lean, Vector2(1.0 - squash, 1.0 + squash))
	draw_texture_rect(LAUNCH_PIC, Rect2(-size * 0.5, -size * 0.781, size, size), false)
	# The belt: scaled as one piece, so the text keeps one font size.
	var wide := 400.0
	var ride := smoothstep(0.08, 0.86, k)
	draw_set_transform(foot + Vector2(0, 130.0 + 30.0 * (1.0 - show)), 0.0, Vector2.ONE * maxf(show, 0.001))
	draw_style_box(_box(Color("5D5890"), 22, 7), Rect2(-wide * 0.5, -22, wide, 44))
	for i in 10:
		var x := -wide * 0.5 + 22.0 + fposmod(i * 38.0 + ride * 190.0, 380.0) * (wide - 44.0) / 380.0
		draw_line(Vector2(x, -13), Vector2(x, 13), Color(OUT, 0.35), 5.0)
	var fill := 30.0 + ride * (wide - 44.0)
	draw_style_box(_box(YELLOW, 15, 0), Rect2(-wide * 0.5 + 7.0, -15, fill, 30))
	_mini_bag(Vector2(-wide * 0.5 + 7.0 + fill - 15.0, -32.0), BAG_COLS[0], false, 1.5)
	_label("SORTING BAGS", Rect2(-200, 40, 400, 50), 36, Color.WHITE, 12)
	draw_set_transform(Vector2.ZERO)


# ---------- title and result ----------

func _draw_title() -> void:
	var h := _vh()
	_label("NOT MY", Rect2(0, 132, W, 150), 176, YELLOW, 34)
	_label("BAG", Rect2(0, 280, W, 150), 176, Color.WHITE, 34)
	var mid := (480.0 + _trip_button().position.y) * 0.5 + 14.0 if TRIP else lerpf(480.0, h - 240.0, 0.6)
	_draw_bag({"col": 0, "prev": -1, "signs": [S.STAR]}, Vector2(W * 0.5, mid + (0.0 if still else sin(clock * 2.5) * 8.0)), 1.05 if TRIP else 1.15, 0.0 if still else sin(clock * 2.0) * 0.06)
	if TRIP:
		var face := _button(_trip_button(), Color.WHITE, false)
		_draw_trip_bar(face.grow_individual(-16, -10, -16, -10), "%s / %s BAGS" % [_commas(trip.have()), _commas(trip.need())])
	var b := _button(_play_button(), YELLOW, false)
	_label("PLAY", b, 60, OUT, 0)
	if world.enabled():
		_draw_bests()
	elif best > 0:
		_label("BEST %s" % _commas(best), Rect2(0, h - 76, W, 44), 32, Color.WHITE, 12)
	_draw_switches()
	var c := _button(_about_button(), Color.WHITE, false).get_center()
	draw_circle(c - Vector2(0, 14), 5.0, OUT, true, -1.0, true)
	draw_style_box(_box(OUT, 3, 0), Rect2(c.x - 4, c.y - 4, 8, 22))
	if _update_shown():
		_draw_update_button()
	if board_open:
		draw_rect(Rect2(-position, get_viewport_rect().size), Color(OUT, 0.55))
		_draw_world()
	elif update_open:
		draw_rect(Rect2(-position, get_viewport_rect().size), Color(OUT, 0.55))
		_draw_update()
	elif about_open:
		draw_rect(Rect2(-position, get_viewport_rect().size), Color(OUT, 0.55))
		_draw_about()
	elif arrival > 0:
		draw_rect(Rect2(-position, get_viewport_rect().size), Color(OUT, 0.55))
		_draw_arrival()
	elif passport_open:
		draw_rect(Rect2(-position, get_viewport_rect().size), Color(OUT, 0.55))
		_draw_passport()


## The flight to the next city: the stamp of the last one, a plane on its way, the stamp to win.
func _draw_trip_bar(r: Rect2, text: String) -> void:
	var from: int = trip.city(trip.stop)
	var to: int = trip.city(trip.stop + 1)
	var small := r.size.y * 0.5
	var big := r.size.y * 0.68
	var part := clampf((trip.shown - trip.mark(trip.stop)) / trip.need(), 0.0, 1.0)
	var x0 := r.position.x + small * 2.0 + 14.0
	var x1 := r.end.x - big * 2.0 - 12.0
	_label("NEXT: %s" % trip.CITIES[to].name, Rect2(x0, r.position.y + 2, (x1 - x0) * 0.58, 30), 28, OUT, 0, HORIZONTAL_ALIGNMENT_LEFT)
	_label(text, Rect2(x0 + (x1 - x0) * 0.61, r.position.y + 2, (x1 - x0) * 0.39, 30), 28, Color("4B3C9E"), 0, HORIZONTAL_ALIGNMENT_RIGHT)
	# The sky between the cities, yellow where the plane has been. It runs under both stamps.
	var y := r.end.y - 18.0
	var a := r.position.x + small
	var b := r.end.x - big
	draw_style_box(_box(Color("BFE9FF"), 15, 5), Rect2(a, y - 15, b - a, 30))
	var at := lerpf(x0 + 16.0, x1 - 20.0, part)
	draw_rect(Rect2(a, y - 10, at - a, 20), YELLOW)
	draw_rect(Rect2(a, y - 8, at - a, 5), Color(1, 1, 1, 0.6))
	var x := b - 8.0
	while x > at + 44.0:        # the rest of the way, dashed from the far end so it never shifts
		draw_line(Vector2(x - 12.0, y), Vector2(x, y), Color.WHITE, 5.0)
		x -= 26.0
	CityArt.stamp(self, from, Vector2(r.position.x + small, r.get_center().y), small, true, trip.gold(from))
	# Nearly there: the next stamp gets excited.
	var beat := 0.0 if still else maxf(part - 0.8, 0.0) * 5.0 * (0.5 - 0.5 * cos(clock * 6.0)) * 0.07
	CityArt.stamp(self, to, Vector2(r.end.x - big, r.get_center().y), big, true, trip.stop >= trip.stops(), 0.0, 1.0 + beat)
	CityArt.plane(self, Vector2(at, y - 2.0 + (0.0 if still else sin(clock * 3.0) * 2.0)), 0.82, -0.06)


func _draw_arrival() -> void:
	var r := _arrival_card()
	var i: int = trip.city(arrival)
	var first: bool = arrival <= trip.stops()
	_draw_card(r, ("WELCOME TO %s!" if first else "BACK IN %s!") % trip.CITIES[i].name, Color("4B3C9E"))
	# The stamp comes down like a real one.
	var k := 1.0 if still else clampf((arrival_t - 0.15) / 0.22, 0.0, 1.0)
	if k > 0.0:
		CityArt.stamp(self, i, Vector2(r.get_center().x, r.position.y + 240), 112.0, true, not first, -0.14, 1.0 + (1.0 - k * k) * 1.2)
	var extra: bool = Special.ON.get(i, false)
	var bag := Special.make(i if extra else 0, 1, -1, [])
	_draw_bag(bag, Vector2(r.get_center().x, r.position.y + 500), 0.56, 0.0, i)
	_label(("WATCH FOR THE %s" % Special.NAMES[i] if extra else "NEW BACKGROUND AND BAG") if first else "YOU GOT THE GOLD STAMP", Rect2(r.position.x + 32, r.position.y + 608, r.size.x - 64, 44), 34, Color("4B3C9E"), 0)
	_label("CONTINUE", _button(_arrival_button(), YELLOW, false), 48, OUT if arrival_t >= RETRY_DELAY else Color(OUT, 0.35), 0)


func _draw_passport() -> void:
	var r := _passport_card()
	_draw_card(r, "PASSPORT", Color("4B3C9E"))
	for i in trip.CITIES.size():
		var q := _passport_cell(i)
		var open: bool = trip.reached(i)
		var used: bool = open and trip.place == i
		draw_style_box(_box(YELLOW if used else (Color("EFEAFF") if open else Color("F4F2FA")), 24, 5 if used else 0), q)
		var soon: bool = i == trip.stop + 1
		CityArt.stamp(self, i, Vector2(q.position.x + 78, q.get_center().y), 62.0, open or soon, trip.gold(i), -0.1)
		if soon:                # the next one shows through
			draw_circle(Vector2(q.position.x + 78, q.get_center().y), 63.0, Color(0.96, 0.95, 0.98, 0.6), true, -1.0, true)
		elif not open:
			_label("?", Rect2(q.position.x + 38, q.get_center().y - 40, 80, 80), 64, Color("8C86A8"), 0)
		var at := Rect2(q.position.x + 152, q.get_center().y - 38, q.size.x - 164, 40)
		_label(trip.CITIES[i].name, at, 34, OUT if open else Color("6F688F"), 0, HORIZONTAL_ALIGNMENT_LEFT)
		at.position.y += 42.0
		at.size.y = 30.0
		_label("IN USE" if used else ("TAP TO USE" if open else "%s TO GO" % _commas(trip.left_to(i))), at, 24, OUT if used else Color("6F688F"), 0, HORIZONTAL_ALIGNMENT_LEFT)
	_label("CLOSE", _button(_passport_close(), YELLOW, false), 40, OUT, 0)


func _draw_update_button() -> void:
	var text := "UPDATE AVAILABLE"
	match updater.step:
		updater.Step.WINDOW:
			text = "UPDATING..."
		updater.Step.DOWNLOADING:
			text = "UPDATING %d%%" % int(updater.progress * 100.0) if updater.progress > 0.0 else "UPDATING..."
		updater.Step.READY:
			text = "RESTART TO UPDATE"
		updater.Step.INSTALLING:
			text = "RESTARTING..."
	var on: bool = updater.step in [updater.Step.FOUND, updater.Step.READY]
	var face := _button(_update_button(), YELLOW if on else Color.WHITE, not on)
	if update_fill > 0.001:
		var bar := face.grow(-6.0)      # inside the outline
		bar.size.x = lerpf(36.0, bar.size.x, update_fill)   # never narrower than its round ends
		draw_style_box(_box(Color("6FDC8C"), 18, 0), bar)
	_label(text, face.grow_individual(-16, 0, -16, 0), 30, OUT, 0)


func _draw_update() -> void:
	var r := _update_card()
	_draw_card(r, "FRESH OFF THE BELT!", Color("4B3C9E"))
	_label("WHAT'S NEW", Rect2(r.position.x + 32, r.position.y + 124, r.size.x - 64, 40), 30, LILAC, 0)
	var lines := _update_lines()
	for i in lines.size():
		var y := r.position.y + 176 + i * 44
		if lines[i].first:
			draw_circle(Vector2(r.position.x + 44, y + 22), 6.0, Color("4B3C9E"), true, -1.0, true)
		_label(lines[i].text, Rect2(r.position.x + 64, y, 440, 44), 30, OUT, 0, HORIZONTAL_ALIGNMENT_LEFT)
	_label("UPDATE", _button(_update_row(0), YELLOW, false), 48, OUT, 0)
	_label("LATER", _button(_update_row(1), Color.WHITE, false), 48, OUT, 0)


func _draw_about() -> void:
	var r := _about_card()
	_draw_card(r, "ABOUT", Color("4B3C9E"))
	for i in 4:
		var y := r.position.y + 136 + i * 88
		_label(["MADE WITH GODOT ENGINE", "FONT: LILITA ONE", "PLAY GAMES ADD-ON", "ADS ADD-ON"][i], Rect2(r.position.x + 32, y, r.size.x - 64, 40), 34, OUT, 0)
		_label(["GODOTENGINE.ORG, MIT LICENCE", "JUAN MONTOREANO, SIL OPEN FONT LICENCE", "JACOB IBÁÑEZ SÁNCHEZ, MIT LICENCE", "POING STUDIOS, MIT LICENCE"][i], Rect2(r.position.x + 32, y + 38, r.size.x - 64, 32), 24, LILAC, 0)
	_label("PRIVACY POLICY", _button(_about_row(0), Color.WHITE, false), 40, OUT, 0)
	_label("LICENCES", _button(_about_row(1), Color.WHITE, false), 40, OUT, 0)
	_label("CLOSE", _button(_about_row(2), YELLOW, false), 40, OUT, 0)
	if ads.has_choices():
		_label("AD CHOICES", _button(_about_row(3), Color.WHITE, false), 40, OUT, 0)


func _draw_bests() -> void:
	var r := _best_chip(0)
	r.size.y -= 10.0            # level with the face of the button next to it
	draw_style_box(_box(Color(OUT, 0.55), 24, 0), r)
	_label("YOUR BEST", Rect2(r.position.x + 12, r.position.y + 12, r.size.x - 24, 28), 24, Color.WHITE, 0)
	_label(_commas(best), Rect2(r.position.x + 12, r.position.y + 42, r.size.x - 24, 38), 40, YELLOW, 0)
	r = _button(_best_chip(1), Color.WHITE, false)
	_trophy(Vector2(r.position.x + 48, r.get_center().y + 2))
	_label("WORLD BEST", Rect2(r.position.x + 84, r.position.y + 12, r.size.x - 100, 28), 24, Color("4B3C9E"), 0)
	_label(world.record_line(), Rect2(r.position.x + 84, r.position.y + 42, r.size.x - 100, 38), 40, OUT, 0)


func _draw_pause() -> void:
	if resume_t > 0.0:
		_label(str(ceili(resume_t / RESUME_TIME * 3.0)), Rect2(0, _vh() * 0.5 - 120, W, 240), 220, YELLOW, 36)
		return
	_draw_card(_pause_card(), "PAUSED", Color("4B3C9E"))
	_label("RESUME", _button(_pause_row(0), YELLOW, false), 48, OUT, 0)
	_label("RESTART", _button(_pause_row(1), Color.WHITE, false), 48, OUT, 0)
	_label("QUIT", _button(_pause_row(2), Color.WHITE, false), 48, OUT, 0)
	_draw_switches()


func _draw_card(r: Rect2, title: String, col: Color) -> void:
	draw_style_box(_box(OUT, 36, 0), Rect2(r.position + Vector2(0, 10), r.size))
	draw_style_box(_box(Color.WHITE, 36, 8), r)
	draw_style_box(_head_box(col), Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 96)))
	_label(title, Rect2(r.position.x + 32, r.position.y + 8, r.size.x - 64, 96), 54, Color.WHITE, 0)


func _draw_result() -> void:
	var k := 1.0 - pow(1.0 - clampf(t / 0.25, 0.0, 1.0), 3.0)
	var r := _result_card()
	r.position.y += (1.0 - k) * 80.0
	_draw_card(r, "MISSED FLIGHT!", Color("C9304A"))
	_label("SCORE", Rect2(r.position.x, r.position.y + 128, r.size.x, 32), 28, LILAC, 0)
	_label(_commas(score), Rect2(r.position.x, r.position.y + 160, r.size.x, 112), 112, OUT, 0)
	_label("NEW BEST!" if new_best else "BEST %s" % _commas(best), Rect2(r.position.x, r.position.y + 280, r.size.x, 48), 36, Color("E0314B") if new_best else LILAC, 0)
	if show_rank:
		_label(world.rank_line(), Rect2(r.position.x + 32, r.position.y + 334, r.size.x - 64, 40), 32, Color("4B3C9E"), 0)
	var half := (r.size.x - 64.0 - 16.0) * 0.5
	if TRIP:
		var bar := Rect2(r.position.x + 32, r.end.y - 332 - (REFILL_H if offer else 0.0), r.size.x - 64, 74)
		_draw_trip_bar(bar, "%s / %s" % [_commas(trip.have()), _commas(trip.need())])     # like the title: how far, not how many more
		if right > 0:
			_label("+%d BAG%s THIS RUN" % [right, "" if right == 1 else "S"], Rect2(bar.position.x, bar.position.y - 42, bar.size.x, 34), 30, Color("4B3C9E"), 0)
	for i in 0 if TRIP else 2:
		var q := Rect2(r.position.x + 32 + i * (half + 16), r.end.y - 328 - (REFILL_H if offer else 0.0), half, 64)
		draw_style_box(_box(Color("EFEAFF"), 16, 0), q)
		var n: int = done if i == 0 else rule_count + 1
		_label("%d %s%s" % [n, ["BAG", "RULE"][i], "" if n == 1 else "S"], q, 30, OUT, 0)
	for i in 2:
		var row := _result_row(i)
		row.position.y += (1.0 - k) * 80.0
		_label(["PLAY AGAIN", "QUIT"][i], _button(row, YELLOW if i == 0 else Color.WHITE, false), 48, OUT if t >= RETRY_DELAY else Color(OUT, 0.35), 0)
	if offer:
		_draw_refill((1.0 - k) * 80.0)
	_draw_switches()


func _draw_refill(down: float) -> void:
	var r := _refill_button()
	r.position.y += down
	var on: bool = ads.refill_ready()
	var ink := Color.WHITE if on and t >= RETRY_DELAY else Color(1, 1, 1, 0.6)
	var face := _button(r, Color("2A9D5C") if on else Color("8A86A6"), not on)
	var text := "GET 3 LIVES BACK"
	if not on:
		text = "OPENING..." if ads.busy() else ("LOADING AD..." if ads.refill_loading() else "NO AD RIGHT NOW")
	_label(text, Rect2(face.position.x + 20, face.position.y + 14, 324, 50), 38, ink, 0, HORIZONTAL_ALIGNMENT_LEFT)
	_label("WATCH AN AD, KEEP GOING", Rect2(face.position.x + 20, face.position.y + 62, 324, 36), 25, ink, 0, HORIZONTAL_ALIGNMENT_LEFT)
	# How many are left in this run: 2/2, then 1/2.
	var badge := Rect2(face.end.x - 120.0, face.position.y + 14, 104, face.size.y - 28)
	draw_style_box(_box(Color.WHITE, 16, 0), badge)
	_label("%d/%d" % [ads.REFILLS - refills, ads.REFILLS], Rect2(badge.position.x, badge.position.y + 4, badge.size.x, 48), 44, OUT, 0)
	_label("LEFT", Rect2(badge.position.x, badge.position.y + 52, badge.size.x, 28), 22, Color("4B3C9E"), 0)


func _draw_world() -> void:
	var r := _world_card()
	_draw_card(r, "LEADERBOARD (OFFLINE)" if world.view() == world.View.READY and world.cur().offline else "LEADERBOARD", Color("4B3C9E"))
	for i in 2:
		draw_style_box(_box(Color("4B3C9E") if world.tab == i else Color("EFEAFF"), 20, 0), _world_tab(i))
		_label(["THIS WEEK", "ALL TIME"][i], _world_tab(i), 32, Color.WHITE if world.tab == i else Color("4B3C9E"), 0)
	_label("CLOSE", _button(_world_close(), YELLOW, false), 40, OUT, 0)
	if _sync_shown():
		var wait: bool = world.syncing()
		_label("SYNCING" if wait else "SYNC", _button(_world_sync(), Color.WHITE, wait), 40, Color(OUT, 0.5) if wait else OUT, 0)
	match world.view():
		world.View.LOADING:
			_draw_world_text("LOADING" + ".".repeat(1 + int(clock * 2.0) % 3), "")
		world.View.SIGNED_OUT:
			if world.signing_in():
				_draw_world_text("SIGNING IN" + ".".repeat(1 + int(clock * 2.0) % 3), "")
			else:
				_draw_world_text("COMPETE WITH THE WORLD", world.note if world.note != "" else "SIGN IN WITH GOOGLE PLAY GAMES")
				_label("SIGN IN", _button(_world_action(), YELLOW, false), 44, OUT, 0)
		world.View.FAILED:
			_draw_world_text("COULDN'T LOAD THE SCORES", "CHECK YOUR INTERNET CONNECTION")
			_label("TRY AGAIN", _button(_world_action(), YELLOW, false), 44, OUT, 0)
		world.View.READY:
			if world.cur().rows.is_empty():
				_draw_world_text("NO SCORES YET THIS WEEK" if world.tab == 0 else "NO SCORES YET", "BE THE FIRST!")
			for i in world.cur().rows.size():
				_draw_world_row(world.cur().rows[i], i, world.cur().rows[i].me)
			_draw_world_me(r)


## My own place, under the top ten, or why there isn't one.
func _draw_world_me(r: Rect2) -> void:
	var text := ""
	if world.pending > 0:
		text = "SENDING YOUR SCORE..." if world.busy(["submit"]) else "YOUR SCORE WILL BE SENT LATER"
	elif not world.cur().me.is_empty() and world.cur().me.rank < 1 and world.rank_coming():
		text = "CHECKING YOUR RANK..."
	elif not world.cur().me.is_empty() and world.cur().me.rank < 1:
		text = "YOUR PROFILE IS PRIVATE, SO YOU'RE NOT LISTED" if world.hidden(world.tab) else "GOOGLE HASN'T RANKED YOU YET. SYNC AGAIN SOON"
	elif world.cur().me.is_empty():
		text = "PLAY A RUN TO GET ON THE BOARD"
	elif not world.in_top():
		_draw_world_row(world.cur().me, 10.25, true)
		return
	_label(text, Rect2(r.position.x + 32, r.position.y + 856, r.size.x - 64, 60), 28, LILAC, 0)


func _draw_world_text(big: String, small: String) -> void:
	var r := _world_card()
	_label(big, Rect2(r.position.x + 32, r.position.y + 384, r.size.x - 64, 56), 44, OUT, 0)
	_label(small, Rect2(r.position.x + 32, r.position.y + 448, r.size.x - 64, 40), 28, LILAC, 0)


func _draw_world_row(e: Dictionary, slot: float, mine: bool) -> void:
	var c := _world_card()
	var r := Rect2(c.position.x + 24, c.position.y + 200 + slot * 64.0, c.size.x - 48, 58)
	draw_style_box(_box(Color("FFE98A") if mine else Color("EFEAFF"), 16, 0), r)
	if not e.has("shown"):
		e.shown = _clip(e.name, 30, 300.0)
	_label(_commas(e.rank), Rect2(r.position.x + 12, r.position.y, 76, r.size.y), 30, Color("4B3C9E"), 0)
	_label(e.shown, Rect2(r.position.x + 100, r.position.y, 304, r.size.y), 30, OUT, 0, HORIZONTAL_ALIGNMENT_LEFT)
	_label(_commas(e.score), Rect2(r.end.x - 184, r.position.y, 168, r.size.y), 30, OUT, 0, HORIZONTAL_ALIGNMENT_RIGHT)


## Cuts a long name instead of shrinking it.
func _clip(text: String, font_size: int, wide: float) -> String:
	if UI_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= wide:
		return text
	while text.length() > 1 and UI_FONT.get_string_size(text + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > wide:
		text = text.left(-1)
	return text.strip_edges() + "..."


func _trophy(c: Vector2) -> void:
	for x in [-13.0, 13.0]:
		draw_arc(c + Vector2(x, -7), 8.0, 0, TAU, 16, OUT, 5.0, true)
	draw_line(c + Vector2(0, 4), c + Vector2(0, 15), OUT, 8.0)
	draw_style_box(_box(OUT, 3, 0), Rect2(c.x - 13, c.y + 13, 26, 8))
	_fill_outlined(PackedVector2Array([c + Vector2(-14, -19), c + Vector2(14, -19), c + Vector2(11, 0), c + Vector2(4, 7), c + Vector2(-4, 7), c + Vector2(-11, 0)]), Color("FFC53D"), 5.0)


func _draw_switches() -> void:
	for i in 3:
		var on: bool = [sfx_on, music_on, vib_on][i]
		var r := _button(_switch(i), _switch_col(on), not on)
		var c := r.get_center()
		if i == 0:
			draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -7), c + Vector2(-11, -7), c + Vector2(0, -17), c + Vector2(0, 17), c + Vector2(-11, 7), c + Vector2(-20, 7)]), OUT)
			if on:
				for q in [9.0, 18.0]:
					draw_arc(c + Vector2(1, 0), q, -0.8, 0.8, 10, OUT, 4.5, true)
		elif i == 2:
			# A shaking phone.
			draw_style_box(_box(OUT, 5, 0), Rect2(c.x - 10, c.y - 18, 20, 36))
			draw_rect(Rect2(c.x - 5, c.y - 12, 10, 21), _switch_col(on))
			if on:
				for side in [-1.0, 1.0]:
					draw_line(c + Vector2(side * 17, -8), c + Vector2(side * 17, 8), OUT, 4.5, true)
		else:
			for x in [-10.0, 11.0]:
				draw_circle(c + Vector2(x - 2, 12), 7.0, OUT, true, -1.0, true)
				draw_line(c + Vector2(x + 3, 12), c + Vector2(x + 3, -14), OUT, 4.5, true)
			draw_line(c + Vector2(-9, -14), c + Vector2(16, -14), OUT, 8.0, true)
		if not on:
			draw_line(c + Vector2(-19, 19), c + Vector2(19, -19), Color("E0314B"), 7.0, true)


func _switch_col(on: bool) -> Color:
	return Color.WHITE if on else Color("B9B2D6")


# ---------- bags and signs ----------

func _draw_bag(b: Dictionary, at: Vector2, s: float, rot: float, from := -1) -> void:
	var look := CityArt.bag(city if from < 0 else from)
	var whole := b              # with everything the player may not see yet
	var kind := Special.kind_of(b)
	var size := Vector2(s * Special.width(b), s)
	if kind > 0:
		at.x += b.shift * s
		draw_set_transform(at, rot, size)
		Special.back(self, b, 0.0 if still else clock)
		b = Special.face(b)
	var asleep: bool = S.SLEEP in b.signs
	draw_set_transform(at, rot + (PI if S.FLIP in b.signs else 0.0), size)
	var col: Color = b.get("paint", BAG_COLS[b.col])
	var dark: Color = BAG_DARK[b.col]
	# Handle.
	var handle := PackedVector2Array([Vector2(-56, -110), Vector2(-56, -158), Vector2(-40, -174), Vector2(40, -174), Vector2(56, -158), Vector2(56, -110)])
	draw_polyline(handle, OUT, 30.0, true)
	draw_polyline(handle, look.handle, 13.0, true)
	for x in [-118.0, 76.0]:
		draw_style_box(_box(look.wheel, 10), Rect2(x, 108, 42, 34))
	draw_style_box(_box(col, 42, 9), Rect2(-160, -124, 320, 248))
	if kind > 0:
		Special.stain(self, whole)
	if not b.has("blank") and not b.has("bare"):
		_pattern(b.col, Vector2.ZERO, Vector2(98, 112), 4, 3, b.get("ink", Color(BAG_DARK[b.col], 0.5)))
	for x in [] if b.has("blank") else [-128.0, 96.0]:
		draw_style_box(_box(look.strap if look.strap else dark, 2, 5), Rect2(x, -119, 32, 238))
		if look.has("checks"):      # like a taxi
			for i in 12:
				draw_rect(Rect2(x + (5 if i % 2 else 16), -114 + i * 19.0, 11, 19), OUT)
		draw_style_box(_box(look.buckle, 22 if look.round else 7, 5), Rect2(x - 8, -24, 48, 48) if look.round else Rect2(x - 8, -16, 48, 32))
	draw_style_box(_box(Color(1, 1, 1, 0.35), 9, 0), Rect2(-78, -106, 150, 18))
	# Face.
	if kind > 0:
		Special.wear(self, whole)
	if b.has("blank"):
		pass
	elif asleep:
		for x in [-38.0, 38.0]:
			draw_arc(Vector2(x, -26), 18.0, 0.25, PI - 0.25, 12, OUT, 8.0, true)
		draw_circle(Vector2(0, 34), 13.0, OUT, true, -1.0, true)
		draw_circle(Vector2(0, 34), 7.0, Color("7A1230"), true, -1.0, true)
	else:
		for x in [-38.0, 38.0]:
			_fill_outlined(_ell(Vector2(x, -22), 23, 28), Color.WHITE, 6.0)
			draw_circle(Vector2(x, -16), 11.0, OUT, true, -1.0, true)
		var m := PackedVector2Array()
		for i in 13:
			m.append(Vector2(-30, 30) + Vector2(60.0 * i / 12.0, sin(PI * i / 12.0) * 26.0))
		_fill_outlined(m, Color("7A1230"), 6.0)
	# Every sign has its own place, so any mix of them stays readable.
	for id in b.signs:
		match id:
			S.STAR:
				_star(Vector2(112, 78), 52.0)
			S.HEART:
				_heart(Vector2(-112, 78), 46.0)
			S.MOON:
				_moon(Vector2(-112, -74), 46.0)
			S.BOLT:
				_bolt(Vector2(112, -74), 54.0)
			S.SHADES:
				_shades(Vector2(0, -22), 1.25)
			S.HAT:
				_hat(Vector2(-114, -120), 1.0)
	if kind > 0:
		draw_set_transform(at, rot, size)
		Special.front(self, whole, 0.0 if still else clock)
	draw_set_transform(Vector2.ZERO)
	if asleep:
		# Drawn upright so the sign reads clearly from far away.
		for i in 3:
			var k := fposmod(clock * 0.7 + i / 3.0, 1.0)
			var z := at + Vector2(88 + k * 70, -106 - k * 90) * s
			draw_set_transform(z, 0.0, Vector2.ONE * (40.0 + 34.0 * k) * s / 64.0)
			_label("Z", Rect2(-40, -40, 80, 80), 64, Color(1, 1, 1, sin(k * PI)), 14)
		draw_set_transform(Vector2.ZERO)


## Red bags have stripes and blue bags have spots, so colour is never the only clue.
func _pattern(col: int, c: Vector2, half: Vector2, rows: int, cols: int, ink := Color(BAG_DARK[col], 0.5)) -> void:
	var step := half.y * 2.0 / rows
	for i in rows:
		var y := c.y - half.y + step * (i + 0.5)
		if col == 0:
			draw_rect(Rect2(c.x - half.x, y - step * 0.22, half.x * 2.0, step * 0.44), ink)
		else:
			for j in cols:
				draw_circle(Vector2(c.x - half.x + half.x * 2.0 * (j + (0.25 if i % 2 else 0.75)) / cols, y), step * 0.25, ink, true, -1.0, true)


func _star(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * 0.5))
	_fill_outlined(pts, Color("FFD21F"), maxf(4.0, r * 0.14))


func _heart(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(c + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 16.0)
	_fill_outlined(pts, Color("FF9AD5"), maxf(4.0, r * 0.14))


func _moon(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 19:
		pts.append(c + Vector2.from_angle(lerpf(0.7, TAU - 0.7, i / 18.0)) * r)
	for i in range(1, 12):
		pts.append(c + Vector2(0.55 * r, 0) + Vector2.from_angle(lerpf(TAU - 1.249, 1.249, i / 12.0)) * r * 0.679)
	_fill_outlined(pts, Color("F3EEFF"), maxf(4.0, r * 0.14))


func _bolt(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for q in [[-0.1, -1.0], [-0.62, 0.15], [-0.12, 0.15], [-0.32, 1.0], [0.62, -0.3], [0.12, -0.3], [0.45, -1.0]]:
		pts.append(c + Vector2(q[0], q[1]) * r)
	_fill_outlined(pts, Color("6CF5C2"), maxf(4.0, r * 0.14))


func _shades(c: Vector2, s: float) -> void:
	draw_line(c + Vector2(-58, -14) * s, c + Vector2(58, -14) * s, OUT, 11.0 * s)
	for x in [-31.0, 31.0]:
		draw_style_box(_box(OUT, int(16 * s), 0), Rect2(c + Vector2(x - 27, -22) * s, Vector2(54, 46) * s))
		draw_line(c + Vector2(x - 13, 8) * s, c + Vector2(x + 3, -10) * s, Color(1, 1, 1, 0.75), 7.0 * s, true)


## c = middle of the brim.
func _hat(c: Vector2, s: float) -> void:
	_fill_outlined(PackedVector2Array([c + Vector2(-38, 0) * s, c + Vector2(-8, -92) * s, c + Vector2(36, 0) * s]), Color("A66BFF"), maxf(4.0, 8.0 * s))
	draw_line(c + Vector2(-25, -30) * s, c + Vector2(18, -30) * s, YELLOW, 11.0 * s)
	draw_circle(c + Vector2(-8, -92) * s, 15.0 * s, OUT, true, -1.0, true)
	draw_circle(c + Vector2(-8, -92) * s, 9.0 * s, YELLOW, true, -1.0, true)


func _mini_bag(c: Vector2, col: Color, flip: bool, s: float = 1.0) -> void:
	var f := -s if flip else s
	draw_polyline(PackedVector2Array([c + Vector2(-8 * s, -9 * f), c + Vector2(-8 * s, -19 * f), c + Vector2(8 * s, -19 * f), c + Vector2(8 * s, -9 * f)]), OUT, 5.0 * s)
	draw_style_box(_box(col, int(8 * s), int(5 * s)), Rect2(c.x - 20 * s, c.y - 14 * s + 3 * f, 40 * s, 28 * s))


# ---------- drawing helpers ----------

func _popup(text: String, pos: Vector2, font_size: int, col: Color, life: float) -> void:
	popups.append({"text": text, "pos": pos, "t": 0.0, "size": font_size, "col": col, "life": life})


func _commas(n: int) -> String:
	var s := str(n)
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return s


## Text centred by its capital letters inside a box, shrunk if it would not fit.
func _label(s: String, r: Rect2, font_size: int, col: Color, outline: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var wide := UI_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if wide > r.size.x:
		font_size = maxi(1, int(font_size * r.size.x / wide))
		wide = UI_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x := r.get_center().x - wide * 0.5
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		x = r.position.x
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = r.end.x - wide
	var at := Vector2(x, r.get_center().y + font_size * 0.35)      # capitals are 0.70 em high
	if outline > 0:
		draw_string_outline(UI_FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color(OUT, col.a))
	draw_string(UI_FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


## Every button: coloured face on a darker lip. Returns the face, for its content.
func _button(r: Rect2, col: Color, down: bool) -> Rect2:
	var face := Rect2(r.position + Vector2(0, 10 if down else 0), r.size - Vector2(0, 10))
	draw_style_box(_box(col.darkened(0.3), 24, 6), r if not down else face)
	draw_style_box(_box(col, 24, 6), face)
	return face


## Arrow pointing left or right, centred on c.
func _arrow(c: Vector2, side: int, s: float, col: Color, outlined: bool, thick := 0.4, head := 0.8) -> void:
	for pass_i in ([0, 1] if outlined else [1]):
		var w := s * 0.76 if pass_i == 0 else s * thick
		var k := OUT if pass_i == 0 else col
		var tip := c + Vector2(side * s, 0)
		for seg in [[c - Vector2(side * s, 0), tip], [tip, tip + Vector2(-side, -1.0) * s * head], [tip, tip + Vector2(-side, 1.0) * s * head]]:
			draw_line(seg[0], seg[1], k, w, true)
			draw_circle(seg[0], w * 0.5, k, true, -1.0, true)
			draw_circle(seg[1], w * 0.5, k, true, -1.0, true)


func _box(col: Color, radius: int = 26, border: int = 7) -> StyleBoxFlat:
	var key := "%s/%d/%d" % [col.to_html(), radius, border]
	if not boxes.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_border_width_all(border)
		sb.border_color = OUT
		sb.set_corner_radius_all(radius)
		boxes[key] = sb
	return boxes[key]


func _head_box(col: Color) -> StyleBoxFlat:
	var key := "head" + col.to_html()
	if not boxes.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.corner_radius_top_left = 28
		sb.corner_radius_top_right = 28
		boxes[key] = sb
	return boxes[key]


func _ell(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _fill_outlined(pts: PackedVector2Array, col: Color, w: float = 5.0) -> void:
	draw_colored_polygon(pts, col)
	var closed := pts.duplicate()
	closed.append(pts[0])
	closed.append(pts[1])
	draw_polyline(closed, OUT, w, true)
