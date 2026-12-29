class_name OrbitDeck
extends MultiMeshInstance3D
## The cards of one table as things in the world, all in one draw call. Every card has a place it wants to be in and
## glides there. The faces are painted once by orbit_card.gd into one picture that all tables share.

const CELL := Vector2i(160, 232)
const ROW := 8
const SIZE := Vector2(0.2, 0.29) ## blocks
const SHADER := "shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cells;
varying flat vec4 how;
void vertex() { how = INSTANCE_CUSTOM; }
void fragment() {
	float n = FRONT_FACING ? how.x : 54.0;
	vec2 uv = FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y);
	vec4 a = texture(art, (vec2(mod(n, 8.0), floor(n / 8.0)) + clamp(uv, 0.004, 0.996)) / cells);
	if (a.a < 0.5) discard;
	vec2 e = min(uv, 1.0 - uv);
	float rim = 1.0 - smoothstep(0.0, 0.07, min(e.x, e.y * 1.45));
	vec3 c = mix(a.rgb * (1.0 - how.z), vec3(0.2, 0.75, 1.0), rim * how.y);
	ALBEDO = c * 0.6;
	EMISSION = c * how.w + vec3(0.1, 0.6, 1.0) * rim * how.y;
	ROUGHNESS = 0.8;
}"
static var _art: ImageTexture
static var _mat: ShaderMaterial
static var _index := {}
const SIGNS := ["skip", "way", "world0", "world1", "world2", "world3", "ready", "wait"] ## small pictures behind the cards in the same picture
const FIRST := 55 ## the cell of the first of them

var cards := {} ## key -> {"card", "from", "to": Transform3D, "t", "arc", "glow", "dim", "lit"}
var moving := true

func _ready() -> void:
	var q := QuadMesh.new()
	q.size = SIZE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = 160
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	if _mat == null: _paint()
	material_override = _mat

## All faces and the back, once for the whole session.
func _paint() -> void:
	var all := []
	for card in Orbit.full(): if card not in all: all.append(card)
	for i in all.size(): _index[all[i]] = i
	var rows := ceili((FIRST + SIGNS.size()) / float(ROW))
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	_mat.set_shader_parameter("cells", Vector2(ROW, rows))
	if DisplayServer.get_name() == "headless": return
	var v := SubViewport.new()
	v.size = Vector2i(ROW, rows) * CELL
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var on := Control.new()
	on.draw.connect(func():
		for i in all.size() + 1: OrbitCard.draw(on, (Vector2(i % ROW, i / ROW) + Vector2(0.5, 0.5)) * Vector2(CELL), CELL.x / OrbitCard.SIZE.x * 0.985, all[i] if i < all.size() else -1, 0.0)
		on.draw_set_transform(Vector2.ZERO)
		for i in SIGNS.size(): OrbitCard.icon(on, SIGNS[i], (Vector2((FIRST + i) % ROW, (FIRST + i) / ROW) + Vector2(0.5, 0.5)) * Vector2(CELL), 60.0))
	v.add_child(on)
	get_tree().root.add_child(v)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.generate_mipmaps()
	_art = ImageTexture.create_from_image(im)
	_mat.set_shader_parameter("art", _art)
	v.queue_free()

## Puts one of the small pictures on a sprite, this many blocks high.
static func picture(on: Sprite3D, what: String, size: float) -> void:
	var i := FIRST + SIGNS.find(what)
	on.texture = _art # is there as soon as the cards are painted
	on.region_rect = Rect2(Vector2(i % ROW, i / ROW) * Vector2(CELL) + Vector2(0, (CELL.y - CELL.x) / 2.0), Vector2.ONE * CELL.x)
	on.pixel_size = size / CELL.x

## This card wants to be there. A new one starts at `from`, or stands there at once. One that sticks hangs on the camera:
## it follows `to` without gliding, except on its first way there.
func put(key: String, card: int, to: Transform3D, how := {}) -> void:
	var q: Dictionary = cards.get(key, {})
	if q.is_empty():
		q = {"now": how.get("from", to), "from": how.get("from", to), "to": to, "t": -float(how.get("wait", 0.0)), "arc": float(how.get("arc", 0.0)), "glow": 0.0}
		cards[key] = q
		if how.get("stick", false) and not how.has("from"): q.t = 1.0
	elif how.get("stick", false): q.to = to
	elif not q.to.is_equal_approx(to):
		q.from = q.now
		q.to = to
		q.t = -float(how.get("wait", 0.0))
		q.arc = float(how.get("arc", 0.0))
	q.card = card
	q.shine = float(how.get("glow", 0.0))
	q.dim = float(how.get("dim", 0.0))
	q.lit = float(how.get("lit", 0.42))
	q.speed = float(how.get("speed", 2.6))
	q.stick = how.get("stick", false)
	moving = true

func drop(key: String) -> void:
	cards.erase(key)
	moving = true
## Lets a card lie higher or lower without disturbing its flight.
func lift(key: String, y: float) -> void:
	var by: float = y - cards[key].to.origin.y
	if absf(by) < 0.00001: return
	cards[key].to.origin.y += by
	cards[key].from.origin.y += by
	moving = true
func rest(key: String) -> float: return maxf(0.0, 1.0 - cards[key].t) / cards[key].get("speed", 2.6) if cards.has(key) else 0.0 ## seconds until it is there
func where(key: String) -> Transform3D: return cards[key].now if cards.has(key) else Transform3D()

func step(dt: float) -> void:
	if not moving: return
	moving = false
	var i := 0
	for k in cards:
		var q: Dictionary = cards[k]
		if q.t < 1.0:
			q.t = minf(1.0, q.t + dt * q.speed)
			moving = true
		var e := smoothstep(0.0, 1.0, clampf(q.t, 0.0, 1.0))
		q.now = q.from.interpolate_with(q.to, e)
		q.now.origin.y += sin(e * PI) * q.arc
		if absf(q.glow - q.shine) > 0.01:
			q.glow = move_toward(q.glow, q.shine, dt * 5.0)
			moving = true
		if i < multimesh.instance_count:
			multimesh.set_instance_transform(i, q.now)
			multimesh.set_instance_custom_data(i, Color(_index.get(q.card, 54), q.glow, q.dim, q.lit))
			i += 1
	multimesh.visible_instance_count = i
