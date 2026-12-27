class_name Nations
extends RefCounted
## Nations and land. The game gives tools and limits; players decide how to govern.
## Who may do what on the land is answered by Access (s.access); CONTRACTS.md section 11 is the description.

const ROLES := ["citizen", "officer", "leader"]
const JOIN := ["invite", "ask", "open"] ## how people get in: by invitation only, by asking, or everybody at once
const DOES := {"claim": 1, "invite": 1, "visa": 1, "spend": 2} ## the lowest role (index in ROLES) that may do it, unless the leader decides otherwise
const WIDE := 16 ## plots around a player that their nation screen can change
const MANY := 64 ## plots in one request

var s ## the server
var all := {} ## id -> nation
var claims := {} ## "world:cx:cz" -> {"nation": id} or {"player": id, "name": n}: quarters of plots shared since before 0.8, 32 x 32 each
var member := {} ## player id -> nation id
var plots := Plots.new()
var homes := {} ## player id -> their own land: {"name", "trust": {id: name}, "banned": {id: name}, "friends": bool, "border": 0 to 3, "armed": bool}

func _init(server) -> void:
	s = server
	s.access = Access.new(s)
	all = s.store.things("nation")
	claims = s.store.things("claim")
	homes = s.store.things("plot")
	plots.read(s.store.things("land"))
	for id in all: for m in all[id].members: member[m] = id
	_old_claims()

# ------------------------------------------------------------------ what others ask
func public_all() -> Dictionary: return all
func push(id: String) -> void: s.broadcast("nation", [id, all.get(id)])
func tag_of(p: Dictionary) -> String: return all[p.nation].tag if all.has(p.nation) else ""
func nation_of_id(pid: String) -> String: return member.get(pid, "")
## The nation that holds the land under this block, or "".
func nation_at(b: int, x: int, z: int) -> String:
	var o := plots.owner(b, x, z)
	return o.substr(2) if o.begins_with("n:") else ""
func owner_name(b: int, x: int, z: int) -> String:
	return s.access.who(plots.owner(b, x, z))
func may_build(p: Dictionary, b: int, x: int, z: int) -> bool: return s.access.may(p, "build", b, x, z)
func claimed(b: int, x: int, z: int) -> bool: return plots.owner(b, x, z) != ""
func rank(p: Dictionary) -> int:
	return ROLES.find(all[p.nation].members[p.id].role) if all.has(p.nation) and all[p.nation].members.has(p.id) else -1
func can(p: Dictionary, what: String) -> bool: return rank(p) >= int(all[p.nation].get("perm", {}).get(what, DOES[what])) if all.has(p.nation) else false
func room(n: Dictionary) -> int: return n.members.size() * int(Data.rules.get("nation_plots_per_member", 61)) * 4 ## quarters a nation may hold

## For "welcome": first who they belong to, then the land they know.
func welcome(p: Dictionary) -> Dictionary:
	home(p)
	return land_for(p)

## Called when a player joins: the nation knows its members, also those accepted or removed while they were away.
func home(p: Dictionary) -> void:
	var id: String = member.get(p.id, "")
	if p.nation != id:
		p.nation = id
		p.dirty = true
	if all.has(id) and all[id].members[p.id].name != p.name:
		all[id].members[p.id].name = p.name
		saved(id)
	if homes.has(p.id) and homes[p.id].get("name", "") != p.name:
		homes[p.id].name = p.name
		home_saved(p.id)

