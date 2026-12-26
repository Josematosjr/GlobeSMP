class_name BeastShapes
extends RefCounted
## The body of every animal: which blocks it is made of, its bones, and what its coat looks like. Lengths are in blocks.
## A new animal in animals.json works at once: "body" picks the plan, "variant_of" or SAME the closest relative, "size" the size.
## To give it a look of its own, add a line to QUAD (four-legged) or a branch to its plan below.

## Four-legged plan. body [width, height, length], leg: height of the belly, neck [length, degrees up, width, height],
## head and muz [width, height, length], ear [kind, length, width], tail [kind, length], lw: half a leg's width.
const QUAD := {
	"cow": {"size": 1.4, "body": [0.78, 0.6, 1.22], "leg": 0.56, "neck": [0.2, 22, 0.4, 0.44], "head": [0.42, 0.42, 0.36], "muz": [0.34, 0.27, 0.2], "ear": ["side", 0.2, 0.13], "tail": ["tuft", 0.62], "lw": 0.1, "foot": "hoof", "horn": "cow", "end": "snout", "mark": "blotch", "msize": 0.62, "much": 0.5, "nose": "#d9a396", "udder": true},
	"sheep": {"size": 1.1, "body": [0.5, 0.42, 0.88], "leg": 0.44, "neck": [0.2, 48, 0.24, 0.27], "head": [0.27, 0.29, 0.24], "muz": [0.2, 0.2, 0.17], "ear": ["side", 0.17, 0.09], "tail": ["stub", 0.14], "lw": 0.065, "foot": "hoof", "end": "muzzle", "wool": true},
	"pig": {"size": 0.9, "body": [0.62, 0.5, 0.98], "leg": 0.27, "neck": [0.06, 12, 0.46, 0.42], "head": [0.44, 0.42, 0.34], "muz": [0.25, 0.19, 0.15], "ear": ["flop", 0.17, 0.16], "tail": ["curl", 0.2], "lw": 0.09, "foot": "hoof", "end": "snout", "tex": "smooth", "nose": "#8f4c4a"},
	"deer": {"size": 1.6, "body": [0.4, 0.43, 1.02], "leg": 0.68, "neck": [0.4, 58, 0.19, 0.27], "head": [0.24, 0.24, 0.22], "muz": [0.15, 0.15, 0.17], "ear": ["side", 0.21, 0.11], "tail": ["stub", 0.16], "lw": 0.055, "foot": "hoof", "horn": "antler", "end": "nose", "mark": "spots", "msize": 0.17, "much": 0.42},
	"horse": {"size": 1.8, "body": [0.52, 0.56, 1.36], "leg": 0.8, "neck": [0.56, 52, 0.24, 0.42], "head": [0.27, 0.33, 0.32], "muz": [0.21, 0.23, 0.28], "ear": ["up", 0.16, 0.09], "tail": ["hair", 0.8], "lw": 0.08, "foot": "hoof", "mane": "horse", "end": "muzzle", "nod": 38, "socks": true},
	"rabbit": {"size": 0.4, "body": [0.2, 0.19, 0.3], "leg": 0.07, "neck": [0.02, 40, 0.14, 0.13], "head": [0.17, 0.16, 0.15], "muz": [0.1, 0.09, 0.04], "ear": ["up", 0.2, 0.07], "tail": ["puff", 0.08], "lw": 0.028, "foot": "paw", "end": "nose", "hop": true, "nose": "#c98a86"},
	"fox": {"size": 0.7, "body": [0.24, 0.25, 0.6], "leg": 0.28, "neck": [0.1, 38, 0.17, 0.19], "head": [0.27, 0.22, 0.17], "muz": [0.11, 0.1, 0.15], "ear": ["up", 0.15, 0.12], "tail": ["bush", 0.5], "lw": 0.04, "foot": "paw", "end": "nose", "front": true, "socks": true, "mask": true, "eye": "#e0a02c"},
	"wolf": {"size": 0.9, "body": [0.32, 0.35, 0.82], "leg": 0.4, "neck": [0.16, 36, 0.26, 0.29], "head": [0.31, 0.27, 0.22], "muz": [0.15, 0.13, 0.19], "ear": ["up", 0.13, 0.1], "tail": ["bush", 0.44], "lw": 0.055, "foot": "paw", "end": "nose", "front": true, "mask": true, "ruff": true, "eye": "#e8b83c"},
	"brown_bear": {"size": 1.5, "body": [0.84, 0.76, 1.42], "leg": 0.5, "neck": [0.2, 14, 0.5, 0.52], "head": [0.5, 0.45, 0.36], "muz": [0.26, 0.23, 0.22], "ear": ["round", 0.13, 0.15], "tail": ["stub", 0.1], "lw": 0.155, "foot": "paw", "end": "nose", "front": true, "hump": 0.12},
	"polar_bear": {"size": 1.5, "body": [0.86, 0.76, 1.5], "leg": 0.5, "neck": [0.34, 16, 0.44, 0.46], "head": [0.44, 0.38, 0.36], "muz": [0.24, 0.2, 0.24], "ear": ["round", 0.1, 0.12], "tail": ["stub", 0.1], "lw": 0.165, "foot": "paw", "end": "nose", "front": true},
	"reindeer": {"size": 1.6, "body": [0.48, 0.5, 1.14], "leg": 0.64, "neck": [0.34, 40, 0.24, 0.36], "head": [0.27, 0.27, 0.24], "muz": [0.19, 0.18, 0.2], "ear": ["side", 0.17, 0.09], "tail": ["stub", 0.14], "lw": 0.065, "foot": "hoof", "horn": "antler", "big": 1.35, "end": "muzzle", "ruff": true},
	"camel": {"size": 2.2, "body": [0.62, 0.62, 1.3], "leg": 1.06, "neck": [0.86, 48, 0.22, 0.34], "head": [0.26, 0.27, 0.26], "muz": [0.2, 0.2, 0.2], "ear": ["up", 0.1, 0.07], "tail": ["tuft", 0.55], "lw": 0.085, "foot": "pad", "humps": 1, "end": "muzzle", "nod": 12},
	"elephant": {"size": 3.0, "body": [1.6, 1.4, 2.2], "leg": 1.15, "neck": [0.16, 8, 1.0, 1.1], "head": [0.98, 1.0, 0.72], "muz": [0.44, 0.5, 0.2], "ear": ["big", 0.86, 0.92], "tail": ["tuft", 1.0], "lw": 0.27, "foot": "pad", "tex": "hide", "trunk": true, "eye": "#4a3626"},
	"giraffe": {"size": 4.4, "body": [0.72, 0.82, 1.4], "leg": 1.75, "neck": [1.75, 72, 0.27, 0.5], "head": [0.3, 0.3, 0.28], "muz": [0.2, 0.2, 0.28], "ear": ["side", 0.2, 0.1], "tail": ["tuft", 1.0], "lw": 0.09, "foot": "hoof", "horn": "knob", "end": "muzzle", "mark": "net", "msize": 0.42, "much": 0.42, "rise": 0.14},
	"lion": {"size": 1.2, "body": [0.44, 0.44, 1.12], "leg": 0.46, "neck": [0.16, 26, 0.3, 0.33], "head": [0.4, 0.36, 0.26], "muz": [0.23, 0.18, 0.15], "ear": ["round", 0.12, 0.13], "tail": ["tuft", 0.8], "lw": 0.09, "foot": "paw", "end": "nose", "front": true, "mane": "lion", "eye": "#e0a02c"},
	"jaguar": {"size": 1.0, "body": [0.38, 0.38, 1.02], "leg": 0.38, "neck": [0.14, 24, 0.27, 0.28], "head": [0.35, 0.3, 0.24], "muz": [0.2, 0.16, 0.13], "ear": ["round", 0.09, 0.1], "tail": ["long", 0.8], "lw": 0.08, "foot": "paw", "end": "nose", "front": true, "mark": "rosette", "msize": 0.17, "much": 0.55, "eye": "#c8d048", "belly": "#f3e3c4"},
	"goat": {"size": 1.2, "body": [0.42, 0.45, 0.88], "leg": 0.46, "neck": [0.24, 52, 0.2, 0.26], "head": [0.24, 0.25, 0.22], "muz": [0.17, 0.17, 0.16], "ear": ["side", 0.17, 0.08], "tail": ["up", 0.14], "lw": 0.06, "foot": "hoof", "horn": "goat", "end": "muzzle", "beard": true, "socks": true, "eye": "#d8a840", "pupil": "bar"},
	"bison": {"size": 1.8, "body": [0.8, 0.8, 1.5], "leg": 0.56, "neck": [0.14, -8, 0.6, 0.66], "head": [0.5, 0.5, 0.4], "muz": [0.32, 0.28, 0.16], "ear": ["side", 0.15, 0.1], "tail": ["tuft", 0.5], "lw": 0.11, "foot": "hoof", "horn": "cow", "end": "muzzle", "beard": true, "hump": 0.3, "shag": true},
	"panda": {"size": 1.2, "body": [0.76, 0.66, 1.0], "leg": 0.34, "neck": [0.08, 16, 0.48, 0.46], "head": [0.56, 0.48, 0.36], "muz": [0.24, 0.18, 0.1], "ear": ["round", 0.15, 0.17], "tail": ["stub", 0.1], "lw": 0.14, "foot": "paw", "end": "nose", "front": true, "panda": true},
}
## Colours an animal can be born with; the first is the one from animals.json.
const COATS := {
	"cow": [["#2b2a30", "#f2efe8"], ["#b06a3c", "#f0e6d6"]], "horse": [["#d9c4a0", "#efe6d2"], ["#2e2a2c", "#17151a"], ["#a89f98", "#e4e0dc"]], "sheep": [["#cbb79c", "#4a4038"], ["#6a5a50", "#2e2826"]],
	"rabbit": [["#8a8580", "#ffffff"], ["#efe9e0", "#ffffff"]], "wolf": [["#5a5a62", "#a9a9ae"]], "goat": [["#a5805a", "#e8ddc8"], ["#4a4444", "#d8d2c8"]], "pig": [["#d98f8a", "#5a4446"]],
	"chicken": [["#b06a3c", "#d8343a"], ["#34323a", "#d8343a"]], "parrot": [["#2f7be0", "#f0c030"], ["#3aa85a", "#f0c030"]], "fox": [["#c25a26", "#ffffff"]], "duck": [["#2f7a4f", "#bdb5a8"], ["#8a7458", "#c9b498"]], "camel": [["#dbb98a", "#b08a58"]], "lilac_sheep": [["#8fd0c6", "#2c4a4a"]], "horse_o": []}
const SAME := {"shale_boar": "pig"}

enum {HIPS, CHEST, NECK, HEAD, EYES, TAIL, TAIL2, EAR, EAR_L, F1, F1L, F2, F2L, B1, B1L, B2, B2L, TRUNK, TRUNK2}
var s := Shaper.new()
var rest: Array = [] ## bone positions
var up: Array = [] ## each bone's parent
var plan := "" ## how it moves
var info := {} ## leg: length of a leg, reach: how far the head has to go down to eat, ...
var k := {}
var c1: Color
var c2: Color
var f := 1.0 ## size compared to the plan
var alien := false
var shorn := false

func build(kind: Dictionary, bald := false) -> BeastShapes:
	k = kind
	shorn = bald
	c1 = Color(k.color)
	c2 = Color(k.get("color2", k.color))
	alien = k.get("planet", "") != "earth"
	var body: String = k.get("body", "quadruped")
	var size := Vector3(k.size[0], k.size[1], k.size[2])
	s.unit = clampf(size.length() * 0.018, 0.012, 0.07)
	s.most = 44.0 if size.length() < 1.2 else 32.0
	s.width = 256 if size.length() > 6.0 else 128
	if k.id == "frog": body = "frog"
	match body:
		"bird": _bird(size)
		"biped": _penguin(size) if k.id == "penguin" else _kangaroo(size)
		"frog": _frog(size)
		"crab": _crab(size)
		"turtle": _turtle(size)
		"fish": _fish(size)
		"shark", "whale", "dolphin": _swimmer(size)
		"ray": _ray(size)
		"jelly": _jelly(size)
		"squid": _eel(size) if k.id.contains("eel") else _squid(size)
		_: _quad()
	s.finish()
	return self

