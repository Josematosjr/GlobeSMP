class_name Nations
extends RefCounted
## Nations, land and diplomacy. The game gives tools and limits; players decide how to govern.

const ROLES := ["citizen", "officer", "leader"]
var s ## the server
var all := {} ## id -> nation
var claims := {} ## "body:cx:cz" -> {"nation": id} or {"player": id, "name": n}
var member := {} ## player id -> nation id
var invites := {} ## player id -> {nation id: true}

func _init(server) -> void:
	s = server
	all = s.store.things("nation")
	claims = s.store.things("claim")
	for id in all: for m in all[id].members: member[m] = id

func public(n: Dictionary) -> Dictionary: return n
func public_all() -> Dictionary: return all
func push(id: String) -> void: s.broadcast("nation", [id, all.get(id)])
func tag_of(p: Dictionary) -> String: return all[p.nation].tag if all.has(p.nation) else ""
func nation_of_id(pid: String) -> String: return member.get(pid, "")
func ckey(b: int, x: int, z: int) -> String:
	var pl: Dictionary = Data.planets[b]
	return "%d:%d:%d" % [b, (posmod(x, pl.width) if pl.kind != "station" else x) >> 5, z >> 5]
func owner_name(b: int, x: int, z: int) -> String:
	var c: Dictionary = claims.get(ckey(b, x, z), {})
	return all[c.nation].name if c.has("nation") and all.has(c.nation) else c.get("name", "nobody")
func may_build(p: Dictionary, b: int, x: int, z: int) -> bool:
	var c: Dictionary = claims.get(ckey(b, x, z), {})
	if c.is_empty(): return true
	if c.has("player"): return c.player == p.id
	return c.nation == p.nation
func rank(p: Dictionary) -> int:
	return ROLES.find(all[p.nation].members[p.id].role) if all.has(p.nation) else -1

func act(p: Dictionary, a: Array) -> void:
	var r := run(p, a)
	if r != "": s.tell(p, r, "#ffe08a")

