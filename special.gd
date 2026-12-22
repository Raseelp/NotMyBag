extends RefCounted
## One special bag in each city. It takes the place of a normal bag now and then, scores the same,
## and counts as more than one bag for the trip. Home has none.
## A special bag is a normal bag with "kind" (the city's number) and a few more keys:
## open = the player can see what it really is, since = seconds since then, mask = what it pretends
## to be first (Paris), push = the first of two swipes (Tokyo), shift = how far it moved sideways.

const FOG := 1
const CHANGE := 2
const SCOOTER := 3
const MUMMY := 4
const FESTIVAL := 5
const SUMO := 6
const TAXI := 7

## false takes that bag out of the game, nothing else changes.
const ON := {FOG: true, CHANGE: true, SCOOTER: true, MUMMY: true, FESTIVAL: true, SUMO: true, TAXI: true}
const NAMES := ["", "FOG BAG", "QUICK-CHANGE BAG", "SCOOTER RUSH", "MUMMY BAG", "FESTIVAL BAG", "SUMO BAG", "TAXI BAG"]
const HOW := ["", "WAIT FOR IT TO CLEAR", "WAIT, IT CHANGES ONCE", "5 FAST BAGS, NO SIGNS", "TAP TO UNWRAP, THEN SWIPE", "STRIPES = RED, SPOTS = BLUE", "HEAVY! SWIPE TWICE", "SWIPE IT UP"]

const UP := 2                   # the taxi's way out, next to -1 left and 1 right
const FIRST := [9, 13]          # bags before the first one in a run
const EVERY := [10, 14]         # bags between two of them
const RUSH := 5                 # bags in a scooter rush
const RUSH_EVERY := [17, 21]
const RUSH_TIME := 0.75         # how long a scooter takes, 1 = a normal bag
const WORTH := 3                # bags for the trip
const WORTH_SCOOTER := 2
## The part of the ride the extra step needs. The ride gets that much longer, and the points only
## start to drop after it, so what is left is worth the same as a normal bag.
const HOLD := [0.0, 0.33, 0.33, 0.0, 0.25, 0.2, 0.2, 0.0]

const CLEAR := 0.2              # seconds the fog takes to go away

const OUT := Color("2B1D4A")
const CREAM := Color("F6EBD0")

var wait := 0
var rush := 0                   # scooters still to come
var met := false                # already explained in this run
var known := 0                  # one bit for each kind the player has got right


func reset(dice: RandomNumberGenerator) -> void:
	wait = dice.randi_range(FIRST[0], FIRST[1])
	rush = 0
	met = false


func knows(kind: int) -> bool:
	return known & (1 << kind) != 0


static func kind_of(b: Dictionary) -> int:
	return b.get("kind", 0)


## Called for every new bag: gives it back, or turns it into a special one.
func dress(game: Node2D, b: Dictionary, easy: bool) -> Dictionary:
	wait -= 1
	var kind: int = game.city
	if easy or game.calm > 0 or not ON.get(kind, false):
		return b            # calm: just after an ad gave the lives back
	if rush > 0:
		rush -= 1
		return make(SCOOTER, game.rng.randi_range(0, 1), b.prev, [])
	# The last bag before a new rule stays normal: that rule may be about the colour before.
	var room: int = game.next_rule - 2 - (game.done + 1)
	if wait > 0 or room < (RUSH - 1 if kind == SCOOTER else 0):
		return b
	var new := {}
	match kind:
		SCOOTER:
			for col in 2:
				if game._decide({"col": col, "prev": b.prev, "signs": []}).rule != -1 or _has(game, game.S.SAME):
					return b        # a card has something to say about plain bags
			rush = RUSH - 1
			new = make(kind, b.col, b.prev, [])
		TAXI:
			if _has(game, game.S.SAME):
				return b            # a yellow bag has no colour to compare the next one with
			new = make(kind, b.col, b.prev, [])
		_:
			var side: int = game._decide(b).side
			if side == 0:
				return b            # an extra step makes no sense on a bag nobody may touch
			# A hat or a scarf must never leave a doubt about "plain bag" or "2 or more signs".
			if (_has(game, game.S.PLAIN) and b.signs.is_empty()) or (_has(game, game.S.MANY) and b.signs.size() == 1):
				return b
			if kind == CHANGE and _has(game, game.S.SAME):
				return b            # it had two colours: which one was the last?
			if kind == CHANGE and _has(game, game.S.HAT):
				return b            # its beret could pass for a party hat
			if kind in [FOG, CHANGE] and game.S.FLIP in b.signs and _has(game, game.S.FLIP):
				return b            # umbrella and beret stay on top and make it look the right way up
			new = make(kind, b.col, b.prev, b.signs)
			if kind == CHANGE:
				for i in 12:
					var m: Dictionary = game._make_bag(game.rng, game.rules, b.prev)
					# Any other look, so the first one says nothing about the second.
					if m.col != b.col or m.signs != b.signs:
						new.mask = m
						break
				if not new.has("mask"):
					return b
	var gap: Array = RUSH_EVERY if kind == SCOOTER else EVERY
	wait = game.rng.randi_range(gap[0], gap[1])
	return new