static func at(x: float, y: float, z: float, hw: float, hh: float, b := 0, b2 := -1, q := 0.0) -> Array: return Shaper.at(x, y, z, hw, hh, b, b2, q)

func bones(list: Array) -> void: # [position, parent]
	for b in list:
		rest.append(b[0])
		up.append(b[1])
## Pairs of bones, right then left.
func pair(p: Vector3, parent: int, step := 0) -> void:
	bones([[p, parent], [Vector3(-p.x, p.y, p.z), parent + step]])

func eyes(xf: Transform3D, p: Vector3, n: Vector3, size: float, bone: int, st := {}) -> void:
	var q := {"c": c1, "eye": Color(k.get("eye", "#2a1c18")), "pupil": "dark", "shine": [0.0, 0.8, 0.25 if alien else 0.0], "fine": 1.6 if size * s.most < 6.0 else 1.0}
	if alien and not st.has("eye"): q.eye = Color("#5ce1ff")
	if alien: q.pupil = "slit"
	q.merge(st, true)
	s.plate(q, xf * p, xf.basis * n.normalized(), xf.basis.y, size, size, bone, 1)

# ------------------------------------------------------------------ four legs
func _quad() -> void:
	plan = "quad"
	var id: String = k.id
	var like: String = id if QUAD.has(id) else (k.variant_of if QUAD.has(k.get("variant_of", "")) else SAME.get(id, ""))
	if like == "": # nobody drew it yet: the closest in size
		var best := 1e9
		for q in QUAD:
			var d: float = absf(log(QUAD[q].size / float(k.size[1])))
			if d < best: best = d; like = q
	var o: Dictionary = QUAD[like]
	f = float(k.size[1]) / o.size
	var g := f
	var w: float = o.body[0] * g; var h: float = o.body[1] * g; var l: float = o.body[2] * g
	var leg: float = o.leg * g
	var lw: float = o.lw * g
	var mid := leg + h * 0.5
	var glassy := id == "glass_fox"
	var shale := id.begins_with("shale")
	var tex: String = "stone" if shale else ("smooth" if glassy else o.get("tex", "fur"))
	var shine := [0.1, 0.75, 0.18] if glassy else ([0.05, 0.35, 0.0] if shale else [0.0, 0.1 if tex == "fur" else 0.25, 0.0])
	var hoof := Color("#3a302b") if not alien else c2.darkened(0.3)
	var skin := {"c": c1, "tex": tex, "shine": shine}
	if o.has("mark") and not (alien and o.mark == "blotch"): skin.merge({"mark": o.mark, "c2": c2, "size": o.msize * g, "much": o.much})
	var belly: Color = Color(o.belly) if o.has("belly") else c1.lerp(c2, 0.6)
	if like in ["deer", "fox", "wolf", "rabbit", "jaguar", "reindeer", "lion", "goat"]: skin.merge({"under": belly if like != "lion" else c1.lightened(0.3), "low": 0.2})
	elif like in ["horse", "camel", "pig", "brown_bear", "elephant"]: skin.merge({"under": c1.darkened(0.1), "low": 0.12})
	if like in ["wolf", "goat", "deer", "camel"]: skin.back = c1.darkened(0.22)
	if o.has("panda"): skin.bands = [[0.62, 0.9, c2]]
	if shale or id == "amber_deer": skin.merge({"mark": "blotch", "c2": c2.lerp(c1, 0.35), "size": 0.3 * g, "much": 0.28}, true)
	var wool: bool = o.has("wool")
	var fleece := {"c": c1, "tex": "wool", "k": 1.0, "shine": [0.0, 0.05, 0.0]}
	if wool: skin = {"c": c1.lerp(Color("#e8c8b4"), 0.45) if not alien else c1.lightened(0.25), "tex": "fur", "k": 0.6, "shine": [0.0, 0.1, 0.0]}
	var dark := c2 if wool else c1 # face and legs
	var rise: float = o.get("rise", 0.0) * g
	var hump: float = o.get("hump", 0.0) * g

	# bones first: where everything is hinged
	var ang := deg_to_rad(o.neck[1])
	var nl: float = o.neck[0] * g
	var chest := Vector3(0, mid + h * 0.12 + rise, l * 0.36)
	var nape := chest + Vector3(0, sin(ang), cos(ang)) * nl
	var hz: float = l * 0.29
	var fx := w * 0.5 - lw * 1.15
	bones([[Vector3(0, mid + h * 0.1, -l * 0.3), -1], [Vector3(0, mid + h * 0.1, 0), HIPS], [chest - Vector3(0, 0, l * 0.06), CHEST], [nape, NECK], [Vector3.ZERO, HEAD],
		[Vector3(0, leg + h * 0.86, -l * 0.48), HIPS], [Vector3(0, leg + h * 0.4, -l * 0.52), TAIL]])
	pair(Vector3(0.1, 0, 0), HEAD)
	pair(Vector3(fx, leg + h * 0.32, hz), CHEST)
	pair(Vector3(fx, leg * 0.54, hz), F1, 1)
	pair(Vector3(fx, leg + h * 0.36, -hz), HIPS)
	pair(Vector3(fx, leg * 0.58, -hz - lw * 0.4), B1, 1)
	s.first_twin = EAR
	info = {"leg": leg + h * 0.3, "hop": o.has("hop"), "eats": not o.has("front"), "nape": nape, "chest": rest[NECK], "heavy": g * o.size > 1.45 and w > 0.7, "trunk": o.has("trunk")}

	# body
	var fat := 1.0 if not o.has("panda") else 1.06
	if not wool or shorn: s.loft(skin, [at(0, mid + h * 0.03, -l * 0.5, w * 0.3, h * 0.3, HIPS), at(0, mid + h * 0.02, -l * 0.41, w * 0.46, h * 0.47, HIPS), at(0, mid - h * 0.02, -l * 0.08, w * 0.5 * fat, h * 0.5 * fat, HIPS, CHEST, 0.5),
		at(0, mid + rise * 0.5 + hump * 0.45, l * 0.22, w * 0.49, h * 0.5 + rise * 0.5 + hump * 0.5, CHEST), at(0, mid + rise + hump * 0.2, l * 0.41, w * 0.41, h * 0.42 + hump * 0.3, CHEST), at(0, mid + rise + h * 0.03, l * 0.475, w * 0.32, h * 0.33, CHEST)], {"bev": 0.34})
	if wool and not shorn: # the fleece sits on top like a coat
		var p := 0.075 * g
		s.loft(fleece, [at(0, mid + p * 0.6, -l * 0.5 - p * 1.4, w * 0.36, h * 0.38, HIPS), at(0, mid + p * 0.5, -l * 0.42, w * 0.5 + p, h * 0.5 + p, HIPS), at(0, mid + p * 0.3, 0, w * 0.5 + p * 1.5, h * 0.5 + p * 1.3, HIPS, CHEST, 0.5), at(0, mid + p * 0.7, l * 0.4, w * 0.48 + p, h * 0.5 + p, CHEST), at(0, mid + p, l * 0.5 + p, w * 0.32, h * 0.36, CHEST)], {"bev": 0.4})
	if o.has("humps"): s.loft({"c": c1.darkened(0.06), "tex": "fur", "tip": c2, "tip0": 0.55}, [at(0, leg + h * 0.86, -l * 0.06, w * 0.36, l * 0.24, HIPS, CHEST, 0.5), at(0, leg + h * 1.22, -l * 0.07, w * 0.25, l * 0.16, HIPS, CHEST, 0.5), at(0, leg + h * 1.4, -l * 0.08, w * 0.12, l * 0.07, HIPS, CHEST, 0.5)], {"caps": "end", "bev": 0.3})
	if o.has("udder"): s.loft({"c": Color("#e0a89c") if not alien else c2, "tex": "smooth"}, [at(0, leg + 0.03, -l * 0.22, w * 0.18, l * 0.1, HIPS), at(0, leg - 0.09, -l * 0.22, w * 0.14, l * 0.08, HIPS)], {"caps": "end"})

	# neck and head
	var nw: float = o.neck[2] * g * 0.5; var nh: float = o.neck[3] * g * 0.5
	var neck := skin.duplicate()
	neck.erase("back")
	if o.has("ruff"): neck.merge({"c": c1.lerp(c2, 0.55), "mark": ""}, true)
	var dn := Vector3(0, sin(ang), cos(ang))
	var hd: Array = o.head
	var a := chest - dn * h * 0.3
	var top: Vector3 = nape + dn * hd[1] * g * 0.12
	if nl > 0.03 * g: s.loft(neck, [at(0, a.y, a.z, nw * 0.85, nh * 0.5, CHEST), at(0, lerpf(a.y, top.y, 0.4), lerpf(a.z, top.z, 0.4), nw * 1.02, nh, CHEST, NECK, 0.7), at(0, top.y, top.z, nw * 0.88, minf(nh * 0.8, hd[1] * g * 0.5), NECK, HEAD, 0.5)], {"caps": "none", "bev": 0.25})
	if wool and not shorn: s.loft(fleece, [at(0, a.y, a.z, nw * 1.7, nh * 1.6, CHEST), at(0, top.y, top.z, nw * 1.35, nh * 1.25, NECK, HEAD, 0.4)], {"caps": "end", "bev": 0.35})
	if o.has("ruff"): s.loft({"c": c1.lerp(c2, 0.45 if like == "wolf" else 0.7), "tex": "fur", "k": 1.4}, [at(0, a.y - h * 0.06, a.z, nw * 1.45, nh * 1.4, CHEST), at(0, lerpf(a.y, top.y, 0.65), lerpf(a.z, top.z, 0.65), nw * 1.2, nh * 1.12, NECK)], {"bev": 0.3, "caps": "end"})
	var nod := deg_to_rad(o.get("nod", 14))
	var xf := Transform3D(Basis(Vector3.RIGHT, nod), nape)
	var W: float = hd[0] * g * 0.5; var H: float = hd[1] * g * 0.5; var Z: float = hd[2] * g
	var face := {"c": dark, "tex": tex, "k": 0.8, "shine": shine}
	if o.has("mark") and o.mark != "net": face.merge({"mark": skin.get("mark", ""), "c2": skin.get("c2", c2), "size": o.msize * g * 0.8, "much": o.much * 0.8})
	if o.has("mask"): face.merge({"under": c2, "low": 0.42})
	if like == "cow" and not alien: face.bands = [[0.0, 0.2, c1]]
	s.loft(face, [at(0, H * 0.35, -Z * 0.2, W * 0.86, H * 0.84, HEAD), at(0, H * 0.4, Z * 0.2, W, H, HEAD), at(0, H * 0.36, Z * 0.8, W * 0.92, H * 0.9, HEAD)], {"xf": xf, "bev": 0.22})
	var mz: Array = o.muz
	var mw: float = mz[0] * g * 0.5; var mh: float = mz[1] * g * 0.5; var ml: float = mz[2] * g
	var my: float = H * 0.36 - H * 0.9 + mh * 1.15
	var mc: Color = c2 if o.has("mask") or like in ["cow", "brown_bear", "deer", "reindeer", "rabbit"] or shale else (dark.lightened(0.14) if like in ["lion", "jaguar", "polar_bear", "camel", "giraffe"] else dark)
	if like == "pig": mc = c1.lerp(c2, 0.7)
	if like == "cow" and not alien: mc = c2.lerp(Color("#d9a396"), 0.4)
	if like == "horse": mc = c1.darkened(0.35)
	if like == "jaguar" or like == "lion": mc = Color("#ead6b4")
	if like == "panda": mc = c1
	if o.has("trunk"): _trunk(xf, dark, mw, mh, Z, my, g)
	else: s.loft({"c": mc, "c2": Color(o.get("nose", "#2a2326")) if not alien else c1.darkened(0.55), "tex": "fur" if tex == "fur" else tex, "k": 0.6, "end": o.get("end", ""), "shine": [0.0, 0.25, 0.0]},
		[at(0, my + mh * 0.15, Z * 0.66, mw * 1.08, mh * 1.12, HEAD), at(0, my, Z * 0.8 + ml, mw * 0.92, mh * 0.92, HEAD)], {"xf": xf, "caps": "end", "bev": 0.2})
	rest[EYES] = xf * Vector3(0, H * 0.62, Z * 0.4)
	var es := clampf(minf(W, H) * 0.5, 0.045, 0.2) if not o.has("trunk") else 0.13 * g
	var es_col := {"c": dark}
	if o.has("eye") and not alien: es_col = {"c": dark, "eye": Color(o.eye), "pupil": o.get("pupil", "round")}
	if o.has("panda"): s.plate({"c": c2, "tex": "fur"}, xf * Vector3(W * 0.58, H * 0.6, Z * 0.8 + 0.006), xf.basis.z, xf.basis * Vector3(-0.35, 1, 0), es * 1.6, es * 2.0, HEAD, 1)
	if o.has("front"): eyes(xf, Vector3(W * 0.6, H * 0.72, Z * 0.8 + 0.012), Vector3(0.0, 0, 1), es, EYES, es_col)
	else: eyes(xf, Vector3(W * 0.965 + 0.008, H * 0.55, Z * 0.5), Vector3(1, 0, 0.13), es, EYES, es_col)
	if o.has("front"): rest[EYES] = xf * Vector3(0, H * 0.66, Z * 0.8)

	if wool: # a tuft on the forehead stays after shearing
		s.loft(fleece, [at(0, H * 1.12, -Z * 0.24, W * 0.95, H * (0.5 if not shorn else 0.3), HEAD), at(0, H * 1.18, Z * 0.52, W * 0.85, H * (0.44 if not shorn else 0.24), HEAD)], {"xf": xf, "bev": 0.35})
	_ears(o, xf, W, H, Z, g, face)
	_horns(o, xf, W, H, Z, g, id)
	_mane(o, xf, W, H, Z, g, a, top, nw, nh)
	if o.has("beard"): s.loft({"c": c2 if like == "bison" else c1.darkened(0.12), "tex": "fur"}, [at(0, my - mh * 0.6, Z * 0.62, mw * 0.55, ml * 0.5, HEAD), at(0, my - mh - 0.15 * g, Z * 0.6, mw * 0.25, ml * 0.25, HEAD)], {"xf": xf, "caps": "end"})
	if id == "shale_boar": s.loft({"c": Color("#f0e6d0"), "tex": "smooth", "shine": [0.0, 0.5, 0.0]}, [at(mw * 1.0, my, Z + ml * 0.3, 0.025, 0.025, HEAD), at(mw * 1.5, my + 0.12, Z + ml * 0.7, 0.012, 0.012, HEAD)], {"xf": xf, "twin": 1})
	if shale or glassy: # crystals along the back
		var gem := {"c": c2, "tex": "stone", "shine": [0.0, 0.8, 0.7]}
		for i in 4: s.box(gem, Vector3(0, leg + h * (1.02 - 0.03 * absf(i - 1.0)), l * (0.32 - i * 0.2)), Vector3(0.05, 0.2 - 0.03 * absf(i - 1.0), 0.09) * g * 1.1, CHEST if i < 2 else HIPS, Vector3(-0.5, 0, 0))

	# legs
	var foot: String = o.foot
	var limb := {"c": dark, "tex": tex, "shine": shine, "k": 0.8}
	if o.has("mark") and o.mark in ["net", "rosette", "blotch"] and not wool: limb.merge({"mark": skin.get("mark", ""), "c2": c2, "size": o.msize * g, "much": o.much * 0.9})
	if like == "cow": limb.merge({"mark": "blotch", "c2": c2, "much": 0.7}, true)
	if o.has("panda"): limb.c = c2
	if foot == "hoof": limb.merge({"tip": hoof, "tip0": 0.88})
	elif o.has("socks") and like == "fox" and not alien: limb.merge({"tip": Color("#3a2a26"), "tip0": 0.5})
	elif foot == "pad": limb.merge({"tip": c1.lightened(0.25) if o.has("trunk") else c1.darkened(0.3), "tip0": 0.93})
	if o.has("socks") and like != "fox": limb.bands = [[0.7, 0.89, c2 if like != "horse" else c1.darkened(0.45)]]
	var wide := 1.0 if foot == "hoof" else (1.22 if foot == "paw" else 1.1)
	var ahead := lw * (0.15 if foot == "hoof" else (0.7 if foot == "paw" else 0.1))
	var thin := 0.78 if foot == "hoof" else 0.95
	var flat := {"twin": 1, "caps": "end", "up": Vector3(0, 0, 1)}
	var tuck := lw * 0.5 # the shoulder sinks into the round body
	var hip := minf(lw * 2.4, l * 0.15)
	s.loft(limb, [at(fx - tuck, leg + h * 0.4, hz, lw * 1.05, minf(lw * 1.7, l * 0.12), F1), at(fx, leg * 0.98, hz, lw * 1.1, lw * 1.35, F1), at(fx, leg * 0.54, hz, lw * 0.95, lw * 1.08, F1, F2, 0.5), at(fx, leg * 0.15, hz, lw * thin, lw * thin, F2), at(fx, 0, hz + ahead, lw * wide, lw * wide * 1.2, F2)], flat)
	s.loft(limb, [at(fx - tuck, leg + h * 0.52, -hz + lw * 0.2, lw * 1.1, hip, B1), at(fx, leg * 0.98, -hz + lw * 0.3, lw * 1.15, hip * 0.78, B1), at(fx, leg * 0.58, -hz - lw * 0.3, lw * 0.95, lw * 1.12, B1, B2, 0.5), at(fx, leg * 0.15, -hz - lw * 0.4, lw * thin, lw * thin, B2), at(fx, 0, -hz - lw * 0.3 + ahead, lw * wide, lw * wide * 1.2, B2)], flat)
	if wool and not shorn: s.loft(fleece, [at(fx, leg + h * 0.2, hz, lw * 1.5, lw * 2.0, F1), at(fx, leg * 0.66, hz, lw * 1.45, lw * 1.6, F1)], flat)
	if wool and not shorn: s.loft(fleece, [at(fx, leg + h * 0.2, -hz, lw * 1.5, lw * 2.4, B1), at(fx, leg * 0.7, -hz, lw * 1.45, lw * 1.9, B1)], flat)
	_tail(o, leg, h, l, w, g, skin, like)

