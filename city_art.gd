extends RefCounted
## What each city looks like: its colours, its landmarks and the parts of the bags that change.
## Everything is drawn on the game's own node. Landmarks stand on (0, 0) and are up to 256 high.

const OUT := Color("2B1D4A")
const GROUND := 446.0

## Bag parts. Never red or blue, which are the bags' own colours, and never a shape the rules use.
## strap = null keeps the darker shade of the bag.
const BAGS := {
	0: {"handle": Color("FFC53D"), "strap": null, "buckle": Color("FFE14D"), "round": false, "wheel": Color("57527F")},
	1: {"handle": Color("DCE3F0"), "strap": Color("4A4468"), "buckle": Color("DCE3F0"), "round": false, "wheel": Color("2F2A4D")},
	2: {"handle": Color("FFF1D6"), "strap": Color("FFF1D6"), "buckle": Color("F2B632"), "round": true, "wheel": Color("B98A2E")},
	3: {"handle": Color("8A5A34"), "strap": Color("8A5A34"), "buckle": Color("FFC53D"), "round": false, "wheel": Color("5A3A28")},
	4: {"handle": Color("23A894"), "strap": Color("F0D28C"), "buckle": Color("23A894"), "round": true, "wheel": Color("8A6A3A")},
	5: {"handle": Color("FF9F1C"), "strap": Color("FBF8FF"), "buckle": Color("FF9F1C"), "round": true, "wheel": Color("B0702A")},
	6: {"handle": Color("3A2F5C"), "strap": Color("CDBBF7"), "buckle": Color("FFFFFF"), "round": true, "wheel": Color("3A2F5C")},
	7: {"handle": Color("2F2A4D"), "strap": Color("FFD21F"), "buckle": Color("2F2A4D"), "round": false, "wheel": Color("2F2A4D"), "checks": true},
}
## stamp = the colour of the passport stamp.
const PLACES := {
	0: {"sky": Color("58C4FF"), "cloud": Color(1, 1, 1, 0.75), "wall": Color("8FE7E2"), "floor": Color("F6D9A8"), "stamp": Color("8FD8FF")},
	1: {"sky": Color("9DB9DC"), "cloud": Color(1, 1, 1, 0.6), "wall": Color("C98F76"), "floor": Color("D8D3E4"), "stamp": Color("BFD0EA")},
	2: {"sky": Color("FFB8C9"), "cloud": Color(1, 0.97, 0.9, 0.8), "wall": Color("FFE6BF"), "floor": Color("DCC8EE"), "stamp": Color("FFCFDB")},
	3: {"sky": Color("FFC98A"), "cloud": Color(1, 0.97, 0.9, 0.75), "wall": Color("D98A66"), "floor": Color("F0DCC0"), "stamp": Color("FFD9A8")},
	4: {"sky": Color("FFDF8E"), "cloud": Color(1, 1, 1, 0.55), "wall": Color("E6BC74"), "floor": Color("F7E3B5"), "stamp": Color("FFE9AE")},
	5: {"sky": Color("FFC4A3"), "cloud": Color(1, 0.96, 0.9, 0.75), "wall": Color("7CCFD6"), "floor": Color("F3D8C4"), "stamp": Color("FFB98F")},
	6: {"sky": Color("BFE3F5"), "cloud": Color(1, 1, 1, 0.8), "wall": Color("7AA7BD"), "floor": Color("F2DCE4"), "stamp": Color("FFD3E2")},
	7: {"sky": Color("8ED0F2"), "cloud": Color(1, 1, 1, 0.75), "wall": Color("F1F3F7"), "floor": Color("CDD3DE"), "stamp": Color("AEE0F7")},
}
## On the stamp: how big the landmark is, and how far below the middle it stands.
const STAMP_SIZE := [0.62, 0.56, 0.6, 0.62, 0.62, 0.64, 0.56, 0.56]
const STAMP_BASE := [60.0, 62.0, 60.0, 44.0, 44.0, 50.0, 60.0, 64.0]


static func bag(city: int) -> Dictionary:
	return BAGS[city]


static func place(city: int) -> Dictionary:
	return PLACES[city]


static func _at(on: Node2D, x: float, s: float) -> void:
	on.draw_set_transform(Vector2(x, GROUND), 0.0, Vector2(s, s))


