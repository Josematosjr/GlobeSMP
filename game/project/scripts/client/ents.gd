class_name Ents
extends Node3D
## Everything that moves apart from the local player: other people, animals, vehicles, crash pods.

var c
var view: View
var people := {} ## peer -> {node, card, b, pos, yaw, ...}
var ships := {} ## id -> server record plus node
var beasts := {}
var pods := {}
var bits: Array = []
var bit_mesh := BoxMesh.new()
var pod_wait := 0.0

func setup(client) -> void:
	add_child(blobs)
	c = client
	view = c.view
	bit_mesh.size = Vector3.ONE * 0.11

func clear() -> void:
	for d in [people, ships, beasts, pods]:
		for k in d: if d[k].get("node"): d[k].node.queue_free()
		d.clear()

# ------------------------------------------------------------------ server news
func who(k: Dictionary) -> void:
	if k.peer == c.me:
		c.player.avatar.set_skin(k.skin)
		c.player.avatar.set_gear(k.head, k.body, k.back)
		return
	if not people.has(k.peer):
		var a := Avatar.new()
		a.background = true
		add_child(a)
		var t := Label3D.new()
		t.render_priority = 30 # above clouds and glass
		t.outline_render_priority = 29
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.no_depth_test = true
		t.fixed_size = true
		t.pixel_size = 0.0011
		t.font_size = 26
		t.outline_size = 8
		t.position.y = 2.15
		a.add_child(t)
		a.visible = false
		people[k.peer] = {"node": a, "label": t, "b": -9, "pos": [0.0, 0.0, 0.0], "tp": [0.0, 0.0, 0.0], "yaw": 0.0, "tyaw": 0.0, "body": 0.0, "tbody": 0.0, "v": Vector3.ZERO, "at": 0.0, "swings": -1, "pitch": 0.0, "anim": 0, "hand": "", "veh": ""}
	var p: Dictionary = people[k.peer]
	p.card = k
	p.label.text = ("[%s] " % k.tag if k.tag else "") + k.name
	p.node.set_gear(k.head, k.body, k.back)
	p.node.set_skin(k.skin)

func gone(peer: int) -> void:
	if people.has(peer):
		people[peer].node.queue_free()
		people.erase(peer)

func ship(s: Dictionary) -> void:
	if ships.has(s.id):
		var old: Dictionary = ships[s.id]
		s.node = old.node
		if s.id == c.player.veh and c.player.pilot and s.pilot != 0: # the pilot's own screen is ahead of the server
			for k in ["b", "pos", "q"]: s[k] = old[k]
		s.show = old.get("show", s.pos) if old.b == s.b and Space.dist(old.get("show", s.pos), s.pos) < 200.0 or old.has("ferry") else s.pos
		for k in ["ferry", "turn"]: if old.has(k): s[k] = old[k]
	else:
		s.node = Vehicle.new().build(s.item)
		add_child(s.node)
		s.show = s.pos
	ships[s.id] = s

## A ship starts flying by itself: called, or left in the air. See ferry.gd.
func ferry(plan: Dictionary) -> void:
	if ships.has(plan.id): ships[plan.id].ferry = plan

func ship_gone(id: String) -> void:
	if ships.has(id):
		ships[id].node.queue_free()
		ships.erase(id)

func states(d: Array) -> void: # time, players, animals
	for e in d[1]:
		var p: Dictionary = people.get(e[0], {})
		if p.is_empty(): continue
		var at := [e[2], e[3], e[4]]
		if p.b != e[1] or Space.dist(p.pos, at) > 60: p.pos = at.duplicate()
		var gap: float = d[0] - p.at
		if p.b == e[1] and gap > 0.01 and gap < 0.5: # speed between two reports, for gliding on and for the feet
			var go := Vector3(Space.wrap_dx(Data.planets[e[1]], at[0] - p.last[0]) if e[1] >= 0 else at[0] - p.last[0], at[1] - p.last[1], at[2] - p.last[2]) / gap
			p.v = p.v.lerp(go, 0.6) if go.length() < 60.0 else Vector3.ZERO
		elif gap > 0.01: p.v = Vector3.ZERO
		if gap != 0.0:
			p.at = d[0]
			p.last = at.duplicate()
		p.b = e[1]
		p.tp = at
		p.tyaw = e[5]
		p.tbody = e[12] if e.size() > 12 else e[5]
		if e.size() > 13:
			if p.swings >= 0 and p.swings != e[13]: p.node.swing = 1.0
			p.swings = e[13]
		p.pitch = e[6]
		p.anim = e[7]
		p.hand = e[8]
		p.veh = e[9]
		p.seen = c.now
		if e[11] and ships.has(e[9]):
			var s: Dictionary = ships[e[9]]
			if s.b != e[1]: s.show = at.duplicate()
			s.b = e[1]
			s.pos = at
			s.q = e[10]
			s.moving = c.now
	for a in d[2]:
		var x: Dictionary = beasts.get(a[0], {})
		if x.is_empty():
			x = {"node": make_beast(a[1]), "turn": beasts.size(), "far": false, "kind": a[1], "pos": [a[2], a[3], a[4]], "yaw": a[5], "phase": randf() * 9.0, "sp": 0.0}
			beasts[a[0]] = x
		x.tp = [a[2], a[3], a[4]]
		x.tyaw = a[5]
		x.hurt = a[6]
		x.b = view.body
		x.seen = c.now

