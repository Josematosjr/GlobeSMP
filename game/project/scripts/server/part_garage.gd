extends ServerPart
## Vehicle pads and landing pads.
##
## Setting down a rover, a hovercraft, a submarine or a boat also builds its pad (a dock for those that swim). The vehicle can
## be left anywhere. It is put away when its owner leaves the game and is back where it stood when they return; at the
## pad the owner can bring it back. A landing pad is where a called ship lands when it is close enough.
##
## A pad is {id, item, owner, owner_name, b, pos, yaw, veh, names, cells}: pos is the middle of the deck where things
## stand, veh the vehicle it belongs to ("" for a landing pad), cells the land it replaced as [dx, dy, dz, index in
## names, ...] from the block under pos. Vehicles know their pad as `home`.

const Pads := preload("res://scripts/pads.gd")
const CALL_REACH := 160.0 ## how far from its caller a ship still uses a landing pad

var pads := {}
var world_kinds := {}

func kinds() -> Dictionary: return world_kinds
func acts() -> Dictionary: return {"garage_call": 1, "garage_pack": 1}

func _init() -> void: world_kinds = {"pad": pads}

func start() -> void:
	pads = s.store.things("pad")
	world_kinds.pad = pads
	for v in s.ships.values():
		if Ships.is_ship(v.item): continue
		if v.pilot != 0: v.pilot = 0
		v.crew = []
		_put_away(v) # nobody is here yet

func joined(p: Dictionary) -> void:
	s.send(p, "pads", pads)
	for v in s.ships.values(): if v.owner == p.id: _wake(v)

func slow(dt: float) -> void:
	_clear_yards(dt)
	for v in s.ships.values():
		if Ships.is_ship(v.item) or v.pilot != 0 or not v.crew.is_empty(): continue
		if _here(v.owner): _wake(v)
		else: _put_away(v)

func _here(owner: String) -> bool: return s.by_id.has(owner) and s.by_id[owner].ready

var _alone := {} ## ship in the yard of a town -> seconds without its owner in that town
const ALONE := 40.0
## A yard is for everybody: a ship whose owner left the town flies to open ground outside and waits there.
func _clear_yards(dt: float) -> void:
	for ship in s.ships.values():
		if ship.b < 0 or not Ships.is_ship(ship.item) or s.yard.used(ship) or s.yard.busy(ship.id): continue
		for y in Pads.yards(ship.b):
			if _off(y, ship.pos) > 6.0: continue
			var own: Dictionary = s.by_id.get(ship.owner, {})
			if own and own.ready and own.b == ship.b and Towns.at(own.b, own.pos[0], own.pos[2], 40.0) == y.town:
				_alone.erase(ship.id)
				continue
			_alone[ship.id] = _alone.get(ship.id, 0.0) + dt
			if _alone[ship.id] < ALONE: continue
			_alone.erase(ship.id)
			s.yard.make_room(ship, y.pos)

## The owner left: the vehicle waits outside the world, in the same place.
func _put_away(v: Dictionary) -> void:
	if v.b < 0 or Ships.is_ship(v.item): return
	v.away = s.yard.aloft.spot(v)
	v.b = Aloft.AWAY
	s.mark("ship", v.id)
	s.broadcast("ship", v)

func _wake(v: Dictionary) -> void:
	if v.b != Aloft.AWAY or Ships.is_ship(v.item): return
	s.yard.aloft._return(v)
	s.mark("ship", v.id)
	s.broadcast("ship", v)