# ------------------------------------------------------------------ old saves
## Until 0.7 land was claimed in squares of 32. Each of them grows into the plot of 64 it lies in. Where two
## owners share such a plot, a protected place is in the way, or a chest stands on the free part (it could be
## anybody's, and they would be locked out), everybody keeps exactly the quarters they had.
func _old_claims() -> void:
	if claims.is_empty(): return
	var group := {}
	var chests := {} ## quarters with a chest or furnace that has no lock of its own
	for key in s.boxes:
		var a: PackedStringArray = key.split(":")
		if a.size() == 4 and not s.boxes[key].has("lock"): chests["%s:%d:%d" % [a[0], int(a[1]) >> 5, int(a[3]) >> 5]] = true
	for key in claims:
		var a: PackedStringArray = key.split(":")
		var c: Dictionary = claims[key]
		if a.size() != 3 or int(a[0]) >= Data.planets.size() or not (c.has("nation") or c.has("player")): continue
		var g := [int(a[0]), (int(a[1]) >> 1) * 65536 + (int(a[2]) >> 1)]
		if not group.has(g): group[g] = ["", "", "", ""]
		group[g][(int(a[1]) & 1) + (int(a[2]) & 1) * 2] = ("n:" + c.nation) if c.has("nation") else ("p:" + c.player)
		if c.has("player") and not homes.has(c.player):
			homes[c.player] = {"name": c.get("name", "somebody")}
			s.mark("plot", c.player)
	var grown := 0
	for g in group:
		var b: int = g[0]
		var k: int = g[1]
		var q: Array = group[g]
		var who := {}
		for o in q: if o != "": who[o] = true
		var whole: bool = who.size() == 1 and plots.empty(b, k)
		for i in 4: if whole and q[i] == "" and Places.no_claim(b, Plots.px(k) * 64 + (i & 1) * 32 + 16, Plots.pz(k) * 64 + (i >> 1) * 32 + 16) != "": whole = false
		for i in 4: if whole and q[i] == "" and chests.has("%d:%d:%d" % [b, Plots.px(k) * 2 + (i & 1), Plots.pz(k) * 2 + (i >> 1)]): whole = false
		if not whole:
			if plots.empty(b, k): plots.set_shared(b, k, q)
			continue
		var o: String = who.keys()[0]
		plots.take(b, k, o)
		s.mark("land", o)
		for i in 4:
			var key := "%d:%d:%d" % [b, Plots.px(k) * 2 + (i & 1), Plots.pz(k) * 2 + (i >> 1)]
			claims.erase(key)
			s.mark("claim", key)
		_keep_ground(b, k)
		grown += 1
	if grown > 0: s.say("Land is now counted in plots of 64 by 64: %d old claims grew into whole plots. Nobody lost land." % grown)

func _keep_ground(b: int, k: int) -> void:
	for i in 4: s.land.need(Data.planets[b].id, Vector2i(Plots.px(k) * 2 + (i & 1), Plots.pz(k) * 2 + (i >> 1)))

# ------------------------------------------------------------------ what a player knows of the land
func _own(p: Dictionary, o: String) -> bool: return o == "p:" + p.id or (p.nation != "" and o == "n:" + p.nation)

## Land in the squares a player has found, their own and their nation's. Nobody learns of land they never saw.
func land_for(p: Dictionary) -> Dictionary:
	var out := {"land": {}, "odd": [], "homes": {}}
	for b in plots.by.size():
		var all_: Dictionary = plots.by[b]
		if all_.is_empty() and plots.odd[b].is_empty(): continue
		var d: Dictionary = p.disc.get(Data.planets[b].id, {})
		var seen := {}
		if d.size() < all_.size():
			for k in d: if all_.has(k): _add(seen, all_[k], k)
		else:
			for k in all_: if d.has(k): _add(seen, all_[k], k)
		for o in ["p:" + p.id, "n:" + p.nation]: for k in plots.land(o, b): if not d.has(k): _add(seen, o, k)
		for k in plots.odd[b]: if d.has(k) or plots.odd[b][k].any(func(o): return _own(p, o)): out.odd.append([b, k, plots.odd[b][k]])
		if not seen.is_empty(): out.land[b] = seen
	for b in out.land: for o in out.land[b]: if o[0] == "p": out.homes[o.substr(2)] = homes.get(o.substr(2), {})
	for e in out.odd: for o in e[2]: if o != "" and o[0] == "p": out.homes[o.substr(2)] = homes.get(o.substr(2), {})
	return out

static func _add(d: Dictionary, o: String, k: int) -> void:
	var a: PackedInt32Array = d.get(o, PackedInt32Array())
	a.append(k)
	d[o] = a