# ------------------------------------------------------------------ animals built from boxes
static var beast_mats := {}
static func bmat(col: Color) -> StandardMaterial3D:
	if not beast_mats.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 1.0
		beast_mats[col] = m
	return beast_mats[col]

static func beast(k: Dictionary) -> Node3D:
	var root := Node3D.new()
	var w := float(k.size[0]); var h := float(k.size[1]); var d := float(k.size[2])
	var c1 := Color(k.color)
	var c2 := Color(k.get("color2", k.color))
	var box := func(size: Vector3, pos: Vector3, col: Color, parent: Node3D = root) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		m.mesh = b
		m.position = pos
		m.material_override = bmat(col)
		parent.add_child(m)
		return m
	var joint := func(n: String, pos: Vector3) -> Node3D:
		var j := Node3D.new()
		j.name = n
		j.position = pos
		root.add_child(j)
		return j
	var eyes := func(p: Node3D, half: float, y: float, z: float, s: float) -> void:
		for i in [-1, 1]: box.call(Vector3(s * 0.4, s, s), Vector3(half * i, y, z), Color(0.06, 0.06, 0.08), p)
	match k.get("body", "quadruped"):
		"shark": # long and pointed, seals and dolphins too
			var seal: bool = k.id == "seal"
			var warm: bool = seal or k.id in ["dolphin", "blue_whale"] # their tails lie flat
			box.call(Vector3(w, h * 0.72, d * 0.42), Vector3(0, h * 0.46, d * 0.06), c1)
			box.call(Vector3(w * 0.84, h * 0.2, d * 0.5), Vector3(0, h * 0.14, d * 0.08), c2)
			box.call(Vector3(w * 0.78, h * 0.56, d * 0.18), Vector3(0, h * 0.48, d * 0.35), c1)
			box.call(Vector3(w * 0.5, h * 0.32, d * 0.12), Vector3(0, h * 0.5, d * 0.47), c1.lightened(0.06) if not seal else c2)
			for i in [-1, 1]:
				box.call(Vector3(w * 0.7, h * 0.07, d * 0.15), Vector3(w * 0.72 * i, h * 0.24, d * 0.1), c1.darkened(0.14)).rotation = Vector3(0, 0.5 * i, -0.35 * i)
				if not warm: for j in 3: box.call(Vector3(0.02, h * 0.24, d * 0.012), Vector3(w * 0.505 * i, h * 0.46, d * (0.2 - j * 0.035)), c1.darkened(0.4))
			if not seal: box.call(Vector3(w * 0.1, h * (0.24 if d > 6.0 else 0.52), d * (0.05 if d > 6.0 else 0.14)), Vector3(0, h * (0.84 if d > 6.0 else 0.98), d * (-0.08 if d > 6.0 else 0.02)), c1.darkened(0.12)).rotation.x = -0.45
			var t: Node3D = joint.call("fluke" if warm else "tail", Vector3(0, h * 0.46, -d * 0.14))
			box.call(Vector3(w * 0.66, h * 0.5, d * 0.18), Vector3(0, 0, -d * 0.07), c1, t)
			box.call(Vector3(w * 0.36, h * 0.3, d * 0.16), Vector3(0, 0, -d * 0.2), c1, t)
			if warm: for i in [-1, 1]: box.call(Vector3(w * 0.5, h * 0.08, d * 0.13), Vector3(w * 0.26 * i, 0, -d * 0.31), c1.darkened(0.14), t).rotation.y = 0.5 * i
			else:
				box.call(Vector3(w * 0.1, h * 0.7, d * 0.12), Vector3(0, h * 0.3, -d * 0.32), c1.darkened(0.12), t).rotation.x = -0.6
				box.call(Vector3(w * 0.1, h * 0.4, d * 0.1), Vector3(0, -h * 0.16, -d * 0.3), c1.darkened(0.12), t).rotation.x = 0.6
			eyes.call(root, w * 0.4, h * 0.6, d * 0.37, minf(0.1, h * 0.14))
		"ray": # wings that beat, a thin tail
			box.call(Vector3(w * 0.34, h, d * 0.62), Vector3(0, h * 0.5, d * 0.06), c1)
			box.call(Vector3(w * 0.28, h * 0.3, d * 0.5), Vector3(0, h * 0.02, d * 0.06), c2)
			for i in [-1, 1]:
				box.call(Vector3(w * 0.05, h * 0.5, d * 0.16), Vector3(w * 0.13 * i, h * 0.4, d * 0.43), c1.darkened(0.15))
				var wg: Node3D = joint.call("fin%d" % i, Vector3(w * 0.16 * i, h * 0.5, d * 0.06))
				box.call(Vector3(w * 0.2, h * 0.5, d * 0.5), Vector3(w * 0.09 * i, 0, 0), c1, wg)
				box.call(Vector3(w * 0.14, h * 0.36, d * 0.32), Vector3(w * 0.25 * i, 0, -d * 0.04), c1.lerp(c2, 0.15), wg)
				box.call(Vector3(w * 0.08, h * 0.24, d * 0.16), Vector3(w * 0.34 * i, 0, -d * 0.1), c1.lerp(c2, 0.3), wg)
			var t: Node3D = joint.call("tail", Vector3(0, h * 0.5, -d * 0.24))
			box.call(Vector3(w * 0.03, h * 0.16, d * 0.5), Vector3(0, 0, -d * 0.24), c1.darkened(0.2), t)
			eyes.call(root, w * 0.175, h * 0.7, d * 0.28, 0.07)
		"jelly": # a bell with a skirt and hanging arms
			box.call(Vector3(w * 0.6, h * 0.12, d * 0.6), Vector3(0, h * 0.94, 0), c1.lightened(0.25))
			box.call(Vector3(w, h * 0.24, d), Vector3(0, h * 0.76, 0), c1)
			box.call(Vector3(w * 0.86, h * 0.08, d * 0.86), Vector3(0, h * 0.61, 0), c2)
			var t: Node3D = joint.call("arms", Vector3(0, h * 0.58, 0))
			for i in 4:
				var a := Vector3([-1, 1, -1, 1][i] * w * 0.32, 0, [-1, -1, 1, 1][i] * d * 0.32)
				var l: float = h * [0.5, 0.38, 0.42, 0.56][i]
				box.call(Vector3(w * 0.08, l, w * 0.08), a - Vector3(0, l * 0.5, 0), c1.lightened(0.12), t)
			for i in 2: box.call(Vector3(w * 0.16, h * 0.34, w * 0.16), Vector3((i - 0.5) * w * 0.26, -h * 0.17, 0), c2, t)
		"squid":
			if k.id.ends_with("eel"):
				box.call(Vector3(w, h, d * 0.2), Vector3(0, h * 0.5, d * 0.38), c1)
				box.call(Vector3(w * 0.8, h * 0.3, d * 0.14), Vector3(0, h * 0.2, d * 0.44), c2)
				box.call(Vector3(w * 0.84, h * 0.84, d * 0.3), Vector3(0, h * 0.5, d * 0.14), c1.darkened(0.08))
				for i in 4: box.call(Vector3(w * 0.88, h * 0.2, d * 0.03), Vector3(0, h * 0.62, d * (0.28 - i * 0.09)), c2)
				var t: Node3D = joint.call("tail", Vector3(0, h * 0.5, 0))
				box.call(Vector3(w * 0.66, h * 0.7, d * 0.28), Vector3(0, 0, -d * 0.13), c1, t)
				box.call(Vector3(w * 0.4, h * 0.9, d * 0.24), Vector3(0, 0, -d * 0.36), c2, t)
				eyes.call(root, w * 0.5, h * 0.7, d * 0.4, 0.07)
			else:
				box.call(Vector3(w * 0.62, h * 0.7, d * 0.4), Vector3(0, h * 0.5, d * 0.18), c1)
				box.call(Vector3(w * 0.36, h * 0.44, d * 0.12), Vector3(0, h * 0.5, d * 0.43), c1.lightened(0.08))
				for i in [-1, 1]: box.call(Vector3(w * 0.4, h * 0.1, d * 0.16), Vector3(w * 0.4 * i, h * 0.5, d * 0.36), c2).rotation.y = -0.5 * i
				box.call(Vector3(w * 0.5, h * 0.56, d * 0.12), Vector3(0, h * 0.5, -d * 0.07), c2)
				var t: Node3D = joint.call("tail", Vector3(0, h * 0.5, -d * 0.12))
				for i in 6:
					var l: float = d * (0.36 if i < 4 else 0.46)
					box.call(Vector3(w * 0.1, w * 0.1, l), Vector3([-1, 1, -1, 1, 0, 0][i] * w * 0.2, [-1, -1, 1, 1, 1, -1][i] * h * (0.16 if i < 4 else 0.24), -l * 0.5), c1.darkened(0.1 + 0.05 * (i % 2)), t)
				eyes.call(root, w * 0.27, h * 0.5, -d * 0.07, 0.13)
		"fish", "whale", "dolphin":
			var flat := h < w * 0.4
			box.call(Vector3(w * (0.5 if flat else 1.0), h, d * 0.62), Vector3(0, h / 2, d * 0.1), c1)
			box.call(Vector3(w * (0.4 if flat else 0.8), h * 0.4, d * 0.6), Vector3(0, h * 0.18, d * 0.12), c2)
			box.call(Vector3(w * 0.5, h * 0.6, d * 0.2), Vector3(0, h / 2, d * 0.45), c1)
			var t: Node3D = joint.call("tail", Vector3(0, h / 2, -d * 0.2))
			box.call(Vector3(w * 0.4, h * 0.5, d * 0.2), Vector3(0, 0, -d * 0.08), c1, t)
			if k.body in ["whale", "dolphin"] or d > 1.8: box.call(Vector3(w * 1.2, h * 0.12, d * 0.12), Vector3(0, 0, -d * 0.22), c1, t)
			else: box.call(Vector3(w * 0.15, h * 1.0, d * 0.15), Vector3(0, 0, -d * 0.22), c2, t)
			for i in [-1, 1]:
				if flat: box.call(Vector3(w * 0.4, h * 0.4, d * 0.4), Vector3(w * 0.38 * i, h * 0.5, d * 0.1), c2)
				else: box.call(Vector3(w * 0.5, h * 0.08, d * 0.14), Vector3(w * 0.6 * i, h * 0.3, d * 0.2), c2)
			eyes.call(root, w * (0.26 if flat else 0.5), h * 0.6, d * 0.34, minf(0.12, h * 0.2))
		"bird":
			box.call(Vector3(w, h * 0.42, d * 0.8), Vector3(0, h * 0.45, 0), c1)
			var hd: Node3D = joint.call("head", Vector3(0, h * 0.62, d * 0.34))
			box.call(Vector3(w * 0.55, h * 0.36, d * 0.36), Vector3(0, h * 0.16, 0), c1, hd)
			box.call(Vector3(w * 0.2, h * 0.1, d * 0.24), Vector3(0, h * 0.13, d * 0.26), Color(0.95, 0.65, 0.2), hd)
			eyes.call(hd, w * 0.28, h * 0.2, d * 0.08, 0.05)
			for i in [-1, 1]:
				var wg: Node3D = joint.call("wing%d" % i, Vector3(w * 0.5 * i, h * 0.6, 0))
				box.call(Vector3(0.05, h * 0.36, d * 0.6), Vector3(0.02 * i, -h * 0.16, 0), c2, wg)
				var lg: Node3D = joint.call("leg%d" % i, Vector3(w * 0.22 * i, h * 0.26, 0))
				box.call(Vector3(0.06, h * 0.26, 0.06), Vector3(0, -h * 0.13, 0), Color(0.9, 0.6, 0.2), lg)
		"crab", "turtle":
			box.call(Vector3(w, h * 0.6, d * 0.8), Vector3(0, h * 0.6, 0), c1)
			box.call(Vector3(w * 0.4, h * 0.4, d * 0.3), Vector3(0, h * 0.55, d * 0.5), c2)
			for i in [-1, 1]:
				for j in 3 if k.body == "crab" else 2:
					var lg: Node3D = joint.call("leg%d%d" % [i, j], Vector3(w * 0.45 * i, h * 0.4, d * (0.3 - j * 0.3)))
					box.call(Vector3(w * 0.3, h * 0.2, d * 0.12), Vector3(w * 0.12 * i, -h * 0.2, 0), c2, lg)
			if k.body == "turtle":
				box.call(Vector3(w * 0.72, h * 0.22, d * 0.56), Vector3(0, h * 0.98, -d * 0.02), c1.lightened(0.1))
				eyes.call(root, w * 0.2, h * 0.64, d * 0.58, 0.07)
			else: eyes.call(root, w * 0.15, h * 0.95, d * 0.4, 0.07)
		_:
			var leg := h * 0.45
			var tall := h > d * 1.5
			var bh := h * (0.3 if tall else 0.42)
			if tall: leg = h * 0.42
			box.call(Vector3(w, bh, d * 0.72), Vector3(0, leg + bh / 2, -d * 0.06), c1)
			var big: bool = k.id == "elephant"
			if k.id in ["cow", "jaguar", "giraffe"]: # markings
				var n := 2 if k.id == "cow" else 4
				for i in n:
					var sz := bh * (0.5 if n == 2 else 0.3)
					box.call(Vector3(w * 1.02, sz * (0.8 + 0.3 * (i % 2)), sz * 1.1), Vector3(0, leg + bh * (0.35 + 0.35 * (i % 2)), d * (0.2 - 0.5 * i / (n - 1.0))), c2)
			elif not big: box.call(Vector3(w * 0.9, bh * 0.3, d * 0.6), Vector3(0, leg + bh * 0.1, -d * 0.06), c1.lerp(c2, 0.6))
			var hd: Node3D = joint.call("head", Vector3(0, leg + bh * 0.85, d * 0.3))
			var top := h - leg - bh * 0.85
			if tall: box.call(Vector3(w * 0.32, top, w * 0.34), Vector3(0, top * 0.45, w * 0.1), c1, hd)
			var hy := top * (0.9 if tall else 0.45)
			box.call(Vector3(w * 0.56, minf(h * 0.3, w * 0.6), d * 0.26), Vector3(0, hy, d * 0.12), c1, hd)
			box.call(Vector3(w * 0.36, w * 0.24, d * 0.12), Vector3(0, hy - w * 0.12, d * 0.28), c1.darkened(0.08) if big else c2, hd)
			eyes.call(hd, w * 0.28, hy + w * 0.08, d * 0.18, clampf(w * 0.1, 0.04, 0.14))
			for i in [-1, 1]:
				if not big: box.call(Vector3(w * 0.12, w * 0.2, w * 0.08), Vector3(w * 0.22 * i, hy + minf(h * 0.3, w * 0.6) * 0.6, d * 0.06), c2, hd)
				if k.id in ["deer", "reindeer", "amber_deer", "goat", "shale_goat"]: box.call(Vector3(0.05, h * 0.26, 0.05), Vector3(w * 0.18 * i, hy + h * 0.24, d * 0.02), Color(0.75, 0.68, 0.55), hd).rotation.z = -0.35 * i
				for j in [-1, 1]:
					var lg: Node3D = joint.call("leg%d%d" % [i, j], Vector3(w * 0.32 * i, leg, d * 0.26 * j - d * 0.05))
					box.call(Vector3(w * 0.26, leg, w * 0.28), Vector3(0, -leg / 2, 0), c1.darkened(0.12), lg)
			if k.id == "lion": box.call(Vector3(w * 0.86, h * 0.56, d * 0.14), Vector3(0, hy, d * 0.02), c2, hd)
			if big:
				box.call(Vector3(w * 0.2, h * 0.28, w * 0.2), Vector3(0, hy - h * 0.16, d * 0.34), c1.darkened(0.08), hd)
				box.call(Vector3(w * 0.15, h * 0.26, w * 0.15), Vector3(0, hy - h * 0.42, d * 0.36), c1.darkened(0.12), hd)
				for i in [-1, 1]:
					box.call(Vector3(w * 0.42, h * 0.32, w * 0.08), Vector3(w * 0.46 * i, hy, d * 0.0), c1.darkened(0.16), hd).rotation.y = 0.5 * i
					box.call(Vector3(w * 0.06, w * 0.06, d * 0.16), Vector3(w * 0.18 * i, hy - h * 0.12, d * 0.36), c2, hd).rotation.x = -0.4
			var t: Node3D = joint.call("tail", Vector3(0, leg + bh * 0.8, -d * 0.42))
			box.call(Vector3(w * 0.12, bh * 0.7, w * 0.12), Vector3(0, -bh * 0.3, 0), c2, t)
	return root

