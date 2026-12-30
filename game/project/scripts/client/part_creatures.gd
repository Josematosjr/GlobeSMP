extends ClientPart
## What one sees and hears of enemies: they draw back before they strike, jump, stagger, growl, and huge ones have a bar on the
## screen. Where they are comes with the animals (Ents); everything here is sent by server/part_creatures.gd when it happens.

const FADE := 10.0 ## seconds the bar of a huge one stays after the last news of it
var bar := Control.new()
var boss := {} ## {id, kind, hp, max, was, t}
var due := [] ## [when, id, attack] attacks that land after a delay without news

func setup() -> void:
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.ui.hud.add_child(c.ui.full(bar))
	bar.draw.connect(_draw_bar)
	bar.visible = false
	var s = c.sfx
	s.lib.growl = s.make(0.55, func(t, r): return (sin(t * 420.0 + sin(t * 160.0) * 3.0) * 0.5 + r * 0.35) * sin(minf(t / 0.55, 1.0) * PI) * (0.7 + 0.3 * sin(t * 190.0)), 0.3)
	s.lib.hiss = s.make(0.45, func(t, r): return r * sin(minf(t / 0.45, 1.0) * PI) * 0.5, 0.8)
	s.lib.snap = s.make(0.12, func(t, r): return r * exp(-t * 60.0) * 0.8 + sin(t * 1900.0 * (1.0 - t * 3.0)) * exp(-t * 40.0) * 0.4)
	s.lib.roar = s.make(1.7, func(t, r): return (sin(t * 210.0 + sin(t * 74.0) * 5.0) * 0.55 + r * 0.3) * sin(minf(t / 1.7, 1.0) * PI) * (0.65 + 0.35 * sin(t * 96.0)), 0.16)
	s.lib.whisper = s.make(0.8, func(t, r): return (r * 0.4 + sin(t * 700.0 + sin(t * 31.0) * 9.0) * 0.16) * sin(minf(t / 0.8, 1.0) * PI), 0.4)

func reset() -> void:
	boss = {}
	bar.visible = false

func _of(id: int) -> Dictionary:
	var a: Dictionary = c.ents.beasts.get(id, {})
	return a if not a.is_empty() and a.node.ready_ and not a.has("fall") else {}

## What a kind sounds like: by its build, deeper when it is big.
func _say(a: Dictionary, loud := 0.0) -> void:
	var k: Dictionary = Data.animals[a.kind]
	var sound: String = "roar" if k.get("huge", false) else {"shade": "whisper", "caster": "whisper", "bug": "hiss", "scorpion": "hiss", "bat": "hiss", "croc": "hiss", "crab": "hiss"}.get(k.body, "growl")
	if k.habitat == "water" and sound == "growl": return # fish say nothing
	var size := pow(float(k.size[0]) * float(k.size[1]) * float(k.size[2]), 0.333)
	c.sfx.play(sound, loud - _far(a) * (0.45 if sound != "roar" else 0.15), clampf(1.45 / maxf(size, 0.5), 0.55, 1.5) * randf_range(0.93, 1.07))