## A player found new squares: now they see the land in them.
func found(p: Dictionary, b: int, fresh: Array) -> void:
	if plots.by[b].is_empty() and plots.odd[b].is_empty(): return
	var seen := {}
	var hs := {}
	for k in fresh:
		var o: String = plots.by[b].get(k, "")
		if o != "": _add(seen, o, k)
		elif plots.odd[b].has(k): s.send(p, "land_odd", [b, k, plots.odd[b][k], _homes_of(plots.odd[b][k])])
	for o in seen: if o[0] == "p": hs[o.substr(2)] = homes.get(o.substr(2), {})
	if not seen.is_empty(): s.send(p, "land", [b, seen, hs])

func _homes_of(owners: Array) -> Dictionary:
	var hs := {}
	for o in owners: if o != "" and o[0] == "p": hs[o.substr(2)] = homes.get(o.substr(2), {})
	return hs

## Plots changed hands: {owner, or "" for free: plot numbers}. Told to those who have seen them and to those it concerns.
func _tell(b: int, ch: Dictionary, also: Array = []) -> void:
	var id: String = Data.planets[b].id
	var hs := _homes_of(ch.keys())
	for p in s.players.values():
		if not p.ready: continue
		if ch.keys().any(func(o): return _own(p, o)) or also.any(func(o): return _own(p, o)):
			s.send(p, "land", [b, ch, hs])
			continue
		var d: Dictionary = p.disc.get(id, {})
		if d.is_empty(): continue
		var part := {}
		for o in ch: for k in ch[o]: if d.has(k): _add(part, o, k)
		if not part.is_empty(): s.send(p, "land", [b, part, hs])

func _tell_odd(b: int, k: int) -> void:
	var q: Array = plots.shared(b, k)
	for p in s.players.values(): if p.ready and (p.disc.get(Data.planets[b].id, {}).has(k) or q.any(func(o): return _own(p, o))): s.send(p, "land_odd", [b, k, q, _homes_of(q)])

func saved(id: String) -> void:
	s.mark("nation", id)
	push(id)
func home_saved(pid: String) -> void:
	s.mark("plot", pid)
	s.broadcast("plot", [pid, homes.get(pid)])

func _take(b: int, k: int, o: String) -> void:
	plots.take(b, k, o)
	s.mark("land", o)
	_keep_ground(b, k)
func _free(b: int, k: int) -> void:
	var o := plots.of_plot(b, k)
	if o == "": return
	plots.give_up(b, k)
	s.mark("land", o)

## Why this whole plot can never be anybody's, or "".
func never(b: int, k: int) -> String:
	for i in 4:
		var no := Places.no_claim(b, Plots.px(k) * 64 + (i & 1) * 32 + 16, Plots.pz(k) * 64 + (i >> 1) * 32 + 16)
		if no != "": return no
	return ""

## An admin frees the land under a block, whoever holds it.
func free_at(b: int, x: int, z: int) -> void:
	var k := Plots.num(b, x, z)
	var o := plots.of_plot(b, k)
	if o != "":
		_free(b, k)
		_tell(b, {"": PackedInt32Array([k])}, [o])
	elif plots.odd[b].has(k): _drop_quarters(b, k, func(_o): return true)

## Takes the quarters of a shared plot away from whoever `whose` names. If one owner is left, the plot becomes theirs.
func _drop_quarters(b: int, k: int, whose: Callable) -> int:
	var q: Array = plots.shared(b, k).duplicate()
	var n := 0
	for i in 4:
		if q[i] == "" or not whose.call(q[i]): continue
		q[i] = ""
		n += 1
		_quarter(b, k, i, {})
	if n == 0: return 0
	plots.set_shared(b, k, q)
	_tell_odd(b, k)
	_settle(b, k)
	return n

func _quarter(b: int, k: int, i: int, c: Dictionary) -> void:
	var key := "%d:%d:%d" % [b, Plots.px(k) * 2 + (i & 1), Plots.pz(k) * 2 + (i >> 1)]
	if c.is_empty(): claims.erase(key)
	else: claims[key] = c
	s.mark("claim", key)

## A shared plot with one owner left becomes a whole plot of theirs, unless a protected place is in the way.
func _settle(b: int, k: int) -> void:
	var left := {}
	for o in plots.shared(b, k): if o != "": left[o] = true
	if left.size() != 1 or never(b, k) != "": return
	plots.set_shared(b, k, Plots.NOBODY)
	for i in 4: _quarter(b, k, i, {})
	_tell_odd(b, k)
	_take(b, k, left.keys()[0])
	_tell(b, {left.keys()[0]: PackedInt32Array([k])})

