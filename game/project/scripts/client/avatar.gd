class_name Avatar
extends Node3D
## A person on screen: one skinned mesh made by Figure, one picture made by SkinArt, moved by formulas instead of clips
## so that feet match any speed and every state blends into the next. Forward is -z, the origin is between the feet.

const PARTS := { # picture layout: size in 1/16 blocks (w, h, d) and uv corner
	"head": [Vector3(8, 8, 8), Vector2(0, 0)],
	"torso": [Vector3(8, 12, 4), Vector2(16, 16)],
	"arm_r": [Vector3(4, 12, 4), Vector2(40, 16)],
	"arm_l": [Vector3(4, 12, 4), Vector2(32, 48)],
	"leg_r": [Vector3(4, 12, 4), Vector2(0, 16)],
	"leg_l": [Vector3(4, 12, 4), Vector2(16, 48)],
}
const S := Figure.S
enum {STAND, WALK, RUN, SWIM, SIT, CROUCH, AIR, DIVE, FLY, GLIDE, CHUTE, JET, FALL, HOOK, FLIP, LOUNGE, SOAK, RECLINE, LIE, FLOP} ## the numbers sent over the network
const NEAR := 40.0 ## blocks; further away the light mesh is drawn
const POSES := {"lounge": LOUNGE, "soak": SOAK, "recline": RECLINE, "lie": LIE, "flop": FLOP} ## the words for "pose" of a piece of furniture
## Leaning back and lying, on top of sitting: [hips, chest, head, thigh, shin, arm, arm to the side, arm turned, forearm], and
## where the eyes are: how much lower than of somebody who stands, and how far back.
const REST := {
	LOUNGE: {"eye": Vector2(0.44, 0.34), "p": [0.5, -0.08, -0.22, 0.95, -0.7, 0.25, 0.3, 0.0, 0.75]},
	SOAK: {"eye": Vector2(0.38, 0.12), "p": [0.16, 0.0, -0.06, 1.35, -0.3, 0.1, 1.15, 0.0, 0.35]},
	RECLINE: {"eye": Vector2(0.55, 0.55), "p": [0.88, 0.0, -0.3, 0.68, -0.06, 2.75, 0.75, 0.0, 2.0]},
	LIE: {"eye": Vector2(0.86, 0.80), "p": [1.52, 0.0, -0.12, 0.04, -0.05, 0.16, 0.2, 0.75, 0.62]},
	FLOP: {"eye": Vector2(0.86, 0.80), "p": [1.52, 0.0, -0.06, 0.05, -1.35, 2.75, 0.75, 0.0, 2.0]}}
const PIVOT := Vector3(0, 0.95, 0) ## the body tips around this point when swimming and flying

var look := {}
var layers := true ## false for pictures painted before layers existed
var gear := ["", "", ""]
var mat: ShaderMaterial
var skel := Skeleton3D.new()
var near_mesh := MeshInstance3D.new()
var far_mesh := MeshInstance3D.new()
var visor: MeshInstance3D
var sore := 0.0 ## seconds they still light up after a hit
var hand := Node3D.new()
var hand_id := "-"
var fig: Figure
var extra := {} ## bone name -> Vector3 of angles added on top, for acted scenes
var swing := 0.0
var fight := {"kind": "", "off": false, "ready": 0.0, "guard": 0.0, "aim": 0.0, "move": 0, "t": 9.0, "kick": 0.0} ## see fight_moves.gd
var bits := 0 ## what they are doing in a fight, see Arms
var draw_time := 1.0 ## seconds to draw the bow in their hand
var hand_l := Node3D.new() ## the left fist: a bow
var arm_l := Node3D.new() ## and its forearm: a shield
var off_id := ""
var bow: BowRig
var _drawn := 0.0
var _trail: FightTrail
var _hangs := false ## a bucket hangs straight down from the hand
var distance := 0.0 ## from the viewer, set by whoever moves this person; far people move in fewer steps
var _picture := ""
var _mood := "calm"
var background := false ## builds in another thread and changes clothes when it is ready; for other players
var _png := PackedByteArray()
var _job := ""
static var _jobs := {}

static var _figures := {}
static var _pictures := {}
static var _glass: StandardMaterial3D

## Before the graphics are shut down.
static func clear() -> void:
	for d in [_figures, _pictures, _things]: d.clear()
	Dining.clear()
	_glass = null
	GearView.clear()

func _init() -> void:
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/skin.gdshader")
	add_child(skel)
	for i in Figure.BONES:
		skel.add_bone(Figure.NAMES[i])
		if Figure.PARENT[i] >= 0: skel.set_bone_parent(i, Figure.PARENT[i])
	for m in [near_mesh, far_mesh]:
		m.material_override = mat
		skel.add_child(m)
		m.skeleton = NodePath("..")
	near_mesh.visibility_range_end = NEAR
	far_mesh.visibility_range_begin = NEAR
	far_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at := BoneAttachment3D.new()
	skel.add_child(at)
	at.bone_name = "fore_r"
	at.add_child(hand)
	var left := BoneAttachment3D.new()
	skel.add_child(left)
	left.bone_name = "fore_l"
	left.add_child(hand_l)
	left.add_child(arm_l)
	_blink = randf() * 5.0
	_time = randf() * 60.0
	_p.resize(Figure.BONES)
	_s.resize(Figure.BONES)

# ------------------------------------------------------------------ looks
## Dresses this person from a Look. People with the same look share one mesh and one picture.
func wear(o: Dictionary) -> void:
	look = Look.fix(o)
	layers = true
	_mood = "calm"
	_png = PackedByteArray()
	if background and not _pictures.has(_look_key()): return _order(_png)
	_paint()
	_build()

## A character picture: the look inside it brings the layers, older pictures are shown as painted.
func set_skin(png: PackedByteArray) -> void:
	var key := str(hash(png))
	_png = png
	if key == _picture and not look.is_empty(): return
	if background and png and not _pictures.has(key): return _order(png)
	if not _pictures.has(key):
		var r := SkinArt.open(png)
		_keep(_pictures, key, [ImageTexture.create_from_image(r[0]), r[1], r[2]])
	_show_picture(key)
	look = _pictures[key][1]
	layers = _pictures[key][2]
	_build()

func picture() -> PackedByteArray: return _png ## as it was given to set_skin

## Changes the expression: calm, worried, sad, shocked, determined, asleep.
func face(mood: String) -> void:
	if mood == _mood or not layers: return
	_mood = mood
	_paint()

func _look_key() -> String: return Look.bytes(look).hex_encode() + _mood + str(look.get("trim", "")) + str(look.get("dead", ""))

func _paint() -> void:
	var key := _look_key()
	if not _pictures.has(key): _keep(_pictures, key, [ImageTexture.create_from_image(SkinArt.paint(look, _mood)), look, true])
	_show_picture(key)

func _show_picture(key: String) -> void:
	_picture = key
	for k in ["skin", "skin_raw"]: mat.set_shader_parameter(k, _pictures[key][0])

static func _keep(store: Dictionary, key: String, v: Variant) -> void:
	if store.size() > 80: store.clear() # people on screen keep what they use
	store[key] = v

## Helmet, suit and tank. Whatever they cover is left out of the mesh.
func set_gear(head: String, body: String, back: String) -> void:
	if gear == [head, body, back] and fig: return
	gear = [head, body, back]
	if background and look.is_empty(): return # the picture comes next and brings the rest
	_build()

