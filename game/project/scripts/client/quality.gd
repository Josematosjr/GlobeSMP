class_name Quality
extends RefCounted
## The graphics levels and what each one changes. Nodes in the group "quality" get apply_quality() when anything changes.

const NAMES := ["low", "medium", "high", "ultra"]
## The player's own settings each level fills in. Every one of them can still be changed alone, which makes the level "custom".
const PRESETS := {
	"low": {"view": 5, "scale": 0.7, "shadows": false, "simple": true, "clouds": false, "bloom": false, "lowtex": false},
	"medium": {"view": 8, "scale": 0.85, "shadows": true, "simple": false, "clouds": true, "bloom": false, "lowtex": false},
	"high": {"view": 12, "scale": 1.0, "shadows": true, "simple": false, "clouds": true, "bloom": true, "lowtex": false},
	"ultra": {"view": 18, "scale": 1.0, "shadows": true, "simple": false, "clouds": true, "bloom": true, "lowtex": false},
}
## Not on the settings screen: how soon distant land gets finer, how near dark caves are drawn from outside,
## within how many columns land has soft shading and small plants, shadow picture size, how far shadows reach, how far simplified land reaches.
const DETAIL := [
	{"lod": 0.45, "deep": 3, "fine": 2, "shadow_size": 1024, "shadow_far": 48.0, "far": 4500.0},
	{"lod": 0.75, "deep": 3, "fine": 4, "shadow_size": 1024, "shadow_far": 64.0, "far": 6000.0},
	{"lod": 1.0, "deep": 4, "fine": 5, "shadow_size": 2048, "shadow_far": 110.0, "far": 7000.0},
	{"lod": 1.3, "deep": 5, "fine": 9, "shadow_size": 4096, "shadow_far": 160.0, "far": 9000.0},
]
static var level := 2 ## 0 low, 1 medium, 2 high, 3 ultra

static func detail() -> Dictionary: return DETAIL[level]

## Which level suits this computer. Only used on the first start.
static func guess() -> String:
	var gb: float = OS.get_memory_info().physical / 1073741824.0
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": return "low" # no modern graphics driver
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return "high" if gb > 6.0 else "medium"
	return "medium" if gb > 6.0 and OS.get_processor_count() >= 4 else "low"

static func is_level(q: String) -> bool: return PRESETS.has(q)

## Fills in the settings of a level.
static func use(opt: Dictionary, q: String) -> void:
	opt.quality = q
	opt.level = NAMES.find(q)
	opt.merge(PRESETS[q], true)

## First start, or settings from before there were levels.
static func start(opt: Dictionary) -> void:
	if opt.quality != "": return
	var own: bool = opt.view != 12 or opt.scale != 1.0 or not opt.shadows
	if own: opt.quality = "custom"
	else: use(opt, guess())

## A setting was changed on the settings screen.
static func changed(opt: Dictionary, key: String) -> void:
	if key == "quality": use(opt, opt.quality)
	elif PRESETS.low.has(key): opt.quality = "custom"

static func apply(opt: Dictionary, view: View) -> void:
	level = clampi(int(opt.level), 0, 3)
	view.apply(opt, detail())
	view.get_viewport().scaling_3d_scale = opt.scale
	view.get_tree().call_group("quality", "apply_quality")
