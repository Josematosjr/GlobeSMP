extends ClientPart
## Dishes that people share, on the player's side: taking servings, the hint above a dish and the pot on the stove while
## something cooks. The server decides, see server/part_meals.gd. The food itself: models_meals.gd.

var pots := {} ## Vector3i of a stove -> {"node", "b", "end": c.now, "puff", "hiss"}

func setup() -> void:
	c.sfx.lib.sizzle = c.sfx.make(0.9, func(t, r): return r * (0.55 + 0.45 * sin(t * 61.0) * sin(t * 23.0)) * sin(minf(t / 0.9, 1.0) * PI) * 0.4, 0.8)

func reset() -> void:
	for k in pots: pots[k].node.queue_free()
	pots.clear()

func use(t: Dictionary, _it: Dictionary) -> bool:
	var p: Player = c.player
	if not t.has("id") or p.crouching(): return false
	var b := Meals.dish(t.id)
	if b.is_empty(): return false
	p.start_meal(b.of, Vector3i(t.x, t.y, t.z))
	return true

func says(t: Dictionary, it: Dictionary) -> String:
	var p: Player = c.player
	if p.aim_ent.get("kind") == "animal" and it.get("id") == "bucket" and Meals.MILK.has(c.ents.beasts.get(p.aim_ent.id, {}).get("kind", "")): return "[key:RMB] Milk"
	if not t.has("id"): return ""
	if p.meal > 0.0: return " " if p.dish != "" else "" # the plate is in the hands already
	var b: Dictionary = Data.blocks[maxi(0, t.id)]
	if b.has("servings"):
		var cost: int = c.part("stalls").serving(t, b.of)
		return "[key:RMB] Hold to eat   %s%d %s left" % ["%s a serving   " % Kit.money(cost) if cost else "", int(b.left), "serving" if int(b.left) == 1 else "servings"]
	if b.get("of", "") == "stove": return "[key:RMB] Cook or smelt"
	return ""

func msg(kind: String, d: Variant) -> bool:
	if kind != "meals_pot": return false
	var at := Vector3i(d[1], d[2], d[3])
	if pots.has(at):
		pots[at].node.queue_free()
		pots.erase(at)
	if float(d[4]) <= 0.0 or d[0] != c.view.body: return true
	var n := Dining.thing("table_setting~pot")
	add_child(n)
	pots[at] = {"node": n, "b": d[0], "end": c.now + float(d[4]), "puff": 0.0, "hiss": 0.0}
	return true

func step(dt: float) -> void:
	for at in pots.keys():
		var k: Dictionary = pots[at]
		if c.view.body != k.b or c.now > k.end + 1.0:
			k.node.queue_free()
			pots.erase(at)
			continue
		var w: GlobeWorld = c.view.here()
		var turn: int = Data.blocks[maxi(0, w.get_block(at.x, at.y, at.z))].get("turn", 0)
		var o: Vector3 = c.view.loc([at.x + 0.5, at.y + 1.03, at.z + 0.5]) + Basis(Vector3.UP, turn * PI / 2) * Vector3(-0.22, 0, 0.12)
		var boil := absf(sin(c.now * 17.0)) * 0.012
		k.node.transform = Transform3D(Basis.from_euler(Vector3(sin(c.now * 23.0) * 0.015, turn * PI / 2, 0)), o + Vector3(0, boil, 0))
		k.puff -= dt
		k.hiss -= dt
		var near: float = o.distance_to(c.view.cam.position)
		if k.puff < 0.0 and near < 24.0:
			k.puff = 0.35
			c.view.bits.pop(o + Vector3(0, 0.42, 0), Color("#f4f1ea"), 2, "steam")
		if k.hiss < 0.0 and near < 12.0:
			k.hiss = 0.8
			c.sfx.play("sizzle", -14.0 - near * 0.9)
		if c.now > k.end:
			c.view.bits.pop(o + Vector3(0, 0.4, 0), Color("#ffd27a"), 12, "spark")
			k.node.queue_free()
			pots.erase(at)