## Has a picture and a mesh made in another thread. People who look the same share one order.
func _order(png: PackedByteArray) -> void:
	_job = "%s|%s" % [hash(png) if png else _look_key() + str(layers), ",".join(gear)]
	if _jobs.has(_job): return
	var j := {"png": png, "look": look, "layers": layers, "gear": gear.duplicate()}
	if _png.is_empty() and layers and not _pictures.has(_look_key()): j.paint = _look_key(); j.mood = _mood
	j.task = WorkerThreadPool.add_task(Avatar._prepare.bind(j))
	_jobs[_job] = j

static func _prepare(j: Dictionary) -> void:
	if j.png: j.picture = SkinArt.open(j.png)
	elif j.has("paint"): j.picture = [SkinArt.paint(j.look, j.mood), j.look, true]
	var o: Dictionary = j.picture[1] if j.png else j.look
	var on: bool = j.picture[2] if j.png else j.layers
	var a := Figure.new().setup(o, j.gear, on)
	var b := Figure.new()
	b.far = true
	b.setup(o, j.gear, on)
	j.key = "%s|%s|%s" % [Look.bytes(o).hex_encode(), ",".join(j.gear), on]
	j.made = [a, a.arrays(), b.arrays()]

func _collect() -> void:
	for k in _jobs.keys():
		var j: Dictionary = _jobs[k]
		if not WorkerThreadPool.is_task_completed(j.task): continue
		WorkerThreadPool.wait_for_task_completion(j.task)
		_jobs.erase(k)
		if j.has("picture"): _keep(_pictures, j.get("paint", str(hash(j.png))), [ImageTexture.create_from_image(j.picture[0]), j.picture[1], j.picture[2]])
		_keep(_figures, j.key, [j.made[0], Figure.make(j.made[1]), Figure.make(j.made[2]), j.made[0].glass() if Figure.gear_kind(j.gear[0]) == "helmet" else null])
	if _jobs.has(_job): return
	_job = ""
	if _png and str(hash(_png)) != _picture: set_skin(_png)
	elif _png: _build()
	else: wear(look)

func _build() -> void:
	if look.is_empty(): look = Look.DEFAULT.duplicate()
	var key := "%s|%s|%s" % [Look.bytes(look).hex_encode(), ",".join(gear), layers]
	if background and not _figures.has(key): return _order(PackedByteArray())
	if not _figures.has(key):
		var a := Figure.new().setup(look, gear, layers)
		var b := Figure.new()
		b.far = true
		b.setup(look, gear, layers)
		_keep(_figures, key, [a, a.mesh(), b.mesh(), a.glass() if Figure.gear_kind(gear[0]) == "helmet" else null])
	var f: Array = _figures[key]
	fig = f[0]
	for i in Figure.BONES:
		var p: Vector3 = fig.rest[i] - (fig.rest[Figure.PARENT[i]] if Figure.PARENT[i] >= 0 else Vector3.ZERO)
		skel.set_bone_rest(i, Transform3D(Basis(), p * S))
		skel.set_bone_pose_position(i, p * S)
	skel.scale = Vector3.ONE * fig.d.tall
	near_mesh.mesh = f[1]
	far_mesh.mesh = f[2]
	var sk := skel.create_skin_from_rest_transforms()
	near_mesh.skin = sk
	far_mesh.skin = sk
	hand.position = Vector3(0, -fig.d.al * (1.0 - Figure.ELBOW) + 1.2, -fig.d.ad * 0.5) * S
	hand_l.position = hand.position
	arm_l.position = Vector3(-fig.d.ad * 0.5 - 0.9, -fig.d.al * (1.0 - Figure.ELBOW) * 0.55, 0) * S
	if visor:
		visor.get_parent().queue_free()
		visor = null
	if f[3]:
		var at := BoneAttachment3D.new()
		skel.add_child(at)
		at.bone_name = "head"
		visor = MeshInstance3D.new()
		visor.mesh = f[3]
		if _glass == null:
			_glass = StandardMaterial3D.new()
			_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_glass.albedo_color = Color(0.25, 0.5, 0.75, 0.22)
			_glass.roughness = 0.05
			_glass.rim_enabled = true
			_glass.rim = 0.6
		visor.material_override = _glass
		visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		at.add_child(visor)

## The right arm on its own with its sleeve, for the first-person view. The shoulder is at the origin.
func arm() -> MeshInstance3D:
	var f := Figure.new()
	f.only_arm = true
	f.setup(look, gear, layers)
	var m := MeshInstance3D.new()
	m.mesh = f.mesh()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func hold(id: String) -> void:
	if id == hand_id: return
	hand_id = id
	_hangs = ToolArt.kind_of(id) == "bucket"
	hand.rotation = Vector3.ZERO
	for c in hand.get_children(): c.queue_free()
	if bow:
		bow.queue_free()
		bow = null
	if plate: plate.get_parent().queue_free()
	plate = null
	var it: Dictionary = Data.item(id) if id else {}
	fight.kind = Arms.kind(it) if id == "" or Game.is_weapon(it) or it.get("arm", "") == "bomb" else ""
	fight.off = off_id != "" and not Arms.two_hands(it) and not Dining.is_dish(id)
	arm_l.visible = fight.off
	if Dining.is_dish(id): return _dine(Dining.of(id))
	if fight.kind == "bow":
		draw_time = float(it.draw)
		bow = BowRig.new()
		bow.take(id, 0.35 / 0.26)
		bow.rotation.x = -PI * 0.5
		hand_l.add_child(bow)
	elif id != "":
		var m := held_mesh(id, 0.35 if ToolArt.has(id) else 0.26) # tools are bold, blocks fit the hand
		if shine and Game.is_weapon(it): m.add_child(FightTrail.ribbon(Ways.color(shine[0])))
		hand.add_child(m)

## A light of their own for the weapon, see Ways.looks().
func set_shine(l: Array) -> void:
	if l == shine: return
	shine = l
	var id := hand_id
	hand_id = "?"
	hold(id)

## Where a shot leaves the weapon in the hand.
func muzzle() -> Vector3:
	if hand.get_child_count() == 0 or not hand.get_child(-1) is MeshInstance3D: return hand.global_position
	var m: MeshInstance3D = hand.get_child(-1)
	return m.global_transform * Vector3(0, ToolArt.DOT, m.mesh.get_aabb().position.z) if m.mesh else hand.global_position

## The shield on the left arm, or "".
func set_off(id: String) -> void:
	if id == off_id: return
	off_id = id
	for c in arm_l.get_children(): c.queue_free()
	if id != "":
		var m := held_mesh(id, 0.32)
		m.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.32 / 0.26), Vector3.ZERO)
		arm_l.add_child(m)
	var had := hand_id
	hand_id = "-"
	hold(had if had != "-" else "")

## A blow, a shot, a throw, a dodge: one of the moves of Arms, from its beginning.
func make(move: int) -> void:
	fight.move = move
	fight.t = 0.0
	if move == Arms.SHOOT: fight.kick = 1.0

