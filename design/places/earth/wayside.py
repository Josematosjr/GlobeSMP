"""Small sites between the large ones: a tower, a camp, a wreck. Many families, and inside a family no two are alike.
Where each one stands is written down in _wayside.json, picked once from the finished land. Ids are forever: add at the end, never move or rename one.
WAYSIDE=tower,earth_minnow_pier draws only those families or ids."""
import json, os
from kit import *
from town import house, boat, tower_house
from craft import jet, ship

ONLY = [n for n in os.environ.get("WAYSIDE", "").split(",") if n]
SITES = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "_wayside.json")))
WOOD = {"temperate_forest": "oak", "taiga": "spruce", "rainforest": "mangrove", "savanna": "acacia", "autumn_forest": "maple", "cherry_grove": "cherry", "mangrove": "mangrove", "karst_forest": "bamboo",
        "grassland": "oak", "flower_meadow": "birch", "wetland": "birch", "mountains": "spruce", "beach": "palm", "tundra": "spruce", "steppe": "oak", "scrubland": "acacia", "ocean": "oak"}
STONES = [("cobblestone", "mossy_cobblestone", "stone_bricks"), ("limestone_bricks", "mossy_travertine", "polished_limestone"), ("granite_bricks", "mossy_bricks", "polished_granite"), ("grey_ashlar", "mossy_ashlar", "slate_bricks"),
          ("red_brick_old", "mossy_brick_old", "brick_block"), ("sandstone_bricks", "worn_limestone", "sandstone"), ("temple_stone", "mossy_temple_stone", "temple_carving"), ("basalt_bricks", "mossy_stone", "polished_basalt")]


class Site:
    """What a family needs to draw: the piece, its own dice, its wood and stone."""
    def __init__(self, s):
        self.s = s
        self.p = Place(s["id"], s["name"], "earth", x=s["x"], z=s["z"], r=s["r"], kind=s["kind"], text=s["text"], turn=s["turn"])
        self.r = rng("wayside", s["id"]); self.n = s["n"]; self.b = s["biome"]
        self.w = WOOD.get(self.b, "oak"); self.log, self.plank, self.leaf = self.w + "_log", self.w + "_planks", self.w + "_leaves"
        self.st, self.old, self.fine = STONES[int(self.r.integers(0, len(STONES)))]

    def piece(self, W, H, D, G=3, sit="ground", y=None, base="dirt"):
        a = self.a = self.p.piece("site", W, H, D, sit=sit, y=-G if y is None else y, base=base); a.either = True
        self.G, self.F, self.c, self.m = G, G + 1, W // 2, D // 2
        return a

    def i(self, lo, hi): return int(self.r.integers(lo, hi + 1))
    def one(self, *c): return c[int(self.r.integers(0, len(c)))]
    def chance(self, q): return self.r.random() < q
    def crate(self, x, y, z, table="ruin_common", grade="crate"):
        """Something to find, but only at about every second site."""
        if self.s["loot"]: self.a.box(x, y + 1, z, x, y + 1, z, "air"); self.p.chest(self.a, x, y, z, table, grade)
    def pad(self, r, edge=14, **k): self.p.pad(r, edge, flags=k.pop("flags", "keep_plants"), **k)
    def mirror(self):
        self.a.v = np.ascontiguousarray(self.a.v[::-1])
        for c in self.p.chests: c["x"] = self.a.w - 1 - c["x"]
        for d in self.p.pads: d["dx"] = -d["dx"]

    def settle(self): self.a.settle((slice(None), slice(self.F, None), slice(None)))
    def ground(self, r, name, seed=0, soft=0.4): self.a.turf(self.G, r, name, seed=seed, soft=soft)