## Behind everything, standing on the line between sky and wall.
static func skyline(on: Node2D, city: int, left: float, wide: float) -> void:
	match city:
		1:
			_houses(on, left, wide, Color("8397BE"), Color("B9C8E4"), 58.0, 40.0, 50.0)
			_at(on, 78, 0.92)
			_clock_tower(on)
			_at(on, 158, 0.92)
			_phone_box(on)
			_at(on, 636, 0.9)
			_bus(on)
		2:
			_houses(on, left, wide, Color("E58FAE"), Color("FFD9C2"), 76.0, 46.0, 34.0)
			_at(on, 92, 0.95)
			_iron_tower(on)
			_at(on, 636, 0.92)
			_arch(on)
		3:
			_houses(on, left, wide, Color("EBA679"), Color("FFDDB0"), 88.0, 30.0, 34.0)
			_at(on, 104, 1.05)
			_colosseum(on)
			_at(on, 586, 0.9)
			_temple(on)
			_at(on, 676, 1.0)
			_pine(on)
		4:
			on.draw_circle(Vector2(360, 330), 62.0, Color("FFF3C9"), true, -1.0, true)
			_dunes(on, left, wide, Color("F3C877"))
			_at(on, 206, 0.62)
			_pyramid(on)
			_at(on, 92, 1.0)
			_pyramid(on)
			_at(on, 560, 0.85)
			_palm(on)
			_at(on, 644, 0.95)
			_sphinx(on)
		5:
			_domes(on, left, wide, Color("F29E7C"))
			_at(on, 110, 1.08)
			_taj(on)
			_at(on, 552, 0.8)
			_palm(on)
			_at(on, 644, 1.0)
			_rickshaw(on)
		6:
			_at(on, 360, 1.15)
			_fuji(on)
			on.draw_set_transform(Vector2.ZERO)
			_blossoms(on, left, wide)
			_at(on, 84, 0.92)
			_pagoda(on)
			_at(on, 628, 0.95)
			_torii(on)
		7:
			_skyscrapers(on, left, wide)
			_at(on, 548, 0.95)
			_spire_tower(on)
			_at(on, 84, 0.98)
			_liberty(on)
			_at(on, 640, 0.95)
			_taxi(on)
	on.draw_set_transform(Vector2.ZERO)


## Details on the wall between the sky and the floor.
static func wall(on: Node2D, city: int, left: float, wide: float) -> void:
	match city:
		1:
			_bricks(on, left, wide, 72.0, 0.18)
		2:                      # a striped café awning
			for i in ceili(wide / 60.0) + 1:
				var x := left + i * 60.0
				var col := Color("8C7CC4") if i % 2 else Color.WHITE
				on.draw_rect(Rect2(x, 454, 60, 44), col)
				on.draw_circle(Vector2(x + 30, 498), 30.0, col, true, -1.0, true)
		3:                      # old arches
			for i in ceili(wide / 90.0) + 1:
				var x := left + i * 90.0 + 45.0
				on.draw_rect(Rect2(x - 27, 526, 54, 90), Color("B5654A"))
				on.draw_circle(Vector2(x, 526), 27.0, Color("B5654A"), true, -1.0, true)
			on.draw_rect(Rect2(left, 472, wide, 8), Color("F0B48E"))
		4:                      # big stone blocks under a painted band
			for i in ceili(wide / 110.0) + 1:
				for row in 2:
					var x := left + i * 110.0 + row * 55.0
					on.draw_line(Vector2(x, 506 + row * 55.0), Vector2(x, 561 + row * 55.0), Color(OUT, 0.16), 4.0)
			on.draw_line(Vector2(left, 561), Vector2(left + wide, 561), Color(OUT, 0.16), 4.0)
			on.draw_rect(Rect2(left, 454, wide, 52), Color("FFF1D0"))
			for i in ceili(wide / 40.0) + 1:
				var x := left + i * 40.0
				on.draw_colored_polygon(PackedVector2Array([Vector2(x, 500), Vector2(x + 20, 462), Vector2(x + 40, 500)]), Color("23A894") if i % 2 else Color("E08A3C"))
		5:                      # the long pool in front of the palace
			on.draw_rect(Rect2(left, 454, wide, 20), Color("FBF8FF"))
			on.draw_rect(Rect2(left, 596, wide, 20), Color("FBF8FF"))
			for i in ceili(wide / 96.0) + 1:
				for row in 3:
					var x := left + i * 96.0 + (row % 2) * 48.0
					on.draw_line(Vector2(x, 500 + row * 34.0), Vector2(x + 40, 500 + row * 34.0), Color(1, 1, 1, 0.6), 6.0)
		6:                      # waves, as on old Japanese cloth
			for row in 4:
				for i in ceili(wide / 72.0) + 2:
					var c := Vector2(left + i * 72.0 - (row % 2) * 36.0, 490.0 + row * 42.0)
					for q in [[36.0, Color("9CC1D2")], [29.0, Color("7AA7BD")], [17.0, Color("9CC1D2")], [10.0, Color("7AA7BD")]]:
						on.draw_colored_polygon(_half(c, q[0]), q[1])
		7:                      # tiles of the underground
			_bricks(on, left, wide, 64.0, 0.13)
			on.draw_rect(Rect2(left, 487, wide, 33), Color("3C9A78"))


