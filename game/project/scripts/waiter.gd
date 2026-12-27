class_name Waiter
extends RefCounted
## Somebody who brings what was ordered from the kitchen of a restaurant to its tables, the same on both sides: where they are
## follows from the shared clock and the list of orders, like everything about these people. Guests who live there are served at
## the times that tools/folk/houses.py planned; what players ordered goes first. Who may order what: server/part_dine.gd.

const SPEED := 1.9 ## blocks in a second
const COOK := 5.0 ## seconds in the kitchen
const PUT := 1.6 ## seconds at the table

var house := ""
var orders := [] ## [table, when they leave the kitchen, what is on the tray, whose order]
var tray := "" ## what they carry right now
var puts := false ## at a table right now
var _ways: Array[PackedVector3Array] = [] ## from their place to each table
var _long: Array[float] = []
var _spots: Array[Vector3] = [] ## the tables themselves
var _rounds: Array
var _shift := 0.0
var _day := 1200.0
var _asked := -INF ## _next() is not asked for every frame
var _job := []

func _init(card: Dictionary, off: Vector3, shift: float, day: float) -> void:
	house = card.id
	_shift = shift
	_day = day
	_rounds = card.get("rounds", [])
	for t in card.tables:
		var p := PackedVector3Array()
		var far := 0.0
		for i in range(0, t.way.size(), 3):
			p.append(Vector3(t.way[i], t.way[i + 1], t.way[i + 2]) + off)
			if p.size() > 1: far += p[-1].distance_to(p[-2])
		_ways.append(p)
		_long.append(far)
		_spots.append(Vector3(t.at[0] + 0.5, t.at[1], t.at[2] + 0.5) + off)

func there(table: int) -> float: return _long[table] / SPEED ## seconds to this table
func takes(table: int) -> float: return there(table) * 2.0 + PUT ## until they are back

## What they are at: [table, since when, what is on the tray, whose order], or [].
func _now(clock: float) -> Array:
	for o in orders: if clock >= o[1] and clock < o[1] + takes(o[0]): return o
	var day := fposmod(clock + _shift, _day)
	for i in _rounds.size():
		var r: Array = _rounds[i]
		var since := fposmod(day - r[0], _day)
		if since >= takes(r[1]): continue
		var from := clock - since
		if orders.any(func(o): return o[1] < from + takes(r[1]) and o[1] + takes(o[0]) > from): return [] # no time for them
		return [int(r[1]), from, Dine.guest_dish(house, i), ""]
	return []

## When they can leave the kitchen with something new.
func ready_at(clock: float) -> float:
	var at := clock + COOK
	for o in orders: at = maxf(at, o[1] + takes(o[0]) + 1.0)
	var j := _now(clock)
	if j.size(): at = maxf(at, j[1] + takes(j[0]) + 1.0)
	return at

## What guests who live here have on their tables: [[table, dish], ...].
func standing(clock: float) -> Array:
	var out := []
	var day := fposmod(clock + _shift, _day)
	for i in _rounds.size():
		var r: Array = _rounds[i]
		var since := fposmod(day - r[0], _day)
		if since > there(r[1]) + PUT * 0.5 and since < fposmod(r[2] - r[0], _day): out.append([int(r[1]), Dine.guest_dish(house, i)])
	return out

func add(table: int, from: float, dish: String, who: String) -> void:
	orders = orders.filter(func(o): return o[1] + takes(o[0]) > from - 120.0)
	orders.append([table, from, dish, who])
	_asked = -INF

func drop(who: String) -> void: ## this order was called off
	orders = orders.filter(func(o): return o[3] != who)
	_asked = -INF

## Puts them where they are at this moment. False: at their place, as planned.
func walk(a: AlienRound, clock: float) -> bool:
	if absf(clock - _asked) > 0.1 or _job.size():
		_asked = clock
		_job = _now(clock)
	tray = ""
	puts = false
	if _job.is_empty(): return false
	var t: float = clock - _job[1]
	var go := there(_job[0])
	var p := _ways[_job[0]]
	a.gone = false
	a.walks = t < go or t > go + PUT
	puts = not a.walks
	a.speed = SPEED if a.walks else 0.0
	a.since = t
	a.left = takes(_job[0]) - t
	if t < go + PUT * 0.5: tray = _job[2]
	var s := clampf(t if t < go + PUT else 2.0 * go + PUT - t, 0.0, go) * SPEED
	var n := 1
	while n < p.size() - 1 and s > p[n - 1].distance_to(p[n]):
		s -= p[n - 1].distance_to(p[n])
		n += 1
	var way := p[n] - p[n - 1]
	a.pos = p[n - 1] + way * clampf(s / maxf(0.001, way.length()), 0.0, 1.0)
	if not a.walks: way = _spots[_job[0]] - p[-1]
	elif t > go + PUT: way = -way
	if Vector2(way.x, way.z).length_squared() > 0.0001: a.yaw = atan2(-way.x, -way.z)
	return true
