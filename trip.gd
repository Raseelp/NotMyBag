extends RefCounted
## The trip around the world: every right answer, in every run, is one bag closer to the next city.
## A "stop" counts cities over all trips: stop 1 = the first city, stop 8 = the first city again.

const HOME := 0
## Bags needed from the city before. Number 0 is where everyone starts.
const CITIES := [
	{"name": "HOME", "bags": 0},
	{"name": "LONDON", "bags": 40},
	{"name": "PARIS", "bags": 100},
	{"name": "ROME", "bags": 200},
	{"name": "CAIRO", "bags": 300},
	{"name": "AGRA", "bags": 400},
	{"name": "TOKYO", "bags": 500},
	{"name": "NEW YORK", "bags": 600},
]
const FILL_TIME := 0.9          # seconds the bar takes to count up

var total := 0                  # right answers ever
var stop := 0                   # the last stop that was celebrated
var place := HOME               # the city the player has chosen to see
var shown := 0.0                # what the bar shows, follows the total

var _rate := 0.0


static func stops() -> int:     # in one trip
	return CITIES.size() - 1


static func city(s: int) -> int:
	return HOME if s <= 0 else (s - 1) % stops() + 1


static func mark(s: int) -> int:        # bags in all to get to this stop
	var sum := 0
	var lap := 0
	for i in CITIES.size():
		lap += CITIES[i].bags
		if i <= s % stops():
			sum += CITIES[i].bags
	return s / stops() * lap + sum


func read(bags: int, last_stop: int, where: int) -> void:
	total = maxi(bags, 0)
	stop = clampi(last_stop, 0, total / 40 + 1)     # no stop is closer than 40 bags
	while stop > 0 and mark(stop) > total:
		stop -= 1               # a damaged file, or distances that changed in an update
	place = where if where >= 0 and where < CITIES.size() and reached(where) else HOME
	shown = mark(stop) if waiting() else total
	_rate = (total - shown) / FILL_TIME


func add(bags: int) -> void:
	total += bags
	_rate = (total - shown) / FILL_TIME


## There is a city to celebrate.
func waiting() -> bool:
	return total >= mark(stop + 1)


func reached(i: int) -> bool:
	return stop >= i


func gold(i: int) -> bool:
	return i != HOME and stop >= stops() + i


## Moves the bar. True = it has just filled up.
func tick(d: float, at_once: bool) -> bool:
	var goal := float(mini(total, mark(stop + 1)))
	shown = goal if at_once else minf(shown + maxf(_rate, 20.0) * d, goal)
	return waiting() and shown >= goal


func arrive() -> void:
	stop += 1
	if stop <= stops():
		place = city(stop)      # on later trips the player keeps what they chose


func next_name() -> String:
	return CITIES[city(stop + 1)].name


func have() -> int:
	return maxi(int(shown) - mark(stop), 0)


func need() -> int:
	return mark(stop + 1) - mark(stop)


func left_to(i: int) -> int:
	return maxi(mark(i) - int(shown), 0)