static func _bricks(on: Node2D, left: float, wide: float, w: float, dark: float) -> void:
	for row in 5:
		var y := 454.0 + row * 33.0
		on.draw_line(Vector2(left, y + 33.0), Vector2(left + wide, y + 33.0), Color(OUT, dark), 4.0)
		for i in ceili(wide / w) + 1:
			var x := left + i * w + (w * 0.5 if row % 2 else 0.0)
			on.draw_line(Vector2(x, y), Vector2(x, y + 33.0), Color(OUT, dark), 4.0)


static func stamp(on: Node2D, city: int, c: Vector2, r: float, open: bool, gold: bool, rot: float = 0.0, grow: float = 1.0) -> void:
	var s := r / 100.0 * grow
	on.draw_set_transform(c, rot, Vector2(s, s))
	var col: Color = Color("D6D1E6") if not open else (Color("FFD21F") if gold else place(city).stamp)
	on.draw_circle(Vector2.ZERO, 100.0, OUT if open else Color("8C86A8"), true, -1.0, true)
	on.draw_circle(Vector2.ZERO, 93.0, col, true, -1.0, true)
	var dashes := PackedVector2Array()      # in one go, 24 arcs were slow
	for i in 24:
		for at in [0.0, 0.28, 0.28, 0.55]:
			dashes.append(Vector2.from_angle(TAU * (i + at) / 24.0) * 82.0)
	on.draw_multiline(dashes, Color(1, 1, 1, 0.9), 5.0, true)
	if open:
		var size: float = STAMP_SIZE[city]
		var base: float = STAMP_BASE[city]
		on.draw_set_transform(c + Vector2(0, base * s).rotated(rot), rot, Vector2(s, s) * size)
		match city:
			0:
				_control_tower(on)
			1:
				_clock_tower(on)
			2:
				_iron_tower(on)
			3:
				_colosseum(on)
			4:
				_pyramid(on)
			5:
				_taj(on)
			6:
				_pagoda(on)
			7:
				_liberty(on)
		var line := sqrt(78.0 * 78.0 - base * base) / size
		on.draw_line(Vector2(-line, 0), Vector2(line, 0), OUT, 8.0)
	on.draw_set_transform(Vector2.ZERO)


## A small plane flying to the right.
static func plane(on: Node2D, c: Vector2, s: float, rot: float) -> void:
	on.draw_set_transform(c, rot, Vector2(s, s))
	_poly(on, [Vector2(-30, -3), Vector2(-42, -25), Vector2(-29, -25), Vector2(-14, -4)], Color("FF7A1A"))
	_poly(on, [Vector2(-36, -5), Vector2(-22, -11), Vector2(18, -12), Vector2(32, -8), Vector2(39, 0), Vector2(32, 7), Vector2(16, 10), Vector2(-20, 8)], Color.WHITE)
	_poly(on, [Vector2(6, 1), Vector2(-12, 24), Vector2(-23, 24), Vector2(-12, 1)], Color("CDBBF7"))
	on.draw_line(Vector2(24, -5), Vector2(30, -4), Color("3A9BFF"), 6.0, true)
	for x in [-8.0, 2.0, 12.0]:
		on.draw_circle(Vector2(x, -5), 2.5, OUT, true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)


# ---------- shapes ----------

static func _poly(on: Node2D, pts: Array, col: Color, w: float = 5.0) -> void:
	on._fill_outlined(PackedVector2Array(pts), col, w)


static func _block(on: Node2D, x: float, y: float, w: float, h: float, col: Color) -> void:
	_poly(on, [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], col)


static func _wheels(on: Node2D, x: float, r: float) -> void:
	for side in [-1.0, 1.0]:
		on.draw_circle(Vector2(x * side, 2.0 - r), r, OUT, true, -1.0, true)
		on.draw_circle(Vector2(x * side, 2.0 - r), r * 0.4, Color("D9D4EA"), true, -1.0, true)


static func _half(c: Vector2, r: float) -> PackedVector2Array:     # upper half of a circle
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(c + Vector2.from_angle(PI + PI * i / 12.0) * r)
	return pts


## The onion shape of a dome, standing on c.
static func _onion(on: Node2D, c: Vector2, r: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for q in [[-0.72, 0.0], [-0.98, -0.35], [-1.0, -0.72], [-0.8, -1.1], [-0.42, -1.42], [-0.12, -1.65], [0.0, -1.9], [0.12, -1.65], [0.42, -1.42], [0.8, -1.1], [1.0, -0.72], [0.98, -0.35], [0.72, 0.0]]:
		pts.append(c + Vector2(q[0], q[1]) * r)
	on._fill_outlined(pts, col, w)


## A pointed arch standing on c.
static func _niche(on: Node2D, c: Vector2, half: float, high: float, col: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-half, 0), c + Vector2(-half, -high * 0.62), c + Vector2(-half * 0.6, -high * 0.86), c + Vector2(0, -high), c + Vector2(half * 0.6, -high * 0.86), c + Vector2(half, -high * 0.62), c + Vector2(half, 0)]), col)


# ---------- far away ----------

