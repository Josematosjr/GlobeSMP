extends Node
## Loads the game's data files and turns them into fast lookup tables. Shared by client and server.

const PROTOCOL := 2
const WORLDGEN := 6 ## Raise when the C++ terrain code changes shape. Saved worlds remember theirs.
const VERSION := "0.12.2"

const PARTS := ["station", "ships", "characters", "loot", "places", "ui", "world", "tutorial", "farm", "home", "combat", "aliens", "wardrobe", "traffic", "land", "creatures", "trade", "quests", "bounty", "gear", "space", "rocks", "aeris", "arena", "fort", "games", "jobs", "meals", "cozy", "music", "signs", "miner"] ## extra data files, read after the main one
const PLACE_FILES := ["places.json", "places.earth.json", "places.worlds.json"] ## the first holds natural wonders
const SITS := {"ground": 0, "floor": 1, "sea": 2, "fixed": 3, "below": 5}
const PAD_FLAGS := {"keep_plants": 1, "soft": 2, "seabed": 4, "below": 8}
const FORMS := {"bush": 6, "crop": 7} ## plants that fill their block: a leafy box with twigs, and rows like a hash sign
const SHAPES := {"air": 0, "cube": 1, "cross": 2, "liquid": 3, "model": 5} ## a model is anything that is not a full block, see pieces.gd
const KINDS := {"planet": 0, "moon": 1, "station": 2, "belt": 3}
const TREES := {"oak": 0, "birch": 1, "spruce": 2, "palm": 3, "acacia": 4, "cactus": 5, "mushroom": 6, "crystal": 7, "spire": 8, "dead": 9,
	"jungle": 10, "redwood": 11, "cherry": 12, "maple": 13, "bamboo": 14, "mangrove": 15, "cypress": 16, "bush": 17, "log": 18, "puff": 19, "flat": 20,
	"boulder": 21, "hoodoo": 22, "coral": 23, "tubes": 24, "vent": 25, "berg": 26, "icespike": 27, "shards": 28, "fanpile": 29,
	"willow": 30, "pine": 31, "baobab": 32, "coil": 33} ## enum TreeKind in worldgen.h
const LANDS := ["rough", "river", "mesa", "canyon", "dune", "alp", "karst", "spire", "hex", "crack", "step", "volcano"] ## enum LandK
const WONDERS := {"region": 0, "peak": 1, "volcano": 2, "crater": 3, "table": 4, "falls": 5, "springs": 6, "arch": 7, "lake": 8, "rift": 9, "spires": 10, "cavern": 11,
	"giant": 12, "sink": 13, "garden": 14, "heart": 15, "bones": 16, "star": 17, "ring": 18,
	"arches": 19, "tower": 20, "hall": 21, "home": 22, "wreck": 23, "crash": 24, "mine": 25, "pool": 26, "city": 27} ## enum FeatKind
const FALLING := ["sand", "red_sand", "black_sand", "gravel", "ash", "regolith", "silver_dust", "dark_dust", "cinder"]
## Widths are the design files' source of truth only up to launch; the game rounds nothing.
const SIZES := {"earth": 315392, "oruna": 315392, "luna": 78848, "ashka": 78848, "mirel": 53248, "meridian": 512, "quarry": 4096, "lantern": 4096, "cinder": 4096, "frostfall": 4096, "drift": 4096, "aeris": 163840} ## in the order of the numbers that saves use: new ones at the end