# ------------------------------------------------------------------ setting down
func place(p: Dictionary, item: String) -> void:
	var name_: String = Data.item_name(item)
	var pl: Dictionary = Data.planets[p.b]
	if pl.kind == "station":
		s.tell(p, "The %s can't be used on the station." % name_, "#ffd27a")
		return
	if pl.kind == "belt":
		s.tell(p, "The %s needs solid ground and more weight than an asteroid gives." % name_, "#ffd27a")
		return
	var wet := Pads.WET.has(item)
	var pad := _water(p, item) if wet else _ground(p, item)
	if pad.has("why"):
		s.tell(p, pad.why, "#ffd27a")
		return
	var id: String = s.new_id()
	pad.veh = id
	_add(p, pad)
	var cargo := []
	cargo.resize(int(Data.item(item).vehicle.get("cargo", 9)))
	var q := Quaternion(Vector3.UP, pad.yaw)
	s.ships[id] = {"id": id, "item": item, "owner": p.id, "owner_name": p.name, "b": p.b, "pos": _stand(pad), "q": [q.x, q.y, q.z, q.w], "cargo": cargo, "pilot": 0, "crew": [], "home": pad.id}
	if wet: s.ships[id].dock = pad.pos.duplicate()
	s.part("space").unpacked(p, s.ships[id])
	Game.take_slot(p.inv, p.slot, 1)
	p.inv_dirty = true
	s.mark("ship", id)
	s.broadcast("ship", s.ships[id])
	s.send(p, "garage_new", [pad.id, item])

func apply(p: Dictionary, _x: int, _y: int, _z: int, _id: int, item: Dictionary) -> bool:
	if item.id != "landing_pad": return false
	if p.b < 0: return true
	var pad := {"why": "The station has landing pads of its own."} if Data.planets[p.b].kind == "station" else _ground(p, item.id)
	if pad.has("why"): s.tell(p, pad.why, "#ffd27a")
	else:
		_add(p, pad)
		if p.mode != "creative": Game.take_slot(p.inv, p.slot, 1)
		p.inv_dirty = true
		s.send(p, "garage_new", [pad.id, item.id])
	return true

func _add(p: Dictionary, pad: Dictionary) -> void:
	pad.merge({"id": s.new_id(), "owner": p.id, "owner_name": p.name, "b": p.b})
	pads[pad.id] = pad
	var ch := PackedInt32Array()
	var o := _under(pad)
	var c: PackedInt32Array = pad.cells
	for i in range(0, c.size(), 4): ch.append_array([o.x + c[i], o.y + c[i + 1], o.z + c[i + 2], Pads.block(pad.item, pad.yaw, c[i], c[i + 1], c[i + 2])])
	_blocks(pad.b, ch)
	s.mark("pad", pad.id)
	s.broadcast("pad", pad)

func _under(pad: Dictionary) -> Vector3i: return Vector3i(int(floor(pad.pos[0])), int(round(pad.pos[1])) - 1, int(floor(pad.pos[2])))
func _stand(pad: Dictionary) -> Array: return [pad.pos[0], pad.pos[1] + (-float(Pads.WET[pad.item][0]) if Pads.WET.has(pad.item) else 0.05), pad.pos[2]]

## Many blocks at once.
func _blocks(b: int, ch: PackedInt32Array) -> void:
	var w: GlobeWorld = s.world(b)
	var pl: Dictionary = Data.planets[b]
	var done := PackedInt32Array()
	for i in range(0, ch.size(), 4):
		var x := posmod(ch[i], pl.width)
		if not w.set_block(x, ch[i + 1], ch[i + 2], ch[i + 3]): continue
		s.lights.changed(b, x, ch[i + 2], ch[i + 3])
		for q in s.parts: q.changed(b, x, ch[i + 1], ch[i + 2], ch[i + 3])
		done.append_array([x, ch[i + 1], ch[i + 2], ch[i + 3]])
	s.send_blocks(b, done)

## A place for a pad in front of the player: nearly level, open, and theirs to build on. {why} when there is none.
func _ground(p: Dictionary, item: String) -> Dictionary:
	var half := Pads.half(item)
	var pl: Dictionary = Data.planets[p.b]
	var yaw := roundf(p.yaw / (PI / 2)) * PI / 2
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	var turned := absf(ahead.x) > 0.5
	var hx: int = half.y if turned else half.x
	var hz: int = half.x if turned else half.y
	var most := 2 if item == "landing_pad" else 1
	s.yard.load_near(p.b, p.pos[0], p.pos[2], half.y * 2.0 + 16.0)
	var why := "The %s needs open, nearly level ground, %d by %d blocks. Try a clearer place." % [Data.item_name(item), half.x * 2 + 1, half.y * 2 + 1]
	for off in [0, 1, 2, 3, 5, 7, 9]:
		for side in ([0] if off == 0 else [0, -off, off]):
			var at: Vector2 = Vector2(p.pos[0], p.pos[2]) + ahead * (half.y + 2.0 + off) + ahead.orthogonal() * side
			var o := _level(p, int(floor(at.x)), int(floor(at.y)), hx, hz, most)
			if o.has("why"): why = o.why
			if o.has("y"): return {"item": item, "veh": "", "yaw": wrapf(yaw, -PI, PI), "pos": [fposmod(floorf(at.x), pl.width) + 0.5, float(o.y), floorf(at.y) + 0.5], "names": o.names, "cells": o.cells}
	return {"why": why}

