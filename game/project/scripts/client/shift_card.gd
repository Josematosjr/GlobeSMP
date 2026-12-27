class_name ShiftCard
extends PanelContainer
## Top left while the player works for Meridian: which job, what to do now, how long there is, what this shift has brought
## so far, what comes on top for bringing the ship back, and the key to the rest. Everything it says comes from
## part_jobs.gd and from its line in the list of part_news.gd.

const W := 290.0

var c ## the client
var icon: TextureRect
var title: Label
var task: Label
var track: Control ## a bar: how much of the work is done
var time: Label
var earned: Label
var rides: Label
var back: Label
var back_row: Control
var foot: KeyText
var look: StyleBoxFlat
var share := 0.0
var tone := Kit.WARM
var said := "" ## the task a moment ago
var new_t := 9.0 ## seconds since it changed

func setup(client) -> void:
	c = client
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.x = W
	look = Kit.box(Color(Kit.BG, 0.82), 5, 12, Kit.WARM)
	look.border_width_left = 4
	add_theme_stylebox_override("panel", look)
	icon = Kit.icon(null, 20)
	title = Kit.head("", 13, Kit.WARM)
	title.clip_text = true
	var duty := PanelContainer.new()
	duty.mouse_filter = MOUSE_FILTER_IGNORE
	var pill := Kit.box(Color(Kit.GOOD, 0.18), 4, 2, Color(Kit.GOOD, 0.7))
	pill.content_margin_left = 7
	pill.content_margin_right = 7
	duty.add_theme_stylebox_override("panel", pill)
	duty.add_child(Kit.label("On duty", 11, Kit.GOOD))
	task = Kit.sized(Kit.label("", 15, Kit.TEXT, true), W - 28)
	track = Kit.sized(Control.new(), W - 28, 5)
	track.draw.connect(func():
		track.draw_rect(Rect2(0, 0, track.size.x, 4), Color(Kit.LINE, 0.5))
		track.draw_rect(Rect2(0, 0, track.size.x * share, 4), tone))
	time = Kit.label("", 14)
	earned = Kit.label("", 15, Kit.WARM)
	rides = Kit.label("", 13, Kit.DIM)
	back = Kit.label("", 14, Kit.GOOD)
	back_row = _line("home", "Bring the ship back", back)
	foot = KeyText.make("[key:Y] Work and end shift", 13, Kit.DIM)
	var rule := ColorRect.new()
	rule.color = Color(Kit.LINE, 0.5)
	rule.custom_minimum_size.y = 1
	add_child(Kit.col([Kit.row([icon, Kit.grow(title), duty], 8), task, track, _line("time", "Time left", time), rule, _line("trade", "This shift", Kit.row([rides, earned], 10)), back_row, foot], 7))

func _line(glyph: String, name_: String, value: Control) -> Control: return Kit.row([Kit.icon(Glyph.tex(glyph), 16), Kit.grow(Kit.label(name_, 13, Kit.DIM)), value], 8)

static func bonus(sh: Dictionary) -> int: return mini(int(Jobs.book.back_most), int(ceil(float(sh.pay) * float(Jobs.book.back))))

func step(dt: float) -> void:
	var jobs: ClientPart = c.part("jobs")
	var sh: Dictionary = jobs.shift
	var j: Dictionary = {} if sh.is_empty() else jobs.job()
	if j.is_empty():
		visible = false
		said = ""
		return
	visible = true
	var d: Dictionary = c.part("news").tracks.get("jobs", {})
	tone = Color(j.color)
	icon.texture = Glyph.tex(j.icon)
	_say(title, str(d.get("title", j.name)).to_upper())
	title.add_theme_color_override("font_color", tone)
	var t: String = d.get("text", "")
	if t != said:
		new_t = 0.0 if said != "" else 9.0
		said = t
		_say(task, t)
	new_t += dt
	look.border_color = tone.lerp(Color.WHITE, 0.7 * maxf(0.0, 1.0 - new_t / 1.5)) # a new task catches the eye
	look.bg_color = Color(Kit.BG.lerp(tone, 0.25 * maxf(0.0, 1.0 - new_t / 1.5)), 0.82)
	track.visible = d.has("count")
	if track.visible:
		var k := clampf(float(d.get("have", 0)) / maxf(1.0, float(d.count)), 0.0, 1.0)
		if k != share: track.queue_redraw()
		share = k
	time.get_parent().visible = d.has("end")
	if d.has("end"):
		var left := maxi(0, ceili(d.end - c.now))
		_say(time, "%d:%02d" % [left / 60, left % 60])
		time.modulate = Kit.WARM if left < 30 else Color.WHITE
	_say(earned, Kit.money(int(sh.pay)))
	_say(rides, "%d %s" % [int(sh.rides), Jobs.word(j, "one" if int(sh.rides) == 1 else "many")])
	var more := bonus(sh)
	back_row.visible = true
	_say(back, "+" + Kit.money(more) if more > 0 else "+%d%%" % roundi(float(Jobs.book.back) * 100))
	reset_size()

func _say(l: Label, t: String) -> void: if l.text != t: l.text = t