## An instrument is played ("" ends it): it moves from the hand to where musicians hold it. strum = 1.0 with every note.
const TUNE := { ## the bone it hangs on, place and turn there, then arms: right, its lower half, left, its lower half
	"guitar": ["torso", Vector3(-0.47, -0.02, -0.25), Vector3(0, 0, -1.25), Vector3(0.35, 0, 0.12), Vector3(1.2, 0, -0.75), Vector3(0.72, 0, -0.42), Vector3(1.15, 0, 0.25)],
	"flute": ["head", Vector3(0.62, 0.03, -0.31), Vector3(0, 0, 1.5), Vector3(1.05, 0, 0.35), Vector3(1.45, 0, -0.75), Vector3(1.0, 0, -0.1), Vector3(1.55, 0, 0.95)],
	"hand_drum": ["torso", Vector3(-0.12, -0.18, -0.36), Vector3(-0.35, 0, 0.15), Vector3(0.62, 0, 0.0), Vector3(1.05, 0, -0.55), Vector3(0.5, 0, -0.1), Vector3(1.15, 0, 0.45)]}
var tune := ""
var strum := 0.0
var _tune := 0.0
var _played := ""
var _prop: BoneAttachment3D
func play(what: String) -> void:
	if what == tune: return
	tune = what
	if _prop: _prop.queue_free()
	_prop = null
	if what == "": return
	_played = what
	_prop = BoneAttachment3D.new()
	skel.add_child(_prop)
	_prop.bone_name = TUNE[what][0]
	var m := held_mesh(what, 0.3)
	m.transform = Transform3D(Basis.from_euler(TUNE[what][2]).scaled(Vector3.ONE * 1.12), TUNE[what][1])
	_prop.add_child(m)

## A fork in the right hand and a plate in the left, see dining.gd.
func _dine(dish: String) -> void:
	var f := Dining.fork(dish)
	f.rotation = Vector3(-0.4, 0, 0.5) # the prongs lean to the mouth
	f.scale = Vector3.ONE * 0.8
	f.position = Vector3(0, 0.02, -0.02)
	hand.add_child(f)
	var at := BoneAttachment3D.new()
	skel.add_child(at)
	at.bone_name = "fore_l"
	plate = Dining.Plate.new(dish)
	plate.position = hand.position + Vector3(0.05, -0.03, -0.06)
	at.add_child(plate)

