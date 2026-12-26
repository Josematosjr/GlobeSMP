class_name Glyph
extends RefCounted
## Small pixel pictures for the screens: hearts, food, air and the tabs. One letter is one pixel.

const INK := {"#": Color(0.02, 0.03, 0.08), "r": Color("e8404a"), "R": Color("ff8b8b"), "d": Color("a5222f"), "o": Color("e08a35"), "O": Color("ffc46b"), "b": Color("9a5320"), "w": Color("f3efe2"),
	"c": Color("5ce1ff"), "C": Color("d8f8ff"), "n": Color("2b6fc0"), "g": Color("8fa3c8"), "G": Color("eaf0ff"), "e": Color("1c2747"), "y": Color("ffa63d"), "v": Color("8b5cf6")}
const ART := {
	"heart": [" ##  ## ", "#rr##rr#", "#rRrrrr#", "#rrrrrr#", " #rrrr# ", " #drrd# ", "  #dd#  ", "   ##   "],
	"food": ["  ####  ", " #oOoo# ", "#oOooob#", "#ooooob#", " #oobb# ", "  ##b#w#", "    #ww#", "     ## "],
	"air": ["  ####  ", " #cCcc# ", "#cCcccc#", "#ccccccn", "#ccccnn#", " #ccnn# ", "  ####  ", "        "],
	"bag": ["   gGGg   ", "  g    g  ", " GGGGGGGG ", "GGgGGGGgGG", "GgggggggGG", "GG      GG", "GG gyyg GG", "GG gyyg GG", "GG      GG", " GGGGGGGG "],
	"map": ["GG  gg  GG", "GGG ggg GG", "GGGGgggGGG", "GcGGggyGGG", "GGcGggGyGG", "GGGcggGGGG", "GGcGggGrGG", "GGGGgggGGG", " GG  gg GG", "     g   G"],
	"flag": [" gyyyyyy  ", " gyyyyyyy ", " gyyyyyyyy", " gyyyyyyyy", " gyyyyyyy ", " g   yyy  ", " g        ", " g        ", " g        ", "ggg       "],
	"people": ["  GG      ", " GGGG  gg ", " GGGG gggg", "  GG  gggg", " GGGG  gg ", "GGGGGG ggg", "GGGGGGgggg", "GGGGGGgggg", "GG  GG g g", "GG  GG g g"],
	"gear": ["    GG    ", " GG GG GG ", " GGGGGGGG ", "  GG  GG  ", "GGG    GGG", "GGG    GGG", "  GG  GG  ", " GGGGGGGG ", " GG GG GG ", "    GG    "],
	"trade": ["    yy    ", "  yyyyyy  ", " yy yy yy ", " yy yy    ", "  yyyyyy  ", "    yy yy ", " yy yy yy ", "  yyyyyy  ", "    yy    ", "          "],
}
static var made := {}

static func tex(n: String) -> ImageTexture:
	if made.has(n): return made[n]
	var a: Array = ART[n]
	var im := Image.create(a[0].length(), a.size(), false, Image.FORMAT_RGBA8)
	for y in a.size(): for x in a[y].length(): if a[y][x] != " ": im.set_pixel(x, y, INK[a[y][x]])
	made[n] = ImageTexture.create_from_image(im)
	return made[n]

## A row of ten, like hearts: `v` of `most` filled, halves cut in the middle, empty ones dark.
static func row(on: Control, n: String, p: Vector2, v: float, most: float, side := 18.0, from_right := false) -> void:
	var t := tex(n)
	on.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 10:
		var at := p + Vector2((9 - i if from_right else i) * (side + 2), 0)
		var k := clampf(v / most * 10.0 - i, 0, 1)
		on.draw_texture_rect(t, Rect2(at, Vector2(side, side)), false, Color(0.09, 0.12, 0.22, 0.85))
		if k <= 0.02: continue
		var part := 1.0 if k > 0.75 else 0.5
		var x := (1.0 - part) if from_right else 0.0
		on.draw_texture_rect_region(t, Rect2(at + Vector2(side * x, 0), Vector2(side * part, side)), Rect2(t.get_width() * x, 0, t.get_width() * part, t.get_height()))
