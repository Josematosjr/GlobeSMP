"""Pictures of the things in farm.py: farmland, crops, saplings, bushes, farm tools and vegetables. Used by
make_textures.py and make_items.py; the brushes come from plant_art.py."""
import numpy as np
import plant_art as P
from plant_art import GREEN, WOOD, blade, blossom, box, bush, crop, stem, tuft

Y, X = np.mgrid[0:16, 0:16]


def field(T, b, pat):
    """Farmland: furrows from above, soil from the side."""
    import make_textures as M
    if pat != "grass_top":
        T.c = M.rgb(b["color_side"]); M.soil(T)
        if pat == "grass_side": T.put(Y < 2, b["color_top"], np.where(Y == 0, 0.6, -0.4)); T.put((Y == 2) & (X % 5 < 2), b["color_top"], -0.8)
        return
    T.c = M.rgb(b["color_top"]); wet = b["id"].endswith("wet")
    T.t += np.choose(Y % 4, [1.0, 0.45, -0.7, -1.5]) + tuned(T, 0.45)
    for _ in range(9): T.px(T.r.integers(16), T.r.integers(4) * 4 + T.r.integers(2), b["color_top"], 1.7 if not wet else 1.2)
    if wet:   # water glints in the furrows
        for _ in range(8): x, y = T.r.integers(15), T.r.integers(4) * 4 + 3; T.px(x, y, "#5f86a8", -0.6); T.px(x + 1, y, "#5f86a8", -1.2)

def tuned(T, k): return np.repeat(np.repeat(T.r.choice([-1, 0, 0, 1], (8, 8)), 2, 0), 2, 1) * k

def heap(T, b):
    """The leafy sides of a bush. Its corners are open, so the box looks round."""
    import make_textures as M
    full = not b["id"].endswith("bare"); ember = b["id"].startswith("ember"); silk = b["id"].startswith("silk")
    leaf = "#7a3a34" if ember else ("#5f9a86" if silk else "#4a7f3a")
    T.c = M.rgb(leaf); M.leaves(T, "square"); dark = T.hole.copy(); T.hole[:] = False
    T.put(dark, leaf, -2.6)
    T.t[:] = 0
    r = T.r.random((16, 16)); T.hole[(M.EDGE < 2) & (r < 0.4)] = True; T.hole[(M.EDGE == 2) & (r < 0.18)] = True
    d = np.minimum(X, 15 - X) + np.minimum(Y, 15 - Y); T.hole[d < 4] = True
    if full:
        for x, y in ((3, 4), (8, 3), (11, 6), (5, 8), (9, 10), (3, 11), (12, 12), (7, 13)):
            c = "#ffb24a" if ember else ("#ffd6ee" if silk else "#d8344e")
            box(T, x, y, 3 if silk else 2, 2, c, 0.3, 0.45 if ember else None); T.px(x, y, "#ffe9c0" if ember else ("#ffffff" if silk else "#ff9aa8"), 0.2)

def shrub(leaf, dots, glow=None):
    """What sticks out of the leafy box, and the bush as an item."""
    def f(T, c, b):
        box(T, 7, 12, 2, 4, WOOD)
        for x, y, w, h, t in ((1, 7, 6, 6, -1.2), (9, 7, 6, 6, -1.4), (3, 3, 10, 8, -0.8), (0, 9, 4, 4, -0.4), (4, 8, 8, 6, -0.2), (12, 9, 4, 4, -0.5), (5, 1, 5, 3, 0.4), (2, 5, 4, 3, 0.4), (10, 4, 4, 3, 0.2)): box(T, x, y, w, h, leaf, t)
        for x, y in ((3, 0), (12, 2), (0, 6), (15, 7), (8, 0)): T.px(x, y, leaf, 0.7); T.px(x, y + 1, leaf, 0.2)
        if dots and not b["id"].endswith("bare"):
            for x, y in ((2, 8), (6, 4), (11, 6), (8, 9), (13, 11), (4, 12), (9, 2), (1, 10), (11, 11)): box(T, x, y, 2, 2, dots, 0.3, glow); T.px(x, y, dots, 1.6, glow)
    return f