func _ears(o: Dictionary, xf: Transform3D, W: float, H: float, Z: float, g: float, face: Dictionary) -> void:
	var e: Array = o.ear
	var el: float = e[1] * g; var ew: float = e[2] * g * 0.5
	var st := {"c": face.c, "tex": "fur", "k": 0.7, "base": face.c}
	if o.has("panda"): st.c = c2; st.base = c2
	if alien or o.has("mask"): st.merge({"tip": c2 if alien else c1.darkened(0.6), "tip0": 0.6})
	var from := Vector3(W * 0.6, H * 1.25, Z * 0.1)
	var way := Vector3(0.12, 1, 0)
	match e[0]:
		"side": from = Vector3(W * 0.86, H * 0.98, Z * 0.06); way = Vector3(1, 0.22, -0.12)
		"flop": from = Vector3(W * 0.62, H * 1.24, Z * 0.2); way = Vector3(0.45, 0.35, 0.75)
		"round": from = Vector3(W * 0.68, H * 1.2, Z * 0.1); way = Vector3(0.35, 1, 0)
		"big": from = Vector3(W * 0.9, H * 0.2, Z * 0.05); way = Vector3(1, -0.08, -0.5)
	way = way.normalized()
	rest[EAR] = xf * from
	rest[EAR_L] = rest[EAR] * Vector3(-1, 1, 1)
	var flat := Vector3(0, 0, 1) if e[0] in ["up", "round"] else (Vector3(0, 1, 0) if e[0] == "flop" else Vector3(0, 0.25, 1)) # where the open side looks
	var broad := way.cross(flat).normalized()
	flat = broad.cross(way).normalized()
	var b := Basis(broad, flat, broad.cross(flat)) # shape: x broad, y thick, z along
	if b.z.dot(way) < 0: b = Basis(-broad, flat, -broad.cross(flat))
	var t := Transform3D(xf.basis * b, xf * from)
	var th := maxf(0.012, ew * 0.24)
	var rows := [at(0, 0, -el * 0.12, ew * 0.7, th, EAR), at(0, 0, el * 0.45, ew, th, EAR), at(0, 0, el, ew * (0.3 if e[0] == "up" else 0.55), th * 0.7, EAR)]
	if e[0] == "big": rows = [at(0, 0, 0, ew * 0.6, th * 0.5, EAR), at(0.04, 0, el * 0.5, ew, th * 0.4, EAR), at(0.1, 0, el, ew * 0.7, th * 0.3, EAR)]
	s.loft(st, rows, {"xf": t, "twin": 1, "caps": "end"})
	if e[0] in ["up", "side", "flop"] and not k.id.begins_with("shale"): # the pink inside
		var pink := {"c": Color("#d9a08e").lerp(face.c, 0.25) if not alien else c2, "tex": "smooth"}
		s.plate(pink, t * Vector3(0, th + 0.004, el * 0.42), t.basis.y, t.basis.z, ew * 1.15, el * 0.62, EAR, 1)

func _horns(o: Dictionary, xf: Transform3D, W: float, H: float, Z: float, g: float, id: String) -> void:
	var horn := {"c": Color("#d8c9a8"), "tex": "wood", "k": 0.6, "tip": Color("#5a4a3c"), "tip0": 0.7, "shine": [0.0, 0.4, 0.0]}
	if id == "bison": horn.merge({"c": Color("#3a322c"), "tip": Color("#1d1916")}, true)
	if alien: horn.merge({"c": c2, "tip": c2.lightened(0.4), "shine": [0.0, 0.7, 0.55], "tex": "stone"}, true)
	match o.get("horn", ""):
		"cow":
			var q := 0.035 * g
			s.loft(horn, [at(W * 0.6, H * 1.2, Z * 0.15, q, q, HEAD), at(W * 1.15, H * 1.38, Z * 0.18, q * 0.85, q * 0.85, HEAD), at(W * 1.42, H * 1.95, Z * 0.26, q * 0.35, q * 0.35, HEAD)], {"xf": xf, "twin": 1, "caps": "end"})
		"goat":
			var q := 0.035 * g
			s.loft(horn, [at(W * 0.45, H * 1.2, Z * 0.35, q, q * 1.5, HEAD), at(W * 0.65, H * 2.4, Z * 0.0, q * 0.8, q * 1.1, HEAD), at(W * 0.95, H * 2.7, -Z * 0.85, q * 0.35, q * 0.5, HEAD)], {"xf": xf, "twin": 1, "caps": "end"})
		"knob": s.loft({"c": c1, "tex": "fur", "tip": Color("#3a2a20"), "tip0": 0.6}, [at(W * 0.45, H * 1.2, Z * 0.1, 0.03, 0.03, HEAD), at(W * 0.5, H * 1.2 + 0.18, Z * 0.0, 0.036, 0.036, HEAD)], {"xf": xf, "twin": 1, "caps": "end"})
		"antler":
			var q := 0.022 * g
			var b: float = o.get("big", 1.0) * g
			var p0 := Vector3(W * 0.45, H * 1.2, Z * 0.05)
			var p1 := p0 + Vector3(0.12, 0.17, -0.09) * b
			var p2 := p1 + Vector3(0.05, 0.24, 0.05) * b
			s.loft(horn, [at(p0.x, p0.y, p0.z, q * 1.2, q * 1.2, HEAD), at(p1.x, p1.y, p1.z, q, q, HEAD), at(p2.x, p2.y, p2.z, q * 0.5, q * 0.5, HEAD)], {"xf": xf, "twin": 1, "caps": "end"})
			for t in [[p0 + Vector3(0.05, 0.08, -0.03) * b, Vector3(0.02, 0.1, 0.13)], [p1, Vector3(0.13, 0.13, -0.02)], [p1 + Vector3(0.02, 0.1, 0.02) * b, Vector3(-0.08, 0.13, 0.05)]]:
				var e: Vector3 = t[0] + t[1] * b
				s.loft(horn, [at(t[0].x, t[0].y, t[0].z, q * 0.8, q * 0.8, HEAD), at(e.x, e.y, e.z, q * 0.4, q * 0.4, HEAD)], {"xf": xf, "twin": 1, "caps": "none"})

