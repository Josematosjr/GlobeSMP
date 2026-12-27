class_name JobsScreen
extends RefCounted
## Two screens of the professions. The counter of an office: what the job is, the vehicle in its hall, sign on or hand it
## back. And the screen from the tabs with its two pages: where a taxi should bring the player (ride_screen.gd), and work:
## the ranks, the shift that runs and offices nearby. Every button has a key.

const W := 960.0
const H := 520.0
var c
var part ## part_jobs.gd
var office := "" ## id of the counter, "" on the Work screen
var body: VBoxContainer
var note: Label
var pick := 0 ## which profession
var car := 0 ## which vehicle
var ride := RideScreen.new()
var model: Vehicle
var stage: SubViewport
var hall: SubViewportContainer

func open(client, p, at: String) -> void:
	c = client
	part = p
	office = at
	var q := Kit.panel(20)
	body = Kit.col([], 12)
	body.custom_minimum_size = Vector2(W, H)
	q.add_child(body)
	c.ui.center(q)
	fresh()

func jobs() -> Array: return Jobs.offers(Jobs.office(office)) if office else Jobs.all.values()
func job() -> Dictionary: return part.job() if not part.shift.is_empty() else jobs()[clampi(pick, 0, jobs().size() - 1)]
func points(j: Dictionary) -> float: return float(part.me.get("points", {}).get(j.id, 0.0))
func color(j: Dictionary) -> Color: return Color(j.color)

## The professions side by side, each with its sign, and the keys Q and E for the one before and after.
func _choice() -> Control:
	var l := jobs()
	var out := Kit.row([], 6)
	if l.size() < 2 or not part.shift.is_empty(): return out
	out.add_child(_cap("Q"))
	for i in l.size():
		var b := Kit.button(l[i].title, _pick.bind(i), i == pick)
		b.icon = Glyph.tex(l[i].icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		out.add_child(Kit.grow(Kit.sized(b, 0, 36)))
	out.add_child(_cap("E"))
	return out
func _pick(i: int) -> void:
	pick = posmod(i, jobs().size())
	car = 0
	c.sfx.play("click", -10)
	fresh()

func fresh() -> void:
	if not is_instance_valid(body): return
	if hall and is_instance_valid(hall) and hall.get_parent(): hall.get_parent().remove_child(hall) # the hall stays, the words around it change
	Kit.clear(body)
	note = Kit.label("", 14, Kit.WARM)
	if office: return _counter()
	_pages()
	if part.page == "ride": ride.draw(self, body)
	else: _work()

func no(text: String) -> void:
	if is_instance_valid(note): note.text = text
	c.sfx.play("wood", -8, 0.7)

func key(k: Key) -> bool:
	if not is_instance_valid(body): return false
	if not office and body.get_viewport().gui_get_focus_owner() is LineEdit: return k in [KEY_UP, KEY_DOWN] and ride.key(k)
	if not office and k in [KEY_1, KEY_2]:
		turn("ride" if k == KEY_1 else "work")
		return true
	if not office and part.page == "ride": return ride.key(k)
	if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: _main()
	elif k in [KEY_Q, KEY_E] and part.shift.is_empty() and part.last.is_empty(): _pick(pick + (1 if k == KEY_E else -1))
	elif office and k >= KEY_1 and k <= KEY_9 and part.shift.is_empty(): _car(k - KEY_1)
	elif office and k == KEY_R and not part.shift.is_empty(): _back(true)
	elif not office and k == KEY_X and not part.shift.is_empty(): _drop()
	else: return false
	return true

func _main() -> void:
	if office:
		if not part.last.is_empty(): c.ui.close()
		elif part.shift.is_empty(): _begin()
		else: _back(false)
	elif not part.shift.is_empty(): Net.act("jobs_end", [""])
	else: go(part.offices()[0].o)

# ------------------------------------------------------------------ pieces
func _cap(k: String) -> KeyText:
	var t := KeyText.make("[kb:%s]" % k, 13)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t
func _box(items: Array, wide := 0.0, line := Kit.LINE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 6, 14, Color(line, 0.6)))
	p.add_child(Kit.col(items, 9))
	p.custom_minimum_size.x = wide
	return p
func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(Kit.LINE, 0.5)
	r.custom_minimum_size.y = 1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
func _line(icon: String, text: String, size := 14, col := Kit.TEXT) -> Control: return Kit.row([Kit.icon(Glyph.tex(icon), 18), Kit.grow(Kit.label(text, size, col, true))], 10)