func _level(p: Dictionary, x: int, z: int, hx: int, hz: int, most: int) -> Dictionary:
	var pl: Dictionary = Data.planets[p.b]
	var w: GlobeWorld = s.world(p.b)
	if z - hz < 2 or z + hz > pl.depth - 3: return {}
	var hs := []
	for dz in range(-hz, hz + 1): for dx in range(-hx, hx + 1):
		var cx := posmod(x + dx, pl.width)
		var h := w.top_y(cx, z + dz) + 1
		if h <= 0 or h > 250 or absf(h - p.pos[1]) > most + 3.0 or Ships._tree(w.get_block(cx, h - 1, z + dz)): return {}
		if pl.get("liquid") and Data.blocks[w.get_block(cx, h, z + dz)].shape == "liquid": return {}
		hs.append(h)
	var mid := hs.duplicate()
	mid.sort()
	var y: int = mid[mid.size() / 2]
	if mid[0] < y - most or mid[-1] > y + most: return {}
	if not s.can_build(p, p.b, posmod(x, pl.width), z): return {"why": "You can't build a pad here."}
	for dz in range(-hz, hz + 1): for dx in range(-hx, hx + 1):
		if not s.can_build(p, p.b, posmod(x + dx, pl.width), z + dz, true): return {"why": "Part of this ground isn't yours to build on."}
	for q in s.ships.values(): if q.b == p.b and _touch(pl, q.pos, Ships.radius(q.item) * 0.8, Ships.radius(q.item) * 0.8, x, z, hx, hz): return {}
	for q in s.yard.people(p.b): if _touch(pl, q, 0.0, 0.0, x, z, hx, hz, 1): return {}
	for q in pads.values():
		var h := Pads.half(q.item)
		if q.b == p.b and _touch(pl, q.pos, h.y + 0.5, h.y + 0.5, x, z, hx, hz): return {}
	var names := ["air"]
	var cells := PackedInt32Array()
	var i := -1
	for dz in range(-hz, hz + 1): for dx in range(-hx, hx + 1):
		i += 1
		var cx := posmod(x + dx, pl.width)
		for cy in range(mini(hs[i], y - 1), maxi(hs[i], y) + 2):
			var id := w.get_block(cx, cy, z + dz)
			if id == 0 and cy >= y: continue # nothing to clear away above the deck
			var bl: Dictionary = Data.blocks[id]
			if bl.get("use", "") != "" or bl.has("grows_to") or float(bl.get("hardness", 1)) < 0 or s.boxes.has("%d:%d:%d:%d" % [p.b, cx, cy, z + dz]): return {}
			var k := names.find(bl.id)
			if k < 0:
				k = names.size()
				names.append(bl.id)
			cells.append_array([dx, cy - y + 1, dz, k])
	return {"y": y, "names": names, "cells": cells}

func _touch(pl: Dictionary, at: Array, rx: float, rz: float, x: int, z: int, hx: int, hz: int, iz := 2) -> bool:
	return absf(Space.wrap_dx(pl, at[0] - x - 0.5)) < hx + 0.5 + rx and absf(at[iz] - z - 0.5) < hz + 0.5 + rz

