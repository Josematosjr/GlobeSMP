class_name Crest
extends RefCounted
## The emblem of a nation: a shape and two colours out of Look.DYES. Painted here for everybody: the badge over a
## head, clothes, flags, the map, the launcher. A nation keeps it as {"shape", "a", "b"}.

const SHAPES := ["Shield", "Sun", "Peak", "Wave", "Star", "Tree", "Ring", "Cross", "Chevron", "Moon", "Anvil", "Wing"]
const NONE := 255 ## what a person without a nation carries
const SIDE := 16 ## the shapes are drawn on 16 x 16 and scaled without blur

## 16 rows of 16: '#' is the second colour on a field of the first, inside the outline of the badge.
const ART := {
	"Shield": ["................", "................", "................", "....########....", "....########....", "....########....", "....########....", "....########....", ".....######.....", ".....######.....", "......####......", ".......##.......", "................", "................", "................", "................"],
	"Sun": ["................", ".......##.......", "..#....##....#..", "...#........#...", ".....######.....", "....########....", "....########....", ".##.########.##.", ".##.########.##.", "....########....", "....########....", ".....######.....", "...#........#...", "..#....##....#..", ".......##.......", "................"],
	"Peak": ["................", "................", "................", ".......##.......", "......####......", "......####......", ".....######.....", ".....######..#..", "....########.##.", "....#########.#.", "...###########..", "...############.", "..#############.", "..#############.", "................", "................"],
	"Wave": ["................", "................", "................", "..##......##....", ".####....####...", "##..##..##..##..", "#....####....###", "......##......##", "..##......##....", ".####....####...", "##..##..##..##..", "#....####....###", "......##......##", "................", "................", "................"],
	"Star": ["................", ".......##.......", ".......##.......", "......####......", "......####......", ".##############.", "..############..", "...##########...", "....########....", "....########....", "...####..####...", "...###....###...", "..###......###..", "..#..........#..", "................", "................"],
	"Tree": ["................", "......####......", ".....######.....", "....########....", "...##########...", "...##########...", "..############..", "..############..", "...##########...", "....########....", ".......##.......", ".......##.......", ".......##.......", "......####......", "................", "................"],
	"Ring": ["................", "................", ".....######.....", "...##########...", "...###....###...", "..###......###..", "..##........##..", "..##........##..", "..##........##..", "..##........##..", "..###......###..", "...###....###...", "...##########...", ".....######.....", "................", "................"],
	"Cross": ["................", "................", "......####......", "......####......", "......####......", "......####......", "..############..", "..############..", "..############..", "..############..", "......####......", "......####......", "......####......", "......####......", "................", "................"],
	"Chevron": ["................", "................", ".......##.......", "......####......", ".....######.....", "....###..###....", "...###....###...", "..###..##..###..", "..##..####..##..", "......####......", ".....######.....", "....###..###....", "...###....###...", "..###......###..", "................", "................"],
	"Moon": ["................", "................", "......#####.....", "....####........", "...####.........", "..####..........", "..####..........", "..####..........", "..####..........", "..#####.........", "...#####......#.", "....########.##.", ".....#########..", ".......#####....", "................", "................"],
	"Anvil": ["................", "................", "................", "..#############.", "..############..", "...##########...", ".....#######....", "......#####.....", "......#####.....", "......#####.....", ".....#######....", "....#########...", "...###########..", "...###########..", "................", "................"],
	"Wing": ["................", "................", "..............#.", "............###.", "..........#####.", "........######..", "......########..", "....#########...", "..###########...", "....########....", "......######....", "........###.....", "..........#.....", "................", "................", "................"],
}

## The outline every badge has: a shield with a flat top. True inside.
static func inside(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x > 15 or y > 15: return false
	if y < 10: return true
	var cut := y - 9 # the lower corners are cut away towards the point
	return x >= cut and x <= 15 - cut

static func color(i: int) -> Color: return Color(Look.DYES[clampi(i, 0, Look.DYES.size() - 1)])

## The colour of one of its 16 x 16 points, see-through outside the badge.
static func at(shape: int, a: int, b: int, x: int, y: int) -> Color:
	if shape < 0 or shape >= SHAPES.size() or not inside(x, y): return Color.TRANSPARENT
	var rim := not (inside(x - 1, y) and inside(x + 1, y) and inside(x, y - 1) and inside(x, y + 1))
	if rim: return color(a).darkened(0.45)
	var c := color(b) if ART[SHAPES[shape]][y][x] == "#" else color(a)
	return c.lightened(0.12) if y < 2 else c # a little light from above

## Paints the emblem into `rect` of an image. Shape NONE, or one that doesn't exist, paints nothing.
static func paint(img: Image, rect: Rect2i, shape: int, a: int, b: int) -> void:
	if shape < 0 or shape >= SHAPES.size(): return
	var art: Array = ART[SHAPES[shape]]
	var ca := color(a)
	var cb := color(b)
	var edge := ca.darkened(0.45)
	for y in rect.size.y:
		var sy := y * SIDE / rect.size.y
		for x in rect.size.x:
			var sx := x * SIDE / rect.size.x
			if not inside(sx, sy): continue
			var rim := not (inside(sx - 1, sy) and inside(sx + 1, sy) and inside(sx, sy - 1) and inside(sx, sy + 1))
			var c := edge if rim else (cb if art[sy][sx] == "#" else ca)
			if not rim and sy < 2: c = c.lightened(0.12) # a little light from above
			var px := rect.position.x + x
			var py := rect.position.y + y
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height(): img.set_pixel(px, py, c)

static var _made := {}
## The emblem as a picture, 16 x 16 times `scale`. Kept, so asking every frame is fine.
static func tex(shape: int, a: int, b: int, scale := 2) -> ImageTexture:
	var key := (shape << 20) | (a << 12) | (b << 4) | scale
	if not _made.has(key):
		var img := Image.create(SIDE * scale, SIDE * scale, false, Image.FORMAT_RGBA8)
		paint(img, Rect2i(0, 0, SIDE * scale, SIDE * scale), shape, a, b)
		_made[key] = ImageTexture.create_from_image(img)
	return _made[key]

## The emblem of a nation as it is sent to every game, with a plain shield for nations from before emblems.
static func of(n: Dictionary) -> Dictionary:
	if n.has("emblem"): return n.emblem
	var best := 0
	var c := Color(n.get("color", "#2f8f8a"))
	for i in Look.DYES.size():
		var d := Color(Look.DYES[i])
		var e := Color(Look.DYES[best])
		if absf(d.r - c.r) + absf(d.g - c.g) + absf(d.b - c.b) < absf(e.r - c.r) + absf(e.g - c.g) + absf(e.b - c.b): best = i
	return {"shape": 0, "a": best, "b": 0}
static func tex_of(n: Dictionary, scale := 2) -> ImageTexture:
	var e := of(n)
	return tex(int(e.shape), int(e.a), int(e.b), scale)