func _mane(o: Dictionary, xf: Transform3D, W: float, H: float, Z: float, g: float, a: Vector3, top: Vector3, nw: float, nh: float) -> void:
	match o.get("mane", ""):
		"lion":
			var st := {"c": c2, "tex": "fur", "k": 1.5, "mark": "blotch", "c2": c2.lightened(0.16), "size": 0.12, "much": 0.45}
			s.loft(st, [at(0, H * 0.1, -Z * 0.9, W * 1.2, H * 1.2, NECK), at(0, H * 0.25, -Z * 0.35, W * 1.62, H * 1.62, HEAD), at(0, H * 0.32, Z * 0.18, W * 1.5, H * 1.5, HEAD), at(0, H * 0.34, Z * 0.36, W * 1.2, H * 1.22, HEAD)], {"xf": xf, "bev": 0.36})
			s.loft(st, [at(0, a.y - 0.02, a.z - 0.02, nw * 1.5, nh * 1.5, CHEST), at(0, lerpf(a.y, top.y, 0.75), lerpf(a.z, top.z, 0.75), nw * 1.6, nh * 1.5, NECK)], {"bev": 0.3})
		"horse":
			var st := {"c": c2, "tex": "fur", "k": 1.8}
			var back := Vector3(0, top.z - a.z, a.y - top.y).normalized() * -1.0 # out of the back of the neck
			if back.y < 0: back = -back
			var p0 := a.lerp(top, 0.3) + back * nh * 0.98
			var p1 := top + back * nh * 0.72
			s.loft(st, [at(0, p0.y, p0.z, 0.04 * g, 0.06 * g, CHEST, NECK, 0.6), at(0, p0.lerp(p1, 0.5).y, p0.lerp(p1, 0.5).z, 0.05 * g, 0.1 * g, NECK), at(0, p1.y + 0.03, p1.z, 0.05 * g, 0.09 * g, NECK, HEAD, 0.5)])
			s.loft(st, [at(0, H * 1.35, -Z * 0.2, W * 0.4, H * 0.22, HEAD), at(0, H * 1.12, Z * 0.72, W * 0.26, H * 0.12, HEAD)], {"xf": xf})
	if o.has("shag"): s.loft({"c": c2, "tex": "wool"}, [at(0, H * 0.9, -Z * 0.4, W * 1.12, H * 0.9, HEAD), at(0, H * 1.1, Z * 0.72, W * 0.9, H * 0.42, HEAD)], {"xf": xf, "bev": 0.35})

func _trunk(xf: Transform3D, c: Color, mw: float, mh: float, Z: float, my: float, g: float) -> void:
	var p := Vector3(0, my + mh * 0.3, Z * 0.7)
	bones([[xf * (p + Vector3(0, -0.12, 0.2) * g), HEAD], [xf * (p + Vector3(0, -0.85, 0.36) * g), TRUNK]])
	s.loft({"c": c, "tex": "hide", "k": 1.6, "shine": [0.0, 0.12, 0.0]}, [at(0, p.y, p.z, mw, mh, HEAD), at(0, p.y - 0.12 * g, p.z + 0.22 * g, mw * 0.8, mh * 0.85, HEAD, TRUNK, 0.5), at(0, p.y - 0.5 * g, p.z + 0.36 * g, mw * 0.6, mw * 0.6, TRUNK), at(0, p.y - 0.95 * g, p.z + 0.36 * g, mw * 0.45, mw * 0.45, TRUNK, TRUNK2, 0.6), at(0, p.y - 1.35 * g, p.z + 0.42 * g, mw * 0.36, mw * 0.36, TRUNK2)], {"xf": xf})
	s.loft({"c": c2, "tex": "smooth", "shine": [0.0, 0.5, 0.0]}, [at(mw * 1.15, p.y - mh * 0.5, Z * 0.6, 0.06 * g, 0.06 * g, HEAD), at(mw * 1.35, p.y - mh * 1.1, Z * 0.6 + 0.36 * g, 0.055 * g, 0.055 * g, HEAD), at(mw * 1.3, p.y - mh * 0.95, Z * 0.6 + 0.7 * g, 0.02 * g, 0.02 * g, HEAD)], {"xf": xf, "twin": 1, "caps": "end"})

func _tail(o: Dictionary, leg: float, h: float, l: float, w: float, g: float, skin: Dictionary, like: String) -> void:
	var y := leg + h * 0.86
	var z := -l * 0.47
	var n: float = o.tail[1] * g
	var st := {"c": c1, "tex": skin.tex, "shine": skin.shine}
	var q := 0.03 * g
	match o.tail[0]:
		"tuft":
			q = maxf(0.022, 0.026 * g * (o.size * 0.5 + 0.4))
			st.merge({"tip": Color("#4a3a30") if not alien else c2, "tip0": 0.74})
			if like in ["lion"]: st.tip = c2
			rest[TAIL2] = Vector3(0, y - n * 0.45, z - n * 0.16)
			s.loft(st, [at(0, y, z, q * 1.3, q * 1.3, TAIL), at(0, y - n * 0.42, z - n * 0.16, q, q, TAIL, TAIL2, 0.5), at(0, y - n * 0.74, z - n * 0.18, q * 0.9, q * 0.9, TAIL2), at(0, y - n * 0.86, z - n * 0.18, q * 2.2, q * 2.2, TAIL2), at(0, y - n * 1.05, z - n * 0.18, q * 0.8, q * 0.8, TAIL2)], {"caps": "end"})
		"hair":
			rest[TAIL2] = Vector3(0, y - n * 0.35, z - n * 0.2)
			s.loft({"c": c2, "tex": "fur", "k": 1.8}, [at(0, y, z + 0.02, 0.05 * g, 0.05 * g, TAIL), at(0, y - n * 0.16, z - n * 0.18, 0.085 * g, 0.075 * g, TAIL, TAIL2, 0.4), at(0, y - n * 0.65, z - n * 0.2, 0.1 * g, 0.08 * g, TAIL2), at(0, y - n, z - n * 0.16, 0.05 * g, 0.04 * g, TAIL2)], {"caps": "end"})
		"bush":
			rest[TAIL2] = Vector3(0, y - n * 0.22, z - n * 0.4)
			st.merge({"tip": c2, "tip0": 0.78})
			q = n * 0.17
			s.loft(st, [at(0, y, z + 0.02, q * 0.5, q * 0.5, TAIL), at(0, y - n * 0.2, z - n * 0.35, q, q, TAIL, TAIL2, 0.5), at(0, y - n * 0.42, z - n * 0.72, q * 1.05, q * 1.05, TAIL2), at(0, y - n * 0.5, z - n * 1.05, q * 0.35, q * 0.35, TAIL2)], {"bev": 0.25, "caps": "end"})
		"long":
			rest[TAIL2] = Vector3(0, y - n * 0.35, z - n * 0.4)
			st.merge({"mark": "rings", "c2": c2, "size": 0.13, "much": 0.4, "tip": c2, "tip0": 0.86})
			s.loft(st, [at(0, y, z, q * 1.3, q * 1.3, TAIL), at(0, y - n * 0.35, z - n * 0.38, q * 1.1, q * 1.1, TAIL, TAIL2, 0.5), at(0, y - n * 0.38, z - n * 0.75, q, q, TAIL2), at(0, y - n * 0.2, z - n * 1.0, q * 0.9, q * 0.9, TAIL2)], {"caps": "end"})
		"curl":
			rest[TAIL2] = Vector3(0, y, z - 0.06)
			s.loft(st, [at(0, y - 0.03, z, q, q, TAIL), at(0, y + 0.05, z - 0.07, q * 0.8, q * 0.8, TAIL), at(0, y - 0.02, z - 0.12, q * 0.7, q * 0.7, TAIL2), at(0, y - 0.08, z - 0.08, q * 0.4, q * 0.4, TAIL2)], {"caps": "end"})
		_: # stub, up, puff
			var white := {"c": c2 if like in ["deer", "rabbit", "reindeer"] else skin.c, "tex": "fur"}
			var lift := 0.7 if o.tail[0] == "up" else -0.5
			q = n * (0.62 if o.tail[0] == "puff" else 0.36)
			if o.tail[0] == "puff": y = leg + h * 0.45
			s.loft(white, [at(0, y, z + n * 0.3, q, q, TAIL), at(0, y + lift * n * 0.4, z - n * 0.35, q * 1.1, q * 1.1, TAIL), at(0, y + lift * n, z - n * 0.8, q * 0.5, q * 0.5, TAIL)], {"caps": "end"})