def tower(q):
    """A stone tower, round, square or eight-sided, more or less fallen."""
    R, h, form = q.i(4, 6), q.i(12, 24), q.n % 3; a = q.piece(33, h + 14, 33); c, F = q.c, q.F; hard = q.chance(0.6)
    def ring(y0, y1, name, rr, inner=0):
        if form == 0: a.cyl(c, y0, c, rr + 0.4, y1, name, inner=inner and inner + 0.4)
        elif form == 1: (a.walls(c - rr, y0, c - rr, c + rr, y1, c + rr, name, int(rr - inner)) if inner else a.box(c - rr, y0, c - rr, c + rr, y1, c + rr, name))
        else: a.cyl(c, y0, c, rr + 0.6, y1, name, inner=inner and inner + 0.6, squash=1.35)
    ring(1, q.G, q.st, R + 1); ring(F, F + 1, q.st, R + 1); ring(F, F + h, q.st, R); ring(F, F + h, "air", R - 1)
    for y in range(F + 5, F + h - 3, 6): ring(y, y, q.plank, R - 1); ring(y + 1, y + 1, q.fine, R, R - 1)
    ring(F + h, F + h, q.plank, R - 1); ring(F + h, F + h, q.fine, R + 1, R - 1); ring(F + h + 1, F + h + 2, q.st, R + 1, R)
    for k in range(-R - 1, R + 2, 2): a.box(c + k, F + h + 2, c - R - 1, c + k, F + h + 2, c + R + 1, "air"); a.box(c - R - 1, F + h + 2, c + k, c + R + 1, F + h + 2, c + k, "air")
    a.spiral(c, c, q.G, F + h, q.plank, 1, q.log, floors=tuple(range(F + 5, F + h - 3, 6)) + (F + h,))
    d = q.one((1, 0), (-1, 0), (0, 1), (0, -1)); a.box(c + d[0] * 2, F, c + d[1] * 2, c + d[0] * (R + 1), F + 2, c + d[1] * (R + 1), "air")
    for y in range(F + 3, F + h - 1, 4):
        k = (y // 4) % 4; e = ((1, 0), (0, 1), (-1, 0), (0, -1))[k]; a.box(c + e[0] * (R - 1), y, c + e[1] * (R - 1), c + e[0] * (R + 1), y + 1, c + e[1] * (R + 1), "air")
    if q.n % 4 == 1: a.cone(c, F + h + 4, c, R + 2, F + h + 4 + R + 2, q.one("roof_tile_red", "roof_slate", "roof_tile_brown"), 0.3); [a.box(c + u * R, F + h + 1, c + v * R, c + u * R, F + h + 4, c + v * R, q.log) for u in (-1, 1) for v in (-1, 1)] if form == 1 else ring(F + h + 1, F + h + 4, q.st, R, R - 1)
    elif hard:
        cut = F + h * (0.55 + 0.3 * q.r.random()); a.crumble(cut + np.linspace(-4, 5, 33)[:, None] * q.one(-1, 1), 2, 5, 1, keep=()); q.settle(); a.rubble([q.st, q.old], 0.3, F, 2, (c - R - 6, c - R - 6, c + R + 6, c + R + 6), 3); a.box(c + d[0] * 2, F, c + d[1] * 2, c + d[0] * (R + 3), F + 2, c + d[1] * (R + 3), "air")
    if hard or q.chance(0.5): q.crate(c - (R - 1) * (d[0] != 0 and 0 or 0) + (0 if d[0] else R - 2) * 1, F, c + (0 if d[1] else R - 2), "ruin_common", "crate")
    else: q.crate(c + R - 1 if form == 1 else c, F + h + 1, c + R - 1 if form == 1 else c + R - 1, "ruin_common", "chest")
    a.swap(q.st, q.old, 0.25, 5, 3); a.vines(0.05, 4, 7); a.grow(0.05, 5, fill=1.0); a.spiral(c, c, q.G, F + h if not hard or q.n % 4 == 1 else F + 5, q.plank, 1, q.log); q.pad(R + 6, 12)


def cabin(q):
    """A log cabin with a porch; some still lived in yesterday, some without a roof."""
    w, d = q.i(8, 12), q.i(7, 9); a = q.piece(31, 20, 29); F = q.F; x, z = 15 - w // 2, 12 - d // 2; X, Z = x + w, z + d
    roof = q.one("roof_thatch", "roof_slate", q.plank, "roof_tile_brown", "moss_block"); stilt = 1 if q.b in ("rainforest", "wetland", "mangrove") else 0
    F += stilt * 2
    if stilt:
        for u in (x, (x + X) // 2, X):
            for v in (z, Z, Z + 3): a.box(u, 1, v, u, F - 1, v, q.log)
    a.box(x, F - 1, z, X, F - 1, Z + 3, q.plank)
    if not stilt: a.box(x, 1, z, X, F - 2, Z + 3, "cobblestone")
    a.walls(x, F, z, X, F + 3, Z, q.log); a.box(x + 1, F, z + 1, X - 1, F + 3, Z - 1, "air")
    dx = q.i(x + 2, X - 2); a.box(dx, F, Z, dx, F + 1, Z, "air")
    for u in range(x + 2, X - 1, 3):
        if abs(u - dx) > 1: a.box(u, F + 1, Z, u, F + 1, Z, "cottage_window")
        a.box(u, F + 1, z, u, F + 1, z, "cottage_window")
    a.box(x, F + 1, z + d // 2, x, F + 1, z + d // 2, "cottage_window")
    a.gable(x, F + 4, z, X, Z + (3 if q.n % 2 else 0), roof, q.plank, "x" if w > d else "z", 1)
    a.box(x, F, Z + 3, x, F + 3, Z + 3, q.log); a.box(X, F, Z + 3, X, F + 3, Z + 3, q.log)
    a.box(X, F - 1, z + 2, X + 2, F + 7, z + 4, "cobblestone"); a.box(X, F, z + 3, X, F + 1, z + 3, "air"); a.box(X + 1, F, z + 3, X + 1, F, z + 3, "furnace"); a.box(X + 1, F + 8, z + 3, X + 1, F + 8, z + 3, "cobblestone")
    a.box(x + 1, F, z + 1, x + 1, F, z + 2, "bed"); a.box(x + 3, F, z + 1, x + 3, F, z + 1, "crafting_table"); a.box(x + 1, F, Z - 1, x + 1, F + 1, Z - 1, "barrel")
    if stilt: a.flight(dx, F - 1, Z + 4, 0, 1, 3, q.plank, 1, -1); 
    if q.n % 3 == 1: a.crumble(F + 4.5, 2.5, 5, 1, (slice(None), slice(F + 2, None), slice(None))); q.settle(); a.tree(x + w // 2, F, z + 3, 0.8, q.log, q.leaf, 1); a.grow(0.3, 3)
    else: a.box((x + X) // 2, F + 3, z + d // 2, (x + X) // 2, F + 3, z + d // 2, "lantern")
    for k in range(q.i(1, 3)): u = q.i(2, 6); a.box(u, q.F, 18 + k * 3, u + 4, q.F + q.i(0, 1), 18 + k * 3, q.log)
    a.box(24, q.F, 20, 24, q.F, 20, q.log); a.box(24, q.F + 1, 20, 24, q.F + 1, 20, "torch" if q.chance(0.4) else "brown_mushroom")
    q.crate(X - 1, F, Z - 1, "settlement", "crate"); q.pad(16, 12)


def camp(q):
    """Tents round a cold fire."""
    a = q.piece(33, 12, 33); F, c = q.F, q.c; q.ground(q.i(7, 10), "coarse_dirt", 1); cols = ["orange_wool", "blue_wool", "green_wool", "yellow_wool", "red_wool", "wool", "purple_wool"]
    for k in range(6): an = k * math.pi / 3 + 0.3; a.box(round(c + math.cos(an) * 2), F, round(c + math.sin(an) * 2), round(c + math.cos(an) * 2), F, round(c + math.sin(an) * 2), "cobblestone")
    a.box(c, q.G, c, c, q.G, c, "cinder"); a.box(c, F, c, c, F, c, q.log if q.chance(0.5) else "torch")
    n = q.i(2, 5)
    for k in range(n):
        an = k * 2 * math.pi / n + q.r.random(); u, v = round(c + math.cos(an) * 8), round(c + math.sin(an) * 8); col = q.one(*cols); al = abs(math.cos(an)) > 0.7; L = q.i(2, 3)
        for h in range(3 if q.chance(0.8) else 2):
            for s in (-1, 1): (a.box(u - L, F + h, v + s * (2 - h), u + L, F + h, v + s * (2 - h), col) if al else a.box(u + s * (2 - h), F + h, v - L, u + s * (2 - h), F + h, v + L, col))
        a.box(u, F, v, u, F, v, "bed") if q.chance(0.6) else None
        if al: a.box(u + (L if math.cos(an) > 0 else -L), F, v - 1, u + (L if math.cos(an) > 0 else -L), F + 1, v + 1, col)
        else: a.box(u - 1, F, v + (L if math.sin(an) > 0 else -L), u + 1, F + 1, v + (L if math.sin(an) > 0 else -L), col)
    for k in range(3): an = q.r.random() * 6.28; u, v = round(c + math.cos(an) * 4), round(c + math.sin(an) * 4); a.box(u, F, v, u + (k % 2) * 2, F, v + (1 - k % 2) * 2, q.log)
    if q.n % 2: a.box(c + 5, F, c - 5, c + 5, F + 6, c - 5, q.log); a.box(c + 6, F + 4, c - 5, c + 8, F + 6, c - 5, "red_wool")
    if q.n % 3 == 0: a.car(c - 12, F, c + 9, "x", q.one("container_green", "container_yellow", "rusty_steel"), q.n)
    q.crate(c + 3, F, c + 3, "wild", "crate"); q.pad(13, 10)


def stones(q):
    """Standing stones: a ring, a row, a spiral or a single table."""
    a = q.piece(45, 16, 45, 4); F, c, k0 = q.F, q.c, q.n % 5; rock = q.one("stone", "granite", "basalt", "slate", "limestone", "mossy_stone", "red_sandstone")
    def put(x, z, h, w=1, fallen=False):
        x, z = round(x), round(z)
        if fallen: a.box(x, q.G, z, x + h, F, z + w - 1, rock)
        else: a.box(x, 1, z, x + w - 1, F + h - 1, z + w - 1, rock); a.box(x, F + h, z, x, F + h, z, rock) if q.chance(0.5) else None
    if k0 == 0:
        n = q.i(9, 15); R = q.i(9, 14)
        for i in range(n): an = i * 2 * math.pi / n; put(c + math.cos(an) * R, c + math.sin(an) * R, q.i(3, 6), 2, q.chance(0.2))
        put(c, c, 2, 2)
    if k0 == 1:
        for i in range(3):
            for j in range(9): put(5 + j * 4, 12 + i * 9, max(1, 6 - j // 2 - i % 2), 1 + (j < 4), q.chance(0.12))
    if k0 == 2:
        for i in range(22): an = i * 0.52; put(c + math.cos(an) * (4 + i * 0.7), c + math.sin(an) * (4 + i * 0.7), 1 + i // 4, 1 + (i > 14))
    if k0 == 3: put(c - 4, c - 3, 4, 2); put(c + 4, c - 2, 4, 2); put(c, c + 4, 4, 2); a.box(c - 5, F + 4, c - 4, c + 7, F + 5, c + 6, rock); a.cyl(c + 1, F + 6, c + 1, 4, F + 6, "moss_block")
    if k0 == 4:
        for R, n, h in ((16, 14, 3), (9, 8, 6)):
            for i in range(n): an = i * 2 * math.pi / n; put(c + math.cos(an) * R, c + math.sin(an) * R, h, 1 + (h > 4), q.chance(0.15))
        for i in (0, 2, 5): an = i * 2 * math.pi / 8; a.line((c + math.cos(an) * 9, F + 6, c + math.sin(an) * 9), (c + math.cos(an + 0.785) * 9, F + 6, c + math.sin(an + 0.785) * 9), rock, 0.6)
    a.swap(rock, "mossy_stone", 0.25, 4, 1); q.crate(c + 2, F, c + (0 if k0 != 3 else 1), "ancient", "crate" if k0 != 4 else "chest"); q.pad(19, 14)


def chapel(q):
    """A small church without a roof, or with half of one."""
    L, w = q.i(14, 20), q.i(4, 6); a = q.piece(L + 16, 30, 27); F, m = q.F, q.m; x0 = 6; x1 = x0 + L; h = q.i(6, 9)
    a.box(x0, 1, m - w, x1, q.G, m + w, q.st); a.cyl(x1, 1, m, w, q.G, q.st); a.walls(x0, F, m - w, x1, F + h, m + w, q.st); a.box(x0 + 1, F, m - w + 1, x1, F + h, m + w - 1, "air")
    a.cyl(x1, F, m, w + 0.3, F + h, q.st, inner=w - 0.8); a.box(x0 + 1, F, m - w + 1, x1 - 1, F + h, m + w - 1, "air"); a.box(x0 + 1, q.G, m - w + 1, x1, q.G, m + w - 1, "path_stones")
    for x in range(x0 + 3, x1 - 1, 4):
        for s in (-w, w): a.arch("z", m + s, 1, x, F + 2, 0, rise=h - 4); a.box(x + 2, F, m + s + (1 if s > 0 else -1), x + 2, F + h - 2, m + s + (1 if s > 0 else -1), q.st)
    a.arch("x", x0, 1, m, F, 1, rise=3)
    if q.n % 2: a.box(x0 - 4, 1, m - 2, x0 - 1, F + h + 9, m + 2, q.st); a.box(x0 - 3, F, m - 1, x0 - 1, F + h + 8, m + 1, "air"); a.box(x0 - 4, F, m, x0, F + 2, m, "air"); a.box(x0 - 4, F + h + 5, m - 1, x0 - 1, F + h + 7, m + 1, "air"); a.box(x0 - 3, F + h + 7, m, x0 - 3, F + h + 7, m, "gold_block")
    else:
        for k in range(w + 1): a.box(x0, F + h + 1 + k, m - w + k, x0, F + h + 1 + k, m + w - k, q.st)
        a.box(x0, F + h + 1, m, x0, F + h + 3, m, "air")
    for k in range(w + 1): a.box(x0 + 1, F + h + 1 + k, m - w + k, x1, F + h + 1 + k, m - w + k, q.plank); a.box(x0 + 1, F + h + 1 + k, m + w - k, x1, F + h + 1 + k, m + w - k, q.plank)
    a.crumble(F + h - 2 + np.linspace(6, -3, L + 9)[:, None], 3.5, 6, 1, (slice(x0 + 1, None), slice(F + 2, None), slice(None))); q.settle(); a.rubble([q.st, q.old], 0.25, F, 2, (x0 + 2, m - w + 1, x1, m + w - 1), 2)
    for x in range(x0 + 4, x1 - 4, 3): a.box(x, F, m - w + 2, x, F, m - 2, q.plank); a.box(x, F, m + 2, x, F, m + w - 2, q.plank)
    for k in range(q.i(4, 9)): u, v = q.i(3, L + 10), q.one(m - w - 4, m - w - 6, m + w + 4, m + w + 6); a.box(u, F, v, u, F + q.i(0, 1), v, "stone")
    a.box(x1 - 1, F, m - 1, x1, F, m + 1, q.fine); a.swap(q.st, q.old, 0.25, 5, 3); a.vines(0.06, 4, 6); a.grow(0.12, 5); q.crate(x1 + 1, F, m, "ruin_common", q.one("crate", "chest")); q.pad(15, 12)


def windmill(q):
    R = q.i(4, 5); h = q.i(12, 16); a = q.piece(37, h + 20, 37); F, c = q.F, q.c; wall = q.one("plaster_white", q.st, "plaster_cream", q.plank)
    a.cone(c, F, c, R + 1.4, F + h, wall, R - 0.8); a.cyl(c, 1, c, R + 1.4, q.G, q.st)
    for y in range(F, F + h): a.cyl(c, y, c, R - 0.4 - (y - F) / h * 1.6, y, "air")
    for y in (F + 6, F + 12): a.cyl(c, y, c, R - 0.5, y, q.plank) if y < F + h - 2 else None
    a.cyl(c, F + h, c, R, F + h, q.plank); a.dome(c, F + h + 1, c, R, q.one("roof_slate", "roof_tile_brown", "roof_tile_red"), 4)
    a.spiral(c, c, q.G, F + 12 if h > 13 else F + 6, q.plank, 1, q.log, floors=(F + 6,) + ((F + 12,) if h > 13 else ()))
    a.box(c, F, c + R - 2, c, F + 1, c + R + 2, "air"); hy = F + h + 1; hz = c + R + 2
    a.box(c, hy, c, c, hy, hz, q.log); L = q.i(10, 12); tilt = q.r.random() * 1.2
    for k in range(4):
        an = tilt + k * math.pi / 2; n = L if q.chance(0.72) else L // 2
        for t in range(1, n): u, v = c + math.cos(an) * t, hy + math.sin(an) * t; a.box(round(u), round(v), hz, round(u), round(v), hz, q.log); s = 1; [a.box(round(u - math.sin(an) * s_), round(v + math.cos(an) * s_), hz, round(u - math.sin(an) * s_), round(v + math.cos(an) * s_), hz, q.one("wool", "wool", "air")) for s_ in (1, 2)] if t > 3 else None
    for u in range(-R, R + 1, 2 * R): a.box(c + u, F + 8, c, c + u, F + 9, c, "cottage_window")
    a.box(c + R - 2, F, c - 1, c + R - 2, F, c - 1, "hay_bale"); q.crate(c - 2, F, c + 1, "farm", "crate")
    for k in range(3): a.box(5 + k * 3, F, 30, 6 + k * 3, F, 31, "hay_bale")
    q.pad(14, 12)


def mast(q):
    """A radio mast with its hut."""
    h = q.i(30, 46); a = q.piece(31, h + 14, 31); F, c = q.F, q.c; col = q.one("girder_red", "girder_steel", "rusty_steel"); fall = q.n % 3 == 2; hh = h // 2 if fall else h
    a.box(c - 3, 1, c - 3, c + 3, q.G, c + 3, "old_concrete")
    for u in (-1, 1):
        for v in (-1, 1): a.line((c + u * 2, F, c + v * 2), (c + u, F + hh, c + v), col if not u == v else "white_steel", 0.5)
    for y in range(F + 3, F + hh, 4):
        k = 2 if y < F + hh * 0.5 else 1; a.walls(c - k, y, c - k, c + k, y, c + k, "white_steel" if y // 4 % 2 else col); a.line((c - k, y, c - k), (c + k, y + 3, c - k), col, 0.5); a.line((c + k, y, c + k), (c - k, y + 3, c + k), col, 0.5)
    if fall: a.line((c + 3, F, c + 4), (c + 14, F + 1, c + 13), col, 0.6); a.line((c + 2, F + 1, c + 4), (c + 13, F + 2, c + 13), "white_steel", 0.5)
    else:
        a.box(c, F + hh, c, c, F + hh + 6, c, "white_steel"); a.box(c, F + hh + 7, c, c, F + hh + 7, c, "lamp")
        for y in (F + hh - 5, F + hh - 12): a.dome(c + 2, y, c, 2, "white_steel", 2, up=False); a.dome(c - 1, y - 4, c + 2, 1.6, "white_steel", 1.6, up=False)
    for u, v in ((-13, -11), (13, -11), (0, 14)): a.line((c + u, F, c + v), (c + (u > 0) - (u < 0), F + hh * 0.7, c + (v > 0) * 1), "old_steel", 0.5, False); a.box(c + u, 1, c + v, c + u, F, c + v, "old_concrete")
    x, z = 3, 19; a.room(x, q.G, z, x + 7, F + 4, z + 6, q.one("old_concrete", "white_steel", "red_brick_old"), "metal_panel", "dark_concrete"); a.box(x + 7, F, z + 3, x + 7, F + 1, z + 3, "air"); a.box(x + 2, F + 1, z + 6, x + 4, F + 2, z + 6, "glass")
    a.box(x + 1, F, z + 1, x + 5, F, z + 1, "metal_panel"); a.box(x + 2, F + 1, z + 1, x + 2, F + 1, z + 1, "station_glow_window"); a.box(x + 4, F + 1, z + 1, x + 4, F + 1, z + 1, "energy_block"); a.box(x + 3, F + 3, z + 3, x + 3, F + 3, z + 3, "lamp")
    q.crate(x + 1, F, z + 5, "industrial", "crate"); q.pad(15, 12)


def plane(q):
    """A small aircraft that came down hard: a furrow, a wing somewhere else."""
    size = "mid" if q.n % 3 == 0 else "small"; a = q.piece(53, 26, 65, 4); F = q.F; col, st = (("orange_wool", "white_steel"), ("white_steel", "container_red"), ("container_yellow", "black_iron"), ("old_steel", "container_green"), ("white_steel", "container_blue"), ("container_green", "container_yellow"))[q.n % 6]
    v = jet(q.p, size, col, st, wings=(q.one(1, 0.5), q.one(0, 0.4, 1)), engines=0 if size == "small" else 2, gear=False, tail=q.chance(0.7), nose=q.chance(0.6)).v; w, _, L = v.shape; x0, z0 = 26 - w // 2, 8
    for z in range(z0 + L // 3, 63):
        k = math.sin(z * 0.13) * 2; wd = 2 + (z < z0 + L); a.box(round(26 + k) - wd, q.G - 1, z, round(26 + k) + wd, q.G - 1, z, "coarse_dirt"); a.box(round(26 + k) - wd, q.G, z, round(26 + k) + wd, q.G, z, "air")
        if z % 2: a.box(round(26 + k) - wd - 1, F, z, round(26 + k) - wd - 1, F, z, "coarse_dirt"); a.box(round(26 + k) + wd + 1, F, z, round(26 + k) + wd + 1, F, z, "coarse_dirt")
    a.paste(v, x0, q.G, z0)
    a.holes(0.12, 4, 1, None, (col, st)); a.swap(col, "rusty_steel", 0.18, 5, 2, rough=0.1)
    for k in range(5): u, z = q.i(4, 48), q.i(z0 + L, 62); a.box(u, F, z, u + q.i(1, 4), F, z + q.i(0, 2), q.one(col, "old_steel", st))
    a.box(38, F, 50, 41, F + 1, 51, "old_steel"); a.vines(0.05, 3, 4); a.grow(0.08, 4, plants=("fern", "tall_grass"))
    q.crate(q.one(12, 40), F, 40, q.one("wild", "military", "city"), "crate"); q.pad(27, 14)


def watertower(q):
    """A drum on legs, a wooden barrel, one tall stem with a ball, a brick one, one that fell."""
    k0 = q.n % 5; a = q.piece(35, 40, 31); F, c, m = q.F, q.c - 3, q.m; h = q.i(12, 17); leg, col = (("girder_steel", "container_blue"), (q.log, q.plank), ("white_steel", "white_steel"), ("red_brick_old", "red_brick_old"), ("rusty_steel", "container_red"))[k0]; R = q.i(4, 5); fl = q.plank if k0 in (1, 3) else "metal_grate"; T = F + h
    if k0 in (0, 1, 4):
        [a.line((c + u * 6, 1, m + v * 6), (c + u * 3, T if (k0 != 4 or u < 0) else T - 7, m + v * 3), leg, 0.5) for u in (-1, 1) for v in (-1, 1)]
        for y in (F + 5, F + 11): k = 5 - (y - F) // 5; a.walls(c - k, y, m - k, c + k, y, m + k, leg) if y < T else None
    if k0 == 2: a.cone(c, 1, m, 4, T, "white_steel", 1.8); a.dome(c, T + 4, m, 6, "white_steel", 5); a.v[(np.hypot(a.X - c, a.Z - m) < 6) & (np.abs(a.Y - T - 3) < 2) & (((a.X - c) / 6) ** 2 + ((a.Z - m) / 6) ** 2 + ((a.Y - T - 4) / 5) ** 2 < 1)] = q.p.num("white_steel"); a.cyl(c, T + 4, m, 6.2, T + 4, "container_blue", inner=5); a.box(c, T + 9, m, c, T + 10, m, "lamp"); top = T
    if k0 == 3: a.cyl(c, 1, m, 5, T, "red_brick_old", squash=1.35); a.cyl(c, F, m, 4, T - 1, "air", squash=1.35); a.cyl(c, T, m, 6, T + 6, "brick_block", squash=1.35); a.cyl(c, T + 1, m, 4.8, T + 6, "air", squash=1.35); a.cone(c, T + 7, m, 7, T + 12, "roof_slate", 0.5); a.box(c + 3, F, m, c + 6, F + 2, m, "air"); a.spiral(c, m, q.G, T, q.plank, 1, q.log, floors=(T,)); a.cyl(c - 3, T + 1, m - 2, 1.6, T + 3, "old_steel"); [a.box(c + u, y, m + v, c + u, y + 1, m + v, "air") for y in (F + 5, F + 10, T + 3) for u, v in ((5, 0), (-5, 0), (0, 5), (0, -5))]
    if k0 in (0, 1):
        a.cyl(c, T, m, R + 2, T, fl); a.cyl(c, T + 1, m, R, T + 7, col, inner=R - 1); a.cyl(c, T + 1, m, R - 1, T + 4, "water"); a.cone(c, T + 8, m, R + 1, T + 11, "roof_slate" if k0 else col, 0.4); a.cyl(c, T + 4, m, R + 0.2, T + 4, "white_steel" if k0 == 0 else "black_iron", inner=R - 1)
    if k0 in (0, 1, 2):
        w = R + 2 if k0 < 2 else 7
        if k0 == 2: a.cyl(c, T, m, 7, T, fl, inner=2)
        [a.box(c + 7, T, m - 1, c + 11, T, m + 1, fl)]; a.spiral(c + 10, m, q.G, T, q.plank if k0 == 1 else "old_steel", 1, leg if k0 else "girder_steel", floors=(T,)); ch = (c - w + 1, T + 1, m)
    if k0 == 3: ch = (c + 3, T + 1, m + 2)
    if k0 == 4:                # the drum lies beside its legs
        x = c + 13; a.v[(np.hypot(a.Y - F - 3, a.Z - m) < 5) & (np.abs(a.X - x) < 5) & (a.Y >= q.G)] = q.p.num(col); a.v[(np.hypot(a.Y - F - 3, a.Z - m) < 3.9) & (np.abs(a.X - x) < 5.1) & (a.Y >= F)] = 1; a.box(x - 5, F, m - 3, x - 5, F + 6, m + 3, col); a.box(x - 5, F, m - 1, x - 5, F + 2, m + 1, "air"); a.holes(0.12, 3, 1, None, (col,)); ch = (x + 3, F, m)
    a.swap([leg, col] if k0 in (0, 4) else ["girder_steel"], "rusty_steel", 0.25, 4, 2); q.crate(*ch, "industrial", "crate"); q.pad(15, 10)


def fuel(q):
    """Filling stations: a big one, a garage with a lift, a diner, a truck stop, one that lost its roof."""
    k0 = q.n % 5; a = q.piece(53, 18, 43); F = q.F; col = ("container_red", "container_blue", "container_green", "container_yellow", "painted_red_planks")[k0]; wall = q.one("plaster_white", "red_brick_old", "plaster_cream", "white_steel"); cars = ["container_red", "container_blue", "rusty_steel", "container_green", "white_steel"]
    a.box(0, q.G, 31, 52, q.G, 37, "asphalt"); a.box(5, q.G, 6, 47, q.G, 31, "old_concrete" if k0 != 1 else "gravel"); [a.box(x, q.G, 34, x + 2, q.G, 34, "asphalt_line") for x in range(1, 50, 6)]
    def pumps(xs, z): [(a.box(x - 1, q.G, z - 2, x + 1, q.G, z + 2, "pavement"), a.box(x, F, z - 1, x, F + 1, z - 1, col), a.box(x, F, z + 1, x, F + 1, z + 1, "white_steel")) for x in xs]
    def canopy(x0, z0, x1, z1, y): a.box(x0, F + y, z0, x1, F + y + 1, z1, "white_steel"); a.walls(x0, F + y, z0, x1, F + y + 1, z1, col); [a.box(x, F, (z0 + z1) // 2, x, F + y - 1, (z0 + z1) // 2, "white_steel") for x in (x0 + 3, x1 - 3)]
    def shop(x0, z0, x1, z1, h=5): a.room(x0, q.G, z0, x1, F + h, z1, wall, "polished_granite", "dark_concrete"); a.walls(x0, F + h, z0, x1, F + h, z1, col); m = (x0 + x1) // 2; a.box(m, F, z1, m + 1, F + 2, z1, "air"); a.box(x0 + 2, F + 1, z1, m - 2, F + 3, z1, "tower_glass"); a.box(m + 3, F + 1, z1, x1 - 2, F + 3, z1, "tower_glass"); a.box(m, F + h - 1, z0 + 2, m, F + h - 1, z0 + 2, "lamp")
    if k0 == 0: pumps((12, 20, 28), 23); canopy(7, 17, 33, 29, 6); shop(22, 6, 44, 13); [a.box(x, F, 8, x, F + 1, 11, "oak_planks") for x in (25, 28)]; ch = (43, 7)
    if k0 == 1:                # a small old garage, open door, car on the lift
        pumps((18,), 26); shop(8, 7, 18, 16, 4); a.room(19, q.G, 7, 32, F + 6, 17, wall, "old_concrete", "rusty_steel"); a.box(22, F, 17, 29, F + 4, 17, "air"); a.box(25, F, 9, 26, F + 1, 9, "old_steel"); a.box(25, F, 14, 26, F + 1, 14, "old_steel"); a.car(24, F + 2, 9, "z", "container_red", 1); [a.cyl(38, F + k, 12, 1.4, F + k, "black_iron") for k in range(4)]; a.box(18, F, 10, 19, F + 1, 10, "air"); ch = (31, 8)
    if k0 == 2:                # a diner with stools
        pumps((38, 43), 22); shop(8, 8, 30, 17, 5); a.box(10, F, 11, 28, F, 11, "white_steel"); [a.box(x, F, 13, x, F, 13, "red_wool") for x in range(11, 28, 2) if x not in (19, 20)]; a.box(9, F + 7, 17, 29, F + 7, 17, "container_red"); a.box(9, F + 6, 17, 29, F + 6, 17, "white_steel"); [a.box(x, F, 24, x, F + 3, 24, "white_steel") for x in (12, 20)]; [a.cyl(x, F + 4, 24, 2.3, F + 4, q.one("red_wool", "yellow_wool")) for x in (12, 20)]; ch = (9, 9)
    if k0 == 3:                # trucks
        pumps((10, 17), 15); canopy(6, 10, 21, 20, 8); shop(30, 6, 46, 12); L = 15
        for i, x in enumerate((26, 34, 41)):
            if i == q.i(0, 2) and i: continue
            g = q.one(*cars); a.box(x, F + 1, 16, x + 3, F + 5, 16 + L - 4, q.one("white_steel", g)); a.box(x, F, 18, x + 3, F, 19, "black_iron"); a.box(x, F, 25, x + 3, F, 26, "black_iron"); a.box(x, F, 28, x + 3, F + 3, 30, g); a.box(x, F + 2, 30, x + 3, F + 2, 30, "tower_glass"); a.box(x + 1, F + 2, 16, x + 2, F + 4, 25, "air")
        ch = (45, 7)
    if k0 == 4:                # the canopy came down
        pumps((14, 22, 30), 23); shop(10, 6, 26, 12, 4); [a.box(8 + k, F + max(0, 6 - k // 3), 17, 8 + k, F + max(0, 6 - k // 3), 28, "white_steel" if k % 5 else col) for k in range(27)]; a.box(9, F, 22, 9, F + 5, 22, "white_steel"); a.box(12, F, 18, 24, F + 1, 20, "air"); a.crumble(F + 4, 2, 4, 1, (slice(9, 28), slice(F + 2, None), slice(5, 14))); ch = (11, 7)
    s = q.one(3, 48); a.box(s, 1, 28, s, F + 8, 28, "white_steel"); a.box(s - 2, F + 8, 28, s + 2, F + 11, 28, col); a.box(s - 1, F + 9, 28, s + 1, F + 10, 28, "lamp")
    for k in range(q.i(1, 4)): a.car(4 + k * 13 + q.i(0, 4), F, q.one(32, 35), "x", q.one(*cars), k)
    a.swap("asphalt", "coarse_dirt", 0.15, 5, 1); a.swap(["old_concrete", "gravel"], "moss_block", 0.12, 5, 2); a.grow(0.05, 2); a.box(ch[0], F, ch[1], ch[0], F + 1, ch[1] + 1, "air"); q.crate(ch[0], F, ch[1], "city", "crate"); q.pad(26, 14)


def mine(q):
    """An adit with its hall, a deep shaft under a headframe, or an open pit with a digger left in it."""
    k0 = q.n % 3; G = 26 if k0 == 1 else 20 if k0 == 0 else 13; a = q.piece(47, G + 24, 47, G, base="stone"); F, c = q.F, q.c; ore = ("iron_ore", "coal_ore", "gold_ore", "copper_ore")[(q.n + 1) % 4]; iron = q.n % 2
    def hall(b):
        a.box(3, b - 1, 27, 44, b + 6, 43, "stone"); a.box(6, b + 1, 30, 40, b + 4, 34, "air"); a.box(6, b, 30, 40, b, 34, "gravel"); a.box(8, b, 32, 38, b, 32, q.plank); s = q.i(20, 34); a.box(s, b + 1, 34, s + 6, b + 5, 41, "air"); s2 = q.i(6, 14); a.box(s2, b + 1, 34, s2 + 3, b + 3, 41, "air")
        for u in range(8, 40, 7): a.box(u, b + 1, 30, u, b + 4, 30, q.log); a.box(u, b + 1, 34, u, b + 4, 34, q.log) if not (s <= u <= s + 6 or s2 <= u <= s2 + 3) else None; a.box(u, b + 4, 30, u, b + 4, 34, q.log)
        a.swap("stone", ore, 0.06, 3, 1, (slice(3, 45), slice(b - 1, b + 7), slice(27, 44)), rough=0.1); a.box(17, b + 1, 31, 19, b + 2, 33, "old_steel"); a.box(17, b + 2, 32, 19, b + 2, 32, ore); [a.box(u, b + 3, 32, u, b + 3, 32, "lantern") for u in (10, 25, 37)]; return (s + 3, b + 1, 40)
    def shed(x, z, w, d): a.room(x, q.G, z, x + w, F + 3, z + d, q.plank, q.plank); a.gable(x, F + 4, z, x + w, z + d, q.one("roof_slate", "rusty_steel", "roof_thatch"), q.plank, "x" if w > d else "z", 1); a.box(x + w // 2, F, z + d, x + w // 2, F + 1, z + d, "air")
    if k0 == 0:
        x = 14; a.box(6, q.G, 4, 24, q.G, 16, "gravel"); a.box(x - 5, q.G - 1, 14, x + 5, F + 3, 24, q.old); a.dome(x, F + 2, 20, 7, "grass_block", 5); a.box(x - 3, q.G - 1, 13, x + 3, F + 5, 18, q.st); a.box(x - 2, F, 9, x + 2, F + 3, 18, "air"); [a.box(x + u, F, 13, x + u, F + 3, 13, q.log) for u in (-3, 3)]; a.box(x - 3, F + 4, 13, x + 3, F + 4, 13, q.log)
        for k in range(16):
            z = 15 + k; yy = q.G - min(k, 13); a.box(x - 3, yy - 1, z, x + 3, yy + 5, z, "stone") if k > 2 else None; a.box(x - 2, yy + 1, z, x + 2, yy + 4, z, "air"); a.box(x - 2, yy, z, x + 2, yy, z, "gravel"); a.box(x, yy, z, x, yy, z, q.plank)
            if k % 4 == 3: [a.box(x + u, yy + 1, z, x + u, yy + 3, z, q.log) for u in (-2, 2)]; a.box(x - 2, yy + 4, z, x + 2, yy + 4, z, q.log); a.box(x - 1, yy + 3, z, x - 1, yy + 3, z, "lantern")
        b = q.G - 13; ch = hall(b); a.box(x - 2, b + 2, 27, x + 2, b + 5, 27, "air"); a.box(x - 2, b + 1, 28, x + 2, b + 4, 31, "air"); a.cone(33, F, 10, 6, F + 4, "cobblestone", 1); a.cone(32, F, 11, 4, F + 2, "gravel", 1); shed(22 if iron else 35, 4 if iron else 18, 7, 6)
    if k0 == 1:                # shaft and headframe
        x, z, b = 25, 24, 5; ch = hall(b); a.box(x - 4, b + 1, z - 4, x + 4, F, z + 4, "stone"); a.box(x - 3, b + 1, z - 3, x + 3, F + 14, z + 3, "air"); a.box(x - 2, b + 1, z + 3, x + 2, b + 4, 31, "air"); a.box(x - 4, b, z - 4, x + 4, b, z + 4, "gravel"); a.spiral(x, z, b, q.G, q.plank if iron else "old_steel", 2, q.log if iron else "girder_steel", floors=(q.G,)); g = "girder_red" if not iron else q.log
        a.walls(x - 4, F, z - 4, x + 4, F, z + 4, q.st); a.box(x + 2, F, z - 4, x + 4, F + 1, z + 4, "air"); a.box(x + 3, q.G, z - 3, x + 4, q.G, z + 3, q.st)
        [a.line((x + u * 5, F, z + v * 5), (x + u * 2, F + 13, z + v * 2), g, 0.5) for u in (-1, 1) for v in (-1, 1)]; a.box(x - 3, F + 13, z - 3, x + 3, F + 13, z + 3, "metal_grate"); a.line((x - 2, F + 12, z), (x - 14, F, z), g, 0.5); [a.box(x + round(math.cos(k * 0.52) * 2), F + 16 + round(math.sin(k * 0.52) * 2), z, x + round(math.cos(k * 0.52) * 2), F + 16 + round(math.sin(k * 0.52) * 2), z, "rusty_steel") for k in range(12)]
        a.room(4, q.G, z - 4, 11, F + 5, z + 4, "red_brick_old", "old_concrete", "rusty_steel"); a.box(7, F, z + 4, 8, F + 2, z + 4, "air"); a.box(11, F + 1, z, 11, F + 2, z, "air"); a.cyl(8, F, z - 1, 2, F + 2, "old_steel"); a.cone(38, F, 8, 6, F + 5, "gravel", 1)
    if k0 == 2:                # an open pit
        xx, zz = np.ogrid[:47, :47]; dd = np.hypot(xx - c, (zz - c) * 1.15) + (noise2(47, 47, 9, q.s["id"]) - 0.5) * 3
        for k in range(10): y = q.G - k; lim = 20 - (k // 3) * 4 - (k % 3 == 2) * 0.5; a.v[:, y][dd < lim] = 1; a.v[:, y - 1][dd < lim] = q.p.num("stone" if k % 3 else "gravel")
        for k in range(10): z = 5 + k; a.box(c - 2, q.G - k - 1, z, c + 1, q.G - k - 1, z, "gravel"); a.box(c - 2, q.G - k, z, c + 1, F + 2, z, "air")
        a.box(c - 2, q.G - 10, 15, c + 1, q.G - 10, 22, "gravel"); a.box(c - 2, q.G - 9, 15, c + 1, F + 2, 22, "air"); a.swap("stone", ore, 0.1, 3, 1, rough=0.1); b = q.G - 9
        a.box(c - 3, b, c + 3, c + 3, b, c + 6, "black_iron"); a.box(c - 2, b + 1, c + 3, c + 3, b + 3, c + 6, "container_yellow"); a.box(c - 2, b + 2, c + 3, c - 2, b + 3, c + 4, "tower_glass"); a.line((c - 3, b + 3, c + 5), (c - 6, b + 6, c + 5), "container_yellow", 0.5); a.line((c - 6, b + 6, c + 5), (c - 7, b + 1, c + 5), "old_steel", 0.5); shed(36, 1, 8, 6); ch = (c + 5, b, c)
        a.box(*ch, *ch, "air")
    q.crate(*ch, "industrial", "chest" if k0 == 1 else "crate"); q.pad(21, 14)


def wreck(q):
    """A wooden ship on the bottom."""
    L = q.i(26, 38); a = q.piece(L + 26, 44, 33, 5, base="sand"); v = ship(q.p, L, q.one("oak_planks", "spruce_planks", "dark_beam", "driftwood"), q.one("dark_beam", "driftwood"), q.i(1, 2), q.one("wool", "red_wool", "black_wool"), 1 if q.n % 3 else 0.62, q.n)
    a.v[:, q.F:, :] = 0; vv = v.v.copy(); vv[vv == 1] = q.p.num("water"); a.paste(vv, 8, q.G - 1, 16 - vv.shape[2] // 2, 0, q.n % 2 == 1)
    a.holes(0.12, 4, 1, None, ("oak_planks", "spruce_planks", "dark_beam", "driftwood"), "water"); a.swap(["oak_planks", "spruce_planks"], "driftwood", 0.3, 5, 2)
    for k in range(9): u, w = q.i(3, L + 20), q.i(3, 29); a.box(u, q.F, w, u + q.i(0, 3), q.F, w, q.one("driftwood", "barrel", "dark_beam", "coral_block", "gold_block" if k == 3 else "driftwood")) if a.v[u, q.F, w] < 2 else None
    x = 8 + L // 3 if q.n % 2 == 0 else L - L // 3 + 14; m = 16
    a.box(x - 1, q.G + 1, m - 1, x + 1, q.G + 3, m + 1, "water"); a.box(x, q.G + 1, m - 5, x, q.G + 3, m, "water"); a.box(x - 1, q.G, m - 1, x + 1, q.G, m + 1, "driftwood"); q.crate(x, q.G + 1, m + 1, "shipwreck", "chest" if q.n % 3 else "crate")
    q.pad(20, 14, flags="seabed")


def lighthouse(q):
    """Round and striped, square and stone, an iron frame, or only the foot of one."""
    k0 = q.n % 5; h = (q.i(18, 24), q.i(20, 28), 9, q.i(14, 18), q.i(22, 28))[k0]; a = q.piece(33, h + 20, 33, 6, base="stone"); F, c = q.F, q.c; col = q.one("container_red", "container_blue", "black_iron", "container_green")
    a.cyl(c, 1, c, 9, q.G, "cobblestone"); a.cyl(c, q.G, c, 8.5, q.G, "path_stones")
    if k0 in (0, 1, 2):
        wide = 6 if k0 == 2 else 4.4
        for y in range(F, F + h): a.cyl(c, y, c, wide - (y - F) / h * 0.8, y, (col if ((y - F) // 5) % 2 else "plaster_white") if k0 == 0 else ("white_steel" if (y - F) > h - 5 and k0 == 1 else "plaster_white" if k0 == 1 else q.st))
        a.cyl(c, F, c, wide - 1.7, F + h - 1, "air")
    if k0 == 3: a.box(c - 4, F, c - 4, c + 4, F + h - 1, c + 4, q.st); a.box(c - 3, F, c - 3, c + 3, F + h - 1, c + 3, "air"); [a.box(c + u, F, c + v, c + u, F + h, c + v, q.fine) for u in (-4, 4) for v in (-4, 4)]
    if k0 == 4:
        [a.line((c + u * 6, F, c + v * 6), (c + u * 3, F + h, c + v * 3), "girder_red", 0.5) for u in (-1, 1) for v in (-1, 1)]; a.cyl(c, F, c, 2.8, F + h - 1, "white_steel"); a.cyl(c, F, c, 1.9, F + h - 1, "air")
        for y in range(F + 5, F + h - 1, 6): w = 6 - round((y - F) / h * 3); a.walls(c - w, y, c - w, c + w, y, c + w, "girder_red")
    if k0 != 2:
        a.cyl(c, F + h, c, 5.4, F + h, "white_steel"); a.cyl(c, F + h + 1, c, 5.7, F + h + 1, "metal_grate", inner=4.8); a.cyl(c, F + h + 1, c, 3.4, F + h + 4, "glass", inner=2.4); a.cyl(c, F + h + 5, c, 4, F + h + 5, col if k0 < 3 else "verdigris"); a.dome(c, F + h + 6, c, 3, col if k0 < 3 else "verdigris", 3)
        a.spiral(c, c, q.G, F + h, "old_steel", 1, "girder_steel", floors=(F + h,)); a.box(c + 2, F + h + 1, c, c + 4, F + h + 2, c, "air"); a.box(c, F + h + 3, c, c, F + h + 4, c, "lamp")
        for y in range(F + 4, F + h - 2, 6): a.box(c - 5, y, c, c - 3, y + 1, c, "glass") if k0 != 4 else None
    else: a.spiral(c, c, q.G, F + 5, q.plank, 1, q.log, floors=(F + 5,)); a.crumble(F + 7, 3.5, 5, 1, (slice(None), slice(F + 3, None), slice(None))); a.cyl(c, F + 5, c, 4.4, F + 5, q.plank); a.spiral(c, c, q.G, F + 5, q.plank, 1, q.log); a.rubble([q.st, q.old], 0.3, F, 2, (c - 10, c - 10, c + 10, c + 10), 2); a.vines(0.08, 3, 4)
    a.box(c + 2, F, c, c + 7, F + 1, c, "air")
    if k0 in (1, 4): x = 1 if k0 == 1 else 21; a.box(x, 1, 1, x + 10, q.G, 8, "cobblestone"); house(a, x, F, 1, 10, 7, 1 + (k0 == 4), "plaster_white" if k0 == 1 else q.plank, "roof_slate", q.n, "s", 0.3)
    q.crate(c - 1 if k0 == 4 else c - 2, F if k0 != 2 else F + 6, c + 1, "wild", "crate"); q.pad(15, 12)


def jetty(q):
    """A fishing hut with its pier: over the water, on the beach, two of them, or a boathouse."""
    a = q.piece(41, 26, 45, 14, sit="sea"); G = q.G; q.F = G; k0 = q.n % 4; end = q.i(28, 40); wall = q.one("painted_red_planks", q.plank, "plaster_blue", "driftwood", "plaster_white"); roof = lambda: q.one("roof_thatch", "roof_slate", "roof_tile_brown", "rusty_steel")
    def deck(x0, z0, x1, z1):
        a.box(x0, G, z0, x1, G, z1, q.plank)
        for u in sorted({x0, x1} | set(range(x0, x1, 5))):
            for v in sorted({z0, z1} | set(range(z0, z1, 6))): a.box(u, 2, v, u, G - 1, v, q.log)
    def hut(x, z, w, d, door):
        a.walls(x, G + 1, z, x + w, G + 4, z + d, wall); a.box(x + 1, G + 1, z + 1, x + w - 1, G + 5, z + d - 1, "air"); a.gable(x, G + 5, z, x + w, z + d, roof(), wall, "x" if w >= d else "z", 1)
        a.box(x + w if door > 0 else x, G + 1, z + d // 2, x + w if door > 0 else x, G + 2, z + d // 2, "air")
        for u in (x + 2, x + w - 2): a.box(u, G + 2, z, u, G + 2, z, "cottage_window"); a.box(u, G + 2, z + d, u, G + 2, z + d, "cottage_window")
        a.box(x + w // 2, G + 4, z + d // 2, x + w // 2, G + 4, z + d // 2, "lantern")
    deck(19, 4, 21, end); [a.box(20 + s, G + 1, z, 20 + s, G + 1, z, q.log) for z in range(6, end, 6) for s in (-1, 1)]
    if k0 == 0: deck(22, 14, 31, 23); hut(23, 15, 7, 7, -1); a.box(22, G + 1, 18, 22, G + 3, 18, "air"); a.box(29, G + 1, 16, 29, G + 1, 17, "bed"); ch = (24, 21)
    if k0 == 1: deck(12, end - 2, 28, end); deck(9, 4, 18, 12); hut(10, 5, 7, 6, 1); a.box(18, G + 1, 8, 19, G + 3, 8, "air"); ch = (11, 10)
    if k0 == 2:        # two small huts, nets between
        deck(10, 12, 18, 18); hut(11, 13, 6, 4, 1); deck(22, 20, 30, 27); hut(23, 21, 6, 5, -1); a.box(18, G + 1, 15, 18, G + 3, 15, "air"); a.box(22, G + 1, 23, 22, G + 3, 23, "air"); [a.box(10, G + 1, z, 10, G + 4, z, q.log) for z in (20, 26)]; deck(9, 20, 18, 26); a.box(10, G + 3, 21, 10, G + 4, 25, "wool"); a.holes(0.4, 2, 1, (slice(10, 11), slice(G + 3, G + 5), slice(21, 26)), ("wool",)); ch = (28, 25)
    if k0 == 3:        # a boathouse: the boat floats inside
        deck(22, 10, 24, 27); deck(33, 10, 35, 27); deck(25, 10, 32, 12); a.walls(22, G + 1, 10, 35, G + 6, 27, wall); a.box(23, G + 1, 11, 34, G + 6, 27, "air"); a.gable(22, G + 7, 10, 35, 27, roof(), wall, "z", 1); a.box(22, G + 1, 14, 22, G + 2, 14, "air"); boat(a, 27, G - 1, 14, 10, "z", q.one("container_red", "container_blue", "plaster_white"), 0); a.box(28, G + 5, 18, 28, G + 5, 18, "lantern"); a.box(23, G + 6, 18, 34, G + 6, 18, q.log); ch = (34, 11)
    if q.chance(0.8): boat(a, q.one(13, 14) if k0 != 1 else 23, G - 1, end - 10, q.i(6, 9), "z", q.one("plaster_blue", "container_red", "oak_planks", "container_green"), 0)
    for u in range(q.i(1, 3)): a.box(19, G + 1, 9 + u * 7, 19, G + 1, 9 + u * 7, q.one("barrel", "hay_bale"))
    a.box(19, G - 1, end + 1, 21, G - 1, end + 2, q.plank); a.box(20, G + 1, end - 1, 20, G + 1, end, "air")
    q.crate(ch[0], G + 1, ch[1], "settlement", "crate"); q.p.pad(15, 14, y=97, at=(0, -16), flags="keep_plants"); q.p.pad(17, 12, y=90, flags="seabed", at=(0, 8))


def steps(q):
    """Small temples the forest closed over: stairs on one side, stairs on all, a sunken court, a stupa, a long platform."""
    k0 = q.n % 5; a = q.piece(43, 40, 43, 8 if k0 == 2 else 3); F, c = q.F, q.c; s = q.one(STONES[6], STONES[1], STONES[7], STONES[3]); plants = ("fern", "tall_grass", "big_fern")
    if k0 in (0, 1):
        n, r = (5, 12) if k0 == 0 else (6, 14)
        for k in range(n): z = r - k * 2; a.box(c - z, F + k * 2, c - z, c + z, F + k * 2 + 1, c + z, s[0]); a.walls(c - z, F + k * 2 + 1, c - z, c + z, F + k * 2 + 1, c + z, s[2])
        t = F + n * 2; e = r - n * 2 + 2
        for dx, dz in ((0, 1),) + (((0, -1), (1, 0), (-1, 0)) if k0 else ()): a.flight(c + dx * e, t - 1, c + dz * e, dx, dz, n * 2, s[2], 1, -1, q.G)
        e2 = e - 1; a.room(c - e2, t, c - e2, c + e2, t + 4, c + e2, s[0], s[2], s[0]); a.box(c - (e2 if k0 else 0), t, c, c + (e2 if k0 else 0), t + 2, c, "air"); a.box(c, t, c - (e2 if k0 else 0), c, t + 2, c + e2, "air"); a.box(c - e2 + 1, t + 5, c - e2 + 1, c + e2 - 1, t + 6, c + e2 - 1, s[2]); a.crumble(t + 3, 4, 5, 2, (slice(None), slice(t + 1, None), slice(None))); ch = (c - 1, t, c - e2 + 1)
        if k0 == 0: a.box(c - 1, F, c - r - 1, c + 1, F + 2, c + 1, "air"); a.box(c - 2, F, c - 2, c + 2, F + 3, c + 2, "air"); a.box(c - 2, F + 2, c - 2, c - 2, F + 2, c - 2, "torch"); ch = (c, F, c + 2)
    if k0 == 2:        # a sunken court with a pool
        for k in range(6): z = 15 - k * 2; a.box(c - z, F - k, c - z, c + z, F + 1, c + z, "air"); a.box(c - z, F - k - 1, c - z, c + z, F - k - 1, c + z, s[0] if k % 2 else s[2])
        a.walls(c - 16, F, c - 16, c + 16, F + 1, c + 16, s[0]); [a.box(c + u - 1, F, c + v - 1, c + u + 1, F + 1, c + v + 1, "air") for u, v in ((0, 16), (0, -16), (16, 0), (-16, 0))]; b = F - 5; a.box(c - 3, b - 1, c - 3, c + 3, b - 1, c + 3, "water"); a.box(c - 3, b - 2, c - 3, c + 3, b - 2, c + 3, s[2]); [a.box(c + u, F - 1, c + v, c + u, F + q.i(3, 6), c + v, s[2]) for u in (-12, 12) for v in (-12, 12)]; a.box(c - 1, b, c - 5, c + 1, b, c - 5, s[2]); ch = (c, b + 1, c - 5)
    if k0 == 3:        # a stupa
        a.box(c - 13, F, c - 13, c + 13, F, c + 13, s[2]); a.box(c - 11, F + 1, c - 11, c + 11, F + 2, c + 11, s[0]); a.dome(c, F + 3, c, 9, s[0], 9); a.box(c - 2, F + 12, c - 2, c + 2, F + 14, c + 2, s[2]); a.cone(c, F + 15, c, 3, F + 24, "gold_block" if q.chance(0.3) else s[2], 0.3); a.box(c - 1, F + 3, c + 1, c + 1, F + 5, c + 12, "air"); a.box(c - 3, F + 3, c - 3, c + 3, F + 6, c + 3, "air"); a.box(c - 3, F + 5, c, c - 3, F + 5, c, "torch"); a.flight(c, F + 2, c + 11, 0, 1, 3, s[2], 1, -1, q.G)
        for u in (-9, 0, 9):
            for v in (-11, 11): (a.cone(c + u, F + 1, c + v, 1.6, F + 6, s[2], 0.3)) if u else None
        ch = (c, F + 3, c - 3)
    if k0 == 4:        # a long platform with pillars and a broken roof
        a.box(c - 17, F, c - 8, c + 17, F + 2, c + 8, s[0]); a.walls(c - 17, F + 2, c - 8, c + 17, F + 2, c + 8, s[2]); a.flight(c, F + 2, c + 9, 0, 1, 3, s[2], 3, -1, q.G)
        for u in range(-15, 16, 5):
            for v in (-6, 6): a.box(c + u, F + 3, c + v, c + u + 1, F + 8, c + v + 1, s[2])
        a.box(c - 16, F + 9, c - 7, c + 17, F + 9, c + 8, s[0]); a.box(c - 13, F + 10, c - 5, c + 14, F + 10, c + 6, s[2]); a.box(c - 6, F + 11, c - 2, c + 6, F + 12, c + 3, s[0]); a.holes(0.35, 6, 3, (slice(None), slice(F + 9, None), slice(None))); a.crumble(F + 8 + np.linspace(6, -4, 43)[:, None], 2, 5, 3, (slice(None), slice(F + 3, None), slice(None))); ch = (c - 12, F + 3, c)
    a.swap(s[0], s[1], 0.35, 5, 3); q.settle(); a.vines(0.1, 4, 6); a.grow(0.25, 5, plants=plants) if k0 != 2 else a.grow(0.1, 5, plants=plants)
    if q.chance(0.6): u, v = q.one((-1, -1), (1, -1), (-1, 1)); a.tree(c + u * 15, F, c + v * 15, 1.2, q.log, q.leaf, 3)
    q.crate(*ch, "ancient", "chest" if k0 in (0, 3) else "crate"); q.pad(19, 12)


def treehouse(q):
    """A platform round the trunk, a cabin between two trees, or three small decks on the way up."""
    a = q.piece(43, 46, 43); F, c = q.F, q.c; h = q.i(17, 24); log = q.log; k0 = q.n % 3; sd = q.i(0, 9)
    def big(x, z, h, r=2.3, m=9):
        a.cyl(x, 1, z, r, F + h, log); [a.line((x, F + 1, z), (x + math.cos(u + sd) * 5, q.G, z + math.sin(u + sd) * 5), log, 0.8) for u in (0.3, 1.9, 3.2, 4.9)]
        for k in range(m): an = k * 6.28 / m * 1.3 + sd; rr = (3 + r) + k % 3 * 2; u, v = x + math.cos(an) * rr, z + math.sin(an) * rr; y = F + h - 1 + k % 4 * 2; a.line((x, F + h - 3, z), (u, y, v), log, 0.6); a.dome(u, y - 1, v, q.i(3, 5), q.leaf, 3.4)
        a.dome(x, F + h + 4, z, 6, q.leaf, 4.5); a.cyl(x, 1, z, r, F + h, log)
    def hut(x, y, z, w, d, roof): a.room(x, y, z, x + w, y + 4, z + d, q.plank, q.plank, None); a.gable(x, y + 5, z, x + w, z + d, roof, q.plank, "x" if w > d else "z", 1); a.box(x + w // 2, y + 2, z, x + w // 2, y + 2, z, "cottage_window"); a.box(x + w // 2, y + 4, z + d // 2, x + w // 2, y + 4, z + d // 2, "lantern")
    if k0 == 0:
        big(c, c, h); y1 = F + q.i(8, 11); a.cyl(c, y1 + 1, c, 6.3, y1 + 5, "air"); a.cyl(c, y1, c, 7, y1, q.plank); a.cyl(c, y1 + 1, c, 7.2, y1 + 1, log, inner=6.4); a.cyl(c, y1 + 1, c, 2.3, y1 + 6, log); hut(c + 3, y1, c - 3, 4, 5, "roof_thatch"); a.box(c + 4, y1 + 1, c + 2, c + 4, y1 + 2, c + 2, "air"); a.box(c + 6, y1 + 1, c - 2, c + 6, y1 + 1, c - 2, "bed"); ch = (c, y1 + 1, c + 5); sx, tx = c - 9, c - 5; z = c
    if k0 == 1:
        big(c - 9, c, h, 1.8, 7); big(c + 9, c, h - 3, 1.8, 7); y1 = F + q.i(7, 9); a.box(c - 7, y1 + 1, c - 5, c + 7, y1 + 8, c + 5, "air"); a.box(c - 7, y1, c - 4, c + 7, y1, c + 4, q.plank); a.box(c - 7, y1 - 1, c - 3, c + 7, y1 - 1, c - 3, log); a.box(c - 7, y1 - 1, c + 3, c + 7, y1 - 1, c + 3, log); hut(c - 3, y1, c - 4, 8, 6, q.one("roof_slate", q.plank, "moss_block")); a.box(c - 3, y1 + 1, c - 1, c - 3, y1 + 2, c - 1, "air"); a.box(c + 4, y1 + 1, c + 1, c + 4, y1 + 1, c + 1, "bed"); ch = (c + 4, y1 + 1, c - 3); a.cyl(c - 9, 1, c, 1.8, F + h, log); a.cyl(c + 9, 1, c, 1.8, F + h - 3, log); sx, tx, z = c - 7, c - 5, c + 7; a.box(c - 7, y1, c + 3, c - 4, y1, c + 8, q.plank); a.box(c - 7, y1 + 1, c + 3, c - 4, y1 + 4, c + 8, "air")
    if k0 == 2:
        big(c, c, h + 4, 2.3, 10); ys = [F + 5, F + 10, F + 15]; y1 = ys[-1]; ps = [(c - 6, c), (c, c + 7), (c + 7, c)]
        for (u, v), y in zip(ps, ys): a.box(u - 3, y + 1, v - 3, u + 3, y + 4, v + 3, "air"); a.box(u - 3, y, v - 3, u + 3, y, v + 3, q.plank); a.line((u, y - 1, v), (c, y - 5, c), log, 0.5)
        a.cyl(c, 1, c, 2.3, F + h, log); a.box(c - 5, F + 6, c + 3, c - 5, F + 6, c + 3, "lantern"); sx, tx, z = c - 9, c - 8, c
        for k in range(5): a.box(c - 6 + k, F + 5 + k + 1, c + 4 + (k > 1), c - 6 + k, F + 5 + k + 1, c + 5 + (k > 1), q.plank); a.box(c - 6 + k, F + 7 + k, c + 4 + (k > 1), c - 6 + k, F + 10 + k, c + 5 + (k > 1), "air"); a.box(c + 4 + (k > 1), F + 11 + k, c + 7 - k, c + 5 + (k > 1), F + 11 + k, c + 7 - k, q.plank); a.box(c + 4 + (k > 1), F + 12 + k, c + 7 - k, c + 5 + (k > 1), F + 15 + k, c + 7 - k, "air")
        ch = (c + 9, y1 + 1, c - 2); a.box(c + 5, y1 + 4, c - 3, c + 10, y1 + 4, c + 3, "roof_thatch"); [a.box(u, y1 + 1, v, u, y1 + 3, v, log) for u in (c + 5, c + 10) for v in (c - 3, c + 3)]; y1 = ys[0]
    a.box(sx + 1, y1 + 1, z - 1, tx, y1 + 3, z + 1, "air"); a.box(sx + 1, y1, z - 1, tx, y1, z + 1, q.plank); a.box(sx - 1, F, z - 1, sx + 1, y1 + 3, z + 1, "air"); a.spiral(sx, z, q.G, y1, q.plank, 1, log, floors=(y1,)); q.crate(*ch, "wild", "crate"); q.pad(14, 10)


def huts(q):
    """Round mud houses inside a thorn fence."""
    a = q.piece(41, 16, 41); F, c = q.F, q.c; q.ground(15, "coarse_dirt", 1); n = q.i(3, 6)
    for k in range(48):
        an = k * math.pi / 24
        if 0.2 < an < 0.6: continue
        a.box(round(c + math.cos(an) * 17), F, round(c + math.sin(an) * 17), round(c + math.cos(an) * 17), F + (k % 3 == 0), round(c + math.sin(an) * 17), q.one("acacia_log", "dead_bush", "acacia_log"))
    for k in range(n):
        an = 1.2 + k * (5.2 / n); u, v = round(c + math.cos(an) * 10.5), round(c + math.sin(an) * 10.5); R = q.i(3, 4); hh = q.i(2, 3); wall = q.one("mud_plaster", "red_claystone", "ochre_bricks")
        a.cyl(u, q.G, v, R + 0.3, q.G, wall); a.cyl(u, F, v, R + 0.3, F + hh, wall, inner=R - 0.7); a.cyl(u, F, v, R - 0.7, F + hh, "air"); d = (-round(math.cos(an)), 0) if abs(math.cos(an)) > abs(math.sin(an)) else (0, -round(math.sin(an))); a.box(u + d[0] * 2, F, v + d[1] * 2, u + d[0] * (R + 1), F + 1, v + d[1] * (R + 1), "air")
        a.cone(u, F + hh + 1, v, R + 1.6, F + hh + R + 2, "roof_thatch", 0.3) if k != q.n % n or n < 4 else a.rubble([wall, "roof_thatch"], 0.4, F, 1, (u - 2, v - 2, u + 2, v + 2), 2)
        if k == 0: q.crate(u - d[0], F, v - d[1], "settlement", "crate")
        elif q.chance(0.6): a.box(u - d[0], F, v - d[1], u - d[0], F, v - d[1], q.one("barrel", "bed", "hay_bale"))
    a.box(c, q.G, c, c, q.G, c, "cinder"); a.box(c, F, c, c, F, c, "acacia_log"); a.cyl(c + 5, F, c - 4, 1.4, F + 1, "mud_plaster"); a.tree(c - 3, F, c + 2, 1.1, "acacia_log", "acacia_leaves", 1); q.pad(19, 12)


def aqueduct(q):
    """A few arches of something that once crossed the whole valley."""
    k0 = q.n % 5; n, h, fw = ((4, 9, 4), (4, 17, 4), (5, 12, 4), (3, 12, 6), (6, 8, 3))[k0]; st = fw * 2 + 1; L = n * st + 3; a = q.piece(L + 14, h + 14, 27); F, m = q.F, q.m; x0 = 7; top = F + h
    a.box(x0, top - 3, m - 2, x0 + L - 1, top, m + 2, q.st)
    for k in range(n + 1): x = x0 + 1 + k * st; a.box(x - 1, 1, m - 2, x + 1, top, m + 2, q.st); a.box(x - 2, F, m - 3, x + 2, F + 1, m + 3, q.fine)
    for k in range(n): x = x0 + 1 + k * st + fw; a.box(x - fw + 1, top - 3 - fw, m - 2, x + fw - 1, top - 3, m + 2, q.st); a.arch("z", m - 2, 5, x + (st % 2 == 0), F, fw - 1, rise=h - 3 - fw + 1)
    if h > 14:
        for k in range(n): x = x0 + 1 + k * st + fw; a.box(x - fw, F + 7, m - 1, x + fw, F + 8, m + 1, q.fine)
    a.box(x0, top + 1, m - 2, x0 + L - 1, top + 3, m + 2, q.st); a.box(x0, top + 2, m - 1, x0 + L - 1, top + 3, m + 1, "air"); a.walls(x0, top + 1, m - 3, x0 + L - 1, top + 1, m + 3, q.fine)
    t = np.linspace(0, 1, L + 14); line = {0: top + 5 - 14 * t ** 3, 1: top + 5 - 26 * np.clip(t - 0.45, 0, 1), 2: np.where((t > 0.35) & (t < 0.68), F + 5, top + 5), 3: top + 6 - 0 * t, 4: top + 4 - 12 * np.abs(np.sin(t * 9)) ** 6}[k0]
    if k0 == 3: x = x0 + 1; a.box(x - 5, 1, m - 5, x + 1, top + 6, m + 5, q.st); a.box(x - 4, F, m - 4, x, top + 5, m + 4, "air"); a.spiral(x - 2, m, q.G, top + 1, q.plank, 1, q.log, floors=(top + 1,)); a.box(x, top + 2, m, x + 2, top + 3, m, "air"); a.box(x - 3, F, m + 4, x - 3, F + 1, m + 5, "air"); a.hip(x - 5, top + 7, m - 5, x + 1, m + 5, "roof_tile_red", 1)
    a.crumble(line[:, None], 2.5, 6, 1, (slice(None), slice(F + 1, None), slice(None))) if k0 != 3 else a.crumble(top + 6 - 30 * np.clip(t - 0.7, 0, 1)[:, None], 1, 6, 1, (slice(None), slice(F + 1, None), slice(None)), keep=("roof_tile_red",)); q.settle(); a.rubble([q.st, q.old], 0.3, F, 2, (L // 2, m - 8, L + 12, m + 8), 2)
    a.swap(q.st, q.old, 0.25, 5, 3); a.vines(0.08, 4, 8); a.grow(0.08, 5); q.crate(*((x0 + 1 + fw + 1, F, m + 1) if k0 != 3 else (x0 - 3, F, m - 3)), "ruin_common", "crate"); q.pad(L // 2 + 4, 12)


def bunker(q):
    """Five ways to hide: a hatch, a door in a hill, a line of concrete with a trench, an empty silo, vents in a field."""
    k0 = q.n % 5; C = q.one("old_concrete", "dark_concrete", "mossy_concrete")
    def under(x0, z0, x1, z1, b, rooms):
        a.box(x0 - 1, b - 1, z0 - 1, x1 + 1, b + 4, z1 + 1, C); a.box(x0, b, z0, x1, b + 3, z1, "air"); xs = sorted(q.r.choice(np.arange(x0 + 4, x1 - 3, 3), rooms - 1, replace=False)) if rooms > 1 else []
        for x in xs: a.box(x, b, z0, x, b + 3, z1, C); z = q.i(z0 + 1, z1 - 1); a.box(x, b, z, x, b + 1, z, "air")
        edge = [x0] + list(xs) + [x1]
        for i in range(len(edge) - 1):
            u, v = int(edge[i]) + 1, int(edge[i + 1]) - 1; kind = (i + q.n) % 3; a.box((u + v) // 2, b + 3, (z0 + z1) // 2, (u + v) // 2, b + 3, (z0 + z1) // 2, "lamp")
            for x in range(u, v + 1, 2): a.box(x, b, z1, x, b + (kind == 1), z1, ("bed", "barrel", "metal_panel")[kind]) if q.chance(0.8) else None
        return edge
    if k0 == 0:
        a = q.piece(37, 24, 33, 14, base="stone"); F, G = q.F, q.G; under(7, 6, 29, 14, 3, 3); a.box(5, 2, 7, 13, 7, 13, C); a.box(6, 3, 8, 13, 6, 12, "air"); a.cyl(9, 3, 10, 3.4, F + 3, C); a.cyl(9, 3, 10, 2.5, F + 2, "air"); a.box(10, 3, 10, 14, 5, 12, "air"); a.spiral(9, 10, 2, G, "old_steel", 1, "girder_steel", floors=(G,)); a.dome(9, F + 3, 10, 3.6, C, 1.6); a.box(11, F, 10, 13, F + 1, 10, "air"); a.walls(3, F, 3, 33, F, 29, "black_iron"); a.v[4::3, F, [3, 29]] = 1; a.v[[3, 33], F, 4::3] = 1; a.box(14, F, 3, 19, F, 3, "air"); a.box(14, F, 29, 19, F, 29, "air"); ch = (28, 3, 6)
    if k0 == 1:        # a mound with a steel door
        a = q.piece(37, 24, 37, 3); F, G = q.F, q.G; a.dome(18, G, 18, 16, "grass_block", 9, 0); under(8, 13, 28, 21, F, 3); a.box(17, F, 22, 20, F + 3, 36, "air"); [a.box(u, F, 22, u, F + 5, 34, C) for u in (16, 21)]; a.box(17, F + 4, 22, 20, F + 4, 30, C); a.box(17, F, 22, 20, F + 2, 22, "air"); a.box(16, F, 24, 17, F + 3, 24, "container_green"); a.box(20, F, 24, 21, F + 3, 24, "container_green"); a.box(17, G, 22, 20, G, 36, "old_concrete"); a.box(18, F + 9, 18, 18, F + 12, 18, "old_steel"); ch = (9, F, 14)
    if k0 == 2:        # pillbox and trench
        a = q.piece(47, 18, 33, 6); F, G = q.F, q.G; x = 23
        for u in range(3, 44): z = 16 + round(math.sin(u * 0.45) * 3); a.box(u, G - 3, z - 2, u, G, z + 2, "coarse_dirt"); a.box(u, G - 2, z - 1, u, F + 1, z + 1, "air"); a.box(u, F, z - 3, u, F, z - 2, "sandstone" if u % 2 else "coarse_dirt")
        for k in range(3): [a.box(e + s * k, G - 2, 13, e + s * k, G - 3 + k, 20, "coarse_dirt") for e, s in ((5, -1), (41, 1))]
        z = 16 + round(math.sin(x * 0.45) * 3); a.cyl(x, G - 3, z, 6, F + 3, C); a.cyl(x, G - 2, z, 4.4, F + 1, "air"); a.box(x - 7, G - 2, z - 1, x + 7, G, z + 1, "air"); a.box(x - 3, F, z - 7, x + 3, F, z - 4, "air"); a.box(x, G + 1, z, x, G + 1, z, "lantern")
        for u in range(4, 44, 3): a.line((u, F, 5), (u + 1, F + 1, 6), "rusty_steel", 0.5)
        a.box(3, F, 4, 43, F, 4, "black_iron"); a.holes(0.5, 3, 1, (slice(None), slice(F, F + 1), slice(4, 5)), ("black_iron",)); ch = (x + 2, G - 2, z + 3)
    if k0 == 3:        # a silo without what stood in it
        a = q.piece(41, 34, 35, 26, base="stone"); F, G = q.F, q.G; x, z, b = 14, 17, 3; a.cyl(x, b - 1, z, 8, F, C); a.cyl(x, b, z, 6.6, F, "air"); a.box(x - 10, F, z - 8, x + 10, F, z - 8, "hazard_stripe"); a.box(x - 10, F, z + 8, x + 10, F, z + 8, "hazard_stripe"); a.box(x - 11, F, z - 7, x - 8, F + 1, z + 7, "old_steel")
        a.box(23, G - 6, z - 4, 35, F + 3, z + 4, C); a.box(24, G - 5, z - 3, 34, G - 1, z + 3, "air"); a.box(24, F, z - 3, 34, F + 2, z + 3, "air"); a.box(35, F, z, 35, F + 1, z, "air"); a.box(20, G - 5, z, 24, G - 4, z, "air"); a.spiral(31, z, G - 6, G, "old_steel", 1, "girder_steel", floors=(G,)); a.cyl(x, G - 6, z, 6.6, G - 6, "metal_grate", inner=5); a.box(24, G - 5, z + 3, 28, G - 4, z + 3, "metal_panel"); a.box(26, G - 3, z + 3, 27, G - 3, z + 3, "station_glow_window")
        a.spiral(x + 4, z + 1, b - 1, G - 6, "old_steel", 1, "girder_steel", floors=(G - 6,)); ch = (x - 4, b, z)
    if k0 == 4:        # a broken stair and too many vents
        a = q.piece(41, 22, 35, 10, base="stone"); F, G = q.F, q.G; b = 3; under(6, 18, 34, 27, b, 4); n = G - b + 1
        for k in range(n): z = 17 - n + 1 + k; y = G - k; a.box(8, y - 1, z, 12, F + (2 if k > 3 else 0), z, C); a.box(9, y, z, 11, F + 3 if k < 4 else y + 3, z, "air"); a.box(9, y - 1, z, 11, y - 1, z, C)
        a.box(9, b, 17, 11, b + 2, 18, "air"); [(a.box(x, F, z, x, F + q.i(1, 2), z, "old_steel"), a.box(x, F + 3, z, x + 1, F + 3, z, "old_steel")) for x, z in ((16, 20), (22, 25), (27, 19), (33, 24), (30, 28))]; a.box(20, F, 6, 24, F + 4, 6, "white_steel"); a.box(19, F + 4, 5, 25, F + 7, 5, "metal_grate"); ch = (33, b, 19)
    a.box(ch[0], ch[1], ch[2], ch[0], ch[1] + 1, ch[2], "air"); q.crate(*ch, "military", "chest" if k0 in (0, 3) else "crate"); a.swap(C, "mossy_concrete", 0.15, 5, 2); q.pad(20, 12)


def farm(q):
    """Barns, fields that seeded themselves, an orchard, a glasshouse, sheep pens. Never in the same order."""
    a = q.piece(57, 26, 51); F = q.F; col = q.one("painted_red_planks", q.plank, "plaster_white", "driftwood", "red_brick_old"); w, d = q.i(11, 18), q.i(8, 13); k0 = q.n % 5; long = q.chance(0.5)
    if long: w, d = d, w
    x, z = q.i(3, 8), q.i(3, 6); h = q.i(4, 6); X, Z = x + w, z + d
    a.box(x, 1, z, X, q.G, Z, "cobblestone"); a.walls(x, F, z, X, F + h, Z, col); a.box(x + 1, F, z + 1, X - 1, F + h, Z - 1, "air"); a.gable(x, F + h + 1, z, X, Z, q.one("roof_slate", "roof_thatch", "rusty_steel", "roof_tile_red"), col, "x" if w > d else "z", 1); mx = (x + X) // 2; a.box(mx - 1, F, Z, mx + 2, F + 3, Z, "air"); a.box(mx - 2, F, Z, mx - 2, F + 3, Z, "white_steel"); a.box(mx + 3, F, Z, mx + 3, F + 3, Z, "white_steel"); a.box(mx - 2, F + 4, Z, mx + 3, F + 4, Z, "white_steel")
    for k in range(6): u, v = q.i(x + 1, X - 2), q.i(z + 1, z + 4); a.box(u, F, v, u + 1, F + q.i(0, 1), v, "hay_bale")
    if q.chance(0.6): a.cyl(X + 5, 1, z + 5, 3, F + q.i(9, 14), "white_steel"); hh = int(np.max(np.nonzero(a.v[X + 5, :, z + 5] > 1))); a.dome(X + 5, hh, z + 5, 3, "old_steel", 2.6)
    else: [a.line((X + 5 + u * 2, F, z + 4 + v * 2), (X + 5, F + 11, z + 4), q.log, 0.5) for u in (-1, 1) for v in (-1, 1)]; [a.line((X + 5, F + 12, z + 5), (X + 5 + round(math.cos(k * 0.785) * 3), F + 12 + round(math.sin(k * 0.785) * 3), z + 5), "white_steel", 0.5) for k in range(8)]
    z0 = Z + 6
    if k0 in (0, 2, 4):        # grain, in rows one way or the other
        x1 = 52 if k0 != 4 else 28
        for v in range(z0, 49):
            for u in range(4, x1):
                if (v if k0 else u) % 2 or (u + v) % 23 < 2: continue
                a.box(u, q.G, v, u, q.G, v, "coarse_dirt"); a.box(u, F, v, u, F, v, "wheat_crop" if q.r.random() < 0.55 else q.one("wild_wheat", "tall_grass", "air", "poppy", "sunflower_stem" if k0 == 2 else "poppy"))
        for u in range(3, x1 + 1): (a.box(u, F, z0 - 2, u, F + (u % 4 == 0), z0 - 2, q.log), a.box(u, F, 49, u, F + (u % 4 == 0), 49, q.log)) if u % 13 else None
    if k0 in (1, 4):           # an orchard
        for u in range(7 if k0 == 1 else 33, 53, 7):
            for v in range(z0 + 2, 48, 7): a.tree(u + q.i(0, 1), F, v, 0.55, q.one("oak_log", "cherry_log"), q.one("oak_leaves", "cherry_leaves", "maple_leaves") if q.n % 2 else "cherry_leaves", u * v) if q.chance(0.85) else a.box(u, F, v, u, F, v, "oak_log")
    if k0 == 3:                # pens and a glasshouse
        for u0, v0, u1, v1 in ((4, z0, 20, 48), (22, z0, 34, z0 + 12)): a.walls(u0, F, v0, u1, F, v1, q.log); a.v[u0 + 1:u1:2, F, [v0, v1]] = q.p.num("spruce_planks"); a.box(u0 + 4, F, v0, u0 + 6, F, v0, "air"); a.box(u0 + 2, F, v1 - 3, u0 + 5, F, v1 - 3, "hay_bale"); a.box(u0 + 8, F, v0 + 4, u0 + 10, F, v0 + 4, "cobblestone")
        a.walls(38, F, z0 + 2, 50, F + 3, 47, "glass"); a.box(38, F, z0 + 2, 50, F, 47, "red_brick_old"); a.box(39, F, z0 + 3, 49, F + 3, 46, "air"); a.gable(38, F + 4, z0 + 2, 50, 47, "glass", "glass", "z", 0); a.box(44, F, z0 + 2, 44, F + 2, z0 + 2, "air"); a.holes(0.2, 3, 2, (slice(37, 52), slice(F + 1, None), slice(z0, 49)), ("glass",)); [a.box(u, F, v, u, F, v, q.one("wheat_crop", "tulip", "big_fern", "sunflower_stem")) for u in (40, 42, 46, 48) for v in range(z0 + 4, 46)]
    if q.chance(0.6): house(a, 36, F, q.i(3, 6), q.i(9, 12), q.i(6, 8), q.i(1, 2), q.one("plaster_cream", "plaster_white", q.plank, "red_brick_old"), q.one("roof_tile_red", "roof_slate", "roof_thatch"), q.n, "s", 0.2)
    else: u, v = 38, 10; g = q.one("container_green", "container_red", "container_blue"); a.box(u, F, v, u + 4, F, v + 2, g); a.box(u + 2, F + 1, v, u + 4, F + 2, v + 2, g); a.box(u + 3, F + 1, v + 1, u + 3, F + 2, v + 1, "glass"); [a.cyl(u + s, F, v + t, 1.4, F, "black_iron") for s in (0, 4) for t in (-1, 3)]
    a.holes(0.06, 4, 1, (slice(None), slice(None), slice(0, Z + 2)), (col,)); a.box(x + 1, F, Z - 1, x + 1, F + 1, Z - 2, "air"); q.crate(x + 1, F, Z - 1, "farm", "crate"); q.pad(29, 16)


def train(q):
    """A piece of line, and wagons that left it."""
    n = q.i(2, 4); a = q.piece(61, 16, 35); F, m = q.F, q.m; a.box(0, q.G, m - 3, 60, q.G, m + 3, "gravel")
    for x in range(0, 61): (a.box(x, F, m - 2, x, F, m + 2, "dark_beam") if x % 2 == 0 else a.box(x, F, m - 2, x, F, m + 2, "gravel")); a.box(x, F + 1, m - 1, x, F + 1, m - 1, "rusty_steel"); a.box(x, F + 1, m + 1, x, F + 1, m + 1, "rusty_steel")
    kinds = ["container_red", "container_blue", "dark_green_copper", "rusty_steel", "plaster_cream", "container_yellow"]; x = 3
    for k in range(n):
        L = q.i(11, 14); col = q.one(*kinds) if q.n != 5 or k else "container_red"; off = 0 if k < n - 2 else q.one(-7, 5, 6, -8) if k == n - 1 else q.one(0, 0, 2); z = m + off; y = F + 2 if abs(off) < 3 else F
        a.box(x, y, z - 2, x + L, y, z + 2, "black_iron"); kind = (q.n + k) % 3
        if kind == 0: a.box(x, y + 1, z - 2, x + L, y + 5, z + 2, col); a.box(x + 1, y + 1, z - 1, x + L - 1, y + 4, z + 1, "air"); a.box(x + 5, y + 1, z - 2, x + 7, y + 3, z + 2, "air"); a.box(x, y + 6, z - 1, x + L, y + 6, z + 1, "old_steel")
        elif kind == 1: a.cyl(0, 0, 0, 0.1, 0, "air"); [a.box(x + 1, y + 1 + h, z - ww, x + L - 1, y + 1 + h, z + ww, col) for h, ww in ((0, 1), (1, 2), (2, 2), (3, 2), (4, 1))]
        else:
            a.box(x, y + 1, z - 2, x + L, y + 5, z + 2, col); a.box(x + 1, y + 1, z - 1, x + L - 1, y + 4, z + 1, "air"); a.box(x, y + 1, z, x, y + 2, z, "air")
            for u in range(x + 2, x + L - 1, 2): a.box(u, y + 3, z - 2, u, y + 3, z + 2, "glass") if u % 4 else None; a.box(u, y + 1, z - 1, u, y + 1, z - 1, "red_wool")
            a.box(x + 1, y + 3, z - 1, x + L - 1, y + 3, z + 1, "air")
        if k == 0: hx = (x + 6, y + 1, z) if kind == 0 else None
        x += L + 2
    a.holes(0.08, 4, 2, (slice(None), slice(F + 2, None), slice(None)), kinds); a.swap(kinds, "rusty_steel", 0.2, 5, 3); a.grow(0.08, 4); q.crate(30, F, m - 9, "industrial", "crate"); q.pad(26, 14); q.p.pad(18, 14, at=(-18, 0), flags="keep_plants"); q.p.pad(18, 14, at=(18, 0), flags="keep_plants")


def garden(q):
    """A walled garden with a well."""
    a = q.piece(33, 14, 33); F, c = q.F, q.c; R = q.i(9, 13); gate = q.i(0, 3); a.v[c - R:c + R + 1, q.G, c - R:c + R + 1] = q.p.num("grass_block"); a.walls(c - R, 1, c - R, c + R, F + 2, c + R, q.st); a.walls(c - R, F + 3, c - R, c + R, F + 3, c + R, q.fine)
    d = ((1, 0), (-1, 0), (0, 1), (0, -1))[gate]; a.box(c + d[0] * R - abs(d[1]), F, c + d[1] * R - abs(d[0]), c + d[0] * R + abs(d[1]), F + 3, c + d[1] * R + abs(d[0]), "air")
    a.box(c - R + 1, q.G, c, c + R - 1, q.G, c, "path_stones"); a.box(c, q.G, c - R + 1, c, q.G, c + R - 1, "path_stones")
    a.cyl(c, 1, c, 2.4, F, q.fine); a.cyl(c, 1, c, 1.5, F, "air"); a.cyl(c, 1, c, 1.5, q.G, "water"); [a.box(c + u, F + 1, c, c + u, F + 3, c, q.log) for u in (-2, 2)]; a.box(c - 2, F + 4, c - 1, c + 2, F + 4, c + 1, q.one("roof_tile_red", "roof_thatch", "roof_slate"))
    for u in range(-R + 2, R - 1, 2):
        for v in range(-R + 2, R - 1, 2):
            if abs(u) < 3 or abs(v) < 3: continue
            k = (u > 0) * 2 + (v > 0)
            a.box(c + u, F, c + v, c + u, F, c + v, [q.one("tulip", "poppy"), q.one("wheat_crop", "tall_grass"), q.one("lavender", "bluebell"), "sunflower_stem"][(k + q.n) % 4] if q.chance(0.8) else "air")
    for u, v in ((-1, -1), (1, 1)): a.tree(c + u * (R - 4), F, c + v * (R - 4), 0.7, q.log, q.leaf, u) if q.n % 2 else a.cypress(c + u * (R - 3), F, c - v * (R - 3), 7)
    a.crumble(F + 2, 2.5, 5, 1, (slice(None), slice(F + 1, None), slice(None)), keep=()) if q.n % 3 == 0 else None
    a.swap(q.st, q.old, 0.25, 4, 2); a.vines(0.08, 3, 3); q.crate(c - R + 2, F, c + R - 2, "farm", "crate"); q.pad(16, 12)


def dome(q):
    """People who looked up: an observatory, twin domes, one on a tower, a radio dish, instruments of stone."""
    k0 = q.n % 5; a = q.piece(45, 44, 39); F, c, m = q.F, q.c, q.m; wall = q.one("plaster_white", "white_steel", q.st); top = "verdigris" if k0 == 0 else q.one("white_steel", "verdigris", "old_steel")
    def one(x, z, R, h, hollow=True):
        a.cyl(x, 1, z, R + 1, q.G, "old_concrete"); a.cyl(x, F, z, R, F + h, wall); a.cyl(x, F, z, R - 1.2, F + h, "air"); a.cyl(x, F + h + 1, z, R + 0.6, F + h + 1, "old_steel"); a.dome(x, F + h + 1, z, R, top, R, 1.3); a.cyl(x, F + h - 1, z, R - 1.2, F + h + 1, "air"); a.cyl(x, q.G, z, R - 1.2, q.G, q.plank); f = F if h < 10 else F + h - 3
        if f > F: a.cyl(x, f - 1, z, R - 1.2, f - 1, q.plank); a.spiral(x - R + 3, z, q.G, f - 1, q.plank, 1, q.log, floors=(f - 1,))
        a.box(x - 1, F + h + 2, z, x + 1, F + h + R + 3, z + R + 1, "air"); a.line((x, f, z), (x, f + 3, z), "old_steel", 0.8); a.line((x, f + 3, z - 1), (x, F + h + R - 2, z + R - 3), "white_steel", 1.0); a.line((x, F + h + R - 2, z + R - 3), (x, F + h + R - 1, z + R - 2), "glass", 0.6); a.box(x, F, z - R - 1, x, F + 1, z - R + 2, "air")
        for u, v in ((1, 0.4), (0.8, 0.9)): a.box(round(x + u * (R - 2)), f, round(z - v * (R - 3)), round(x + u * (R - 2)), f + 1, round(z - v * (R - 3)), "bookshelf")
    if k0 == 0: one(c, m, q.i(7, 8), 5); ch = (c + 3, F, m + 3)
    if k0 == 1: one(c - 10, m, 7, 4); one(c + 11, m + 2, 5, 6); a.room(c - 5, q.G, m - 2, c + 7, F + 3, m + 2, wall, q.plank, "old_steel"); a.box(c - 5, F, m, c - 3, F + 1, m, "air"); a.box(c + 5, F, m, c + 8, F + 1, m, "air"); a.box(c, F, m + 2, c, F + 1, m + 2, "air"); a.box(c + 3, F + 3, m, c + 3, F + 3, m, "lamp"); ch = (c - 1, F, m - 1)
    if k0 == 2: one(c, m, 6, 15); ch = (c + 3, F + 12, m + 2); [a.box(c + u, y, m, c + u, y + 1, m, "cottage_window") for y in (F + 4, F + 9) for u in (-6, 6)]
    if k0 == 3:                # a dish
        a.cyl(c, 1, m, 5, F, "old_concrete"); a.cone(c, F + 1, m, 4, F + 10, "white_steel", 1.6)
        for r in range(0, 14): a.v[(np.abs(np.hypot(a.X - c, a.Z - m) - r) < 0.7) & (np.abs(a.Y - (F + 13 + r * r / 26 + (a.Z - m) * 0.45)) < 0.8)] = q.p.num("white_steel" if r % 5 else "old_steel")
        [a.line((c + u * 9, F + 16 + (v > 0) * 7, m + v * 5), (c, F + 25, m - 4), "old_steel", 0.5) for u, v in ((-1, 0), (1, 0), (0, 1.8))]; a.box(c - 1, F + 24, m - 5, c + 1, F + 26, m - 3, "container_red"); a.room(4, q.G, 4, 13, F + 4, 11, wall, "metal_panel", "dark_concrete"); a.box(8, F, 11, 8, F + 1, 11, "air"); a.box(5, F, 5, 11, F, 5, "metal_panel"); a.box(6, F + 1, 5, 9, F + 1, 5, "station_glow_window"); a.box(10, F + 1, 11, 12, F + 2, 11, "glass"); a.box(8, F + 3, 8, 8, F + 3, 8, "lamp"); ch = (12, F, 9)
    if k0 == 4:                # a sundial you can climb, bowls and rings of stone
        s = q.one("red_sandstone", "ochre_bricks", "limestone_block"); a.flight(c, F, 8, 0, 1, 14, s, 1, 1, F); a.box(c - 1, F, 22, c + 1, F + 14, 24, s); a.box(c - 2, F, 8, c - 2, F + 1, 24, s); a.box(c + 2, F, 8, c + 2, F + 1, 24, s)
        for t in np.linspace(math.pi, 2 * math.pi, 120): u, y = c + math.cos(t) * 15, F + 15 + math.sin(t) * 14; (a.box(round(u), max(F, round(y)), 18, round(u), max(F, round(y)), 20, "polished_marble" if int(t * 8) % 2 else s) if abs(u - c) > 3 else None)
        [a.cyl(x, F, 32, 4, F + 2, s, inner=2.6) for x in (c - 12, c, c + 12)]; a.v[(np.abs(np.hypot(a.X - c - 15, a.Y - F - 5) - 5) < 0.6) & (np.abs(a.Z - 8) < 0.6)] = q.p.num("verdigris"); a.box(c + 15, F, 8, c + 15, F, 8, s); ch = (c, F, 30); a.box(c, F, 33, c, F + 2, 37, "air")
    if k0 in (0, 2) and q.chance(0.5): a.holes(0.12, 4, 1, (slice(None), slice(F + 9, None), slice(None)), (top,))
    q.crate(*ch, "science", "chest" if k0 in (1, 2, 3) else "crate"); q.pad(20, 12)


def satellite(q):
    """Something fell from orbit and dug its own bed. Not always the same something."""
    k0 = q.n % 5; a = q.piece(47, 28, 47, 10, base="stone"); F, G, c = q.F, q.G, q.c; R = q.i(9, 14); lx, lz = 1, (1 if k0 != 2 else 0.55); xx, zz = np.ogrid[:47, :47]; d = np.hypot((xx - c) * lx, (zz - c) * lz) + (noise2(47, 47, 6, q.s["id"]) - 0.5) * 4; dep = q.i(4, 7); burnt = k0 in (1, 3)
    for y in range(G - dep - 1, F + 3):
        fl = G - dep * np.clip(1 - (d / R) ** 2, 0, 1) + 2.2 * np.exp(-((d - R - 1.5) / 1.8) ** 2); v = a.v[:, y]
        v[(d < R + 5) & (y <= fl)] = q.p.num("cinder" if y % 2 and burnt else "coarse_dirt"); v[(d < R + 5) & (y > fl)] = 1
    b = G - dep + 1; foil = "gold_block" if q.n % 2 == 0 else "white_steel"
    if k0 in (0, 3):           # a satellite with wings
        a.box(c - 2, b - 1, c - 2, c + 2, b + 4, c + 3, foil); a.box(c - 1, b, c - 1, c + 1, b + 3, c + 2, "air"); a.box(c - 2, b, c, c - 2, b + 1, c + 1, "air"); a.box(c - 2, b + 5, c - 1, c + 1, b + 5, c + 1, "station_hull_dark"); ch = (c + 1, b, c + 2)
        for s in (-1, 1) if k0 == 0 else (1,): a.line((c + s * 3, b + 2, c), (c + s * 5, b + 3, c), "girder_steel", 0.5); [a.box(c + s * (5 + k), b + 2 + k // 2 + (s < 0), c - 2, c + s * (5 + k), b + 2 + k // 2 + (s < 0), c + 2, "solar_glass" if k % 4 else "white_steel") for k in range(q.i(6, 11))]
        a.dome(c, b + 7, c - 3, 2.4 + k0 / 2, "white_steel", 2.4, 1); a.box(c, b + 3, c + 1, c, b + 3, c + 1, "lamp")
    if k0 == 1:                # a capsule, hatch open, parachute over the rim
        a.cone(c, b, c, 4.5, b + 7, "station_hull_dark", 1.5); a.cyl(c, b - 1, c, 4.8, b, "black_iron"); a.cone(c, b, c, 3.4, b + 4, "air", 2); a.cyl(c, b, c, 3.2, b, "metal_panel"); a.box(c - 1, b + 1, c - 5, c + 1, b + 3, c - 2, "air"); a.box(c - 1, b, c - 6, c + 1, b, c - 4, "old_steel"); a.box(c - 1, b + 1, c + 2, c - 1, b + 2, c + 2, "red_wool"); a.box(c, b + 4, c, c, b + 4, c, "lamp"); ch = (c + 1, b + 1, c + 1)
        for t in np.linspace(0, 1, 14): a.line((c + 1, b + 7, c), (c + R + 2, F + 3, c - 6 + t * 12), "wool", 0.4) if int(t * 13) % 4 == 0 else None
        for u in range(c + R - 1, min(46, c + R + 9)): a.v[u, F + 2 - (u - c - R > 4) * 2, c - 6:c + 7] = [q.p.num("orange_wool" if (k // 2) % 2 else "wool") for k in range(13)]
    if k0 == 2:                # a rocket stage, long and split
        for z in range(c - 11, c + 12): r0 = 3.4 if z < c + 7 else 3.4 - (z - c - 7) * 0.4; m = np.hypot(xx.ravel()[:, None] - c, np.arange(a.h)[None, :] - b - 2); s = a.v[:, :, z]; s[m < r0] = q.p.num("white_steel" if (z // 4) % 3 else "container_red"); s[m < r0 - 1.1] = 1; s[(m < r0 - 1) & (np.arange(a.h)[None, :] <= b)] = q.p.num("old_steel")
        a.cone(c, b, c - 13, 2, b + 4, "black_iron", 2); a.box(c - 1, b + 1, c - 14, c + 1, b + 3, c - 10, "air"); a.box(c - 1, b, c - 14, c + 1, b, c - 10, "old_steel"); a.holes(0.12, 4, 1, None, ("white_steel", "container_red")); a.box(c, b + 1, c + 4, c, b + 3, c + 6, "air"); a.box(c, b, c + 4, c, b, c + 6, "old_steel"); ch = (c, b + 1, c + 6)
    if k0 == 4:                # a piece of a station: a ring with rooms in it
        a.v[(np.hypot(a.Y - b - 2, np.hypot(a.X - c, a.Z - c - 14) - 13) < 3.2) & (a.Z < c + 6)] = q.p.num("station_hull"); a.v[(np.hypot(a.Y - b - 2, np.hypot(a.X - c, a.Z - c - 14) - 13) < 2.2) & (a.Z < c + 7)] = 1; a.v[(np.hypot(a.Y - b - 2, np.hypot(a.X - c, a.Z - c - 14) - 13) < 2.8) & (a.Z < c + 7) & (a.Y == b)] = q.p.num("metal_grate"); a.box(c - 1, b + 1, c - 4, c + 1, b + 3, c + 2, "air"); a.box(c - 1, b, c - 3, c + 1, b, c + 6, "metal_grate"); a.box(c + 5, b + 3, c + 1, c + 5, b + 3, c + 1, "lamp"); ch = (c - 6, b + 1, c + 2); a.box(*ch, *ch, "air"); a.holes(0.1, 4, 2, (slice(None), slice(b + 3, None), slice(None)), ("station_hull",))
    for k in range(10): u, v = q.i(3, 43), q.i(3, 43); a.box(u, F + 1, v, u + q.i(0, 2), F + 1, v, q.one("solar_glass", "white_steel", "old_steel")) if R + 3 < d[u, v] < R + 5 else a.box(u, F, v, u, F, v, "old_steel") if d[u, v] >= R + 6 else None
    a.box(*ch, ch[0], ch[1] + 1, ch[2], "air"); q.crate(*ch, "science", "chest" if k0 in (1, 4) else "crate"); q.pad(20, 12)


def idol(q):
    """A stone giant that fell over, or one that only its hand is left of."""
    a = q.piece(45, 30, 37, 6, base="dirt"); F, c, m, k0 = q.F, q.c, q.m, q.n % 4; s = q.one("limestone", "stone", "sandstone", "basalt", "granite"); e = "obsidian" if s != "basalt" else "gold_block"
    def ball(x, y, z, rx, ry, rz, n=None): a.v[(((a.X - x) / rx) ** 2 + ((a.Y - y) / ry) ** 2 + ((a.Z - z) / rz) ** 2) <= 1] = q.p.num(n or s)
    if k0 == 0:        # a head, buried to the mouth
        ball(c, F + 4, m, 7, 10, 7); ball(c, F + 4, m + 6, 1.6, 4, 2.6); [ball(c + u * 3, F + 6, m + 6, 2, 1.3, 2, "air") for u in (-1, 1)]; [a.box(c + u * 3, F + 6, m + 5, c + u * 3, F + 6, m + 5, e) for u in (-1, 1)]; a.box(c - 4, F + 8, m + 5, c + 4, F + 8, m + 7, s); a.cyl(c, F + 11, m, 5.5, F + 14, "polished_limestone"); a.box(c - 3, F, m + 6, c + 3, F, m + 7, "air"); cx, cz = c + 9, m + 6
    elif k0 == 1:      # a figure on its back
        ball(9, F + 2, m, 6, 5, 5); a.box(14, F, m - 6, 30, F + 4, m + 6, s); a.box(14, F, m - 10, 27, F + 2, m - 7, s); a.box(18, F, m + 8, 32, F + 2, m + 11, s); a.box(31, F, m - 5, 42, F + 3, m - 1, s); a.box(31, F, m + 2, 38, F + 3, m + 6, s); [a.box(7, F + 6, m + u, 8, F + 6, m + u, e) for u in (-2, 2)]; a.box(5, F + 7, m, 10, F + 7, m, s); a.box(16, F + 5, m - 1, 28, F + 5, m + 1, "polished_limestone"); cx, cz = 34, m
    elif k0 == 2:      # a hand
        ball(c, F, m, 7, 6, 4); [a.line((c - 6 + k * 4, F + 3, m), (c - 8 + k * 5, F + (12, 15, 14, 6)[k], m + (0, 1, 1, 3)[k]), s, 1.4) for k in range(4)]; a.line((c + 6, F + 1, m), (c + 11, F + 6, m + 4), s, 1.4); cx, cz = c + 3, m + 6
    else:              # two feet on a base
        a.box(c - 9, 1, m - 6, c + 9, F + 2, m + 8, "polished_limestone"); a.flight(c, F + 1, m + 9, 0, 1, 3, "polished_limestone", 2, -1); [a.box(c + u - 2, F + 3, m - 4, c + u + 2, F + 5, m + 6, s) for u in (-5, 5)]; a.box(c - 7, F + 6, m - 4, c - 3, F + 14, m, s); a.box(c + 3, F + 6, m - 4, c + 7, F + 9, m, s); cx, cz = c, m; a.crumble(F + 11, 3, 4, 1, (slice(None), slice(F + 6, None), slice(None)))
    a.swap(s, "mossy_stone", 0.2, 5, 1); a.vines(0.05, 3, 6); a.grow(0.06, 4)
    q.crate(cx, F + (3 if k0 == 3 else 0), cz, "ancient", "crate" if k0 % 2 else "chest"); q.pad(19, 14)


def gate(q):
    """Shrines in the wood: a path of gates, one great gate, a pagoda, a pond with a bridge, a stair."""
    k0 = q.n % 5; a = q.piece(33, 34, 53); F, c = q.F, q.c; red = q.one("red_lacquer", "red_lacquer", q.log, "polished_granite") if k0 else "red_lacquer"; roof = q.one("roof_slate", "roof_thatch", "green_copper")
    def tori(z, w, h, t=0): a.box(c - w, F, z - t, c - w + t, F + h, z, red); a.box(c + w - t, F, z - t, c + w, F + h, z, red); a.box(c - w - 2, F + h, z - t, c + w + 2, F + h, z, red); a.box(c - w, F + h - 2 - t, z - t, c + w, F + h - 2 - t, z, red); a.box(c - w - 3, F + h + 1, z - t, c + w + 3, F + h + 1, z, "dark_beam")
    def shrine(z, w, y): a.box(c - w - 2, 1, z - 1, c + w + 2, y - 1, z + 9, q.st); a.room(c - w, y, z, c + w, y + 4, z + 6, q.plank, q.plank); a.box(c - 1, y, z + 6, c + 1, y + 2, z + 6, "air"); a.hip(c - w, y + 5, z, c + w, z + 6, roof, 2)
    a.box(c - 1, q.G, 14, c + 1, q.G, 52, "path_stones"); lamps = 6
    if k0 == 0:
        for k in range(9): tori(17 + k * 4, 3, 5) if k != q.i(2, 6) else None
    if k0 == 1: tori(40, 7, 13, 2); tori(22, 3, 5)
    if k0 == 2:                # a pagoda of three floors
        a.box(c - 8, 1, 2, c + 8, F, 18, q.st); y = F + 1
        for k in range(3): w = 5 - k; a.room(c - w, y, 10 - w, c + w, y + 4, 10 + w, red if k % 2 == 0 else q.plank, q.plank, q.plank); a.windows(c - w, y + 1, 10 - w, c + w, y + 2, 10 + w, "cottage_window", 1, 2, 2); a.hip(c - w, y + 5, 10 - w, c + w, 10 + w, roof, 2); y += 6
        a.box(c, y, 10, c, y + 6, 10, "gold_block"); a.box(c - 4, F + 1, 6, c + 4, F + 4, 14, "air"); a.box(c, F + 1, 15, c, F + 3, 15, "air"); a.flight(c, F, 19, 0, 1, 1, q.st, 1); tori(36, 3, 6); a.box(c - 2, F + 4, 10, c - 2, F + 4, 10, "paper_lantern")
    if k0 == 3:                # pond and bridge
        a.cyl(c, q.G - 1, 30, 13, q.G - 1, "gravel", rz=8); a.cyl(c, q.G, 30, 13, q.G, "water", rz=8)
        for k in range(-9, 10): y = q.G + round(2.2 * math.cos(k * 0.17)) if abs(k) < 9 else q.G; a.box(c - 1, y, 30 + k, c + 1, y, 30 + k, red if abs(k) < 9 else "path_stones"); (a.box(c - 2, y + 1, 30 + k, c - 2, y + 1, 30 + k, red), a.box(c + 2, y + 1, 30 + k, c + 2, y + 1, 30 + k, red)) if k % 2 == 0 and abs(k) < 8 else None
        tori(44, 3, 5); lamps = 0
    if k0 == 4:                # up the stair
        for k in range(5): a.box(c - 11 + k, F + k, 1 + k // 2, c + 11 - k, F + k, 30 - k * 3, "grass_block" if k % 2 else "moss_block")
        [a.box(c - 1, F + k, 18, c + 1, F + k, 32 - k, q.st) for k in range(5)]; tori(38, 3, 6); tori(46, 3, 6)
    y0 = F + 5 if k0 == 4 else F + 1
    if k0 != 2: shrine(4, 3, y0); (a.flight(c, F, 14, 0, 1, 1, q.st, 1) if k0 != 4 else None); [a.box(c + u, y0, 12, c + u, y0 + 1, 12, "paper_lantern") for u in (-4, 4)]
    if k0 == 4: a.box(c - 1, y0, 11, c + 1, y0 + 3, 20, "air")
    for k in range(lamps): z = 20 + k * 5; u = c + (-6 if k % 2 else 6); a.box(u, F, z, u, F, z, "stone"); a.box(u, F + 1, z, u, F + 1, z, "lantern" if q.chance(0.5) else "stone") if a.v[u, F, z] == q.p.num("stone") and k0 != 1 else None
    for u, z in ((4, 26), (28, 40), (5, 46)): a.tree(u, F, z, 0.7 + q.r.random() * 0.5, "cherry_log" if q.chance(0.6) else q.log, "cherry_leaves" if q.chance(0.6) else q.leaf, z) if q.chance(0.75) else a.pine(u, F, z, q.i(8, 13))
    q.crate(*((c, y0, 5) if k0 != 2 else (c, F + 1, 7)), "ancient", "chest" if k0 in (0, 2) else "crate"); q.pad(18, 12, at=(0, -9)); q.p.pad(18, 12, at=(0, 9), flags="keep_plants")


FAMILY = dict(tower=tower, cabin=cabin, camp=camp, stones=stones, chapel=chapel, windmill=windmill, mast=mast, plane=plane, watertower=watertower, fuel=fuel, mine=mine, wreck=wreck, lighthouse=lighthouse, jetty=jetty,
              steps=steps, treehouse=treehouse, huts=huts, aqueduct=aqueduct, bunker=bunker, farm=farm, train=train, garden=garden, dome=dome, satellite=satellite, idol=idol, gate=gate)
for s in SITES:
    if ONLY and s["id"] not in ONLY and s["family"] not in ONLY: continue
    q = Site(s); FAMILY[s["family"]](q)
    if q.chance(0.5): q.mirror()
