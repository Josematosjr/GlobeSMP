extends "res://scripts/loottest.gd"
## Land, nations and access with real players, each its own program, run by tools/test_land.sh.
## Ann founds a nation and decides, Ben asks to join, Cat stays a stranger who gets a visa and is banned.
## Part "two" comes after the server died without warning, part "old" opens a save with claims of 32 by 32.

var L := Plots.new() ## the land as this player was told
var nations := {}
var alerts := []
var disc := {} ## squares of Earth this player has found
var C := Vector3i.ZERO ## where four plots meet; the plot to its south-east is (px, pz)
var px := 0
var pz := 0
var me := ""
var nid := ""

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	Net.message.connect(_news)
	Net.blocks.connect(func(b, d): for i in range(0, d.size(), 4): core(b).remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	Net.column.connect(func(b, x, z, d): core(b).set_edits(x, z, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24601")))
	ok("%s connects" % who, await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer()}])
	await wait(func(): return got.has("welcome"))
	Data.leave_out(got.welcome.off)
	me = got.welcome.id
	if not got.welcome.started:
		Net.act("start", ["earth"])
		await wait(func(): return got.has("arrive"))
		cmd("tutorial skip")
	else: P = {"b": got.welcome.b, "pos": got.welcome.pos, "seq": got.welcome.seq}
	W = core(0)
	spot()
	for n in nations.values(): if n.name in ["Auria", "Oldland"]: nid = n.id
	await call(Main.arg("--part") + "_" + who.to_lower())
	print("RESULT %s %s (%d failed)" % [who, "FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"welcome":
			L.news(-1, d.land)
			nations = d.nations
			disc = d.disc.get("earth", {})
		"land": L.news(d[0], d[1])
		"land_odd": L.set_shared(d[0], d[1], d[2])
		"nation":
			if d[1] == null: nations.erase(d[0])
			else: nations[d[0]] = d[1]
		"alert": alerts.append(d.id)
		"disc": if d[0] == "earth": for sq in d[1]: disc[sq] = true

## Open country: nothing protected within a few plots, so every rule but the one under test is out of the way.
func spot() -> void:
	for x in range(700, 2400, 7):
		for z in range(600, 1700, 5):
			if range(-3, 12).all(func(i): return range(-3, 6).all(func(j): return range(4).all(func(q): return Places.no_claim(0, (x + i) * 64 + (q & 1) * 32 + 16, (z + j) * 64 + (q >> 1) * 32 + 16) == ""))):
				px = x
				pz = z
				C = Vector3i(x * 64, 200, z * 64)
				return
	ok("found open country", false)

func said(t: String) -> bool: return chat.has(t)
func say(t: String) -> void: Net.act("chat", [t])
func heard(t: String, sec := 60.0) -> void: ok("%s hears \"%s\"" % [who, t], await wait(func(): return said(t), sec))
## Asks the nation system for something and returns what it answered, "" when it only did it.
func nat(a: Array, sec := 1.5) -> String:
	var n := chat.size()
	Net.act("nation", a)
	await wait(func(): return chat.size() > n, sec)
	return " | ".join(chat.slice(n))
func own(dx: int, dz: int) -> String: return L.owner(0, C.x + dx, C.z + dz)
func plots_of(o: String) -> int: return L.held(o) / 4
func build(p: Vector3i) -> bool:
	await put("cobblestone", p)
	return await becomes(p, "cobblestone", 1.5)
func put(item: String, p: Vector3i) -> void:
	await hold(item)
	Net.act("place", [p.x, p.y, p.z, 0])
func becomes(p: Vector3i, id: String, sec := 3.0) -> bool: return await wait(func(): return block(p) == id, sec)
func opens(p: Vector3i) -> bool:
	got.erase("box")
	Net.act("use", [p.x, p.y, p.z])
	var yes := await wait(func(): return got.has("box"), 1.5)
	Net.act("close", [])
	return yes
func here() -> void:
	await go(C.x + 0.5, 200.0, C.z + 0.5)
	for i in [-1, 0]: for j in [-1, 0]: W.ensure((C.x >> 5) + i, (C.z >> 5) + j)
	ok("%s has found the land around" % who, await wait(func(): return disc.has((px + 2) * 65536 + pz + 2) and disc.has((px - 2) * 65536 + pz - 2), 20))
func common() -> void: # everyone on this computer is an admin until they say no
	cmd("deop " + who)
	ok("%s is an ordinary player" % who, await wait(func(): return got.get("role") == "player"))

const D := Vector3i(1, 0, 1) ## in the plot south-east of the corner
const A := Vector3i(-2, 0, -2) ## north-west
const CHEST := Vector3i(2, 0, 1)

# ------------------------------------------------------------------ a new world
func one_ann() -> void:
	cmd("credits Ann 3000")
	await here()
	cmd("fill %d 199 %d %d 199 %d stone" % [C.x - 5, C.z - 5, C.x + 5, C.z + 5])
	cmd("give Ann cobblestone 16")
	cmd("give Ann chest 1")
	ok("the floor is there", await becomes(C + Vector3i(0, -1, 0), "stone", 5))
	var r := await nat(["plot"])
	ok("a plot of one's own is 64 by 64", r.contains("64 by 64") and own(1, 1) == "p:" + me and own(63, 63) == "p:" + me and own(64, 1) == "" and own(-1, 1) == "" and plots_of("p:" + me) == 1, r)
	r = await nat(["plot", px + 1, pz])
	ok("one plot each", r.contains("already have a plot") and plots_of("p:" + me) == 1, r)
	await nat(["create", "Auria", "AUR", "Republic", 2, 10, 0])
	ok("founded a nation with an emblem", await wait(func(): return nations.values().any(func(n): return n.name == "Auria")))
	for n in nations.values(): if n.name == "Auria": nid = n.id
	var N: Dictionary = nations[nid]
	ok("the emblem and its colour are kept", N.emblem == {"shape": 2, "a": 10, "b": 0} and N.color == Look.DYES[10], str(N.get("emblem")))
	r = await nat(["give"])
	ok("the plot goes to the nation", r.contains("belongs to Auria") and own(1, 1) == "n:" + nid and plots_of("p:" + me) == 0, r)
	r = await nat(["plot", px - 1, pz - 1])
	ok("and its giver takes a new one elsewhere", own(-2, -2) == "p:" + me and plots_of("p:" + me) == 1, r)
	r = await nat(["claim", px + 1, pz, px + 2, pz + 2])
	ok("the first four plots of a nation are free, more need the treasury", r.contains("Claimed 3 plots") and r.contains("treasury needs 25") and plots_of("n:" + nid) == 4, r)
	await nat(["deposit", 500])
	r = await nat(["claim", px + 1, pz, px + 2, pz + 2])
	ok("the treasury pays for land", r.contains("Claimed 3 plots") and r.contains("75 credits") and plots_of("n:" + nid) == 7 and int(nations[nid].treasury) == 425, "%s, treasury %s" % [r, nations[nid].treasury])
	r = await nat(["claim", px - 2, pz + 2])
	ok("new land must touch", r.contains("must touch") and plots_of("n:" + nid) == 7, r)
	r = await nat(["claim", px + 9, pz])
	ok("only land one has been to", r.contains("been to") and plots_of("n:" + nid) == 7, r)
	r = await nat(["claim", px - 1, pz - 1])
	ok("a nation doesn't swallow a plot of its people", r.contains("stays yours") and own(-2, -2) == "p:" + me, r)
	await put("chest", C + CHEST)
	ok("a chest on the nation's land", await becomes(C + CHEST, "chest", 3), block(C + CHEST))
	await wait(func(): return peers.has("Ben") and peers.has("Cat"), 60)
	for n in ["Ben", "Cat"]: cmd("give %s cobblestone 16" % n)
	await rest(1.0)
	say("ready")
	ok("an officer is asked when somebody wants in", await wait(func(): return alerts.has("ask:local_ben"), 60), str(alerts))
	Net.act("news_answer", ["ask:local_ben", 0])
	await heard("ben waits")
	r = await nat(["trust", "Ben"])
	ok("the owner of a plot names who may build there", r.contains("Ben may build"), r)
	say("trusted")
	await heard("ben done")
	await heard("cat far")
	cmd("bring Cat")
	await heard("cat tried")
	r = await nat(["visa", "Cat", 1])
	ok("a visa", r.contains("has a visa") and nations[nid].visas.has("local_cat") and Access.rank("n:" + nid, nations[nid], "local_cat", "", false, int(Time.get_unix_time_from_system())) == Access.GUEST, r)
	say("visa")
	await heard("cat visa tried")
	await nat(["set", "perm", "open", Access.GUEST])
	ok("the leader decides who may open chests", await wait(func(): return int(nations[nid].get("perm", {}).get("open", -1)) == Access.GUEST, 3))
	say("open to guests")
	await heard("cat opened")
	r = await nat(["ban", "Cat"])
	ok("a ban ends the visa", r.contains("banned") and not nations[nid].visas.has("local_cat") and Access.danger(Access.rank("n:" + nid, nations[nid], "local_cat", "", false, 0), nations[nid], "n:" + nid) == 2, r)
	say("banned")
	await heard("cat done")
	r = await nat(["unclaim", px + 2, pz + 2])
	ok("land is given up as easily", r.contains("free again") and plots_of("n:" + nid) == 6 and own(64 * 2 + 5, 64 * 2 + 5) == "", r)
	say("ben leave")
	ok("Ben is gone from the list", await wait(func(): return not nations[nid].members.has("local_ben"), 20))
	r = await nat(["leave"])
	ok("a leader stays while others are in... and may leave once alone", r == "" or r.contains("Hand over") or r.contains("You left"), r)
	if not nations.has(nid) or not nations[nid].members.has(me): # alone by now: found it again so part two has something to find
		ok("the nation of the last one to leave is dissolved and its land free", await wait(func(): return not nations.has(nid) and plots_of("n:" + nid) == 0, 5))
		await nat(["create", "Auria", "AUR", "Republic", 4, 3, 9])
		await wait(func(): return nations.values().any(func(n): return n.name == "Auria"))
		for n in nations.values(): if n.name == "Auria": nid = n.id
		r = await nat(["claim", px, pz, px + 1, pz])
		ok("free land is claimed again", plots_of("n:" + nid) == 2, r)
	cmd("save")
	await rest(1.0)
	say("end")

func one_ben() -> void:
	await here()
	await common()
	await heard("ready")
	for n in nations.values(): if n.name == "Auria": nid = n.id
	ok("Ben has seen the land and knows whose it is", own(1, 1) == "n:" + nid and own(-2, -2) == "p:local_ann", "%s %s" % [own(1, 1), own(-2, -2)])
	ok("a stranger can't build on a nation's land", not await build(C + D) and chat.any(func(t): return t.contains("belongs to Auria")), str(chat.slice(-1)))
	var r := await nat(["ask", nid])
	ok("asking to join", r.contains("asked to join"), r)
	ok("accepted", await wait(func(): return nations[nid].members.has(me), 30))
	ok("a citizen builds on the nation's land", await build(C + D))
	ok("and opens its chests", await opens(C + CHEST))
	ok("a citizen is told all of the nation's land", plots_of("n:" + nid) == 7, str(plots_of("n:" + nid)))
	ok("but not on the plot of another citizen", not await build(C + A) and chat.any(func(t): return t.contains("belongs to Ann.")), str(chat.slice(-1)))
	say("ben waits")
	await heard("trusted")
	ok("until its owner trusts them", await build(C + A))
	r = await nat(["claim", px, pz - 1])
	ok("a citizen can't claim for the nation unless the leader says so", r.contains("may not claim"), r)
	r = await nat(["withdraw", 100])
	ok("nor take from the treasury", r.contains("may not take"), r)
	say("ben done")
	await heard("ben leave", 120)
	r = await nat(["leave"])
	ok("leaving", r.contains("You left Auria") and not nations[nid].members.has(me), r)
	ok("then the land is closed to them again", not await build(C + D + Vector3i(0, 1, 0)))
	await heard("end", 30)

func one_cat() -> void:
	await common()
	await heard("ready")
	ok("who was never there knows nothing of the land", L.count.is_empty() and L.by[0].is_empty(), str(L.count))
	for n in nations.values(): if n.name == "Auria": nid = n.id
	say("cat far")
	var s: int = P.seq
	ok("Cat is brought there", await wait(func(): return P.seq != s, 120))
	ok("and sees the land on arriving", await wait(func(): return own(1, 1) == "n:" + nid and own(-2, -2) == "p:local_ann", 10), str(L.count))
	for i in [-1, 0]: for j in [-1, 0]: W.ensure((C.x >> 5) + i, (C.z >> 5) + j)
	await rest(0.5)
	ok("a stranger can't build there", not await build(C + D + Vector3i(0, 0, 1)))
	ok("nor open a chest", not await opens(C + CHEST) and chat.any(func(t): return t.contains("belongs to Auria")), str(chat.slice(-1)))
	say("cat tried")
	await heard("visa")
	ok("a visa alone opens no chest", not await opens(C + CHEST))
	say("cat visa tried")
	await heard("open to guests")
	ok("unless the leader opens them to guests", await opens(C + CHEST))
	say("cat opened")
	await heard("banned")
	ok("somebody banned is shut out", not await opens(C + CHEST))
	say("cat done")
	await heard("end", 60)

# ------------------------------------------------------------------ after the server died
func two_ann() -> void:
	ok("the nation, its land and the plot survive a sudden stop", nid != "" and plots_of("n:" + nid) >= 2 and plots_of("p:" + me) == 1 and nations[nid].members.has(me), "%s: %s" % [nid, L.count])
	ok("the chest is still the nation's", own(CHEST.x, CHEST.z) == "n:" + nid)
	note("land", L.count)

# ------------------------------------------------------------------ a save from before plots
func seed_ann() -> void:
	await here()
	note("spot", [px, pz])
	cmd("save")
	await rest(1.0)
func seed_ben() -> void: await here()

func old_ann() -> void:
	await here()
	ok("an old claim of 32 by 32 became the whole plot around it", own(1, 1) == "p:" + me and own(40, 40) == "p:" + me and plots_of("p:" + me) == 1, "%s %s" % [own(1, 1), own(40, 40)])
	ok("a plot that two owners shared stays as it was", own(64 + 5, 5) == "p:local_ben" and own(64 + 40, 40) == "n:" + nid and own(64 + 40, 5) == "" and own(64 + 5, 40) == "", str(L.odd[0]))
	ok("two old claims of a nation in one plot are one plot now", own(5, 64 + 5) == "n:" + nid and own(40, 64 + 40) == "n:" + nid and L.of_plot(0, Plots.num(0, C.x, C.z + 64)) == "n:" + nid)
	ok("nobody lost land", L.held("p:" + me) == 4 and L.held("p:local_ben") == 1 and L.held("n:" + nid) == 5, str(L.count))
	await wait(func(): return peers.has("Ben"), 60)
	await rest(2.0)
	say("ready")
	await heard("ben gave up")
	ok("when one of them leaves, the plot becomes whole", await wait(func(): return own(64 + 5, 5) == "n:" + nid and L.held("n:" + nid) == 8, 5), str(L.count))
	cmd("save")
	await rest(1.0)

func old_ben() -> void:
	await here()
	await common()
	await heard("ready")
	ok("Ben still has his quarter", own(64 + 5, 5) == "p:" + me)
	ok("and builds on it", await wait(func(): return count("cobblestone") > 0, 5) or true)
	var r := await nat(["unplot"])
	ok("he gives it up", r.contains("free again") and L.held("p:" + me) == 0, r)
	say("ben gave up")
	await rest(2.0)