# ------------------------------------------------------------------ birds
enum {B_BODY, B_NECK, B_HEAD, B_EYES, B_TAIL, B_WING, B_WINGL, B_TIP, B_TIPL, B_LEG, B_LEGL, B_FOOT, B_FOOTL}
func _bird(z: Vector3) -> void:
	plan = "bird"
	s.first_twin = B_WING
	var id: String = k.id
	var fly: bool = k.habitat == "air"
	var duck := id == "duck"
	var hen: bool = id == "crest_hen"
	var w := z.x * 0.5; var h := z.y; var l := z.z
	var leg := h * (0.24 if not duck else 0.12)
	var by := leg + h * 0.2
	if fly: by = h * 0.45
	var orange := Color("#f0a030") if not alien else c2
	var plume := {"c": c1, "tex": "feather"}
	var quill := {"c": c1.darkened(0.12), "tex": "feather", "k": 1.3, "tip": c1.darkened(0.3), "tip0": 0.7}
	if duck: plume.c = c2; quill.c = c2.darkened(0.14); quill.tip = Color("#3f5f8a")
	if fly: quill = {"c": c2, "tex": "feather", "k": 1.3, "base": Color("#f2c838"), "base1": 0.3, "tip": c2.darkened(0.3), "tip0": 0.8}
	if hen: quill.tip = c2
	var ny := by + h * 0.12
	var neck := Vector3(0, ny, l * 0.2)
	var head := Vector3(0, h * (0.76 if not duck else 0.98), l * 0.3)
	if fly: head = Vector3(0, by + h * 0.2, l * 0.3)
	bones([[Vector3(0, by, 0), -1], [neck, B_BODY], [head, B_NECK], [head + Vector3(0, h * 0.06, 0), B_HEAD], [Vector3(0, by + h * 0.05, -l * 0.34), B_BODY]])
	pair(Vector3(w * 0.86, by + h * 0.1, l * 0.08), B_BODY)
	pair(Vector3(w * 0.86 + l * 0.42, by + h * 0.1, l * 0.02), B_WING, 1)
	pair(Vector3(w * 0.42, by - h * 0.1, 0), B_BODY)
	pair(Vector3(w * 0.42, leg * 0.5, 0), B_LEG, 1)
	info = {"leg": maxf(leg, 0.1), "fly": fly, "duck": duck, "nape": head, "chest": neck}
	s.loft(plume, [at(0, by + h * 0.05, -l * 0.42, w * 0.4, h * 0.1, B_BODY), at(0, by, -l * 0.2, w * 0.86, h * 0.19, B_BODY), at(0, by - h * 0.01, l * 0.1, w * 0.96, h * 0.22, B_BODY), at(0, by + h * 0.04, l * 0.34, w * 0.6, h * 0.15, B_BODY)], {"bev": 0.36})
	var ruff := plume.duplicate()
	if duck: ruff.merge({"c": c1, "base": Color("#f2efe6"), "base1": 0.28}, true)
	s.loft(ruff, [at(0, ny - h * 0.06, l * 0.18, w * 0.62, h * 0.13, B_BODY), at(0, lerpf(ny, head.y, 0.7), l * 0.26, w * 0.42, h * 0.1, B_NECK), at(0, head.y, head.z, w * 0.4, h * 0.09, B_HEAD)], {"caps": "none", "bev": 0.25})
	var hs := h * (0.17 if fly else (0.14 if duck else 0.105))
	var hx := w * (0.5 if not fly else 0.6)
	var hz := l * 0.13
	var hc := {"c": c1, "tex": "feather", "k": 0.7}
	if fly: hc.bands = [[0.55, 1.1, Color("#f4efe4")]]
	s.loft(hc, [at(0, head.y + hs * 0.5, head.z - hz, hx * 0.9, hs * 0.9, B_HEAD), at(0, head.y + hs * 0.5, head.z + hz * 0.9, hx, hs, B_HEAD)], {"bev": 0.28})
	var bz := head.z + hz * 0.8
	var bill := {"c": orange, "tex": "smooth", "shine": [0.0, 0.4, 0.0], "tip": orange.darkened(0.2), "tip0": 0.7}
	if fly:
		bill = {"c": Color("#2a2a30"), "tex": "smooth", "shine": [0.0, 0.5, 0.0]}
		s.loft(bill, [at(0, head.y + hs * 0.7, bz, hx * 0.4, hs * 0.5, B_HEAD), at(0, head.y + hs * 0.55, bz + l * 0.1, hx * 0.3, hs * 0.4, B_HEAD), at(0, head.y + hs * 0.02, bz + l * 0.13, hx * 0.12, hs * 0.16, B_HEAD)], {"caps": "end"})
	elif duck: s.loft(bill, [at(0, head.y + hs * 0.3, bz, hx * 0.58, hs * 0.28, B_HEAD), at(0, head.y + hs * 0.14, bz + l * 0.2, hx * 0.72, hs * 0.13, B_HEAD)], {"caps": "end"})
	else: s.loft(bill, [at(0, head.y + hs * 0.36, bz, hx * 0.42, hs * 0.4, B_HEAD), at(0, head.y + hs * 0.2, bz + l * 0.17, hx * 0.12, hs * 0.14, B_HEAD)], {"caps": "end"})
	eyes(Transform3D.IDENTITY, Vector3(hx + 0.006, head.y + hs * 0.8, head.z + hz * 0.25), Vector3(1, 0, 0.1), clampf(hs * 0.75, 0.04, 0.07), B_EYES)
	if not duck and not fly: # comb and wattle
		var red := {"c": c2, "tex": "smooth", "shine": [0.0, 0.3, 0.5 if alien else 0.0]}
		s.loft(red, [at(0, head.y + hs * 1.5, head.z - hz * 1.1, w * 0.1, hs * 0.3, B_HEAD), at(0, head.y + hs * (1.9 if not hen else 3.0), head.z - hz * (0.2 if not hen else 0.9), w * 0.1, hs * (0.6 if not hen else 1.5), B_HEAD), at(0, head.y + hs * 1.55, head.z + hz * 0.9, w * 0.09, hs * 0.3, B_HEAD)])
		s.box(red, Vector3(0, head.y - hs * 0.45, bz + 0.01), Vector3(w * 0.3, hs * 0.9, 0.03), B_HEAD)
	# tail
	var tl := l * (0.36 if not fly else 0.7)
	var lift := 0.7 if not fly and not duck else (0.25 if duck else -0.12)
	var ts := {"c": c1.darkened(0.08) if not duck else c2.darkened(0.2), "tex": "feather", "k": 1.4, "tip": quill.tip, "tip0": 0.6}
	s.loft(ts, [at(0, by + h * 0.04, -l * 0.34, w * 0.5, h * 0.1, B_TAIL), at(0, by + h * 0.06 + tl * lift, -l * 0.34 - tl, w * (0.55 if not fly else 0.32), h * (0.07 if not fly else 0.02), B_TAIL)], {"caps": "end"})
	# wings: folded against the body, opened by the bones when it flies
	var ww := l * 0.27
	if fly: s.loft(quill, [at(w * 0.7, by + h * 0.1, l * 0.04, ww * 0.9, 0.018, B_WING), at(w * 0.86 + l * 0.42, by + h * 0.1, l * 0.02, ww, 0.016, B_WING, B_TIP, 0.5), at(w * 0.86 + l * 0.95, by + h * 0.1, -l * 0.12, ww * 0.5, 0.01, B_TIP)], {"twin": 1, "caps": "end"})
	else:
		rest[B_TIP] = rest[B_WING] + Vector3(0, -h * 0.1, -l * 0.2)
		rest[B_TIPL] = rest[B_TIP] * Vector3(-1, 1, 1)
		s.loft(quill, [at(w * 0.94, by + h * 0.05, l * 0.24, 0.022, h * 0.1, B_WING), at(w * 1.02, by + h * 0.02, 0, 0.024, h * 0.15, B_WING), at(w * 0.9, by + h * 0.03, -l * 0.36, 0.014, h * 0.07, B_WING)], {"twin": 1})
	var shin := {"c": orange, "tex": "smooth", "shine": [0.0, 0.25, 0.0]}
	if fly: shin.c = Color("#5a5560")
	var t := 0.018 + z.x * 0.01
	s.loft(plume, [at(w * 0.42, by - h * 0.06, 0, w * 0.3, l * 0.13, B_LEG), at(w * 0.42, leg * 0.72, 0, t * 1.4, t * 1.6, B_LEG)], {"twin": 1, "caps": "end"})
	s.loft(shin, [at(w * 0.42, leg * 0.85, 0, t, t, B_LEG), at(w * 0.42, leg * 0.45, -0.01, t, t, B_LEG, B_FOOT, 0.5), at(w * 0.42, 0.02, 0, t, t, B_FOOT)], {"twin": 1, "caps": "none"})
	s.loft(shin, [at(w * 0.42, 0.014, -l * 0.07, t * 1.0, 0.014, B_FOOT), at(w * 0.42, 0.014, l * 0.16, t * (3.2 if duck else 2.4), 0.012, B_FOOT)], {"twin": 1})

# ------------------------------------------------------------------ on two legs
enum {P_BODY, P_HEAD, P_EYES, P_TAIL, P_WING, P_WINGL, P_LEG, P_LEGL}
func _penguin(z: Vector3) -> void:
	plan = "penguin"
	s.first_twin = P_WING
	var w := z.x * 0.5; var h := z.y; var l := z.z * 0.5
	bones([[Vector3(0, h * 0.12, 0), -1], [Vector3(0, h * 0.7, 0), P_BODY], [Vector3(0, h * 0.84, l * 0.4), P_HEAD], [Vector3(0, h * 0.12, -l * 0.7), P_BODY]])
	pair(Vector3(w * 0.9, h * 0.62, 0), P_BODY)
	pair(Vector3(w * 0.42, h * 0.1, 0), P_BODY)
	info = {"leg": 0.16}
	s.loft({"c": c1, "tex": "feather", "k": 0.8}, [at(0, h * 0.03, -l * 0.05, w * 0.72, l * 0.7, P_BODY), at(0, h * 0.2, 0, w * 0.98, l * 0.98, P_BODY), at(0, h * 0.48, 0, w * 0.94, l * 0.94, P_BODY), at(0, h * 0.7, 0, w * 0.64, l * 0.66, P_BODY, P_HEAD, 0.4)], {"bev": 0.32})
	s.loft({"c": c2, "tex": "feather", "k": 0.4, "tip": Color("#f6cf6a"), "tip0": 0.84}, [at(0, h * 0.06, l * 0.3, w * 0.58, l * 0.5, P_BODY), at(0, h * 0.2, l * 0.42, w * 0.76, l * 0.6, P_BODY), at(0, h * 0.5, l * 0.4, w * 0.68, l * 0.58, P_BODY), at(0, h * 0.67, l * 0.24, w * 0.4, l * 0.46, P_BODY)], {"bev": 0.3})
	s.loft({"c": c1, "tex": "feather", "k": 0.5}, [at(0, h * 0.68, 0, w * 0.6, l * 0.62, P_HEAD), at(0, h * 0.8, l * 0.04, w * 0.68, l * 0.7, P_HEAD), at(0, h * 0.98, l * 0.02, w * 0.56, l * 0.56, P_HEAD)], {"bev": 0.34})
	s.plate({"c": Color("#f0a83a"), "tex": "smooth"}, Vector3(w * 0.68 + 0.004, h * 0.78, -l * 0.1), Vector3.RIGHT, Vector3.UP, l * 0.36, h * 0.09, P_HEAD, 1)
	s.loft({"c": Color("#2c2c34"), "tex": "smooth", "tip": Color("#f0a030"), "tip0": 0.4, "shine": [0.0, 0.4, 0.0]}, [at(0, h * 0.83, l * 0.6, w * 0.2, h * 0.032, P_HEAD), at(0, h * 0.815, l * 1.25, w * 0.08, h * 0.014, P_HEAD)], {"caps": "end"})
	eyes(Transform3D.IDENTITY, Vector3(w * 0.66 + 0.008, h * 0.87, l * 0.3), Vector3(1, 0, 0.12), 0.055, P_EYES, {"eye": Color("#5a3a2a")})
	s.loft({"c": c1, "tex": "feather", "k": 0.8}, [at(w * 0.95, h * 0.64, 0, 0.022, l * 0.36, P_WING), at(w * 1.12, h * 0.42, -l * 0.05, 0.02, l * 0.4, P_WING), at(w * 1.18, h * 0.22, -l * 0.12, 0.012, l * 0.2, P_WING)], {"twin": 1})
	s.loft({"c": c1, "tex": "feather"}, [at(0, h * 0.1, -l * 0.7, w * 0.4, 0.03, P_TAIL), at(0, h * 0.02, -l * 1.25, w * 0.24, 0.012, P_TAIL)], {"caps": "end"})
	s.loft({"c": Color("#f0a030"), "tex": "smooth"}, [at(w * 0.42, h * 0.03, -l * 0.1, w * 0.26, h * 0.03, P_LEG), at(w * 0.46, h * 0.018, l * 0.95, w * 0.36, h * 0.016, P_LEG)], {"twin": 1})

