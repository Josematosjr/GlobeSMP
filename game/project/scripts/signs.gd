class_name Signs
## Signs people write on: how much fits, which letters are allowed, and where the words are on the board. Used by both sides.
## Rules: server/part_signs.gd. Shapes: client/models_signs.gd. Data: design/tools/make_signs.py.

const LINES := 4
const LONG := 20 ## letters in a line
const CELL := 64 ## blocks, the size of the squares in which players hear about signs. Every world is a whole number of them around.
const MOST := 200 ## signs with words in one square
const GLOW := "lumite" ## makes the words shine, and takes the shine off again

const DARK := Color("2c1d14")
const PALE := Color("f6ecd6")

static func is_one(id: int) -> bool: return id > 0 and Data.blocks[id].get("use", "") == "sign"
static func on_wall(id: int) -> bool: return Data.blocks[id].flipped == 1
## The way the front looks, around the upright axis.
static func angle(id: int) -> float: return Data.blocks[id].turn * PI / 2 + (PI / 4 if Data.blocks[id].lit and not on_wall(id) else 0.0)
## 0 when this place, seen from the middle of the sign, is in front of it, 1 behind it. On a wall there is only a front.
static func side(id: int, from: Vector3) -> int: return 0 if on_wall(id) or Vector3(sin(angle(id)), 0, cos(angle(id))).dot(from) >= 0 else 1

static func key(b: int, x: int, y: int, z: int) -> String: return "%d:%d:%d:%d" % [b, posmod(x, Data.planets[b].width), y, z]
static func cell(b: int, x: int, z: int) -> String: return "%d:%d:%d" % [b, posmod(x, Data.planets[b].width) >> 6, z >> 6]
static func cell_of(k: String) -> String:
	var q := k.split(":")
	return cell(int(q[0]), int(q[1]), int(q[3]))

## Four lines out of whatever a game sent. What could hide, turn around or pile up over other text is left out.
static func clean(v: Variant) -> Array:
	var out := []
	for i in LINES:
		var t := ""
		if (v is Array or v is PackedStringArray) and i < v.size() and v[i] is String:
			for ch in v[i].left(200):
				if t.length() >= LONG: break
				if _fine(ch.unicode_at(0)): t += ch
		out.append(t.strip_edges())
	return out

static func _fine(u: int) -> bool:
	if u < 32 or (u >= 0x7f and u < 0xa0) or u == 0xad: return false
	for r in [[0x300, 0x36f], [0x483, 0x489], [0x61c, 0x61c], [0x115f, 0x1160], [0x180b, 0x180f], [0x1ab0, 0x1aff], [0x1dc0, 0x1dff], [0x200b, 0x200f], [0x2028, 0x202e], [0x2060, 0x206f],
			[0x20d0, 0x20ff], [0x3164, 0x3164], [0xd800, 0xf8ff], [0xfdfd, 0xfdfd], [0xfe00, 0xfe2f], [0xfeff, 0xfeff], [0xffa0, 0xffa0], [0xfff0, 0xffff], [0xe0000, 0x10ffff]]:
		if u >= r[0] and u <= r[1]: return false
	return true

static func blank(lines: Array) -> bool: return lines.all(func(t): return t == "")

## The colour of the words: a dye ("red"), or without one dark on light wood and light on dark wood.
static func ink(id: int, dye: String) -> Color:
	if dye != "": return Color(Data.item(dye + "_dye").get("color", "#ffffff"))
	return DARK if contrast(DARK, Color(Data.blocks[id].tints[0])) > contrast(PALE, Color(Data.blocks[id].tints[0])) else PALE

## How well one colour can be read on another, from 1 to 21, as web pages measure it.
static func contrast(a: Color, b: Color) -> float:
	var x := a.srgb_to_linear().get_luminance() + 0.05
	var y := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(x, y) / minf(x, y)