var blocks: Array = [] ## index = block number
var block_id := {} ## name -> number
var items := {} ## id -> dictionary
const SORTS := {"_chair": "#chairs", "_table": "#tables", "_door": "#doors", "_fence": "#fences", "_ladder": "#ladders", "_bed": "#beds", "_lamp": "#lamps"}
var groups := {} ## "#planks" -> [ids]
var recipes: Array = []
var recipe_by_id := {}
var belts := {} ## data/belts.json
var turns := {} ## belt id -> how often it has drifted on, which makes other rocks. The server says so.
var models := [""] ## names of the shapes in client/models_*.gd, by the number the C++ core has for them
var planets: Array = []
var planet_index := {}
var animals: Array = []
var animal_by_id := {}
var tutorial: Array = []
var tutorial_words := {} ## planet -> the words that fill the {gaps} in the steps, names and pictures of things there
var rules := {}
var intro: Array = []
var WET := [] ## ids of plants that stand in water
var wonders: Array = [] ## natural wonders and named regions
var sites := {} ## planet -> PackedInt32Array x,z
var places := {} ## planet -> [built places and natural wonders], see design/places/README.md
var places_off := {} ## place id -> true, for places this server leaves out because somebody had built there first
var content_hash := ""
var layers: Array = [] ## texture recipes: {pattern, color, ...}

func _ready() -> void:
	content_hash = _hash()
	if "--print-hash" in OS.get_cmdline_user_args(): print("HASH ", content_hash)
	_load_blocks()
	_load_items()
	_load_planets()
	_load_places()
	for a in read_json("animals").animals: # one listed again changes the earlier one, like items
		if animal_by_id.has(a.id): animal_by_id[a.id].merge(a, true)
		else:
			animal_by_id[a.id] = a
			animals.append(a)
	for a in animals: Creatures.ready(a)
	var learn: Dictionary = read_json("tutorial")
	tutorial = learn.steps
	tutorial_words = learn.words
	rules = read_json("rules")
	intro = read_json("intro").lines

## Client and server only play together when they hold the same data and the same terrain code.
func _hash() -> String:
	var all := ""
	for n in ["blocks", "items", "recipes", "planets", "animals", "rules", "tutorial", "trade", "towns", "jobs"]:
		for e in [""] + PARTS:
			var path := "res://data/%s%s.json" % [n, "." + e if e else ""]
			if FileAccess.file_exists(path): all += FileAccess.get_sha256(path)
	for f in Quests.files() + Jobs.files(): all += FileAccess.get_sha256(f)
	for f in ["earth.map", "oruna.map", "crash_sites.json", "reputation.json", "combat.json"] + PLACE_FILES:
		if FileAccess.file_exists("res://data/" + f): all += FileAccess.get_sha256("res://data/" + f)
	return all.sha256_text().left(16) + "-%d" % WORLDGEN

func read_json(n: String) -> Dictionary:
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))
	assert(v is Dictionary, "bad data file " + n)
	# Each area can keep its own additions in its own file, such as blocks.station.json.
	for e in PARTS:
		var path := "res://data/%s.%s.json" % [n, e]
		if v.has(n) and FileAccess.file_exists(path): v[n].append_array(JSON.parse_string(FileAccess.get_file_as_string(path))[n])
	return v

const WILD := ["grass", "noise", "sand", "snow", "stone", "ore", "crystal", "ice", "leaves", "vines"] ## what land is made of by itself, everything else somebody built
const LEAKY := ["lattice", "st_grate"] ## rain falls through
const NATURAL := ["grass", "noise", "sand", "snow", "stone"] ## ground whose pictures reach into each other where two kinds meet
func _layer(pattern: String, color: Color, extra := {}) -> int:
	var l := {"pattern": pattern, "color": color}
	l.merge(extra)
	layers.append(l)
	return layers.size() - 1

