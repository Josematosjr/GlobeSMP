class_name StationClient
extends CanvasLayer
## What a player sees and presses at the station: landing on a pad, storing the ship when all pads are taken,
## getting it back, and the transit gates. The server decides; this only asks and shows.

const FADE := 0.45
var c
var card := PanelContainer.new()
var line: KeyText
var sub: Label
var black := ColorRect.new()
var dark := 0.0 ## where the black screen is going, 0 or 1
var since := 0.0 ## seconds of black without an answer
var hold := 0.0
var offer := {} ## what F does now: {do, text, sub}
var look := 0.0
var menu: Control
var place := "" ## gate the player stands at

func _ready() -> void:
	c = get_parent()
	layer = 7
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card = Kit.panel(14)
	card.theme = Kit.theme()
	line = KeyText.make("", 19)
	line.align = HORIZONTAL_ALIGNMENT_CENTER
	line.custom_minimum_size.x = 330
	sub = Kit.label("", 14, Kit.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(Kit.col([line, sub], 4))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_bottom = -172
	card.visible = false
	add_child(black)
	Net.message.connect(_msg)
	c.player.flight.station_land = land

func _process(dt: float) -> void:
	_fade(dt)
	if c.state != "play":
		card.visible = false
		offer = {}
		if menu: close()
		if dark > 0 and c.state == "menu": dark = 0.0
		return
	_life()
	look -= dt
	if look <= 0.0:
		look = 0.12
		offer = _offer() if c.playing_hud() and c.ui.name_ == "" and dark == 0.0 else {}
		if not offer.is_empty():
			if line.text != offer.text: line.text = offer.text
			if sub.text != offer.sub: sub.text = offer.sub
			sub.visible = offer.sub != ""
			card.reset_size()
			var air: bool = c.player.veh != "" # beside the ship, not over it
			card.anchor_left = 0.82 if air else 0.5
			card.anchor_right = card.anchor_left
			card.anchor_top = 0.74 if air else 1.0
			card.anchor_bottom = card.anchor_top
			card.offset_bottom = 0.0 if air else -172.0
			card.offset_top = card.offset_bottom - card.size.y
			card.offset_left = -card.size.x / 2
			card.offset_right = card.size.x / 2
	card.visible = not offer.is_empty() and not c.hide_ui

## Tells the moving things of the station who is near and where ships are parked.
func _life() -> void:
	StationLife.people.clear()
	if not _here(): return
	var at: Array = c.player.pos()
	if c.player.veh == "": StationLife.people.append(Vector3(at[0], at[1], at[2]))
	for p in c.ents.people.values():
		if p.b == c.view.body and absf(p.pos[0] - at[0]) + absf(p.pos[2] - at[2]) < 60.0: StationLife.people.append(Vector3(p.pos[0], p.pos[1], p.pos[2]))
	var life: StationLife = c.view.station_proxy.life
	if life == null or Engine.get_process_frames() % 30: return
	if not life.greeted.is_connected(_greet): life.greeted.connect(_greet)
	var near := []
	for s in c.ents.ships.values():
		if s.b != c.view.body or s.pilot != 0 or not s.node.visible: continue
		var d := Vector3(s.pos[0] - at[0], s.pos[1] - at[1], s.pos[2] - at[2]).length()
		if d < 70.0: near.append([Vector3(s.pos[0], s.pos[1], s.pos[2]), Ships.radius(s.item), d])
	near.sort_custom(func(a, b): return a[2] < b[2])
	life.ships = near

func _greet(at: Vector3) -> void:
	var me: Array = c.player.pos()
	if at.distance_to(Vector3(me[0], me[1], me[2])) < 6.0: c.sfx.play("chime", -16, 1.9)

# ------------------------------------------------------------------ what can be done here
func _here() -> bool: return c.view.body >= 0 and Data.planets[c.view.body].kind == "station"

func _offer() -> Dictionary:
	place = ""
	if not _here(): return {}
	var p: Player = c.player
	if p.veh != "": return _air_offer(p)
	var at: Array = p.pos()
	for g in Station.data().gates:
		if absf(g.pos[1] - at[1]) < 3.0 and Vector2(g.pos[0] - at[0], g.pos[2] - at[2]).length() < 2.6:
			place = g.place
			return {"do": "gate", "text": "[key:F] Transit gate", "sub": "Step through to any part of the station"}
	if not Station.at_exit(at): return {}
	var s := _own()
	if s.is_empty(): return {}
	var where := "stored in the hangar" if s.get("stored", false) else ("on pad %02d" % (int(s.pad) + 1) if s.b == c.view.body and int(s.get("pad", -1)) >= 0 else "far away, a pilot will bring it")
	if s.pilot != 0: return {"do": "", "text": "Your %s is in the air" % Data.item_name(s.item), "sub": "Somebody is flying it"}
	return {"do": "launch", "text": "[key:F] Get your %s" % Data.item_name(s.item), "sub": "It is " + where + ". You start above the station."}

func _air_offer(p: Player) -> Dictionary:
	if not p.pilot or p.veh_info().get("kind", "") != "ship": return {}
	if p.flight.mode == Flight.LAND:
		return {"do": "", "text": "Landing on pad %02d" % (int(c.ents.ships[p.veh].get("pad", 0)) + 1), "sub": "The autopilot brings you down"}
	if p.flight.mode != Flight.FLY: return {}
	var t := _taken()
	var id := Station.free_pad(p.pos(), t)
	if id < 0: return {"do": "", "text": "[key:F] Store your ship in the hangar", "sub": "All %d landing pads are taken" % Station.pads().size()}
	var pad := Station.pad(id)
	return {"do": "", "text": "[key:F] Land on pad %02d" % (id + 1), "sub": "Dock %s, %d m away. %d of %d pads are free." % ["ABCDEFGHIJKL"[int(pad.pier)], Space.dist(pad.pos, p.pos()), Station.pads().size() - t.size(), Station.pads().size()], "pad": id}

func _taken() -> Dictionary:
	var out := {}
	for s in c.ents.ships.values(): if int(s.get("pad", -1)) >= 0 and s.id != c.player.veh: out[int(s.pad)] = true
	return out

func _own() -> Dictionary:
	var best: Dictionary = c.ents.ships.get(c.part("jobs").shift.get("ship", ""), {}) if c.part("jobs") else {} # on a shift: the taxi
	if best: return best
	for s in c.ents.ships.values():
		if s.owner == c.my_id and Ships.is_ship(s.item) and not s.has("lent") and (best.is_empty() or s.b == c.view.body): best = s
	return best

# ------------------------------------------------------------------ keys
## The pilot pressed F in the air.
func land() -> void:
	if dark > 0: return
	var id := Station.free_pad(c.player.pos(), _taken())
	if id < 0: _dark(["stow"])
	else: Net.act("station", ["dock", id])

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or c.state != "play": return
	var k: Key = e.physical_keycode if e.physical_keycode else e.keycode
	if menu and c.menu != menu: menu = null
	if menu:
		if k in [KEY_ESCAPE, KEY_F, KEY_E]:
			close()
			get_viewport().set_input_as_handled()
		return
	if dark > 0:
		get_viewport().set_input_as_handled()
		return
	if k != KEY_F or not c.playing() or c.player.veh != "": return
	match offer.get("do", ""):
		"gate": open_gate()
		"launch": _dark(["launch"])
		_: return
	get_viewport().set_input_as_handled()

## Fades to black first, then asks the server.
func _dark(what: Array) -> void:
	dark = 1.0
	since = 0.0
	offer = {}
	c.sfx.play("place", -4, 0.5)
	await get_tree().create_timer(FADE + 0.05).timeout
	Net.act("station", what)

func _fade(dt: float) -> void:
	if dark > 0:
		since += dt
		if hold > 0:
			hold -= dt
			if hold <= 0 or (hold < 2.4 and c.view.near_r > 90.0):
				hold = 0.0
				dark = 0.0
		elif since > 6.0: dark = 0.0 # no answer
	black.color.a = move_toward(black.color.a, dark, dt / (FADE if dark > 0 else 0.9))
	black.visible = black.color.a > 0

func _msg(k: String, d: Variant) -> void:
	if k != "station" or not d is Dictionary: return
	match d.k:
		"dock":
			c.ents.ships[c.player.veh].pad = int(d.pad)
			c.player.flight.dock(Station.pad(int(d.pad)), func(): Net.act("station", ["docked"]))
		"full": if dark == 0.0: c.ui.tip("Every landing pad was just taken. Press [key:F] to store your ship in the hangar.")
		"light": dark = 0.0
		"in":
			c.player.yaw = float(d.yaw)
			c.player.pitch = 0.0
			if d.text != "": c.ui.tip(d.text)
			if dark > 0: hold = 2.8 # until the blocks around are there
		"out": if dark > 0: hold = 2.8

# ------------------------------------------------------------------ transit
func open_gate() -> void:
	close()
	var info := Station.data()
	var big := GridContainer.new()
	big.columns = 2
	var docks := GridContainer.new()
	docks.columns = 6
	for g in [big, docks]:
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
	for id in info.places:
		var dock: bool = id.begins_with("dock")
		var b := Kit.button(info.places[id].name.trim_prefix("Dock ") if dock else info.places[id].name, func(): go(id), id == place)
		b.custom_minimum_size = Vector2(66 if dock else 218, 42)
		b.disabled = id == place
		(docks if dock else big).add_child(b)
	var p := Kit.panel(22)
	p.add_child(Kit.col([Kit.row([Kit.head("Transit", 22), Kit.space(), Kit.keys("[key:Esc] Close", 14, Kit.DIM)]), big, Kit.label("Docks", 15, Kit.DIM), docks], 12))
	menu = CenterContainer.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(p)
	offer = {}
	c.show_menu(menu)

func close() -> void:
	if menu == null: return
	if c.menu == menu: c.show_menu(null)
	menu = null

func go(id: String) -> void:
	close()
	_dark(["transit", id])