enum {K_HIPS, K_CHEST, K_HEAD, K_EYES, K_TAIL, K_TAIL2, K_EAR, K_EARL, K_ARM, K_ARML, K_LEG, K_LEGL, K_SHIN, K_SHINL, K_FOOT, K_FOOTL}
func _kangaroo(z: Vector3) -> void:
	plan = "hopper"
	s.first_twin = K_EAR
	var g := z.y / 1.6
	var fur := {"c": c1, "tex": "fur", "under": c2, "low": 0.3}
	bones([[Vector3(0, 0.62, -0.12) * g, -1], [Vector3(0, 0.86, 0.02) * g, K_HIPS], [Vector3(0, 1.26, 0.16) * g, K_CHEST], [Vector3(0, 1.42, 0.28) * g, K_HEAD], [Vector3(0, 0.5, -0.3) * g, K_HIPS], [Vector3(0, 0.18, -0.62) * g, K_TAIL]])
	pair(Vector3(0.06, 1.46, 0.14) * g, K_HEAD)
	pair(Vector3(0.15, 1.08, 0.18) * g, K_CHEST)
	pair(Vector3(0.17, 0.6, -0.08) * g, K_HIPS)
	pair(Vector3(0.2, 0.36, 0.16) * g, K_LEG, 2 - 1)
	pair(Vector3(0.2, 0.08, -0.14) * g, K_SHIN, 1)
	info = {"leg": 0.6 * g}
	s.loft(fur, [at(0, 0.42 * g, -0.3 * g, 0.13 * g, 0.12 * g, K_HIPS), at(0, 0.58 * g, -0.16 * g, 0.24 * g, 0.25 * g, K_HIPS), at(0, 0.84 * g, 0.02 * g, 0.2 * g, 0.21 * g, K_HIPS, K_CHEST, 0.6), at(0, 1.08 * g, 0.12 * g, 0.16 * g, 0.16 * g, K_CHEST), at(0, 1.3 * g, 0.18 * g, 0.085 * g, 0.09 * g, K_CHEST, K_HEAD, 0.6)], {"bev": 0.32})
	var xf := Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.38, 0.2) * g)
	s.loft({"c": c1, "tex": "fur"}, [at(0, 0, -0.1 * g, 0.09 * g, 0.09 * g, K_HEAD), at(0, 0.01 * g, 0.08 * g, 0.105 * g, 0.1 * g, K_HEAD)], {"xf": xf, "bev": 0.25})
	s.loft({"c": c1.lerp(c2, 0.4), "c2": Color("#2a2326"), "tex": "fur", "end": "nose"}, [at(0, -0.02 * g, 0.06 * g, 0.075 * g, 0.075 * g, K_HEAD), at(0, -0.04 * g, 0.24 * g, 0.055 * g, 0.055 * g, K_HEAD)], {"xf": xf, "caps": "end"})
	eyes(xf, Vector3(0.105 * g + 0.006, 0.04 * g, 0.03 * g), Vector3(1, 0, 0.2), 0.07 * g, K_EYES)
	s.loft({"c": c1, "tex": "fur", "tip": c1.darkened(0.4), "tip0": 0.75}, [at(0.055 * g, 0.06 * g, -0.05 * g, 0.03 * g, 0.012, K_EAR), at(0.085 * g, 0.2 * g, -0.07 * g, 0.045 * g, 0.012, K_EAR), at(0.1 * g, 0.31 * g, -0.09 * g, 0.015 * g, 0.01, K_EAR)], {"xf": xf, "twin": 1, "caps": "end"})
	s.loft(fur.merged({"tip": c1.darkened(0.35), "tip0": 0.8}), [at(0, 0.52 * g, -0.26 * g, 0.12 * g, 0.12 * g, K_TAIL), at(0, 0.22 * g, -0.56 * g, 0.085 * g, 0.085 * g, K_TAIL, K_TAIL2, 0.5), at(0, 0.08 * g, -0.95 * g, 0.05 * g, 0.05 * g, K_TAIL2), at(0, 0.05 * g, -1.2 * g, 0.03 * g, 0.03 * g, K_TAIL2)], {"caps": "end"})
	var limb := {"c": c1, "tex": "fur", "tip": c1.darkened(0.45), "tip0": 0.78}
	s.loft(limb, [at(0.15 * g, 1.1 * g, 0.17 * g, 0.045 * g, 0.055 * g, K_ARM), at(0.16 * g, 0.92 * g, 0.24 * g, 0.036 * g, 0.036 * g, K_ARM), at(0.13 * g, 0.84 * g, 0.4 * g, 0.034 * g, 0.034 * g, K_ARM)], {"twin": 1})
	s.loft({"c": c1, "tex": "fur"}, [at(0.17 * g, 0.7 * g, -0.12 * g, 0.09 * g, 0.18 * g, K_LEG), at(0.2 * g, 0.38 * g, 0.14 * g, 0.07 * g, 0.09 * g, K_LEG, K_SHIN, 0.4), at(0.2 * g, 0.2 * g, -0.02 * g, 0.045 * g, 0.05 * g, K_SHIN), at(0.2 * g, 0.07 * g, -0.15 * g, 0.045 * g, 0.045 * g, K_SHIN, K_FOOT, 0.5)], {"twin": 1})
	s.loft(limb, [at(0.2 * g, 0.045 * g, -0.18 * g, 0.045 * g, 0.045 * g, K_FOOT), at(0.21 * g, 0.03 * g, 0.24 * g, 0.055 * g, 0.03 * g, K_FOOT)], {"twin": 1})

enum {G_BODY, G_EYES, G_ARM, G_ARML, G_LEG, G_LEGL, G_SHIN, G_SHINL}
func _frog(z: Vector3) -> void:
	plan = "frog"
	s.first_twin = G_ARM
	var g := z.y / 0.3
	var skin := {"c": c1, "tex": "smooth", "k": 1.6, "mark": "spots", "c2": c1.darkened(0.3), "size": 0.09 * g, "much": 0.55, "under": c2, "low": 0.34, "shine": [0.0, 0.55, 0.0]}
	bones([[Vector3(0, 0.08, -0.04) * g, -1], [Vector3(0, 0.23, 0.08) * g, G_BODY]])
	pair(Vector3(0.09, 0.1, 0.07) * g, G_BODY)
	pair(Vector3(0.09, 0.08, -0.08) * g, G_BODY)
	pair(Vector3(0.15, 0.09, 0.02) * g, G_LEG, 1)
	info = {"leg": 0.2 * g}
	var xf := Transform3D(Basis(Vector3.RIGHT, -0.38), Vector3(0, 0.11, 0) * g)
	s.loft(skin, [at(0, -0.01 * g, -0.15 * g, 0.05 * g, 0.045 * g, G_BODY), at(0, 0, -0.05 * g, 0.105 * g, 0.075 * g, G_BODY), at(0, 0.01 * g, 0.07 * g, 0.115 * g, 0.07 * g, G_BODY), at(0, 0.0, 0.16 * g, 0.075 * g, 0.045 * g, G_BODY)], {"xf": xf, "bev": 0.32})
	s.box({"c": c1, "tex": "smooth", "shine": [0.0, 0.5, 0.0]}, Vector3(0.068, 0.235, 0.075) * g, Vector3(0.06, 0.06, 0.065) * g, G_BODY, Vector3(-0.2, 0, 0), {"twin": 1})
	eyes(Transform3D.IDENTITY, Vector3(0.068 * g + 0.03 * g + 0.004, 0.238 * g, 0.08 * g), Vector3(1, 0, 0), 0.05 * g, G_EYES, {"eye": Color("#e8b83c"), "pupil": "bar"})
	s.loft(skin, [at(0.1 * g, 0.11 * g, 0.07 * g, 0.024 * g, 0.026 * g, G_ARM), at(0.13 * g, 0.012 * g, 0.1 * g, 0.018 * g, 0.018 * g, G_ARM), at(0.14 * g, 0.01 * g, 0.16 * g, 0.034 * g, 0.01 * g, G_ARM)], {"twin": 1})
	s.loft(skin, [at(0.08 * g, 0.07 * g, -0.1 * g, 0.03 * g, 0.045 * g, G_LEG), at(0.15 * g, 0.09 * g, 0.0, 0.028 * g, 0.036 * g, G_LEG, G_SHIN, 0.5), at(0.14 * g, 0.03 * g, -0.11 * g, 0.02 * g, 0.022 * g, G_SHIN), at(0.18 * g, 0.012 * g, 0.03 * g, 0.045 * g, 0.012 * g, G_SHIN)], {"twin": 1})

# ------------------------------------------------------------------ crabs and turtles
enum {C_BODY, C_EYES, C_CLAW, C_CLAWL, C_PINCH, C_PINCHL, C_L1, C_L1L, C_L2, C_L2L, C_L3, C_L3L}
func _crab(z: Vector3) -> void:
	plan = "crab"
	s.first_twin = C_CLAW
	var g := z.x / 0.5
	var glow := 0.25 if alien else 0.0
	var shell := {"c": c1, "tex": "stone" if alien else "smooth", "k": 1.3, "mark": "spots", "c2": c2, "size": 0.12 * g, "much": 0.4, "shine": [0.0, 0.7 if alien else 0.35, glow], "under": c2, "low": 0.25}
	bones([[Vector3(0, 0.15, 0) * g, -1], [Vector3(0, 0.3, 0.1) * g, C_BODY]])
	pair(Vector3(0.17, 0.15, 0.1) * g, C_BODY)
	pair(Vector3(0.27, 0.16, 0.24) * g, C_CLAW, 1)
	for i in 3: pair(Vector3(0.17, 0.14, 0.06 - i * 0.08) * g, C_BODY)
	info = {"leg": 0.2 * g}
	s.loft(shell, [at(0, 0.14 * g, -0.15 * g, 0.13 * g, 0.045 * g, C_BODY), at(0, 0.16 * g, -0.04 * g, 0.21 * g, 0.075 * g, C_BODY), at(0, 0.16 * g, 0.08 * g, 0.21 * g, 0.07 * g, C_BODY), at(0, 0.14 * g, 0.16 * g, 0.15 * g, 0.045 * g, C_BODY)], {"bev": 0.3})
	s.loft({"c": c1.lightened(0.1), "tex": "smooth"}, [at(0.06 * g, 0.18 * g, 0.12 * g, 0.012 * g, 0.012 * g, C_BODY), at(0.065 * g, 0.27 * g, 0.14 * g, 0.012 * g, 0.012 * g, C_BODY)], {"twin": 1, "caps": "none"})
	s.box({"c": Color("#1c1a20"), "tex": "smooth", "shine": [0.0, 0.9, 0.0]}, Vector3(0.066, 0.29, 0.145) * g, Vector3.ONE * 0.05 * g, C_EYES, Vector3.ZERO, {"twin": 1})
	var limb := {"c": c1.darkened(0.08), "tex": "smooth", "shine": shell.shine, "tip": c2, "tip0": 0.8}
	s.loft(limb, [at(0.17 * g, 0.15 * g, 0.1 * g, 0.03 * g, 0.03 * g, C_CLAW), at(0.29 * g, 0.17 * g, 0.18 * g, 0.03 * g, 0.03 * g, C_CLAW)], {"twin": 1, "caps": "none"})
	s.loft(shell, [at(0.28 * g, 0.17 * g, 0.16 * g, 0.045 * g, 0.045 * g, C_CLAW), at(0.27 * g, 0.18 * g, 0.26 * g, 0.075 * g, 0.06 * g, C_CLAW), at(0.22 * g, 0.18 * g, 0.38 * g, 0.022 * g, 0.03 * g, C_CLAW)], {"twin": 1})
	s.loft(limb, [at(0.31 * g, 0.18 * g, 0.26 * g, 0.03 * g, 0.03 * g, C_PINCH), at(0.29 * g, 0.18 * g, 0.38 * g, 0.012 * g, 0.018 * g, C_PINCH)], {"twin": 1})
	for i in 3:
		var a := 0.06 - i * 0.08
		var b := C_L1 + i * 2
		s.loft(limb, [at(0.17 * g, 0.14 * g, a * g, 0.02 * g, 0.022 * g, b), at(0.3 * g, 0.17 * g, (a * 1.8 - 0.02) * g, 0.018 * g, 0.018 * g, b), at(0.38 * g, 0.0, (a * 2.4 - 0.03) * g, 0.008 * g, 0.008 * g, b)], {"twin": 1, "caps": "none"})

