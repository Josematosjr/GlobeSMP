extends ClientPart
## Asteroid belts on the player's side: which rocks a belt has now, and the name of the one under their feet. Also the
## loose rocks in open space that a ship's blaster breaks (scripts/drifters.gd).

var _at := Vector3i(-9999, 0, 0)
var _name := ""
var list := PackedFloat32Array() ## the rocks of the belt the player is in
var _of := ""
var loose := DriftersView.new()
var aim := -1 ## the loose rock the nose points at
var _bumped := 0.0

func setup() -> void:
	add_child(loose)
	c.sfx.lib.rock_break = c.sfx.make(0.9, func(t, r): return r * exp(-t * 5.0) * 0.6 + sin(t * 190.0 * exp(-t * 2.0)) * exp(-t * 4.0) * 0.5, 0.35)

func reset() -> void:
	loose.clear()
	Data.turns.clear()
	_of = ""

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"loose_gone": loose.missing(d[0], d[1], true)
		"loose_back": loose.missing(d[0], d[1], false)
		"loose_hit": loose.hit(d[0], d[1], d[2])
		"loose_broke":
			if loose.swarm == d[0] and not loose.gone.has(d[1]): c.sfx.play("rock_break", -4.0 if d[1] == aim else -14.0, randf_range(0.8, 1.15))
			loose.shatter(d[0], d[1])
	if kind.begins_with("loose_"): return true
	if kind != "belts": return false
	for id in d:
		if int(Data.turns.get(id, 0)) == int(d[id]): continue
		Data.turns[id] = int(d[id])
		if _of == id: _of = ""
		if not c.view.cores.has(id): continue
		c.view.cores[id].clear_render()
		c.view.cores.erase(id)
		if c.view.active == id: c.view.active = ""
	return true

## "Metal asteroid", or "" between the rocks.
func here() -> String:
	if not Space.belt(c.view.body): return ""
	var pl: Dictionary = Data.planets[c.view.body]
	if _of != pl.id:
		_of = pl.id
		list = c.view.here().rocks()
		_at = Vector3i(-9999, 0, 0)
	var p: Array = c.player.pos()
	var at := Vector3i(int(p[0]) >> 2, int(p[1]) >> 2, int(p[2]) >> 2)
	if at == _at: return _name
	_at = at
	_name = ""
	var best := 14.0
	for i in range(0, list.size(), 7):
		var d := Vector3(p[0] - list[i], p[1] - list[i + 1], p[2] - list[i + 2]).length() - list[i + 3]
		if d < best:
			best = d
			_name = pl.rocks.kinds[int(list[i + 4])].name
	return _name

func step(dt: float) -> void:
	loose.step(dt, c)
	aim = -1
	var p: Player = c.player
	_bumped = maxf(0.0, _bumped - dt)
	if loose.swarm < 0 or p.veh == "" or not p.pilot or c.view.body >= 0: return
	var here: Array = p.pos()
	aim = loose.aimed(here, Basis(p.flight.aim) * Vector3.FORWARD, 2200.0)
	if _bumped > 0.0 or p.flight.auto.on: return
	var way: float = p.vel.length() * dt
	var h := Drifters.hit(loose.swarm, Space.diff(here, Drifters.all()[loose.swarm].at), p.vel.normalized() if way > 0.01 else Vector3.FORWARD, way, 3.0, loose.gone)
	if h.is_empty(): return
	_bumped = 0.5
	p.speed *= 0.45
	Controls.rumble(0.9)
	Net.act("rocks_bump", [loose.swarm, h.n])
