extends ClientPart
## Shows furniture that moves (server/part_cozy.gd says when) and the books one can read. While something moves, the land
## shows the "on" way of the piece, which is only what stands still, and the rest is a thing of its own, as with the lid of
## a chest in part_home.gd. How far a chair has swung follows from the time of the world, so everybody sees the same.

const STAYS := 5.0 ## seconds without a word from the server until a chair stands still again
const SWINGS := {"hanging_chair": [0.12, 3.3], "rocking_chair": [0.11, 2.7]} ## how far, and seconds there and back
const SQUISH := 0.6
const FEAST := 13.0

var live := {} ## Vector3i -> {"b", "of", "kind", "nodes", "t": since it began, "left": how long it goes on, "k": 0 to 1 how much it moves, "wait"}
var book := 0
var shelf: Array = [] ## the books of the stack somebody reads
var books: Array = []

func reset() -> void:
	for at in live: for n in live[at].nodes: n.queue_free()
	live.clear()

func use(t: Dictionary, _it: Dictionary) -> bool:
	if not t.has("x") or c.player.crouching(): return false
	var what: String = Data.blocks[t.id].get("use", "")
	if what not in ["read", "fish", "plush"]: return false
	c.player.use_wait = 0.4
	c.player.hand_swing = 0.7
	if what == "read": _open(Vector3i(t.x, t.y, t.z))
	else: Net.act("use", [t.x, t.y, t.z])
	return true

func msg(kind: String, d: Variant) -> bool:
	if kind != "cozy": return false
	var at := Vector3i(d[1], d[2], d[3])
	if d[0] != c.view.body: return true
	if d[4] == 0:
		if live.has(at): live[at].left = 0.0
		return true
	if live.has(at): _again(live[at])
	else: _begin(at)
	return true

func _again(m: Dictionary) -> void:
	match m.kind:
		"plush":
			m.t = 0.0
			m.left = SQUISH
			_squeak(m)
		"fish": m.left = FEAST # and they stay where they are
		_: m.left = STAYS

func _begin(at: Vector3i) -> void:
	var w: GlobeWorld = c.view.here()
	if w == null: return
	var id := maxi(0, w.get_block(at.x, at.y, at.z))
	var b := Pieces.of(id)
	if not b.has("live"): return
	var m := {"b": c.view.body, "of": b.get("of", b.id), "at": at, "kind": b.live, "nodes": [], "t": 0.0, "k": 0.0, "wait": 0, "puff": 0.0, "hum": 0.0, "left": STAYS, "turn": b.get("turn", 0), "pivot": Vector3.ZERO}
	if b.has("pivot"): m.pivot = Vector3(b.pivot[0], b.pivot[1], b.pivot[2]) / 16.0
	for n in {"fish": ["aquarium_fish@0", "aquarium_fish@1", "aquarium_fish@2"], "soak": []}.get(b.live, [b.get("moves", "")]):
		var node := MeshInstance3D.new()
		node.mesh = Models.mesh(id, 0, w.light_near(at.x, at.y, at.z), n)
		node.material_override = c.view.mats[4]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		m.nodes.append(node)
	live[at] = m
	_again(m)
	if m.kind == "fish": c.view.bits.pop(_near(m, Vector3(0, 0.78, 0.36)), Color("#e8a24a"), 5, "nibble")

func step(dt: float) -> void: for at in live.keys(): if _move(live[at], minf(dt, 0.05)): live.erase(at)

## Moves one piece along. True: it stands still again and the land shows it.
func _move(m: Dictionary, dt: float) -> bool:
	var w: GlobeWorld = c.view.here()
	var at: Vector3i = m.at
	var now := 0 if w == null or c.view.body != m.b else maxi(0, w.get_block(at.x, at.y, at.z))
	if now == 0 or Data.base(now) != m.of: # broken, or far away
		for n in m.nodes: n.queue_free()
		return true
	m.t += dt
	m.left -= dt
	m.k = move_toward(m.k, 1.0 if m.left > 0.0 else 0.0, dt / (1.6 if m.kind == "sway" else 1.0))
	var over: bool = m.left <= 0.0 and (m.k <= 0.0 or m.kind == "plush")
	if m.kind == "soak":
		if not over: _bubble(m, dt)
		return over
	var want := Pieces.with(now, 0 if over else 1)
	if now != want: w.remote_block(at.x, at.y, at.z, want)
	if over:
		m.wait += 1
		if m.wait > 5: # the land around it is drawn again
			for n in m.nodes: n.queue_free()
			return true
	else: m.wait = 0
	var mid := Vector3(0.5, 0, 0.5)
	var base := Transform3D(Basis(Vector3.UP, m.turn * PI / 2), c.view.loc([float(at.x), float(at.y), float(at.z)]) + mid)
	match m.kind:
		"sway":
			var a := _angle(m)
			var roll := Vector3(0, 0, m.pivot.y * a) if m.of == "rocking_chair" else Vector3.ZERO
			m.nodes[0].transform = base * Transform3D(Basis(Vector3.RIGHT, a), m.pivot - mid + roll) * Transform3D(Basis(), -m.pivot)
			if m.of == "rocking_chair" and m.k > 0.5:
				m.hum -= dt
				if m.hum <= 0.0:
					m.hum = SWINGS[m.of][1]
					_sound(m, "creak", -26.0, 1.5)
		"plush":
			var k := exp(-m.t * 7.0) * cos(m.t * 21.0) * 0.42 if not over else 0.0
			m.nodes[0].transform = base * Transform3D(Basis.from_scale(Vector3(1.0 + k * 0.55, 1.0 - k, 1.0 + k * 0.55)), Vector3.ZERO) * Transform3D(Basis(), -mid)
		"fish": for i in 3: m.nodes[i].transform = base * _swim(m, i) * Transform3D(Basis(), -mid)
	return false