func _load_blocks() -> void:
	var raw := []
	var known := {}
	for b in read_json("blocks").blocks: # a block listed again changes the earlier one, like items
		if known.has(b.id): known[b.id].merge(b, true)
		elif b.has("name"): # without one it only says more about a block that is gone
			known[b.id] = b
			raw.append(b)
	for b in raw: if b.id == "air": b.shape = "air"
	for b in raw.duplicate():
		if b.id == "water":
			for i in range(1, 8):
				var w: Dictionary = b.duplicate()
				w.id = "water_%d" % i
				w.level = i
				raw.append(w)
		if b.shape == "model": b.merge({"pattern": ""})
		Pieces.states(b)
		_variants(b, raw)
	var defs := []
	for b in raw:
		var c := Color(b.color)
		var pat: String = b.get("pattern", "")
		var cube: bool = b.shape == "cube" and b.id != "air"
		var trans: bool = b.get("transparent", false)
		var top_c := Color(b.get("color_top", b.color))
		var side_c := Color(b.get("color_side", b.color))
		var ex := {"id": b.id}
		if b.has("ore_color"): ex.ore = Color(b.ore_color)
		for q in ["line", "frame", "moss"]: if b.has(q): ex[q] = Color(b[q])
		var side := 0
		var top := 0
		var bottom := 0
		var edge := 0
		if b.id != "air" and not b.has("level") and b.shape != "model":
			match pat:
				"grass":
					ex.top = top_c
					side = _layer("grass_side", side_c, ex)
					top = _layer("grass_top", top_c, ex)
					if not b.id.begins_with("farmland"):
						for q in ["grass_a", "grass_b", "grass_c"]: _layer(q, top_c, ex) # right after the top: the shader counts on it
						edge = _layer("grass_edge", top_c, ex)
					bottom = _layer("noise", side_c, ex)
				"log":
					side = _layer("log", c, ex)
					top = _layer("log_top", c, ex)
					bottom = top
				"table":
					side = _layer("table", c, ex)
					top = _layer("table_top", c, ex)
					bottom = _layer("planks", c, ex)
				"furnace":
					side = _layer("furnace", c, ex)
					top = _layer("stone", c, ex)
					bottom = top
				_:
					side = _layer(("plant" if b.shape == "cross" else pat), c, ex)
					top = side if b.get("form") != "bush" else _layer("bush", c, ex)
					bottom = side
		elif b.has("level"):
			side = defs[block_id["water"]].side
			top = side
			bottom = side
		var num := blocks.size()
		b.num = num
		b.solid = b.get("solid", false)
		b.light = int(b.get("light", 0))
		if b.get("wet", false): WET.append(b.id)
		blocks.append(b)
		block_id[b.id] = num
		var leafy: bool = pat == "leaves" and cube
		defs.append({"shape": 0 if b.id == "air" else (4 if b.get("flat", false) else FORMS.get(b.get("form"), SHAPES[b.shape])), "solid": b.solid, "opaque": cube and not trans, "sky_block": cube and (not trans or leafy),
			"wood": 2 if leafy else int(pat == "log" and b.id.ends_with("_log")), "window": pat in ["glass", "window", "pane"], "leaky": pat in LEAKY or "grate" in b.id, "made": (cube and pat not in WILD) or b.get("piece", false), "wet": b.get("wet", false), "falls": b.id in FALLING or b.get("falls", false), "light": int(b.get("light", 0)), "level": int(b.get("level", 0)),
			"top": top, "side": side, "bottom": bottom, "edge": edge, "ground": cube and not trans and pat in NATURAL and not b.id.begins_with("farmland"), "color": top_c})
		if b.shape == "model":
			defs[num].merge(Pieces.core(b, block_id, defs, models), true)
			top = defs[num].top
			side = defs[num].side
		b.layer_top = top
		b.layer_side = side
	GlobeWorld.set_blocks(defs)

## Blocks that can face four ways ("turns": 4) or change ("states": [{"name": "open", "solid": false}]) are listed
## once in the data. Every way is its own block here: "door", "door~1" to "door~3", "door~open", "door~open~1"...
func _variants(b: Dictionary, raw: Array) -> void:
	if not b.has("turns") and not b.has("states"): return
	b.turns = int(b.get("turns", 1))
	b.of = b.id
	b.turn = 0
	b.state = ""
	for st in [{}] + b.get("states", []):
		for t in b.turns:
			if st.is_empty() and t == 0: continue
			var v: Dictionary = b.duplicate()
			v.merge(st, true)
			v.name = b.name
			v.state = st.get("name", "")
			v.turn = t
			v.id = b.id + ("~" + v.state if v.state else "") + ("~%d" % t if t else "")
			raw.append(v)

