class_name OrbitSigns
extends Node3D
## Shows on the table what a move of Orbit did: the cloth takes the colour of the world that counts, small arrows run the
## way the turn goes, and whoever is skipped or has to draw gets a sign at their place. orbit_board.gd owns one.
## read() and words() are plain functions, so the screen of whoever plays (game_orbit.gd) and the tests use the same.

const CLOTH := 0.84 ## radius of the cloth
const WAY := 0.71 ## and of the ring of arrows
const ARROWS := 14
const LONG := 1.9 ## seconds a sign stays
const SHADER := "shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled, depth_draw_never;
uniform vec3 now : source_color;
uniform vec3 was : source_color;
uniform float wave;
uniform vec2 from;
varying vec2 at;
void vertex() { at = VERTEX.xz; }
void fragment() {
	float r = length(at);
	float d = length(at - from);
	float reach = wave * 1.3;
	float front = smoothstep(0.16, 0.0, abs(d - reach)) * (1.0 - smoothstep(0.75, 1.0, wave));
	vec3 c = mix(was, now, step(d, reach));
	ALBEDO = c * 0.34;
	EMISSION = c * (0.1 + 0.08 * smoothstep(0.3, 0.84, r)) + (c + 0.25) * front * 0.7;
	ROUGHNESS = 1.0;
	ALPHA = 0.8 * (1.0 - smoothstep(0.82, 0.84, r));
}"

var board ## OrbitBoard
var cloth: ShaderMaterial
var arrows := MultiMesh.new()
var glow: StandardMaterial3D ## of the arrows
var globe := Sprite3D.new() ## the world that counts, over the pile
var due: Label3D ## cards that wait for whoever can't pass them on
var world := -1
var wave := 1.0
var way := 1.0 ## which way the turn goes, on its way to the other one: 1 to -1
var to_way := 1.0
var gone := 0.0
var t := 0.0
var stamps: Array = [] ## {"node", "t"}

func setup(b) -> void:
	board = b
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * CLOTH * 2.0
	m.mesh = p
	cloth = ShaderMaterial.new()
	cloth.shader = Shader.new()
	cloth.shader.code = SHADER
	cloth.set_shader_parameter("from", Vector2(OrbitBoard.PILE.x, OrbitBoard.PILE.z))
	m.material_override = cloth
	m.position.y = OrbitBoard.TOP + 0.002
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]: # an arrow head that points along x
		var q := [Vector3(0.045, 0, 0), Vector3(-0.02, 0, 0.055 * s), Vector3(-0.05, 0, 0.055 * s), Vector3(0.012, 0, 0)]
		for k in [0, 1, 2, 0, 2, 3]: st.add_vertex(q[k])
	arrows.transform_format = MultiMesh.TRANSFORM_3D
	arrows.mesh = st.commit()
	arrows.instance_count = ARROWS
	var a := MultiMeshInstance3D.new()
	a.multimesh = arrows
	glow = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.render_priority = 1
	a.material_override = glow
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.position.y = OrbitBoard.TOP + 0.004
	add_child(a)
	_plain(globe)
	globe.position = OrbitBoard.PILE + Vector3(0, 0.34, 0)
	add_child(globe)
	due = board._text("", 72)
	due.reparent(self, false)
	due.position = OrbitBoard.PILE + Vector3(0, 0.58, 0)
	due.modulate = Color("#FFC46B")
	visible = false

static func _plain(s: Sprite3D) -> void:
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.region_enabled = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

# ------------------------------------------------------------------ what a move did
## What there is to show after news of the server, in order: {"k": "world" | "way" | "skip" | "draw" | "due", ...}.
## "seat" is a seat of the game, "forced": those cards were not drawn by choice.
static func read(ev: Array, now: Dictionary, was: Dictionary) -> Array:
	var l := []
	var played := -1
	for e in ev: if e[0] == "play": played = int(e[2])
	if played >= 0 and (Orbit.of(played) == Orbit.ANY or int(was.get("world", now.world)) != int(now.world)):
		l.append({"k": "world", "world": int(now.world), "chosen": Orbit.of(played) == Orbit.ANY})
	if int(now.get("due", 0)) > int(was.get("due", 0)): l.append({"k": "due", "n": int(now.due), "seat": int(now.turn)})
	for e in ev:
		match e[0]:
			"turn": l.append({"k": "way", "dir": int(now.get("dir", 1))})
			"draw": l.append({"k": "draw", "seat": int(e[1]), "n": int(e[2]), "forced": ev.size() > 1})
			"skip": l.append({"k": "skip", "seat": int(e[1])})
	return l

