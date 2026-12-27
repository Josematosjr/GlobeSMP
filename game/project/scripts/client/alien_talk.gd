class_name AlienTalk
extends Control
## Talking to one of the regulars: their name, their words, and what the player may ask. Keys 1 to 9 choose, Esc or F ends it.

const WIDE := 470.0
const LEFT := 0.3 ## how far the view turns past the person, so that they stand beside the words
var part ## part_aliens.gd
var who ## its Body
var card: Dictionary
var line: Label
var knows := Kit.label("", 13, Kit.GOOD)
var day := 0
var _told := 0
var list: VBoxContainer
var foot: KeyText
var picks: Array[Callable] = []
var asked := {}
var speaks := 0.0 ## seconds of talking left
var _letters := 0.0
var _blip := 0.0
var _began := 0.0

func start(p, body, first: bool) -> void:
	part = p
	who = body
	card = who.who.card
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Kit.panel(22)
	line = Kit.label("", 18, Kit.TEXT, true)
	line.custom_minimum_size = Vector2(WIDE, 78)
	line.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	list = Kit.col([], 6)
	box.add_child(Kit.col([Kit.row([Kit.head(card.name, 22, Kit.WARM), Kit.label(card.title, 15, Kit.DIM), knows, Kit.space(), Kit.keys("[key:Esc] Goodbye", 14, Kit.DIM)], 12), line, list], 12))
	add_child(box)
	box.anchor_left = 0.52 # beside whoever speaks, see _process
	box.anchor_right = 0.52
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.pivot_offset = Vector2(0, 160)
	box.scale = Vector2(0.92, 0.92)
	box.modulate.a = 0.0
	var tw := box.create_tween().set_parallel()
	tw.tween_property(box, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 1.0, 0.12)
	part.c.show_menu(self)
	day = int(Time.get_unix_time_from_system() / 86400)
	var k: Dictionary = part.known.get(card.id, {})
	var l := Gossip.level(k)
	knows.text = Gossip.level_name(l)
	var again := Gossip.hello(card.id, k, part.c.opt.name, day) # they remember
	say(again if again != "" else card.hello[0] if first else card.hello[randi() % card.hello.size()])
	_ask()

## A friend had something put aside.
func gift(item: String) -> void:
	say(line.text + " " + Gossip.data().gift[posmod(hash(card.id + item), 3)].format({"thing": Data.item_name(item).to_lower()}))
	part.c.sfx.play("chime", -8.0, 1.1)

func say(text: String) -> void:
	line.text = text
	line.visible_characters = 0
	_letters = 0.0
	speaks = text.length() / 42.0

## What the body does meanwhile.
func move(doing: String) -> String:
	if doing in ["sit", "cafe"]: return "sit_talk" if speaks > 0.0 else "sit_nod"
	if doing == "lotus": return "lotus"
	if _began < 1.4 and speaks > 0.0: return "welcome" if doing in ["sell", "greet"] else "wave"
	return ("explain" if line.text.length() % 2 else "talk") if speaks > 0.0 else "listen"

var _plain := true
func _options(o: Array) -> void: ## [[text, what happens, stands out], ...]
	Kit.clear(list)
	picks.clear()
	for q in o: _option(q)
func _option(q: Array) -> void:
	picks.append(q[1])
	var b := Kit.button("%d   %s" % [picks.size(), q[0]], q[1], q.size() > 2 and q[2])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(WIDE, 38)
	b.focus_mode = Control.FOCUS_NONE
	list.add_child(b)

func _ask() -> void:
	_plain = true
	var o := []
	var more := [] # what other parts of the game have to say here; a line with a fourth value wants an answer before anything else
	for q in part.c.parts: for l in q.ask(part.info(who.who)): more.append([l[0], _more.bind(l[1])] + l.slice(2))
	if more.any(func(l): return l.size() > 3): return _options(more.filter(func(l): return l.size() > 3) + [["Goodbye.", close]])
	match card.get("does", ""):
		"trade": o.append(["Show me what you buy and sell.", _trade, true])
		"clothes", "accessories": if _shop(): o.append(["Let me try something on.", func(): var s = _shop(); var kind: String = card.does; close(); s.shop(kind), true])
		"bounty": if part.c.part("bounty"): o.append(["I want to put a price on somebody.", func(): var q = part.c.part("bounty"); close(); q.open(), true])
		"shop": o.append([{"barber": "Can you do my hair?", "tavern": "What have you got tonight?", "tailor": "Show me your cloth and clothes."}.get(card.get("shop", ""), "What do you buy and sell?"), _trade, true])
		"way": o.append(["Which way is...", _places, true])
		"around": o.append(["What is worth seeing around here?", _around, true])
		"dance": o.append(["Play something loud!", _loud, true])
	o.append_array(more)
	for i in card.ask.size(): if not asked.has(i): o.append([card.ask[i][0], _answer.bind(i)])
	if not asked.has("how"): o.append(["How are things?", _how])
	if _told < 2: o.append(["What should I know about this place?" if _told == 0 else "Anything else?", _news])
	if not asked.has("story") and Gossip.story(who.who.where) != "" and card.get("job", who.who.job) in ["tavern", "scholar", "guide", "barber", "baker", "fisher", "miner"] or who.who.where == AlienRound.STATION and not asked.has("story") and card.get("does", "") in ["way", "shop"]: o.append(["What happened here, long ago?", _story])
	o.append(["Goodbye.", close])
	_options(o)

## Something came of what was said: the lines are looked at again, unless the player is picking a place or a friend.
func go_on() -> void: if _plain: _ask()
## A line that another part of the game added. What it returns is said.
func _more(f: Callable) -> void:
	var text = f.call()
	if part == null: return
	if text is String and text != "": say(text)
	_ask()

