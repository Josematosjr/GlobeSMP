class_name AlienRound
extends RefCounted
## Where one person of the station or of a town is and what they do at any moment. The rounds are planned: on the station by
## tools/station/aliens.py, 15 minutes long, in towns by tools/folk/plan.py, as long as a day there. go(time) works out
## this person's place from the shared clock alone, so everybody sees the same without a word from the server.

const GATE := 1.6 ## seconds between stepping into a transit gate and coming out of another
const RAMP := 0.6 ## seconds to get going and to stop

const STATION := "meridian"

static func plan(where := STATION) -> Dictionary:
	return JSON.parse_string(Station.unpack("station_aliens.map" if where == STATION else "folk/%s.map" % where).get_string_from_utf8())
static var _texts := {}
static func texts(where := STATION) -> Dictionary: ## what people there say and wear
	var file := "aliens" if where == STATION else "folk"
	if not _texts.has(file): _texts[file] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))
	return _texts[file]
## What is known about the people with a name, by their id.
static func cast(where := STATION) -> Dictionary:
	var out := {}
	if where == STATION:
		for q in texts().people: out[q.id] = q
		return out
	var t := texts(where)
	for at in ([Towns.all()[where]] if Towns.all().has(where) else []) + Towns.beside(where):
		for q in at.people:
			var j: Dictionary = t.jobs[q.job]
			var card := {"id": q.id, "name": q.name, "title": j.title, "species": q.species, "gender": q.gender, "job": q.job, "hello": j.hello, "ask": [["What is this place?", t.towns.get(at.id, at.get("text", ""))]] + j.ask, "look": j.look[int(q.gender) % j.look.size()]}
			if at.has("what"): card.house = at.id
			if Trade.shop(q.job).size() and (not at.has("what") or q.job == "barber"): card.merge({"does": "shop", "shop": q.job})
			elif q.job == "guide": card.does = "around"
			elif q.job == "waiter": card.does = "seat"
			out[q.id] = card
	return out

var i := 0
var where := STATION ## or the id of a town
var round := 900.0 ## seconds
var shift := 0.0 ## seconds between the shared clock and the time of day there
var job := ""
var id := "" ## of a regular
var card := {} ## what aliens.json says about a regular
var pals := [] ## [group, how many, which one of them]
var acts: Array
var waiter: Waiter ## in a restaurant: brings things to the tables

# worked out by go()
var k := 0 ## number of the activity
var pos := Vector3.ZERO ## station coordinates, in towns from the middle of the town
var yaw := 0.0
var _from := 0.0 ## between these two times nothing changes
var _till := -INF
var walks := false
var speed := 0.0
var since := 0.0 ## seconds since this activity began
var left := 0.0 ## and until it ends
var gone := false ## between two gates

var _way := -1 ## activity whose way to the next is kept here
var _pts: Array[PackedVector2Array] = []
var _far: Array[PackedFloat32Array] = []
var _high: Array[PackedFloat32Array] = []
var _long := 0.0 ## blocks from here to the next place

static func everybody(at := STATION) -> Array[AlienRound]:
	if at == STATION: return _crew(at, at, Vector3.ZERO, cast(at), 0)
	var known := cast(at)
	var out: Array[AlienRound] = []
	var t := Towns.of(at)
	if Towns.all().has(at): out = _crew(at, at, Vector3.ZERO, known, 0)
	for h in Towns.beside(at): out.append_array(_crew(at, h.id, Vector3(Space.wrap_dx(Data.planets[Data.planet_index[t.world]], float(h.x) - float(t.x)), 0, float(h.z) - float(t.z)), known, out.size()))
	return out

## The people of one plan. off: from the middle of the crowd's town to the place the plan counts from.
static func _crew(at: String, from: String, off: Vector3, known: Dictionary, first: int) -> Array[AlienRound]:
	var p := plan(from)
	var late := 0.0
	if at != STATION:
		var t := Towns.of(at)
		late = Space.local_time(Data.planets[Data.planet_index[t.world]], t.x, 0.0) * float(p.round)
	var out: Array[AlienRound] = []
	for q in p.people:
		var a := AlienRound.new()
		a.i = first + out.size()
		a.where = at
		a.round = p.round
		a.shift = late
		a.job = q.job
		a.id = q.get("id", "")
		a.card = known.get(a.id, {})
		a.pals = q.get("pals", [])
		a.acts = q.acts
		if off != Vector3.ZERO: a._shift(off)
		if a.job == "waiter": a.waiter = Waiter.new(Towns.houses()[from], off, late, float(p.round))
		out.append(a)
	return out