## Deep water in front of the player for a dock.
func _water(p: Dictionary, item: String) -> Dictionary:
	var pl: Dictionary = Data.planets[p.b]
	var w: GlobeWorld = s.world(p.b)
	var name_: String = Data.item_name(item)
	s.yard.load_near(p.b, p.pos[0], p.pos[2], 26.0)
	var yaw: float = p.yaw
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	var half := Pads.half(item)
	for d in range(half.y + 1, half.y + 14):
		var at := Vector2(p.pos[0], p.pos[2]) + ahead * d
		var y := -1
		var good := true
		for dz in range(-half.y, half.y + 1):
			for dx in range(-half.x, half.x + 1):
				var c := at - ahead * dz + Vector2(-ahead.y, ahead.x) * dx
				var cx := posmod(int(floor(c.x)), pl.width)
				var cz := int(floor(c.y))
				if y < 0: # the surface here
					for cy in range(mini(250, int(p.pos[1]) + 3), maxi(2, int(p.pos[1]) - 8), -1):
						if Data.watery(w.get_block(cx, cy, cz)):
							y = cy
							break
				good = y > 0 and w.get_block(cx, y + 1, cz) == 0 and range(Pads.WET[item][1]).all(func(k): return Data.watery(w.get_block(cx, y - k, cz)))
				if not good: break
			if not good: break
		if not good: continue
		if not s.can_build(p, p.b, posmod(int(floor(at.x)), pl.width), int(floor(at.y))): return {"why": "You can't put a dock here."}
		if s.yard.others(p.b).any(func(c): return Vector2(Space.wrap_dx(pl, c[0] - at.x), c[1] - at.y).length() < c[2] + 5.0): continue
		return {"item": item, "veh": "", "yaw": yaw, "pos": [fposmod(at.x, pl.width), y + 0.9, at.y], "names": [], "cells": PackedInt32Array()}
	return {"why": "The %s needs %sopen water. Stand at the shore and look out over it." % [name_, "deep, " if Pads.WET[item][1] > 3 else ""]}

# ------------------------------------------------------------------ at the pad
func act(p: Dictionary, kind: String, a: Array) -> void:
	var pad: Dictionary = pads.get(str(a[0]), {})
	if pad.is_empty() or pad.b != p.b or p.veh != "" or _off(pad, p.pos) > Pads.half(pad.item).y + 8.0: return
	match kind:
		"garage_call": call_back(p, pad)
		"garage_pack": pack(p, pad)

func _off(pad: Dictionary, at: Array) -> float: return Vector3(Space.wrap_dx(Data.planets[pad.b], pad.pos[0] - at[0]), pad.pos[1] - at[1], pad.pos[2] - at[2]).length()

## Is the vehicle standing on its own pad?
func home(v: Dictionary, pad: Dictionary) -> bool: return v.b == pad.b and _off(pad, v.pos) < 2.6

func call_back(p: Dictionary, pad: Dictionary) -> void:
	var v: Dictionary = s.ships.get(pad.veh, {})
	if v.is_empty(): return
	var name_: String = Data.item_name(v.item)
	if v.owner != p.id:
		s.tell(p, "This pad belongs to %s." % pad.owner_name, "#ffd27a")
		return
	if v.pilot != 0 or not v.crew.is_empty():
		s.tell(p, "Someone is in the %s." % name_, "#ffd27a")
		return
	if home(v, pad): return
	if _bring(v, pad): s.tell(p, "The %s is back %s." % [name_, "at its dock" if Pads.WET.has(v.item) else "on its pad"], "#9ff0b0")
	else: s.tell(p, _blocked(pad, v.item), "#ffd27a")

## Puts it where it belongs, unless something is in the way.
func _bring(v: Dictionary, pad: Dictionary, anyhow := false) -> bool:
	if not anyhow and _blocked(pad, v.item) != "": return false
	var q := Quaternion(Vector3.UP, pad.yaw)
	v.erase("away")
	v.b = pad.b
	v.pos = _stand(pad)
	v.q = [q.x, q.y, q.z, q.w]
	s.mark("ship", v.id)
	s.broadcast("ship", v)
	s.broadcast("garage_home", pad.id)
	return true

## A boat that sank is pulled up and lies at its dock again, whatever is there.
func tow(v: Dictionary) -> void:
	if pads.has(v.get("home", "")): _bring(v, pads[v.home], true)

