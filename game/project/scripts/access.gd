class_name Access
extends RefCounted
## Who may do what where. The one place that answers it, for blocks, chests, doors, turrets, shops and bounties.
## CONTRACTS.md section 11 is the description for other features.
##
## Every piece of land has a holder: a nation or a person. The holder sees everybody else as one of seven
## standings, and decides which standing each kind of action needs. A feature never looks at roles, visas or
## friends itself: it asks may(), standing() or threat().

enum {HOSTILE, STRANGER, GUEST, ALLY, MEMBER, OFFICER, OWNER}
const NAMES := ["Enemy", "Stranger", "Guest", "Ally", "Citizen", "Officer", "Owner"]
const WHAT := ["build", "open", "use", "enter"] ## place and break blocks; look into chests and furnaces; doors, beds, benches, switches; be there
const BORDERS := ["Open", "Watched", "Visa needed", "Restricted"] ## the setting "border" of a holder
const ENTER := [STRANGER, STRANGER, GUEST, ALLY] ## the standing that each border asks of somebody who walks in
## What an action needs where the holder has not decided otherwise ("perm" in a nation or in a person's plot settings).
const NEED := {"n": {"build": MEMBER, "open": MEMBER, "use": STRANGER}, "p": {"build": ALLY, "open": ALLY, "use": STRANGER}}
const CHOICES := {"build": [ALLY, MEMBER, OFFICER, OWNER], "open": [GUEST, ALLY, MEMBER, OFFICER, OWNER], "use": [STRANGER, GUEST, ALLY, MEMBER]}

# ------------------------------------------------------------------ rules, the same on the server and in every game
## How the holder sees somebody. `rec` is the nation (owner "n:...") or the plot settings of a person ("p:...").
## nation: the nation of that somebody, friend: are they a friend of the person who holds the plot, now: unix seconds.
static func rank(o: String, rec: Dictionary, pid: String, nation: String, friend: bool, now: int) -> int:
	if o.begins_with("n:"):
		var m: Dictionary = rec.get("members", {})
		if m.has(pid): return [MEMBER, OFFICER, OWNER][maxi(0, Nations.ROLES.find(m[pid].role))]
		if rec.get("banned", {}).has(pid): return HOSTILE
		if rec.get("envoys", {}).has(pid): return ALLY
		var rel: String = rec.get("relations", {}).get(nation, "neutral") if nation != "" else "neutral"
		if rel == "allied": return ALLY
		if rel == "embargo": return STRANGER # their visas rest
		if rel == "friendly": return GUEST
		var v: Dictionary = rec.get("visas", {}).get(pid, {})
		return GUEST if not v.is_empty() and (int(v.get("until", 0)) == 0 or int(v.until) > now) else STRANGER
	if o.substr(2) == pid: return OWNER
	if rec.get("banned", {}).has(pid): return HOSTILE
	if rec.get("trust", {}).has(pid) or (friend and rec.get("friends", false)): return ALLY
	return STRANGER

## The standing that this action needs on land of this holder.
static func need(o: String, rec: Dictionary, what: String) -> int:
	if what == "enter": return ENTER[clampi(int(rec.get("border", 0)), 0, 3)]
	return int(rec.get("perm", {}).get(what, NEED[o[0]][what]))

## 0: fine. 1: may not be here, tell them and the holder. 2: defenses may answer.
static func danger(st: int, rec: Dictionary, o: String) -> int:
	if st == HOSTILE: return 2
	if st >= need(o, rec, "enter"): return 0
	return 2 if rec.get("armed", false) else 1

# ------------------------------------------------------------------ the server
var s ## the server
var angry := {} ## owner -> {player id: until, in ms}: people who attacked there. Never saved.

func _init(server) -> void: s = server

func _free(p: Dictionary) -> bool: return p.mode == "creative" and p.role == "admin"
func rec(o: String) -> Dictionary: return s.nations.all.get(o.substr(2), {}) if o.begins_with("n:") else s.nations.homes.get(o.substr(2), {})

## The holder of the land under a block: "" for free land, "n:<nation id>" or "p:<player id>".
func holder(b: int, x: int, z: int) -> String: return s.nations.plots.owner(b, x, z)

## How a holder sees this player, Access.HOSTILE to Access.OWNER.
func standing_with(p: Dictionary, o: String) -> int:
	var r := rec(o)
	var st := rank(o, r, p.id, p.nation, o[0] == "p" and r.get("friends", false) and s.friends.ok(o.substr(2), p.id), int(Time.get_unix_time_from_system()))
	if st < MEMBER and angry.has(o) and angry[o].get(p.id, 0) > Time.get_ticks_msec(): return HOSTILE
	return st

## How the holder of this land sees this player. On free land everybody is OWNER.
func standing(p: Dictionary, b: int, x: int, z: int) -> int:
	var o: String = s.nations.plots.owner(b, x, z)
	return OWNER if o == "" else standing_with(p, o)