## The rank and how far it is to the next one.
func _rank(j: Dictionary) -> Control:
	var n := Jobs.rank(j, points(j))
	var top: bool = n + 1 >= j.ranks.size()
	var a := float(j.ranks[n].at)
	var b := a + 1.0 if top else float(j.ranks[n + 1].at)
	var share := 1.0 if top else (points(j) - a) / (b - a)
	var rides := int(part.me.get("rides", {}).get(j.id, 0))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(120, 6)
	bar.draw.connect(func():
		bar.draw_rect(Rect2(0, 0, bar.size.x, 6), Color(Kit.LINE, 0.4))
		bar.draw_rect(Rect2(0, 0, bar.size.x * share, 6), color(j)))
	return Kit.col([Kit.row([Kit.icon(Glyph.tex("star"), 16), Kit.label(j.ranks[n].name, 15), Kit.space(), Kit.label("%d %s" % [rides, j.words.one if rides == 1 else j.words.many], 13, Kit.DIM)], 8), bar,
		Kit.label("The highest rank there is." if top else "%d more points for %s" % [ceili(b - points(j)), j.ranks[n + 1].name], 13, Kit.DIM)], 5)

# ------------------------------------------------------------------ the counter
func _counter() -> void:
	var o := Jobs.office(office)
	var j := job()
	var head := Kit.row([Kit.icon(Glyph.tex(j.icon), 32), Kit.head(j.head[0], 21, color(j)), Kit.head(j.head[1], 21), Kit.space(), Kit.label(Kit.money(int(c.stats.get("credits", 0))), 16, Kit.WARM), c.ui._esc()], 12)
	body.add_child(head)
	if part.last.is_empty() and part.shift.is_empty(): body.add_child(_choice())
	var left := Kit.col([], 10)
	left.custom_minimum_size.x = 310
	if not part.last.is_empty(): _over(left, part.last)
	elif part.shift.is_empty():
		var about := [Kit.label(j.name + " Shift", 19, color(j)), Kit.label(j.about, 15, Kit.TEXT, true), _rule()]
		for p in j.points: about.append(_line(p[0], p[1]))
		left.add_child(_box(about, 310.0))
		left.add_child(_box([_rank(j)], 310.0))
	else: _running(left, j, true)
	left.add_child(Kit.space())
	var side := Kit.col([_hall(j), Kit.row([Kit.col([Kit.label(o.name, 15), Kit.label(o.text, 13, Kit.DIM, true)], 1)], 0)], 8)
	side.get_child(1).get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if part.last.is_empty():
		var foot := Kit.row([], 10)
		if part.shift.is_empty():
			var n := Jobs.rank(j, points(j))
			for i in j.vehicles.size():
				var v: Dictionary = j.vehicles[i]
				var may: bool = n >= int(v.rank)
				var b := Kit.button("%d   %s" % [i + 1, Data.item_name(v.item)] if may else "%s: from %s" % [Data.item_name(v.item), j.ranks[int(v.rank)].name], _car.bind(i), i == car and may)
				b.disabled = not may
				foot.add_child(b)
			foot.add_child(Kit.space())
			foot.add_child(_cap("Enter"))
			foot.add_child(Kit.sized(Kit.button("Begin %s Shift" % j.name.replace("Meridian ", ""), _begin, true), 190, 44))
		else:
			foot.add_child(Kit.space())
			if part.shift.office != office: foot.add_child(Kit.row([_cap("R"), Kit.button("Hand it over and ride back to where I began", _back.bind(true))], 8))
			foot.add_child(_cap("Enter"))
			foot.add_child(Kit.sized(Kit.button("Hand the %s back" % Jobs.word(j, "car"), _back.bind(false), true), 190, 44))
		side.add_child(foot)
	side.add_child(note)
	body.add_child(Kit.row([left, Kit.grow(side)], 18))

func _begin() -> void:
	var j := job()
	note.text = ""
	Net.act("jobs_start", [office, j.id, j.vehicles[car].item])
	part.starting = true

func _back(home: bool) -> void: Net.act("jobs_end", [office, home])

func _car(i: int) -> void:
	var j := job()
	if i >= j.vehicles.size() or Jobs.rank(j, points(j)) < int(j.vehicles[i].rank): return
	car = i
	c.sfx.play("click", -10)
	fresh()

func _over(left: VBoxContainer, d: Dictionary) -> void:
	var j := Jobs.of(d.job)
	var rows := [Kit.label("Shift complete", 19, Kit.GOOD), Kit.label("Thank you for working with Meridian. Your own ship is where you left it.", 15, Kit.TEXT, true), _rule(),
		_sum(j.icon, str(j.words.many).capitalize(), str(int(d.rides))), _sum("trade", "Earned", Kit.money(int(d.pay)))]
	if int(d.more) != 0: rows.append(_sum(j.icon, Jobs.word(j, "car").capitalize() + (" brought back" if int(d.more) > 0 else " fetched"), ("+" if int(d.more) > 0 else "-") + Kit.money(absi(int(d.more)))))
	left.add_child(_box(rows, 310.0, Kit.GOOD))
	left.add_child(_box([_rank(j)], 310.0))

