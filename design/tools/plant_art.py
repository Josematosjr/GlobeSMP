"""Plants for make_textures.py: 16x16 pictures standing on the lower edge, made of bold two-pixel leaves in two flat
tones and square blossoms. Plants that stack (kelp, vines, stems) run from edge to edge so that pieces join."""
import numpy as np

GREEN, DARK, WOOD = "#5aa52c", "#3a8030", "#6b4a2e"


def draw(b, T):
    f = PLANTS.get(b["id"])
    if f is None: return None
    T.clear(); f(T, T.c, b)
    if b.get("light") and not T.glow.any(): T.glow[~T.hole] = 0.6
    return T


def box(T, x, y, w, h, c, t=0.0, g=None):
    for j in range(h):
        for i in range(w):
            T.px(x + i, y + j, c, t * .5 + (0.35 if j == 0 and h > 2 else (-0.55 if j == h - 1 and h > 2 else 0)), g)

def blade(T, x, h, c, lean=0, w=2, t=0.0, g=None, base=16):
    for k in range(h):
        xx = x + round(lean * k / max(h - 1, 1))
        for i in range(w):
            if k == h - 1 and w > 1 and i == (0 if lean > 0 else w - 1): continue     # pointed end
            T.px(xx + i, base - 1 - k, c, t + (1.15 if h > 4 and k >= h - 2 else (0.3 if k > h * .55 else (-0.2 if k > h * .3 else -0.95))), g)

def tuft(T, c, hs, w=2, t=0.0, g=None):
    n = len(hs)
    for i, h in enumerate(hs):
        x = 1 + i * (13 / max(n - 1, 1))
        blade(T, int(x), h, c, int(np.sign(x - 7) * (h > 7)) * 1, w, t + (0.35 if i % 2 else -0.35), g)

def blossom(T, x, y, c, eye="#ffb63d", s=4, t=0.0, g=None):
    """A square flower head, as in the art: big petals, warm middle."""
    box(T, x, y, s, s, c, t, g)
    for p in ((x, y), (x + s - 1, y), (x, y + s - 1), (x + s - 1, y + s - 1)): T.hole[p[1] % 16, p[0] % 16] = s > 3
    q = s // 2 - (s % 2 == 0)
    if eye: box(T, x + q, y + q, 2 if s % 2 == 0 else 1, 2 if s % 2 == 0 else 1, eye, 0.2, g)

def stem(T, x, y, c=GREEN, leaf=True):
    for k in range(y, 16): T.px(x, k, c, -0.4)
    if leaf: T.px(x + 1, 12, c, 0.7); T.px(x + 2, 11, c, 0.9); T.px(x - 1, 13, c, 0.2); T.px(x - 2, 12, c, 0.6)