## The same block facing another way (0 to 3) or in another state.
func turned(id: int, turn: int, state := "") -> int:
	var b: Dictionary = blocks[id]
	if not b.has("of"): return id
	turn = posmod(turn, b.turns)
	return bid(b.of + ("~" + state if state else "") + ("~%d" % turn if turn else ""))
## Which block of the data this is, whatever way it faces: use it to compare names.
func base(id: int) -> String: return blocks[id].get("of", blocks[id].id)
## Is this space taken, so nothing else can be placed in it?
func fills(id: int) -> bool: return blocks[id].shape in ["cube", "model"]

## What is left when this block goes away: water plants leave water.
func after(id: int) -> int: return bid("water") if blocks[id].id in WET else 0
func watery(id: int) -> bool: return id > 0 and (blocks[id].shape == "liquid" or blocks[id].id in WET)

func _load_items() -> void:
	for b in blocks:
		if b.shape == "air" or b.has("level") or (b.has("of") and b.of != b.id): continue
		items[b.id] = {"id": b.id, "name": b.name, "color": b.color, "stack": 99, "block": b.num, "places": b.id, "groups": b.get("groups", [])}
	for i in read_json("items").items:
		var it: Dictionary = items.get(i.id, {})
		it.merge(i, true)
		it.stack = int(it.get("stack", 99))
		items[i.id] = it
	var words: Dictionary = read_json("info").info # sentences for items that don't bring their own
	for id in words: if items.has(id) and items[id].get("info", "") == "": items[id].info = words[id]
	for id in items:
		for g in items[id].get("groups", []):
			var k: String = "#" + g
			if not groups.has(k): groups[k] = []
			groups[k].append(id)
	for id in items: # "#chairs" is every chair there is, for quests and shops
		for end in SORTS: if id.ends_with(end) or "_" + id == end:
			if not groups.has(SORTS[end]): groups[SORTS[end]] = []
			groups[SORTS[end]].append(id)
	recipes = read_json("recipes").recipes
	for r in recipes: recipe_by_id[r.id] = r

func _load_planets() -> void:
	planets = read_json("planets").planets
	belts = read_json("belts")
	for q in belts.belts: # asteroid belts are bodies too, see data/belts.json
		q.merge({"kind": "belt", "breathable": false, "gravity": 0.3, "day_minutes": 20, "biomes": [], "ores": [], "liquid": null, "fog": "#0a0c14", "radius": 2300.0})
		planets.append(q)
	planets.sort_custom(func(a, b): return SIZES.keys().find(a.id) < SIZES.keys().find(b.id))
	wonders = read_json("places").places
	var cs: Dictionary = read_json("crash_sites")
	for i in planets.size():
		var p: Dictionary = planets[i]
		p.width = SIZES[p.id]
		p.depth = p.width if Space.flat(p) else p.width / 2
		p.index = i
		if p.kind != "belt": p.radius = p.width / TAU
		else: Space.POS[p.id] = p.at.map(func(v): return float(v))
		planet_index[p.id] = i
		var s := PackedInt32Array()
		for q in cs.sites.get(p.id, []):
			s.append(int(q.u * p.width))
			s.append(int(q.v * p.depth))
		sites[p.id] = s

func _load_places() -> void:
	for p in planets: places[p.id] = []
	var files: Array = PLACE_FILES.map(func(f): return "res://data/" + f)
	var extra := OS.get_cmdline_user_args().find("--places") # one more file, for tests
	if extra >= 0: files.append(OS.get_cmdline_user_args()[extra + 1])
	for f in files:
		if not FileAccess.file_exists(f): continue
		for p in JSON.parse_string(FileAccess.get_file_as_string(f)).places:
			for k in ["x", "z", "r"]: p[k] = int(p[k])
			if places.has(p.planet): places[p.planet].append(p)