func _sum(icon: String, name_: String, value: String) -> Control: return Kit.row([Kit.icon(Glyph.tex(icon), 18), Kit.grow(Kit.label(name_, 14, Kit.DIM)), Kit.label(value, 15)], 10)

## The shift that runs, on both screens.
func _running(left: VBoxContainer, j: Dictionary, here: bool) -> void:
	var sh: Dictionary = part.shift
	var t: Dictionary = part.trip()
	var rows := [Kit.label("On duty", 19, color(j)), _sum("durability", Data.item_name(sh.item), sh.plate), _sum(j.icon, str(j.words.many).capitalize(), str(int(sh.rides))), _sum("trade", "Earned this shift", Kit.money(int(sh.pay))), _rule()]
	if t.is_empty(): rows.append(Kit.label("The next request comes by radio.", 14, Kit.DIM, true))
	else:
		rows.append(_line("people", t.who.name + (", " + t.from.name if t.get("stay", false) else ", to " + t.to.name)))
		rows.append(_line("trade", Kit.money(int(t.pay))))
	if here: rows.append(Kit.label("Bring the %s close to the office and there is something extra for it: a tenth of the shift, up to %s." % [Jobs.word(j, "car"), Kit.money(int(Jobs.book.back_most))], 13, Kit.DIM, true))
	left.add_child(_box(rows, 310.0, color(j)))
	left.add_child(_box([_rank(j)], 310.0))

# ------------------------------------------------------------------ the hall with the ship
func _hall(j: Dictionary) -> Control:
	var item: String = part.shift.item if not part.shift.is_empty() else j.vehicles[car].item
	if hall == null or not is_instance_valid(hall): _build()
	if model == null or model.kind != item:
		if model: model.queue_free()
		model = Vehicle.new().build(item)
		stage.add_child(model)
		model.rotation.y = 0.62
		model.position = Vector3(0.9, 0, 0)
		model.scale = Vector3.ONE * (1.0 if float(Ships.spec(item).long) < 7.0 else 0.72)
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	return hall

## A hangar in the evening: lamps along the walls and the banner with the M. One mesh, drawn once and then kept.
func _build() -> void:
	hall = SubViewportContainer.new()
	hall.stretch = true
	hall.custom_minimum_size = Vector2(620, 356)
	hall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage = SubViewport.new()
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	hall.add_child(stage)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.transform = Transform3D(Basis(), Vector3(-5.4, 2.7, -14.6)).looking_at(Vector3(0.35, 1.75, 0))
	stage.add_child(cam)
	var h := Hull.new()
	var floor_ := Color("3a3f58")
	for x in range(-6, 7): for z in range(-4, 4): h.box(Vector3(x * 3.0, -0.1, z * 3.0), Vector3(2.96, 0.2, 2.96), floor_ if (x + z) % 2 else floor_.lightened(0.04), 0.03)
	for s in [-1.0, 1.0]: h.lamp(Vector3(s * 4.6, 0.01, 1.0), Vector3(0.16, 0.02, 15.0), Color(1.0, 0.62, 0.22))
	h.box(Vector3(0, 5.0, 10.2), Vector3(64, 14, 0.4), Color("2b2f48"), 0.0)
	for x in [-14.0, -8.6, -1.6, 3.8, 9.0, 14.2]:
		h.box(Vector3(x, 4.5, 9.7), Vector3(0.8, 10, 0.9), Color("4a4d68"), 0.1)
		h.lamp(Vector3(x + 0.7, 4.2, 9.6), Vector3(0.16, 5.4, 0.2), Color(1.0, 0.6, 0.22))
	for y in [1.0, 7.4]: h.box(Vector3(0, y, 9.7), Vector3(64, 0.5, 0.7), Color("5a5d78"), 0.08)
	for x in [-4.4, 1.0, 6.4]: h.lamp(Vector3(x, 6.6, 9.4), Vector3(2.2, 0.24, 0.2), Color(0.42, 0.8, 1.0))
	SpotArt.banner(h, Vector3(-5.0, 4.0, 9.0), 3.0, 4.2)
	for q in [[Vector3(7.6, 0.9, 6.6), 1.8, "8a5a34"], [Vector3(9.4, 0.7, 5.2), 1.4, "6b4a34"], [Vector3(7.9, 2.3, 6.8), 1.1, "a56c3c"], [Vector3(-9.6, 0.8, 6.0), 1.6, "8a5a34"]]: h.box(q[0], Vector3.ONE * q[1], Color(q[2]), 0.1)
	stage.add_child(h.node())
	for q in [[Vector3(0.55, -0.75, 0.55), 1.6, Color(1.0, 0.84, 0.64)], [Vector3(-0.9, -0.25, 0.25), 0.9, Color(1.0, 0.66, 0.4)]]:
		var l := DirectionalLight3D.new()
		l.transform.basis = Basis.looking_at(q[0], Vector3.UP)
		l.light_energy = q[1]
		l.light_color = q[2]
		stage.add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("1a1e34")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.66, 0.62, 0.78)
	we.environment.glow_enabled = Quality.level > 0
	stage.add_child(we)