## Anything that can be held or lie on the ground. size: edge of a block; tools keep their own proportions.
## Meshes and materials are shared by everybody who holds the same thing.
static var _things := {} ## id and size -> [mesh, material, place]
static func held_mesh(id: String, size: float) -> MeshInstance3D:
	var key := "%s %.2f" % [id, size]
	if not _things.has(key):
		if _things.size() > 120: _things.clear()
		var made := _held_mesh(id, size)
		_things[key] = [made.mesh, made.material_override, made.transform]
		made.free()
	var m := MeshInstance3D.new()
	m.mesh = _things[key][0]
	m.material_override = _things[key][1]
	m.transform = _things[key][2]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func _held_mesh(id: String, size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var it: Dictionary = Data.item(id)
	if ToolArt.has(id): # leans ahead out of the fist, the working side down
		var t := ToolArt.get_tool(id)
		m.mesh = t[0]
		m.material_override = t[1]
		m.scale = Vector3.ONE * size / 0.26
		m.rotation = Vector3({"bucket": 0.0, "gun": -PI * 0.5, "bomb": -PI * 0.5, "cell": -PI * 0.5, "shield": -PI * 0.5}.get(ToolArt.kind_of(id), -1.05), 0, 0) # a bucket just hangs, a barrel points along the arm
		if ToolArt.kind_of(id) in ToolArt.PACKS: # carried in front, to be put on
			var size_ := m.mesh.get_aabb().size
			m.scale = Vector3.ONE * size * 1.15 / maxf(size_.x, maxf(size_.y, size_.z))
			m.rotation = Vector3(0, 0.4, 0)
		return m
	var mt := StandardMaterial3D.new()
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mt.roughness = 0.9
	if HeldLight.glow(id) > 0.0: mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # it makes its own light
	if it.has("block") and Data.blocks[it.block].shape == "cube":
		var b := BoxMesh.new()
		b.size = Vector3.ONE * size
		m.mesh = b
		var im: Image = Image.create(48, 32, false, Image.FORMAT_RGBA8)
		var bl: Dictionary = Data.blocks[it.block]
		for y in 2: for x in 3: im.blit_rect(Tex.face(bl.layer_top if y == 1 and x < 2 else bl.layer_side), Rect2i(0, 0, 16, 16), Vector2i(x * 16, y * 16))
		mt.albedo_texture = ImageTexture.create_from_image(im)
		if bl.get("transparent", false): mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	elif it.has("block") and Data.blocks[it.block].shape == "model":
		m.mesh = Models.held(it.block)
		mt.vertex_color_use_as_albedo = true
		mt.vertex_color_is_srgb = true
		m.scale = Vector3.ONE * size * 1.5
	elif Tex.model(id): # a small model, held by its lower left end with the head forward
		m.mesh = Tex.model(id)
		mt.vertex_color_use_as_albedo = true
		mt.vertex_color_is_srgb = true
		m.scale = Vector3.ONE * size * (1.9 if Tex.item_art[id][3] else 1.15)
		m.rotation = Vector3(-PI * 0.5, 0, 0) if it.has("block") else Vector3(0, PI * 0.5, 0) # a torch or flower stands up from the fist
		m.position = Vector3(0, 0.1, -0.12)
	else:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size * 1.9
		m.mesh = q
		mt.albedo_texture = Tex.icon(id)
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.rotation = Vector3(0, PI * 0.5, 0.0)
		m.position = Vector3(0, 0.1, -0.12)
	m.material_override = mt
	return m

# ------------------------------------------------------------------ movement
# Angles: +x swings a hanging limb forward, -x leans a standing body forward, +z moves a hanging limb to the person's right.
var phase := 0.0
var _time := 0.0
var _blink := 0.0
var _p := PackedVector3Array() ## angles on land
var _s := PackedVector3Array() ## angles in water
var _move := 0.0
var _run := 0.0
var _air := 0.0
var _swim := 0.0
var _sit := 0.0
var _rest := 0.0 ## how far they lean back or lie
var _rests := LOUNGE
var _crouch := 0.0
var _fly := 0.0
var _aloft := 0.0
var _with := 0 ## how they are in the air: GLIDE to FLIP, see air_moves.gd
var _bend := 0.0 ## leaning to the side in the air
var _nod := 0.0 ## and swinging forwards and backwards
var _dives := 0.0
var _turned := 0.0 ## how much of a tumble is done
var _over := Vector2.ZERO ## which way it goes
var _air_pose := {} ## the pose above, smoothed, so one way of flying goes over into the next
var _air_tip := 0.0
var hue := "" ## the colour of their nation, for wings and canopies
var _sway := AirMoves.Sway.new()
var _gear_view: GearView ## the open wing, canopy or flames
var _prone := 0.0
var _tilt := 0.0
var _dive := 0.0
var _vel := Vector3.ZERO
var _head := Vector2.ZERO
var _turn := 0.0
var _dip := 0.0
var _step := 0.0
var _hold := 0.0
var _cape := Vector2.ZERO ## swing angle and speed of whatever hangs down the back
var _side := Vector2.ZERO
var _owed := 0.0
var _skip := 0
var eating := false ## holds what is in the hand to the mouth, see meal.gd
var _eat := Vector2.ZERO ## how close the hand is to the mouth, and its speed
var _meal := 0.0
var plate: Dining.Plate ## in the left hand of somebody who eats from a dish
var playing := false ## sits at a table and plays, see orbit_board.gd: cards in the left hand, playing_act with the right one
var has_cards := false
var playing_act := ""
var playing_t := 0.0
var _cards := 0.0
var _act := 0.0
var on_bite := Callable() ## told where the mouth is with every bite
var on_step := Callable() ## told how hard a foot came down, at a run or after a fall

static func near(a: float, b: float, rate: float, dt: float) -> float: return lerpf(a, b, 1.0 - exp(-rate * dt))

## anim is one of the numbers above. more: vel, speed in this body's own frame; head, how far the head is turned from the
## body; turn, how fast the body turns.
## They were hit and light up for a moment.
func sting() -> void: sore = HitFlash.LONG

func animate(dt: float, anim: int, pitch: float, more := {}) -> void:
	if _job: _collect()
	if fig == null: return
	if sore > 0.0:
		sore -= dt
		for m in [near_mesh, far_mesh]: m.material_overlay = HitFlash.at(sore)
	_owed += dt
	_skip += 1
	if distance > 40.0 and _skip % (2 if distance < 70.0 else 4): return
	dt = minf(_owed, 0.1)
	_owed = 0.0
	_time += dt
	var v: Vector3 = more.get("vel", [Vector3.ZERO, Vector3(0, 0, -4.4), Vector3(0, 0, -6), Vector3(0, 0, -2.6), Vector3.ZERO, Vector3.ZERO, Vector3(0, -2, 0), Vector3(0, 0, -3), Vector3.ZERO, Vector3(0, -2, -13), Vector3(0, -4, -2), Vector3(0, 3, -3), Vector3(0, -36, 0), Vector3(0, 8, -6), Vector3(0, -36, -3)][clampi(anim, 0, FLIP)])
	var fell := _vel.y
	_vel = _vel.lerp(v, 1.0 - exp(-14.0 * dt))
	var flat := Vector2(_vel.x, _vel.z)
	var speed := flat.length()
	var wet := anim in [SWIM, DIVE]
	var land := anim in [STAND, WALK, RUN, CROUCH]
	if land and _air > 0.5 and fell < -4.0:
		_dip = clampf(-fell * 0.055, 0.25, 0.9)
		if on_step.is_valid(): on_step.call(1.0 + _dip * 2.0)
	_dip = near(_dip, 0.0, 7.0, dt)
	_move = near(_move, clampf(speed / 1.6, 0, 1) if land else 0.0, 12, dt)
	_run = near(_run, smoothstep(4.7, 5.8, speed) if land else 0.0, 7, dt)
	_air = near(_air, 1.0 if anim == AIR else 0.0, 13, dt)
	_swim = near(_swim, 1.0 if wet else 0.0, 6, dt)
	_sit = near(_sit, 1.0 if anim == SIT or anim in REST else 0.0, 14, dt)
	_rest = near(_rest, 1.0 if anim in REST else 0.0, 6, dt)
	if anim in REST and _rests != anim:
		_rests = anim
		if _sit < 0.5: _rest = _sit
	_crouch = near(_crouch, 1.0 if anim == CROUCH else 0.0, 13, dt)
	_fly = near(_fly, 1.0 if anim == FLY else 0.0, 7, dt)
	var up_there := anim >= GLIDE and anim <= FLIP
	if up_there and _with != anim or not up_there and _with != 0:
		if anim == CHUTE: _sway.reset(_vel)
		if anim == FLIP: # over the side they drift to, or head over heels
			_over = Vector2(0, signf(_vel.x)) if absf(_vel.x) > maxf(2.0, absf(_vel.z)) else Vector2(1.0 if _vel.z > 1.0 else -1.0, 0)
			_turned = 0.0
		if up_there: _with = anim
		elif _aloft < 0.01: _with = 0
	_aloft = near(_aloft, 1.0 if up_there else 0.0, 9, dt)
	_dives = near(_dives, smoothstep(0.5, 1.2, -pitch) * smoothstep(37.0, 47.0, -_vel.y) if anim == FALL else 0.0, 5, dt)
	if _with == FLIP: _turned = minf(1.0, _turned + dt / AirMoves.TUMBLE)
	var hangs := _with == CHUTE and up_there
	if hangs: _sway.step(dt, _vel)
	_bend = near(_bend, _sway.a.x if hangs else more.get("lean", clampf(_turn * 0.42, -0.8, 0.8) if anim == GLIDE else (clampf(-_vel.x * 0.06, -0.6, 0.6) if anim == FALL else 0.0)), 14.0 if hangs else 6.0, dt)
	_nod = near(_nod, _sway.a.y if hangs else 0.0, 14.0 if hangs else 6.0, dt)
	if anim in [GLIDE, CHUTE, JET] or _gear_view:
		if _gear_view == null:
			_gear_view = GearView.new()
			_gear_view.position = PIVOT
			add_child(_gear_view)
		_gear_view.far = distance
		_gear_view.hue = hue
		_gear_view.step(dt, GearView.KINDS[anim - GLIDE] if anim in [GLIDE, CHUTE, JET] else "", _vel, Vector2(_bend, _nod), more.get("push", 1.0))
	hand.visible = tune == "" and not (anim in [GLIDE, CHUTE])
	_hold = near(_hold, 0.0 if hand_id in ["", "-"] else 1.0, 12, dt)
	_turn = near(_turn, more.get("turn", 0.0), 12, dt)
	_head = Vector2(near(_head.x, clampf(pitch, -1.35, 1.35), 22, dt), near(_head.y, clampf(more.get("head", 0.0), -1.35, 1.35), 22, dt))
	_p.fill(Vector3.ZERO)
	var lift := 0.0 # whole body, in units
	var back := 0.0
	var on_land := 1.0 - _air
	var dirf := 1.0
	if speed > 0.3: dirf = clampf(-_vel.z / speed * 1.4, -1, 1)
	var dirs := clampf(_vel.x / maxf(speed, 0.3), -1, 1) * _move

	# ---- walking and running: one cycle is two steps, and its length follows the speed
	var long := lerpf(lerpf(1.15, 2.1, clampf(speed / 4.4, 0, 1)), 3.0, _run)
	var was := floori(phase / PI)
	phase = fposmod(phase + speed * dt / long * TAU * (1.0 if dirf > -0.2 else -1.0), TAU * 4.0)
	if _move > 0.5 and distance < 24.0 and floori(phase / PI) != was and on_step.is_valid(): on_step.call(0.8 if _run > 0.5 else 0.35)
	var gait := _move * (1.0 - _air * 0.75)
	var amp := lerpf(lerpf(0.4, 0.62, clampf(speed / 4.4, 0, 1)), 0.92, _run) * gait * lerpf(1.0, 0.7, _crouch)
	for i in 2:
		var leg := Figure.LEG_R if i == 0 else Figure.LEG_L
		var arm_ := Figure.ARM_R if i == 0 else Figure.ARM_L
		var out := 1.0 if i == 0 else -1.0
		var a := phase + (0.0 if i == 0 else PI)
		var s := sin(a)
		var c := cos(a)
		var bend := maxf(0.0, c) # the leg that is moving forward lifts its foot
		_p[leg] = Vector3(s * amp * absf(dirf) + 0.12 * _run * gait, 0, s * amp * 0.55 * dirs + out * 0.02)
		_p[leg + 1].x = -(0.08 + bend * lerpf(0.85, 1.65, _run) + maxf(0.0, -s) * 0.25 * _run) * gait
		_p[arm_] = Vector3(-s * lerpf(0.5, 0.95, _run) * gait + sin(_time * 0.9 + i) * 0.025, 0, out * (0.09 + sin(_time * 1.7) * 0.012 + 0.05 * _run))
		_p[arm_ + 1].x = 0.12 + lerpf(0.2 + 0.25 * maxf(0.0, -s), 1.45 + 0.2 * -s, _run) * gait
	var sw := sin(phase) * gait
	_p[Figure.HIPS] = Vector3(0, sw * 0.1, cos(phase) * 0.035 * gait + sin(_time * 0.45) * 0.012)
	_p[Figure.TORSO] = Vector3(-0.03 * gait - 0.2 * _run * dirf + sin(_time * 1.7) * 0.012, -sw * 0.24, -dirs * 0.06 - cos(phase) * 0.03 * gait)
	# little steps while turning on the spot
	var turning := clampf(absf(_turn) * 0.35, 0, 1) * (1.0 - _move) * on_land
	_step += dt * 11.0 * signf(_turn if _turn != 0 else 1.0)
	for i in 2:
		var u := maxf(0.0, sin(_step + i * PI)) * turning
		_p[Figure.LEG_R + i * 2].x += u * 0.42
		_p[Figure.SHIN_R + i * 2].x -= u * 0.8
	# ---- crouching and landing
	var low := maxf(_crouch, _dip * on_land * 0.8)
	if low > 0.001:
		for i in 2:
			_p[Figure.LEG_R + i * 2].x += 1.0 * low
			_p[Figure.SHIN_R + i * 2].x -= 1.6 * low
			_p[Figure.ARM_R + i * 2].x += 0.35 * low
			_p[Figure.FORE_R + i * 2].x += 0.35 * low
		_p[Figure.TORSO].x -= 0.42 * low
	# ---- in the air
	if _air > 0.001:
		var fall := clampf(-_vel.y / 14.0, -0.6, 1.0)
		var flap := sin(_time * 13.0) * 0.12 * maxf(0.0, fall)
		var pose := {Figure.LEG_R: Vector3(lerpf(0.8, 0.3, maxf(0, fall)), 0, 0.06), Figure.SHIN_R: Vector3(lerpf(-1.15, -0.55, maxf(0, fall)), 0, 0), Figure.LEG_L: Vector3(-0.22, 0, -0.08), Figure.SHIN_L: Vector3(-0.5, 0, 0),
			Figure.ARM_R: Vector3(0.2 - 0.5 * minf(0, fall), 0, 0.4 + 1.15 * maxf(0, fall) + flap), Figure.FORE_R: Vector3(0.45, 0, 0), Figure.ARM_L: Vector3(-0.15 - 0.5 * minf(0, fall), 0, -0.4 - 1.15 * maxf(0, fall) - flap), Figure.FORE_L: Vector3(0.45, 0, 0), Figure.TORSO: Vector3(-0.1, 0, 0)}
		for b in pose: _p[b] = _p[b].lerp(pose[b], _air)
	# ---- creative flight
	if _fly > 0.001:
		var fast := clampf(speed / 26.0, 0, 1)
		var pose := {Figure.LEG_R: Vector3(0.12 + sin(_time * 1.3) * 0.05, 0, 0.05), Figure.SHIN_R: Vector3(-0.35, 0, 0), Figure.LEG_L: Vector3(-0.05 - sin(_time * 1.3) * 0.05, 0, -0.05), Figure.SHIN_L: Vector3(-0.15, 0, 0),
			Figure.ARM_R: Vector3(-0.35 * fast, 0, 0.35 - 0.1 * fast), Figure.FORE_R: Vector3(0.25, 0, 0), Figure.ARM_L: Vector3(-0.35 * fast, 0, -0.35 + 0.1 * fast), Figure.FORE_L: Vector3(0.25, 0, 0), Figure.TORSO: Vector3.ZERO, Figure.HIPS: Vector3.ZERO}
		for b in pose: _p[b] = _p[b].lerp(pose[b], _fly)
	# ---- with something on the back: under a wing with the hands on its bar, on the lines of a canopy, or upright on two flames
	if _aloft > 0.001:
		var pose := AirMoves.pose(_with, _time, _vel, _dives, _turned)
		var k := 1.0 - exp(-14.0 * dt) if _aloft > 0.15 and not _air_pose.is_empty() else 1.0
		for b in pose:
			_air_pose[b] = _air_pose.get(b, Vector3.ZERO).lerp(pose[b], k)
			_p[b] = _p[b].lerp(_air_pose[b], _aloft)
		_air_tip = lerpf(_air_tip, AirMoves.tip(_with, _vel, _dives), 1.0 - exp(-8.0 * dt) if _aloft > 0.15 else 1.0)
	# ---- sitting
	if _sit > 0.001:
		var pose := {Figure.LEG_R: Vector3(1.5, 0, 0.08), Figure.SHIN_R: Vector3(-1.4, 0, 0), Figure.LEG_L: Vector3(1.5, 0, -0.08), Figure.SHIN_L: Vector3(-1.4, 0, 0), Figure.ARM_R: Vector3(0.6, 0, 0.1), Figure.FORE_R: Vector3(0.85, 0, 0),
			Figure.ARM_L: Vector3(0.6, 0, -0.1), Figure.FORE_L: Vector3(0.85, 0, 0), Figure.TORSO: Vector3(0.04 + sin(_time * 1.7) * 0.012, 0, 0), Figure.HIPS: Vector3.ZERO}
		if _rest > 0.001:
			var r: Array = REST[_rests].p
			var breath := sin(_time * 1.3) * 0.014
			var lean := {Figure.HIPS: Vector3(r[0], 0, 0), Figure.TORSO: Vector3(r[1] + breath, 0, 0)}
			for i in 2:
				var out := 1.0 if i == 0 else -1.0
				lean[Figure.LEG_R + i * 2] = Vector3(r[3], 0, out * 0.1)
				lean[Figure.SHIN_R + i * 2] = Vector3(r[4] + (0.12 if i else 0.0), 0, 0)
				lean[Figure.ARM_R + i * 2] = Vector3(r[5] - breath * 2.0, out * r[7], out * r[6])
				lean[Figure.FORE_R + i * 2] = Vector3(r[8], 0, 0)
			for b in lean: pose[b] = pose.get(b, Vector3.ZERO).lerp(lean[b], _rest)
		for b in pose: _p[b] = _p[b].lerp(pose[b], _sit)
		if playing or _cards > 0.01: _play(dt)
	# ---- a fight
	var weapon := -INF
	var turned := 0.0
	var fighting := _fight(dt, anim, pitch) and _swim < 0.5 and _sit < 0.5
	if fighting:
		var twist := _p[Figure.TORSO].y
		var how := FightMoves.pose(_p, fight, clampf(pitch, -1.2, 1.2), 1.0 - _move)
		weapon = how[0]
		turned = how[1]
		if how[2] > 0.0:
			for i in 2:
				_p[Figure.LEG_R + i * 2].x += 0.85 * how[2]
				_p[Figure.SHIN_R + i * 2].x -= 1.3 * how[2]
			low = maxf(low, how[2])
		hand.rotation = Vector3((weapon - _p[Figure.ARM_R].x - _p[Figure.FORE_R].x - PI + 1.05) if weapon > -9.0 else 0.0, 0, how[3])
		_twist = _p[Figure.TORSO].y - twist
	else:
		_twist = 0.0
		if not _hangs: hand.rotation = Vector3.ZERO
	# feet stay on the ground: the hips ride on whichever leg reaches lower
	var l1: float = fig.d.ll * Figure.ELBOW
	var l2: float = fig.d.ll - l1
	var reach := -99.0
	var fz := 0.0
	for leg in [Figure.LEG_R, Figure.LEG_L]:
		var a := _p[leg].x
		var k := a + _p[leg + 1].x
		reach = maxf(reach, (l1 * cos(a) + l2 * cos(k)) * cos(_p[leg].z))
		fz += (l1 * sin(a) + l2 * sin(k)) * 0.5
	# at a run there is a moment with both feet off the ground instead
	lift += lerpf(reach - l1 - l2, -0.6 + 1.1 * absf(sin(phase)), _run * _move) * (1.0 - maxf(maxf(_air, maxf(_fly, _aloft)), maxf(_swim, _sit)))
	back += fz * low * (1.0 - _swim) * (1.0 - _sit)
	lift = lerpf(lift, 8.0 - l1 - l2, _sit)

	# ---- holding and swinging
	swing = maxf(0.0, swing - dt * 3.4)
	if not fighting:
		_p[Figure.ARM_R].x = lerpf(_p[Figure.ARM_R].x, _p[Figure.ARM_R].x * 0.55 + 0.28, _hold * (1.0 - _sit))
		_p[Figure.FORE_R].x += 0.45 * _hold * (1.0 - _run) * (1.0 - _sit)

	# ---- swimming
	var tip := -clampf(speed / 30.0, 0, 1) * 1.1 * _fly * dirf
	tip += (_air_tip + _nod) * _aloft
	var rollz := 0.0
	if _swim > 0.001:
		var go := _vel.length()
		var ahead := -_vel.z > -0.4 or _vel.y > 1.0
		_dive = near(_dive, 1.0 if anim == DIVE else 0.0, 5, dt)
		_prone = near(_prone, smoothstep(0.7, 2.2, maxf(speed, _vel.y)) if ahead else 0.0, 4.5, dt)
		var climb := atan2(_vel.y, maxf(speed, 0.4)) if _dive > 0.5 else 0.12
		_tilt = near(_tilt, -(PI * 0.5 - clampf(climb, -1.3, 1.45)) * _prone - 0.12 * (1.0 - _prone), 6, dt)
		tip = lerpf(tip, _tilt, _swim)
		rollz = _water(dt, go) * _swim
	else:
		_prone = 0.0
		_tilt = 0.0

	# ---- head and shoulders share a look to the side
	var ph := _head.x - _p[Figure.TORSO].x * (1.0 - _swim) - tip
	_p[Figure.TORSO].y += _head.y * 0.22
	_s[Figure.TORSO].y += _head.y * 0.1
	var hx := clampf(ph, -1.3, 1.15)
	var rests := _rest * _sit
	if rests > 0.001: hx = lerpf(hx, hx * 0.3 + REST[_rests].p[2], rests) # the head stays on the cushion
	_p[Figure.HEAD] = Vector3(hx, clampf(_head.y * 0.78 + sw * 0.14 - _twist, -1.35, 1.35), 0) + (_p[Figure.HEAD] if fighting else Vector3.ZERO)
	_s[Figure.HEAD] = Vector3(hx, _head.y * 0.9, 0)

	# ---- whatever hangs loose lags behind
	var hang := clampf(0.05 + speed * 0.13 * maxf(0.0, dirf) - _vel.y * 0.07 * (_air + _swim * 0.6), -0.05, 2.1) + sin(_time * 1.3) * 0.02
	hang = lerpf(hang, 0.35 + sin(_time * 1.9) * 0.14, _swim)
	if _with >= FALL: hang = lerpf(hang, AirMoves.hang(_with, _time, _vel, _dives), _aloft)
	if _sit > 0.5: hang = 0.0
	var n := ceili(dt / 0.02)
	for i in n:
		var h := dt / n
		_cape.y += ((hang + absf(sw) * 0.05 - _cape.x) * 70.0 - _cape.y * 10.0) * h
		_cape.x += _cape.y * h
		_side.y += ((clampf(_turn * 0.09, -0.5, 0.5) - _side.x) * 60.0 - _side.y * 9.0) * h
		_side.x += _side.y * h
	var lean := _p[Figure.TORSO].x * (1.0 - _swim)
	var loose := {Figure.CAPE: Vector3(-_cape.x * 0.75 - lean, 0, _side.x), Figure.CAPE2: Vector3(-_cape.x * 0.5 + _cape.y * 0.05, 0, _side.x * 0.7),
		Figure.HAIR: Vector3(-_cape.x * 0.45 - minf(0.0, hx + lean) * 0.75, 0, _side.x * 0.9 - _p[Figure.HEAD].y * 0.05), Figure.HAIR2: Vector3(-_cape.x * 0.3 + _cape.y * 0.05, 0, _side.x * 0.7)}
	for b in loose:
		_p[b] = loose[b]
		_s[b] = loose[b]
	for leg in 2: # coat tails are pushed by the thighs
		_p[Figure.COAT_R + leg].x = maxf(_p[Figure.LEG_R + leg * 2].x, -0.1) * 0.85 - _cape.x * 0.1
		_s[Figure.COAT_R + leg].x = maxf(_s[Figure.LEG_R + leg * 2].x, -0.1) * 0.85 - _cape.x * 0.1
	_p[Figure.COAT_B].x = minf(minf(_p[Figure.LEG_R].x, _p[Figure.LEG_L].x), 0.0) * 0.6 - _cape.x * 0.35
	_p[Figure.COAT_B].x = lerpf(_p[Figure.COAT_B].x, _p[Figure.LEG_R].x * 0.96, _sit) # who sits, sits on it
	_s[Figure.COAT_B].x = minf(minf(_s[Figure.LEG_R].x, _s[Figure.LEG_L].x), 0.0) * 0.6 - _cape.x * 0.35

	# ---- eating: the hand comes up, a push and a nod for every bite
	var was_bites := Meal.bites(_meal)
	_meal = fposmod(_meal + dt, Game.MEAL) if eating else 0.0
	_eat = Beast.spring(_eat, 1.0 if eating and _meal < Game.MEAL - 0.1 else 0.0, 16.0, 0.6, dt)
	var push := Meal.push(_meal) if eating else 0.0
	if hand.get_child_count(): hand.scale = Vector3.ONE * (1.25 * Meal.left(_meal) if eating and not plate else 1.0)
	var fork := Meal.fork(_meal) if plate else 1.0
	if plate and hand.get_child_count(): hand.get_child(-1).get_child(0).visible = eating and Meal.loaded(_meal)
	if plate: plate.left(Meal.left(_meal) if eating else 0.001 if _eat.x < 0.3 else 0.58)
	if _eat.x > 0.001: _p[Figure.HEAD].x -= (0.05 + 0.16 * push) * _eat.x
	# ---- music: the hands move with the notes, the head with the beat
	_tune = near(_tune, 1.0 if tune != "" else 0.0, 11.0, dt)
	strum = maxf(0.0, strum - dt * 4.5)
	var hit_ := strum * strum
	if _tune > 0.01 and _tune > _eat.x: _p[Figure.HEAD] += Vector3(-0.1 * hit_ - (0.12 if _played != "flute" else 0.0), 0.12 * sin(_time * 1.7), 0.05 * sin(_time * 2.3)) * _tune
	# ---- write it to the skeleton
	for b in Figure.BONES:
		var q := Quaternion.from_euler(_p[b])
		if _swim > 0.001: q = q.slerp(Quaternion.from_euler(_s[b]), _swim)
		if not extra.is_empty() and extra.has(Figure.NAMES[b]): q *= Quaternion.from_euler(extra[Figure.NAMES[b]])
		if _eat.x > 0.001:
			if b == Figure.ARM_R: q = q.slerp(Quaternion.from_euler(Vector3(lerpf(0.35, 0.5, fork) + push * 0.1 + hx * 0.5, lerpf(0.6, 0.95, fork), 0)), minf(_eat.x, 1.15))
			elif b == Figure.FORE_R: q = q.slerp(Quaternion.from_euler(Vector3(lerpf(1.0, 1.42, fork) + push * 0.12, 0, 0)), minf(_eat.x, 1.15))
			elif plate and b == Figure.ARM_L: q = q.slerp(Quaternion.from_euler(Vector3(0.3, -0.45, 0)), minf(_eat.x, 1.0))
			elif plate and b == Figure.FORE_L: q = q.slerp(Quaternion.from_euler(Vector3(1.2, 0, 0)), minf(_eat.x, 1.0))
		if _tune > 0.01 and b >= Figure.ARM_R and b <= Figure.FORE_L:
			var to: Vector3 = TUNE[_played][3 + b - Figure.ARM_R]
			if _played == "flute": to.x += (0.05 if b == Figure.FORE_R else -0.05 if b == Figure.FORE_L else 0.0) * hit_
			elif b == Figure.FORE_R: to += Vector3(0.28, 0, 0.12) * hit_
			elif b == Figure.FORE_L and _played == "guitar": to.x += 0.08 * sin(_time * 3.1)
			q = q.slerp(Quaternion.from_euler(to), _tune)
		if swing > 0.0 and not eating:
			var hit := _chop(1.0 - swing)
			if b == Figure.ARM_R: q = Quaternion.from_euler(Vector3(hit * 1.6, 0, -hit * 0.25)) * q
			elif b == Figure.FORE_R: q *= Quaternion(Vector3.RIGHT, hit * 0.3)
			elif b == Figure.TORSO: q *= Quaternion(Vector3.UP, hit * 0.2)
		skel.set_bone_pose_rotation(b, q)
	if on_bite.is_valid() and eating and Meal.bites(_meal) > was_bites and distance < 24.0: on_bite.call(transform * skel.transform * skel.get_bone_global_pose(Figure.HEAD) * Vector3(0, 0.12, -0.3), Dining.of(hand_id))
	if not fighting or eating: hand.rotation.x = -1.0 * _eat.x # what is eaten stands on the fist
	if plate: plate.basis = (skel.get_bone_global_pose(Figure.FORE_L).basis.orthonormalized().inverse()).scaled(Vector3.ONE * Dining.SCALE) # stays level
	if _hangs: hand.rotation.x = -skel.get_bone_pose_rotation(Figure.ARM_R).get_euler().x - skel.get_bone_pose_rotation(Figure.FORE_R).get_euler().x
	if fight.off: # flat against the arm, or up in front of the body with its face ahead
		var raised: float = maxf(fight.guard, fight.ready * 0.35)
		var lying := Quaternion(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)))
		arm_l.quaternion = lying if raised < 0.01 else lying.slerp(skel.get_bone_global_pose(Figure.FORE_L).basis.get_rotation_quaternion().inverse() * Quaternion.from_euler(Vector3(0.12, 0.16, 0.06)), raised)
	if fight.aim > 0.01 and fight.kind in ["blaster", "rifle", "cannon"]: # the barrel looks where they look
		hand.quaternion = Quaternion.IDENTITY.slerp(skel.get_bone_global_pose(Figure.FORE_R).basis.get_rotation_quaternion().inverse() * Quaternion.from_euler(Vector3(clampf(pitch, -1.2, 1.2) + 0.1 * fight.kick + PI * 0.5, 0, 0)), fight.aim)
	var hip: Vector3 = fig.rest[Figure.HIPS]
	skel.set_bone_pose_position(Figure.HIPS, (hip + Vector3(0, lift, back)) * S)
	var tb := Basis(Vector3.BACK, _bend * _aloft) * Basis(Vector3.RIGHT, tip) * Basis(Vector3.UP, rollz + turned)
	var bob := Vector3(0, sin(_time * 2.1) * 0.05 * (1.0 - _prone) * _swim + sin(_time * 1.4) * 0.06 * _fly, 0)
	if _with == FLIP and _turned < 1.0: tb = Basis(Vector3.RIGHT if _over.x else Vector3.BACK, smoothstep(0.0, 1.0, _turned) * TAU * (_over.x if _over.x else -_over.y)) * tb
	if _with == CHUTE: # body and canopy swing around the middle of the cloth
		var swing_ := Basis(Vector3.BACK, _bend * _aloft) * Basis(Vector3.RIGHT, _nod * _aloft)
		bob += AirMoves.TOP - swing_ * AirMoves.TOP
		if _gear_view: _gear_view.position = PIVOT + AirMoves.TOP - swing_ * AirMoves.TOP
	elif _gear_view: _gear_view.position = PIVOT
	skel.transform = Transform3D(tb.scaled(Vector3.ONE * fig.d.tall), PIVOT - tb * PIVOT + bob + Vector3(0, 0.12 * _swim * _prone * (1.0 - _dive), 0))

	# ---- eyes
	_blink -= dt
	if _blink < 0.0: _blink = 2.2 + randf() * 3.6
	mat.set_shader_parameter("blink", clampf(1.0 - absf(_blink - 0.09) / 0.09, 0, 1) if layers and _mood != "asleep" and distance < 12.0 else 0.0)

