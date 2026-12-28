class_name TunerTest
## `-- --selftest start`: which level computers get, what happens after bad starts, and how Automatic corrects itself.

class Said:
	var name_ := ""
	var said: Array = []
	func say(_who: String, t: String, _c := "") -> void: said.append(t)
class Host:
	var opt := {}
	var ui := Said.new()
	var told: Array = []
	func apply_options() -> void: pass
	func tell(t: String) -> void: told.append(t)

static func pc(gpu: String, kind: String, gb: float, threads := 8, size := Vector2i(1920, 1080)) -> Dictionary:
	return {"gpu": gpu, "kind": kind, "gb": gb, "threads": threads, "size": size}
static func fresh(m: Dictionary) -> Dictionary:
	var o := {"view": 12, "scale": 1.0, "shadows": true, "quality": "", "level": 2, "auto": true, "ease": 1.0, "heavy": 9, "machine": "", "full": true, "simple": false, "clouds": true, "bloom": true, "lowtex": false}
	Quality.start(o, m)
	return o

static func run(ok: Callable) -> void:
	for q in [
		["Intel(R) HD Graphics 4000", "old", 3.8, 4, "low"], ["Intel(R) UHD Graphics 620 (KBL GT2)", "built-in", 3.8, 8, "low"],
		["Intel(R) UHD Graphics 620", "built-in", 7.8, 8, "low"], ["Intel(R) UHD Graphics 730", "built-in", 7.9, 8, "low"],
		["Intel(R) Iris(R) Xe Graphics", "built-in", 7.7, 8, "medium"], ["Intel(R) Iris(R) Xe Graphics", "built-in", 3.7, 8, "low"],
		["Intel(R) Arc(TM) Graphics", "built-in", 15.5, 14, "medium"], ["AMD Radeon(TM) Graphics", "built-in", 7.4, 12, "medium"],
		["AMD Radeon 780M Graphics (RADV PHOENIX)", "built-in", 15.3, 16, "medium"], ["AMD Radeon Vega 8 Graphics", "built-in", 5.9, 8, "medium"],
		["NVIDIA GeForce GTX 1650", "card", 7.9, 8, "high"], ["NVIDIA GeForce RTX 3060", "card", 15.9, 12, "high"], ["NVIDIA GeForce RTX 4090", "card", 31.9, 24, "high"],
		["NVIDIA GeForce GTX 1060 6GB", "card", 5.9, 8, "medium"], ["NVIDIA GeForce GT 710", "card", 7.9, 8, "medium"], ["NVIDIA GeForce MX150", "card", 7.9, 8, "medium"],
		["NVIDIA GeForce GTX 750 Ti", "card", 15.9, 8, "medium"], ["NVIDIA GeForce 940M", "card", 7.9, 4, "medium"], ["NVIDIA GeForce GTX 960", "card", 15.9, 8, "high"],
		["AMD Radeon RX 580 Series", "card", 15.9, 12, "high"], ["AMD Radeon HD 7700 Series", "card", 7.9, 4, "medium"], ["AMD Radeon RX 6600", "card", 15.9, 12, "high"], ["Radeon RX 550", "card", 7.9, 4, "medium"],
		["NVIDIA GeForce RTX 3060", "card", 15.9, 2, "low"], ["llvmpipe (LLVM 20.1.2, 256 bits)", "none", 15.9, 8, "low"], ["Something new", "built-in", 15.9, 8, "low"]]:
		var got := Quality.guess(pc(q[0], q[1], q[2], q[3]))
		ok.call("%s, %d GB, %d threads starts on %s" % [q[0], roundi(q[2]), q[3], q[4]], got == q[4], "" if got == q[4] else got)
	for q in [["NVIDIA GeForce RTX 3060", "card", 15.9, 12, "medium"], ["NVIDIA GeForce GTX 1650", "card", 7.9, 8, "low"], ["Intel(R) UHD Graphics 620", "built-in", 7.8, 8, "low"]]:
		var two := pc(q[0], q[1], q[2] / 2, q[3] / 2, Vector2i(960, 1080)) # what machine() says with --share 2
		two.share = 2
		ok.call("two games on %s start on %s" % [q[0], q[4]], Quality.guess(two) == q[4], Quality.guess(two))
	for q in NAMES_AND_SCREENS:
		var s := Quality.sharpness(q[0], q[1])
		var px: float = q[1].x * q[1].y * s * s
		ok.call("%s on %d x %d draws no more than it is made for" % [q[0], q[1].x, q[1].y], px <= Quality.PIXELS[Quality.NAMES.find(q[0])] * 1.02 or s <= Quality.LEAST, "%d%%, %.1f million" % [roundi(s * 100), px / 1e6])

	var uhd := pc("Intel(R) Iris(R) Xe Graphics", "built-in", 7.7)
	var o := fresh(uhd)
	ok.call("the first start is automatic", o.auto and o.quality == "medium")
	Quality.start(o, uhd)
	ok.call("the next start keeps it", o.auto and o.quality == "medium")
	Quality.start(o, pc("NVIDIA GeForce RTX 3060", "card", 15.9))
	ok.call("a new graphics card is noticed", o.auto and o.quality == "high")
	Quality.use(o, "low")
	o.auto = false
	Quality.start(o, uhd)
	ok.call("a level the player chose stays, on any computer", o.quality == "low" and not o.auto)
	var older := {"view": 8, "scale": 1.0, "shadows": true, "quality": "", "level": 2, "auto": true, "ease": 1.0, "heavy": 9, "machine": "", "full": true}
	Quality.start(older, uhd)
	ok.call("settings changed before there were levels stay", older.quality == "custom" and older.view == 8 and not older.auto)

	# bad starts
	o = fresh(uhd)
	var good := Tuner.pick(o)
	Quality.use(o, "ultra")
	o.auto = false
	var t := o.duplicate()
	Tuner.recover(t, 1, good, true)
	ok.call("a crash after a change brings the earlier settings back", t.quality == "medium" and t.view == 8 and t.auto)
	t = o.duplicate()
	ok.call("one bad end without a change alters nothing", Tuner.recover(t, 1, good, false) == "" and t.quality == "ultra")
	t = o.duplicate()
	Tuner.recover(t, 2, good, false)
	ok.call("two bad starts lead to Low", t.quality == "low" and t.full)
	Tuner.recover(t, 3, good, false)
	ok.call("three lead to Low in a window", t.quality == "low" and not t.full)
	t = fresh(uhd)
	Tuner.recover(t, 1, {}, false)
	ok.call("a crash on the very first start leads to Low", t.quality == "low")

	# the film stands still on some graphics drivers
	var keep := FileAccess.get_file_as_string(Split.store(Tuner.FILE)) if FileAccess.file_exists(Split.store(Tuner.FILE)) else ""
	var had := FileAccess.file_exists(Tuner.DRIVER)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Split.store(Tuner.FILE)))
	var start := func(kind: String) -> Tuner:
		var n := Tuner.new()
		n.guard = true
		n.m = pc("Snapdragon", kind, 15.5)
		n.begin(fresh(n.m))
		return n
	var a: Tuner = start.call("built-in")
	a.film_shot()
	for i in 10: a.film_drawn()
	var b: Tuner = start.call("built-in")
	ok.call("a film that was drawn plays again", not b.no_film())
	b.film_shot()
	b.fine(fresh(b.m))
	var d: Tuner = start.call("built-in")
	ok.call("closing the game in the film is not a freeze", not d.no_film())
	d.film_shot()
	d.film_drawn() # and then nothing comes any more
	var e: Tuner = start.call("built-in")
	ok.call("a film that stood still is left out the next time", e.no_film())
	ok.call("and the start after that uses the older graphics", FileAccess.file_exists(Tuner.DRIVER))
	var g2: Tuner = start.call("built-in")
	ok.call("it stays left out", g2.no_film())
	var h: Tuner = start.call("old")
	ok.call("with the older graphics it plays again", not h.no_film())
	for n in [a, b, d, e, g2, h]: n.free()
	if not had: Tuner.older_driver(false)
	if keep:
		var back := FileAccess.open(Split.store(Tuner.FILE), FileAccess.WRITE)
		back.store_string(keep)
		back.close()
	else: DirAccess.remove_absolute(ProjectSettings.globalize_path(Split.store(Tuner.FILE)))

	# Automatic while playing
	ok.call("a slow computer ends up where it runs well", _play(pc("NVIDIA GeForce RTX 3060", "card", 15.9), {"high": 14.0, "medium": 24.0, "low": 70.0}) == ["low"])
	ok.call("a quick one gets one level more", _play(uhd.merged({"gb": 15.9}, true), {"medium": 200.0, "high": 90.0}) == ["high"])
	ok.call("never above what the memory allows", _play(uhd.merged({"gb": 3.8}, true), {"low": 300.0, "medium": 100.0}) == ["low"])
	ok.call("a level that was too heavy is not tried again", _play(uhd.merged({"gb": 15.9}, true), {"medium": 300.0, "high": 20.0}) == ["medium"])
	ok.call("a computer that is too slow for everything stops at the lightest", _play(uhd, {"medium": 9.0, "low": 11.0}) == ["low"])
	var g := Host.new()
	var tu := Tuner.new()
	tu.c = g
	tu.m = uhd
	g.opt = fresh(uhd)
	Quality.use(g.opt, "ultra")
	g.opt.auto = false
	for i in 50: tu.judge(9.0, 100.0, 60.0)
	ok.call("a level the player chose is never changed, only one hint", g.opt.quality == "ultra" and g.ui.said.size() == 1)
	tu.free()

const NAMES_AND_SCREENS := [["low", Vector2i(1366, 768)], ["low", Vector2i(1920, 1080)], ["low", Vector2i(3840, 2160)], ["medium", Vector2i(1920, 1080)], ["medium", Vector2i(2560, 1440)], ["medium", Vector2i(3840, 2160)], ["high", Vector2i(1920, 1080)], ["high", Vector2i(3840, 2160)], ["high", Vector2i(5120, 1440)], ["low", Vector2i(7680, 4320)]]

## Plays half an hour on a computer that manages these pictures per second on each level. Returns where it ends.
static func _play(m: Dictionary, speed: Dictionary) -> Array:
	var g := Host.new()
	var tu := Tuner.new()
	tu.c = g
	tu.m = m
	g.opt = fresh(m)
	for i in 450:
		var fps: float = speed[g.opt.quality] / lerpf(1.0, g.opt.ease * g.opt.ease, 0.6)
		tu.judge(minf(60.0, fps), 1000.0 / fps, 60.0)
	tu.free()
	return [g.opt.quality]
