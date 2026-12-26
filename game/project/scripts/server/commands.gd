class_name Commands
extends RefCounted
## Commands typed in chat with "/", in the admin console, or into the server's own window.
## p is empty when the command comes from the server window, which may do everything.

var s
const HELP := {
	"help": ["", "Show commands"], "list": ["", "Who is online"], "pay": ["<player> <credits>", "Send credits"], "where": ["", "Your position"], "spawn": ["", "Go back to your bed or crash site"],
	"gamemode": ["survival|creative [player]", "Change mode"], "fly": ["[player]", "Turn flying on or off"], "give": ["<player> <item> [count]", "Give an item"],
	"tp": ["<player> | <x> <y> <z> | <planet> [x z]", "Teleport"], "bring": ["<player>", "Bring a player to you"], "time": ["day|noon|night|<0-24>", "Set the time where you stand"], "weather": ["clear|rain|storm|snow|dust|fog|auto", "Set the weather everywhere for ten minutes"],
	"heal": ["[player]", "Refill health, food and air"], "credits": ["<player> <amount>", "Give credits"], "shop": ["<shop> [town]", "Open any shop where you stand"], "setblock": ["<x> <y> <z> <block>", "Set one block"],
	"fill": ["<x1> <y1> <z1> <x2> <y2> <z2> <block>", "Fill up to 20,000 blocks"], "tutorial": ["skip|restart [player]", "Change someone's tutorial"], "op": ["<player>", "Make an admin (local names only)"], "deop": ["<player>", "Remove an admin"],
	"kick": ["<player> [reason]", "Remove a player"], "ban": ["<player> [reason]", "Ban a player"], "unban": ["<name>", "Lift a ban"], "say": ["<text>", "Message everyone"],
	"loot": ["reset [player]", "Fill every loot chest again for one player"],
	"enemies": ["off|calm|normal|fierce", "How many enemies there are and how hard they hit"], "summon": ["<creature> [count]", "Put a creature in front of you"], "calm": ["", "Send every enemy near you away"],
	"idle": ["[minutes|off|usual]", "How long somebody may do nothing before they are let go"],
	"job": ["event [name] | points <n> | ask [place]", "On a shift: something happens on the ride, set the points, a request now"],
	"event": ["[name] [which way it goes]", "Something happens near you now"], "treasure": ["", "A treasure map for you"], "fish": ["<kind>", "What bites next"], "call": ["[name] [how it ends]", "Hear a distress call now"],
	"shoot": ["<kind>", "Let something of data/combat.json fly from your eyes"], "grow": ["[blocks]", "Everything planted around you grows one step"], "flyby": ["[scout|patrol|trader|convoy|chase|visitors]", "Other ships pass by, now"], "drift": ["<belt>", "An asteroid belt nobody is in gets new rocks, now"], "save": ["", "Save now"], "backup": ["", "Write a backup file"], "status": ["", "Server health"], "unclaim": ["", "Free the land you stand on"], "history": ["", "Latest events"], "stop": ["", "Save and close the server"],
}
const OPEN := ["help", "list", "pay", "where", "spawn"]

func _init(server) -> void: s = server

