class_name Museum
extends RefCounted
## The museum on Meridian: its stands and what belongs on them, from data/museum.json. Server: server/part_museum.gd.

const REACH := 9.0 ## blocks from the stand where one can hand something over
static var data := {}
static var stands := {} ## id -> stand
static var pieces := {} ## id -> piece, with "stand"

static func start() -> void:
	if not data.is_empty(): return
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/museum.json"))
	for t in data.stands:
		stands[t.id] = t
		for e in t.pieces:
			e.stand = t.id
			pieces[e.id] = e

static func near(b: int, pos: Array, stand: String) -> bool:
	var a: Array = stands[stand].at
	return b == Station.body() and Vector3(a[0] - pos[0], a[1] - pos[1], a[2] - pos[2]).length() < REACH

## What it takes, in words.
static func wants(e: Dictionary) -> String:
	if e.has("item"): return ("%d x %s" % [int(e.n), Data.item_name(e.item)]) if e.n > 1 else Data.item_name(e.item)
	if e.has("fish"): return "One that you caught yourself"
	return "A picture with %d stars" % int(e.stars)
