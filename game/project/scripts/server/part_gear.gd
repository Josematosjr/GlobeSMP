extends ServerPart
## What is worn on the back while it is in use: who flies with what, what that uses up, and filling empty tanks from the
## bag, and grappling hooks. The flying itself runs in the game of the player, like walking; the rules both sides share are in gear.gd.

const TELL := 0.5 ## seconds between two looks of the player at their tank
const KEEP := 10.0 ## seconds after which what was used up is saved

func acts() -> Dictionary: return {"gear_open": 0, "gear_fold": 0, "hook": 6}
func joined(p: Dictionary) -> void: p.gear = ""
func card(p: Dictionary, d: Dictionary) -> void: ## wings and canopies have the colour of the nation
	var n: Dictionary = s.nations.all.get(p.nation, {})
	if n: d.hue = str(n.get("color", ""))

func midway(p: Dictionary) -> Dictionary: return {"stay": "You are in the air, so you stay in the world until you have landed."} if p.get("gear", "") != "" else {}

func act(p: Dictionary, kind: String, a: Array) -> void:
	if kind == "hook": return _hook(p, a)
	if kind == "gear_fold": return _fold(p)
	var it = p.inv[38]
	if p.b < 0 or p.veh != "" or not Gear.ready(it, Data.planets[p.b]): return s.send(p, "gear_no")
	p.gear = Gear.kind_of(it)
	p.gear_at = Time.get_ticks_msec()
	p.gear_use = 0.0
	p.gear_told = 0.0
	p.gear_kept = 0.0
	if p.gear == "chute" and p.mode != "creative": # gone, whatever happens next
		Game.take_slot(p.inv, 38, 1)
		p.inv_dirty = true
		if p.inv[38] == null: s.recard(p)

## a: the block it holds on to and the exact place. Everybody near sees the rope.
func _hook(p: Dictionary, a: Array) -> void:
	for v in a: if not (v is int or v is float) or not is_finite(v): return
	var now := Time.get_ticks_msec()
	var it = p.inv[p.slot]
	var x := int(a[0]); var y := int(a[1]); var z := int(a[2])
	if it == null or not Data.item(it[0]).has("hook") or p.b < 0 or p.veh != "" or Data.planets[p.b].kind == "station" or now - int(p.get("hook_at", -9999)) < 400: return s.send(p, "hook_no")
	var way := Vector3(Space.wrap_dx(Data.planets[p.b], x + 0.5 - p.pos[0]), y + 0.5 - p.pos[1], z + 0.5 - p.pos[2])
	if way.length() > Gear.ROPE + 6.0 or not s.world(p.b).is_loaded(x, z) or not Gear.holds(s.world(p.b).get_block(x, y, z)): return s.send(p, "hook_no")
	if Vector3(Space.wrap_dx(Data.planets[p.b], a[3] - x - 0.5), a[4] - y - 0.5, a[5] - z - 0.5).length() > 1.2: return
	p.hook_at = now
	s.wear(p)
	for q in s.nearby.people(p.b, p.pos, 120.0): if q.peer != p.peer: s.send(q, "hook", [p.peer, p.b, a[3], a[4], a[5]])

func _fold(p: Dictionary) -> void:
	if p.get("gear", "") == "": return
	if p.gear == "glider": p.gear_slows = Time.get_ticks_msec() + 3000 # still fast for a moment
	if p.gear != "chute": p.inv_dirty = true
	p.gear = ""

## How fast somebody may be over the ground: a glider is quicker than legs.
static func fastest(p: Dictionary) -> float:
	return Gear.AIR_SPEED if p.get("gear", "") == "glider" or Time.get_ticks_msec() < int(p.get("gear_slows", 0)) else 11.0

func step(dt: float) -> void:
	for p in s.players.values():
		if p.get("gear", "") == "" or not p.ready: continue
		var busy: bool = p.anim in [Avatar.GLIDE, Avatar.CHUTE, Avatar.JET]
		if busy: p.gear_at = Time.get_ticks_msec()
		if p.veh != "" or (p.gear != "jet" and Time.get_ticks_msec() - int(p.gear_at) > 1500):
			_fold(p)
			continue
		if not busy or p.gear == "chute" or p.mode == "creative": continue
		var it = p.inv[38]
		if Gear.kind_of(it) != p.gear:
			_fold(p)
			continue
		p.gear_use += dt * (Gear.BURN if p.gear == "jet" else 1.0)
		var n := mini(int(p.gear_use), int(it[2]))
		p.gear_use -= int(p.gear_use)
		it[2] -= n
		p.gear_told += dt
		p.gear_kept += dt
		if it[2] <= 0: _used_up(p, it)
		elif p.gear_told >= TELL:
			p.gear_told = 0.0
			s.send(p, "gear_left", it[2])
		if p.gear_kept >= KEEP:
			p.gear_kept = 0.0
			p.dirty = true

func _used_up(p: Dictionary, it: Array) -> void:
	p.inv_dirty = true
	if Data.item(it[0]).has("tank"):
		if not Gear.refill(p.inv, 38): s.tell(p, "Your %s is empty. Put a fuel cell in your bag." % Data.item(it[0]).name, "#ffd27a")
		return
	p.inv[38] = null
	s.send(p, "broke", it[0])
	s.recard(p)
	_fold(p)

## An empty tank in the hand or on the back takes the next cell as soon as there is one.
func slow(_dt: float) -> void:
	for p in s.players.values(): if p.ready and p.started: for i in [p.slot, 38]: if Gear.refill(p.inv, i):
		p.inv_dirty = true
		s.send(p, "gear_filled")