## A row of houses along the whole screen. Their heights look random but never change.
static func _houses(on: Node2D, left: float, wide: float, col: Color, light: Color, w: float, low: float, more: float) -> void:
	for i in ceili(wide / w) + 1:
		var h := low + fposmod(sin(i * 12.9) * 43.7, 1.0) * more
		var x := left + i * w
		on.draw_rect(Rect2(x, GROUND - h, w + 1.0, h), col)
		on.draw_colored_polygon(PackedVector2Array([Vector2(x, GROUND - h), Vector2(x + w * 0.5, GROUND - h - 22.0), Vector2(x + w, GROUND - h)]), col)
		for j in 2:
			on.draw_rect(Rect2(x + w * (0.22 + j * 0.36), GROUND - h + 12.0, w * 0.18, 15.0), light)


static func _dunes(on: Node2D, left: float, wide: float, col: Color) -> void:
	var pts := PackedVector2Array([Vector2(left + wide, GROUND), Vector2(left, GROUND)])
	for i in 31:
		var x := left + wide * i / 30.0
		pts.append(Vector2(x, GROUND - 34.0 - sin(x * 0.011) * 18.0))
	on.draw_colored_polygon(pts, col)


static func _domes(on: Node2D, left: float, wide: float, col: Color) -> void:
	for i in ceili(wide / 90.0) + 1:
		var x := left + i * 90.0
		var h := 26.0 + fposmod(sin(i * 7.3) * 31.7, 1.0) * 26.0
		on.draw_rect(Rect2(x, GROUND - h, 91, h), col)
		on.draw_colored_polygon(_half(Vector2(x + 45, GROUND - h + 1.0), 24.0), col)
		on.draw_line(Vector2(x + 45, GROUND - h - 22.0), Vector2(x + 45, GROUND - h - 36.0), col, 5.0)


static func _blossoms(on: Node2D, left: float, wide: float) -> void:
	for i in ceili(wide / 44.0) + 1:
		var r := 22.0 + fposmod(sin(i * 5.1) * 21.3, 1.0) * 14.0
		on.draw_circle(Vector2(left + i * 44.0, GROUND - 12.0), r, Color("FFB3CD") if i % 2 else Color("FFC9DB"), true, -1.0, true)


static func _skyscrapers(on: Node2D, left: float, wide: float) -> void:
	for i in ceili(wide / 62.0) + 1:
		var h := 80.0 + fposmod(sin(i * 9.7) * 57.3, 1.0) * 110.0
		var x := left + i * 62.0
		var col := Color("6F93BF") if i % 2 else Color("86A9D2")
		on.draw_rect(Rect2(x, GROUND - h, 63, h), col)
		if i % 3 == 0:
			on.draw_rect(Rect2(x + 16, GROUND - h - 16, 30, 17), col)
		for row in int((h - 12.0) / 26.0):
			for j in 3:
				if (i + row * 2 + j) % 4:
					on.draw_rect(Rect2(x + 10 + j * 16.0, GROUND - h + 12 + row * 26.0, 9, 13), Color("FFF0A8"))


# ---------- landmarks ----------

static func _control_tower(on: Node2D) -> void:
	_block(on, -20, -130, 40, 130, Color("F3EEFF"))
	_poly(on, [Vector2(-38, -130), Vector2(-58, -186), Vector2(58, -186), Vector2(38, -130)], Color("3A9BFF"))
	for x in [-18.0, 18.0]:
		on.draw_line(Vector2(x * 0.75, -130), Vector2(x, -186), OUT, 5.0)
	_block(on, -64, -202, 128, 16, Color("FFC53D"))
	on.draw_line(Vector2(0, -202), Vector2(0, -236), OUT, 6.0)


static func _clock_tower(on: Node2D) -> void:
	_block(on, -27, -132, 54, 132, Color("E3C08A"))
	for x in [-13.0, 0.0, 13.0]:
		on.draw_line(Vector2(x, -124), Vector2(x, -18), Color(OUT, 0.32), 5.0)
	on.draw_line(Vector2(-25, -70), Vector2(25, -70), Color("B98A4E"), 6.0)
	_block(on, -33, -14, 66, 14, Color("D0A868"))
	_block(on, -35, -190, 70, 58, Color("F0D4A2"))
	on.draw_rect(Rect2(-32, -187, 64, 7), Color("F2B632"))
	on.draw_rect(Rect2(-32, -142, 64, 7), Color("F2B632"))
	on.draw_circle(Vector2(0, -161), 23.0, OUT, true, -1.0, true)
	on.draw_circle(Vector2(0, -161), 18.5, Color.WHITE, true, -1.0, true)
	for i in 4:
		on.draw_circle(Vector2(0, -161) + Vector2.from_angle(i * PI / 2) * 14.0, 2.0, OUT, true, -1.0, true)
	on.draw_line(Vector2(0, -161), Vector2(0, -173), OUT, 4.0, true)
	on.draw_line(Vector2(0, -161), Vector2(8, -157), OUT, 4.0, true)
	for x in [-31.0, 31.0]:     # the small corner points
		_poly(on, [Vector2(x - 5, -190), Vector2(x, -208), Vector2(x + 5, -190)], Color("F2B632"), 4.0)
	_poly(on, [Vector2(-26, -190), Vector2(-15, -214), Vector2(15, -214), Vector2(26, -190)], Color("5C7A8C"))
	_block(on, -13, -224, 26, 10, Color("F2B632"))
	_poly(on, [Vector2(-13, -224), Vector2(0, -256), Vector2(13, -224)], Color("5C7A8C"))


