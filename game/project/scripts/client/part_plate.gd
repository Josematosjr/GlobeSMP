extends ClientPart
## The plate over people's heads (emblem, name, title such as "Explorer Lv. 4") and the profile, key I. A plate is one
## small picture that is painted again only when something on it changes, so each costs a single draw. The nearest people
## get one, everybody else keeps the plain name. What is on it comes with the card: name, tag, "rep" [path, level] and
## "nation", whose emblem scripts/crest.gd paints.

const MOST := [8, 12, 20, 30] ## plates at once and how far, by graphics level
const FAR := [24.0, 32.0, 48.0, 64.0]
const SIZE := Vector2i(560, 120)
var plates := {} ## peer -> {"node", "for": what it was painted from}
var stage: SubViewport
var painting := false
var look_at := 0.0
var who := {} ## the profile that is open

func setup() -> void:
	Repute.start()
	stage = SubViewport.new()
	stage.size = SIZE
	stage.transparent_bg = true
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)

func reset() -> void:
	for k in plates.keys(): _off(k)
	who = {}

func screens() -> Dictionary: return {"profile": {"draw": _draw_profile, "key": KEY_I, "tab": ["star", "Profile", "I"]}}

func msg(kind: String, d: Variant) -> bool:
	if kind != "profile": return false
	who = d
	if c.ui.name_ == "profile" and c.ui.refresh.is_valid(): c.ui.refresh.call()
	return true

# ------------------------------------------------------------------ over the heads
func _off(peer: int) -> void:
	if is_instance_valid(plates[peer].node): plates[peer].node.queue_free()
	plates.erase(peer)

func step(dt: float) -> void:
	look_at -= dt
	if look_at > 0: return
	look_at = 0.25
	var level := clampi(int(c.opt.level), 0, 3)
	var near := []
	for peer in c.ents.people:
		var p: Dictionary = c.ents.people[peer]
		if not p.has("card") or not p.node.is_visible_in_tree(): continue
		var far: float = p.node.global_position.distance_to(c.view.cam.global_position)
		if far < FAR[level]: near.append([far, peer])
	near.sort()
	near.resize(mini(near.size(), MOST[level]))
	var on := {}
	for n in near: on[n[1]] = true
	for peer in plates.keys(): if not c.ents.people.has(peer): _off(peer)
	for peer in c.ents.people:
		var p: Dictionary = c.ents.people[peer]
		var ready_: bool = plates.has(peer) and is_instance_valid(plates[peer].node)
		if ready_: plates[peer].node.visible = on.has(peer)
		p.label.visible = not (on.has(peer) and ready_)
		if on.has(peer) and not painting and (not ready_ or plates[peer]["for"] != _key(p.card)): _paint(peer, p)

func _key(k: Dictionary) -> String: return str([k.name, k.get("tag", ""), k.get("rep", []), k.get("title", []), _land(k).get("emblem", 0), _friend(k)])
func _land(k: Dictionary) -> Dictionary: return c.nations.get(k.get("nation", ""), {})
func _friend(k: Dictionary) -> bool: return c.friends.any(func(f): return f[0] == k.id and f[2] == "friend")

