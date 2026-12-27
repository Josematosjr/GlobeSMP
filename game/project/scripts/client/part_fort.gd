extends ClientPart
## The war banners of nations in the world: the cloth in their colours and the crests they have won, on the pole that is a
## block (models_fort.gd). Where they stand is told by the server when one is near. The siege: game_fort.gd.

const LOOK := 1.0 ## seconds between two looks at what the nations are now
var near := {} ## Vector4i(body, x, y, z) -> {"nation", "node", "is": what the cloth was made for}
var beat := 0.0

func reset() -> void:
	for k in near: if near[k].node: near[k].node.queue_free()
	near.clear()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"forts":
			reset()
			for e in d: near[Vector4i(e[0], e[1], e[2], e[3])] = {"nation": e[4], "turn": e[5], "node": null, "is": []}
			beat = 0.0
		"fort_page":
			NationScreen.page = "forts"
			if c.ui.name_ != "nation": c.ui.open("nation")
		_: return false
	return true

func step(dt: float) -> void:
	if near.is_empty(): return
	beat -= dt
	for k: Vector4i in near:
		var e: Dictionary = near[k]
		if beat <= 0.0: _dress(e)
		if e.node == null: continue
		e.node.visible = k.x == c.view.body
		if e.node.visible: e.node.position = c.view.loc([k.y + 0.5, float(k.z), k.w + 0.5])
	if beat <= 0.0: beat = LOOK

func _dress(e: Dictionary) -> void:
	var n: Dictionary = c.nations.get(e.nation, {})
	var won: Array = n.get("war", {}).get("prizes", []).filter(func(q): return int(q.until) > Time.get_unix_time_from_system())
	var now := [Crest.of(n) if n else {}, won.map(func(q): return q.emblem)]
	if e.is == now and e.node: return
	e.is = now.duplicate(true)
	if e.node: e.node.queue_free()
	e.node = Node3D.new()
	add_child(e.node)
	if n.is_empty(): return
	e.node.rotation.y = int(e.turn) * PI / 2
	e.node.add_child(ArenaProps.hang([[Vector3(0, 1.74, 0.17), Vector2(1.44, 2.4), 0.0]], FortProps.cloth_of(now[0])))
	for i in now[1].size(): # a row of small ones behind it
		e.node.add_child(ArenaProps.hang([[Vector3((i - (now[1].size() - 1) / 2.0) * 0.5, 2.3, -0.2), Vector2(0.44, 1.15), PI]], FortProps.cloth_of(now[1][i])))