# ------------------------------------------------------------------ requests
func act(p: Dictionary, a: Array) -> void:
	var r := run(p, a)
	if r != "": s.send(p, "land_says", r)

## Somebody a player names: online first, then anybody a nation or a plot knows. [id, name] or [].
func person(text: String) -> Array:
	var q: Dictionary = s.find(text)
	if not q.is_empty(): return [q.id, q.name]
	var t := text.to_lower()
	for n in all.values(): for m in n.members: if m == text or n.members[m].name.to_lower() == t: return [m, n.members[m].name]
	for h in homes: if h == text or homes[h].get("name", "").to_lower() == t: return [h, homes[h].get("name", "")]
	return []

## The plots a request names: [x, z] or [x, z, x2, z2] in plots, or the one the player stands on.
func _rect(p: Dictionary, a: Array, i: int) -> Array:
	var here := Plots.num(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])))
	if a.size() < i + 2: return [here]
	var pl: Dictionary = Data.planets[p.b]
	var nx: int = int(pl.width) / 64
	var x0 := int(a[i])
	var z0 := int(a[i + 1])
	var x1 := int(a[i + 2]) if a.size() >= i + 4 else x0
	var z1 := int(a[i + 3]) if a.size() >= i + 4 else z0
	var out := []
	for z in range(mini(z0, z1), maxi(z0, z1) + 1):
		for x in range(mini(x0, x1), maxi(x0, x1) + 1):
			var dx := posmod(x - Plots.px(here) + nx / 2, nx) - nx / 2
			if z < 0 or z >= int(pl.depth) / 64 or absi(dx) > WIDE or absi(z - Plots.pz(here)) > WIDE or out.size() >= MANY: continue
			out.append(posmod(x, nx) * 65536 + z)
	return out