# ------------------------------------------------------------------ crops. Rows run from edge to edge, so a field closes up.
def leaflets(T, c, xs, h, t=0.0):
    """Feathery tops: stems with small leaves to both sides."""
    for i, x in enumerate(xs):
        n = h - (i * 2) % 3
        for k in range(n):
            T.px(x, 15 - k, c, t - 0.9 + 0.16 * k)
            if k > 1 and k % 2 == i % 2: T.px(x - 1, 15 - k, c, t + 0.4); T.px(x + 1, 15 - k, c, t); (T.px(x - 2, 14 - k, c, t + 0.8), T.px(x + 2, 14 - k, c, t + 0.3)) if k > 3 and k < n - 1 else None

def carrots(h, ripe):
    def f(T, c, b):
        leaflets(T, "#5f9a3f" if h > 5 else "#7fb04a", (2, 6, 10, 14), h)
        if ripe:
            for x in (1, 5, 9, 13): box(T, x, 13, 3, 3, "#ef8a2c", 0.2); T.px(x + 1, 12, "#ef8a2c", 0.9)
    return f

def potatoes(h, ripe):
    def f(T, c, b):
        g = "#5a8a3c" if h > 4 else "#86a84c"
        for i, x in enumerate((0, 4, 8, 12)):
            n = h - i % 2
            box(T, x + 1, 16 - n, 2, n, g, -0.7); box(T, x, 15 - n, 4, 3, g, 0.1); box(T, x + (i % 2), 17 - n + 1, 3, 2, g, -0.4) if n > 4 else None
        if ripe:
            for x, y in ((1, 6), (6, 5), (10, 7), (14, 6)): box(T, x, y, 2, 2, "#e6d8f4", 0.2); T.px(x, y, "#f2c53a", 0.4)
            for x in (0, 5, 9, 13): box(T, x, 13, 3, 3, "#c9a25e", 0.2); T.px(x + 1, 14, "#c9a25e", -1.4)
    return f

