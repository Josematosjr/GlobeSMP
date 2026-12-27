extends ServerPart
## The profile of a player (key I, or from the list of players): what they have done, for everybody to read. Each part
## of the game adds its own lines with facts(). What stands over their heads goes with card(), see part_rep.gd.

const MOST := 1000000 ## credits in one go

func acts() -> Dictionary: return {"profile": 1, "send_money": 2}
func facts(p: Dictionary) -> Array:
	var places: int = p.seen.keys().filter(func(k): return k.begins_with("place:")).size()
	var worlds: int = p.seen.keys().filter(func(k): return k.begins_with("planet:")).size()
	return [["map", "Places discovered", str(places)], ["orbits", "Worlds set foot on", str(worlds)], ["time", "Time played", "%d h %d min" % [int(p.played) / 3600, int(p.played) / 60 % 60]]]

func act(p: Dictionary, kind: String, a: Array) -> void:
	if kind == "send_money": return _send_money(p, str(a[0]), a[1])
	var q: Dictionary = p if str(a[0]) in ["", p.id] else s.by_id.get(str(a[0]), {})
	if q.is_empty() or not q.get("started", false): return s.send(p, "tip", "They have just left")
	var lines := []
	for n in s.parts: lines += n.facts(q)
	var nation: Dictionary = s.nations.all.get(q.nation, {})
	s.send(p, "profile", {"id": q.id, "name": q.name, "peer": q.peer, "nation": nation.get("name", ""), "rep": s.part("rep").levels(q), "show": s.part("rep").shown(q), "facts": lines})

## Credits for somebody else, from their profile. Friends and people of one's nation get it also while they are away.
func _send_money(p: Dictionary, id: String, much: Variant) -> void:
	var says := func(ok: bool, text: String): s.send(p, "sent", {"id": id, "ok": ok, "text": text})
	if not much is int or much < 1 or much > MOST or id == p.id: return says.call(false, "That can't be sent.")
	var q: Dictionary = s.by_id.get(id, {})
	var here: bool = q.get("ready", false) and q.get("started", false)
	var land: Dictionary = s.nations.all.get(p.nation, {}).get("members", {})
	if not here and not s.friends.ok(p.id, id) and not land.has(id): return says.call(false, "They have just left.")
	var name_: String = q.get("name", land.get(id, {}).get("name", ""))
	if name_ == "": for f in s.friends.list(p): if f[0] == id: name_ = f[1]
	if int(p.credits) < much: return says.call(false, "You don't have that much.")
	if not s.pay(p.id, id, much, "payment"): return says.call(false, "That didn't work. Nothing was sent.")
	if here: s.tell(q, "%s sent you %s." % [p.name, Kit.money(much)], "#ffe08a")
	says.call(true, "Sent %s to %s." % [Kit.money(much), name_] + ("" if here else " They get it when they come back."))
