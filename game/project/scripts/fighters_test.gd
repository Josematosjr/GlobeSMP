class_name FightersTest
extends CreatureTest
## Creatures with weapons, shields and grenades fight by the rules of players: `-- --selftest fighters --data <empty folder>`.

var c: ServerPart
var npc: Fighters
var id := 0
var q: Dictionary

static func run(host: Node, check: Callable) -> void:
	var t := FightersTest.new()
	t.ok = check
	t._make_kinds()
	t.s = Quiet.new()
	host.add_child(t.s)
	t.s.set_process(false)
	t.life = t.s.part("creatures")
	t.c = t.s.part("combat")
	t.npc = t.c.npc
	seed(7)
	t._floor()
	t._weapons()
	t.s.closing = true
	t.s.queue_free()

func wait(sec: float) -> void:
	for i in int(ceil(sec / 0.05)):
		s.time += 0.05
		life.clock += 0.05
		c.frame(0.05)
		if i % 5 == 0: c.step(0.25)

func arm(held: String, off := "", dz := -2.0) -> void: # the creature looks along +z, at the player
	if s.beasts.has(b): for i in s.beasts[b].keys(): life.remove(b, i)
	id = put("t_calm", 0.5, 0.5 + dz)
	beast(id).merge({"held": held, "off": off, "yaw": 0.0, "stun": 0.0}, true)
	life.clock += 10.0
	q.hp = 20.0
	q.pos = [X + 0.5, Y + 1.0, Z + 0.5]
	q.yaw = 0.0 # a player with yaw 0 looks along -z, at the creature
	q.erase("fight")
	c.ill.clear()
	s.sent.clear()
func chest() -> Array: return [q.pos[0], q.pos[1] + 1.1, q.pos[2]]

func _weapons() -> void:
	q = man(1)
	arm("iron_sword")
	var sec := npc.strike(b, id)
	ok.call("a sword of a creature: nothing yet while it swings", sec > 0.5 and q.hp == 20.0 and told("beast_move").size() == 1)
	ok.call("it can't begin another blow meanwhile", npc.strike(b, id) == 0.0)
	wait(0.6)
	ok.call("then it lands, softer than a player's", q.hp < 20.0 and q.hp > 14.0, "%.1f health left" % q.hp)
	arm("iron_sword", "", -9.0)
	npc.strike(b, id)
	wait(0.6)
	ok.call("not from nine blocks away", q.hp == 20.0)
	arm("iron_warhammer")
	q.inv[39] = ["titanium_shield", 1, 900]
	c.act(q, "combat_guard", [true])
	wait(0.6)
	npc.strike(b, id)
	wait(0.8)
	ok.call("a player's shield stops most of a hammer", q.hp > 17.0, "%.1f health left" % q.hp)
	c.act(q, "combat_guard", [false])
	arm("iron_sword")
	npc.strike(b, id)
	wait(0.25)
	c.act(q, "combat_guard", [true])
	wait(0.3)
	ok.call("a shield raised in time throws it back", q.hp == 20.0 and beast(id).stun > 0.0, "%.1f health, stunned %.1f s" % [q.hp, beast(id).stun])
	q.inv[39] = null
	arm("iron_sword", "iron_shield")
	var full: float = beast(id).hp
	npc.guard(b, id, true)
	var by := {"player": q.id}
	var e := {"beast": id, "a": beast(id), "size": Vector3(0.4, 1.8, 0.4)}
	var how: String = c.strike(b, e, 4.0, "fight", by, {"way": "melee", "pos": q.pos})
	ok.call("its own shield blocks from the front", how == "blocked" and full - beast(id).hp < 1.5, "%s, lost %.1f" % [how, full - beast(id).hp])
	var hp: float = beast(id).hp
	how = c.strike(b, e, 4.0, "fight", by, {"way": "melee", "pos": [q.pos[0], q.pos[1], q.pos[2] - 6.0]})
	ok.call("not from behind", how == "hit" and absf(hp - beast(id).hp - 4.0) < 0.1)
	beast(id).hp = full
	how = ""
	for i in 9: if how != "broken": how = c.strike(b, e, 5.0, "fight", by, {"way": "melee", "pos": q.pos, "breaks": 2.5})
	ok.call("a hammer breaks it, and it stands open", how == "broken" and beast(id).get("stun", 0.0) > 0.0 and npc.strike(b, id) == 0.0)
	for w_ in ["blaster", "long_blaster", "heavy_blaster", "bow"]:
		arm(w_, "", -16.0)
		sec = npc.shoot(b, id, chest(), Vector3.ZERO, 1.0)
		wait(maxf(sec, 1.4))
		var one_hit: float = 20.0 - q.hp
		ok.call("%s: a careful shot hits at 16 blocks" % w_, one_hit > 1.0 and one_hit < 11.0, "%.1f damage" % one_hit)
	arm("blaster", "", -16.0)
	var shots := 0
	var filled := false
	for i in 40:
		sec = npc.shoot(b, id, chest())
		filled = sec > 1.0
		if filled: break
		shots += 1
		wait(sec)
	ok.call("its blaster runs empty and is filled", filled and shots == int(Data.item("blaster").clip), "%d shots" % shots)
	arm("blaster", "", -16.0)
	q.pos[0] += 0.0
	npc.shoot(b, id, [q.pos[0] + 6.0, q.pos[1] + 1.1, q.pos[2]], Vector3.ZERO, 1.0)
	wait(1.0)
	ok.call("whoever steps aside is missed", q.hp == 20.0)
	for w_ in ["throwing_knife", "throwing_axe", "throwing_spear"]:
		arm("iron_sword", "", -10.0)
		npc.throw(b, id, chest(), w_)
		wait(1.6)
		ok.call("%s: thrown and hits at 10 blocks" % w_, q.hp < 20.0, "%.1f health left" % q.hp)
	arm("iron_sword", "", -12.0)
	npc.throw(b, id, [q.pos[0], q.pos[1], q.pos[2]], "grenade")
	wait(3.0)
	ok.call("a grenade comes down near and bursts", told("boom").size() == 1 and q.hp < 20.0, "%.1f health left" % q.hp)
	ok.call("the thrower is not hurt by it", beast(id).hp == beast(id).full)
	arm("iron_sword", "", -12.0)
	npc.throw(b, id, [q.pos[0], q.pos[1], q.pos[2] - 5.0], "smoke_bomb")
	wait(2.4)
	ok.call("smoke hides one from the other", c.hidden(b, [beast(id).x, beast(id).y + 1.5, beast(id).z], chest()))
	c.shots.smoke.clear()
	arm("iron_sword")
	ok.call("it steps aside, and nothing hits it then", npc.dodge(b, id) > 0.0 and c.strike(b, {"beast": id, "a": beast(id), "size": Vector3(0.4, 1.8, 0.4)}, 4.0, "fight", by, {"way": "melee", "pos": q.pos}) == "dodged")
	wait(0.6)
	npc.dodge(b, id)
	wait(0.6)
	npc.dodge(b, id)
	wait(0.6)
	ok.call("only as long as its strength lasts", npc.dodge(b, id) == 0.0)
	arm("iron_sword")
	npc.strike(b, id)
	life.remove(b, id)
	wait(0.6)
	ok.call("a blow ends with its fighter", q.hp == 20.0 and npc.due.is_empty())
	ok.call("every weapon knows its distance", ["iron_sword", "bow", "blaster", "long_blaster", "heavy_blaster", "grenade", "throwing_axe"].all(func(i): return Fighters.span(Data.item(i)).y > Fighters.span(Data.item(i)).x + 1.5))
