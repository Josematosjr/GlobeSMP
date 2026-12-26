class_name RacePilot
extends Node
## Development tool, only for films and tests (`pilot 1` in a film): drives a race with the same keys as a player.

var c
var skill := 1.0

func _process(_dt: float) -> void:
	var g = c.part("games").view
	for k in [KEY_W, KEY_S, KEY_A, KEY_D, KEY_UP, KEY_DOWN, KEY_SHIFT]: Controls.force.erase(k)
	if g == null or not g is GameRace or g.track == null or not g.racing() or g.clock() < 0.0 or not g.result.is_empty(): return
	var t: Race = g.track
	var p = c.player
	var here := t.local(p.pos())
	if g.mine > 0 and g.held <= 0.0 and (here - Vector3(t.gates[g.mine % t.gates.size()].p)).dot(t.gates[g.mine % t.gates.size()].n) > 40.0 and here.distance_to(t.gates[g.mine % t.gates.size()].p) < 150.0: g.key(KEY_F)
	var gate: Dictionary = t.gates[g.mine % t.gates.size()]
	var d := t.done(g.mine, here)
	var air: bool = t.course.kind == "air"
	var ahead: float = maxf(8.0, absf(p.speed) * (0.85 if air else 0.6))
	var to: Vector3 = t.at(d + ahead)[0]
	if here.distance_to(gate.p) < ahead * 0.8 or g.mine == 0: to = gate.p
	var way := to - here
	var off := wrapf(Race.turn_of(way) - (p.yaw if air else p.drive_yaw), -PI, PI)
	var turn := clampf(off * 3.0, -1.0, 1.0) * skill
	Controls.force[KEY_A] = maxf(turn, 0.0)
	Controls.force[KEY_D] = maxf(-turn, 0.0)
	Controls.force[KEY_W] = 1.0 if absf(off) < 0.9 else 0.25
	Controls.force[KEY_SHIFT] = 1.0 if absf(off) < 0.25 else 0.0
	if air:
		var up := clampf((atan2(way.y, Vector2(way.x, way.z).length()) - p.pitch) * 3.0, -1.0, 1.0)
		Controls.force[KEY_UP] = maxf(up, 0.0)
		Controls.force[KEY_DOWN] = maxf(-up, 0.0)

func _exit_tree() -> void: Controls.force.clear()
