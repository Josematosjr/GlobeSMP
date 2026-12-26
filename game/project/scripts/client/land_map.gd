class_name LandMap
extends MapView
## The map on the nation screen: the ground around the player from above, with the plots to choose. The left button
## marks a plot or a block of plots, the right button moves the map. Ground, pages and people come from MapView.

signal picked ## the marked plots changed

const REACH := Nations.WIDE ## plots around the player that can be changed from here
const WIDE_VIEW := 0.16 ## pixels per block, all of the way out
const NEAR_VIEW := 2.4

var chosen := {} ## plot number -> true
var most := Nations.MANY ## plots that may be marked at once
var from := -1 ## the plot where the mouse was pressed
var before := 0.0
var land_rev := -1
var over := -1

func open(client, many: int) -> void:
	most = many
	before = MapView.last_zoom
	MapView.last_zoom = 1.25
	setup(client)
	get_viewport().disable_3d = false # the world goes on around this screen
	r = want_r
	card.visible = false

func _exit_tree() -> void: MapView.last_zoom = before
func show_planet(id: String, at_once := false) -> void: if id != ALL: super(id, at_once)
func _r_min() -> float: return _ground_r(WIDE_VIEW)
func _r_max() -> float: return _ground_r(NEAR_VIEW)
func here() -> int: return Plots.num(c.view.body, int(floor(_me().x)), int(floor(_me().y)))
func reach(k: int) -> bool:
	var n := int(p.width) / 64
	return absi(posmod(Plots.px(k) - Plots.px(here()) + n / 2, n) - n / 2) <= REACH and absi(Plots.pz(k) - Plots.pz(here())) <= REACH
func found(k: int) -> bool: return c.disc.get(planet, {}).has(k) or k == here()

func _controls() -> void:
	add_child(card)
	var right := Kit.col([_round("+", func(): zoom_by(1.6)), _round("−", func(): zoom_by(1 / 1.6))], 6)
	c.ui.put(right, self, PRESET_BOTTOM_RIGHT, Vector2(-10, -10))
	add_child(where)
	where.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	where.offset_left = 10; where.offset_top = -28; where.offset_bottom = -8
	hover.visible = false
	hover.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hover)

func _plot_at(at: Vector2) -> int:
	var b := _block(_under(at - size / 2) + Vector2(mid.x, 0))
	return Plots.num(c.view.body, int(b.x), int(b.y)) if b.y >= 0 and b.y < p.depth else -1

func _box(k: int) -> Rect2: return Rect2(at_block(Plots.px(k) * 64, Plots.pz(k) * 64), Vector2.ONE * 64 * _zoom())

func _process(dt: float) -> void:
	if c.view.body < 0: return
	super(dt)
	if land_rev != c.land.rev:
		land_rev = c.land.rev
		ground.queue_redraw()

func _draw_claims(z: float) -> void:
	var n := int(p.width) / 64
	var me := here()
	# the ground that can be chosen is as it is, the rest darker
	for dz in range(-REACH, REACH + 1): for dx in range(-REACH, REACH + 1):
		var k := Plots.beside(c.view.body, me, dx, dz)
		if k < 0 or not found(k): continue
		var box := _box(k)
		if Rect2(Vector2.ZERO, size).intersects(box): ground.draw_rect(box, Color(0.75, 0.86, 1.0, 0.24 if z > 0.3 else 0.1), false, 1.0)
	super(z)
	for k in chosen:
		var box := _box(k).grow(-1)
		ground.draw_rect(box, Color(1, 1, 1, 0.2))
		ground.draw_rect(box, Kit.GLOW, false, 2.0)
	if over >= 0 and not chosen.has(over): ground.draw_rect(_box(over).grow(-1), Color(Kit.GLOW, 0.6), false, 1.0)

func _marks() -> Array: return super().filter(func(m): return m.has("me") or m.has("dot") or m.get("name") == "Home")

## Marks the block of plots between two corners.
func choose(a: int, b: int) -> void:
	chosen.clear()
	var n := int(p.width) / 64
	var dx := posmod(Plots.px(b) - Plots.px(a) + n / 2, n) - n / 2
	var dz := Plots.pz(b) - Plots.pz(a)
	if most == 1:
		dx = 0
		dz = 0
		a = b
	dx = clampi(dx, -7, 7)
	dz = clampi(dz, -7, 7)
	for j in absi(dz) + 1: for i in absi(dx) + 1:
		var k := Plots.beside(c.view.body, a, i * signi(dx), j * signi(dz))
		if k >= 0 and reach(k) and found(k): chosen[k] = true
	ground.queue_redraw()
	picked.emit()

## The marked block as the server wants it: [x, z, x2, z2]. The west side first, also around the back of the world.
func rect() -> Array:
	if chosen.is_empty(): return []
	var n := int(p.width) / 64
	var me := Plots.px(here())
	var x0 := 1 << 20; var x1 := -(1 << 20); var z0 := 1 << 20; var z1 := -1
	for k in chosen:
		var x := me + posmod(Plots.px(k) - me + n / 2, n) - n / 2
		x0 = mini(x0, x); x1 = maxi(x1, x)
		z0 = mini(z0, Plots.pz(k)); z1 = maxi(z1, Plots.pz(k))
	return [x0, z0, x1, z1]

func _gui_input(e: InputEvent) -> void:
	if c.view.body < 0 or _station(): return
	if e is InputEventMouseMotion:
		var k := _plot_at(e.position)
		if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			goal = null
			hold = null
			mid += Vector2(-e.relative.x, e.relative.y) / r
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT and from >= 0 and k >= 0: choose(from, k)
		if k != over:
			over = k if k >= 0 and reach(k) and found(k) else -1
			ground.queue_redraw()
	elif e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: if e.pressed: zoom_by(1.32, e.position)
			MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: zoom_by(1 / 1.32, e.position)
			MOUSE_BUTTON_LEFT:
				from = _plot_at(e.position) if e.pressed else -1
				if from >= 0: choose(from, from)
			_: return
		accept_event()