static func _phone_box(on: Node2D) -> void:
	var red := Color("D9363E")
	_block(on, -17, -76, 34, 76, red)
	on.draw_rect(Rect2(-10, -56, 20, 44), Color("CFEFFF"))
	on.draw_line(Vector2(0, -56), Vector2(0, -12), red, 4.0)
	for i in 3:
		on.draw_line(Vector2(-10, -45 + i * 11.0), Vector2(10, -45 + i * 11.0), red, 3.0)
	on.draw_rect(Rect2(-11, -69, 22, 7), Color.WHITE)
	_poly(on, [Vector2(-19, -76), Vector2(-12, -86), Vector2(12, -86), Vector2(19, -76)], red, 4.0)


static func _bus(on: Node2D) -> void:
	_block(on, -80, -98, 160, 86, Color("D9363E"))
	on.draw_rect(Rect2(-77, -58, 154, 9), Color("FFF1D6"))
	for i in 4:
		on.draw_style_box(on._box(Color("CFEFFF"), 5, 4), Rect2(-70 + i * 36.0, -88, 30, 24))
		on.draw_style_box(on._box(Color("CFEFFF"), 5, 4), Rect2(-70 + i * 36.0, -44, 30, 22))
	_wheels(on, 46.0, 15.0)


static func _iron_half(y: float) -> float:      # half the tower's width at this height
	return 64.0 * pow(1.0 - y / 232.0, 2.3) + 3.0


static func _iron_tower(on: Node2D) -> void:
	var pts := PackedVector2Array()
	for i in 13:                # up the left side of the famous curve
		pts.append(Vector2(-_iron_half(18.5 * i), -18.5 * i))
	for i in range(12, -1, -1):
		pts.append(Vector2(_iron_half(18.5 * i), -18.5 * i))
	for i in 9:                 # and the big arch between the legs
		pts.append(Vector2(cos(PI * i / 8.0) * 35.0, -sin(PI * i / 8.0) * 48.0))
	on._fill_outlined(pts, Color("B07A4E"))
	for seg in [[78.0, 104.0], [104.0, 130.0], [152.0, 180.0]]:      # iron crosses
		var a := _iron_half(seg[0]) - 3.0
		var b := _iron_half(seg[1]) - 2.0
		on.draw_line(Vector2(-a, -seg[0]), Vector2(b, -seg[1]), OUT, 3.5, true)
		on.draw_line(Vector2(a, -seg[0]), Vector2(-b, -seg[1]), OUT, 3.5, true)
	for s in [-1.0, 1.0]:
		on.draw_line(Vector2(s * 60, -5), Vector2(s * 35, -32), OUT, 3.5, true)
		on.draw_line(Vector2(s * 39, -5), Vector2(s * 47, -32), OUT, 3.5, true)
	_block(on, -38, -70, 76, 12, Color("D19A63"))
	_block(on, -21, -142, 42, 10, Color("D19A63"))
	_block(on, -9, -224, 18, 9, Color("D19A63"))
	on.draw_line(Vector2(0, -224), Vector2(0, -252), OUT, 5.0)


static func _arch(on: Node2D) -> void:
	var stone := Color("F4DDB4")
	_block(on, -62, -96, 124, 96, stone)
	var gap := PackedVector2Array([Vector2(-22, 0)])
	for i in 13:
		gap.append(Vector2(0, -44) + Vector2.from_angle(PI + PI * i / 12.0) * 22.0)
	gap.append(Vector2(22, 0))
	on._fill_outlined(gap, Color("B98FB5"))
	_block(on, -70, -112, 140, 18, stone)
	for x in [-43.0, 43.0]:
		on.draw_rect(Rect2(x - 8, -74, 16, 40), Color(OUT, 0.25))


