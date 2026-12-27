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
var pick: int: ## which profession, kept from the menu to the counter
	get: return maxi(0, jobs().map(func(j): return j.id).find(part.wish))
	set(i): part.wish = jobs()[i].id
var record := false ## ranks, earnings and offices are shown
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
	body.set_meta("turn", _shoulder)
	q.add_child(body)
	c.ui.center(q)
	fresh()

## The shoulder buttons of a controller: the profession at a counter, the page in the menu.
func _shoulder(by: int) -> void:
	if not office: turn("work" if part.page == "ride" else "ride")
	elif part.shift.is_empty() and part.last.is_empty(): _pick(pick + by)

func jobs() -> Array: return Jobs.offers(Jobs.office(office)) if office else Jobs.all.values()
func job() -> Dictionary: return part.job() if not part.shift.is_empty() else jobs()[clampi(pick, 0, jobs().size() - 1)]
func points(j: Dictionary) -> float: return float(part.me.get("points", {}).get(j.id, 0.0))
func color(j: Dictionary) -> Color: return Color(j.color)

## The professions side by side, each with its sign, and the keys Q and E for the one before and after.
func _choice() -> Control:
	var l := jobs()
	var out := Kit.row([], 6)
	if l.size() < 2 or not part.shift.is_empty(): return out
	out.add_child(_cap("Q", "lb" if office else ""))
	for i in l.size():
		var b := Kit.button(l[i].title, _pick.bind(i), i == pick)
		b.icon = Glyph.tex(l[i].icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		out.add_child(Kit.grow(Kit.sized(b, 0, 36)))
	out.add_child(_cap("E", "rb" if office else ""))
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
	elif not office and k == KEY_T:
		record = not record
		fresh()
	elif not office and k == KEY_R and not part.shift.is_empty(): _end_here()
	else: return false
	return true

func _main() -> void:
	if office:
		if not part.last.is_empty(): c.ui.close()
		elif part.shift.is_empty(): _begin()
		else: _back(false)
	elif not part.shift.is_empty(): _way_back()
	else: go(part.offices()[0].o)

# ------------------------------------------------------------------ pieces
## The key of a button. With a controller one goes to the button itself, so only what a button of the controller does is shown.
func _cap(k: String, pad := "") -> KeyText:
	var t := KeyText.make("[kb:%s]" % k if not Controls.pad else ("[pad:%s]" % pad if pad else ""), 13)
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
		about.append(_line("home", "Bring the %s back to any office: +%d%% bonus" % [Jobs.word(j, "car"), roundi(float(Jobs.book.back) * 100)], 14, Kit.GOOD))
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
				var b := Kit.button(("" if Controls.pad else "%d   " % (i + 1)) + Data.item_name(v.item) if may else "%s: from %s" % [Data.item_name(v.item), j.ranks[int(v.rank)].name], _car.bind(i), i == car and may)
				b.disabled = not may
				foot.add_child(b)
			foot.add_child(Kit.space())
			foot.add_child(_cap("Enter"))
			foot.add_child(_first(Kit.sized(Kit.button("Begin %s Shift" % j.name.replace("Meridian ", ""), _begin, true), 190, 44)))
		else:
			foot.add_child(Kit.space())
			if part.shift.office != office: foot.add_child(Kit.row([_cap("R"), Kit.button("Hand it over and ride back to where I began", _back.bind(true))], 8))
			foot.add_child(_cap("Enter"))
			foot.add_child(_first(Kit.sized(Kit.button("Hand the %s back" % Jobs.word(j, "car") + ("  +%d" % Jobs.back(part.shift) if part.shift.pay > 0 else ""), _back.bind(false), true), 190, 44)))
		side.add_child(foot)
	side.add_child(note)
	body.add_child(Kit.row([left, Kit.grow(side)], 18))

func _first(b: Control) -> Control: ## where a controller begins
	b.set_meta("first", true)
	return b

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
	rows.insert(4, _sum("home", "Bonus when you bring it back", _bonus()))
	if here: rows.append(Kit.label("Park the %s close to the office and hand it back here: the bonus is a tenth of the shift, up to %s." % [Jobs.word(j, "car"), Kit.money(int(Jobs.book.back_most))], 13, Kit.DIM, true))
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
	if Controls.pad: row.add_child(_cap("", "lb"))
	for q in [["ride", "1", "Call a taxi", "taxi"], ["work", "2", "Work for Meridian", "trade"]]:
		var b := Kit.button("%s   %s" % [q[1], q[2]] if not Controls.pad else q[2], turn.bind(q[0]), part.page == q[0])
		b.icon = Glyph.tex(q[3])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		row.add_child(Kit.sized(b, 170 if q[0] == "ride" else 230, 40))
	if Controls.pad: row.add_child(_cap("", "rb"))
	var esc: Button = c.ui._esc()
	esc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for q in [Kit.space(), Kit.label(Kit.money(int(c.stats.get("credits", 0))), 16, Kit.WARM), esc]: row.add_child(q)
	body.add_child(row)

func turn(to: String) -> void:
	record = false
	part.page = to
	c.sfx.play("click", -10)
	fresh()

## Without a shift: the jobs there are, and the way to the closest office. On a shift: the job at hand and how to end it.
func _work() -> void:
	if record: return _record()
	if part.shift.is_empty(): _jobs()
	else: _duty()

## One card for each profession. The chosen one is asked for first at the counter.
func _jobs() -> void:
	var row := Kit.row([], 10)
	var l := jobs()
	for i in l.size():
		var j: Dictionary = l[i]
		var b := Kit.button("", _pick.bind(i), i == pick)
		b.custom_minimum_size = Vector2(178, 212)
		var pay := Kit.row([], 2)
		for n in 3: pay.add_child(_dim(Kit.icon(Glyph.tex("trade"), 16), n >= int(j.level)))
		var words := Kit.col([Kit.icon(Glyph.tex(j.icon), 40), Kit.head(j.title, 17, color(j)), Kit.grow(Kit.label(j.does, 14, Kit.TEXT, true), true), Kit.row([Kit.label("Pay", 13, Kit.DIM), pay], 8)], 8)
		b.add_child(c.ui.full(words))
		words.offset_left = 14
		words.offset_right = -14
		words.offset_top = 14
		words.offset_bottom = -12
		_quiet(words)
		row.add_child(Kit.grow(b))
	body.add_child(row)
	var q: Dictionary = part.offices()[0]
	var may: bool = q.far > 80.0 and not q.o.has("at") and c.part("ride").cant() == "" and c.part("ride").state() == ""
	var foot := Kit.row([_way_to(q.o)], 8)
	if may:
		foot.add_child(_cap("Enter"))
		foot.add_child(_first(Kit.sized(Kit.button("Ride there for free", go.bind(q.o), true), 190, 44)))
	else: _first(foot.get_child(0))
	var words := Kit.col([Kit.label("You start at the counter of an office", 16), Kit.label("The nearest: %s%s. You get a ship for the shift. Bring it back to any office for a bonus." % [q.o.name, ", " + Ui.dist_text(q.far) if q.far >= 0.0 else ""], 14, Kit.DIM, true)], 3)
	body.add_child(_box([Kit.row([Kit.icon(Glyph.tex("home"), 26), Kit.grow(words), foot], 14)], 0.0, Kit.WARM))
	body.add_child(Kit.row([_more(), Kit.space(), note], 12))

static func _quiet(n: Node) -> void: ## the button behind it is what is pressed
	if n is Control: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in n.get_children(): _quiet(k)
static func _dim(n: Control, yes: bool) -> Control:
	if yes: n.modulate = Color(1, 1, 1, 0.22)
	return n
func _way_to(o: Dictionary) -> Button: return Kit.sized(Kit.button("Show the way" if part.seeks != o.id else "Hide the way", _way.bind(o)), 140, 44)
func _way(o: Dictionary) -> void:
	if part.seeks == o.id: part.found()
	else: part.show_way(o)
	c.ui.close()

func _more() -> Control:
	var turn_ := func():
		record = not record
		c.sfx.play("click", -10)
		fresh()
	return Kit.row([_cap("T"), Kit.button("Back" if record else "Ranks, earnings and offices", turn_)], 8)

## Behind one button: how far the player has come, and every office.
func _record() -> void:
	var j := job()
	if part.shift.is_empty(): body.add_child(_choice())
	var n := Jobs.rank(j, points(j))
	var steps := []
	for i in j.ranks.size(): steps.append(Kit.row([Kit.icon(Glyph.tex("check" if i <= n else "lock"), 16), Kit.grow(Kit.col([Kit.label(j.ranks[i].name, 14, Kit.TEXT if i <= n else Kit.DIM), Kit.label(j.ranks[i].opens, 12, Kit.DIM, true)], 0)), Kit.label("%d" % int(j.ranks[i].at), 13, Kit.DIM)], 10))
	var left := Kit.sized(Kit.col([_box([_rank(j)]), _box(steps)], 10), 360)
	var right := Kit.col([_box([_sum("trade", "Earned with Meridian so far", Kit.money(int(part.me.get("earned", 0)))), _sum("time", "Earned today, paid in full up to %s" % Kit.money(int(Jobs.book.day)), Kit.money(int(part.me.get("today", 0.0))))]), Kit.head("Meridian offices", 15)], 10)
	for q in part.offices().slice(0, 5): right.add_child(Kit.row([Kit.icon(Glyph.tex("home"), 18), Kit.grow(Kit.col([Kit.label(q.o.name, 14), Kit.label(q.o.region + (", " + Ui.dist_text(q.far) if q.far >= 0.0 else ""), 12, Kit.DIM)], 0)), _way_to(q.o)], 10))
	body.add_child(Kit.row([left, Kit.grow(right)], 18))
	body.add_child(_more())

## On a shift: what to do now, and below it how to end it, with what each way brings or costs.
func _duty() -> void:
	var j := job()
	var t: Dictionary = part.trip()
	var car_ := Jobs.word(j, "car")
	var now: Dictionary = c.part("news").tracks.get("jobs", {})
	var head := [Kit.row([Kit.icon(Glyph.tex(j.icon), 30), Kit.head(j.title, 20, color(j)), Kit.space(), Kit.label("This shift   " + Kit.money(int(part.shift.pay)), 17, Kit.WARM)], 12), Kit.label(now.get("text", ""), 18, Kit.TEXT, true)]
	if not t.is_empty(): head.append(Kit.row([Kit.icon(Glyph.tex("trade"), 18), Kit.label("Pays %s" % Kit.money(int(t.pay)), 15), Kit.label(("and %s if you are in time" % Kit.money(int(t.pay * t.bonus))) if t.bonus > 0.0 and t.left > 0.0 else "", 15, Kit.DIM)], 8))
	body.add_child(_box(head, 0.0, color(j)))
	var near: Dictionary = part.offices()[0]
	var far: String = Ui.dist_text(near.far) if near.far >= 0.0 else str(Data.planets[Data.planet_index[Jobs.world(near.o)]].name)
	if not t.is_empty(): body.add_child(_choice_of("cross", "Give up this %s" % j.words.one, "", Kit.WARM, "No pay for it, and it costs nothing. The next one comes in a moment.", "X", "Give it up", _drop))
	body.add_child(_choice_of("home", "End the shift at an office", _bonus(), Kit.GOOD, "Bring the %s back for a bonus: a tenth of what you earned, up to %s. The nearest: %s, %s." % [car_, Kit.money(int(Jobs.book.back_most)), near.o.name, far],
		"Enter", "Show the way" if part.seeks != near.o.id else "Hide the way", _way_back, true))
	body.add_child(_choice_of("check", "End the shift here", "- " + Kit.money(int(Jobs.book.fetch)), Kit.WARM, "Land and get out first. Meridian fetches the %s, and there is no bonus." % car_, "R", "End it here", _end_here))
	body.add_child(Kit.row([_more(), Kit.space(), note], 12))

func _bonus() -> String: return "+ " + Kit.money(Jobs.back(part.shift)) if part.shift.pay > 0 else "+%d%%" % roundi(float(Jobs.book.back) * 100)

func _choice_of(icon: String, title: String, value: String, col: Color, text: String, k: String, button: String, f: Callable, first := false) -> Control:
	var b := Kit.sized(Kit.button(button, f, first), 150, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if first: b.set_meta("first", true)
	var words := Kit.col([Kit.row([Kit.label(title, 16), Kit.label(value, 16, col)], 12), Kit.label(text, 13, Kit.DIM, true)], 3)
	return _box([Kit.row([Kit.icon(Glyph.tex(icon), 24), Kit.grow(words), _cap(k), b], 12)], 0.0, col if first else Kit.LINE)

func _way_back() -> void: _way(part.offices()[0].o)
func _end_here() -> void: Net.act("jobs_end", [""])

func _drop() -> void: Net.act("jobs_drop", [])

func go(o: Dictionary) -> void: if c.part("ride").cant() == "" and c.part("ride").state() == "" and not o.has("at"): c.part("ride").call_to("office:" + o.id)