func run(p: Dictionary, line: String) -> String:
	line = line.strip_edges().trim_prefix("/")
	if line == "": return ""
	var a := Array(line.split(" ", false))
	var cmd: String = a.pop_front().to_lower()
	var admin: bool = p.is_empty() or p.role == "admin"
	if not HELP.has(cmd): return "Unknown command. Try /help."
	if not admin and cmd not in OPEN: return "Only admins can use /%s." % cmd
	if admin and cmd not in OPEN: s.say("%s ran /%s" % [p.name if p else "Console", line])
	var me := func(i: int) -> Dictionary: return s.find(a[i]) if a.size() > i else p
	match cmd:
		"help":
			var out := []
			for k in HELP: if admin or k in OPEN: out.append("/%s %s - %s" % [k, HELP[k][0], HELP[k][1]])
			return "\n".join(out)
		"list":
			var out := []
			for q in s.players.values(): if q.ready: out.append(q.name + (" (admin)" if q.role == "admin" else ""))
			return "%d online: %s" % [out.size(), ", ".join(out)]
		"pay":
			var q: Dictionary = me.call(0) if a.size() == 2 else {}
			if p.is_empty() or q.is_empty() or q.id == p.id or not a[1].is_valid_int(): return "Use /pay <player> <credits>"
			if not s.pay(p.id, q.id, int(a[1]), "payment"): return "You don't have that much."
			s.tell(q, "%s sent you %d credits." % [p.name, int(a[1])], "#ffe08a")
			return "Sent %d credits to %s." % [int(a[1]), q.name]
		"where":
			if p.is_empty(): return ""
			return "%s  %d, %d, %d" % [Data.planets[p.b].name if p.b >= 0 else "Space", p.pos[0], p.pos[1], p.pos[2]]
		"spawn":
			if p.is_empty() or p.spawn.is_empty(): return ""
			if p.tut >= 0 and not admin: return "Finish the tutorial first."
			for q in s.parts: if q.tied(p) != "": return q.tied(p)
			var bed: Dictionary = s.waking(p)
			if bed.is_empty(): bed = p.spawn
			s.teleport(p, bed.b, bed.pos)
			return "Back at your spawn point."
		"gamemode":
			var q: Dictionary = me.call(1)
			if q.is_empty() or a.is_empty() or a[0] not in ["survival", "creative"]: return "Use /gamemode survival|creative [player]"
			q.mode = a[0]
			q.fly = q.mode == "creative"
			q.stat_dirty = true
			s.send(q, "fly", q.fly)
			return "%s is now in %s mode." % [q.name, q.mode]
		"fly":
			var q: Dictionary = me.call(0)
			if q.is_empty(): return "Player not found."
			q.fly = not q.fly
			s.send(q, "fly", q.fly)
			return "Flying is %s for %s." % ["on" if q.fly else "off", q.name]
		"give":
			var q: Dictionary = me.call(0) if a.size() >= 2 else {}
			if q.is_empty() or not Data.items.has(a[1]): return "Use /give <player> <item> [count]. Item names look like iron_pickaxe."
			var n := clampi(int(a[2]) if a.size() > 2 else 1, 1, 3564)
			s.give(q, a[1], n)
			return "Gave %d %s to %s." % [n, Data.item_name(a[1]), q.name]
		"tp":
			if p.is_empty(): return "Only in the game."
			for q in s.parts: if q.tied(p) != "": return q.tied(p)
			if a.size() == 1 and Data.planet_index.has(a[0]):
				var b: int = Data.planet_index[a[0]]
				if a[0] == "meridian": s.station.move(p, Station.spawn(), Station.data().spawn.yaw)
				elif Space.belt(b): s.teleport(p, b, s.part("rocks").top(b, [2048.0, 128.0, 2048.0]))
				else:
					var c: PackedInt32Array = Data.sites[a[0]]
					var x := float(c[0]) + 30 if c.size() else 1000.0
					var z = float(c[1]) if c.size() else Data.planets[b].depth / 2.0
					s.teleport(p, b, [x, s.ground(b, x, z), z])
				return "Welcome to %s." % Data.planets[b].name
			if a.size() == 3 and Data.planet_index.has(a[0]) and a[0] != "meridian":
				var b: int = Data.planet_index[a[0]]
				var x := fposmod(float(a[1]), Data.planets[b].width)
				var z := clampf(float(a[2]), 0, Data.planets[b].depth - 1)
				s.teleport(p, b, [x, s.ground(b, x, z), z])
				return "Welcome to %s." % Data.planets[b].name
			if a.size() == 3 and p.b >= 0:
				for i in 3: if a[i].begins_with("~"): a[i] = str(p.pos[i] + float(a[i].substr(1)))
				s.teleport(p, p.b, [fposmod(float(a[0]), Data.planets[p.b].width), clampf(float(a[1]), 1, 5000), clampf(float(a[2]), 0, Data.planets[p.b].depth - 1)])
				return "Teleported."
			var q: Dictionary = me.call(0) if a.size() == 1 else {}
			if q.is_empty(): return "Use /tp <player>, /tp <x> <y> <z> or /tp <planet>"
			if q.b < 0: return "%s is in space." % q.name
			s.teleport(p, q.b, q.pos)
			return "Teleported to %s." % q.name
		"bring":
			var q: Dictionary = me.call(0) if a.size() == 1 else {}
			if q.is_empty() or p.is_empty() or p.b < 0: return "Player not found."
			for r in s.parts: if r.tied(q) != "": return "%s can't come now." % q.name
			s.teleport(q, p.b, p.pos)
			return "Brought %s here." % q.name
		"time":
			if a.is_empty(): return "Use /time day, noon, night or an hour from 0 to 24"
			var h: float = {"day": 8.0, "noon": 12.0, "night": 22.0}.get(a[0], float(a[0]))
			var pl: Dictionary = Data.planets[p.b] if p and p.b >= 0 else Data.planets[0]
			var x: float = p.pos[0] if p and p.b >= 0 else 0.0
			s.time += fposmod(h / 24.0 - Space.local_time(pl, x, s.time), 1.0) * float(pl.day_minutes) * 60.0
			s.broadcast("time", s.time)
			return "Time set to %02d:%02d here." % [int(h), int(fmod(h, 1.0) * 60)]
		"shoot":
			if p.is_empty() or a.is_empty() or Arms.shot(a[0]).is_empty(): return "Use /shoot <kind>, such as arrow, bolt or grenade"
			var dir := Arms.toward(p.yaw, p.pitch)
			s.part("combat").shoot(p.b, [p.pos[0] + dir.x * 0.4, p.pos[1] + Game.EYE + dir.y * 0.4, p.pos[2] + dir.z * 0.4], dir * float(Arms.shot(a[0]).speed), a[0], {"player": p.id})
			return ""
		"grow":
			if p.is_empty() or p.b < 0: return "Only in the game."
			for q in s.parts: if q.has_method("hurry"): return "%d plants grew." % q.hurry(p.b, p.pos[0], p.pos[2], clampf(float(a[0]) if a else 16.0, 1, 64))
			return ""
		"flyby":
			if p.is_empty(): return "Only in the game."
			var cast: String = s.part("traffic").send_by(p, a[0] if a else "")
			return "Here they come: %s." % cast if cast else "No ship can pass by here."
		"drift":
			if a.is_empty() or not Space.belt(Data.planet_index.get(a[0], -1)): return "Use /drift <%s>" % "|".join(Data.belts.belts.map(func(q): return q.id))
			if s.players.values().any(func(q): return q.ready and q.b == Data.planet_index[a[0]]): return "Somebody is there."
			s.part("rocks").drift(a[0])
			return "%s has new rocks." % Data.planets[Data.planet_index[a[0]]].name
		"weather":
			if a.is_empty() or (a[0] != "auto" and not Weather.KINDS.has(a[0])): return "Use /weather clear, rain, storm, snow, dust, fog or auto"
			s.set_sky("" if a[0] == "auto" else a[0])
			return "The weather follows its own course again." if a[0] == "auto" else "Weather set to %s for ten minutes." % a[0]
		"heal":
			var q: Dictionary = me.call(0)
			if q.is_empty(): return "Player not found."
			q.hp = 20.0; q.food = 20.0; q.air = 1.0; q.stat_dirty = true
			return "Healed %s." % q.name
		"credits":
			var q: Dictionary = me.call(0) if a.size() == 2 else {}
			if q.is_empty() or int(a[1]) <= 0: return "Use /credits <player> <amount>"
			s.pay("admin", q.id, int(a[1]), "given by admin")
			return "Gave %d credits to %s." % [int(a[1]), q.name]
		"shop":
			if p.is_empty() or p.b < 0 or a.is_empty() or Trade.shop(a[0]).is_empty(): return "Use /shop <%s>" % "|".join(Trade.data().shops.map(func(q): return q.id))
			s.part("trade").open(p, a[0], [p.b] + p.pos, "", a[1] if a.size() > 1 else "")
			return "Open."
		"setblock", "fill":
			var n := 3 if cmd == "setblock" else 6
			if p.is_empty() or p.b < 0 or a.size() != n + 1 or not Data.block_id.has(a[n]): return "Use /%s %s" % [cmd, HELP[cmd][0]]
			var v := []
			for i in n: v.append(int(a[i]) if not a[i].begins_with("~") else int(floor(p.pos[i % 3])) + int(a[i].substr(1)))
			var lo := Vector3i(v[0], v[1], v[2])
			var hi := lo
			if n == 6:
				hi = Vector3i(maxi(v[0], v[3]), maxi(v[1], v[4]), maxi(v[2], v[5]))
				lo = Vector3i(mini(v[0], v[3]), mini(v[1], v[4]), mini(v[2], v[5]))
			var size := hi - lo + Vector3i.ONE
			if size.x * size.y * size.z > 20000: return "That is more than 20,000 blocks."
			var w: GlobeWorld = s.world(p.b)
			var id := Data.bid(a[n])
			var ch := PackedInt32Array()
			for x in range(lo.x, hi.x + 1):
				for z in range(lo.z, hi.z + 1):
					w.ensure(x >> 5, z >> 5)
					for y in range(maxi(1, lo.y), mini(255, hi.y) + 1):
						if not w.set_block(x, y, z, id): continue
						ch.append_array(PackedInt32Array([x, y, z, id]))
						for q in s.parts: q.changed(p.b, x, y, z, id)
					s.lights.changed(p.b, x, z, id)
			s.send_blocks(p.b, ch)
			return "Changed %d blocks." % (ch.size() / 4)
		"tutorial":
			var q: Dictionary = me.call(1)
			if q.is_empty() or a.is_empty(): return "Use /tutorial skip|restart [player]"
			if a[0] == "skip" and q.tut >= 0: s.part("tutorial").finished(q)
			q.tut = -1 if a[0] == "skip" else 0
			q.tut_n = 0
			q.dirty = true
			s.tut_push(q)
			return "Done."
		"op", "deop":
			var q: Dictionary = me.call(0) if a.size() == 1 else {}
			if q.is_empty(): return "Player not found."
			if not s.dev: return "With launcher sign-in, admins are set on the account."
			q.role = "admin" if cmd == "op" else "player"
			q.dirty = true
			s.send(q, "role", q.role)
			return "%s is now %s." % [q.name, "an admin" if cmd == "op" else "a player"]
		"kick", "ban":
			var q: Dictionary = me.call(0) if a.size() >= 1 else {}
			if q.is_empty(): return "Player not found."
			var why := " ".join(a.slice(1)) if a.size() > 1 else "No reason given"
			if cmd == "ban": s.store.db.query("INSERT OR REPLACE INTO bans VALUES(?,?,?,?)", [q.id, q.name, why, int(Time.get_unix_time_from_system())])
			s.refuse(q, ("You are banned: " if cmd == "ban" else "You were removed: ") + why)
			return "Done."
		"unban":
			if a.is_empty(): return "Use /unban <name>"
			s.store.db.query("DELETE FROM bans WHERE lower(name)=lower(?) OR id=?", [a[0], a[0]])
			return "Done."
		"say":
			s.announce("Server: " + " ".join(a), "#ffd27a")
			return ""
		"loot":
			var q: Dictionary = me.call(1)
			if q.is_empty() or a.is_empty() or a[0] != "reset": return "Use /loot reset [player]"
			return "%d loot chests are new again for %s." % [s.loot.reset(q), q.name]
		"save":
			s.save_all(true)
			return "Saved."
		"backup":
			if s.managed: return "Type backup in the server window. It copies the accounts too."
			s.save_all(true)
			var path: String = s.store.backup("manual")
			return "Backup written and checked: " + path if path != "" else "The backup failed. Is the disk full?"
		"status":
			var out := ["%d players, %.0f updates per second%s" % [s.by_id.size(), Engine.get_frames_per_second(), _memory()]]
			for b in s.worlds.size():
				if s.worlds[b]:
					var st: Dictionary = s.worlds[b].stats()
					out.append("%s: %d columns, %.1f MB, %d animals, %d water updates" % [Data.planets[b].name, st.columns, st.block_mb, s.beasts[b].size(), st.fluid])
			return "\n".join(out)
		"cost": return Meter.text()
		"idle":
			var i: ServerPart = s.part("idle")
			if a.size() > 0:
				if a[0] not in ["off", "usual"] and (not a[0].is_valid_float() or float(a[0]) < 2.0 or float(a[0]) > 1440.0): return "Use /idle <2 to 1440 minutes>, /idle off or /idle usual"
				i.set_minutes({"off": 0.0, "usual": -1.0}.get(a[0], float(a[0])))
			return "Whoever does nothing is let go after %s minutes." % snappedf(i.minutes(), 0.1) if i.minutes() > 0 else "Nobody is let go for doing nothing."
		"enemies":
			var c: ServerPart = s.part("creatures")
			if a.is_empty(): return "Enemies are set to %s." % c.mode
			return "Enemies are set to %s." % a[0] if c.set_mode(a[0]) else "Use /enemies off|calm|normal|fierce"
		"summon":
			if p.is_empty() or p.b < 0: return "Only on a world."
			if a.is_empty() or not Data.animal_by_id.has(a[0]): return "Use /summon <creature> [count]. Names look like %s." % ", ".join(Data.animals.filter(func(k): return k.temper != "shy").slice(-8).map(func(k): return k.id))
			return "Here: %d of %s." % [s.part("creatures").summon(p, a[0], clampi(int(a[1]) if a.size() > 1 else 1, 1, 12)), Data.animal_by_id[a[0]].name]
		"fish":
			if a.is_empty() or not Fishes.by_id.has(a[0]): return "One of: " + ", ".join(Fishes.by_id.keys())
			s.part("fish").wish = a[0]
			for l in s.part("fish").lines.values(): if not l.told: l.at = s.time + 1.0
			return ""
		"treasure":
			if p.is_empty(): return "Only in the game."
			return "" if s.part("treasure").draw(p) else "No room for another map, or no land near here."
		"event":
			if p.is_empty(): return "Only in the game."
			return "" if s.part("events").happen(p, a[0] if a else "", int(a[1]) if a.size() > 1 else -1) else "Nothing can happen here."
		"call":
			if p.is_empty(): return "Only in the game."
			return "" if s.part("calls").call_for(p, a[0] if a else "", int(a[1]) if a.size() > 1 else -1) else "Nobody calls from around here."
		"job":
			return "Only in the game." if p.is_empty() else s.part("jobs").admin(p, a)
		"calm":
			if p.is_empty(): return ""
			var n: int = s.part("creatures").clear(p)
			return "One enemy is gone." if n == 1 else "%d enemies are gone." % n
		"unclaim":
			if p.is_empty() or p.b < 0: return ""
			s.nations.free_at(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])))
			return "Land freed."
		"history":
			var out := []
			for r in s.store.db.query("SELECT text FROM history ORDER BY n DESC LIMIT 15"): out.append(r.text)
			return "\n".join(out)
		"stop":
			s.stop.call_deferred()
			return "Stopping."
	return ""

## Released builds do not count their own memory, so ask the system where it says (Linux, where servers run).
func _memory() -> String:
	for l in FileAccess.get_file_as_string("/proc/self/status").split("\n") if FileAccess.file_exists("/proc/self/status") else PackedStringArray():
		if l.begins_with("VmRSS:"): return ", memory %d MB" % (int(l.substr(6)) / 1024)
	return ""
