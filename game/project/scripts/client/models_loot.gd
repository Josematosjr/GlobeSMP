extends RefCounted
## The loot chests: a wooden supply crate, an old banded chest and a sealed vault. Each is a box and a lid, so that the
## lid can open (see client/part_home.gd), and has a lock that glows until the player opened it.

const WOOD := Models.WOOD
const PLATE := Models.PLATE
const HOLE := Color("1c1620")

## Draws a lid the way it stays when it is open. pivot: the middle of its back edge.
func _open(m: Models.Maker, lid: Callable, pivot: Vector3) -> void:
	m.t = Transform3D(Basis(), pivot) * Transform3D(Basis(Vector3.RIGHT, -Models.WIDE), Vector3.ZERO) * Transform3D(Basis(), -pivot)
	lid.call(m)
	m.t = Transform3D()

const PLANK := Color("a07a4e")
const BEAM := Color("6a5038")
func loot_crate_box(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-6.4, 0.4, -6.2, 6.4, 8.6, 5.8, PLANK, 0.2)
	m.bar(-5.4, 8.6, -5.2, 5.4, 8.66, 4.8, HOLE)
	for x in [-1, 1]:
		for z in [-6.6, 6.2]: m.block(x * 7, 0, z - 1.0 if z > 0 else z, x * 5, 8.5, z + 0.2 if z > 0 else z + 1.2, BEAM, 0.3)
		m.block(x * 7, 0, -5.4, x * 6.3, 1.9, 5.2, BEAM, 0.2)
	m.block(-5, 0, 5.6, 5, 1.9, 6.3, BEAM, 0.2)
	for x in [-1, 1]: # a cross of two boards on the front
		m.t = Transform3D(Basis(Vector3.BACK, x * 0.56), Vector3(0, 5.2, 0))
		m.block(-5.2, -0.7, 5.7, 5.2, 0.7, 6.1 + x * 0.05, BEAM.lightened(0.12), 0.1)
	m.t = Transform3D()
func loot_crate_lid(m: Models.Maker, lit := true) -> void:
	m.mat = WOOD
	m.block(-6.8, 8.6, -6.5, 6.8, 11.2, 6.2, PLANK.lightened(0.08), 0.3, Hull.BODY, true)
	for x in [-1, 1]: m.block(x * 7, 8.5, -6.6, x * 5, 12.4, 6.5, BEAM, 0.4, Hull.BODY, true)
	m.block(-5, 10.6, -1, 5, 12, 1, BEAM, 0.3)
	_lock(m, 6.2, lit)
func loot_crate(m: Models.Maker) -> void:
	loot_crate_box(m)
	loot_crate_lid(m)
func loot_crate_open(m: Models.Maker) -> void:
	loot_crate_box(m)
	_open(m, func(q): loot_crate_lid(q, false), Vector3(0, 8.6, -6.4))

func _lock(m: Models.Maker, z: float, lit: bool, trim := Color("4a4854")) -> void:
	m.mat = PLATE
	m.block(-1.8, 6.4, z, 1.8, 10.6, z + 1.0, trim, 0.4, Hull.BODY, true)
	if lit: m.light(-0.8, 7.4, z + 1.0, 0.8, 9.4, z + 1.15, Color(1.0, 0.80, 0.42))
	else: m.bar(-0.8, 7.4, z + 1.0, 0.8, 9.4, z + 1.05, HOLE)

const OLD := Color("8a4a2a")
const GOLD := Color("d9a441")
func loot_chest_box(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-6.4, 0.8, -6.2, 6.4, 8.6, 6.0, OLD, 0.4)
	m.bar(-5.4, 8.6, -5.2, 5.4, 8.66, 5.0, HOLE)
	m.mat = PLATE
	m.block(-6.9, 0, -6.6, 6.9, 1.7, 6.5, GOLD, 0.4)
	for x in [-1, 1]: m.block(x * 6.8, 0.6, -6.5, x * 4.8, 8.5, 6.4, GOLD, 0.3)
func loot_chest_lid(m: Models.Maker, lit := true) -> void:
	m.mat = WOOD
	m.block(-6.6, 8.6, -6.4, 6.6, 11, 6.2, OLD.lightened(0.06), 0.3, Hull.BODY, true)
	m.block(-6.6, 10.6, -5.2, 6.6, 13, 5.0, OLD.lightened(0.14), 1.3)
	m.mat = PLATE
	for x in [-1, 1]:
		m.block(x * 6.9, 8.5, -6.6, x * 4.8, 11.2, 6.5, GOLD, 0.3, Hull.BODY, true)
		m.block(x * 6.9, 10.8, -5.4, x * 4.8, 13.3, 5.2, GOLD, 1.3)
	_lock(m, 6.2, lit, GOLD)
func loot_chest(m: Models.Maker) -> void:
	loot_chest_box(m)
	loot_chest_lid(m)
func loot_chest_open(m: Models.Maker) -> void:
	loot_chest_box(m)
	_open(m, func(q): loot_chest_lid(q, false), Vector3(0, 8.6, -6.4))

const STEEL := Color("565d76")
const NIGHT := Color("333748")
const VIOLET := Color("8b5cf6")
func loot_vault_box(m: Models.Maker) -> void:
	m.block(-7, 0.6, -6.8, 7, 9.4, 6.4, STEEL, 0.6)
	m.bar(-5.8, 9.4, -5.6, 5.8, 9.46, 5.2, HOLE)
	m.block(-7.4, 0, -7, 7.4, 2, 7, NIGHT, 0.5)
	for x in [-1, 1]:
		m.block(x * 7.4, 0.6, 7, x * 5, 9.36, 4.6, NIGHT, 0.5)
		m.block(x * 7.4, 0.6, -7, x * 5, 9.36, -4.6, NIGHT, 0.5)
		m.bar(x * 4.4, 3.6, 6.4, x * 2.6, 4.4, 6.6, VIOLET)
func loot_vault_lid(m: Models.Maker, lit := true) -> void:
	m.block(-7.4, 9.4, -7, 7.4, 13, 7, STEEL.lightened(0.08), 1.0, Hull.BODY, true)
	m.block(-5, 12.6, -4.6, 5, 14, 4.6, NIGHT, 0.6)
	m.block(-2.8, 6, 6.4, 2.8, 11.6, 7.6, NIGHT, 0.8, Hull.BODY, true)
	if lit:
		m.block(-1.6, 7.2, 7.4, 1.6, 10.4, 7.9, Color(0.36, 0.88, 1.0), 0.4, Hull.GLOW)
		for x in [-1, 1]: m.light(x * 4.6, 13.9, -3.4, x * 3.8, 14.1, 3.4, VIOLET.lightened(0.2))
	else: m.block(-1.6, 7.2, 7.4, 1.6, 10.4, 7.7, HOLE, 0.2)
func loot_vault(m: Models.Maker) -> void:
	loot_vault_box(m)
	loot_vault_lid(m)
func loot_vault_open(m: Models.Maker) -> void:
	loot_vault_box(m)
	_open(m, func(q): loot_vault_lid(q, false), Vector3(0, 9.4, -6.6))
