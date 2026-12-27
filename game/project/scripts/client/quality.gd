class_name Quality
extends RefCounted
## The graphics levels, what each one changes, and which one suits a computer.
## Nodes in the group "quality" get apply_quality() when anything changes.

const NAMES := ["low", "medium", "high", "ultra"]
## The player's own settings each level fills in. Every one of them can still be changed alone, which makes the level "custom".
## The sharpness is the most a level uses; sharpness() lowers it on large screens.
const PRESETS := {
	"low": {"view": 5, "scale": 0.85, "shadows": false, "simple": true, "clouds": true, "bloom": false, "lowtex": false},
	"medium": {"view": 8, "scale": 0.9, "shadows": true, "simple": false, "clouds": true, "bloom": false, "lowtex": false},
	"high": {"view": 12, "scale": 1.0, "shadows": true, "simple": false, "clouds": true, "bloom": true, "lowtex": false},
	"ultra": {"view": 18, "scale": 1.0, "shadows": true, "simple": false, "clouds": true, "bloom": true, "lowtex": false},
}
const WORDS := {
	"low": "For older laptops. A shorter view, simple light, simpler clouds and no shadows.",
	"medium": "For most laptops. Shadows, clouds and a longer view.",
	"high": "For computers with a graphics card. A far view, a sharp picture and glowing lights.",
	"ultra": "For strong graphics cards. The farthest view and the finest shadows.",
}
## Pixels of the 3D picture each level is made for. Texts and menus always keep the full sharpness of the screen.
const PIXELS := [1.1e6, 1.7e6, 4.0e6, 1e9]
const LEAST := 0.35 ## sharpness never goes below this
## Not on the settings screen: how soon distant land gets finer, how near dark caves are drawn from outside,
## within how many columns land has soft shading and small plants, shadow picture size, how far shadows reach, how far simplified land reaches,
## and how many triangles of real blocks are drawn before that land takes over: woods and cities need far more than open land.
const DETAIL := [
	{"lod": 0.45, "deep": 2, "fine": 2, "shadow_size": 1024, "shadow_far": 48.0, "far": 4500.0, "most": 330000},
	{"lod": 0.75, "deep": 3, "fine": 4, "shadow_size": 1024, "shadow_far": 64.0, "far": 6000.0, "most": 720000},
	{"lod": 1.0, "deep": 4, "fine": 5, "shadow_size": 2048, "shadow_far": 110.0, "far": 7000.0, "most": 900000},
	{"lod": 1.3, "deep": 5, "fine": 9, "shadow_size": 4096, "shadow_far": 160.0, "far": 9000.0, "most": 2600000},
]
static var level := 2 ## 0 low, 1 medium, 2 high, 3 ultra

static func detail() -> Dictionary: return DETAIL[level]

## `--share 2`: that many games run on this computer at once (split screen). Each one takes its part of the processor and
## memory, counts only its own window, and starts one level lower. The launcher gives it to all of them, before anything else runs.
static func share() -> int: return clampi(int(preload("res://scripts/main.gd").arg("--share", "1")), 1, 4)

# ------------------------------------------------------------------ this computer
## kind: "old" without a modern graphics driver, "none" without a graphics chip, "built-in" or "card".
static func machine() -> Dictionary:
	var kind := "built-in"
	var gpu := RenderingServer.get_video_adapter_name()
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: kind = "card"
		RenderingDevice.DEVICE_TYPE_CPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: kind = "none"
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": kind = "old"
	if has(gpu, "llvmpipe|swiftshader|basic render|svga3d|virgl|softpipe"): kind = "none"
	return {"gpu": gpu, "kind": kind, "gb": OS.get_memory_info().physical / 1073741824.0 / share(), "threads": OS.get_processor_count() / share(), "size": screen(), "share": share()}

static func screen() -> Vector2i:
	var s := DisplayServer.window_get_size()
	if DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN and share() == 1: s = DisplayServer.screen_get_size()
	return s if s.x > 0 and s.y > 0 else Vector2i(1920, 1080)

static func has(name: String, pattern: String) -> bool: return RegEx.create_from_string("(?i)" + pattern).search(name) != null