## Floats over Paris. It moves, so the game draws it itself.
static func balloon(on: Node2D) -> void:
	for x in [-12.0, 12.0]:
		on.draw_line(Vector2(x, 30), Vector2(x * 0.7, 54), OUT, 3.5, true)
	on.draw_style_box(on._box(Color("C98F4E"), 5, 4), Rect2(-12, 52, 24, 19))
	on.draw_circle(Vector2.ZERO, 41.0, OUT, true, -1.0, true)
	on.draw_circle(Vector2.ZERO, 36.0, Color("FFF6E4"), true, -1.0, true)
	on.draw_colored_polygon(on._ell(Vector2.ZERO, 15, 36), Color("8C7CC4"))
	for s in [-1.0, 1.0]:
		on.draw_arc(Vector2(s * 4.0, 0), 29.0, -0.95 if s > 0.0 else PI - 0.95, 0.95 if s > 0.0 else PI + 0.95, 12, Color("8C7CC4"), 6.0, true)


## The outer wall is whole on the left and broken off on the right, as it is today.
static func _colosseum(on: Node2D) -> void:
	var hole := Color("8A4F42")
	_poly(on, [Vector2(20, -60), Vector2(20, -84), Vector2(40, -104), Vector2(84, -92), Vector2(94, -60)], Color("CF9F6C"))
	var pts := PackedVector2Array([Vector2(-90, 0), Vector2(-96, -116)])
	for i in 7:                 # the rim curves like a bowl
		pts.append(Vector2(lerpf(-90.0, 18.0, i / 6.0), -124.0 - sin(PI * i / 6.0) * 4.0))
	for q in [[26, -112], [34, -114], [42, -96], [52, -98], [60, -80], [96, -78], [92, 0]]:
		pts.append(Vector2(q[0], q[1]))
	on._fill_outlined(pts, Color("F0CE98"))
	for y in [-40.0, -78.0]:
		on.draw_line(Vector2(-93, y), Vector2(93, y), Color(OUT, 0.75), 4.5)
	for row in 2:
		for i in 8:
			var c := Vector2(-77.0 + i * 22.0, -20.0 - row * 38.0)
			on.draw_rect(Rect2(c.x - 6.5, c.y, 13, 15), hole)
			on.draw_circle(c, 6.5, hole, true, -1.0, true)
	for i in 6:
		on.draw_rect(Rect2(-80.0 + i * 20.0, -106, 9, 13), hole)


## Three columns that are still standing.
static func _temple(on: Node2D) -> void:
	var stone := Color("FFF1DC")
	for x in [-30.0, 0.0, 30.0]:
		_block(on, x - 7, -100, 14, 92, stone)
		on.draw_line(Vector2(x, -94), Vector2(x, -14), Color(OUT, 0.25), 3.0)
		_block(on, x - 11, -108, 22, 9, stone)
	_block(on, -44, -10, 88, 10, stone)
	_poly(on, [Vector2(-44, -108), Vector2(-44, -126), Vector2(28, -126), Vector2(36, -118), Vector2(44, -108)], stone)


static func _pine(on: Node2D) -> void:
	on.draw_line(Vector2(0, 0), Vector2(-3, -110), OUT, 15.0)
	on.draw_line(Vector2(0, 0), Vector2(-3, -110), Color("9A6242"), 7.0)
	on._fill_outlined(on._ell(Vector2(-3, -126), 42, 20), Color("5E9E5A"))
	on.draw_colored_polygon(on._ell(Vector2(-10, -132), 24, 8), Color("7DBB70"))


static func _pyramid(on: Node2D) -> void:
	_poly(on, [Vector2(-92, 0), Vector2(0, -138), Vector2(92, 0)], Color("F2C56B"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(24, -2), Vector2(0, -133), Vector2(87, -2)]), Color("D29A46"))
	for y in [28.0, 58.0, 88.0]:        # rows of stone
		var k: float = 1.0 - y / 138.0
		on.draw_line(Vector2(-92.0 * k + 5.0, -y), Vector2(92.0 * k - 5.0, -y), Color(OUT, 0.28), 4.0)


## Seen from the front: striped head cloth, calm face, two long paws.
static func _sphinx(on: Node2D) -> void:
	var stone := Color("E9B765")
	_block(on, -46, -44, 92, 44, Color("D29A46"))
	_poly(on, [Vector2(-44, -48), Vector2(-34, -104), Vector2(-20, -122), Vector2(20, -122), Vector2(34, -104), Vector2(44, -48)], Color("F7D689"))
	for i in 4:
		var y := -60.0 - i * 13.0
		var x := 40.0 - i * 2.6
		on.draw_line(Vector2(-x, y), Vector2(-21, y - 4), Color("23A894"), 5.5)
		on.draw_line(Vector2(x, y), Vector2(21, y - 4), Color("23A894"), 5.5)
	_poly(on, [Vector2(-20, -106), Vector2(20, -106), Vector2(19, -72), Vector2(9, -60), Vector2(-9, -60), Vector2(-19, -72)], stone)
	for x in [-9.0, 9.0]:
		on.draw_line(Vector2(x - 5, -90), Vector2(x + 5, -90), OUT, 5.0, true)
	on.draw_line(Vector2(0, -88), Vector2(0, -79), Color(OUT, 0.5), 4.0)
	on.draw_line(Vector2(-6, -70), Vector2(6, -70), OUT, 4.0, true)
	for x in [-50.0, 18.0]:
		_block(on, x, -24, 32, 24, stone)
		for j in 2:
			on.draw_line(Vector2(x + 11 + j * 10, -12), Vector2(x + 11 + j * 10, -3), OUT, 3.0)


