class_name GamesTest
extends RefCounted
## Checks of the group games that need no server, run with `-- --selftest games`.

static func run(ok: Callable) -> void:
	for g in Games.all():
		var there: bool = ["name", "tag", "text", "how", "color", "min", "max", "options", "stakes", "split", "reward"].all(func(k): return g.has(k))
		ok.call("%s has everything a game needs" % g.id, there and ResourceLoader.exists("res://scripts/server/round_%s.gd" % g.id) and ResourceLoader.exists("res://scripts/client/game_%s.gd" % g.id))
		var u := Games.usual(g)
		ok.call("%s: its options can be chosen" % g.id, u.keys().all(func(k): return Games.may(g, k, u[k])) and not Games.may(g, "nonsense", 1))
	shares(ok)
	orbit(ok)

static func shares(ok: Callable) -> void:
	var bad := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 400:
		var ranks := []
		for k in rng.randi_range(1, 10): ranks.append({"id": "p%d" % k, "place": rng.randi_range(1, 5)})
		var pot := rng.randi_range(1, 5000)
		var s := Games.shares(pot, [[1.0], [0.6, 0.3, 0.1], [0.7, 0.3]][i % 3], ranks)
		if s.values().reduce(func(a, b): return a + b, 0) != pot or s.values().any(func(n): return n < 0): bad += 1
	ok.call("every pot is paid out to the last credit", bad == 0, "%d wrong" % bad)
	ok.call("winners who share a place share the pot", Games.shares(100, [1.0], [{"id": "a", "place": 1}, {"id": "b", "place": 1}, {"id": "c", "place": 3}]) == {"a": 50, "b": 50})

static func orbit(ok: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stuck := 0
	var lost := 0
	var wrong := 0
	var moves := 0
	var all := Orbit.full().size()
	for game in 300:
		var o := Orbit.new()
		o.stack = game % 2 == 0
		var many := 2 + game % 5
		o.deal(many, game % many, rng)
		var won := false
		for t in 2000:
			moves += 1
			var i := o.turn
			var m := o.think()
			if o.hands[i].size() == 2 and rng.randf() < 0.6: o.call_last(i)
			var ev: Array = o.play(m[0], m[1]) if m[0] >= 0 else (o.draw() if o.drew < 0 else o.pass_on())
			if ev.is_empty(): wrong += 1
			if o.bare >= 0 and rng.randf() < 0.3: o.catch((o.bare + 1) % many)
			if t == 30 and many > 2 and game % 7 == 0: o.leaves(o.turn)
			if o.out.has(o.turn): wrong += 1
			var n := o.deck.size() + o.pile.size()
			for h in o.hands: n += h.size()
			if n != all: lost += 1
			if ev.any(func(e): return e[0] == "win"):
				won = true
				break
		if not won: stuck += 1
	ok.call("Orbit: 300 games come to an end", stuck == 0, "%d didn't, %d moves each" % [stuck, moves / 300])
	ok.call("Orbit: no card is ever lost or doubled", lost == 0, str(lost))
	ok.call("Orbit: every move of the crew is allowed", wrong == 0, str(wrong))
	var o := Orbit.new()
	o.deal(3, 0, rng)
	o.pile = [0 * 16 + 5]
	o.world = 0
	o.hands[0] = [16 + 5, 32 + 7, 3, 4 * 16 + Orbit.WORMHOLE, 40]
	ok.call("Orbit: same number, same world and the Wormhole fit, others don't", o.fits(21) and not o.fits(39) and o.fits(3) and o.fits(78))
	ok.call("Orbit: nobody plays a card they don't have", o.play(6).is_empty() and o.play(39).is_empty())