func run(p: Dictionary, a: Array) -> String:
	var R: Dictionary = Data.rules
	var arg := func(i: int) -> String: return str(a[i]).substr(0, 1200) if a.size() > i else ""
	var n: Dictionary = all.get(p.nation, {})
	var me: String = "p:" + p.id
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
			var em := _emblem(a, 4)
			all[id] = {"id": id, "name": name, "tag": tag, "color": Look.DYES[em.a], "emblem": em, "gov": gov, "leader": p.id, "members": {p.id: {"name": p.name, "role": "leader"}}, "treasury": 0, "tax": 0, "laws": "",
				"relations": {}, "founded": int(Time.get_unix_time_from_system()), "join": "ask", "asks": {}, "invited": {}, "visas": {}, "envoys": {}, "banned": {}, "perm": {}, "border": 0, "armed": false}
			for o in all.values(): o.get("asks", {}).erase(p.id)
			_enter(p.id, id)
			saved(id)
			s.record("nation", "%s founded %s, a %s" % [p.name, name, gov])
			s.announce("%s founded the nation of %s!" % [p.name, name], "#ffe08a")
			s.did(p, "found", id)
			return ""

		# ---- a person's own plot
		"plot":
			if p.b < 0: return ""
			var k: int = _rect(p, a, 1)[0]
			if plots.held(me) > 0: return "You already have a plot. Give it up or hand it to your nation first."
			if not plots.empty(p.b, k):
				var o := plots.of_plot(p.b, k)
				return "This is your nation's land already." if _own(p, o) else "This land belongs to %s." % s.access.who(o) if o != "" else "Part of this plot is taken."
			var no := never(p.b, k)
			if no != "": return no
			if not homes.has(p.id): homes[p.id] = {"name": p.name}
			home_saved(p.id)
			_take(p.b, k, me)
			_tell(p.b, {me: PackedInt32Array([k])})
			s.did(p, "claim", "plot")
			return "This plot of 64 by 64 is yours. Flags mark its corners."
		"unplot":
			var n_ := 0
			for b in plots.by.size():
				var ks := plots.land(me, b).duplicate()
				for k in ks: _free(b, k)
				if not ks.is_empty(): _tell(b, {"": ks}, [me])
				n_ += ks.size()
				for k in plots.odd[b].keys(): n_ += _drop_quarters(b, k, func(o): return o == me)
			return "Your plot is free again. Buildings stay." if n_ > 0 else "You have no plot."
		"give":
			if n.is_empty(): return "You are in no nation."
			if plots.held(me) == 0: return "You have no plot to hand over."
			if plots.held("n:" + p.nation) + plots.held(me) > room(n): return "%s holds all the land it can. It grows with every new member." % n.name
			for b in plots.by.size():
				var ks := plots.land(me, b).duplicate()
				for k in ks: _take(b, k, "n:" + p.nation)
				s.mark("land", me)
				if not ks.is_empty(): _tell(b, {"n:" + p.nation: ks}, [me])
				for k in plots.odd[b].keys():
					var q: Array = plots.shared(b, k).duplicate()
					if me not in q: continue
					for i in 4:
						if q[i] != me: continue
						q[i] = "n:" + p.nation
						_quarter(b, k, i, {"nation": p.nation})
					plots.set_shared(b, k, q)
					_tell_odd(b, k)
					_settle(b, k)
			return "Your plot now belongs to %s. You can take a new plot of your own anywhere." % n.name
		"trust", "pban":
			var w := person(arg.call(1))
			if w.is_empty() or w[0] == p.id: return "Nobody of that name is known here."
			var list := "trust" if a[0] == "trust" else "banned"
			var h: Dictionary = homes.get_or_add(p.id, {"name": p.name})
			if h.get(list, {}).size() >= 100: return "That list is full."
			h.get_or_add(list, {})[w[0]] = w[1]
			h.get("banned" if list == "trust" else "trust", {}).erase(w[0])
			home_saved(p.id)
			return ("%s may build and open chests on your plot." if list == "trust" else "%s is not welcome on your plot.") % w[1]
		"untrust", "punban":
			if not homes.has(p.id): return ""
			homes[p.id].get("trust" if a[0] == "untrust" else "banned", {}).erase(arg.call(1))
			home_saved(p.id)
			return ""
		"pset":
			var h: Dictionary = homes.get_or_add(p.id, {"name": p.name})
			match arg.call(1):
				"friends": h.friends = arg.call(2) == "1"
				"armed": h.armed = arg.call(2) == "1"
				"border": h.border = clampi(int(arg.call(2)), 0, 3)
				_: return ""
			home_saved(p.id)
			return ""

		# ---- a nation's land
		"claim":
			if p.b < 0: return ""
			if n.is_empty(): return run(p, ["plot"] + a.slice(1)) # without a nation, "claim" means one's own plot
			if not can(p, "claim"): return "You may not claim land for %s." % n.name
			var o: String = "n:" + p.nation
			var want := _rect(p, a, 1)
			var disc: Dictionary = p.disc.get(Data.planets[p.b].id, {})
			var got := PackedInt32Array()
			var why := ""
			var cost := 0
			var paid := int(R.get("plot_cost", 25))
			var gratis := int(R.get("nation_free_plots", 4)) * 4
			var grew := true
			var here := Plots.num(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])))
			while grew: # so a row or a block can be taken at once, starting where it touches
				grew = false
				why = ""
				for k in want:
					if k in got: continue
					var no := ""
					if not plots.empty(p.b, k):
						if not _own(p, plots.of_plot(p.b, k)): no = "Some of it belongs to somebody else."
						elif plots.of_plot(p.b, k) == me: no = "Your own plot stays yours. Hand it over with \"Give my plot to the nation\"."
					elif not disc.has(k) and k != here: no = "You can only claim land you have been to."
					elif never(p.b, k) != "": no = never(p.b, k)
					elif plots.held(o) > 0 and R.claims_must_touch and not plots.touches(p.b, k, o): no = "New land must touch land of %s." % n.name
					elif plots.held(o) + 4 > room(n): no = "%s holds all the land it can: %d plots for each member." % [n.name, int(R.get("nation_plots_per_member", 61))]
					elif plots.held(o) >= gratis and s.purse("nation:" + p.nation) < cost + paid: no = "The treasury needs %d credits for each plot." % paid
					else:
						if plots.held(o) >= gratis: cost += paid
						_take(p.b, k, o)
						got.append(k)
						grew = true
					if why == "": why = no # the first plot that stays out says why
			if got.is_empty(): return why if why != "" else "Nothing to claim there."
			if cost > 0: s.pay("nation:" + p.nation, "globe", cost, "land")
			_tell(p.b, {o: got})
			s.did(p, "claim", "nation", got.size())
			return "Claimed %d %s for %s%s. %d of %d plots held.%s" % [got.size(), "plot" if got.size() == 1 else "plots", n.name, " for %d credits" % cost if cost > 0 else "", plots.held(o) / 4, room(n) / 4, " " + why if why != "" and got.size() < want.size() else ""]
		"unclaim":
			if p.b < 0: return ""
			if plots.owner(p.b, int(floor(p.pos[0])), int(floor(p.pos[2]))) == me and a.size() < 3: return run(p, ["unplot"])
			if not can(p, "claim"): return "This isn't yours to give up."
			var o: String = "n:" + p.nation
			var gone := PackedInt32Array()
			var n_ := 0
			for k in _rect(p, a, 1):
				if plots.of_plot(p.b, k) == o:
					_free(p.b, k)
					gone.append(k)
				elif plots.odd[p.b].has(k): n_ += _drop_quarters(p.b, k, func(q): return q == o)
			if gone.is_empty() and n_ == 0: return "That isn't land of %s." % n.name
			if not gone.is_empty(): _tell(p.b, {"": gone}, [o])
			return "%d %s free again. Buildings stay." % [gone.size() + (1 if n_ > 0 else 0), "plot is" if gone.size() + (1 if n_ > 0 else 0) == 1 else "plots are"]

		# ---- getting in and out
		"invite":
			if not can(p, "invite"): return "You may not invite people to %s." % n.name if not n.is_empty() else "You are in no nation."
			var q: Dictionary = s.find(arg.call(1))
			if q.is_empty(): return "That player isn't online. They can ask to join from their Nation screen."
			if member.has(q.id): return "%s already has a nation." % q.name
			n.get_or_add("invited", {})[q.id] = q.name
			saved(p.nation)
			_invite(q, n, p.name)
			return "Invited %s." % q.name
		"uninvite":
			if not can(p, "invite"): return ""
			n.get("invited", {}).erase(arg.call(1))
			saved(p.nation)
			return ""
		"ask":
			if not n.is_empty(): return "Leave your nation first."
			var id: String = arg.call(1)
			if not all.has(id): return ""
			var o: Dictionary = all[id]
			if o.get("banned", {}).has(p.id): return "%s does not take you." % o.name
			if o.get("join", "ask") == "open" or o.get("invited", {}).has(p.id): return _join(p, id)
			if o.get("join", "ask") == "invite": return "%s takes new people by invitation only." % o.name
			if o.get("asks", {}).size() >= 50: return "%s has too many requests waiting." % o.name
			o.get_or_add("asks", {})[p.id] = p.name
			saved(id)
			for q in s.players.values(): if q.ready and q.nation == id and can(q, "invite"): _asked(q, o, p)
			return "You asked to join %s. Its officers will answer." % o.name
		"unask":
			if all.has(arg.call(1)) and all[arg.call(1)].get("asks", {}).erase(p.id): saved(arg.call(1))
			return ""
		"accept", "refuse":
			if not can(p, "invite"): return "You may not answer requests."
			var who: String = arg.call(1)
			if not n.get("asks", {}).has(who): return "That request is gone."
			var name: String = n.asks[who]
			n.asks.erase(who)
			if a[0] == "refuse" or member.has(who):
				saved(p.nation)
				return "Request of %s set aside." % name
			_enter(who, p.nation, name)
			saved(p.nation)
			s.announce("%s joined %s" % [name, n.name], "#ffe08a")
			return ""
		"join":
			if p.nation != "": return "Leave your nation first."
			var id: String = arg.call(1)
			if not all.has(id) or not (all[id].get("invited", {}).has(p.id) or all[id].get("join", "ask") == "open"): return "You need an invitation."
			return _join(p, id)
		"decline":
			if all.has(arg.call(1)) and all[arg.call(1)].get("invited", {}).erase(p.id): saved(arg.call(1))
			return ""
		"leave":
			if n.is_empty(): return ""
			if n.leader == p.id and n.members.size() > 1: return "Hand over leadership first."
			var id: String = p.nation
			_exit(p.id, id)
			if n.members.is_empty(): _dissolve(p, id)
			else: saved(id)
			return "You left %s." % n.name
		"role":
			if n.is_empty() or n.leader != p.id: return "Only the leader can do that."
			var who: String = arg.call(1)
			var role: String = arg.call(2)
			if not n.members.has(who) or who == p.id or role not in ROLES + ["remove"]: return ""
			if role == "remove": _exit(who, p.nation)
			else:
				n.members[who].role = role
				if role == "leader":
					n.members[p.id].role = "officer"
					n.leader = who
					s.record("nation", "%s now leads %s" % [n.members[who].name, n.name])
			saved(p.nation)
			return "Done."

		# ---- money and rules
		"deposit":
			var c := int(arg.call(1))
			if n.is_empty() or c <= 0 or not s.pay(p.id, "nation:" + p.nation, c, "deposit"): return "You don't have that much."
			return "Added %d credits to the treasury." % c
		"withdraw":
			var c := int(arg.call(1))
			if not can(p, "spend"): return "You may not take from the treasury."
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
		"set":
			if rank(p) < 2: return "Only the leader can do that."
			var v: String = arg.call(2)
			match arg.call(1):
				"join": if v in JOIN: n.join = v
				"border": n.border = clampi(int(v), 0, 3)
				"armed": n.armed = v == "1"
				"tax": n.tax = clampi(int(v), 0, int(R.tax_max_percent))
				"gov": if v in R.government_labels: n.gov = v
				"emblem":
					n.emblem = _emblem(a, 2)
					n.color = Look.DYES[n.emblem.a]
					saved(p.nation)
					_dressed(p.nation)
					for q in s.players.values(): if q.ready and q.nation == p.nation: s.recard(q)
					return ""
				"perm":
					var what: String = arg.call(2)
					var lv := int(arg.call(3))
					if DOES.has(what): n.get_or_add("perm", {})[what] = clampi(lv, 0, 2)
					elif Access.CHOICES.has(what) and lv in Access.CHOICES[what]: n.get_or_add("perm", {})[what] = lv
				_: return ""
			saved(p.nation)
			return ""

		# ---- visitors
		"visa", "envoy", "ban":
			var kind: String = a[0]
			if n.is_empty() or (rank(p) < 2 if kind == "envoy" else not can(p, "visa")): return "You may not decide that for %s." % n.get("name", "a nation")
			var w := person(arg.call(1))
			if w.is_empty(): return "Nobody of that name is known here."
			if n.members.has(w[0]): return "%s is one of you." % w[1]
			var list: String = {"visa": "visas", "envoy": "envoys", "ban": "banned"}[kind]
			if n.get(list, {}).size() >= 200: return "That list is full."
			for l in ["visas", "envoys", "banned"]: n.get(l, {}).erase(w[0])
			var days := clampi(int(arg.call(2)), 0, 365)
			n.get_or_add(list, {})[w[0]] = {"name": w[1], "until": int(Time.get_unix_time_from_system()) + days * 86400 if days > 0 else 0, "by": p.name} if kind == "visa" else w[1]
			if kind == "ban":
				n.get("asks", {}).erase(w[0])
				n.get("invited", {}).erase(w[0])
			saved(p.nation)
			if s.by_id.has(w[0]): s.send(s.by_id[w[0]], "tip", {"visa": "%s gave you a visa%s." % [n.name, " for %d days" % days if days > 0 else ""], "envoy": "%s recognises you as a diplomat." % n.name, "ban": "%s has declared you unwelcome on its land." % n.name}[kind])
			return {"visa": "%s has a visa now.", "envoy": "%s is a recognised diplomat now.", "ban": "%s is banned from the land."}[kind] % w[1]
		"unvisa", "unenvoy", "unban":
			var kind: String = a[0]
			if n.is_empty() or (rank(p) < 2 if kind == "unenvoy" else not can(p, "visa")): return ""
			n.get({"unvisa": "visas", "unenvoy": "envoys", "unban": "banned"}[kind], {}).erase(arg.call(1))
			saved(p.nation)
			return ""
	return ""