## May this player do this here? what: "build", "open", "use" or "enter". Says nothing to the player.
## Free land allows everything; what protects places, crash sites and the station is s.may_place() and s.may_break().
func may(p: Dictionary, what: String, b: int, x: int, z: int) -> bool:
	var o: String = s.nations.plots.owner(b, x, z)
	if o == "" or _free(p): return true
	return standing_with(p, o) >= need(o, rec(o), what)

## May this player look into the chest, furnace or other box at this block? Asks the land, and the lock if it has one.
## A lock counts and not the land: a private chest stays private on the land of a nation.
func may_open(p: Dictionary, b: int, x: int, y: int, z: int) -> bool:
	var box := _box(b, x, y, z)
	return opens(p, box) if box.has("lock") else may(p, "open", b, x, z)

## Does this lock open for them? The box carries "lock" ("me", "friends", "nation" or "key"), "owner", "by" (their
## name), and "nation" or "number".
func opens(p: Dictionary, box: Dictionary) -> bool:
	if _free(p): return true
	match box.lock:
		"nation": return p.nation == box.nation if s.nations.all.has(box.nation) else p.id == box.owner
		"key": return p.inv.any(func(i): return i != null and i[0] == "chest_key" and i[2] == box.number)
	return trusts(box.owner, p, box.lock)

## May they take this box away? Land comes first, this is only about the lock. An empty one goes like any other block.
func may_take(p: Dictionary, b: int, x: int, y: int, z: int) -> bool:
	var box := _box(b, x, y, z)
	if not box.has("lock") or _free(p) or box.slots.all(func(i): return i == null): return true
	if box.lock == "nation" and s.nations.all.has(box.nation):
		if p.nation == box.nation: return s.nations.rank(p) >= 1
	elif p.id == box.owner: return true
	# somebody left and their chest still stands on this land: whoever runs the land may clear it away
	var o: String = s.nations.plots.owner(b, x, z)
	if o == "" or standing_with(p, o) < OFFICER: return false
	if box.lock == "nation": return o != "n:" + box.nation
	return rank(o, rec(o), box.owner, s.nations.member.get(box.owner, ""), o[0] == "p" and rec(o).get("friends", false) and s.friends.ok(o.substr(2), box.owner), int(Time.get_unix_time_from_system())) < need(o, rec(o), "build")

func _box(b: int, x: int, y: int, z: int) -> Dictionary: return s.boxes.get("%d:%d:%d:%d" % [b, posmod(x, Data.planets[b].width), y, z], {})
static func lock_says(box: Dictionary) -> String: ## who a lock opens for, in words
	match box.get("lock", ""):
		"me": return "Only %s can open it." % box.by
		"friends": return "%s and friends of theirs can open it." % box.by
		"nation": return "People of %s can open it." % box.get("nation_name", "one nation")
		"key": return "Opens with key number %d." % box.number
	return ""

## For turrets, detectors and alarms. 0: leave them alone. 1: they may not be here, warn and report.
## 2: an enemy of the holder, or somebody without leave on land with active defense.
func threat(p: Dictionary, b: int, x: int, z: int) -> int:
	var o: String = s.nations.plots.owner(b, x, z)
	if o == "" or _free(p): return 0
	return danger(standing_with(p, o), rec(o), o)

## Somebody attacked people or things on this land: its holder sees them as an enemy for a while.
func provoke(p: Dictionary, b: int, x: int, z: int, seconds := 120.0) -> void:
	var o: String = s.nations.plots.owner(b, x, z)
	if o != "" and standing_with(p, o) < MEMBER: angry.get_or_add(o, {})[p.id] = Time.get_ticks_msec() + int(seconds * 1000)

## Things that belong to a person, wherever they stand (a locked chest, a pad, a stall, a turret): does their
## owner let this player at it? level: "me", "friends" (and me) or "nation" (people of my nation, and me).
func trusts(owner_id: String, p: Dictionary, level: String) -> bool:
	if owner_id == p.id or _free(p): return true
	match level:
		"friends": return s.friends.ok(owner_id, p.id)
		"nation": return p.nation != "" and s.nations.member.get(owner_id, "") == p.nation
	return false

## Are these two on the same side: the same person, friends, or of one nation?
func together(a: String, b: String) -> bool:
	if a == b or s.friends.ok(a, b): return true
	var n: String = s.nations.member.get(a, "")
	return n != "" and n == s.nations.member.get(b, "")

## What to call the holder: "Auria", "Ben's land", or "" for free land.
func title(o: String) -> String:
	return label(o, rec(o))
static func label(o: String, r: Dictionary) -> String:
	if o == "": return ""
	return r.get("name", "somebody") if o[0] == "n" else "%s's land" % r.get("name", "somebody")
## Who the land belongs to, for a sentence: "Auria", "Ben", "nobody".
func who(o: String) -> String: return rec(o).get("name", "somebody") if o != "" else "nobody"
