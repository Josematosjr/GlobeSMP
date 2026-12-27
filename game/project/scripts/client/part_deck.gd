extends ClientPart
## The room inside a large ship on the player's side: what can be done where, the model of the ship above the table, the
## things on the shelf and the screen of the ship's systems. Walking: player_drive.gd. The room itself: inside.gd, drawn by
## cockpit.gd. The rules: server/part_deck.gd.

const GUESTS := ["Nobody", "Friends and nation", "Everybody"]
var spot := ""
var things := Node3D.new() ## what stands in the room, in the ship's metres; it hangs on the room that cockpit.gd draws
var model: Vehicle
var trophies := Node3D.new()
var shown := ["", "", ""] ## the ship of the model, how it looks, the shelf
var night := 0.0 ## the screen is dark for a moment: resting

func setup() -> void:
	c.player.cabin.room.add_child(things)
	things.add_child(trophies)

func reset() -> void:
	spot = ""
	night = 0.0
	if model: model.queue_free()
	model = null
	shown = ["", "", ""]

func ship() -> Dictionary: return c.ents.ships.get(c.player.veh, {})
func inside() -> bool: return c.player.on_deck and not ship().is_empty()
func may_fly() -> bool:
	var s := ship()
	return s.get("owner", "") == c.my_id or c.player.pilot or c.my_nation().get("members", {}).has(s.get("owner", ""))

func msg(kind: String, d: Variant) -> bool:
	if kind != "deck": return false
	match d.k:
		"sit": c.player.sit_down()
		"seat":
			c.player.take_seat(int(d.n))
			c.sfx.play("soft", -8, 0.9)
		"rest":
			night = 2.6
			c.sfx.play("soft", -4, 0.6)
	return true

func step(dt: float) -> void:
	var p: Player = c.player
	var s := ship()
	if p.veh == "": # so nobody waits at the door
		for q in c.ents.ships.values(): if Inside.has(q.item) and p.view.body == q.b and q.node.visible and q.node.position.distance_to(p.l) < 60.0: Inside.prepare(q.item)
	things.visible = not s.is_empty() and Deck.has(s.item)
	if not things.visible or not p.cabin.room.visible:
		spot = ""
		return
	spot = Deck.near(s.item, p.deck, Basis(Vector3.UP, p.head.x) * Basis(Vector3.RIGHT, p.head.y) * Vector3.FORWARD, _taken(s)) if p.on_deck and p.bench < 0 and c.ui.name_ == "" and c.menu == null else ""
	if night > 0.0:
		night -= dt
		c.ui.flash.color = Color(0.01, 0.01, 0.03, 0.97 * smoothstep(0.0, 0.9, night))
	_table(s, dt)
	_shelf(s)

## Seats somebody else sits in.
func _taken(s: Dictionary) -> Array:
	var on := []
	for q in c.ents.people.values(): if q.veh == c.player.veh and q.anim == Avatar.SIT and q.get("deck", []).size() == 3: on.append(Vector3(q.deck[0], q.deck[1], q.deck[2]))
	return range(Deck.seats(s.item).size()).filter(func(i): return on.any(func(at): return at.distance_to(Deck.seats(s.item)[i][0]) < 0.2))

# ------------------------------------------------------------------ what stands in the room
func _table(s: Dictionary, dt: float) -> void:
	var looks := str(s.get("fit", {}))
	if model == null or shown[0] != s.item:
		if model: model.queue_free()
		model = Vehicle.new().build(s.item)
		model.scale = Vector3.ONE * 0.3 / Ships.radius(s.item)
		model.position = (Deck.PLANS[s.item].spots.table[0] as Vector3) + Vector3(0, 0.0, 0)
		things.add_child(model)
		shown[0] = s.item
		shown[1] = ""
	if shown[1] != looks:
		shown[1] = looks
		model.wear(s.get("fit", {}))
	model.rotate_y(dt * 0.35)

func _shelf(s: Dictionary) -> void:
	var on: Array = s.get("room", {}).get("shelf", [])
	if shown[2] == str(on): return
	shown[2] = str(on)
	for n in trophies.get_children(): n.queue_free()
	for i in on.size():
		if on[i] == null: continue
		var m := Avatar.held_mesh(str(on[i][0]), 0.2)
		m.position = Deck.PLANS[s.item].shelf[i] + Vector3(0, 0.12, 0)
		m.rotation.y = PI / 2
		trophies.add_child(m)

# ------------------------------------------------------------------ doing things
func _near_ship() -> Dictionary: ## the ship outside that one can walk into
	if c.view.body < 0 or c.player.veh != "": return {}
	var s: Dictionary = c.ents.ships.get(c.ents.nearest_ship(c.player.l, 8.0), {})
	return s if not s.is_empty() and Deck.has(s.item) and not s.has("lent") and not s.has("ferry") else {}

