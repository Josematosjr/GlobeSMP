extends ServerPart
## The profile of a player (key I, or from the list of players): what they have done, for everybody to read. Each part
## of the game adds its own lines with facts(). What stands over their heads goes with card(), see part_rep.gd.

func acts() -> Dictionary: return {"profile": 1}
func facts(p: Dictionary) -> Array:
	var places: int = p.seen.keys().filter(func(k): return k.begins_with("place:")).size()
	var worlds: int = p.seen.keys().filter(func(k): return k.begins_with("planet:")).size()
	return [["map", "Places discovered", str(places)], ["orbits", "Worlds set foot on", str(worlds)], ["time", "Time played", "%d h %d min" % [int(p.played) / 3600, int(p.played) / 60 % 60]]]

func act(p: Dictionary, _kind: String, a: Array) -> void:
	var q: Dictionary = p if str(a[0]) in ["", p.id] else s.by_id.get(str(a[0]), {})
	if q.is_empty() or not q.get("started", false): return s.send(p, "tip", "They have just left")
	var lines := []
	for n in s.parts: lines += n.facts(q)
	var nation: Dictionary = s.nations.all.get(q.nation, {})
	s.send(p, "profile", {"id": q.id, "name": q.name, "peer": q.peer, "nation": nation.get("name", ""), "rep": s.part("rep").levels(q), "show": s.part("rep").shown(q), "facts": lines})
