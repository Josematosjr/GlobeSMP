class_name AlienRound
extends RefCounted
## Where one person of the station is and what they do at any moment. The rounds are planned by tools/station/aliens.py
## and repeat every 15 minutes. go(time) works out this person's place from the shared clock alone, so everybody sees
## the same without a word from the server.

const GATE := 1.6 ## seconds between stepping into a transit gate and coming out of another
const RAMP := 0.6 ## seconds to get going and to stop

static var _plan := {}
static func plan() -> Dictionary:
	if _plan.is_empty(): _plan = JSON.parse_string(Station.unpack("station_aliens.map").get_string_from_utf8())
	return _plan
static var _texts := {}
static func texts() -> Dictionary:
	if _texts.is_empty(): _texts = JSON.parse_string(FileAccess.get_file_as_string("res://data/aliens.json"))
	return _texts

var i := 0
var job := ""
var id := "" ## of a regular
var card := {} ## what aliens.json says about a regular
var pals := [] ## [group, how many, which one of them]
var acts: Array

# worked out by go()
var k := 0 ## number of the activity
var pos := Vector3.ZERO ## station coordinates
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
var _high := PackedFloat32Array()
var _long := 0.0 ## blocks from here to the next place

static func everybody() -> Array[AlienRound]:
	var cast := {}
	for q in texts().people: cast[q.id] = q
	var out: Array[AlienRound] = []
	for q in plan().people:
		var a := AlienRound.new()
		a.i = out.size()
		a.job = q.job
		a.id = q.get("id", "")
		a.card = cast.get(a.id, {})
		a.pals = q.get("pals", [])
		a.acts = q.acts
		out.append(a)
	return out

func doing() -> String: return acts[k][3]

func go(time: float) -> void:
	if not walks and time < _till and time >= _from: # still where they were
		since = time - _from
		left = _till - time
		return
	var a0: float = acts[0][0]
	var t := a0 + fposmod(time - a0, float(plan().round))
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
	pos = Vector3(here.x, _high[j], here.y)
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
		if j == 0: p.append(Vector2(a[4], a[6]))
		var w: Array = legs[j][1]
		for q in range(0, w.size(), 2):
			var v := Vector2(w[q], w[q + 1])
			if p.is_empty() or p[-1].distance_squared_to(v) > 0.0025: p.append(v)
		if j == legs.size() - 1 and p[-1].distance_squared_to(Vector2(b[4], b[6])) > 0.0025: p.append(Vector2(b[4], b[6]))
		if p.size() < 2: p.append(p[0] + Vector2(0.01, 0))
		var f := PackedFloat32Array([0.0])
		for q in range(1, p.size()): f.append(f[-1] + p[q].distance_to(p[q - 1]))
		_pts.append(p)
		_far.append(f)
		_high.append(legs[j][0])
		_long += f[-1]