enum {T_BODY, T_HEAD, T_EYES, T_FIN, T_FINL, T_BACK, T_BACKL}
func _turtle(z: Vector3) -> void:
	plan = "turtle"
	s.first_twin = T_FIN
	var g := z.z / 1.1
	var skin := {"c": c2, "tex": "scale", "k": 1.5, "mark": "blotch", "c2": c1, "size": 0.12 * g, "much": 0.42, "shine": [0.0, 0.3, 0.0]}
	bones([[Vector3(0, 0.22, 0) * g, -1], [Vector3(0, 0.22, 0.36) * g, T_BODY], [Vector3(0, 0.28, 0.5) * g, T_HEAD]])
	pair(Vector3(0.28, 0.17, 0.26) * g, T_BODY)
	pair(Vector3(0.24, 0.15, -0.3) * g, T_BODY)
	info = {"leg": 0.3 * g}
	s.loft({"c": c1, "tex": "smooth", "k": 1.2, "mark": "net", "c2": c1.lerp(c2, 0.6), "size": 0.2 * g, "much": 0.3, "shine": [0.0, 0.5, 0.0]}, [at(0, 0.22 * g, -0.44 * g, 0.12 * g, 0.06 * g, T_BODY), at(0, 0.27 * g, -0.22 * g, 0.33 * g, 0.15 * g, T_BODY), at(0, 0.28 * g, 0.12 * g, 0.38 * g, 0.17 * g, T_BODY), at(0, 0.24 * g, 0.38 * g, 0.24 * g, 0.09 * g, T_BODY)], {"bev": 0.42})
	s.loft({"c": Color("#e6d8a8"), "tex": "scale"}, [at(0, 0.14 * g, -0.36 * g, 0.16 * g, 0.03 * g, T_BODY), at(0, 0.13 * g, 0.12 * g, 0.32 * g, 0.04 * g, T_BODY), at(0, 0.15 * g, 0.36 * g, 0.2 * g, 0.04 * g, T_BODY)])
	s.loft(skin, [at(0, 0.21 * g, 0.3 * g, 0.085 * g, 0.075 * g, T_BODY), at(0, 0.24 * g, 0.44 * g, 0.09 * g, 0.085 * g, T_HEAD), at(0, 0.25 * g, 0.56 * g, 0.095 * g, 0.085 * g, T_HEAD), at(0, 0.23 * g, 0.65 * g, 0.05 * g, 0.05 * g, T_HEAD)], {"bev": 0.25})
	eyes(Transform3D.IDENTITY, Vector3(0.095 * g + 0.004, 0.275 * g, 0.55 * g), Vector3(1, 0, 0.1), 0.055 * g, T_EYES)
	s.loft(skin, [at(0.26 * g, 0.17 * g, 0.27 * g, 0.09 * g, 0.035 * g, T_FIN), at(0.55 * g, 0.16 * g, 0.24 * g, 0.12 * g, 0.022 * g, T_FIN), at(0.86 * g, 0.14 * g, -0.02 * g, 0.045 * g, 0.012 * g, T_FIN)], {"twin": 1})
	s.loft(skin, [at(0.2 * g, 0.15 * g, -0.3 * g, 0.06 * g, 0.03 * g, T_BACK), at(0.38 * g, 0.13 * g, -0.48 * g, 0.08 * g, 0.016 * g, T_BACK)], {"twin": 1})

# ------------------------------------------------------------------ in the water
## Everything long that swims by bending: head, middle, back, tail, then fins.
enum {W_MID, W_HEAD, W_EYES, W_BACK, W_TAIL, W_FIN, W_FINL}
func _fish(z: Vector3) -> void:
	plan = "fish"
	s.first_twin = W_FIN
	var w := minf(z.x * 0.5, z.y * 0.36); var h := z.y * 0.5; var l := z.z
	var id: String = k.id
	var glow: float = float(k.get("glow", 0.0))
	var skin := {"c": c1, "tex": "scale", "under": c2 if id != "angelfish" else c1, "low": 0.28, "shine": [0.25, 0.6, glow * 0.7], "back": c1.darkened(0.2)}
	if id == "clownfish": skin.merge({"bands": [[0.1, 0.17, c2], [0.42, 0.56, c2], [0.76, 0.86, c2]], "under": c1}, true)
	if id == "angelfish": skin.merge({"bands": [[0.2, 0.28, c2], [0.46, 0.56, c2], [0.78, 0.84, c2]]})
	if id == "lantern_salmon": skin.merge({"mark": "spots", "c2": c2, "size": 0.12, "much": 0.7})
	var tall := h > w * 3.0
	info = {"leg": 0.3, "side": true, "fast": z.z}
	bones([[Vector3(0, h, 0), -1], [Vector3(0, h, l * 0.16), W_MID], [Vector3(0, h * 1.3, l * 0.36), W_HEAD], [Vector3(0, h, -l * 0.08), W_MID], [Vector3(0, h, -l * 0.3), W_BACK]])
	pair(Vector3(w * 0.95, h * 0.75, l * 0.16), W_HEAD)
	s.loft(skin, [at(0, h, -l * 0.36, w * 0.22, h * 0.2, W_TAIL), at(0, h, -l * 0.2, w * 0.55, h * (0.5 if not tall else 0.6), W_BACK, W_TAIL, 0.3), at(0, h, 0, w * 0.95, h * 0.9, W_MID, W_BACK, 0.4), at(0, h, l * 0.2, w, h * 0.88, W_HEAD, W_MID, 0.5), at(0, h * 0.98, l * 0.38, w * 0.72, h * 0.6, W_HEAD), at(0, h * 0.94, l * 0.49, w * 0.36, h * 0.24, W_HEAD)], {"bev": 0.34})
	eyes(Transform3D.IDENTITY, Vector3(w * 0.8 + 0.006, h * 1.18, l * 0.35), Vector3(1, 0, 0.5), clampf(h * 0.42, 0.03, 0.12), W_EYES, {"eye": Color("#e8d890"), "pupil": "round"})
	var fin := {"c": c2 if id != "clownfish" else c1, "tex": "feather", "k": 0.8, "shine": [0.0, 0.5, glow], "tip": (c2 if id != "clownfish" else Color("#1c1a20")).darkened(0.2), "tip0": 0.8}
	if id == "tuna": fin.tip = Color("#f0c030")
	for sg in [1.0, -1.0]: s.loft(fin, [at(0, h, -l * 0.33, 0.012, h * 0.2, W_TAIL), at(0, h + sg * h * 0.62, -l * 0.52, 0.008, h * 0.3, W_TAIL)], {"caps": "end"})
	s.loft(fin, [at(0, h * 1.75, l * 0.16, 0.012, l * 0.12, W_MID), at(0, h * (2.1 if not tall else 2.4), l * 0.02, 0.008, l * 0.08, W_MID)], {"caps": "end"})
	if tall: s.loft(fin, [at(0, h * 0.25, l * 0.1, 0.012, l * 0.1, W_MID), at(0, -h * 0.3, -l * 0.06, 0.008, l * 0.05, W_MID)], {"caps": "end"})
	s.loft(fin, [at(w * 0.9, h * 0.75, l * 0.16, l * 0.05, 0.008, W_FIN), at(w * 1.3 + l * 0.1, h * 0.55, l * 0.05, l * 0.035, 0.006, W_FIN)], {"twin": 1, "caps": "end"})

## Sharks, dolphins, whales and seals.
func _swimmer(z: Vector3) -> void:
	plan = "fish"
	s.first_twin = W_FIN
	var id: String = k.id
	var w := z.x * 0.5; var h := z.y * 0.5; var l := z.z
	var seal := id == "seal"
	var whale := l > 6.0
	var warm: bool = seal or whale or id == "dolphin" # their tails lie flat and beat up and down
	info = {"leg": 0.5, "side": not warm, "fast": l}
	var skin := {"c": c1, "tex": "smooth" if not whale else "hide", "k": 1.0, "under": c2, "low": 0.36 if not seal else 0.2, "back": c1.darkened(0.12), "shine": [0.0, 0.6, 0.0]}
	if seal: skin.merge({"mark": "spots", "c2": c1.darkened(0.25), "size": 0.16, "much": 0.45})
	bones([[Vector3(0, h, 0), -1], [Vector3(0, h, l * 0.2), W_MID], [Vector3(0, h, l * 0.36), W_HEAD], [Vector3(0, h, -l * 0.12), W_MID], [Vector3(0, h, -l * 0.32), W_BACK]])
	pair(Vector3(w * 0.8, h * 0.6, l * 0.16), W_MID)
	s.loft(skin, [at(0, h, -l * 0.42, w * 0.16, h * 0.16, W_TAIL), at(0, h, -l * 0.28, w * 0.4, h * 0.42, W_BACK, W_TAIL, 0.5), at(0, h * 0.98, -l * 0.06, w * 0.86, h * 0.84, W_MID, W_BACK, 0.4), at(0, h * 0.97, l * 0.14, w * 0.98, h * 0.94, W_MID), at(0, h, l * 0.32, w * 0.8, h * 0.76, W_HEAD, W_MID, 0.3), at(0, h * (1.0 if not whale else 0.94), l * 0.44, w * (0.44 if not whale else 0.62), h * (0.42 if not whale else 0.5), W_HEAD)], {"bev": 0.36})
	if whale: s.loft({"c": c2, "tex": "feather", "k": 1.6}, [at(0, h * 0.24, l * 0.05, w * 0.6, h * 0.16, W_MID), at(0, h * 0.42, l * 0.36, w * 0.66, h * 0.3, W_HEAD), at(0, h * 0.72, l * 0.46, w * 0.5, h * 0.26, W_HEAD)], {"bev": 0.3})
	elif id == "dolphin": s.loft(skin, [at(0, h * 0.86, l * 0.41, w * 0.36, h * 0.24, W_HEAD), at(0, h * 0.8, l * 0.52, w * 0.2, h * 0.13, W_HEAD)], {"caps": "end", "bev": 0.2})
	elif seal: s.loft({"c": c1.lightened(0.18), "c2": Color("#1c1a20"), "tex": "smooth", "end": "nose"}, [at(0, h * 0.95, l * 0.42, w * 0.42, h * 0.34, W_HEAD), at(0, h * 0.92, l * 0.5, w * 0.3, h * 0.24, W_HEAD)], {"caps": "end", "bev": 0.2})
	else: # a shark's snout and mouth
		s.loft(skin, [at(0, h * 1.02, l * 0.43, w * 0.46, h * 0.36, W_HEAD), at(0, h * 1.1, l * 0.51, w * 0.2, h * 0.14, W_HEAD)], {"caps": "end", "bev": 0.2})
		s.loft({"c": Color("#7a2c34"), "tex": "smooth", "tip": Color("#f4f2ec"), "tip0": 0.6}, [at(0, h * 0.62, l * 0.34, w * 0.42, h * 0.05, W_HEAD), at(0, h * 0.7, l * 0.445, w * 0.3, h * 0.05, W_HEAD)])
		for i in 3: s.plate({"c": c1.darkened(0.5), "tex": "smooth"}, Vector3(w * (0.93 - i * 0.045) + 0.012, h * 1.0, l * (0.2 + i * 0.03)), Vector3(1, 0, 0.35), Vector3.UP, l * 0.01, h * 0.5, W_MID, 1)
	eyes(Transform3D.IDENTITY, Vector3(w * (0.67 if not whale else 0.8) + 0.012, h * (1.25 if not whale else 0.9), l * (0.375 if not whale else 0.33)), Vector3(1, 0, 0.45), clampf(h * (0.3 if not seal else 0.42), 0.05, 0.24), W_EYES)
	var fin := {"c": c1.darkened(0.12), "tex": "smooth", "shine": skin.shine, "tip": c1.darkened(0.3), "tip0": 0.8}
	if not seal: s.loft(fin, [at(0, h * 1.8, l * (0.04 if not whale else -0.16), w * 0.09, l * (0.075 if not whale else 0.03), W_MID if not whale else W_BACK), at(0, h * (2.7 if not whale else 2.1), l * (-0.05 if not whale else -0.2), w * 0.03, l * 0.022, W_MID if not whale else W_BACK)], {"caps": "end"})
	var fl := w * (1.5 if not whale else 1.3)
	s.loft(fin, [at(w * 0.72, h * 0.5, l * 0.17, l * (0.065 if not whale else 0.04), h * 0.09, W_FIN), at(w * 0.8 + fl, h * 0.2, l * 0.05, l * 0.025, h * 0.03, W_FIN)], {"twin": 1, "caps": "end"})
	if warm: s.loft(fin, [at(0, h, -l * 0.42, l * 0.035, h * 0.08, W_TAIL), at(w * (1.1 if not seal else 0.7), h, -l * 0.49, l * 0.022, h * 0.03, W_TAIL)], {"twin": 1, "caps": "end"})
	else: for q in [[1.25, 0.5], [-0.75, 0.46]]: s.loft(fin, [at(0, h, -l * 0.4, w * 0.12, l * 0.04, W_TAIL), at(0, h + h * q[0], -l * q[1], w * 0.03, l * 0.022, W_TAIL)], {"caps": "end"})

