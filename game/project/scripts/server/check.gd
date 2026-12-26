extends Node
## Opens a save the way the server would, reads every entry in it, reports and quits: `-- --check --data <folder>`.
## An older save is brought up to date first, so point it at a copy. The last line is "GLOBE-CHECK {json}".

func _ready() -> void:
	var out := look(preload("res://scripts/main.gd").arg("--data"))
	print("GLOBE-CHECK " + JSON.stringify(out))
	get_tree().quit(0 if out.ok else 1)

func look(folder: String) -> Dictionary:
	if folder == "" or not FileAccess.file_exists(folder.path_join("world.db")): return {"ok": false, "code": "missing", "message": "There is no world in \"%s\"." % folder}
	var s := Store.new()
	if not s.open(folder, false): return {"ok": false, "code": s.problem.code, "message": s.problem.message}
	var bad := []
	var n := {"players": 0, "credits": 0, "items": 0, "columns": 0, "blocks": 0, "kept": 0, "kept_differs": 0, "loot": 0, "waiting": 0, "land": 0, "things": {}}
	for r in s.db.query("PRAGMA integrity_check(3)"): if str(r.values()[0]) != "ok": bad.append(str(r.values()[0]))
	for r in s.db.query("SELECT id, data FROM players"):
		var d = str_to_var(r.data)
		if not d is Dictionary or not d.has_all(["id", "pos", "inv", "credits"]) or not d.inv is Array:
			bad.append("player %s can't be read" % r.id)
			continue
		n.players += 1
		n.credits += int(d.credits)
		n.items += count_items(d.inv)
	for r in s.db.query("SELECT kind, id, data FROM things"):
		var d = str_to_var(r.data)
		if not d is Dictionary: bad.append("%s %s can't be read" % [r.kind, r.id])
		else:
			n.things[r.kind] = n.things.get(r.kind, 0) + 1
			if r.kind == "claim": n.land += 1 # land that players hold, in quarters of a plot (32 x 32 blocks)
			elif r.kind == "land": for w in d: if d[w] is PackedInt32Array: n.land += d[w].size() * 4
			if d.get("b") == Aloft.AWAY:
				n.waiting += 1 # a ship that waits for its pilot
				if not d.has("away"): bad.append("the place of the ship %s is missing" % r.id)
			n.items += count_items(d.get("slots", [])) + count_items(d.get("cargo", []))
	for r in s.db.query("SELECT player, chest, slots FROM loot"):
		var d = str_to_var(r.slots)
		if not d is Array: bad.append("what %s left in the loot chest %s can't be read" % [r.player, r.chest])
		else: n.items += count_items(d)
		n.loot += 1
	var nums := {}
	for r in s.db.query("SELECT num FROM block_ids"): nums[int(r.num)] = true
	for r in s.db.query("SELECT body, cx, cz, data FROM chunks"):
		var raw: PackedByteArray = r.data
		var fine := raw.size() % 8 == 0 and raw.size() > 0 and Data.planet_index.has(r.body)
		var d := raw.to_int32_array()
		for i in range(0, d.size() - 1, 2): if d[i] < 0 or d[i] >= 32 * 32 * 256 or not nums.has(d[i + 1]): fine = false
		if not fine: bad.append("the changes at %s %d, %d can't be read" % [r.body, int(r.cx) * 32, int(r.cz) * 32])
		n.columns += 1
		n.blocks += d.size() / 2
	for r in s.db.query("SELECT body, cx, cz, differs, data FROM kept"):
		if not GlobeWorld.kept_ok(Land.unpack(r.data)): bad.append("the stored ground at %s %d, %d can't be read" % [r.body, int(r.cx) * 32, int(r.cz) * 32])
		n.kept += 1
		n.kept_differs += int(r.differs)
	var format := s.version()
	s.db.close()
	return {"ok": bad.is_empty(), "code": "" if bad.is_empty() else "damaged", "message": "; ".join(bad.slice(0, 5)), "format": format, "content": Data.content_hash, "land": Land.current(), "version": Data.VERSION, "counts": n, "notes": s.notes}

static func count_items(a: Array) -> int:
	var n := 0
	for i in a: if i is Array and i.size() == 3: n += int(i[1])
	return n