var shine: Array = [] ## the light of their weapons, [Ways.looks id, whether it burns longer], [] for that of the metal
var _twist := 0.0 ## how far the shoulders are turned by a stance: the head turns back by that much
## Moves stance, guard and aim along. False when there is nothing of a fight to show.
func _fight(dt: float, anim: int, _pitch: float) -> bool:
	var f := fight
	var before: float = f.t
	f.t += dt
	if f.kind == "hammer" and f.move in [Arms.HEAVY, Arms.SLAM] and distance < 60.0:
		var w := FightMoves.wind(f.kind, f.move)
		if before < w and f.t >= w: FightRing.burst(get_parent(), global_position, 3.4 if f.move == Arms.HEAVY else 2.6)
	f.kick = maxf(0.0, f.kick - dt * 7.0)
	var up: bool = f.kind != "" and not eating
	f.ready = near(f.ready, 1.0 if up and bits & Arms.READY and anim != FLY else 0.0, 11, dt)
	f.guard = near(f.guard, 1.0 if bits & Arms.GUARD else 0.0, 26, dt)
	f.aim = near(f.aim, 1.0 if up and bits & Arms.AIM else 0.0, 18, dt)
	if bits & Arms.STUNNED and f.move != Arms.BROKEN and f.t > 0.4: make(Arms.BROKEN)
	if not bits & Arms.STUNNED and f.move == Arms.BROKEN: f.move = 0
	if bits & Arms.LOADING and f.move != Arms.RELOAD and f.t > 0.2: make(Arms.RELOAD)
	if not bits & Arms.LOADING and f.move == Arms.RELOAD: f.move = 0
	if bow:
		_drawn = minf(1.0, _drawn + dt / draw_time) if bits & Arms.AIM else 0.0
		bow.pull(_drawn if f.aim > 0.4 else 0.0, bits & Arms.AIM != 0)
	var blow: bool = f.move != 0 and f.t < FightMoves.long(f.kind, f.move)
	if blow and distance < 40.0 and Arms.strikes(f.move) and hand.get_child_count():
		if _trail == null:
			_trail = FightTrail.new()
			add_child(_trail)
		_trail.long = shine and shine[1]
		_trail.color = Ways.color(shine[0]) if shine and Game.is_weapon(Data.item(hand_id)) else FightTrail.tint(hand_id)
		_trail.at(self, f, dt)
	elif _trail and _trail.visible: _trail.fade(dt)
	return blow or f.ready > 0.01 or f.guard > 0.01 or f.aim > 0.01 or f.kick > 0.01