# ------------------------------------------------------------------ the two pages from the tabs
func _pages() -> void:
	var row := Kit.row([], 8)
	for q in [["ride", "1", "Call a taxi", "taxi"], ["work", "2", "Work for Meridian", "trade"]]:
		var b := Kit.button("%s   %s" % [q[1], q[2]], turn.bind(q[0]), part.page == q[0])
		b.icon = Glyph.tex(q[3])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		row.add_child(Kit.sized(b, 170 if q[0] == "ride" else 230, 40))
	var esc: Button = c.ui._esc()
	esc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for q in [Kit.space(), Kit.label(Kit.money(int(c.stats.get("credits", 0))), 16, Kit.WARM), esc]: row.add_child(q)
	body.add_child(row)

func turn(to: String) -> void:
	part.page = to
	c.sfx.play("click", -10)
	fresh()

func _work() -> void:
	var j := job()
	if part.shift.is_empty(): body.add_child(_choice())
	var left := Kit.col([], 10)
	left.custom_minimum_size.x = 310
	if part.shift.is_empty(): left.add_child(_box([Kit.label(j.title, 19, color(j)), Kit.label(j.about, 14, Kit.TEXT, true), _rule(), _rank(j)], 310.0))
	else: _running(left, j, false)
	var steps := []
	var n := Jobs.rank(j, points(j))
	for i in j.ranks.size(): steps.append(Kit.row([Kit.icon(Glyph.tex("check" if i <= n else "lock"), 16), Kit.grow(Kit.col([Kit.label(j.ranks[i].name, 14, Kit.TEXT if i <= n else Kit.DIM), Kit.label(j.ranks[i].opens, 12, Kit.DIM, true)], 0)), Kit.label("%d" % int(j.ranks[i].at), 13, Kit.DIM)], 10))
	if part.shift.is_empty(): left.add_child(_box(steps, 310.0)) # during a shift there is no room for all of them
	var right := Kit.col([], 10)
	if not part.shift.is_empty(): _duty(right, j)
	else:
		_near(right)
	right.add_child(note)
	body.add_child(Kit.row([left, Kit.grow(right)], 18))

func _duty(right: VBoxContainer, j: Dictionary) -> void:
	right.add_child(Kit.head("End the shift", 15))
	right.add_child(Kit.label("Bring the %s to any Meridian office for something extra. Or end the shift right here: land, get out, and Meridian fetches it for %s." % [Jobs.word(j, "car"), Kit.money(int(Jobs.book.fetch))], 14, Kit.TEXT, true))
	var foot := Kit.row([_cap("Enter"), Kit.button("End the shift here", _main)], 10)
	if not part.trip().is_empty():
		foot.add_child(_cap("X"))
		foot.add_child(Kit.button("Give up this %s" % j.words.one, _drop))
	right.add_child(foot)
	_near(right)

func _drop() -> void: Net.act("jobs_drop", [])

## Offices, the closest first.
func _near(right: VBoxContainer) -> void:
	right.add_child(Kit.head("Meridian offices", 15))
	if part.shift.is_empty(): right.add_child(Kit.label("A shift begins at the counter of an office. The taxi to the closest one is free.", 14, Kit.DIM, true))
	var l: Array = part.offices().slice(0, 5)
	for i in l.size():
		var q: Dictionary = l[i]
		var foot := []
		if part.shift.is_empty() and q.far > 80.0 and not q.o.has("at") and c.part("ride").cant() == "" and c.part("ride").state() == "":
			if i == 0: foot.append(_cap("Enter"))
			foot.append(Kit.button("Ride there for free" if i == 0 else "Taxi   " + Kit.money(c.part("ride").fare(c.part("ride").spot("", c.view.body, [part.desk(q.o).x, 0.0, part.desk(q.o).z]))), go.bind(q.o), i == 0))
		foot.append(Kit.button("Show the way" if part.seeks != q.o.id else "Hide the way", func():
			if part.seeks == q.o.id: part.found()
			else: part.show_way(q.o)
			c.ui.close()))
		right.add_child(Kit.row([Kit.icon(Glyph.tex("home"), 18), Kit.grow(Kit.col([Kit.label(q.o.name, 14), Kit.label(q.o.region + (", " + Ui.dist_text(q.far) if q.far >= 0.0 else ""), 12, Kit.DIM)], 0))] + foot, 10))

func go(o: Dictionary) -> void: if c.part("ride").cant() == "" and c.part("ride").state() == "" and not o.has("at"): c.part("ride").call_to("office:" + o.id)