const QUICK_BUILT_IN := "iris.*(xe|plus)|\\barc\\b|intel\\(r\\) graphics|radeon.*(vega|[678][0-9]0m)|radeon\\(tm\\) graphics|radeon graphics|custom gpu|van ?gogh|apple"
const SLOW_CARD := "geforce (gt|mx ?[0-9]+|[1-9][0-9]{2}m?|[89][0-9]{3})\\b|gtx? ?[4-7][0-9]{2}m?\\b|gtx? ?9[0-5]0m|radeon(\\(tm\\))? (hd|r[579]|5[0-9]{2}x?)\\b|rx ?(4[56]0|5[0-5]0)|quadro (k|m|p?[0-9]{3}m?\\b)|firepro"

## Which level suits a computer. It is only a first guess: Tuner corrects it once the game runs.
static func guess(m: Dictionary) -> String:
	var i := 0
	match m.kind:
		"built-in": i = 1 if has(m.gpu, QUICK_BUILT_IN) else 0
		"card": i = 1 if has(m.gpu, SLOW_CARD) else 2
	if m.get("share", 1) > 1: i = maxi(0, i - 1)
	return NAMES[mini(i, most(m))]

## The highest level memory and processor allow Automatic to pick. Ultra is only for people who ask for it.
static func most(m: Dictionary) -> int:
	if m.kind in ["old", "none"] or m.gb < 5.5 or m.threads < 4: return 0
	return 1 if m.gb < 7.0 else 2

## The computer in words, for the settings page.
static func about(m: Dictionary) -> String:
	var gpu := RegEx.create_from_string("\\((R|TM|C)\\)|\\(.*$").sub(m.gpu, "", true).strip_edges()
	var what := {"old": "%s with an older driver" % gpu, "none": "no graphics chip"}.get(m.kind, gpu) as String
	if m.get("share", 1) > 1: what += ", shared by %d games" % m.share
	return "%s, %d GB of memory, %d x %d screen" % [what, roundi(m.gb), m.size.x, m.size.y]

# ------------------------------------------------------------------ levels
static func is_level(q: String) -> bool: return PRESETS.has(q)

## How sharp a level draws on a screen. ease: 1, or less when Automatic found the computer too slow.
static func sharpness(q: String, size: Vector2i, ease := 1.0) -> float:
	var fit := sqrt(PIXELS[NAMES.find(q)] / maxf(1.0, float(size.x) * size.y))
	return clampf(snappedf(minf(PRESETS[q].scale, fit) * ease - 0.02, 0.05), LEAST, 1.0)

## Fills in the settings of a level.
static func use(opt: Dictionary, q: String) -> void:
	opt.quality = q
	opt.level = NAMES.find(q)
	opt.ease = 1.0
	opt.merge(PRESETS[q], true)

static func automatic(opt: Dictionary, m: Dictionary) -> void:
	opt.auto = true
	opt.heavy = 9
	opt.machine = "%s, %d GB" % [m.gpu, roundi(m.gb)]
	use(opt, guess(m))

## The game starts: the first time ever, on another computer, or with settings from an older version.
static func start(opt: Dictionary, m: Dictionary) -> void:
	if opt.quality == "":
		var own: bool = opt.view != 12 or opt.scale != 1.0 or not opt.shadows # changed before there were levels
		if own:
			opt.quality = "custom"
			opt.auto = false
		else: automatic(opt, m)
	elif opt.machine == "": # version 0.2.0 did not write down who chose the level
		opt.auto = opt.quality == guess(m)
		opt.machine = "%s, %d GB" % [m.gpu, roundi(m.gb)]
	elif opt.auto and opt.machine != "%s, %d GB" % [m.gpu, roundi(m.gb)]: automatic(opt, m)

## A setting was changed on the settings screen.
static func changed(opt: Dictionary, key: String) -> void:
	if key == "auto": automatic(opt, machine())
	elif key == "quality":
		use(opt, opt.quality)
		opt.auto = false
	elif PRESETS.low.has(key):
		opt.quality = "custom"
		opt.auto = false

static func apply(opt: Dictionary, view: View) -> void:
	level = clampi(int(opt.level), 0, 3)
	view.apply(opt, detail())
	fit(opt, view.get_viewport())
	view.get_tree().call_group("quality", "apply_quality")

## Also when the window changes its size.
static func fit(opt: Dictionary, vp: Viewport) -> void:
	if is_level(opt.quality): opt.scale = sharpness(opt.quality, screen(), opt.ease)
	vp.scaling_3d_scale = opt.scale
	vp.mesh_lod_threshold = 1.0 / clampf(opt.scale, 0.4, 1.0) # a less sharp picture changes to the plain far shapes sooner: one dot of what is really drawn