func _emblem(a: Array, i: int) -> Dictionary:
	var v := func(j: int, top: int, def: int) -> int: return clampi(int(a[j]), 0, top - 1) if a.size() > j and (a[j] is int or a[j] is float or str(a[j]).is_valid_int()) else def
	return {"shape": v.call(i, Crest.SHAPES.size(), 0), "a": v.call(i + 1, Look.DYES.size(), 18), "b": v.call(i + 2, Look.DYES.size(), 0)}

func _join(p: Dictionary, id: String) -> String:
	_enter(p.id, id)
	saved(id)
	s.announce("%s joined %s" % [p.name, all[id].name], "#ffe08a")
	s.did(p, "join", id)
	return ""

## A person becomes a citizen. They may be away: home() tells them when they come back.
func _enter(pid: String, id: String, name := "") -> void:
	var p: Dictionary = s.by_id.get(pid, {})
	all[id].members[pid] = {"name": p.get("name", name), "role": "leader" if all[id].leader == pid else "citizen"}
	member[pid] = id
	for o in all.values():
		o.get("asks", {}).erase(pid)
		o.get("invited", {}).erase(pid)
	for l in ["visas", "envoys", "banned"]: all[id].get(l, {}).erase(pid)
	if p.is_empty(): return
	p.nation = id
	p.dirty = true
	s.recard(p)
	s.send(p, "land", [-1, land_for(p)])
	_dressed(id)