func says(_target: Dictionary, _item: Dictionary) -> String:
	if inside():
		if c.player.bench >= 0: return "" if c.player.rested > 8.0 and not _landed() else ("[key:F] Get out    " if _landed() else "") + "[key:Space] Get up    [key:V] %s" % ("Look from outside" if c.player.third == 0 else "Look from your seat")
		if spot.begins_with("seat:"): return "[key:F] Sit down"
		match spot:
			"": return ""
			"helm": return "[key:F] Sit down" if c.player.pilot or ship().get("pilot", 0) == 0 else "[key:F] Take the controls" if may_fly() else ""
			"shelf":
				if not may_fly(): return ""
				return "[key:F] Put it on the shelf" if c.player.held().has("id") else "[key:F] Take the last thing off the shelf" if ship().get("room", {}).get("shelf", []).any(func(q): return q != null) else "Hold something to show it here"
		return "[key:F] " + Deck.PLANS[ship().item].spots[spot][1]
	if c.player.aim_ent.get("kind") == "ship" and c.player.aim_ent.has("name") and not _near_ship().is_empty():
		return "[key:F] Get in    [key:Z] Go inside    [key:H] Hold    [key:P] Pack up"
	return ""

func key(k: Key) -> bool:
	var p: Player = c.player
	if inside():
		if p.bench >= 0:
			match k:
				KEY_F: if _landed(): p.step_out()
				KEY_Z: p.get_up()
				KEY_V, KEY_F5:
					p.third = (p.third + 1) % 2
					p.chase.reset()
					p.rested = 0.5
			return k in [KEY_F, KEY_Z, KEY_V, KEY_F5, KEY_R, KEY_Q]
		if k == KEY_F:
			if spot != "": _do(spot)
			return true
		return k in [KEY_Z, KEY_V, KEY_F5, KEY_R, KEY_Q]
	if k != KEY_Z: return false
	if p.veh != "":
		var item: String = ship().get("item", "")
		if not Deck.has(item) or ship().has("lent") or p.pilot and p.flight.mode in [Flight.LIFT, Flight.LAND]: return false
		var plan: Dictionary = Deck.PLANS[item]
		Net.act("deck", ["up"])
		p.walk_in(plan.helm, plan.helm_yaw + PI)
		return true
	var s := _near_ship()
	if s.is_empty(): return false
	Net.act("deck", ["in", s.id])
	return true

func _landed() -> bool: return c.view.body >= 0 and (c.player.flight.mode == Flight.GROUND if c.player.pilot else c.player.flight.gear > 0.9 and c.player.speed < 0.5)

func _do(what: String) -> void:
	if what.begins_with("seat:"): return Net.act("deck", ["seat", int(what.get_slice(":", 1))])
	match what:
		"helm": Net.act("deck", ["helm"])
		"door": c.player.step_out()
		"table": c.ui.open("deck")
		"bed": Net.act("deck", ["rest"])
		"hold": Net.act("deck", ["hold"])
		"shelf": Net.act("deck", ["shelf"])
		"locker": c.part("wardrobe").shop("wardrobe")

# ------------------------------------------------------------------ the ship's systems
func screens() -> Dictionary: return {"deck": {"draw": _draw}}

func _draw() -> void:
	var out := Kit.col([], 12)
	out.custom_minimum_size.x = 480
	var p := Kit.panel()
	p.add_child(Kit.col([c.ui.title(Data.item_name(ship().get("item", "ship_pelican"))), out], 12))
	c.ui.center(p)
	c.ui.refresh = func():
		Kit.clear(out)
		if inside(): _systems(out)
	c.ui.refresh.call()

func _systems(out: Control) -> void:
	var s := ship()
	var room: Dictionary = s.get("room", {})
	out.add_child(Kit.label(place(), 15, Kit.DIM))
	for e in [["Hull", 1.0 - float(s.get("dent", 0.0))], ["Fuel", Refit.tank(s)]]:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.001
		bar.value = e[1]
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		out.add_child(Kit.row([Kit.sized(Kit.label(e[0], 15), 70), Kit.grow(Kit.sized(bar, 200, 12)), Kit.sized(Kit.label("%d%%" % roundi(e[1] * 100), 15), 52)], 10))
	out.add_child(_choice("Lights", {"warm": "Warm", "bright": "Bright", "dim": "Dim"}, room.get("light", "warm"), "light", may_fly()))
	out.add_child(_choice("Cloth", {"ember": "Ember", "ocean": "Ocean", "forest": "Forest", "dusk": "Dusk"}, room.get("cloth", "ember"), "cloth", may_fly()))
	var who := {}
	for i in GUESTS.size(): who[i] = GUESTS[i]
	out.add_child(_choice("Who may come in", who, int(room.get("guests", 1)), "guests", s.owner == c.my_id))

func _choice(title: String, of: Dictionary, now: Variant, what: String, may: bool) -> Control:
	var r := Kit.row([], 6)
	for k in of:
		var b := Kit.button(of[k], func(): Net.act("deck", [what, k]), k == now)
		b.disabled = not may and k != now
		r.add_child(b)
	return Kit.col([Kit.label(title, 14, Kit.DIM), r], 4)

func place() -> String: ## where the ship is, in words
	if c.view.body < 0: return "In space near " + Space.nearest(c.player.pos()).name
	return Data.planets[c.view.body].name