# ------------------------------------------------------------------ one mesh per moving part
const FAR := 40.0 ## beyond this many blocks: animals are one piece without shadow
static var models := {} ## kind -> {parts: [[mesh, place, swing kind, direction]], whole: mesh}
static var paint: StandardMaterial3D

## Melts all boxes under a node into one mesh. Their colours move into the corners, so all animals share one material.
static func melt(from: Node3D, into: Array, at := Transform3D(), deep := true) -> void:
	for ch in from.get_children():
		if not ch is Node3D: continue
		if ch is MeshInstance3D:
			var a: Array = ch.mesh.surface_get_arrays(0)
			var t: Transform3D = at * ch.transform
			var turned := t.basis.inverse().transposed()
			var base: int = into[0].size()
			var col: Color = ch.material_override.albedo_color
			for v in a[Mesh.ARRAY_VERTEX]:
				into[0].append(t * v)
				into[2].append(col)
			for n in a[Mesh.ARRAY_NORMAL]: into[1].append((turned * n).normalized())
			for i in a[Mesh.ARRAY_INDEX]: into[3].append(base + i)
			melt(ch, into, t, deep)
		elif deep: melt(ch, into, at * ch.transform, deep)
static func melted(from: Node3D, deep: bool, shine := Color.BLACK) -> ArrayMesh:
	var into := [[], [], [], []] # corners, normals, colours, order
	melt(from, into, Transform3D(), deep)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array(into[0])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array(into[1])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray(into[2])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(into[3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if not paint:
		paint = StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 1.0
	var own := paint
	if shine != Color.BLACK: # some animals of dark places shine by themselves
		own = paint.duplicate()
		own.emission_enabled = true
		own.emission = shine
	m.surface_set_material(0, own)
	return m

static func model(kind: int) -> Dictionary:
	if models.has(kind): return models[kind]
	var k: Dictionary = Data.animals[kind]
	var root := beast(k)
	var parts := []
	var shine := Color(k.color) * float(k.get("glow", 0.0))
	for j in root.get_children():
		if j is MeshInstance3D: continue
		var n := String(j.name)
		var way := 1.0
		var how := ""
		if n.begins_with("leg"):
			how = "leg"
			way = 1.0 if n.ends_with("11") or n.ends_with("-1-1") or n == "leg1" else -1.0
		elif n.begins_with("wing"):
			how = "wing" if k.habitat == "air" else ""
			way = -1.0 if n.ends_with("-1") else 1.0
		elif n.begins_with("fin"):
			how = "fin"
			way = -1.0 if n.ends_with("-1") else 1.0
		elif n in ["tail", "head", "fluke", "arms"]: how = n
		parts.append([melted(j, true, shine), j.position, how, way])
	models[kind] = {"parts": parts, "body": melted(root, false, shine), "whole": melted(root, true, shine)}
	root.free()
	return models[kind]

## The body, with a child for each moving part.
func make_beast(kind: int) -> MeshInstance3D:
	var m := model(kind)
	var root := MeshInstance3D.new()
	root.mesh = m.body
	for p in m.parts:
		var j := MeshInstance3D.new()
		j.mesh = p[0]
		j.position = p[1]
		root.add_child(j)
	add_child(root)
	return root

func _beast_far(a: Dictionary, far: bool) -> void:
	a.far = far
	var m := model(a.kind)
	a.node.mesh = m.whole if far else m.body
	a.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for j in a.node.get_children(): j.visible = not far

# ------------------------------------------------------------------ every frame
var frame := 0
var blobs := Blobs.new()
func step(dt: float) -> void:
	var k := 1.0 - exp(-11.0 * dt)
	var eye := view.cam.position
	frame += 1
	for id in people:
		var p: Dictionary = people[id]
		var fresh: bool = c.now - p.get("seen", -99.0) < 3.0
		p.node.visible = fresh and p.veh == "" and near(p.b, p.pos, 260)
		if c.now - p.get("seen", -99.0) < 0.2 and p.veh == "": for i in 3: p.tp[i] += p.v[i] * dt
		p.pos = mixp(p.b, p.pos, p.tp, k)
		if not p.node.visible: continue
		p.yaw = lerp_angle(p.yaw, p.tyaw, k)
		var was: float = p.body
		p.body = lerp_angle(p.body, p.tbody, k)
		p.node.transform = view.appear(p.b, p.pos) * Transform3D(Basis(Vector3.UP, p.body), Vector3.ZERO)
		p.node.distance = p.node.position.distance_to(eye)
		p.node.animate(dt, p.anim, p.pitch, {"vel": p.v.rotated(Vector3.UP, -p.body), "head": angle_difference(p.body, p.yaw), "turn": angle_difference(was, p.body) / maxf(dt, 0.001)})
		p.node.hold(p.hand)
	for id in ships: _craft(ships[id], dt, k)
	for id in beasts.keys():
		var a: Dictionary = beasts[id]
		if c.now - a.seen > 1.5 or a.b != view.body:
			a.node.queue_free()
			beasts.erase(id)
			continue
		var before: Array = a.pos
		a.pos = mixp(a.b, a.pos, a.tp, 1.0 - exp(-7.0 * dt))
		a.sp = lerpf(a.sp, Vector2(a.pos[0] - before[0], a.pos[2] - before[2]).length() / maxf(dt, 0.001), 0.1)
		a.yaw = lerp_angle(a.yaw, a.tyaw, 1.0 - exp(-5.0 * dt))
		a.phase += dt * (2.0 + a.sp * 3.2)
		a.node.transform = view.appear(a.b, a.pos) * Transform3D(Basis(Vector3.UP, a.yaw), Vector3.ZERO)
		var off: float = a.node.position.distance_squared_to(eye)
		if a.far != (off > FAR * FAR): _beast_far(a, not a.far)
		if a.far or (off > 400.0 and (frame + int(a.turn)) % 2): continue
		var sw := sin(a.phase) * clampf(a.sp * 0.35, 0, 0.7)
		var i := 0
		for q in models[a.kind].parts:
			var j: Node3D = a.node.get_child(i)
			i += 1
			match q[2]:
				"leg": j.rotation.x = sw * q[3]
				"tail": j.rotation.y = sin(a.phase) * 0.35
				"fluke": j.rotation.x = sin(a.phase * 0.8) * 0.28
				"fin": j.rotation.z = (sin(a.phase * 0.7) * 0.45 + 0.05) * q[3]
				"arms": j.scale = Vector3(1.0 - 0.14 * sin(a.phase), 1.0 + 0.12 * sin(a.phase), 1.0 - 0.14 * sin(a.phase))
				"wing": j.rotation.z = (sin(a.phase * 4.0) * 0.9 + 0.6) * q[3]
				"head": j.rotation.x = sin(a.phase * 0.3) * 0.08
	for i in range(bits.size() - 1, -1, -1):
		var b: Array = bits[i]
		b[2] -= dt
		if b[2] <= 0:
			b[0].queue_free()
			bits.remove_at(i)
			continue
		b[1].y -= 16 * dt
		b[0].position += b[1] * dt
		b[0].scale = Vector3.ONE * minf(1, b[2] * 3)
	if not view.shadows: # Low has no sun shadows
		var who_ := [[c.player.avatar, 1.5]] if c.player.avatar.visible else []
		for id in people: if people[id].node.visible: who_.append([people[id].node, 1.5])
		for id in beasts: who_.append([beasts[id].node, 1.1 + 1.6 * float(Data.animals[beasts[id].kind].size[0])])
		blobs.step(view, who_)
	else: blobs.visible = false
	pod_wait -= dt
	if pod_wait <= 0:
		pod_wait = 0.7
		_pods()

func _craft(s: Dictionary, dt: float, k: float) -> void:
	var p: Player = c.player
	var n: Vehicle = s.node
	if s.id == p.veh and view.body == s.b: # the one we sit in is ahead of the server
		s.show = p.pos()
		n.visible = p.third > 0
		n.transform = Transform3D(Basis(p.q), p.l)
		var ship: bool = p.veh_info().get("kind", "") == "ship"
		if ship:
			n.thrust(maxf(p.flight.push, p.fx.heat), maxf(p.flight.boost, p.fx.heat * 0.45 + p.fx.warp * 0.3), p.flight.up, p.fx.heat)
			n.set_gear(p.flight.gear)
		else: n.roll(dt, p.speed * dt, p.steer)
		return
	var push := 0.0
	var boost := 0.0
	var up := 0.0
	var gear := 1.0
	var was: Array = s.show
	if s.has("ferry"):
		var o := Ferry.at(s.ferry, view.time)
		s.show = o.pos
		s.turn = o.q
		push = o.push; boost = o.boost; up = o.up; gear = o.gear
		s.b = s.ferry.b
		p.fx.dust(s.id, s.b, o.pos, up, dt)
		if o.done:
			s.show = s.ferry.to.duplicate()
			s.erase("ferry")
	else:
		s.show = mixp(s.b, s.show, s.pos, k)
		var q := Quaternion(s.q[0], s.q[1], s.q[2], s.q[3]).normalized()
		s.turn = (s.get("turn", q) as Quaternion).slerp(q, k)
		if s.q.size() > 7 and s.pilot != 0 and c.now - s.get("moving", -9.0) < 1.5:
			push = s.q[4]; boost = s.q[5]; up = s.q[6]; gear = s.q[7]
	n.visible = s.b >= -1 and near(s.b, s.show, 2400 if push + up > 0.05 else 1200) # below: it waits for its pilot
	if s.get("stored", false) and int(s.get("bay", -1)) < 0: n.visible = false # the hangar shows eight
	if not n.visible: return
	n.transform = view.appear(s.b, s.show) * Transform3D(Basis(s.turn), Vector3.ZERO)
	n.thrust(push, boost, up, 0.0)
	n.set_gear(gear)
	if s.b >= 0 and Ships.is_ship(s.item) == false:
		var d := Vector3(Space.wrap_dx(Data.planets[s.b], s.show[0] - was[0]), 0, s.show[2] - was[2])
		n.roll(dt, -(Basis(s.turn).z.dot(d)), 0.0)

func shift(s: Vector3) -> void: for b in bits: b[0].position -= s

func mixp(b: int, a: Array, t: Array, k: float) -> Array:
	var dx: float = t[0] - a[0]
	if b >= 0: dx = Space.wrap_dx(Data.planets[b], dx)
	return [a[0] + dx * k, a[1] + (t[1] - a[1]) * k, a[2] + (t[2] - a[2]) * k]

func near(b: int, p: Array, r: float) -> bool:
	if b == view.body: return (view.loc(p) - view.cam.position).length() < r
	if b >= 0 and view.body >= 0: return false
	var s := p if b < 0 else Space.to_space(Data.planets[b], p[0], p[1], p[2], view.time)
	return Space.dist(s, view.eye_space) < r

func _pods() -> void:
	var keep := {}
	if view.body >= 0 and view.cam.position.y < 900:
		var pl: Dictionary = Data.planets[view.body]
		var s: PackedInt32Array = Data.sites[pl.id]
		var w := view.here()
		for i in range(0, s.size(), 2):
			var dx := Space.wrap_dx(pl, s[i] - view.ox - view.cam.position.x)
			var dz := s[i + 1] - view.oz - view.cam.position.z
			if dx * dx + dz * dz > 500 * 500: continue
			var k := "%s%d" % [pl.id, i]
			keep[k] = true
			var y := float(w.top_y(s[i], s[i + 1]) + 1) if w.is_loaded(s[i], s[i + 1]) else float(w.height(s[i], s[i + 1]))
			if not pods.has(k):
				pods[k] = {"node": Vehicle.new().build("pod")}
				add_child(pods[k].node)
			pods[k].node.position = view.loc([s[i] + 0.5, y - 0.35, s[i + 1] + 0.5])
			pods[k].node.rotation.y = i * 1.7
	for k in pods.keys():
		if not keep.has(k):
			pods[k].node.queue_free()
			pods.erase(k)

func burst(at: Vector3, col: Color, n := 9) -> void:
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = bit_mesh
		m.material_override = bmat(col.darkened(randf() * 0.25).clamp())
		m.position = at + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.7
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		bits.append([m, Vector3(randf() - 0.5, randf() * 0.9 + 0.2, randf() - 0.5) * 4.0, 0.5 + randf() * 0.3])
	if beast_mats.size() > 900: beast_mats.clear()

# ------------------------------------------------------------------ picking
static func ray_box(o: Vector3, d: Vector3, lo: Vector3, hi: Vector3) -> float:
	var a := 0.0
	var b := 1e9
	for i in 3:
		if absf(d[i]) < 1e-6:
			if o[i] < lo[i] or o[i] > hi[i]: return -1.0
			continue
		var t0 := (lo[i] - o[i]) / d[i]
		var t1 := (hi[i] - o[i]) / d[i]
		a = maxf(a, minf(t0, t1))
		b = minf(b, maxf(t0, t1))
	return a if a <= b else -1.0

func pick(o: Vector3, d: Vector3, best: float) -> Dictionary:
	var out := {}
	for id in beasts:
		var a: Dictionary = beasts[id]
		var s: Array = Data.animals[a.kind].size
		var r := maxf(float(s[0]), float(s[2])) * 0.5
		var p: Vector3 = a.node.position
		var t := ray_box(o, d, p + Vector3(-r, 0, -r), p + Vector3(r, float(s[1]), r))
		if t >= 0 and t < best:
			best = t
			out = {"kind": "animal", "id": id, "name": Data.animals[a.kind].name}
	for id in ships:
		if ships[id].b != view.body: continue
		var p: Vector3 = ships[id].node.position
		var z := Ships.spec(ships[id].item)
		var turn: Basis = ships[id].node.basis.transposed()
		var t := ray_box(turn * (o - p), turn * d, Vector3(-z.half * 0.8, 0, -z.long), Vector3(z.half * 0.8, z.high, z.long))
		if t >= 0 and t < best:
			best = t
			out = {"kind": "ship", "id": id, "name": Data.item(ships[id].item).name, "owner": ships[id].owner_name}
	return out

func nearest_ship(l: Vector3, r: float) -> String:
	var out := ""
	for id in ships:
		if ships[id].b != view.body or view.body < 0 or ships[id].has("ferry"): continue
		var d: float = view.loc(ships[id].pos).distance_to(l) - Ships.radius(ships[id].item) + 3.0 # from the hull, not the middle
		if d < r:
			r = d
			out = id
	return out