func _exit(pid: String, id: String) -> void:
	all[id].members.erase(pid)
	member.erase(pid)
	var p: Dictionary = s.by_id.get(pid, {})
	if not p.is_empty():
		p.nation = ""
		p.dirty = true
		s.recard(p)
		s.send(p, "land", [-1, land_for(p)])
	_dressed(id)

func _dissolve(p: Dictionary, id: String) -> void:
	var n: Dictionary = all[id]
	var o := "n:" + id
	for b in plots.by.size():
		var ks := plots.land(o, b).duplicate()
		for k in ks: _free(b, k)
		if not ks.is_empty(): _tell(b, {"": ks})
		for k in plots.odd[b].keys(): _drop_quarters(b, k, func(q): return q == o)
	if int(n.treasury) > 0: s.pay("nation:" + id, p.id, int(n.treasury), "the last of " + n.name)
	all.erase(id)
	s.mark("nation", id)
	push(id)
	s.record("nation", "%s was dissolved" % n.name)
	s.announce("%s is no more." % n.name, "#ffe08a")

## Uniforms and badges follow the nation: the clothes of its people are painted again.
func _dressed(id: String) -> void:
	for q in s.parts: if q.name == "wardrobe" and q.has_method("dress_nation"): q.dress_nation(id)

func _invite(q: Dictionary, n: Dictionary, by: String) -> void:
	s.part("news").alert(q, {"id": "invite:" + n.id, "title": "Nation invitation", "text": "%s invites you to join %s." % [by, n.name], "icon": "flag", "color": n.color, "seconds": 20, "keep": 900, "answers": ["Join", "Later", "Refuse"], "from": "land"})
func _asked(q: Dictionary, n: Dictionary, p: Dictionary) -> void:
	s.part("news").alert(q, {"id": "ask:" + p.id, "title": "Nation request", "text": "%s asks to join %s." % [p.name, n.name], "icon": "flag", "color": n.color, "seconds": 20, "keep": 900, "player": p.id, "answers": ["Accept", "Later", "Refuse"], "from": "land"})

## Kept so that old calls keep working: a quarter of a shared plot changed.
func claim_saved(k: String) -> void: s.mark("claim", k)
func ckey(b: int, x: int, z: int) -> String:
	var pl: Dictionary = Data.planets[b]
	return "%d:%d:%d" % [b, (posmod(x, pl.width) if not Space.flat(pl) else x) >> 5, z >> 5]
