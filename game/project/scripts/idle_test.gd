class_name IdleTest
extends RefCounted
## When somebody who does nothing is asked, let go, or kept: part_idle.gd with a server that is only pretended.

class Fake extends ServerPart: ## stands for a feature that has this player in the middle of something
	var says := {}
	func midway(_p: Dictionary) -> Dictionary: return says
class Peers extends RefCounted:
	func get_peers() -> Array: return []
class Aloft_ extends RefCounted:
	func flying(ship: Dictionary) -> bool: return ship.pos[1] > 100.0
class Yard extends RefCounted:
	var aloft := Aloft_.new()
class Things extends RefCounted:
	func things(_k: String) -> Dictionary: return {}
class Stub extends RefCounted:
	var players := {}
	var ships := {}
	var parts := []
	var yard := Yard.new()
	var store := Things.new()
	var multiplayer := Peers.new()
	var until_empty := false
	var time := 1000.0
	var sent := [] ## [peer, kind, data]
	var gone := []
	func send(p: Dictionary, k: String, d: Variant = null) -> void: sent.append([p.peer, k, d])
	func say(_t: String) -> void: pass
	func mark(_k: String, _i: String) -> void: pass
	func get_tree() -> SceneTree: return Engine.get_main_loop()
	func _on_leave(peer: int) -> void:
		gone.append(peer)
		for q in parts: q.left(players[peer])
		players.erase(peer)
	func last(k: String) -> Variant:
		for i in range(sent.size() - 1, -1, -1): if sent[i][1] == k: return sent[i][2]
		return null

static func run(ok: Callable) -> void:
	var s := Stub.new()
	var part: ServerPart = load("res://scripts/server/part_idle.gd").new()
	var job := Fake.new()
	part.s = s
	s.parts = [part, job]
	part.start()
	part.times = {"minutes": 15.0, "looking_on_minutes": 45.0, "warn_seconds": 60.0, "stay_minutes": 60.0}
	var p := {}
	var add := func(peer: int) -> Dictionary:
		var q := {"peer": peer, "name": "P%d" % peer, "ready": true, "veh": "", "awake": 0}
		s.players[peer] = q
		part.joined(q)
		return q
	var still := func(q: Dictionary, minutes: float) -> void: # nothing was heard from them for so long
		q.awake = Time.get_ticks_msec() - int(minutes * 60000.0)
		part.slow(0.5)
	var later := func(sec: float) -> void: # the question has been on the screen for so long
		for a in part.asked.values(): a.since -= int(sec * 1000)
		part.slow(0.5)
	p = add.call(1)
	still.call(p, 13.9)
	ok.call("nobody is bothered before their time", s.sent.is_empty())
	still.call(p, 14.1)
	ok.call("then they are asked, with a minute to answer", s.last("idle") != null and absf(s.last("idle").left - 60.0) < 1.0 and s.gone.is_empty())
	var n: int = s.sent.size()
	part.slow(0.5)
	ok.call("once", s.sent.size() == n)
	still.call(p, 0.0)
	ok.call("a sign of life takes the question away", s.last("idle").is_empty() and part.asked.is_empty())
	job.says = {"text": "Your shift ends."}
	still.call(p, 15.0)
	ok.call("the question says what they are in the middle of", s.last("idle").text == "Your shift ends." and s.gone.is_empty())
	later.call(61)
	ok.call("no answer: they leave, and read what became of it", s.gone == [1] and "Your shift ends." in s.last("idle_out") and "15 minutes" in s.last("idle_out"), str(s.last("idle_out")))
	ok.call("nothing of them is left over", part.asked.is_empty() and part.spot.is_empty())
	# what others depend on goes on
	p = add.call(2)
	job.says = {"stay": "You are hunted."}
	still.call(p, 16.0)
	later.call(300)
	ok.call("nobody gets out of a hunt or a fight this way", s.gone == [1] and s.last("idle").stay == "You are hunted.")
	job.says = {}
	part.slow(0.5)
	ok.call("when it is over they get the whole minute", s.gone == [1] and s.last("idle").stay == "" and s.last("idle").left > 59.0)
	later.call(61)
	ok.call("and then they leave", s.gone == [1, 2])
	p = add.call(3)
	job.says = {"stay": "Something that never ends."}
	still.call(p, 76.0)
	later.call(61)
	ok.call("no reason counts for ever", s.gone == [1, 2, 3])
	# those who look on
	p = add.call(4)
	job.says = {"slow": true}
	still.call(p, 40.0)
	later.call(61)
	ok.call("whoever watches a game gets more time", s.gone.size() == 3 and part.asked.is_empty())
	still.call(p, 45.0)
	later.call(61)
	ok.call("but not all day", s.gone.size() == 4)
	job.says = {}
	p = add.call(5)
	p.veh = "s1"
	s.ships.s1 = {"b": -1, "pos": [0.0, 5000.0, 0.0], "pilot": 5, "crew": []}
	for i in 4:
		s.ships.s1.pos = [i * 100.0, 5000.0, 0.0]
		still.call(p, 20.0)
	ok.call("a ship on its way counts as looking on", part.asked.is_empty())
	for i in 2: still.call(p, 20.0)
	ok.call("one that only hangs there does not, and they hear that it waits", part.asked.has(5) and "back in your seat" in part.asked[5].text)
	still.call(p, 0.0)
	# settings
	part.set_minutes(0.0)
	still.call(p, 600.0)
	ok.call("an admin can switch it off", part.asked.is_empty() and s.gone.size() == 4)
	part.set_minutes(90.0)
	still.call(p, 88.0)
	ok.call("or give more time", part.asked.is_empty())
	still.call(p, 89.5)
	ok.call("as much as they said", part.asked.has(5))
	part.set_minutes(-1.0)
	s.until_empty = true
	still.call(p, 600.0)
	later.call(61)
	ok.call("nobody is sent out of the world on their own computer", s.gone.size() == 4 and part.asked.is_empty())
	s.until_empty = false
	still.call(p, 0.0)
	# everybody at once
	for i in range(10, 14): add.call(i).awake -= 16 * 60000
	part.slow(0.5)
	later.call(61)
	ok.call("they go one after the other, so saving never stops the server", s.gone.size() == 5)
	for i in 4: part.slow(0.5)
	ok.call("but all of them go", s.players.keys() == [5], str(s.players.keys()))
	# what the parts say
	var c: ServerPart = load("res://scripts/server/part_combat.gd").new()
	c.s = s
	ok.call("in a fight, and ten seconds later", c.midway({"fight": {"last_at": 995.0, "gave": -99.0}}).has("stay") and c.midway({"fight": {"last_at": 980.0, "gave": -99.0}}).is_empty() and c.midway({}).is_empty())
	var g: ServerPart = load("res://scripts/server/part_gear.gd").new()
	ok.call("under a glider", g.midway({"gear": "glider"}).has("stay") and g.midway({"gear": ""}).is_empty())