def tomatoes(h, ripe):
    def f(T, c, b):
        for i, x in enumerate((3, 11)):
            if h > 6:
                for k in range(15): T.px(x, 15 - k, "#a5804e", 0.2 - 0.08 * (k % 3))
            for k in range(h): T.px(x + (k // 3) % 2, 15 - k, GREEN, -0.4)
            for k in range(2, h, 3): box(T, x - 3 + (k // 3) % 2, 14 - k, 3, 2, "#4f8a3a", 0.3); box(T, x + 2, 13 - k, 3, 2, "#4f8a3a", -0.1)
        if ripe:
            for x, y in ((1, 4), (5, 7), (0, 11), (9, 5), (13, 8), (8, 11), (12, 2)): box(T, x, y, 3, 3, "#dc3a2e", 0.2); T.px(x, y, "#ff9a80", 0.4); T.px(x + 1, y - 1, GREEN, 0.4)
    return f

def maize(h, ripe):
    def f(T, c, b):
        g = "#5f9a3a"
        for i, x in enumerate((2, 7, 12)):
            n = h - i % 2
            box(T, x, 16 - n, 2, n, g, -0.3)
            for k in range(3, n - 1, 4):
                s = 1 if (k // 4 + i) % 2 else -1
                for q in range(1, 4): T.px((x + (1 if s > 0 else 0) + s * q) % 16, 15 - k - (q if q < 3 else 1), g, 0.8 - 0.3 * q)
            if ripe: box(T, x + (2 if i % 2 else -1), 5 + i % 2, 2, 5, "#f0c83c", 0.4); T.px(x + (2 if i % 2 else -1), 10 + i % 2, g, 0.8); box(T, x, 0, 2, 2, "#d9b46a", 0.4)
    return f

def glowroots(h, ripe):
    def f(T, c, b):
        for i, x in enumerate((1, 5, 9, 13)):
            blade(T, x, h - i % 2, "#3a8a84", -1, 2, 0.1, 0.0); blade(T, x + 1, h - 1 + i % 2, "#4a9a8c", 1, 2, 0.5, 0.0)
        if ripe:
            for i, x in enumerate((1, 5, 9, 13)): box(T, x, 12, 3, 4, "#7df0d8", 0.3, 0.8); T.px(x + 1, 11, "#d8fff4", 0.4, 1.0)
    return f

def ears(h, col, n=0):
    def f(T, c, b):
        for i, (x, k) in enumerate(((0, 0), (2, -2), (5, 0), (7, -1), (10, 0), (12, -2), (15, 0))):
            for q in range(h + k): T.px(x, 15 - q, col if q > h * 0.45 else GREEN, -0.9 + 1.5 * q / h); (T.px(x + 1, 15 - q, col if q > h * 0.5 else GREEN, -1.1 + 1.2 * q / h) if q < h + k - 2 and i % 2 else None)
            for q in range(n): T.px(x, 16 - h - k + q, col, 1.1 - 0.15 * q); T.px((x + (1 if q % 2 else -1)) % 16, 16 - h - k + q, col, 0.4 - 0.15 * q)
    return f


# ------------------------------------------------------------------ saplings: a small tree of the same kind
def sapling(kind):
    def f(T, c, b):
        bark = {"birch": "#ded9cc", "pale": "#e8dcc8", "goldleaf": "#e6d8c4", "duskwood": "#4d3b62", "black": "#3d2b52", "frost": "#a08a78", "crimson": "#c8692e", "glassleaf": "#e8dcc8", "palm": "#8f7248"}.get(b["id"].rsplit("_", 1)[0], WOOD)
        g = 0.3 if b["id"].startswith("glass") else None
        if kind == "shoot":
            for x, h in ((3, 9), (7, 14), (11, 11)):
                for k in range(h): T.px(x, 15 - k, "#8fae3c", (0.8 if k % 4 == 3 else 0) - 0.1); T.px(x + 1, 15 - k, "#8fae3c", (0.3 if k % 4 == 3 else -0.7))
                box(T, x + 2, 16 - h + 2, 3, 1, c, 0.6); box(T, x - 2, 16 - h + 5, 2, 1, c, 0.2); T.px(x, 15 - h, c, 0.8)
            return
        if kind == "cap":
            box(T, 6, 7, 4, 9, "#e8dcc8", -0.1); box(T, 3, 2, 10, 5, c); box(T, 5, 1, 6, 1, c, 0.8); box(T, 2, 5, 12, 2, c, -0.8)
            for x, y in ((4, 3), (9, 2), (11, 5), (7, 4)): box(T, x, y, 2, 1, "#c8fbff", 0.3, 0.6)
            return
        box(T, 7, 8, 2, 8, bark, 0.0); T.px(6, 15, bark, -0.6); T.px(9, 15, bark, -1.0)
        if kind == "fir":
            for y, w in ((0, 2), (2, 4), (4, 6), (5, 4), (7, 8), (8, 6), (10, 10), (11, 8)): box(T, 8 - w // 2, y, w, 2, c, 0.5 if y % 3 else -0.5, g)
        elif kind == "fronds":
            for dx, dy in ((-1, 0), (1, 0)):
                for k in range(7): T.px(7 + (dx > 0) + dx * k, 5 + (k * k) // 9, c, 0.9 - 0.2 * k); T.px(7 + (dx > 0) + dx * k, 6 + (k * k) // 9, c, -0.3 - 0.1 * k)
                for k in range(5): T.px(7 + (dx > 0) + dx * k, 4 - k // 2 - (k > 0), c, 0.7 - 0.1 * k); T.px(7 + (dx > 0) + dx * k, 5 - k // 2 - (k > 0), c, -0.4)
            box(T, 6, 5, 4, 3, c, 0.0)
        elif kind == "tall":
            box(T, 5, 1, 6, 11, c, -0.2, g); box(T, 6, 0, 4, 3, c, 0.7, g); box(T, 4, 5, 3, 5, c, 0.3, g); box(T, 9, 4, 3, 5, c, -0.6, g)
        elif kind == "wide":
            box(T, 1, 3, 9, 3, c, 0.2, g); box(T, 6, 1, 9, 3, c, 0.4, g); box(T, 3, 6, 10, 2, c, -0.8, g); T.px(5, 8, bark, 0); T.px(10, 7, bark, 0); T.px(6, 9, bark, 0)
        else:
            for x, y, w, h, t in ((2, 4, 6, 5, -0.9), (8, 4, 6, 5, -1.1), (4, 1, 8, 7, -0.2), (3, 3, 4, 3, 0.5), (9, 2, 4, 3, 0.3), (6, 0, 4, 2, 0.7), (6, 6, 5, 3, 0.0)): box(T, x, y, w, h, c, t, g)
            if b["id"].startswith("cherry"): [T.px(x, y, "#fff0f6", 0.5) for x, y in ((4, 3), (8, 1), (11, 5), (6, 6))]
    return f

SHAPE = dict(spruce="fir", redwood="fir", frost="fir", palm="fronds", cypress="tall", bamboo="shoot", glowcap="cap", acacia="wide", duskwood="wide", crimson="wide", birch="tall", pale="tall")
P.PLANTS.update({
    "berry_bush": shrub("#4a7f3a", "#d8344e"), "berry_bush_bare": shrub("#4a7f3a", None), "ember_bush": shrub("#7a3a34", "#ffb24a", 0.5), "ember_bush_bare": shrub("#7a3a34", None),
    "wheat_sprout": ears(6, "#8fb050"), "wheat_young": ears(11, "#b0b850"), "wheat_crop": ears(13, "#e4c455", 6), "sungrain_sprout": ears(6, "#b8983e"), "sungrain_young": ears(11, "#dda03e"), "sungrain_crop": ears(13, "#ffcf4a", 6),
    "carrot_sprout": carrots(5, 0), "carrot_young": carrots(9, 0), "carrot_crop": carrots(12, 1), "potato_sprout": potatoes(4, 0), "potato_young": potatoes(8, 0), "potato_crop": potatoes(11, 1),
    "tomato_sprout": tomatoes(5, 0), "tomato_young": tomatoes(11, 0), "tomato_crop": tomatoes(14, 1), "corn_sprout": maize(5, 0), "corn_young": maize(11, 0), "corn_crop": maize(15, 1),
    "glowroot_sprout": glowroots(5, 0), "glowroot_young": glowroots(9, 0), "glowroot_crop": glowroots(12, 1),
    **{f"{i}_sapling": sapling(SHAPE.get(i, "round")) for i in "oak birch spruce palm acacia cherry maple redwood mangrove cypress bamboo rubber goldleaf duskwood crimson glowcap pale glassleaf black frost".split()}})


# ------------------------------------------------------------------ items
DRAW = {"hoe": """
......LLLL......
....LLHHHHLL....
...LHHHDDHHSs...
...HHD...DSs....
...HD....Ss.....
...D....Ss......
.......Ss.......
......Ss........
.....Ss.........
....Ss..........
...Ss...........
..Ss............
.Ss.............
""", "shears": """
..LL........LL..
..LHH......LHH..
...LHH....LHH...
...LHHD..LHHD...
....LHHDLHHD....
.....LHHHHD.....
......HKKH......
.....CCHHCC.....
...CCCC..CCCC...
..CC..CC.CC.CC..
..CC..CC.CC..CC.
..CCC.C...CC.CC.
...CCCC...CCCC..
""", "carrot": """
...........G..G.
..........GG.GG.
.........GGGGG..
..........GGG.G.
.........HHGGGG.
.......LHHHHG...
......LHHHHHD...
.....LHHDHHHD...
....LHHHHHHD....
...LHHDHHHD.....
...HHHHHHD......
..LHHHDHD.......
..HHHHD.........
.HHHD...........
.HD.............
""", "corn": """
...........LL...
..........LHHL..
.........LHLHHD.
........LHHLHHD.
.......LHLHHLHD.
......LHHLHHHD..
..G..LHLHHLHD...
..GG.HHLHHHDG...
..GGGHHHLHDGG...
...GGGHHHDGG....
...GGGGHGGGG....
....GGGGGGG.....
...GGGGGG.......
..GG............
""", "glowroot": """
.........C.CC...
........CC.C.C..
.........CCCC...
...CC...CCC.....
....CCCHHC......
.....LHHHH......
....LHWWHHD.....
...LHHWHHHHD....
...LHHHHHHHD....
...HHHHWWHHD....
...HHHHHWHD.....
....HHHHHD......
....DHHHD.......
.....HD.HD......
.....D...D......
"""}

def pail(M, water):
    def f(m, c):
        for y in range(1, 10):
            r = 4.2 + (y - 1) * 0.24
            for x in range(16):
                for z in range(16):
                    d = np.hypot(x + .5 - 8, z + .5 - 8)
                    if d < r and (d > r - 1.35 or y == 1): m.cell(x, y, z, c, (0.9 if y == 9 else (-0.9 if y in (4, 5) else 0.0)) - (0.5 if d < r - 0.7 else 0))
                    elif d < r and y == 8 and water: m.cell(x, y, z, "#3f86d8", [0, 0.5, -0.3, 0.9][(x // 2 + z // 3) % 4])
        for x in range(16):   # the handle
            h = round(9 + 5.4 * np.sqrt(max(0, 1 - ((x + .5 - 8) / 6.2) ** 2)))
            if abs(x + .5 - 8) < 6.3: m.cell(x, h, 7, "#5a5762", 0.3); m.cell(x, h, 8, "#5a5762", -0.2)
        for x in (1, 2, 13, 14):
            for y in range(9, 13): (m.cell(x, y, 7, "#5a5762", 0.1), m.cell(x, y, 8, "#5a5762", -0.3)) if (x in (2, 13)) == (y > 10) or y == 10 else None
    return f

def items(M):
    """Adds the drawings and models to make_items.py."""
    M.DRAW.update(DRAW)
    red = dict(accent="#c8402f")
    M.KINDS.update({"hoe": M.tool("hoe"), "shears": lambda m, c: m.drawing(DRAW["shears"], M.pal(c, **red), {"C": 3, "": 2})})
    M.ITEMS.update({
        "bucket": pail(M, False), "water_bucket": pail(M, True),
        "carrot": M.flat("carrot", {"H": 4, "L": 4, "D": 3, "G": 2}), "corn": M.flat("corn", {"H": 5, "L": 5, "D": 4, "G": 3}), "grilled_corn": M.flat("corn", {"H": 5, "L": 5, "D": 4, "G": 3}),
        "glowroot": M.flat("glowroot", {"": 4, "C": 2}, accent="#3a8a84"), "roasted_glowroot": M.flat("glowroot", {"": 4, "C": 2}, accent="#6b5a3a"),
        "tomato": M.round_fruit, "tomato_seeds": M.flat("seeds"), "corn_seeds": M.flat("seeds"),
        "potato": lambda m, c: (m.ball(8, 6, 8, 6.2, 4.4, 4.8, c, 0.4, 0.4), [m.cell(x, y, z, c, -1.6) for x, y, z in ((5, 7, 12), (9, 5, 12), (11, 8, 11), (7, 9, 10))]),
        "baked_potato": lambda m, c: (m.ball(8, 6, 8, 6.2, 4.4, 4.8, c, 0.4, 0.3), m.box(5, 9, 7, 6, 2, 3, "#f6e3a4", 0.4), m.box(7, 10, 8, 2, 2, 2, "#ffd84a", 0.6, 0)),
        "vegetable_stew": lambda m, c: M.bowl(m, c, ["#ef8a2c", "#dc3a2e", "#5b9038", "#e8d090"])})
