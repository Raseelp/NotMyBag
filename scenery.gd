extends Node2D
## What lies behind the belt, in two layers behind the game's own drawing. The sky moves and is drawn
## every frame; the city stands still and is drawn only when the city or the screen changes.

const CityArt := preload("res://city_art.gd")
const OUT := Color("2B1D4A")

var game: Node2D
var moving := false             # true = the sky with its clouds, false = the city
var city := 0
var area := Rect2()             # the whole screen, seen from the game's corner
var clock := 0.0


func show_city(which: int, screen: Rect2, time: float) -> void:
	clock = time
	if moving or which != city or screen != area:
		city = which
		area = screen
		queue_redraw()


func _draw() -> void:
	var left := area.position.x
	var wide := area.size.x
	var look := CityArt.place(city)
	if moving:
		draw_rect(Rect2(left, area.position.y, wide, 450.0 - area.position.y), look.sky)
		for c in [[90.0, 190.0, 1.1, 9.0], [420.0, 330.0, 1.5, 6.0], [650.0, 250.0, 0.9, 12.0]]:
			var x := left + fposmod(c[0] + clock * c[3] - left, wide + 200.0) - 100.0
			for q in [[0, 0, 30], [34, 8, 23], [-34, 8, 22]]:
				draw_circle(Vector2(x + q[0] * c[2], c[1] + q[1] * c[2]), q[2] * c[2], look.cloud, true, -1.0, true)
		return
	CityArt.skyline(self, city, left, wide)
	draw_rect(Rect2(left, 446, wide, 174), look.wall)
	CityArt.wall(self, city, left, wide)
	draw_rect(Rect2(left, 446, wide, 8), OUT)
	draw_rect(Rect2(left, 620, wide, area.end.y - 620.0), look.floor)
	draw_rect(Rect2(left, 616, wide, 8), OUT)


# The helpers that city_art.gd needs on the node it draws on.

func _box(col: Color, radius: int, border: int) -> StyleBoxFlat:
	return game._box(col, radius, border)


func _ell(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return game._ell(c, rx, ry)


func _fill_outlined(pts: PackedVector2Array, col: Color, w: float = 5.0) -> void:
	draw_colored_polygon(pts, col)
	var closed := pts.duplicate()
	closed.append(pts[0])
	closed.append(pts[1])
	draw_polyline(closed, OUT, w, true)
