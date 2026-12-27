class_name Alien
extends Avatar
## Somebody who lives on the station: a person as any other, but moved by the shared clips of AlienMoves, with things in
## their hands and a head that follows whoever comes close. PartAliens says what they do and where they are.

var player := AnimationPlayer.new()
var move := "" ## the clip that plays now
var held := ""
var gaze := Vector2.ZERO ## up and left, how far the head is turned on top of the clip
var gaze_to := Vector2.ZERO
var owed := 0.0 ## time that passed since the last movement
var _props: Array[Node3D] = []
var _bones := {}

func _init() -> void:
	super()
	background = true
	skel.name = "skel"
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(player)
	player.root_node = NodePath("..")
	_bones.fore_r = hand
	for b in ["fore_l", "torso"]:
		var at := BoneAttachment3D.new()
		skel.add_child(at)
		at.bone_name = b
		var n := Node3D.new()
		at.add_child(n)
		_bones[b] = n

func ready_to_show() -> bool: return fig != null and near_mesh.mesh != null

## Finishes what was built in another thread. True once there is somebody to see.
func built() -> bool:
	if _job: _collect()
	return ready_to_show()

func _build() -> void:
	super()
	if fig == null: return
	skel.motion_scale = fig.d.ll / AlienMoves.LEG
	_bones.fore_l.position = hand.position
	_bones.torso.position = Vector3(0, fig.d.th * 0.42, 0) * S

func set_near(blocks: float) -> void:
	near_mesh.visibility_range_end = blocks
	far_mesh.visibility_range_begin = blocks

## Starts a move, softly from whatever was going on. offset: where in the clip to begin, in seconds.
func act(id: String, speed := 1.0, blend := 0.3, offset := -1.0) -> void:
	if move == id:
		player.speed_scale = speed
		return
	if not player.has_animation_library(""):
		var lib := AlienMoves.library()
		if lib == null: return
		player.add_animation_library("", lib)
	move = id
	player.speed_scale = speed
	player.play(id, blend)
	if offset >= 0.0: player.seek(fposmod(offset, AlienMoves.LIST[id][0]), false)

func stand_on(id: String) -> void: _put(id, self)
func _put(id: String, at: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var how: Array = AlienProps.HOLD[id]
	var art := AlienProps.get_prop(id)
	m.mesh = art[0]
	m.material_override = art[1]
	m.position = how[1]
	m.rotation = how[2]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 34.0
	at.add_child(m)
	return m

## Takes something in the hand, "" puts it away.
func carry(id: String) -> void:
	if held == id: return
	held = id
	for n in _props: n.queue_free()
	_props.clear()
	if id == "": return
	var dish := id.trim_prefix("tray:") if id.begins_with("tray:") else "" # with something on it
	if dish: id = "tray"
	for b in {"hand": ["fore_r"], "both": ["fore_r", "fore_l"], "chest": ["torso"]}[AlienProps.HOLD[id][0]]: _props.append(_put(id, _bones[b]))
	if dish:
		var n := Dining.thing(dish)
		n.scale = Vector3.ONE * 0.5
		n.position.y = 0.02
		_props[0].add_child(n)

func _process(_dt: float) -> void: pass

## Moves on by the time that is owed.
func live(dt: float) -> void:
	if move == "" or fig == null: return
	player.advance(dt)
	gaze = gaze.lerp(gaze_to, 1.0 - exp(-7.0 * dt))
	if gaze.length_squared() > 0.0004:
		skel.set_bone_pose_rotation(Figure.HEAD, Quaternion.from_euler(Vector3(gaze.x, gaze.y, 0)) * skel.get_bone_pose_rotation(Figure.HEAD))
		skel.set_bone_pose_rotation(Figure.TORSO, Quaternion(Vector3.UP, gaze.y * 0.25) * skel.get_bone_pose_rotation(Figure.TORSO))
	if distance < 12.0:
		_blink -= dt
		if _blink < 0.0: _blink = 2.2 + randf() * 3.6
		mat.set_shader_parameter("blink", 1.0 if move == "sit_nap" or move == "lotus" or move == "float" else clampf(1.0 - absf(_blink - 0.09) / 0.09, 0, 1))
