class_name NightLights
extends RefCounted
## Light that players place, as it can be seen from space. Every world is divided into cells and every cell holds
## one brightness. Nothing of this is saved: at start it is worked out again from the saved blocks.
## Lamps of built places and what shines in nature come from the generator, see GlobeWorld.sky_image.

const W := 1536
const H := 768
const SEND_EVERY := 5.0
var server
var sums: Array[Dictionary] = [] ## body -> {column: light in it}
var cells: Array[Dictionary] = [] ## body -> {cell: light in it}
var todo := {} ## [body, column] -> true
var fresh := {} ## body -> {cell: true}, not sent yet
var wait := SEND_EVERY
var turn := {} ## body -> how often it changed, so the launcher's picture is only made again when needed

func _init(s) -> void:
	server = s
	for b in Data.planets.size():
		sums.append({})
		cells.append({})
		turn[b] = 0
	for r in s.store.db.query("SELECT body, cx, cz FROM chunks"):
		var b: int = Data.planet_index.get(r.body, -1)
		if b >= 0 and Data.planets[b].kind != "station": todo[[b, Vector2i(int(r.cx), int(r.cz))]] = true

## A block changed. was: the block before, if known.
func changed(b: int, x: int, z: int, id: int) -> void:
	if Data.planets[b].kind == "station": return
	var c := Vector2i(posmod(x, Data.planets[b].width) >> 5, z >> 5)
	if int(Data.blocks[id].get("light", 0)) > 5 or sums[b].has(c): todo[[b, c]] = true

static func cell(pl: Dictionary, c: Vector2i) -> int:
	return clampi((c.y * 32 + 16) * H / int(pl.depth), 0, H - 1) * W + clampi((c.x * 32 + 16) * W / int(pl.width), 0, W - 1)

func tick(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	for k in todo.keys():
		if Time.get_ticks_usec() - t0 > 1500: break
		todo.erase(k)
		var b: int = k[0]
		var c: Vector2i = k[1]
		var now: int = server.world(b).lamps(c.x, c.y)
		var was: int = sums[b].get(c, 0)
		if now == was: continue
		if now: sums[b][c] = now
		else: sums[b].erase(c)
		var i := cell(Data.planets[b], c)
		var sum: int = cells[b].get(i, 0) + now - was
		if sum > 0: cells[b][i] = sum
		else: cells[b].erase(i)
		if not fresh.has(b): fresh[b] = {}
		fresh[b][i] = true
	wait -= dt
	if wait > 0.0 or fresh.is_empty(): return
	wait = SEND_EVERY
	var out := {}
	for b in fresh:
		out[b] = pack(b, fresh[b].keys())
		turn[b] += 1
	fresh.clear()
	server.broadcast("lights", out)

static func level(sum: int) -> int: return int(255.0 * (1.0 - exp(-sum / 90.0)))
## One number per cell: brightness in the top bits, the cell below them.
func pack(b: int, list: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in list: out.append(level(cells[b].get(i, 0)) << 21 | i)
	return out
func everything() -> Dictionary:
	var out := {}
	for b in cells.size(): if cells[b]: out[b] = pack(b, cells[b].keys())
	return out

# ------------------------------------------------------------------ pictures for the launcher
## sky: GlobeWorld.sky_image(W, H), made on another thread. The ground carries its height in alpha.
static func ground_png(sky: PackedByteArray) -> PackedByteArray:
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, GlobeWorld.sky_pixels(sky, PackedInt32Array(), "ground")).save_png_to_buffer()
## What shines by itself, on black.
static func glow_png(sky: PackedByteArray, placed: PackedInt32Array) -> PackedByteArray:
	return Image.create_from_data(W, H, false, Image.FORMAT_RGB8, GlobeWorld.sky_pixels(sky, placed, "glow")).save_png_to_buffer()