## The same in one line of words. who: seat -> its name, "You" for `me`.
static func words(ev: Array, now: Dictionary, was: Dictionary, who: Callable, me: int) -> String:
	var l := []
	var does := func(i: int, one: String, more: String) -> String: return "%s %s" % [who.call(i), one if i == me else more]
	var skipped := {}
	var draws := {}
	for e in ev:
		if e[0] == "skip": skipped[int(e[1])] = true
		if e[0] == "draw": draws[int(e[1])] = int(e[2])
	for e in ev:
		match e[0]:
			"play":
				var k := Orbit.kind(e[2])
				if Orbit.of(e[2]) == Orbit.ANY: l.append("%s %s and %s %s" % [does.call(e[1], "play", "plays"), Orbit.NAMES[k], "choose" if e[1] == me else "chooses", Orbit.WORLDS[int(now.world)]])
				elif k >= 10: l.append("%s %s" % [does.call(e[1], "play", "plays"), Orbit.title(e[2])])
				elif int(was.get("world", now.world)) != int(now.world): l.append("%s to %s" % [does.call(e[1], "change", "changes"), Orbit.WORLDS[int(now.world)]])
				if k == Orbit.METEOR: l.append("Everybody else draws one")
				if int(now.get("due", 0)) > 0: l.append("%s %d or passes it on" % [does.call(now.turn, "draw", "draws"), now.due] if now.turn != me else "You draw %d, or pass it on" % now.due)
			"turn": l.append("The other way round")
			"skip":
				if draws.has(int(e[1])): l.append("%s %d and %s skipped" % [does.call(e[1], "draw", "draws"), draws[int(e[1])], "are" if e[1] == me else "is"])
				else: l.append("%s skipped" % does.call(e[1], "are", "is"))
			"caught": l.append("%s forgot Last Light, %s noticed. Two more cards" % [who.call(e[1]), who.call(e[2]) if e[2] != me else "you"])
			"leave": l.append("%s left the table" % who.call(e[1]))
			"deal": l.append("New round")
	return ". ".join(l)

# ------------------------------------------------------------------ showing it
## The state without a word about how it came: when somebody comes to the table, or a new round starts.
func stand(n: Dictionary) -> void:
	visible = true
	way = float(n.get("dir", 1))
	to_way = way
	turn_to(int(n.world), false)
	_due(int(n.get("due", 0)))
	for s in stamps: s.node.queue_free()
	stamps = []

## However it came about, in the end the table shows what counts.
func agree(n: Dictionary) -> void:
	if world != int(n.world): turn_to(int(n.world), true)
	to_way = float(n.get("dir", 1))
	_due(int(n.get("due", 0)))

func show_(x: Dictionary) -> void:
	match x.k:
		"world": turn_to(x.world, true)
		"way":
			to_way = float(x.dir)
			board.c.sfx.play("swish", -6, 0.8)
		"due": _due(x.n)
		"draw": if x.forced: stamp(board.chair_of(x.seat), "", "+%d" % x.n)
		"skip":
			_due(0)
			stamp(board.chair_of(x.seat), "skip", "+%d, skipped" % x.n if x.has("n") else "Skipped")
			board.c.sfx.play("thud", -12, 1.3)

func turn_to(w: int, big: bool) -> void:
	cloth.set_shader_parameter("was", OrbitCard.COLORS[world if world >= 0 else w])
	cloth.set_shader_parameter("now", OrbitCard.COLORS[w])
	world = w
	wave = 0.0 if big else 1.0
	if big: board.c.sfx.play("chime", -12, [1.0, 1.12, 0.8, 1.26][w])

func _due(n: int) -> void: due.text = "+%d" % n if n > 0 else ""

## A sign in front of whoever sits there, over their name. Whoever sits there reads it on their screen instead.
func stamp(chair: int, icon: String, says: String) -> void:
	var on := Node3D.new()
	add_child(on)
	on.position = OrbitBoard.before(chair)
	if icon != "":
		var s := Sprite3D.new()
		_plain(s)
		s.no_depth_test = true
		s.render_priority = 6
		OrbitDeck.picture(s, icon, 0.34)
		on.add_child(s)
	var l: Label3D = board._text(says, 34 if icon != "" else 64)
	l.reparent(on, false)
	l.position = Vector3(0, -0.24 if icon != "" else 0.0, 0)
	l.no_depth_test = true
	l.render_priority = 8
	l.outline_render_priority = 7
	l.modulate = Color("#FFC46B")
	on.visible = chair != board.mine or board.c.player.third > 0
	while stamps.any(func(x): return x.chair == chair and x.t < 0.5 and x.node.position.is_equal_approx(on.position)): on.position.y += 0.5
	stamps.append({"node": on, "t": 0.0, "chair": chair})

func step(dt: float) -> void:
	if not visible: return
	t += dt
	wave = minf(1.0, wave + dt * 1.25)
	cloth.set_shader_parameter("wave", wave)
	var col: Color = OrbitCard.COLORS[maxi(0, world)].lightened(0.25)
	way = move_toward(way, to_way, dt * 1.8)
	gone += dt * 0.22 * way
	var turning := 1.0 - absf(way)
	glow.albedo_color = Color(col.lightened(0.5 * turning), 0.75 + 0.25 * turning)
	for i in ARROWS:
		var a := gone + i * TAU / ARROWS
		var half := smoothstep(0.0, 1.0, clampf((1.0 - way) * 0.75 - 0.25 * (0.5 + 0.5 * sin(i * TAU / ARROWS)), 0.0, 1.0))
		arrows.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a + PI * half).scaled(Vector3.ONE * (1.0 + 0.7 * turning)), Vector3(sin(a), 0, cos(a)) * WAY))
	OrbitDeck.picture(globe, "world%d" % maxi(0, world), 0.17 * (1.0 + 0.9 * sin(clampf(wave * 1.4, 0.0, 1.0) * PI)))
	globe.position.y = OrbitBoard.PILE.y + 0.34 + 0.012 * sin(t * 1.6)
	due.scale = Vector3.ONE * (1.0 + 0.08 * sin(t * 7.0))
	for s in stamps:
		s.t += dt
		s.node.scale = Vector3.ONE * maxf(0.01, 1.0 + 0.5 * exp(-s.t * 9.0) - smoothstep(LONG - 0.2, LONG, s.t))
		if s.t > LONG: s.node.queue_free()
	stamps = stamps.filter(func(s): return s.t <= LONG)