enum {R_BODY, R_EYES, R_TAIL, R_TAIL2, R_WING, R_WINGL, R_TIP, R_TIPL}
func _ray(z: Vector3) -> void:
	plan = "ray"
	s.first_twin = R_WING
	var w := z.x * 0.5; var h := maxf(z.y, 0.26) * 0.5; var l := z.z
	var skin := {"c": c1, "tex": "smooth", "under": c2, "low": 0.3, "shine": [0.0, 0.5, 0.0]}
	var wing := {"c": c1, "tex": "smooth", "tip": c2 if alien else c1.lightened(0.12), "tip0": 0.8, "shine": [0.0, 0.5, 0.35 if alien else 0.0], "low": 0.0, "under": c2 if not alien else c1.lightened(0.2)}
	bones([[Vector3(0, h, 0), -1], [Vector3(0, h * 1.2, l * 0.26), R_BODY], [Vector3(0, h, -l * 0.24), R_BODY], [Vector3(0, h, -l * 0.5), R_TAIL]])
	pair(Vector3(w * 0.26, h, 0), R_BODY)
	pair(Vector3(w * 0.62, h, 0), R_WING, 1)
	info = {"leg": 0.5}
	s.loft(skin, [at(0, h, -l * 0.3, w * 0.1, h * 0.36, R_BODY), at(0, h, -l * 0.1, w * 0.3, h * 0.85, R_BODY), at(0, h, l * 0.18, w * 0.34, h, R_BODY), at(0, h, l * 0.34, w * 0.25, h * 0.6, R_BODY)], {"bev": 0.4})
	s.loft(wing, [at(w * 0.22, h, l * 0.04, l * 0.25, h * 0.62, R_WING), at(w * 0.62, h, -l * 0.0, l * 0.17, h * 0.34, R_WING, R_TIP, 0.5), at(w, h, -l * 0.14, l * 0.035, h * 0.1, R_TIP)], {"twin": 1, "caps": "end"})
	s.loft(skin, [at(w * 0.18, h * 0.9, l * 0.3, w * 0.035, h * 0.4, R_BODY), at(w * 0.15, h * 0.8, l * 0.46, w * 0.03, h * 0.22, R_BODY)], {"twin": 1, "caps": "end"})
	eyes(Transform3D.IDENTITY, Vector3(w * 0.3 + 0.012, h * 1.15, l * 0.27), Vector3(1, 0, 0.35), h * 0.5, R_EYES)
	s.loft({"c": c1.darkened(0.15), "tex": "smooth"}, [at(0, h, -l * 0.26, w * 0.035, h * 0.22, R_TAIL), at(0, h, -l * 0.5, w * 0.022, h * 0.15, R_TAIL, R_TAIL2, 0.5), at(0, h, -l * 0.82, w * 0.008, h * 0.06, R_TAIL2)], {"caps": "none"})

enum {J_BELL, J_RIM, J_ARMS, J_ARMS2}
func _jelly(z: Vector3) -> void:
	plan = "jelly"
	s.first_twin = 99
	var w := z.x * 0.5; var h := z.y; var d := z.z * 0.5
	var g := maxf(0.35, float(k.get("glow", 0.35)))
	bones([[Vector3(0, h * 0.85, 0), -1], [Vector3(0, h * 0.68, 0), J_BELL], [Vector3(0, h * 0.62, 0), J_BELL], [Vector3(0, h * 0.34, 0), J_ARMS]])
	info = {"leg": 0.5}
	s.loft({"c": c1, "tex": "smooth", "tip": c1.lightened(0.45), "tip0": 0.8, "mark": "spots", "c2": c2, "size": 0.2 * w / 0.3, "much": 0.45, "shine": [0.0, 0.8, g]}, [at(0, h * 0.62, 0, w * 0.96, d * 0.96, J_RIM), at(0, h * 0.74, 0, w, d, J_RIM, J_BELL, 0.6), at(0, h * 0.9, 0, w * 0.78, d * 0.78, J_BELL), at(0, h * 0.99, 0, w * 0.36, d * 0.36, J_BELL)], {"bev": 0.42})
	s.loft({"c": c2, "tex": "feather", "shine": [0.0, 0.6, g]}, [at(0, h * 0.66, 0, w * 0.86, d * 0.86, J_RIM), at(0, h * 0.55, 0, w * 0.96, d * 0.96, J_RIM)], {"caps": "none", "bev": 0.3})
	for i in 6:
		var a := TAU * i / 6.0
		var p := Vector3(cos(a) * w * 0.7, 0, sin(a) * d * 0.7)
		var n: float = h * [0.5, 0.36, 0.44, 0.54, 0.38, 0.46][i]
		s.loft({"c": c1.lightened(0.15), "tex": "smooth", "tip": c2, "tip0": 0.7, "shine": [0.0, 0.5, g]}, [at(p.x, h * 0.64, p.z, w * 0.055, w * 0.055, J_ARMS), at(p.x * 0.95, h * 0.62 - n * 0.55, p.z * 0.95, w * 0.045, w * 0.045, J_ARMS, J_ARMS2, 0.5), at(p.x * 0.8, h * 0.62 - n, p.z * 0.8, w * 0.02, w * 0.02, J_ARMS2)], {"caps": "none"})
	for i in 2: s.loft({"c": c2, "tex": "wool", "shine": [0.0, 0.4, g * 0.8]}, [at((i - 0.5) * w * 0.4, h * 0.66, 0, w * 0.12, w * 0.12, J_ARMS), at((i - 0.5) * w * 0.5, h * 0.36, 0, w * 0.09, w * 0.09, J_ARMS, J_ARMS2, 0.5), at((i - 0.5) * w * 0.3, h * 0.14, 0, w * 0.03, w * 0.03, J_ARMS2)], {"caps": "none"})

enum {Q_BODY, Q_EYES, Q_FIN, Q_FINL, Q_A, Q_AL, Q_B, Q_BL, Q_C, Q_CL}
func _squid(z: Vector3) -> void:
	plan = "squid"
	s.first_twin = Q_FIN
	var w := z.x * 0.5; var h := z.y * 0.5; var l := z.z
	bones([[Vector3(0, h, 0), -1], [Vector3(0, h, -l * 0.07), Q_BODY]])
	pair(Vector3(w * 0.3, h, l * 0.34), Q_BODY)
	for i in 3: pair(Vector3(w * 0.3, h + [0.4, 0.0, -0.4][i] * h, -l * 0.12), Q_BODY)
	info = {"leg": 0.5}
	var skin := {"c": c1, "tex": "smooth", "k": 1.4, "mark": "spots", "c2": c1.lerp(c2, 0.5), "size": 0.12, "much": 0.5, "shine": [0.0, 0.6, 0.0]}
	s.loft(skin, [at(0, h, -l * 0.04, w * 0.6, h * 0.62, Q_BODY), at(0, h, l * 0.12, w * 0.66, h * 0.7, Q_BODY), at(0, h, l * 0.34, w * 0.42, h * 0.46, Q_BODY), at(0, h, l * 0.5, w * 0.08, h * 0.08, Q_BODY)], {"bev": 0.36})
	s.loft({"c": c2, "tex": "smooth", "shine": [0.0, 0.5, 0.0]}, [at(0, h, -l * 0.16, w * 0.42, h * 0.42, Q_BODY), at(0, h, -l * 0.02, w * 0.52, h * 0.52, Q_BODY)], {"bev": 0.3})
	eyes(Transform3D.IDENTITY, Vector3(w * 0.5 + 0.014, h, -l * 0.085), Vector3(1, 0, 0), h * 0.5, Q_EYES, {"eye": Color("#f0d890"), "pupil": "round"})
	s.loft({"c": c1.darkened(0.08), "tex": "smooth", "shine": [0.0, 0.5, 0.0]}, [at(w * 0.24, h, l * 0.36, l * 0.09, h * 0.07, Q_FIN), at(w * 0.95, h, l * 0.32, l * 0.03, h * 0.04, Q_FIN)], {"twin": 1, "caps": "end"})
	for i in 3:
		var b := Q_A + i * 2
		var y: float = h + [0.32, 0.0, -0.32][i] * h
		var n: float = l * [0.3, 0.42, 0.3][i]
		s.loft({"c": c1, "tex": "smooth", "tip": c2, "tip0": 0.75, "shine": [0.0, 0.5, 0.0]}, [at(w * 0.26, y, -l * 0.13, w * 0.12, w * 0.12, b), at(w * 0.4, y + (y - h) * 0.5, -l * 0.13 - n * 0.5, w * 0.09, w * 0.09, b), at(w * 0.3, y, -l * 0.13 - n, w * (0.07 if i != 1 else 0.12), w * 0.04, b)], {"twin": 1, "caps": "end"})

enum {E_MID, E_NECK, E_HEAD, E_EYES, E_B1, E_B2, E_B3}
func _eel(z: Vector3) -> void:
	plan = "eel"
	s.first_twin = 99
	var w := z.x * 0.5; var h := z.y * 0.5; var l := z.z
	var g: float = float(k.get("glow", 0.0))
	bones([[Vector3(0, h, l * 0.05), -1], [Vector3(0, h, l * 0.2), E_MID], [Vector3(0, h, l * 0.36), E_NECK], [Vector3(0, h * 1.3, l * 0.42), E_HEAD], [Vector3(0, h, -l * 0.08), E_MID], [Vector3(0, h, -l * 0.22), E_B1], [Vector3(0, h, -l * 0.36), E_B2]])
	info = {"leg": 0.5}
	var bands := []
	for i in 9: bands.append([0.06 + i * 0.1, 0.09 + i * 0.1, c2])
	s.loft({"c": c1, "tex": "scale", "k": 1.4, "bands": bands, "shine": [0.0, 0.6, 0.0]}, [at(0, h, -l * 0.5, w * 0.1, h * 0.12, E_B3), at(0, h, -l * 0.36, w * 0.5, h * 0.6, E_B2, E_B3, 0.5), at(0, h, -l * 0.22, w * 0.72, h * 0.8, E_B1, E_B2, 0.5), at(0, h, -l * 0.08, w * 0.86, h * 0.9, E_MID, E_B1, 0.5), at(0, h, l * 0.06, w * 0.92, h * 0.95, E_MID), at(0, h, l * 0.2, w * 0.92, h * 0.92, E_MID, E_NECK, 0.5), at(0, h, l * 0.34, w * 0.9, h * 0.86, E_NECK, E_HEAD, 0.5)], {"bev": 0.3, "caps": "start"})
	s.loft({"c": c1.lightened(0.08), "tex": "smooth", "shine": [0.0, 0.6, 0.0]}, [at(0, h, l * 0.33, w * 0.9, h * 0.86, E_HEAD), at(0, h, l * 0.42, w * 1.05, h, E_HEAD), at(0, h * 0.95, l * 0.5, w * 0.55, h * 0.5, E_HEAD)], {"bev": 0.3})
	var fin := {"c": c2, "tex": "feather", "k": 1.4, "shine": [0.0, 0.5, maxf(g, 0.6)]}
	s.loft(fin, [at(0, h * 1.9, l * 0.3, 0.014, h * 0.2, E_NECK), at(0, h * 2.3, l * 0.1, 0.014, h * 0.6, E_MID), at(0, h * 2.2, -l * 0.1, 0.014, h * 0.6, E_B1), at(0, h * 1.9, -l * 0.3, 0.014, h * 0.6, E_B2), at(0, h * 1.2, -l * 0.52, 0.012, h * 0.7, E_B3)])
	eyes(Transform3D.IDENTITY, Vector3(w * 1.02 + 0.008, h * 1.25, l * 0.43), Vector3(1, 0, 0.3), 0.075, E_EYES, {"eye": Color("#ffd27a")})