static func _has(game: Node2D, sign_id: int) -> bool:
	return game.rules.any(func(r): return r.sign == sign_id)


static func make(kind: int, col: int, prev: int, signs: Array) -> Dictionary:
	return {"col": col, "prev": prev, "signs": signs, "kind": kind, "open": kind in [SCOOTER, SUMO, TAXI], "since": 0.0, "push": 0, "shift": 0.0}


## How much longer than a normal bag it rides.
static func time(b: Dictionary) -> float:
	var kind := kind_of(b)
	return RUSH_TIME if kind == SCOOTER else 1.0 / (1.0 - HOLD[kind])


## Where a normal bag would be now, for the points.
static func part(b: Dictionary, p: float) -> float:
	var hold: float = HOLD[kind_of(b)]
	return clampf((p - hold) / (1.0 - hold), 0.0, 1.0)


static func worth(b: Dictionary) -> int:
	var kind := kind_of(b)
	return 1 if kind == 0 else (WORTH_SCOOTER if kind == SCOOTER else WORTH)


static func ride(b: Dictionary, p: float, d: float) -> void:
	var kind := kind_of(b)
	if kind == 0:
		return
	if not b.open:
		b.open = kind in [FOG, CHANGE] and p >= HOLD[kind]
	else:
		b.since += d
	b.shift = lerpf(b.shift, b.push * 62.0, 1.0 - exp(-16.0 * d))


## True when the swipe is used up by the bag itself.
static func holds(b: Dictionary, side: int) -> bool:
	match kind_of(b):
		FOG, CHANGE, MUMMY:         # nothing to answer yet, so no lucky guesses
			if not b.open:
				b.shift = side * 34.0
				return true
		SUMO:
			if b.push != side:
				b.push = side
				return true
	return false


static func unwrap(b: Dictionary) -> bool:
	if kind_of(b) != MUMMY or b.open:
		return false
	b.open = true
	return true


static func reveal(b: Dictionary) -> void:
	if kind_of(b) > 0:
		b.open = true
		b.since = 9.0


## What went wrong, when it wasn't about the rules. Empty = explain the rule.
static func slip(b: Dictionary, side: int) -> String:
	match kind_of(b):
		MUMMY:
			return "TAP TO UNWRAP, THEN SWIPE" if not b.open else ""
		SUMO:
			return "SUMO BAGS NEED 2 SWIPES" if side == 0 and b.push != 0 else ""
		TAXI:
			return "TAXI BAGS GO UP"
	return ""


# ---------- looks ----------

## The bag as the player may see it now. blank = only the shape, bare = no stripes or spots.
static func face(b: Dictionary) -> Dictionary:
	match kind_of(b):
		FOG:
			if not b.open:
				return {"col": b.col, "signs": [], "paint": Color("A9B4CC"), "blank": true}
		CHANGE:
			if not b.open:
				return b.get("mask", b)
		MUMMY:
			if not b.open:
				return {"col": b.col, "signs": [], "paint": CREAM, "blank": true}
		FESTIVAL:
			if not b.open:
				return {"col": b.col, "signs": b.signs, "paint": Color("FFF6E2"), "ink": Color(OUT, 0.85)}
		TAXI:
			return {"col": b.col, "signs": [], "paint": Color("FFD21F"), "bare": true}
	return b


static func width(b: Dictionary) -> float:
	return 1.16 if kind_of(b) == SUMO else 1.0


