class_name Pads
## Sizes and looks of vehicle pads and the landing pad, the same for the server and the game.

const HALF := {"rover": Vector2i(2, 3), "hovercraft": Vector2i(2, 3), "otter": Vector2i(2, 4), "gull": Vector2i(2, 4), "landing_pad": Vector2i(8, 8)}

## Vehicles that lie in the water: how deep, and how much water their dock needs below it, in blocks.
const WET := {"otter": [1.3, 4], "gull": [0.42, 2]}

static var _yards := {}
## The landing yards of towns, as landing pads for everybody: "yard" in data/towns.json. b: only those of one world.
static func yards(b: int) -> Array:
	if _yards.is_empty():
		for t in Towns.all().values(): if t.has("yard"):
			var i: int = Data.planet_index[t.world]
			_yards.get_or_add(i, []).append({"id": "yard:" + t.id, "b": i, "pos": [float(t.yard[0]), float(t.yard[1]), float(t.yard[2])], "yaw": float(t.yard[3]), "item": "landing_pad", "owner": "", "veh": "", "cells": [], "town": t.id})
		_yards.get_or_add(-1, [])
	return _yards.get(b, []).filter(func(q: Dictionary) -> bool: return not Data.places_off.has(q.town))

## Blocks from the middle to the side and to the front.
static func half(item: String) -> Vector2i: return HALF.get(item, Vector2i(2, 3))

## What a pad puts at a place of the land it replaces. dy 0 is the deck itself, above it is air, below a foundation.
static func block(item: String, yaw: float, dx: int, dy: int, dz: int) -> int:
	if dy > 0: return 0
	if dy < 0: return Data.bid("pad_edge")
	var h := half(item)
	if absf(sin(yaw)) > 0.5: h = Vector2i(h.y, h.x)
	var edge := absi(dx) == h.x or absi(dz) == h.y
	if item == "landing_pad":
		if edge and (absi(dx) == h.x and absi(dz) in [0, h.y] or absi(dz) == h.y and absi(dx) == 0): return Data.bid("pad_lamp")
	elif absi(dx) == h.x and absi(dz) == h.y: return Data.bid("pad_lamp")
	return Data.bid("pad_edge" if edge else "pad_deck")