## How high the arm is while hitting: quickly up, faster down and a little too far, then it settles.
## Hands of somebody at a table.
func _play(dt: float) -> void:
	_cards = near(_cards, 1.0 if playing else 0.0, 9, dt)
	_act = near(_act, 1.0 if playing_act != "" else 0.0, 13, dt)
	var beat := sin(playing_t * 13.0)
	var l := [Vector3(0.95, 0, 0.12), Vector3(1.05, 0, 0.35)] if has_cards else [Vector3(0.8, 0, 0.1), Vector3(0.6, 0, 0.4)]
	var rest := [Vector3(0.8, 0, -0.05), Vector3(0.6, 0, -0.45)]
	var r := rest
	var body := 0.0
	match playing_act:
		"play": r = [Vector3(lerpf(0.9, 1.35, sin(minf(playing_t * 4.0, PI))), 0, -0.1), Vector3(0.25, 0, -0.1)]
		"draw": r = [Vector3(1.25, 0, 0.25), Vector3(0.3, 0, 0)]
		"call", "wave": r = [Vector3(2.75, 0, 0.35), Vector3(0.35, 0, 0.45 * beat)]
		"think": r = [Vector3(1.0, 0, -0.2), Vector3(1.9, 0, -0.5)]
		"laugh":
			body = 0.16 + 0.07 * beat
			_head.x = maxf(_head.x, 0.25)
		"clap":
			r = [Vector3(1.15, 0, -0.18 + 0.16 * beat), Vector3(0.6, 0, -0.3)]
			if not has_cards: l = [Vector3(1.15, 0, 0.18 - 0.16 * beat), Vector3(0.6, 0, 0.3)]
	var k := _cards * _sit
	_p[Figure.ARM_L] = _p[Figure.ARM_L].lerp(l[0], k)
	_p[Figure.FORE_L] = _p[Figure.FORE_L].lerp(l[1], k)
	_p[Figure.ARM_R] = _p[Figure.ARM_R].lerp(rest[0].lerp(r[0], _act), k)
	_p[Figure.FORE_R] = _p[Figure.FORE_R].lerp(rest[1].lerp(r[1], _act), k)
	_p[Figure.TORSO].x += body * _act