func _blocked(pad: Dictionary, item: String) -> String:
	s.yard.load_near(pad.b, pad.pos[0], pad.pos[2], 14.0)
	var at := _stand(pad)
	if not Ships.clear(s.world(pad.b), at[0], at[1], at[2], pad.yaw, item, 0.1, Ships.spec(item).high): return "Something is built on the pad. Clear it first."
	for q in s.ships.values(): if q.id != pad.veh and q.b == pad.b and _off(pad, q.pos) < Ships.radius(q.item) + Ships.radius(item) - 1.0: return "The %s of %s stands on the pad." % [Data.item_name(q.item), q.owner_name]
	return ""

## Takes the pad, and the vehicle with it wherever that is, back into the bag.
func pack(p: Dictionary, pad: Dictionary) -> void:
	if pad.owner != p.id and p.role != "admin":
		s.tell(p, "This pad belongs to %s." % pad.owner_name, "#ffd27a")
		return
	var v: Dictionary = s.ships.get(pad.veh, {})
	if not v.is_empty():
		if v.pilot != 0 or not v.crew.is_empty():
			s.tell(p, "Someone is in the %s." % Data.item_name(v.item), "#ffd27a")
			return
		for c in v.cargo:
			if c:
				s.tell(p, "Empty the hold of the %s first." % Data.item_name(v.item), "#ffd27a")
				return
	elif s.yard.landing_on(pad.id):
		s.tell(p, "A ship is about to land here.", "#ffd27a")
		return
	if s.give(p, pad.item, 1) > 0:
		s.tell(p, "Your bag is full.", "#ffd27a")
		return
	if not v.is_empty():
		s.part("space").packed(p, v)
		s.ships.erase(v.id)
		s.mark("ship", v.id)
		s.broadcast("ship_gone", v.id)
	remove(pad)

## The vehicle itself was picked up.
func packed(v: Dictionary) -> void: if pads.has(v.get("home", "")): remove(pads[v.home])

## The land comes back the way it was, except where somebody changed it meanwhile.
func remove(pad: Dictionary) -> void:
	var w: GlobeWorld = s.world(pad.b)
	var pl: Dictionary = Data.planets[pad.b]
	s.yard.load_near(pad.b, pad.pos[0], pad.pos[2], 14.0)
	var o := _under(pad)
	var c: PackedInt32Array = pad.cells
	var ch := PackedInt32Array()
	for i in range(0, c.size(), 4):
		var x := posmod(o.x + c[i], pl.width)
		if w.get_block(x, o.y + c[i + 1], o.z + c[i + 2]) != Pads.block(pad.item, pad.yaw, c[i], c[i + 1], c[i + 2]): continue
		var old: String = pad.names[c[i + 3]]
		ch.append_array([x, o.y + c[i + 1], o.z + c[i + 2], Data.bid(old)])
	pads.erase(pad.id)
	s.mark("pad", pad.id)
	s.broadcast("pad_gone", pad.id)
	_blocks(pad.b, ch)

# ------------------------------------------------------------------ landing pads
## The closest free landing pad of the player, their nation or a town, for a ship that is called. {} when there is none.
func landing(p: Dictionary, ship: Dictionary) -> Dictionary:
	var best := {}
	var least := CALL_REACH
	for pad in pads.values() + Pads.yards(p.b):
		if pad.item != "landing_pad" or pad.b != p.b or not pad.has("town") and not friendly(p, pad.owner): continue
		var d := _off(pad, p.pos)
		if d < least and _blocked(pad, ship.item) == "" and Ships.open_above(s.world(pad.b), pad.pos, pad.yaw, ship.item):
			least = d
			best = pad
	return best

func friendly(p: Dictionary, owner: String) -> bool: return owner == p.id or p.nation != "" and s.nations.nation_of_id(owner) == p.nation

## Circles where other ships must not come down: [x, z, radius].
func taken(b: int, but := "") -> Array:
	var out := []
	for pad in pads.values() + Pads.yards(b): if pad.b == b and pad.id != but: out.append([pad.pos[0], pad.pos[2], Pads.half(pad.item).y + 0.5])
	return out
