class_name Glyph
extends RefCounted
## Small pixel pictures for the screens: hearts, food, air and the tabs. One letter is one pixel.

const INK := {"#": Color(0.02, 0.03, 0.08), "r": Color("e8404a"), "R": Color("ff8b8b"), "d": Color("a5222f"), "o": Color("e08a35"), "O": Color("ffc46b"), "b": Color("9a5320"), "w": Color("f3efe2"),
	"c": Color("5ce1ff"), "C": Color("d8f8ff"), "n": Color("2b6fc0"), "g": Color("8fa3c8"), "G": Color("eaf0ff"), "e": Color("1c2747"), "y": Color("ffa63d"), "v": Color("8b5cf6"), "l": Color("4f8f3c"), "L": Color("8fcf6a")}
const ART := {
	"heart": [" ##  ## ", "#rr##rr#", "#rRrrrr#", "#rrrrrr#", " #rrrr# ", " #drrd# ", "  #dd#  ", "   ##   "],
	"food": ["  ####  ", " #oOoo# ", "#oOooob#", "#ooooob#", " #oobb# ", "  ##b#w#", "    #ww#", "     ## "],
	"air": ["  ####  ", " #cCcc# ", "#cCcccc#", "#ccccccn", "#ccccnn#", " #ccnn# ", "  ####  ", "        "],
	"bag": ["   gGGg   ", "  g    g  ", " GGGGGGGG ", "GGgGGGGgGG", "GgggggggGG", "GG      GG", "GG gyyg GG", "GG gyyg GG", "GG      GG", " GGGGGGGG "],
	"games": ["  vvvv    ", " vvvvvvccc", " vvOOvvCcc", " vOyyOvcCc", " vOyyOvcCc", " vvOOvvccC", " vvvvvvccc", " vvvvvvcc ", "  vvvv    ", "          "],
	"map": ["GG  gg  GG", "GGG ggg GG", "GGGGgggGGG", "GcGGggyGGG", "GGcGggGyGG", "GGGcggGGGG", "GGcGggGrGG", "GGGGgggGGG", " GG  gg GG", "     g   G"],
	"flag": [" gyyyyyy  ", " gyyyyyyy ", " gyyyyyyyy", " gyyyyyyyy", " gyyyyyyy ", " g   yyy  ", " g        ", " g        ", " g        ", "ggg       "],
	"people": ["  GG      ", " GGGG  gg ", " GGGG gggg", "  GG  gggg", " GGGG  gg ", "GGGGGG ggg", "GGGGGGgggg", "GGGGGGgggg", "GG  GG g g", "GG  GG g g"],
	"gear": ["    GG    ", " GG GG GG ", " GGGGGGGG ", "  GG  GG  ", "GGG    GGG", "GGG    GGG", "  GG  GG  ", " GGGGGGGG ", " GG GG GG ", "    GG    "],
	"damage": ["       GG", "      GGg", "     GGg ", " g  GGg  ", " yyGGg   ", "  yyg    ", " byyy    ", "bb  y    ", "b        "],
	"speed": ["  gggg   ", " gGGGGg  ", "gGGrGGGg ", "gGGrGGGg ", "gGGrrrGg ", "gGGGGGGg ", " gGGGGg  ", "  gggg   ", "         "],
	"tool": ["  GGGG   ", "    gGG  ", "     bGG ", "    bb GG", "   bb  gG", "  bb   gG", " bb     G", "bb       ", "b        "],
	"wrench": ["  G  G   ", " GG  GG  ", " GGg GG  ", " gGGGGG  ", "  gGGGG  ", "    gGGG ", "     gGGG", "      gGG", "       gg"],
	"cross": ["d     d  ", "rr   rr  ", " rr rr   ", "  rrr    ", "  rrr    ", " rr rr   ", "rr   rr  ", "d     d  ", "         "],
	"star": ["    y    ", "    y    ", "   yOy   ", "yyyOOOyyy", " yyOOOyy ", "  yyOyy  ", "  yyyyy  ", " yyy yyy ", " y     y "],
	"armor": ["nnnnnnnn ", "nccccccn ", "ncCccccn ", "ncCccccn ", "ncccccnn ", " ncccnn  ", "  nnnn   ", "   nn    ", "         "],
	"time": ["yyyyyyy  ", " gOOOg   ", " gOOOg   ", "  gOg    ", "   g     ", "  gyg    ", " gyOyg   ", " gOOOg   ", "yyyyyyy  "],
	"light": ["   yyy   ", "  yOOOy  ", " yOOOOOy ", " yOOGOOy ", " yOOOOOy ", "  yOOOy  ", "   ggg   ", "   ggg   ", "    g    "],
	"water": ["    c    ", "   ccc   ", "   cCc   ", "  cCccc  ", " ccCcccc ", " cCccccn ", " cccccnn ", "  ccnnn  ", "   nnn   "],
	"fuel": ["    r    ", "   rr    ", "   ryr   ", "  ryyrr  ", " rryyyr  ", " ryyOyyr ", " ryOOOyr ", "  rOOyr  ", "   rrr   "],
	"skull": ["  GGGGG  ", " GGGGGGG ", "GGGGGGGGG", "GrrGGGrrG", "GrrGGGrrG", "GGGG#GGGG", " GGGGGGG ", "  G G G  ", "  G G G  "],
	"seat": ["gg       ", "gG       ", "gG       ", "gG       ", "gGGGGGg  ", "gGGGGGg  ", " ggggggg ", " g    g  ", " g    g  "],
	"box": ["bbbbbbbbb", "booobooob", "booobooob", "bbbbybbbb", "boooyooob", "booooooob", "booooooob", "booooooob", "bbbbbbbbb"],
	"leaf": ["      ll ", "    llLl ", "   lLLll ", " llLLLl  ", " lLLlLl  ", " lLlLl   ", " llLl    ", " llll    ", "ll       "],
	"bed": ["g        ", "g        ", "gGG rrrr ", "gGGrrrrrr", "grrrrrrrr", "ggggggggg", "g       g", "g       g", "         "],
	"home": ["    #    ", "   #y#   ", "  #yOy#  ", " #yOOOy# ", "#yOOOOOy#", "#yyGGGyy#", " #GGGGG# ", " #GnGnG# ", " #GGbGG# ", " #GGbGG# ", " ####### "],
	"durability": [" GGGGGGG ", "gGGGGGGGg", "  ggggg  ", "   ggg   ", "   ggg   ", "  ggggg  ", " GGGGGGG ", " GGGGGGG ", "         "],
	"pin": ["  GGG  ", " GGGGG ", "GG   GG", "GG   GG", " GGGGG ", "  GGG  ", "   G   ", "   G   "],
	"arrow": ["    c    ", "    c    ", "   cCc   ", "   cCc   ", "  cCCCc  ", "  cCCCc  ", " cCCcCCc ", " cCc cCc ", "cc     cc"],
	"orbits": ["              ", "    gggggg    ", "  gg      gg  ", " g          c ", "g     yy     g", "g    yOOy    g", "g    yOOy    g", "g     yy     g", " g          g ", "  gg      gg  ", "    gggggg    ", "              "],
	"m_nature": ["    G    ", "   GGG   ", "   GGG   ", "  lGGgl  ", "  llggl  ", " lllllll ", " lllllll ", "lllllllll", "lllllllll"],
	"m_town": ["    y    ", "   yyy   ", "  yyyyy  ", " yyyyyyy ", "yyyyyyyyy", " OOOOOOO ", " OOeOeOO ", " OOeOOOO ", " OOeOOOO "],
	"m_ruin": ["ggggggggg", " GGGGGGG ", " G G G G ", " G G G G ", " G G G G ", " G G G G ", " G G G G ", " GGGGGGG ", "ggggggggg"],
	"m_works": ["      cc ", "  c   cc ", " cc c cc ", " cccc cc ", "ccccccccc", "ccccccccc", "ceccecece", "ccccccccc", "ccccccccc"],
	"m_cave": ["   ggg   ", "  ggggg  ", " ggggggg ", " ggeeegg ", "ggeeeeegg", "ggeeeeegg", "geeeeeeeg", "geeeeeeeg", "geeeeeeeg"],
	"lock": ["   gggg   ", "  gg  gg  ", "  g    g  ", "  g    g  ", " yyyyyyyy ", " yyyyyyyy ", " yyyOOyyy ", " yyyOOyyy ", " yyyyyyyy ", " yyyyyyyy "],
	"key": ["  yyy     ", " yy yy    ", " y   y    ", " yy yyyyyy", "  yyy  y y", "       y y", "          "],
	"pass": ["GGGGGGGGGG", "G nn     G", "G nn ggg G", "GnnnnggggG", "GnnnnggggG", "G        G", "G gggggy G", "G gggg yyG", "G      y G", "GGGGGGGGGG"],
	"hands": ["          ", "  gg  GG  ", " gggggGGG ", "gggggGGGGG", "ggggGGGGGG", " ggggGgGG ", "  gGgGgG  ", "   GgGg   ", "    gG    ", "          "],
	"quest": [" GGGGGGG ", "GwwwwwwwG", " wwwwwww ", " wbbbbww ", " wwwwwww ", " wbbbbbw ", " wwwwwww ", " wbbbwrr ", "GwwwwwrrG", " GGGGGGG "],
	"camera": ["   ggg   ", "ggggggggg", "gGGGGGGyg", "gGGcccGGg", "gGccCccGg", "gGccccnGg", "gGGcnnGGg", "ggggggggg", "         "],
	"fish": ["         ", "   ccc  c", " cCCcccnc", "cCeCcccnn", "ccccccccn", " cccccnnc", "   nnn  c", "         ", "         "],
	"music": ["   OOOOO ", "   OyyyO ", "   O   O ", "   O   O ", "   O   O ", " OOO OOO ", "OyyOOyyO ", "OyyOOyyO ", " OO  OO  "],
	"check": ["        L", "       LL", "      LL ", "L    LL  ", "LL  LL   ", " LLLL    ", "  LL     ", "         ", "         "],
	"taxi": ["   OOO   ", "  yyyyy  ", " yeeeeey ", "yyeeeeeyy", "yyyyyyyyy", "yOOyyyOOy", "yyyeeeyyy", "yyyyyyyyy", " e     e "],
	"sos": ["y       y", " y  r  y ", "    r    ", "   rrr   ", "   rRr   ", "  rrRrr  ", "  ggggg  ", " ggggggg ", "         "],
	"r_explorer": ["  ccccc  ", " cGGGGGc ", "cGGGGrGGc", "cGGGrrGGc", "cGGgGrGGc", "cGGggGGGc", "cGgGGGGGc", " cGGGGGc ", "  ccccc  "],
	"r_naturalist": ["   LL    ", "  LLLL l ", " LLlLL ll", " LlLLLlll", "  LLL lLl", "   l  ll ", "   l ll  ", "   lll   ", "   ll    "],
	"r_merchant": ["    y    ", "yyyyyyyyy", " y  y  y ", " O  y  O ", "OOO y OOO", "OOO y OOO", " O  y  O ", "   yyy   ", "  yyyyy  "],
	"r_architect": ["    v    ", "   vvv   ", "   v v   ", "  vv vv  ", "  v   v  ", " vvvvvvv ", " v     v ", "vv     vv", "v       v"],
	"r_guardian": ["nnnnnnnnn", "nccccCCCn", "nccccCCCn", "nccccCCCn", "nCCCCcccn", "nCCCCcccn", " nCCCccn ", "  nCCcn  ", "   nnn   "],
	"r_champion": ["OOOOOOOOO", "O OyyyO O", "O OyyyO O", " OOyyyOO ", "   yyy   ", "    y    ", "    y    ", "   yyy   ", "  bbbbb  "],
	"r_hunter": ["    r    ", "  rrrrr  ", " r  r  r ", " r     r ", "rrr r rrr", " r     r ", " r  r  r ", "  rrrrr  ", "    r    "],
	"r_miner": [" GGGGG   ", "GGgggGGG ", "      bGG", "     bbgG", "    bb  G", "   bb   G", "  bb     ", " bb      ", "bb       "],
	"r_diplomat": ["       ww", "  www www", " wwwwwwww", "wwewwwww ", " wwwwww  ", "  wwww l ", "   ww lL ", "  w w ll ", "      l  "],
	"r_veteran": [" n rrr n ", " n rrr n ", "  nrrrn  ", "   nnn   ", "  yyyyy  ", " yyOOOyy ", " yOOOOOy ", " yyOOOyy ", "  yyyyy  "],
	"scissors": ["GG     GG", " GG   GG ", "  GG GG  ", "   GGG   ", "   gGg   ", "  yy yy  ", " y  y  y ", " y  y  y ", "  yy yy  "],
	"shirt": ["  vv   vv  ", " vvvv vvvv ", "vvvvvvvvvvv", "vv vvOvv vv", "v  vvOvv  v", "   vvOvv   ", "   vvOvv   ", "   vvOvv   ", "   vvvvv   "],
	"gem": ["  CCccc  ", " CCccccn ", "CCcccccnn", "ccccccnnn", " ccccnnn ", "  cccnn  ", "   ccn   ", "    c    ", "         "],
	"anvil": ["          ", "GGGGGGGGG ", " gGGGGGGGG", "  gGGGGG  ", "    gG    ", "    gG    ", "   gGGG   ", "  gGGGGG  ", " ggggggggg", "          "],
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