static func _chop(k: float) -> float:
	if k < 0.34: return 1.0 - pow(1.0 - k / 0.34, 2.0)
	if k < 0.54: return lerpf(1.0, -0.22, pow((k - 0.34) / 0.2, 1.6))
	var t := (k - 0.54) / 0.46
	return -0.22 * (1.0 - t) * cos(t * 4.0)

## Smooth path through angles spread evenly over one stroke.
static func keys(k: Array, t: float) -> float:
	var n := k.size()
	var x := fposmod(t, 1.0) * n
	var i := int(x)
	return cubic_interpolate(k[i % n], k[(i + 1) % n], k[(i + n - 1) % n], k[(i + 2) % n], x - i)

var _stroke := 0.0
## Fills _s: treading water, front crawl at the surface, breaststroke below it, and dolphin kicks at a sprint.
func _water(dt: float, go: float) -> float:
	_s.fill(Vector3.ZERO)
	var fast := smoothstep(4.0, 5.0, go) * _dive * _prone
	_stroke = fposmod(_stroke + dt * lerpf(0.62, lerpf(0.42 + go * 0.12, lerpf(0.34 + go * 0.07, 1.25, fast), _dive), _prone), 1000.0)
	var t := _stroke
	var a := t * TAU
	for i in 2:
		var out := 1.0 if i == 0 else -1.0
		var leg := Figure.LEG_R + i * 2
		var arm_ := Figure.ARM_R + i * 2
		var h := a + i * PI
		# treading: hands scull in flat circles, legs pedal
		var tread := [Vector3(0.45 + 0.3 * cos(a * 1.5 + i * 0.6), 0, out * (0.85 + 0.28 * sin(a * 1.5))), Vector3(0.75 + 0.25 * sin(a * 1.5), 0, 0), Vector3(0.5 + 0.4 * sin(h), 0, out * 0.2), Vector3(-0.95 - 0.5 * cos(h), 0, 0)]
		# crawl: one arm reaches while the other pulls, legs flutter
		var pull := fposmod(h, TAU)
		var kick := sin(a * 3.0 + i * PI)
		var crawl := [Vector3(PI - pull, 0, out * 0.1 * sin(pull)), Vector3(0.12 + 1.15 * maxf(0.0, -sin(pull)) + 0.35 * maxf(0.0, sin(pull)), 0, 0), Vector3(0.05 + 0.3 * kick, 0, out * 0.04), Vector3(-0.18 - 0.22 * maxf(0.0, -kick), 0, 0)]
		# breaststroke: glide, pull, tuck, kick
		var breast := [Vector3(keys([3.0, 3.0, 2.3, 1.2, 0.95, 2.3], t), 0, out * keys([0.03, 0.08, 0.85, 0.95, 0.2, 0.05], t)), Vector3(keys([0.05, 0.05, 0.25, 0.9, 1.9, 0.9], t), 0, 0),
			Vector3(keys([0.0, 0.0, 0.02, 0.3, 0.95, 0.4], t), 0, out * keys([0.03, 0.03, 0.05, 0.25, 0.55, 0.5], t)), Vector3(keys([-0.05, -0.05, -0.1, -0.8, -1.75, -0.5], t), 0, 0)]
		var wave := sin(a - 1.1)
		var dolphin := [Vector3(3.02 + 0.08 * sin(a), 0, -out * 0.1), Vector3(0.05, 0, 0), Vector3(0.05 + 0.38 * wave, 0, out * 0.02), Vector3(-0.3 - 0.35 * sin(a - 2.0), 0, 0)]
		var bones := [arm_, arm_ + 1, leg, leg + 1]
		for j in 4:
			# whole turns are mixed as rotations, so an arm never spins the long way round
			var q := Quaternion.from_euler(crawl[j]).slerp(Quaternion.from_euler(breast[j]).slerp(Quaternion.from_euler(dolphin[j]), fast), _dive)
			_s[bones[j]] = Quaternion.from_euler(tread[j]).slerp(q, _prone).get_euler()
	_s[Figure.TORSO].x = 0.12 * sin(a) * fast * _prone + 0.08 * _prone
	_s[Figure.HIPS].x = -0.12 * sin(a - 0.6) * fast * _prone
	return sin(a) * 0.34 * _prone * (1.0 - _dive)