## Behind the bag.
static func back(on: Node2D, b: Dictionary, clock: float) -> void:
	match kind_of(b):
		SCOOTER:
			on.draw_line(Vector2(0, 120), Vector2(0, 158), OUT, 46.0)
			on._fill_outlined(on._ell(Vector2(0, 160), 24, 40), Color("57527F"), 8.0)
			for x in [-1.0, 1.0]:
				on.draw_line(Vector2(150 * x, -20), Vector2(206 * x, -44), OUT, 30.0, true)
				on.draw_line(Vector2(150 * x, -20), Vector2(202 * x, -42), Color("57527F"), 14.0, true)
				on.draw_line(Vector2(184 * x, -40), Vector2(194 * x, -92), OUT, 9.0, true)
				on._fill_outlined(on._ell(Vector2(196 * x, -108), 24, 20), Color("D9F4FF"), 7.0)
		FESTIVAL:
			if not b.open:
				for i in 5:
					var a := clock * 0.6 + i * TAU / 5.0
					_puff(on, Vector2(cos(a) * 168.0, sin(a) * 128.0), 30.0 + 6.0 * sin(clock * 2.0 + i), POWDER[i % POWDER.size()])
		SUMO:
			# Upside down there is no handle on top, so the bun sits on the bag.
			on._fill_outlined(on._ell(Vector2(0, -136 if on.S.FLIP in b.signs else -196), 36, 24), Color("3A2F5C"), 8.0)


const POWDER := [Color("FF7AC0"), Color("FFC928"), Color("5AD98C"), Color("A874FF")]

## On the bag itself, under its stripes or spots.
static func stain(on: Node2D, b: Dictionary) -> void:
	if kind_of(b) == FESTIVAL and not b.open:
		for q in [[-92, -62, 50, 0], [86, -56, 54, 1], [-82, 62, 52, 2], [92, 62, 46, 3], [0, -84, 32, 2], [4, 88, 28, 0]]:
			on.draw_circle(Vector2(q[0], q[1]), q[2], POWDER[q[3]], true, -1.0, true)


## On the bag, under its signs.
static func wear(on: Node2D, b: Dictionary) -> void:
	match kind_of(b):
		SUMO:
			on.draw_rect(Rect2(-158, 66, 316, 42), OUT)
			on.draw_rect(Rect2(-154, 72, 308, 30), Color("CDBBF7"))
			on._fill_outlined(PackedVector2Array([Vector2(-30, 66), Vector2(30, 66), Vector2(22, 118), Vector2(-22, 118)]), Color("CDBBF7"), 6.0)
			for x in [-1.0, 1.0]:
				on.draw_line(Vector2(14 * x, -52), Vector2(68 * x, -70), OUT, 12.0, true)
		TAXI:
			for i in 8:
				for j in 2:
					on.draw_rect(Rect2(-84 + i * 21.0, 72 + j * 15.0, 21, 15), OUT if (i + j) % 2 else Color.WHITE)


