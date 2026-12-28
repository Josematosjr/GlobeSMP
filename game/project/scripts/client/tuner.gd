class_name Tuner
extends Node
## Keeps the graphics settings within what this computer can do.
## The start guard: a start or a change that never came to a smooth picture is not tried a second time.
## Automatic: while playing, the level goes down when the game is slow and up when there is room to spare.

const KEYS := ["quality", "level", "ease", "auto", "heavy", "view", "scale", "shadows", "simple", "clouds", "bloom", "lowtex", "full"]
const FILE := "start.cfg" ## in the folder of Split.store
const DRIVER := "user://driver.cfg" ## read by the engine before it starts drawing, see project.godot
const PIECE := 4.0 ## seconds that are judged together

var c ## the client
var m := {} ## this computer
var guard := false
var good := {} ## the settings that worked last
var tries := 0 ## starts in a row that did not end well, this one included
var trying := false ## a change nobody has seen working yet
var before := {} ## what to go back to when the change makes the game stand still
var well := 0.0
var frames := 0
var sum := 0.0
var gpu := 0.0
var slow := 0
var quick := 0
var rest := 12.0 ## seconds not judged, after arriving or after a change
var raised := false
var told := false
var was := ""
var stuck := "" ## the kind of graphics that never finished a picture of the film, see film_shot()
var _new_shot := 0 ## pictures until a new shot of the film counts as drawn

static func pick(opt: Dictionary) -> Dictionary:
	var o := {}
	for k in KEYS: o[k] = opt[k]
	return o

func setup(client) -> Tuner:
	c = client
	m = Quality.machine()
	var a := OS.get_cmdline_user_args()
	guard = DisplayServer.get_name() != "headless" and (not "--windowed" in a or "--guard" in a)
	return self

# ------------------------------------------------------------------ the start guard
## Before anything heavy is drawn. Returns what the player should know, or "".
func begin(opt: Dictionary) -> String:
	if not guard: return ""
	var f := ConfigFile.new()
	f.load(Split.store(FILE))
	tries = f.get_value("start", "tries", 0)
	good = f.get_value("start", "good", {})
	var note := recover(opt, tries, good, f.get_value("start", "trying", false))
	stuck = f.get_value("start", "stuck", "")
	if (tries >= 3 or stuck == m.kind) and m.kind != "old": older_driver(true)
	tries += 1
	well = 0.0
	_write()
	return note

## Changes the settings after starts that ended badly.
static func recover(opt: Dictionary, tries_: int, good_: Dictionary, trying_: bool) -> String:
	if tries_ == 0: return ""
	if tries_ == 1 and not good_.is_empty():
		if not trying_: return "" # maybe the computer was switched off: once is no reason to change anything
		opt.merge(good_, true)
		return "Globe closed after you changed the graphics, so your earlier settings are back."
	Quality.use(opt, "low")
	opt.heavy = 1
	if tries_ == 1: return "Globe closed while starting, so it now uses Low graphics. You can change that in Settings."
	opt.ease = 0.75
	if tries_ >= 3: opt.full = false
	return "Globe had trouble starting, so it now uses the lightest graphics. You can change that in Settings."

static func older_driver(on: bool) -> void:
	if on:
		var f := ConfigFile.new()
		f.set_value("rendering", "renderer/rendering_method", "gl_compatibility")
		f.save(DRIVER)
	elif FileAccess.file_exists(DRIVER): DirAccess.remove_absolute(ProjectSettings.globalize_path(DRIVER))

func _write() -> void:
	if not guard: return
	var f := ConfigFile.new()
	f.set_value("start", "tries", tries)
	f.set_value("start", "good", good)
	f.set_value("start", "trying", trying)
	f.set_value("start", "stuck", m.kind if _new_shot > 0 else stuck)
	f.save(Split.store(FILE))

## A new shot of the film is about to be drawn for the first time. Some graphics drivers never come back from that (a Snapdragon
## laptop stood still at the space station), so it is written down first and taken back once pictures have come through.
func film_shot() -> void:
	if not guard: return
	_new_shot = 10
	_write()

func film_drawn() -> void:
	if _new_shot == 0: return
	_new_shot -= 1
	if _new_shot == 0: _write()

## The film stood still the last time with these graphics: go on without it.
func no_film() -> bool: return guard and stuck != "" and stuck == m.kind