## Tells the land which places this server leaves out. True if that is news, then land made before is out of date.
func leave_out(off: Dictionary) -> bool:
	if off.hash() == places_off.hash(): return false
	places_off = off
	Places.refresh()
	Land.changed()
	return true

## The built places of one world, with block names turned into numbers.
func _built(planet: String) -> Array:
	var out := []
	var raw := {} # several places may share one block file
	for i in places[planet].size():
		var p: Dictionary = places[planet][i]
		if not p.has("pieces"): continue
		var f: String = p.get("file", p.id)
		if not raw.has(f): raw[f] = FileAccess.get_file_as_bytes("res://data/places/%s.place" % f)
		var names := {}
		var ps := []
		for q in p.pieces:
			var s: String = q.get("sit", "ground")
			var o := {"sit": SITS.get(s, 4), "with": names.get(s, 0), "base": bid(q.get("base"))}
			o.merge(q)
			names[q.name] = ps.size()
			ps.append(o)
		var pads := []
		for q in p.get("pads", []):
			var o := {"flags": 0}
			for n in str(q.get("flags", "")).split(" ", false): o.flags |= PAD_FLAGS.get(n, 0)
			o.merge(q)
			pads.append(o)
		var pal := PackedInt32Array()
		for n in p.palette: pal.append(Pieces.town(n))
		out.append({"id": p.id, "index": i, "x": int(p.x), "z": int(p.z), "turn": int(p.get("turn", 0)), "off": places_off.has(p.id), "palette": pal, "fill": int(p.get("fill", 0)), "pads": pads, "pieces": ps,
			"chests": p.get("chests", []).map(func(c): return {"x": int(c.x), "y": int(c.y), "z": int(c.z), "piece": names.get(c.get("piece"), 0)}), "data": raw[f]})
	return out

## The colour a block shows from above.
func color_of(id: int) -> Color: return Color(blocks[id].get("color_top", blocks[id].color))

func bid(n) -> int:
	return block_id.get(n, 0) if n != null else 0

func item(id: String) -> Dictionary:
	return items.get(id, {})

func matches(want: String, id: String) -> bool:
	return want == id or (want.begins_with("#") and groups.has(want) and id in groups[want])

func item_name(id: String) -> String:
	if id.begins_with("#"): return "Any " + id.substr(1).capitalize().to_lower()
	return items.get(id, {}).get("name", id)

## Builds the terrain generator for one planet or station.
func make_world(planet: String) -> GlobeWorld:
	var w := GlobeWorld.new()
	var cfg := world_settings(planet)
	cfg.seed += int(turns.get(planet, 0)) * 7919
	w.configure(cfg)
	return w

## Does this rock give something that stone tools and furnaces can be made of?
func _is_cobble(id: String) -> bool:
	return blocks[bid(id)].get("drops", []).any(func(d): return matches("#cobble", d.item))

