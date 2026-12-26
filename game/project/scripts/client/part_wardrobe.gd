extends ClientPart
## Wardrobes and clothes shops on the player's side. The screen: closet.gd. The server decides: server/part_wardrobe.gd.

var state := {"own": [], "base": PackedByteArray()}
var closet: Closet
var spot := {} ## the wardrobe that was asked for
var want := "" ## the shop that was asked for
var stand := {} ## the counter one stands at
var fitting := false ## in front of the wardrobe of a shop
var look_at := 0.0

func reset() -> void:
	spot = {}
	want = ""
	stand = {}
	fitting = false
	closet = null
	state = {"own": [], "base": PackedByteArray()}

func use(t: Dictionary, _it: Dictionary) -> bool:
	if not t.has("x") or c.player.crouching() or not Pieces.of(t.id).get("dress", false): return false
	c.player.use_wait = 0.4
	c.player.hand_swing = 0.7
	spot = t
	want = ""
	Net.act("wardrobe_open", [t.x, t.y, t.z])
	return true

func says(t: Dictionary, _it: Dictionary) -> String:
	if t.has("id") and Pieces.of(t.id).get("dress", false): return "[key:RMB] Change clothes"
	if fitting: return "[key:F] Change clothes"
	return "" if stand.is_empty() else "[key:F] See %s" % str(Wear.shop().kinds[stand.kind].name).to_lower()

func step(dt: float) -> void:
	look_at -= dt
	if look_at > 0: return
	look_at = 0.2
	var on_foot: bool = c.player.veh == ""
	fitting = on_foot and Wear.at_wardrobe(c.view.body, c.player.pos())
	stand = Wear.counter(c.view.body, c.player.pos()) if on_foot else {}

func key(k: Key) -> bool:
	if k != KEY_F or (stand.is_empty() and not fitting) or c.player.veh != "": return false
	shop("wardrobe" if fitting else stand.kind)
	return true

## The clothes of the shop the player deals with, see part_trade.gd.
func service(_stand: Trade.Stand, what: String) -> bool:
	if what != "fitting": return false
	shop("stand")
	return true

## Opens a shop, "clothes" or "accessories". Also for the sellers of the aliens part.
func shop(kind: String) -> void:
	want = kind
	Net.act("wardrobe_mine", [])

func msg(kind: String, d: Variant) -> bool:
	if kind != "wardrobe": return false
	state = d
	if closet and is_instance_valid(closet) and c.menu == closet:
		if closet.goods != "" and closet.trying in state.own and closet.trying not in closet.own: c.sfx.play("craft", -4)
		closet.owned(state.own)
	elif c.state != "play" or (c.menu != null and want != "stand"): pass
	elif want != "":
		_show("" if want == "wardrobe" else want, false)
		want = ""
	elif not spot.is_empty(): _show("", Pieces.of(spot.id).get("use", "") == "chest")
	return true

func _show(kind: String, storage: bool) -> void:
	closet = Closet.new()
	closet.open(c, kind, state, storage, c.part("trade").stand if kind == "stand" else null)
	c.show_menu(closet)
	closet.wear.connect(func(list): Net.act("wardrobe_wear", [list]); c.sfx.play("soft", -4, 0.9); _close())
	closet.buy.connect(func(q): Net.act("trade_serve", ["fitting", [q]]) if kind == "stand" else Net.act("wardrobe_buy", [kind, q]))
	closet.storage.connect(func():
		var t := spot
		_close()
		Net.act("use", [t.x, t.y, t.z]))

func _close() -> void:
	var back := closet != null and closet.stand != null
	if closet and c.menu == closet: c.show_menu(null)
	if back: c.part("trade").show_shop()
	closet = null
	spot = {}

func _input(e: InputEvent) -> void:
	if not closet or not is_instance_valid(closet) or c.menu != closet or not e is InputEventKey or not e.pressed or e.echo: return
	if (e.physical_keycode if e.physical_keycode else e.keycode) not in [KEY_ESCAPE, KEY_E]: return
	_close()
	get_viewport().set_input_as_handled()