## The picture has been fine for a while, or the player leaves on purpose.
func fine(opt: Dictionary, keep := true) -> void:
	if _new_shot > 0: # closed on purpose, so it was not stuck
		_new_shot = 0
		_write()
	if tries == 0 and not trying: return
	tries = 0
	trying = false
	if keep: good = pick(opt)
	_write()

## The player changes something on the settings page. old: the settings before it.
func change(old: Dictionary) -> void:
	if not trying: before = old
	if good.is_empty(): good = old # good enough to reach the settings page
	trying = true
	tries = maxi(tries, 1)
	well = 0.0
	_again(3.0)
	_write()

func _again(pause: float) -> void:
	rest = pause
	frames = 0
	sum = 0.0
	gpu = 0.0
	slow = 0
	quick = 0

# ------------------------------------------------------------------ while the game runs
func step(dt: float) -> void:
	if not guard: return
	if c.state != was:
		if c.state in ["connect", "play"] and was in ["menu", "connect", "choose", "intro"]: # the world is heavier than the menu
			if tries == 0:
				tries = 1
				_write()
			well = 0.0
			_again(12.0)
		was = c.state
	if not DisplayServer.window_is_focused() and not Split.number: return # nothing is judged while the player does something else
	well += minf(dt, 0.25)
	if well > 20.0 and (c.state == "menu" or c.state == "play"): fine(c.opt)
	if rest > 0.0:
		rest -= minf(dt, 0.25)
		return
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	frames += 1
	sum += dt
	gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	if sum < PIECE: return
	var fps := frames / sum
	var ms := gpu / frames
	frames = 0
	sum = 0.0
	gpu = 0.0
	if trying and fps < 8.0 and not before.is_empty():
		c.opt.merge(before, true)
		trying = false
		_done("That was too heavy for this computer, so your earlier graphics settings are back.")
	elif c.state == "play" and c.ui.name_ == "" and not c.cine.holds_player(): judge(fps, ms, DisplayServer.screen_get_refresh_rate())

## A few seconds of play: pictures per second, milliseconds the graphics chip worked on each, and what the screen can show.
func judge(fps: float, ms: float, screen_hz: float) -> void:
	var opt: Dictionary = c.opt
	var hz := screen_hz if screen_hz > 20.0 else 60.0
	if not opt.auto:
		slow = slow + 1 if fps < 20.0 else 0
		if slow >= 4 and not told:
			told = true
			c.ui.say("", "These graphics settings are heavy for this computer. Press [key:Esc], then Settings, then Automatic to let Globe choose.")
		return
	var goal := minf(28.0 if opt.level == 0 else 42.0, hz * 0.75)
	slow = slow + 1 if fps < goal else 0
	quick = quick + 1 if fps > hz * 0.92 and ms > 0.0 and ms < 350.0 / hz else 0
	if slow >= 3 or fps < 12.0:
		var note := lower(opt, fps < goal * 0.6, ms > 600.0 / fps)
		if note != "": _done(note)
		else: _again(60.0) # nothing left to turn down
	elif quick >= 20 and not raised:
		raised = true
		var note := higher(opt, Quality.most(m))
		if note != "": _done(note)

func _done(note: String) -> void:
	c.apply_options()
	_again(10.0)
	if note != "-": c.tell(note)

## One step lighter: first a softer picture when the graphics chip is what is slow, then a lower level. Returns what to tell the player.
static func lower(opt: Dictionary, much: bool, chip: bool) -> String:
	if opt.ease > 0.75 and chip and not (much and opt.level > 0):
		opt.ease = maxf(0.75, opt.ease - 0.15)
		return "-" # hardly visible, so not worth a message
	if opt.level > 0:
		opt.heavy = opt.level
		var q: String = Quality.NAMES[opt.level - 1]
		Quality.use(opt, q)
		return "The game was running slowly, so graphics are now on %s. You can change that in Settings." % q.capitalize()
	if opt.ease > 0.75:
		opt.ease = 0.75
		return "-"
	if opt.view > 4:
		opt.view = 4
		return "The game was running slowly, so you now see a little less far."
	return ""

## One step finer, but never to a level that was too heavy before.
static func higher(opt: Dictionary, most: int) -> String:
	if opt.ease < 1.0:
		opt.ease = minf(1.0, opt.ease + 0.15)
		return "-"
	if opt.level + 1 > most or opt.level + 1 >= opt.heavy: return ""
	var q: String = Quality.NAMES[opt.level + 1]
	Quality.use(opt, q)
	return "This computer has room to spare, so graphics are now on %s. You can change that in Settings." % q.capitalize()