static func _palm(on: Node2D) -> void:
	var top := Vector2(8, -112)
	var trunk := PackedVector2Array([Vector2(0, 0), Vector2(1, -60), top])
	on.draw_polyline(trunk, OUT, 15.0, true)
	on.draw_polyline(trunk, Color("A5703F"), 7.0, true)
	for q in [[-50, -6], [-38, 24], [50, -6], [38, 24], [-26, -32], [28, -32]]:
		var tip := top + Vector2(q[0], q[1])
		var mid := (top + tip) * 0.5
		_poly(on, [top, mid + Vector2(0, -18), tip, mid + Vector2(0, -3)], Color("4FA76A"), 4.0)


static func _taj(on: Node2D) -> void:
	var stone := Color("FBF8FF")
	var shade := Color("B7A6DC")
	for x in [-84.0, 84.0]:     # the slim towers
		_poly(on, [Vector2(x - 6, -12), Vector2(x - 4, -112), Vector2(x + 4, -112), Vector2(x + 6, -12)], stone, 4.0)
		for y in [-46.0, -80.0]:
			on.draw_line(Vector2(x - 8, y), Vector2(x + 8, y), OUT, 4.0)
		_onion(on, Vector2(x, -112), 8.0, stone, 4.0)
	for x in [-38.0, 38.0]:     # the small domes beside the big one
		_block(on, x - 9, -82, 18, 12, stone)
		_onion(on, Vector2(x, -82), 11.0, stone, 4.0)
	_block(on, -20, -84, 40, 14, stone)
	_onion(on, Vector2(0, -84), 28.0, stone, 5.0)
	on.draw_line(Vector2(0, -136), Vector2(0, -154), Color("F2B632"), 5.0)
	_poly(on, [Vector2(-60, -12), Vector2(-60, -62), Vector2(-50, -70), Vector2(50, -70), Vector2(60, -62), Vector2(60, -12)], stone)
	_block(on, -21, -76, 42, 64, stone)
	_niche(on, Vector2(0, -13), 14.0, 52.0, shade)
	_niche(on, Vector2(0, -13), 6.0, 24.0, Color("7C68B8"))
	for x in [-46.0, -31.0, 31.0, 46.0]:
		for y in [-14.0, -41.0]:
			_niche(on, Vector2(x, y), 5.0, 20.0, shade)
	_block(on, -96, -12, 192, 12, Color("EFE3D6"))


## The yellow and green three-wheeler.
static func _rickshaw(on: Node2D) -> void:
	_poly(on, [Vector2(-52, -22), Vector2(-40, -78), Vector2(-28, -90), Vector2(44, -90), Vector2(56, -76), Vector2(58, -22)], Color("FFD21F"))
	_poly(on, [Vector2(-40, -46), Vector2(-31, -78), Vector2(-14, -78), Vector2(-14, -46)], Color("CFEFFF"), 4.0)
	on.draw_rect(Rect2(-6, -78, 42, 34), Color("57527F"))
	_poly(on, [Vector2(-58, -14), Vector2(-52, -44), Vector2(60, -44), Vector2(60, -14)], Color("3FA65C"))
	on.draw_circle(Vector2(-48, -33), 5.0, Color("FFF6C2"), true, -1.0, true)
	_wheels(on, 38.0, 14.0)


static func _fuji(on: Node2D) -> void:
	_poly(on, [Vector2(-230, 0), Vector2(-120, -78), Vector2(-40, -186), Vector2(-22, -180), Vector2(0, -188), Vector2(22, -180), Vector2(40, -186), Vector2(120, -78), Vector2(230, 0)], Color("8CA3D4"))
	_poly(on, [Vector2(-40, -186), Vector2(-22, -180), Vector2(0, -188), Vector2(22, -180), Vector2(40, -186), Vector2(80, -132), Vector2(54, -142), Vector2(36, -118), Vector2(12, -140), Vector2(-10, -116), Vector2(-34, -140), Vector2(-56, -120), Vector2(-80, -132)], Color.WHITE)


static func _pagoda(on: Node2D) -> void:
	_block(on, -50, -10, 100, 10, Color("D8D3E4"))
	for i in 5:
		var y := -10.0 - i * 41.0
		var w := 31.0 - i * 3.5
		_block(on, -w, y - 26, w * 2.0, 26, Color("E2503F"))
		on.draw_rect(Rect2(-w * 0.4, y - 22, w * 0.8, 18), Color("FFE9C9"))
		var e := w + 25.0       # the roof turns up at its ends
		_poly(on, [Vector2(-e - 4, y - 31), Vector2(-e + 3, y - 24), Vector2(e - 3, y - 24), Vector2(e + 4, y - 31), Vector2(w + 2, y - 41), Vector2(-w - 2, y - 41)], Color("4C5C78"), 4.5)
	on.draw_line(Vector2(0, -215), Vector2(0, -250), OUT, 6.0)
	for y in [-224.0, -233.0]:
		on.draw_line(Vector2(-7, y), Vector2(7, y), Color("F2B632"), 4.5)