## Its picture. Also used on the profile.
func face(k: Dictionary) -> Control:
	var fame: Array = k.get("rep", [])
	var box := PanelContainer.new()
	var look := Kit.box(Color(0.02, 0.035, 0.09, 0.93), 9, 8, Color(0.3, 0.45, 0.78, 0.9))
	look.content_margin_left = 12
	look.content_margin_right = 16
	look.content_margin_top = 5
	look.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", look)
	var name_ := Kit.label(k.name, 26, c.FRIEND if _friend(k) else Color.WHITE)
	name_.add_theme_font_override("font", Kit.bold())
	var words := Kit.col([name_], -4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var under := []
	if k.get("tag", ""): under.append(Kit.label(k.tag, 18, Kit.DIM))
	if k.get("title", []): under.append(Kit.label(k.title[0], 19, Color(k.title[1]))) # instead of the badge
	elif fame: under.append(Kit.label(Repute.title(fame[0], fame[1]), 19, Color(Repute.paths[fame[0]].color)))
	if not under.is_empty(): words.add_child(Kit.row(under, 9))
	var sign_: Texture2D = null
	if _land(k): sign_ = Crest.tex_of(_land(k), 3)
	elif fame: sign_ = Glyph.tex(Repute.paths[fame[0]].icon)
	box.add_child(Kit.row(([Kit.icon(sign_, 46)] if sign_ else []) + [words], 11))
	return box

func _paint(peer: int, p: Dictionary) -> void:
	if not RenderingServer.render_loop_enabled or DisplayServer.get_name() == "headless": return
	painting = true
	var made_for := _key(p.card)
	var box := face(p.card)
	box.theme = Kit.theme()
	stage.add_child(box)
	await get_tree().process_frame # the text finds its size
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var im := stage.get_texture().get_image()
	var size := Vector2i(box.size).min(SIZE)
	box.queue_free()
	painting = false
	if im == null or im.is_empty() or size.x < 8 or not c.ents.people.has(peer): return
	im = im.get_region(Rect2i(Vector2i.ZERO, size))
	im.generate_mipmaps()
	if not plates.has(peer) or not is_instance_valid(plates[peer].node):
		var n := Sprite3D.new()
		n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		n.fixed_size = true
		n.no_depth_test = true
		n.render_priority = 30 # like the names, see ents.gd
		n.pixel_size = 0.00115
		n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.position.y = 2.15
		n.offset.y = size.y * 0.35
		p.node.add_child(n)
		plates[peer] = {"node": n}
	plates[peer].node.texture = ImageTexture.create_from_image(im)
	plates[peer]["for"] = made_for
	look_at = 0.0

# ------------------------------------------------------------------ the profile
func show_of(id: String) -> void:
	who = {"wait": id}
	c.ui.open("profile")
	who = {"wait": id}
	Net.act("profile", [id])

func _draw_profile() -> void:
	if not who.has("wait"): # opened with the key: oneself
		who = {"wait": ""}
		Net.act("profile", [""])
	var p := Kit.panel()
	var body := Kit.sized(Kit.col([], 12), 1050)
	p.add_child(body)
	c.ui.center(p)
	c.ui.refresh = func():
		Kit.clear(body)
		body.add_child(c.ui.title("Profile"))
		body.add_child(_profile() if who.has("facts") else Kit.sized(Kit.label("One moment...", 15, Kit.DIM), 0, 420))
		if who.has("facts"): who.erase("wait")
	c.ui.refresh.call()

func _profile() -> Control:
	var me: bool = who.id == c.my_id
	var card: Dictionary = c.ents.people.get(who.peer, {}).get("card", {}) if not me else {}
	var top := {"id": who.id, "name": who.name, "tag": "", "rep": who.show if who.show[1] > 0 else []}
	top.title = card.get("title", []) if not me else c.part("ways").title()
	top.nation = card.get("nation", "") if not me else c.my_nation().get("id", "")
	var left := Kit.col([Kit.sized(c.ui._portrait(card), 260, 290), face(top)], 10)
	left.add_child(Kit.label("Citizen of %s" % who.nation if who.nation else "Belongs to no nation", 14, Kit.DIM))
	if me: left.add_child(Kit.button("Choose the badge", func(): c.part("quests").tab = "rep"; c.ui.open("quests")))
	else:
		var state := ""
		for f in c.friends: if f[0] == who.id: state = f[2]
		left.add_child(Kit.row(c.ui._friend_buttons(who.id, state), 8))
	var facts := GridContainer.new()
	facts.columns = 3
	facts.add_theme_constant_override("h_separation", 8)
	facts.add_theme_constant_override("v_separation", 8)
	for f in who.facts:
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 9, Color(Kit.LINE, 0.4)))
		var words := Kit.col([Kit.label(str(f[2]), 18), Kit.label(f[1], 12, Kit.DIM)], -1)
		box.add_child(Kit.sized(Kit.row([Kit.icon(Glyph.tex(f[0] if Glyph.ART.has(f[0]) else "star"), 26), words], 11), 228))
		facts.add_child(box)
	var known := Kit.col([], 7)
	for k in Repute.paths:
		if int(who.rep.get(k, 0)) < 1: continue
		var q: Dictionary = Repute.paths[k]
		known.add_child(Kit.row([Kit.icon(Glyph.tex(q.icon), 24), Kit.sized(Kit.label(q.name, 15, Color(q.color)), 140), _steps(int(who.rep[k]), Color(q.color)), Kit.label("Lv. %d" % int(who.rep[k]), 14)], 11))
	if known.get_child_count() == 0: known.add_child(Kit.label("Not known for anything yet. Quests, discoveries, photographs and helping others change that.", 14, Kit.DIM, true))
	var right := Kit.col([Kit.head("What they have done" if not me else "What you have done", 14), facts, Kit.sized(Control.new(), 0, 4), Kit.head("Known as", 14), known], 9)
	return Kit.row([Kit.sized(left, 260), Kit.scroll(right, 768, 470)], 22)

func _steps(n: int, col: Color) -> Control: ## ten small marks
	var on := Control.new()
	on.custom_minimum_size = Vector2(248, 12)
	on.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	on.draw.connect(func(): for i in 10: on.draw_style_box(Kit.box(col if i < n else Color(1, 1, 1, 0.09), 2), Rect2(i * 25, 0, 21, 12)))
	return on