func _far(a: Dictionary) -> float: return a.node.position.distance_to(c.view.cam.position)
func _attack(a: Dictionary, i: int) -> Dictionary:
	var l: Array = Data.animals[a.kind].attacks
	return l[clampi(i, 0, l.size() - 1)] if l else {"do": "bite", "around": 1.0}

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"beast_mood":
			var a := _of(d[0])
			if a.is_empty(): return true
			a.node.angry = d[1] in ["warn", "hunt"]
			match d[1]:
				"warn":
					a.node.threaten("warn", 1.2)
					_say(a, -4.0)
				"hunt":
					var k: Dictionary = Data.animals[a.kind]
					if d[2] == c.multiplayer.get_unique_id(): c.ents.pops.alarm(a.node.position + Vector3(0, float(k.size[1]) + 0.55, 0), 0.4 if not k.get("huge", false) else 1.4)
					_say(a, -2.0)
				"daze":
					a.node.daze = 2.0
					a.node.strike("bite")
					c.ents.pops.star(a.node.position + Vector3(0, float(Data.animals[a.kind].size[1]) + 0.2, 0), 0.4)
		"beast_does":
			var a := _of(d[0])
			if a.is_empty(): return true
			var m := _attack(a, d[1])
			a.node.threaten(m.do, d[2])
			if float(d[2]) > 0.5: _say(a, -5.0)
		"beast_goes":
			var a: Dictionary = c.ents.beasts.get(d[0], {})
			if a.is_empty(): return true
			a.node.dash(_attack(a, d[5]).do, d[3])
			if d[1]: a.path = {"from": d[1], "to": d[2], "t": 0.0, "sec": maxf(d[3], 0.05), "high": d[4]}
			c.sfx.play("swish", -4.0 - _far(a) * 0.4, 0.7)
		"beast_lands":
			var a := _of(d[0])
			if a.is_empty(): return true
			var m := _attack(a, d[1])
			var k: Dictionary = Data.animals[a.kind]
			a.node.strike(m.do)
			match m.do:
				"slam":
					var col: Color = c.ents.ground(a.pos)
					c.ents.pops.wave(a.node.position + Vector3(0, 0.12, 0), float(k.size[2]) * 0.5 + float(m.around), col if col.a > 0.0 else Color("#e8dccb"), k.habitat == "water")
					c.sfx.play("boom", -6.0 - _far(a) * 0.4, 1.5)
					if _far(a) < 12.0: c.player.shake = maxf(c.player.shake, 0.16)
				"spit": c.sfx.play("whisper", -4.0 - _far(a) * 0.4, 1.6)
				_: c.sfx.play("snap", -5.0 - _far(a) * 0.5, clampf(1.2 / float(k.size[1]), 0.5, 1.4))
		"beast_gone":
			var a: Dictionary = c.ents.beasts.get(d[0], {})
			if a.is_empty(): return true
			if a.node.visible and Data.animals[a.kind].habitat != "water": c.ents.pops.poof(a.node.position + Vector3(0, float(Data.animals[a.kind].size[1]) * 0.5, 0), float(Data.animals[a.kind].size[1]) * 0.6, Color(Data.animals[a.kind].color).lightened(0.15))
			a.seen = -99.0
			if boss.get("id") == d[0]: boss = {}
		"boss":
			boss = {"id": d[0], "kind": d[1], "hp": d[2], "max": maxf(1.0, d[3]), "was": boss.was if boss.get("id") == d[0] else d[2], "t": c.now}
		_: return false
	return true

func step(dt: float) -> void:
	for id in c.ents.beasts:
		var a: Dictionary = c.ents.beasts[id]
		if boss.get("id") == id and c.now - a.seen < 1.0 and _far(a) < 70.0 and boss.hp > 0.0: boss.t = maxf(boss.t, c.now - FADE + 2.0)
	var on: bool = not boss.is_empty() and c.now - boss.t < FADE and c.ui.screen == null
	if on:
		boss.was = lerpf(boss.was, boss.hp, 1.0 - exp(-3.0 * dt))
		if boss.hp <= 0.0 and c.now - boss.t > 2.0: boss = {}
		bar.queue_redraw()
	bar.visible = on and not boss.is_empty()

func _draw_bar() -> void:
	if boss.is_empty(): return
	var a := clampf((FADE - (c.now - boss.t)) * 1.5, 0.0, 1.0)
	var w := minf(420.0, bar.size.x * 0.5)
	var at := Vector2((bar.size.x - w) * 0.5, 92.0)
	var f := Kit.wide()
	var name_: String = Data.animals[boss.kind].name.to_upper()
	bar.draw_string_outline(f, at + Vector2(0, -8), Words.say(name_), HORIZONTAL_ALIGNMENT_CENTER, w, 17, 5, Color(0, 0, 0, 0.6 * a))
	bar.draw_string(f, at + Vector2(0, -8), Words.say(name_), HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color(Kit.TEXT, a))
	var r := Rect2(at, Vector2(w, 10))
	bar.draw_rect(r.grow(2.0), Color(Kit.BG, 0.85 * a))
	bar.draw_rect(Rect2(at, Vector2(w * clampf(boss.was / boss.max, 0, 1), 10)), Color(1, 1, 1, 0.7 * a))
	bar.draw_rect(Rect2(at, Vector2(w * clampf(float(boss.hp) / boss.max, 0, 1), 10)), Color(Kit.BAD, a))
	for i in range(1, 4): bar.draw_rect(Rect2(at + Vector2(w * i / 4.0 - 1.0, 0), Vector2(2, 10)), Color(Kit.BG, 0.7 * a))