## Everything that decides what the ground looks like, apart from the C++ code. Saves compare it to notice new terrain.
func world_settings(planet: String) -> Dictionary:
	var p: Dictionary = planets[planet_index[planet]]
	var cfg := {"width": p.width, "depth": p.depth, "wrap": not Space.flat(p), "kind": 4 if p.get("floating", false) else KINDS[p.kind], "seed": 7331 + p.index * 977,
		"bedrock": bid("bedrock"), "stone": bid(p.biomes[0].rock) if not p.get("biomes", []).is_empty() else bid("stone"),
		"water": bid("water") if p.get("liquid") == "water" or p.get("floating", false) else 0, "sea_rgb": Color(p.get("water_color", "#2b62ae")).to_rgba32() >> 8, "sand": bid("sand") if planet == "earth" else 0, "ice": bid("ice")}
	if p.has("seed"): cfg.seed = int(p.seed) # its land does not depend on its number
	if p.kind == "station": cfg.merge({"layout": Station.layout(), "layout_blocks": Station.block_ids()})
	if p.kind == "belt": cfg.merge({"rock_fill": p.rocks.fill, "rock_min": p.rocks.size[0], "rock_max": p.rocks.size[1], "rock_kinds": p.rocks.kinds.map(func(k): return {"share": float(k.share),
		"rock": bid(k.rock), "vein": bid(k.vein), "crust": bid(k.crust), "gem": bid(k.get("gem")), "gems": k.get("gems", 0.0), "hollow": k.get("hollow", 0.0),
		"ores": k.ores.map(func(o): return {"block": bid(o[0]), "share": o[1], "size": o[2], "deep": o[3] if o.size() > 3 else 0.0})})})
	if planet == "earth": cfg.merge({"s_iron": bid("iron_ore"), "s_copper": bid("copper_ore"), "s_coal": bid("coal_ore"), "s_log": bid("oak_log"), "s_leaves": bid("oak_leaves"), "s_food": bid("berry_bush")})
	if planet == "oruna": cfg.merge({"s_iron": bid("violet_iron_ore"), "s_copper": bid("violet_copper_ore"), "s_coal": bid("ember_ore"), "s_log": bid("goldleaf_log"), "s_leaves": bid("goldleaf_leaves"), "s_food": bid("ember_bush")})
	var path := "res://data/%s.map" % planet
	if FileAccess.file_exists(path):
		var raw := FileAccess.get_file_as_bytes(path).decompress_dynamic(64000000, FileAccess.COMPRESSION_GZIP)
		cfg.map_w = raw.decode_u32(0)
		cfg.map_h = raw.decode_u32(4)
		var n: int = cfg.map_w * cfg.map_h
		cfg.height_map = raw.slice(8, 8 + n)
		cfg.biome_map = raw.slice(8 + n, 8 + n * 2)
	var bi := {}
	var bs: Array = p.get("biomes", [])
	for i in bs.size(): bi[bs[i].id] = i
	var out := []
	for b in bs:
		var o := {"top": bid(b.top), "under": bid(b.under), "rock": bid(b.rock), "quarry": bid(b.rock if _is_cobble(b.rock) else p.biomes[0].rock), "trees": [], "patches": [], "plants": _plants(b.get("plants", []), 0.5),
			"heads": _bids(b.get("heads", [])), "strata": _bids(b.get("strata", [])), "snow": bid(b.get("snow")), "crack_fill": bid(b.get("crack_fill")), "lava": bid(b.get("lava"))}
		for k in ["isles", "arches", "rock_y", "snow_y", "sea", "floes"]: if b.has(k): o[k] = b[k]
		var land := PackedFloat32Array()
		for k in LANDS: land.append(b.get("land", {}).get(k, 0.0))
		o.land = land
		if b.has("giant"): o.merge({"giant": b.giant.chance, "giant_log": bid(b.giant.log), "giant_leaves": bid(b.giant.leaves), "giant_other": bid(b.giant.get("other")), "giant_size": b.giant.get("size", 1.0)})
		if b.has("tower"): o.tower = bid(b.tower)
		if b.has("zone"): o.zone = int(b.zone)
		if b.has("mix"): o.mix = b.mix.map(func(q): return {"top": bid(q.top), "under": bid(q.get("under")), "share": q.share, "size_blocks": int(q.size_blocks), "rock": q.get("rock", false)})
		for t in b.get("trees", []): o.trees.append({"kind": TREES.get(t.kind, 0), "log": bid(t.log), "leaves": bid(t.get("leaves")), "density": t.density})
		for q in b.get("patches", []): o.patches.append({"biome": bi[q.biome], "share": q.share, "size_blocks": int(q.size_blocks)})
		for f in b.get("features", []):
			if f.kind == "dome": o.merge({"dome": bid(f.block), "dome_min": int(f.radius[0]), "dome_max": int(f.radius[1])})
		out.append(o)
	cfg.biomes = out
	var ores := []
	for o in p.get("ores", []):
		var mask := -1
		if o.get("biomes") != null:
			mask = 0
			for b in o.biomes: mask |= 1 << int(bi[b])
		var hosts := {}
		for h in o.get("hosts", {}): hosts[bid(h)] = bid(o.hosts[h])
		ores.append({"block": bid(o.block), "min_y": int(o.min_y), "max_y": int(o.max_y), "vein": int(o.vein), "per_chunk": float(o.per_chunk), "wall": float(o.get("wall", 0.0)), "hosts": hosts, "biomes": mask})
	cfg.ores = ores
	cfg.sites = sites[planet]
	cfg.bands = bs.size() - bs.filter(func(b): return b.get("only", false)).size()
	for k in p.get("ground", {}): cfg[k] = bid(p.ground[k]) if p.ground[k] is String else int(p.ground[k])
	cfg.beds = _bids(p.get("beds", []))
	cfg.deep_beds = _bids(p.get("deep_beds", []))
	cfg.geodes = p.get("geodes", []).map(func(q): return {"shell": bid(q.shell), "lining": bid(q.lining), "min_y": int(q.min_y), "max_y": int(q.max_y), "chance": float(q.chance)})
	cfg.caves = p.get("caves", []).map(func(c): return {"share": c.share, "wall": bid(c.get("wall")), "floor": bid(c.floor), "ceil": bid(c.ceil), "floor2": bid(c.get("floor2")), "ceil2": bid(c.get("ceil2")), "min_y": int(c.min_y), "max_y": int(c.max_y), "grows": _plants(c.grows), "hangs": _plants(c.hangs)})
	cfg.scatter = _scatter(p.get("scatter", []), bi)
	cfg.hidden = _scatter(p.get("hidden", []), bi)
	cfg.wonders = wonders.filter(func(q): return q.planet == planet and WONDERS.has(q.kind)).map(func(q): return _wonder(q, bi))
	cfg.planet = planet
	cfg.blocks = block_id
	cfg.places = _built(planet)
	return cfg