func _answer(i: int) -> void:
	asked[i] = true
	say(card.ask[i][1])
	_ask()

func _how() -> void:
	asked.how = true
	var t := Gossip.tie(card.id)
	say(Gossip.how(card.id, day) + (" " + t[1] if t.size() else ""))
	_ask()
	if t.is_empty(): return
	var other := Gossip.person(t[0])
	var b: AlienRound = null
	for a in part.people: if a.id == t[0]: b = a
	if b == null or b.doing() == "home": return
	var at: Dictionary = part.info(b)
	picks.pop_back() # goodbye stays last
	var bye: Node = list.get_child(-1)
	list.remove_child(bye)
	bye.queue_free()
	_option(["Where do I find %s?" % other.name, func(): part.point_at(other.name, [at.pos.x, at.pos.y + 2.0, at.pos.z]); say("Over there. Say hello from me."); _ask()])
	_option(["Goodbye.", close])

## What they heard today: who needs what, where to go, what to look out for.
func _news() -> void:
	var at: Dictionary = part.info(who.who)
	var all := Gossip.news(card.id, at.b, Vector2(at.pos.x, at.pos.z), day)
	if _told < all.size():
		var n: Array = all[_told]
		say(n[0])
		if n.size() > 1: part.point_at(n[1], [n[2], at.pos.y + 10.0, n[3]])
	_told += 1
	_ask()

func _story() -> void:
	asked.story = true
	say(Gossip.story(who.who.where))
	_ask()

func _trade() -> void:
	var i: int = who.who.i
	close()
	Net.act("aliens_trade", [i, who.who.where])

func _shop() -> Node: ## the wardrobe part, if this version has it
	var w: Node = part.c.get_node_or_null("part_wardrobe")
	return w if w and w.has_method("shop") else null

func _loud() -> void:
	say("You heard them! One, two, three, four!")
	part.cheer()

func _places() -> void:
	say("Where do you want to go? I will show you the way.")
	var o := []
	for id in ["concourse", "market", "promenade", "deck", "atrium", "transit", "workshops"]:
		var p := Station.place(id)
		o.append([p.name, func(): _show(id)])
	o.append(["Never mind.", func(): say("Ask any time."); _ask()])
	_plain = false
	_options(o)

## A guide in a town: the shops, and the closest places outside.
func _around() -> void:
	var at: Dictionary = part.info(who.who)
	var p: Dictionary = Data.planets[at.b]
	var list := []
	for q in Data.places[p.id]:
		if q.id == at.where or Data.places_off.has(q.id): continue
		var d := Vector2(Space.wrap_dx(p, q.x - at.pos.x), q.z - at.pos.z)
		list.append([d.length(), q, d])
	list.sort_custom(func(x, y): return x[0] < y[0])
	say("Plenty, if you like walking. Pick one and I will show you the way.")
	var o := []
	for l in list.slice(0, 4):
		var d: Vector2 = l[2]
		var side: String = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"][posmod(roundi(atan2(d.y, d.x) / (PI / 4)), 8)]
		o.append(["%s, %s %s" % [l[1].name, Ui.dist_text(l[0]), side], func():
			part.point_at(l[1].name, [float(l[1].x), at.pos.y + 10.0, float(l[1].z)])
			say("%s. %s" % [l[1].name, l[1].text if str(l[1].get("text", "")) != "" else "You will know it when you see it."])
			_ask()])
	o.append(["Never mind.", func(): say("Ask any time."); _ask()])
	_plain = false
	_options(o)

func _show(id: String) -> void:
	part.point_to(id)
	var far: float = Vector3(Station.place(id).pos[0], 0, Station.place(id).pos[2]).distance_to(Vector3(who.who.pos.x, 0, who.who.pos.z))
	say(Station.place(id).name + "? " + ("That way, a long walk around the ring. A transit gate takes you there in one step." if far > 130.0 else "That way, not far. Just follow the sign I gave you."))
	_ask()

func close() -> void:
	if part == null: return
	var p = part
	part = null
	p.ended(who)
	if p.c.menu == self: p.c.show_menu(null)
	else: queue_free()

func _process(dt: float) -> void:
	if part == null: return
	if not is_instance_valid(who.node): return close()
	_began += dt
	if _began < 0.7: # the view turns to them, softly
		var p = part.c.player
		var to: Vector3 = who.node.position + Vector3(0, 1.45 * who.node.scale.x, 0) - part.c.view.cam.position
		var k := 1.0 - exp(-9.0 * dt)
		p.yaw = lerp_angle(p.yaw, atan2(-to.x, -to.z) - LEFT, k)
		p.pitch = lerpf(p.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6), k)
	speaks = maxf(0.0, speaks - dt)
	if line.visible_characters >= 0:
		_letters += dt * 42.0
		line.visible_characters = int(_letters)
		_blip -= dt
		if _blip <= 0.0:
			_blip = 0.085
			part.c.sfx.play("pop", -19.0, (0.6 + (who.who.i * 37 % 50) * 0.01) * randf_range(0.85, 1.2))
		if _letters >= line.text.length(): line.visible_characters = -1
	var far: float = part.c.player.l.distance_to(who.node.position)
	if part.c.menu != self or part.c.state != "play" or far > 11.0: close()

func _input(e: InputEvent) -> void:
	if part == null or not e is InputEventKey or not e.pressed or e.echo: return
	var k: Key = e.physical_keycode if e.physical_keycode else e.keycode
	if k in [KEY_ESCAPE, KEY_F, KEY_E]:
		get_viewport().set_input_as_handled()
		close()
	elif k >= KEY_1 and k <= KEY_9 and k - KEY_1 < picks.size():
		get_viewport().set_input_as_handled()
		picks[k - KEY_1].call()
