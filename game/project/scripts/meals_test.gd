class_name MealsTest
extends RefCounted
## `-- --selftest meals`: the dishes, their servings and what they are worth. `--sheet <file.png>` draws every dish with every number of servings.

static func run(ok: Callable) -> void:
	var dishes: Array = Data.blocks.filter(func(b): return b.has("servings") and b.of == b.id)
	ok.call("there are dishes to share", dishes.size() >= 8, "%d" % dishes.size())
	var bad := []
	var most := 0
	for b in dishes:
		var it := Data.item(b.id)
		var n := int(b.servings)
		if n < 4 or n > 8 or int(it.durability) != n or int(it.stack) != 1 or float(it.serving) <= 0.0: bad.append(b.id)
		if it.has("food"): bad.append(b.id + " could be eaten whole")
		for t in b.turns:
			for left in range(1, n + 1):
				var q := Meals.dish(Meals.block(b.id, t, left))
				if q.is_empty() or int(q.left) != left or q.turn != t or q.of != b.id: bad.append("%s %d %d" % [b.id, t, left])
			if Meals.block(b.id, t, 0) != 0: bad.append(b.id + " never empty")
		var tris := []
		for left in range(n, -1, -1): tris.append(Models.triangles("%s@%d" % [b.id, left]))
		most = maxi(most, tris.max())
		if tris.min() == 0 or tris[0] <= tris[n - 1] * 0.9: bad.append("%s %s" % [b.id, tris])
	ok.call("every serving has its own block and shape", bad.is_empty(), "most %d triangles %s" % [most, bad.slice(0, 6)])
	ok.call("a serving on a plate is no dish on a table", Meals.dish(Data.bid("lasagna~plate")).is_empty() and Meals.dish(0).is_empty() and Meals.dish(Data.bid("oak_table")).is_empty())
	var ways := {}
	for r in Data.recipes: if Data.item(r.out.item).has("serving"): ways[r.out.item] = r
	ok.call("every dish has a recipe, all but one at the stove", ways.size() == dishes.size() and ways.values().filter(func(r): return r.station != "stove").size() == 1)
	var bag := []
	bag.resize(Game.INV)
	Game.add_to(bag, "lasagna", 1, 0, Game.INV, 2)
	Game.add_to(bag, "lasagna", 1)
	ok.call("a started dish and a full one never become one", bag[0][2] == 2 and bag[1][2] == 6 and bag[0][1] == 1)
	ok.call("a dish with fewer servings is nothing to repair", Trade.repair_cost(bag[0]) == 0)
	ok.call("any meat and any fish will do", Data.matches("#meats", "raw_meat") and Data.matches("#fishes", "raw_fish") and Data.matches("#grains", "sungrain"))
	ok.call("company keeps hunger away for longer, up to a limit", Meals.fed(1) == Meals.ALONE and Meals.fed(3) > Meals.fed(2) and Meals.fed(40) == Meals.MOST)
	var cheap := []
	for id in ways:
		var per := Trade.worth(id) / float(Data.item(id).durability)
		if per <= 0.0: cheap.append(id)
		print("      %s: worth %.0f, %.1f a serving that restores %d" % [id, Trade.worth(id), per, Data.item(id).serving])
	ok.call("every dish is worth something", cheap.is_empty(), str(cheap))
	var file: String = preload("res://scripts/main.gd").arg("--sheet")
	if file: _sheet(dishes, file)

static func _sheet(dishes: Array, file: String) -> void:
	var px := 230
	var im := Image.create(px * 9, px * (dishes.size() + 1), false, Image.FORMAT_RGBA8)
	im.fill(Color("5a6478"))
	for y in dishes.size():
		var b: Dictionary = dishes[y]
		for left in range(int(b.servings), -1, -1):
			var id: int = Meals.block(b.id, 0, left) if left else Data.bid(b.id + "~plate")
			im.blend_rect(Models.icon(id, px).get_image(), Rect2i(0, 0, px, px), Vector2i((int(b.servings) - left) * px, y * px))
	var x := 0
	for id in ["table_setting", "table_setting~plate", "table_setting~fork", "table_setting~pot"]:
		im.blend_rect(Models.icon(Data.bid(id), px).get_image(), Rect2i(0, 0, px, px), Vector2i(x * px, dishes.size() * px))
		x += 1
	im.save_png(file)
