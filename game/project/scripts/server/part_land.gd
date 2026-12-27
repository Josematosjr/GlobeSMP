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
		if asks.size() == 1: N._asked(p, n, {"id": asks.keys()[0], "name": asks.values()[0]})
		elif asks.size() > 1: s.send(p, "tip", "%d people ask to join %s. Press [key:N] to answer." % [asks.size(), n.name])

func answered(p: Dictionary, id: String, n: int) -> void:
	var what := id.get_slice(":", 0)
	var who := id.substr(what.length() + 1)
	if what == "invite": s.nations.act(p, ["join" if n == 0 else "decline", who])
	elif what == "ask" and n != 1: s.nations.act(p, ["accept" if n == 0 else "refuse", who])