func _scatter(l: Array, bi: Dictionary) -> Array:
	var scatter := []
	for q in l:
		var f := _wonder(q, bi)
		f.merge({"r": q.r[0], "r2": q.r[1], "h": q.h[0], "h2": q.h[1], "chance": q.chance}, true)
		if q.has("y"): f.merge({"y": int(q.y[0]), "y2": int(q.y[1])}, true)
		if q.get("biomes") != null:
			f.biomes = 0
			for b in q.biomes: f.biomes |= 1 << int(bi[b])
		if q.has("box"): f.box = bid(q.box)
		if q.has("grows"): f.merge({"grows": TREES.get(q.grows.kind, 0), "log": bid(q.grows.log), "leaves": bid(q.grows.get("leaves"))})
		scatter.append(f)
	return scatter

func _bids(l: Array) -> PackedInt32Array: return PackedInt32Array(l.map(func(n): return bid(n)))
func _plants(l: Array, much := 1.0) -> Array:
	return l.map(func(q): return {"block": bid(q.block), "tip": bid(q.get("tip")), "density": q.density * much, "tall": int(q.get("tall", 1)), "clump": q.get("clump", false), "floats": q.get("floats", false)})
func _wonder(q: Dictionary, bi: Dictionary) -> Dictionary:
	var f := {"kind": WONDERS[q.kind], "x": int(q.get("x", 0)), "z": int(q.get("z", 0)), "biome": int(bi.get(q.get("biome", ""), -1)), "a": bid(q.get("a")), "b": bid(q.get("b")), "c": bid(q.get("c"))}
	for k in ["r", "h", "len", "ux", "uz", "sharp"]: if q.has(k): f[k] = q[k]
	if q.has("y") and not q.y is Array: f.y = int(q.y)
	return f

func biome_info(planet: String, i: int) -> Dictionary:
	var b: Array = planets[planet_index[planet]].get("biomes", [])
	return b[i] if i >= 0 and i < b.size() else {}