func _angle(m: Dictionary) -> float: return sin(c.view.time * TAU / SWINGS[m.of][1]) * SWINGS[m.of][0] * smoothstep(0.0, 1.0, m.k)

## How far the chair at this place has carried somebody whose hips would be here if it stood still.
func swing(at: Vector3i, hips: Vector3) -> Vector3:
	if not live.has(at) or not SWINGS.has(live[at].of): return Vector3.ZERO
	var m: Dictionary = live[at]
	var mid := Vector3(0.5, 0, 0.5)
	var turn := Basis(Vector3.UP, m.turn * PI / 2)
	var a := _angle(m)
	var arm: Vector3 = hips - (c.view.loc([float(at.x), float(at.y), float(at.z)]) + mid + turn * (m.pivot - mid))
	return Basis(turn * Vector3.RIGHT, a) * arm - arm + (turn * Vector3(0, 0, m.pivot.y * a) if m.of == "rocking_chair" else Vector3.ZERO)

## A place on the piece, in blocks from the middle of its floor, where the view has it.
func _near(m: Dictionary, o: Vector3) -> Vector3: return c.view.loc([m.at.x + 0.5, float(m.at.y), m.at.z + 0.5]) + Basis(Vector3.UP, m.turn * PI / 2) * o

func _sound(m: Dictionary, what: String, loud: float, pitch: float) -> void:
	var far := _near(m, Vector3(0, 0.5, 0)).distance_to(c.view.cam.position)
	if far < 16.0: c.sfx.play(what, loud - far * 1.1, pitch)

func _squeak(m: Dictionary) -> void: _sound(m, "squeak", -6.0, {"plush_bear": 0.7, "plush_whale": 0.55, "plush_visitor": 1.35, "plush_penguin": 1.15}.get(m.of, 1.0))

# ---------------------------------------------------------------- fish and bubbles
const HOMES := [Vector2(-4, 8), Vector2(2.6, 10), Vector2(3.6, 6.4)] ## where they are painted while nobody feeds them, see "aquarium" in models_home.gd
func _swim(m: Dictionary, i: int) -> Transform3D:
	var k := smoothstep(0.0, 1.0, m.k)
	var hungry := smoothstep(0.8, 2.0, m.t) * smoothstep(0.0, 3.0, m.left)
	var u: float = m.t * (1.5 + 0.35 * i) + i * 2.1
	var to := Vector2(sin(u) * 4.6, lerpf(HOMES[i].y, 11.2 - i * 0.7, hungry) + sin(u * 2.3) * 0.5)
	var p: Vector2 = HOMES[i].lerp(to, k)
	var way := cos(u) * k # which way it swims, and it turns around quickly
	return Transform3D(Basis(Vector3.UP, PI * smoothstep(-0.12, 0.12, way) if k > 0.3 else 0.0), Vector3(p.x, p.y, 5.75) / 16.0)

func _bubble(m: Dictionary, dt: float) -> void:
	m.puff -= dt
	m.hum -= dt
	var far := _near(m, Vector3(0.5, 0.7, 0.5)).distance_to(c.view.cam.position)
	if m.puff <= 0.0 and far < 28.0:
		m.puff = 0.2
		var o := _near(m, Vector3(0.5 + randf_range(-0.7, 0.7), 0.7, 0.5 + randf_range(-0.7, 0.7)))
		if o.distance_to(c.view.cam.position) > 1.0: c.view.bits.pop(o, Color("#f4fbff"), 1, "steam") # not right in front of the own eyes
		if randf() < 0.6: c.view.bits.pop(o + Vector3(0.1, -0.02, 0.1), Color("#dff8ff"), 3, "nibble")
	if m.hum <= 0.0:
		m.hum = 0.42
		_sound(m, "bubble", -15.0, randf_range(0.7, 1.1))

# ---------------------------------------------------------------- books
func screens() -> Dictionary: return {"cozy_book": {"draw": _draw_book}}

## Every stack has three books of its own, always the same ones.
func _open(at: Vector3i) -> void:
	if books.is_empty(): books = Data.read_json("books").books
	var first := posmod(at.x * 7 + at.y * 3 + at.z * 13, books.size())
	shelf = [books[first], books[(first + 5) % books.size()], books[(first + 9) % books.size()]]
	book = 0
	c.sfx.play("page", -8, 1.0)
	c.ui.open("cozy_book")

func _turn_to(i: int) -> void:
	book = posmod(i, shelf.size())
	c.sfx.play("page", -8, 1.15)
	c.ui.open("cozy_book")

func _draw_book() -> void:
	if shelf.is_empty(): return
	var b: Dictionary = shelf[book]
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Kit.box(Color("#f1e4c6"), 3, 26, Color("#b99f70")))
	var text := Kit.label(b.text, 18, Color("#3b2c20"), true)
	text.custom_minimum_size = Vector2(540, 230)
	text.add_theme_constant_override("line_spacing", 7)
	paper.add_child(text)
	var p := Kit.panel()
	p.add_child(Kit.col([Kit.head(b.title, 22), Kit.label(b.by, 14, Kit.DIM), paper,
		Kit.row([Kit.button("Previous book", func(): _turn_to(book - 1)), Kit.button("Next book", func(): _turn_to(book + 1)), Kit.label("%d of %d" % [book + 1, shelf.size()], 14, Kit.DIM), Kit.grow(Kit.space()), Kit.button("Put it back", func(): c.ui.close(), true)])], 12))
	c.ui.center(p)