## In front of the bag.
static func front(on: Node2D, b: Dictionary, clock: float) -> void:
	var since: float = b.since if b.open else 0.0
	match kind_of(b):
		FOG:
			var top := PackedVector2Array()
			for i in 17:
				top.append(Vector2(0, -182) + Vector2(-cos(PI * i / 16.0) * 104.0, -sin(PI * i / 16.0) * 66.0))
			for i in 4:             # the scalloped edge
				for j in [0.25, 0.5, 0.75]:
					top.append(Vector2(104.0 - 52.0 * (i + j), -182 - sin(PI * j) * 14.0))
				if i < 3:
					top.append(Vector2(104.0 - 52.0 * (i + 1), -182))
			on.draw_line(Vector2(0, -190), Vector2(0, -124), OUT, 11.0)
			on._fill_outlined(top, Color("7C6BC8"), 7.0)
			on.draw_line(Vector2(0, -246), Vector2(0, -262), OUT, 9.0)
			var a := 1.0 - since / CLEAR    # the puffs drift apart and shrink
			if a > 0.0:
				var far := 1.0 + (1.0 - a) * 0.7
				for pass_ in 2:
					for i in 9:
						var q: Array = FOG_AT[i]
						var c := Vector2(q[0], q[1]) * far + Vector2(sin(clock * 1.3 + i * 2.0) * 9.0, cos(clock * 1.1 + i) * 5.0)
						_puff(on, c, q[2] * a + (7.0 if pass_ == 0 else 0.0), OUT if pass_ == 0 else (Color("E9EEF8") if i % 2 else Color("D3DCEC")))
		CHANGE:
			on._fill_outlined(on._ell(Vector2(60, -136), 82, 30), Color("3A2F5C"), 7.0)
			on.draw_line(Vector2(66, -164), Vector2(74, -182), OUT, 11.0, true)
			on._fill_outlined(PackedVector2Array([Vector2(-52, 92), Vector2(52, 92), Vector2(44, 120), Vector2(-44, 120)]), Color("FFF1D6"), 6.0)
			on._fill_outlined(PackedVector2Array([Vector2(8, 112), Vector2(38, 108), Vector2(48, 160), Vector2(14, 164)]), Color("FFF1D6"), 6.0)
			if b.open and since < CLEAR:
				var a := 1.0 - since / CLEAR
				for pass_ in 2:
					for q in FOG_AT:
						_puff(on, Vector2(q[0], q[1]) * (1.6 - 0.6 * a), q[2] * a + (7.0 if pass_ == 0 else 0.0), OUT if pass_ == 0 else Color.WHITE)
		SCOOTER:
			on._fill_outlined(PackedVector2Array([Vector2(-58, 74), Vector2(58, 74), Vector2(46, 140), Vector2(22, 162), Vector2(-22, 162), Vector2(-46, 140)]), Color("8CE5C6"), 8.0)
			on.draw_circle(Vector2(0, 106), 25, OUT, true, -1.0, true)
			on.draw_circle(Vector2(0, 106), 18, Color("FFF6C2"), true, -1.0, true)
		MUMMY:
			if not b.open or on.S.FLIP not in b.signs:
				on._fill_outlined(PackedVector2Array([Vector2(-34, -188), Vector2(6, -188), Vector2(16, -158), Vector2(-24, -158)]), CREAM, 6.0)
			_fabric(on, since / 0.25, clock)
		TAXI:
			on.draw_style_box(on._box(Color("FFF6C2"), 14, 7), Rect2(-84, -224, 168, 56))
			on._label("TAXI", Rect2(-50, -220, 100, 48), 38, OUT, 0)
			for x in [-64.0, 64.0]:
				on.draw_colored_polygon(PackedVector2Array([Vector2(x - 11, -188), Vector2(x, -208), Vector2(x + 11, -188)]), OUT)


const FOG_AT := [[-112, -72, 62], [-10, -92, 66], [104, -70, 64], [-128, 8, 66], [124, 12, 64], [-96, 82, 60], [6, 92, 62], [104, 84, 58], [0, 4, 84]]

static func _puff(on: Node2D, c: Vector2, r: float, col: Color) -> void:
	if r > 1.0:
		on.draw_circle(c, r, col, true, -1.0, true)


## The mummy's bandages. off runs from 0 to 1 while they fly off.
static func _fabric(on: Node2D, off: float, clock: float) -> void:
	if off >= 1.0:
		return
	var a := 1.0 - maxf(off, 0.0)
	for i in 6:
		var x := (300.0 if i % 2 else -300.0) * maxf(off, 0.0)
		var y := -118.0 + i * 39.0
		var edge := 128.0 if i in [0, 5] else 152.0
		var tilt := 10.0 if i % 2 else -10.0
		if i == 2:
			continue            # the gap it looks through
		var pts := PackedVector2Array([Vector2(x - edge, y + tilt), Vector2(x + edge, y - tilt), Vector2(x + edge, y + 42 - tilt), Vector2(x - edge, y + 42 + tilt)])
		on.draw_colored_polygon(pts, Color(CREAM if i % 2 else Color("E6D5AE"), a))
		pts.append(pts[0])
		on.draw_polyline(pts, Color(OUT, a), 5.0, true)
	on.draw_rect(Rect2(-140, -44, 280, 34), Color(OUT, a))
	for x in [-38.0, 38.0]:
		on.draw_circle(Vector2(x, -27), 19.0, Color(1, 1, 1, a), true, -1.0, true)
		on.draw_circle(Vector2(x + sin(clock * 1.7) * 6.0, -26), 8.0, Color(OUT, a), true, -1.0, true)
