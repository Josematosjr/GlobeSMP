extends ClientPart
## Asteroid belts on the player's side: which rocks a belt has now, and the name of the one under their feet.

var _at := Vector3i(-9999, 0, 0)
var _name := ""
var list := PackedFloat32Array() ## the rocks of the belt the player is in
var _of := ""

func reset() -> void:
	Data.turns.clear()
	_of = ""

func msg(kind: String, d: Variant) -> bool:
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
