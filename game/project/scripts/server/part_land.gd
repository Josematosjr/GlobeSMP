extends ServerPart
## Land, nations and access as a part of the server: what is saved, what a player hears on joining, the answers to
## invitations. The rules are in server/nations.gd and scripts/access.gd, CONTRACTS.md section 11 describes them.

func kinds() -> Dictionary: return {"land": s.nations.plots.own, "plot": s.nations.homes}

func card(p: Dictionary, d: Dictionary) -> void: d.nation = p.nation ## the emblem and colours are in the nation that everybody has

func joined(p: Dictionary) -> void:
	var N: Nations = s.nations
	if p.nation == "":
		for n in N.all.values(): if n.get("invited", {}).has(p.id): N._invite(p, n, n.members[n.leader].name)
	elif N.can(p, "invite"):
		var n: Dictionary = N.all[p.nation]
		var asks: Dictionary = n.get("asks", {})
		for id in asks.keys().slice(0, 3): N._asked(p, n, {"id": id, "name": asks[id]}) # the others are on the nation's screen

func answered(p: Dictionary, id: String, n: int) -> void:
	var what := id.get_slice(":", 0)
	var who := id.substr(what.length() + 1)
	if n == 1: return # later: it stays on the nation's screen
	if what == "invite": s.nations.act(p, ["join" if n == 0 else "decline", who])
	elif what == "ask": s.nations.act(p, ["accept" if n == 0 else "refuse", who])