func run(p: Dictionary, a: Array) -> String:
	var R: Dictionary = Data.rules
	var arg := func(i: int) -> String: return str(a[i]).substr(0, 1200) if a.size() > i else ""
	var n: Dictionary = all.get(p.nation, {})
	match str(a[0]):
		"create":
			if not n.is_empty(): return "Leave your nation first."
			var name := Game.clean_name(arg.call(1), int(R.nation_name_length[0]), int(R.nation_name_length[1]))
			var tag := Game.clean_name(arg.call(2), int(R.nation_tag_length[0]), int(R.nation_tag_length[1])).to_upper()
			if name == "" or tag == "": return "Names need 3 to 24 letters and tags 2 to 4."
			for o in all.values(): if o.name.to_lower() == name.to_lower() or o.tag == tag: return "That name or tag is taken."
			if p.credits < int(R.nation_create_cost): return "Founding a nation costs %d credits." % int(R.nation_create_cost)
			var id: String = s.new_id()
			s.pay(p.id, "globe", int(R.nation_create_cost), "founded " + name)
			var gov: String = arg.call(3) if arg.call(3) in R.government_labels else "Republic"
			var col: String = arg.call(4) if Color.html_is_valid(arg.call(4)) else "#5ad1c0"
			all[id] = {"id": id, "name": name, "tag": tag, "color": col, "gov": gov, "leader": p.id, "members": {p.id: {"name": p.name, "role": "leader"}}, "treasury": 0, "tax": 0, "laws": "", "relations": {}, "free": int(R.nation_free_claims), "founded": int(Time.get_unix_time_from_system())}
			member[p.id] = id
			p.nation = id
			saved(id)
			s.broadcast("who", s.card(p))
			s.record("nation", "%s founded %s, a %s" % [p.name, name, gov])
			s.announce("%s founded the nation of %s!" % [p.name, name], "#ffe08a")
			return ""
		"claim":
			if p.b < 0: return ""
			var pl: Dictionary = Data.planets[p.b]
			if pl.kind == "station": return "Meridian belongs to everyone."
			var x := int(floor(p.pos[0]))
			var z := int(floor(p.pos[2]))
			var k := ckey(p.b, x, z)
			if claims.has(k): return "This land belongs to %s." % owner_name(p.b, x, z)
			if s.near_site(p.b, x, z, int(R.no_claim_distance_from_crash_site)): return "Too close to a crash site. Land can be claimed from %d blocks away." % int(R.no_claim_distance_from_crash_site)
			if n.is_empty():
				var mine := claims.values().filter(func(c): return c.get("player") == p.id).size()
				if mine >= int(R.personal_claims_free): return "You already have your own land. Found or join a nation to claim more."
				claims[k] = {"player": p.id, "name": p.name}
				claim_saved(k)
				return "This 32 by 32 plot is yours. Only you can build here."
			if rank(p) < 1: return "Only officers and the leader can claim land."
			var own := claims.keys().filter(func(q): return claims[q].get("nation") == p.nation)
			if own.size() >= n.members.size() * int(R.claims_per_member): return "You can hold %d plots per member." % int(R.claims_per_member)
			if own.size() > 0 and R.claims_must_touch:
				var c := k.split(":")
				var nc: int = pl.width / 32
				var ok := false
				for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					if claims.get("%s:%d:%d" % [c[0], posmod(int(c[1]) + o[0], nc), int(c[2]) + o[1]], {}).get("nation") == p.nation: ok = true
				if not ok: return "New land must touch land you already hold."
			if own.size() >= int(n.free):
				if n.treasury < int(R.claim_cost): return "The treasury needs %d credits for this plot." % int(R.claim_cost)
				s.pay("nation:" + p.nation, "globe", int(R.claim_cost), "claim")
			claims[k] = {"nation": p.nation}
			claim_saved(k)
			return "Claimed for %s. %d plots in total." % [n.name, own.size() + 1]
		"unclaim":
			if p.b < 0: return ""
			var k := ckey(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])))
			var c: Dictionary = claims.get(k, {})
			if c.get("player") != p.id and not (c.has("nation") and c.nation == p.nation and rank(p) >= 1): return "This isn't yours to give up."
			claims.erase(k)
			claim_saved(k)
			return "This land is free again. Buildings stay."
		"invite":
			if rank(p) < 1: return "Only officers and the leader can invite."
			var q: Dictionary = s.find(arg.call(1))
			if q.is_empty(): return "That player isn't online."
			if q.nation != "": return "%s already has a nation." % q.name
			if not invites.has(q.id): invites[q.id] = {}
			invites[q.id][p.nation] = true
			s.send(q, "invite", [p.nation, n.name, p.name])
			return "Invited %s." % q.name
		"join":
			if p.nation != "": return "Leave your nation first."
			var id: String = arg.call(1)
			if not all.has(id) or not invites.get(p.id, {}).has(id): return "You need an invitation."
			invites.erase(p.id)
			all[id].members[p.id] = {"name": p.name, "role": "citizen"}
			member[p.id] = id
			p.nation = id
			saved(id)
			s.broadcast("who", s.card(p))
			s.announce("%s joined %s" % [p.name, all[id].name], "#ffe08a")
			return ""
		"leave":
			if n.is_empty(): return ""
			if n.leader == p.id and n.members.size() > 1: return "Hand over leadership first."
			var id: String = p.nation
			n.members.erase(p.id)
			member.erase(p.id)
			p.nation = ""
			if n.members.is_empty():
				for k in claims.keys():
					if claims[k].get("nation") == id:
						claims.erase(k)
						claim_saved(k)
				if n.treasury > 0:
					p.credits += n.treasury
					p.stat_dirty = true
				all.erase(id)
				s.record("nation", "%s was dissolved" % n.name)
				s.announce("%s is no more." % n.name, "#ffe08a")
			saved(id)
			s.broadcast("who", s.card(p))
			return "You left %s." % n.name
		"role":
			if n.is_empty() or n.leader != p.id: return "Only the leader can do that."
			var who: String = arg.call(1)
			var role: String = arg.call(2)
			if not n.members.has(who) or who == p.id or role not in ROLES + ["remove"]: return ""
			if role == "remove":
				n.members.erase(who)
				member.erase(who)
				if s.by_id.has(who): s.by_id[who].nation = ""
				else:
					var rows: Array = s.store.db.query("SELECT data FROM players WHERE id=?", [who])
					if not rows.is_empty():
						var d: Dictionary = str_to_var(rows[0].data)
						d.nation = ""
						s.store.db.query("UPDATE players SET data=? WHERE id=?", [var_to_str(d), who])
			else:
				n.members[who].role = role
				if role == "leader":
					n.members[p.id].role = "officer"
					n.leader = who
					s.record("nation", "%s now leads %s" % [n.members[who].name, n.name])
			saved(p.nation)
			return "Done."
		"deposit":
			var c := int(arg.call(1))
			if n.is_empty() or c <= 0 or not s.pay(p.id, "nation:" + p.nation, c, "deposit"): return "You don't have that much."
			return "Added %d credits to the treasury." % c
		"withdraw":
			var c := int(arg.call(1))
			if rank(p) < 2: return "Only the leader can withdraw."
			if c <= 0 or not s.pay("nation:" + p.nation, p.id, c, "withdrawal"): return "The treasury doesn't have that much."
			return "Took %d credits from the treasury." % c
		"laws":
			if rank(p) < 2: return "Only the leader can change the laws."
			n.laws = arg.call(1)
			saved(p.nation)
			return "Laws saved."
		"relation":
			if rank(p) < 2: return "Only the leader can do that."
			var o: String = arg.call(1)
			var r: String = arg.call(2)
			if not all.has(o) or o == p.nation or r not in R.relations: return ""
			n.relations[o] = r
			saved(p.nation)
			s.record("diplomacy", "%s is now %s towards %s" % [n.name, r, all[o].name])
			s.announce("%s is now %s towards %s." % [n.name, r, all[o].name], "#ffe08a")
			return ""
	return ""

func saved(id: String) -> void:
	s.mark("nation", id)
	push(id)
	for p in s.players.values(): if p.nation == id: p.dirty = true
func claim_saved(k: String) -> void:
	s.mark("claim", k)
	var a := k.split(":")
	if claims.has(k): s.land.need(Data.planets[int(a[0])].id, Vector2i(int(a[1]), int(a[2])))
	s.broadcast("claim", [k, claims.get(k)])