def flowers(T, c, spots, eye="#ffb63d", s=4, g=None, low=True):
    if low: tuft(T, GREEN, [4, 3, 5, 3, 4], 2, -0.3)
    for i, (x, y) in enumerate(spots): stem(T, x + s // 2, y + s - 1); blossom(T, x, y, c, eye, s, (0.3, -0.2, 0.1)[i % 3], g)

def spike(T, c, xs, g=None, leafc=GREEN):
    tuft(T, leafc, [5, 4, 6, 4, 5], 2, -0.3)
    for i, x in enumerate(xs):
        top = 2 + (i * 3) % 5
        stem(T, x, top + 4, leafc, False)
        for k in range(3): box(T, x - 1 - (k == 1), top + k * 3, 3 + (k == 1), 2, c, (0.9, 0.0, -0.7)[k], g); T.px(x, top + k * 3 + 2, c, -0.9, g)     # square blossoms, one above the other
        T.px(x, top - 1, c, 1.3, g)

def bush(T, c, dots=None, dry=False):
    if dry:
        for x0, l in ((7, -5), (8, 5), (7, -3), (8, 3), (8, 1)):
            for k in range(12 - abs(l) // 2): T.px(x0 + round(l * k / 9), 15 - k, c, 0.9 - 0.14 * k if k < 9 else 0.7)
        for x, y in ((2, 7), (12, 6), (4, 4), (10, 3), (13, 9), (1, 10)): T.px(x, y, c, 1.0); T.px(x + 1, y - 1, c, 0.4)
        return
    box(T, 7, 12, 2, 4, WOOD)
    for x, y, w, h, t in ((2, 7, 5, 6, -1.2), (9, 7, 5, 6, -1.4), (4, 3, 8, 7, -0.8), (1, 9, 4, 4, -0.4), (5, 8, 6, 5, -0.2), (11, 9, 4, 4, -0.5), (6, 2, 4, 3, 0.4), (3, 5, 4, 3, 0.4), (10, 5, 4, 3, 0.2)): box(T, x, y, w, h, c, t)
    for x, y in ((3, 8), (6, 5), (11, 7), (8, 10), (12, 11), (4, 11), (9, 3)):
        if dots is not None: box(T, x, y, 2, 2, dots, 0.3)

def crop(T, c, ear):
    for i, (x, h) in enumerate(((1, 12), (4, 14), (7, 12), (10, 15), (13, 13))):
        for k in range(h): T.px(x, 15 - k, c if k > 5 else GREEN, -0.3)
        for k in range(ear): T.px(x + (1 if k % 2 else 0), 16 - h + k, c, 0.5); T.px(x - (0 if k % 2 else 1), 16 - h + k, c, -0.3)


def mushrooms(T, c, spots, cream="#efe3cf", g=None, dots=True):
    for x, y, w in spots:
        box(T, x + w // 2 - 1, y + 2, 2, 14 - y, cream, -0.3)
        box(T, x + 1, y, w - 2, 1, c, 0.7, g); box(T, x, y + 1, w, 3 if w > 5 else 2, c, 0.0, g)
        if dots and w > 4: T.px(x + 1, y + 2, "#fff2e0", 0, g); T.px(x + w - 3, y + 1, "#fff2e0", 0, g)
        for i in range(x + 1, x + w - 1): T.px(i, y + (4 if w > 5 else 3), cream, -1.3, g)

def reeds(T, c, tip=None):
    for i, (x, h) in enumerate(((1, 13), (4, 16), (7, 14), (10, 16), (13, 12))):
        blade(T, x, h, c, 0, 2 if i % 2 else 1, 0.1)
        for k in (4, 9): T.px(x, 15 - k, c, 0.9)
        if tip is not None and i % 2: box(T, x, 16 - h, 2, 6, tip, 0.0)





def shards(T, c, spots, g=0.7):
    for x, y, w in spots:
        for j in range(y, 16):
            cut = max(0, w // 2 - (j - y))
            for i in range(cut, w - cut):
                T.px(x + i, j, c, (1.6 if i == cut else (0.6 if i < w // 2 else -0.8)) + (0.5 if j - y < 3 else 0) - 0.06 * (j - y), g * (0.6 if i >= w // 2 else 1.0))

def rockspike(T, c, down):
    for x, h, w in ((1, 8, 3), (5, 15, 5), (11, 11, 4)):
        for k in range(h):
            ww = max(1, round(w * (1 - k / h)))
            for i in range(ww): T.px(x + (w - ww) // 2 + i, k if down else 15 - k, c, (0.7 if i == 0 else (-0.9 if i == ww - 1 and ww > 1 else 0)) - (0.7 if k % 4 == 3 else 0))

def icicle(T, c, b):
    rockspike(T, c, True); on = ~T.hole; T.over[on] = np.clip(T.over[on] * 1.05, 0, 1)

def flat(T, c, n, sizes, tone=(-0.6, 0, 0.6), g=None, dark=None):
    for i in range(n):
        x, y = T.r.integers(0, 15, 2); w, h = sizes[T.r.integers(len(sizes))]
        for jj in range(h):
            for ii in range(w): T.px((x + ii) % 16, (y + jj) % 16, c, tone[i % len(tone)] + (0.4 if jj == 0 else 0), g)

def lily(T, c, b):
    d = np.maximum(np.abs(np.mgrid[0:16, 0:16][1] - 7.5), np.abs(np.mgrid[0:16, 0:16][0] - 7.5)); Y, X = np.mgrid[0:16, 0:16]
    m = (d < 7) & (np.abs(X - 7.5) + np.abs(Y - 7.5) < 11.5) & ~((X > 8) & (np.abs(Y - 7.5) < (X - 7) * 0.45))
    T.put(m, c, np.where(d > 5.5, 0.7, np.where((X == Y) | (X + Y == 15) | (X == 7), -0.8, 0.0)))
    blossom(T, 3, 4, "#f3b6d6", "#ffd05a", 4)

def coils(T, c):
    for x0, y0, s in ((4, 4, 1), (11, 6, -1), (8, 1, 1)):
        for y in range(y0 + 2, 16): T.px(round(7.5 + (x0 - 7.5) * (1 - (y - y0) / 16) ** 1), y, c, -0.8 + 0.05 * (16 - y))
        for dx, dy in ((0, 0), (1, 0), (2, 0), (3, 1), (3, 2), (2, 3), (1, 3), (0, 2), (1, 1)): T.px(x0 + s * dx - s, y0 + dy, c, 0.8 - 0.3 * dy)

def torch(T, c, b):
    box(T, 7, 6, 2, 10, "#7a4f2c"); T.px(7, 9, "#7a4f2c", -1.2); T.px(8, 12, "#7a4f2c", -1.6)
    box(T, 6, 5, 4, 2, "#4a3a3a", 0, 0.0)
    box(T, 6, 2, 4, 3, "#ffae3d", 0.2, 1.0); box(T, 7, 1, 2, 3, "#fff0b0", 0, 1.0); T.px(8, 0, "#ffd070", 0, 1.0)


def sunflower(T, c, b):
    for y in range(9, 16): T.px(7, y, GREEN, -0.3); T.px(8, y, GREEN, -0.9)
    T.px(9, 12, GREEN, 0.7); T.px(10, 11, GREEN, 0.9); T.px(11, 11, GREEN, 0.4)
    box(T, 4, 1, 8, 8, c); box(T, 3, 3, 10, 4, c); box(T, 5, 0, 6, 10, c, 0.0); box(T, 5, 2, 6, 6, c, -0.6); box(T, 6, 3, 4, 4, "#6b3f22")

def bulb(T, c, b):
    for y in range(11, 16): T.px(7, y, "#5a8a80", -0.2); T.px(8, y, "#5a8a80", -0.9)
    box(T, 3, 3, 10, 7, c, -0.4, 0.8); box(T, 4, 1, 8, 9, c, 0.1, 0.9); box(T, 5, 3, 5, 5, "#fff2c0", 0.0, 1.0); box(T, 4, 10, 8, 1, "#5a8a80", 0.2, 0.0)

def vent(T, c, b):
    for x, y, w in ((1, 9, 5), (9, 7, 6), (5, 4, 6)):
        box(T, x, y, w, 16 - y, "#4a3230", 0.0, 0.0); box(T, x + 1, y, w - 2, 2, c, 0.3, 1.0); T.px(x + w // 2, y + 3, c, -0.3, 0.9); T.px(x + w // 2, y + 4, c, -0.6, 0.7)
    for x, y in ((7, 1), (12, 4), (3, 6), (9, 2)): T.px(x, y, "#ffd070", 0, 1.0)


def strands(T, c, b=None, dark=None):
    """Three ribbons that wind down and join from block to block."""
    for x, turn, t in ((2, 0, 0.3), (7, 3, -0.7), (11, 5, 0.3)):
        for y in range(16): (T.px(x + (0, 1, 2, 2, 2, 1, 0, 0)[(y + turn) % 8], y, c, t), T.px(x + 1 + (0, 1, 2, 2, 2, 1, 0, 0)[(y + turn) % 8], y, c, t))
        for y in (1, 9): T.px(x + (3 if turn else 0), (y + turn) % 16, c, t); T.px(x + (4 if turn else -1), (y + turn) % 16, c, t)


def grassy(hs, **k): return lambda T, c, b: tuft(T, c, hs, **k)
def rootsf(T, c, b):
    for x, h in ((2, 11), (5, 15), (8, 9), (10, 14), (13, 10)):
        for k in range(h): T.px(x + (k // 4) % 2, k, c, 0.4 - 0.12 * k); T.px(x + 1 + (k // 4) % 2, k, c, -0.6 - 0.1 * k) if k < h - 4 else None
def lanternf(T, c, b):
    tuft(T, "#4a8a7a", [5, 4, 6, 4, 5], 2, -0.4, 0.0)
    for x, y in ((2, 5), (10, 3), (6, 1)): stem(T, x + 2, y + 4, "#4a8a7a", False); box(T, x, y, 4, 4, c, 0.0, 0.8); box(T, x + 1, y + 1, 2, 2, "#f0fffa", 0.0, 1.0)
def emberbush(T, c, b): bush(T, "#7a3a34", "#ffb24a")
def starbloom(T, c, b):
    tuft(T, "#5a7a8a", [4, 3, 5, 3, 4], 2, -0.4, 0.0)
    for x, y in ((4, 4), (11, 7)):
        for k in range(y + 1, 16): T.px(x, k, "#5a7a8a", -0.5, 0.0)
        for dx, dy in ((0, -3), (0, -2), (0, 3), (0, 2), (-3, 0), (-2, 0), (2, 0), (3, 0)): T.px(x + dx, y + dy, c, 0.2, 0.7)
        box(T, x - 1, y - 1, 3, 3, c, 0.6, 1.0)
def frostbloom(T, c, b):
    shards(T, "#9fd8ff", ((3, 11, 3), (10, 10, 3)), 0.3)
    for k in range(8, 16): T.px(7, k, "#8fc0e0", -0.5, 0.1)
    for dx, dy in ((0, -5), (0, -4), (0, -3), (0, -2), (-4, 0), (-3, 0), (-2, 0), (2, 0), (3, 0), (4, 0), (-3, -3), (-2, -2), (2, -2), (3, -3), (-2, 2), (2, 2), (-3, 3), (3, 3)): T.px(7 + dx, 6 + dy, c, 0.0, 0.7)
    box(T, 6, 5, 3, 3, "#ffffff", 0, 1.0)
def bluebell(T, c, b):
    tuft(T, GREEN, [5, 4, 6, 4, 5], 2, -0.3)
    for x, y, s in ((4, 2, 1), (11, 4, -1)):
        for k in range(y, 16): T.px(x, k, GREEN, -0.4)
        for i in range(3): box(T, x + s * (1 + i % 2), y + 1 + i * 3, 2, 2, c, 0.4 - 0.3 * i)
def tulip(T, c, b):
    for x, y in ((2, 5), (10, 4), (6, 2)):
        stem(T, x + 1, y + 4); box(T, x, y + 1, 4, 4, c); T.px(x, y, c, 0.9); T.px(x + 3, y, c, 0.7); T.px(x + 1, y, c, -0.5, None); T.hole[y, x + 1] = True


# Hand-drawn shapes: 1 is the darkest tone and 5 the lightest.
ART = {
"tuft": """
................
................
........5.......
.......55.......
.......55...5...
..5....55..55...
..5...555..55...
..55..535..55...
.555..535..5....
.553..555.555.5.
.533.5553.553.5.
.535.5533.533.55
.5355553555335.5
555355535553.555
5553555355533553
.55355335553553.
""", "fern": """
................
................
................
......5.........
.5...45...5.....
.45..43..45..5..
..435.4.543.54..
...343435434....
.55..4334..455..
44443.32.34444..
....43232434....
.554..32.4..55..
4..4433233443.4.
.....34243......
......222.......
......21........
""", "big_fern": """
......5.........
.....454........
.5...343...5....
.455..3..554....
..3435354343....
5...343434...5..
455...32...554..
.34435325443....
...3443234434...
.55...232...455.
44445.32.544344.
3..344323443..3.
.55..34243..55..
4.4443233444.44.
.....32223......
......221.......
""", "fan": """
......5..5......
..5..45.44.5....
..44.4.44.44..5.
5..4445443.4.44.
44..434.4334443.
.443.443443.43..
..3443.34.344..5
5..334343443..44
444..33433.4443.
..3443.33443....
....3343343.....
.....33332......
......232.......
.......2........
.......2........
......222.......
""", "kelp": """
...43...43......
..543...3.......
.544.3.32.45....
.43..32.2.4455..
.....32..32.445.
..5..23..32..43.
..45.32..3......
..445.3..23.....
...443.2.32.....
.....3332.3...5.
..5...32.3..554.
..445.32.3.4454.
...4433..2344...
.....323.32.....
......32.3......
.....32..32.....
""", "kelp_tip": """
................
................
.....5..........
....45..........
....44....5.....
.5..34...45.....
.45.43...44..5..
..44.3..43..45..
..434.3.3..445..
....3332.3443...
......32.332....
..5...32.3...5..
..445.32.3.445..
...4433..2344...
.....323.32.....
......32.3......
""", "weed": """
...4.....5......
..43.....45.....
..3...5...4...5.
..34..45..3..45.
...3...4.34..4..
...43..3.3..43..
..5.3..3.34.3...
..4.3.43..3.34..
..3.3.3...3..3..
..34.33..43.43..
...3.23..3..3...
...3..2.33.33...
...32.2.2..2....
....2.232.22....
....2..22.2.....
.....2.22.2.....
""", "anemone": """
................
...o..o..o..o...
.o.5.o5..5o.5.o.
.5.4.545.45.4.5.
.4.4.44..4454.4.
.44.4.4.44.4.44.
..4.4.4.4..4.4..
..43.4344.34.4..
...33.33433.33..
...333333333.3..
....43333332....
....43333322....
....43323322....
....43323322....
...4433233222...
...3332222222...
""", "agave": """
................
.......5........
...5...54...5...
...45..54..54...
5...45.54.54...5
45..45.54.44..54
.45..4554544.54.
.445.45544344.4.
..445.4544.444..
5..44454344443..
445.3444443433.5
.4443344433.3444
...33343433333..
....33333332....
.....322322.....
......2222......
"""}


def art(T, name, c, t=0.0, g=None, dots=None):
    for y, row in enumerate(ART[name].split()):
        for x, ch in enumerate(row):
            if ch == "o": T.px(x, y, "#fff0d0", 0.2, 1.0)
            elif ch != ".": T.px(x, y, c, (0.3 if ch in "45" else -0.75) + t, g)


PLANTS = {
    "tall_grass": lambda T, c, b: art(T, "tuft", c), "amber_grass": grassy([7, 10, 12, 8, 11, 7]), "dry_grass": grassy([7, 10, 8, 11, 6], w=1), "snow_grass": grassy([6, 9, 7, 10, 6]),
    "sky_grass": grassy([9, 13, 8, 14, 10, 12], g=0.0), "ribbon_grass": grassy([12, 15, 11, 14, 12]), "glass_reed": lambda T, c, b: shards(T, c, ((1, 6, 2), (4, 1, 3), (8, 4, 2), (11, 2, 3)), 0.45),
    "wheat_sprout": grassy([5, 7, 5, 6, 7, 5]), "sungrain_sprout": grassy([5, 7, 5, 6, 7, 5]), "sea_grass": grassy([10, 14, 9, 13, 11, 14]), "seaweed": lambda T, c, b: art(T, "weed", c),
    "wildflower": lambda T, c, b: flowers(T, c, ((1, 5), (9, 2), (6, 7))), "poppy": lambda T, c, b: flowers(T, c, ((2, 2), (9, 5)), "#3a2028", 5), "daisy": lambda T, c, b: flowers(T, c, ((1, 4), (6, 1), (11, 5)), "#ffc23a", 4),
    "orchid": lambda T, c, b: flowers(T, c, ((3, 1), (8, 4), (3, 7)), "#fff0a0", 4), "tulip": tulip, "bluebell": bluebell, "lavender": lambda T, c, b: spike(T, c, (3, 7, 11, 14)),
    "sunflower": sunflower, "sunflower_stem": lambda T, c, b: (box(T, 7, 0, 2, 16, c, -0.5), box(T, 9, 3, 4, 2, c, 0.3), box(T, 3, 8, 4, 2, c, 0.1), box(T, 9, 12, 3, 2, c, 0.0)),
    "fern": lambda T, c, b: art(T, "fern", c), "big_fern": lambda T, c, b: art(T, "big_fern", c), "coil_fern": lambda T, c, b: coils(T, c),
    "dead_bush": lambda T, c, b: bush(T, c, dry=True), "berry_bush": lambda T, c, b: bush(T, "#4a7f3a", c), "ember_bush": emberbush,
    "wild_wheat": lambda T, c, b: crop(T, c, 5), "wheat_crop": lambda T, c, b: crop(T, c, 7), "sungrain_crop": lambda T, c, b: crop(T, c, 7),
    "lantern_flower": lanternf, "sea_lantern_weed": lambda T, c, b: (art(T, "weed", "#2f8a7a", 0, 0.0), [box(T, x, y, 3, 3, c, 0.3, 1.0) for x, y in ((2, 2), (10, 5), (4, 9))]),
    "reeds": lambda T, c, b: reeds(T, c), "cattail": lambda T, c, b: reeds(T, "#7a9a4a", c), "agave": lambda T, c, b: art(T, "agave", c),
    "red_mushroom": lambda T, c, b: mushrooms(T, c, ((1, 5, 8), (9, 9, 6))), "brown_mushroom": lambda T, c, b: mushrooms(T, c, ((5, 5, 9), (1, 10, 6)), dots=False),
    "glow_shroom": lambda T, c, b: mushrooms(T, c, ((0, 6, 7), (7, 2, 8), (5, 10, 5)), "#a8d8e8", 0.9),
    "vines": strands, "hanging_vines": strands, "glow_vine": lambda T, c, b: (strands(T, "#5a9a40"), [box(T, x, y, 3, 3, c, 0.3, 1.0) for x, y in ((3, 3), (10, 10))]), "roots": rootsf,
    "stalagmite": lambda T, c, b: rockspike(T, c, False), "stalactite": lambda T, c, b: rockspike(T, c, True), "icicle": icicle, "crystal_cluster": lambda T, c, b: shards(T, c, ((0, 9, 4), (4, 2, 6), (11, 6, 4)), 0.6),
    "cherry_petals": lambda T, c, b: flat(T, c, 16, ((2, 1), (1, 2), (2, 2))), "fallen_leaves": lambda T, c, b: flat(T, c, 17, ((2, 2), (3, 2), (2, 1)), (-0.9, 0, 0.8)), "lily_pad": lily,
    "pebbles": lambda T, c, b: flat(T, c, 9, ((2, 2), (3, 2), (1, 1)), (-0.8, 0, 0.5)), "clover": lambda T, c, b: flat(T, c, 26, ((2, 2), (1, 2), (2, 1))), "glow_moss": lambda T, c, b: flat(T, c, 24, ((2, 2), (3, 2), (1, 1)), g=0.6),
    "dusk_petals": lambda T, c, b: flat(T, c, 16, ((2, 1), (1, 2), (2, 2))), "ember_moss": lambda T, c, b: flat(T, c, 22, ((2, 2), (3, 1), (1, 1)), g=0.5),
    "kelp": lambda T, c, b: art(T, "kelp", c), "kelp_tip": lambda T, c, b: art(T, "kelp_tip", c), "glow_kelp": lambda T, c, b: art(T, "kelp", c, 0, 0.35), "glow_kelp_tip": lambda T, c, b: art(T, "kelp_tip", c, 0, 0.8),
    "pink_fan": lambda T, c, b: art(T, "fan", c), "blue_fan": lambda T, c, b: art(T, "fan", c), "gold_fan": lambda T, c, b: art(T, "fan", c), "violet_fan": lambda T, c, b: art(T, "fan", c, 0, 0.5), "anemone": lambda T, c, b: art(T, "anemone", c, 0, 0.0),
    "star_bloom": starbloom, "bulb_stem": lambda T, c, b: (box(T, 7, 0, 2, 16, c, -0.3), box(T, 3, 4, 4, 2, c, 0.4), box(T, 9, 10, 4, 2, c, 0.2)), "bulb_flower": bulb, "ember_vent": vent, "frost_bloom": frostbloom, "torch": torch,
}