static func _torii(on: Node2D) -> void:
	var red := Color("E2503F")
	for x in [-42.0, 42.0]:
		_block(on, x - 7, -104, 14, 104, red)
		on.draw_rect(Rect2(x - 10, -12, 20, 12), OUT)
	_block(on, -58, -88, 116, 12, red)
	_block(on, -8, -108, 16, 20, red)
	_poly(on, [Vector2(-76, -130), Vector2(-40, -122), Vector2(40, -122), Vector2(76, -130), Vector2(70, -108), Vector2(-70, -108)], red)
	on.draw_polyline(PackedVector2Array([Vector2(-76, -131), Vector2(-40, -123), Vector2(40, -123), Vector2(76, -131)]), OUT, 9.0, true)


## The stepped tower with the long needle.
static func _spire_tower(on: Node2D) -> void:
	var stone := Color("D9CFE6")
	on.draw_line(Vector2(0, -206), Vector2(0, -246), OUT, 6.0)
	_block(on, -7, -212, 14, 18, stone)
	_block(on, -15, -194, 30, 20, stone)
	_block(on, -25, -174, 50, 110, stone)
	_block(on, -36, -84, 72, 84, stone)
	for x in [-16.0, -5.5, 5.0, 15.5]:
		on.draw_line(Vector2(x, -166), Vector2(x, -8), Color("8C7CC4"), 4.0)


static func _liberty(on: Node2D) -> void:
	var skin := Color("86D1BC")
	_block(on, -44, -14, 88, 14, Color("D9C6A5"))
	_poly(on, [Vector2(-30, -14), Vector2(-24, -66), Vector2(24, -66), Vector2(30, -14)], Color("EBDCBF"))
	on.draw_rect(Rect2(-8, -52, 16, 26), Color("B79C78"))
	_poly(on, [Vector2(10, -152), Vector2(18, -158), Vector2(34, -196), Vector2(25, -200), Vector2(4, -166)], skin)        # the raised arm
	_poly(on, [Vector2(-25, -66), Vector2(-21, -120), Vector2(-15, -156), Vector2(13, -156), Vector2(19, -120), Vector2(25, -66)], skin)
	for q in [[-12, -70, -7, -146], [2, -70, 0, -130], [14, -70, 6, -146]]:
		on.draw_line(Vector2(q[0], q[1]), Vector2(q[2], q[3]), Color("4E9E8B"), 4.0, true)
	_poly(on, [Vector2(-29, -134), Vector2(-15, -140), Vector2(-9, -112), Vector2(-23, -106)], Color("B5E8DA"), 4.0)        # the tablet
	for i in 7:                 # the crown
		var a := PI + PI * (i + 0.5) / 7.0
		on.draw_line(Vector2(-1, -174) + Vector2.from_angle(a) * 12.0, Vector2(-1, -174) + Vector2.from_angle(a) * 27.0, OUT, 5.0, true)
	on.draw_circle(Vector2(-1, -169), 14.5, OUT, true, -1.0, true)
	on.draw_circle(Vector2(-1, -169), 10.5, skin, true, -1.0, true)
	on.draw_line(Vector2(-13, -177), Vector2(11, -177), OUT, 6.0)
	_block(on, 22, -206, 15, 9, Color("F2B632"))
	_poly(on, [Vector2(21, -206), Vector2(23, -220), Vector2(30, -234), Vector2(37, -220), Vector2(38, -206)], Color("FFB02E"), 4.5)


static func _taxi(on: Node2D) -> void:
	var glass := Color("CFEFFF")
	_poly(on, [Vector2(-42, -46), Vector2(-28, -72), Vector2(26, -72), Vector2(44, -46)], Color("FFD21F"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-33, -48), Vector2(-23, -66), Vector2(-4, -66), Vector2(-4, -48)]), glass)
	on.draw_colored_polygon(PackedVector2Array([Vector2(4, -48), Vector2(4, -66), Vector2(22, -66), Vector2(34, -48)]), glass)
	_poly(on, [Vector2(-76, -14), Vector2(-76, -38), Vector2(-66, -48), Vector2(64, -48), Vector2(76, -40), Vector2(76, -14)], Color("FFD21F"))
	for i in 14:                # the checked stripe
		on.draw_rect(Rect2(-70 + i * 10.0, -35 if i % 2 else -29, 10, 6), OUT)
	_block(on, -15, -84, 30, 12, Color.WHITE)
	_wheels(on, 44.0, 15.0)