func _shift(off: Vector3) -> void:
	for a in acts:
		a[4] += off.x
		a[6] += off.z
		for leg in a[9]:
			for n in range(0, leg[1].size(), 3):
				leg[1][n] += off.x
				leg[1][n + 2] += off.z

func doing() -> String: return acts[k][3]

func go(clock: float) -> void:
	if waiter and waiter.walk(self, clock): return
	var time := clock + shift
	if not walks and time < _till and time >= _from: # still where they were
		since = time - _from
		left = _till - time
		return
	var a0: float = acts[0][0]
	var t := a0 + fposmod(time - a0, round)
	if t < float(acts[k][0]) or t >= float(acts[k][2]):
		k = (k + 1) % acts.size()
		if t < float(acts[k][0]) or t >= float(acts[k][2]):
			k = 0
			while k < acts.size() - 1 and t >= float(acts[k][2]): k += 1
	var a: Array = acts[k]
	since = t - float(a[0])
	left = float(a[1]) - t
	gone = false
	if left > 0.0 or a[9].is_empty():
		walks = false
		speed = 0.0
		pos = Vector3(a[4], a[5], a[6])
		yaw = a[7]
		_from = time - since
		_till = time + left
		gone = a[3] == "home" # behind their own door
		return
	_till = -INF
	if _way != k: _lay()
	walks = true
	var parts := _pts.size()
	var u := -left
	var all := float(a[2]) - float(a[1]) - GATE * (parts - 1)
	var long := _long
	var j := 0
	var span := all * _far[0][-1] / long
	if parts > 1 and u > span:
		if u < span + GATE:
			gone = true
			j = 0 if u < span + GATE * 0.5 else 1
			_at(j, _far[0][-1] if j == 0 else 0.0)
			speed = 0.0
			return
		u -= span + GATE
		j = 1
		span = all - span
	var ramp := minf(RAMP, span * 0.3)
	var v := _far[j][-1] / (span - ramp)
	if u < ramp:
		speed = v * u / ramp
		_at(j, speed * u * 0.5)
	elif u > span - ramp:
		speed = v * maxf(0.0, span - u) / ramp
		_at(j, _far[j][-1] - speed * maxf(0.0, span - u) * 0.5)
	else:
		speed = v
		_at(j, v * (u - ramp * 0.5))

## The place this far along the way, looking a little ahead.
func _at(j: int, s: float) -> void:
	var f := _far[j]
	var p := _pts[j]
	var n := clampi(f.bsearch(s), 1, f.size() - 1)
	var here := p[n - 1].lerp(p[n], clampf((s - f[n - 1]) / maxf(0.001, f[n] - f[n - 1]), 0.0, 1.0))
	var m := n
	while m < f.size() - 1 and f[m] < s + 0.5: m += 1
	var on := p[m - 1].lerp(p[m], clampf((s + 0.5 - f[m - 1]) / maxf(0.001, f[m] - f[m - 1]), 0.0, 1.0)) - here
	if on.length_squared() < 0.0004: on = p[-1] - p[-2]
	pos = Vector3(here.x, lerpf(_high[j][n - 1], _high[j][n], clampf((s - f[n - 1]) / maxf(0.001, f[n] - f[n - 1]), 0.0, 1.0)), here.y)
	yaw = atan2(-on.x, -on.y)

func _lay() -> void:
	_way = k
	_pts.clear()
	_far.clear()
	_high.clear()
	_long = 0.0
	var a: Array = acts[k]
	var b: Array = acts[(k + 1) % acts.size()]
	var legs: Array = a[9]
	for j in legs.size():
		var p := PackedVector2Array()
		var y := PackedFloat32Array()
		var level: float = legs[j][0] # -1: every point has its own height
		if j == 0:
			p.append(Vector2(a[4], a[6]))
			y.append(level if level >= 0.0 else float(a[5]))
		var w: Array = legs[j][1]
		var n := 2 if level >= 0.0 else 3
		for q in range(0, w.size(), n):
			var v := Vector2(w[q], w[q + n - 1])
			if p.size() and p[-1].distance_squared_to(v) <= 0.0025: continue
			p.append(v)
			y.append(level if level >= 0.0 else float(w[q + 1]))
		if j == legs.size() - 1 and p[-1].distance_squared_to(Vector2(b[4], b[6])) > 0.0025:
			p.append(Vector2(b[4], b[6]))
			y.append(level if level >= 0.0 else float(b[5]))
		if p.size() < 2:
			p.append(p[0] + Vector2(0.01, 0))
			y.append(y[0])
		var f := PackedFloat32Array([0.0])
		for q in range(1, p.size()): f.append(f[-1] + p[q].distance_to(p[q - 1]))
		_pts.append(p)
		_far.append(f)
		_high.append(y)
		_long += f[-1]
