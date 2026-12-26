"""Maple Court, phase one: three dead-end streets of houses that were meant to look the same. Then everybody stopped mowing.
One burned, one was never finished, one has an oak in the kitchen, one was made into a fort, and one is still perfectly tidy."""
from land import *

p = Place("earth_maple_court", "Maple Court", "earth", lat=40.1, lon=-83.1, shift=(0, 0), r=125, kind="settlement", loot="settlement", lights=18,
          text="A friendly reminder from the residents' association: grass is to be kept under eight centimetres.")
W, D, H, S = 200, 190, 62, 16
a = p.piece("court", W, H, D, sit="fixed", y=109 - S, base="stone"); a.either = True
V, r = p.num, rng("maple")
def hills(X, Z): return 5 * ease((np.hypot(X - 100, Z - 95) - 62) / 30) + 4 * noise2(W, D, 40, "mc") * ease((np.hypot(X - 100, Z - 95) - 50) / 30)
g = Land(p, a, S, "maple", hills, edge=9, rough=26, soft=18); X, Z = g.X, g.Z
AS = "asphalt"; pts = [[(100, 6), (100, 40), (98, 70), (94, 100)], [(94, 100), (82, 118), (58, 128), (40, 130)], [(94, 100), (112, 116), (138, 124), (158, 134)], [(100, 52), (72, 58), (48, 52)], [(100, 66), (130, 66), (156, 58)]]
roads = np.zeros((W, D), bool)
for q in pts: roads |= g.trail(q, 3.4, None)
for x, z in ((36, 130), (162, 136), (43, 50), (161, 56)): m = np.hypot(X - x, Z - z) < 9.5; roads |= m & g.town; g.F[m] = np.round(np.median(g.F[m])); g.road |= m; g.taken |= m
def near(m, n):
    q = m.copy()
    for u in range(-n, n + 1):
        for v in range(-n, n + 1): q |= np.roll(np.roll(m, u, 0), v, 1)
    return q
walk = near(roads, 2) & ~roads & g.town; g.taken |= walk; g.paint += [(roads, AS), (walk, "pavement")]
# (x, z, width, depth, the side its door is on, what became of it)
L = [(74, 72, 15, 13, "e", "tidy"), (108, 80, 15, 13, "w", "tree"), (112, 26, 15, 13, "w", "fort"), (74, 26, 16, 13, "e", "burned"), (60, 100, 14, 13, "s", "vines"), (42, 106, 14, 12, "s", "vines"), (58, 141, 16, 13, "n", "party"), (32, 146, 15, 13, "n", "frame"), (78, 132, 14, 13, "n", "vines"), (114, 130, 15, 13, "n", "van"), (136, 98, 15, 13, "s", "garden"), (166, 116, 13, 14, "s", "frame"), (140, 142, 15, 13, "n", "bunker"), (154, 152, 14, 12, "n", "slab"), (66, 34, 0, 0, "s", ""), (48, 26, 15, 12, "s", "flag"), (24, 36, 13, 14, "e", "vines"), (56, 66, 14, 12, "n", "party"), (30, 66, 14, 12, "n", "slab"), (118, 42, 15, 12, "s", "vines"), (140, 34, 15, 13, "s", "garden"), (166, 42, 13, 14, "w", "frame"), (120, 76, 14, 13, "n", "telescope"), (142, 72, 15, 13, "n", "crash")]
L = [q for q in L if q[2]]; DR = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}; Y = []
for x, z, w, d, f, what in L: u, v = DR[f]; Y.append(g.plot(x, z, w, d, 2, (min(W - 2, x + w // 2 + u * (w // 2 + 4)), min(D - 2, z + d // 2 + v * (d // 2 + 4)))))
g.done(clear=16)
g.top(roads & (noise2(W, D, 7, "crack") > 0.7), "gravel"); g.top(roads & (noise2(W, D, 9, "gr") > 0.82), "grass_block")
SID = ("plaster_white", "plaster_cream", "plaster_blue", "yellow_wool", "driftwood", "container_green", "plaster_rose", "red_brick_old", "polished_slate")

def lawn(b, y, w, d, k):                                              # a drive, a path, a letter box
    b(1, y, -7, 4, y, -1, "old_concrete"); b(w // 2 + 2, y, -7, w // 2 + 2, y, -1, "path_stones"); b(w // 2 + 4, y + 1, -5, w // 2 + 4, y + 1, -5, "spruce_log"); b(w // 2 + 4, y + 2, -5, w // 2 + 4, y + 2, -5, ("container_red", "container_blue", "plaster_white")[k % 3])
def home(x, z, w, d, f, y, k, what):
    """The same plan nineteen times, and nineteen different ends."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); c = SID[k % 9]; h = 8 if k % 3 else 4; rf = ("roof_slate", "roof_tile_brown", "container_red", "polished_slate")[k % 4]; m = w // 2 + 2; tr = "plaster_white" if c != "plaster_white" else "container_blue"
    lawn(b, y, w, d, k); b(0, y, 0, w - 1, y, d - 1, "old_concrete")
    if what == "slab": [b(u, y + 1, v, u, y + 1 + (u + v) % 3, v, "old_steel") for u, v in ((0, 0), (w - 1, 0), (0, d - 1), (w - 1, d - 1), (m, 5))]; b(2, y + 1, d - 4, 5, y + 2, d - 2, "oak_planks"); b(w - 4, y + 1, 3, w - 2, y + 1, 5, "brick_block"); return b, T, w, d, h
    if what == "frame":                                             # only the timber, and the plastic still snapping
        for e in range(h // 4): q = y + 1 + e * 4; [b(u, q, v, u, q + 3, v, "oak_planks") for u in range(0, w, 2) for v in (0, d - 1)]; [b(u, q, v, u, q + 3, v, "oak_planks") for u in (0, w - 1) for v in range(0, d, 2)]; b(0, q + 3, 0, w - 1, q + 3, d - 1, "oak_planks"); b(2, q + 3, 2, w - 3, q + 3, d - 3, "air") if e else None; b(m, q, 0, m, q + 2, 0, "air")
        for v in range(0, d, 3): [b(0 + 0, y + h + 1 + q, min(d - 1, v), 0, y + h + 1 + q, min(d - 1, v), "oak_planks") for q in range(2)]; [(b(q, y + h + 1 + q // 2, v, q, y + h + 1 + q // 2, v, "oak_planks"), b(w - 1 - q, y + h + 1 + q // 2, v, w - 1 - q, y + h + 1 + q // 2, v, "oak_planks")) for q in range(w // 2 + 1)]
        [b(1 + j, y + 1, d - 2, 1 + j, y + 1 + j, d - 2, "oak_planks") for j in range(4)]; b(1, y + h if h > 4 else y + 4, d - 2, 4, y + h if h > 4 else y + 4, d - 2, "air"); b(w - 1, y + 1, 1, w - 1, y + 3, 5, "plaster_white"); b(w - 5, y + 1, d - 4, w - 3, y + 2, d - 3, "oak_planks"); return b, T, w, d, h
    b(0, y + 1, 0, w - 1, y + h, d - 1, c); b(1, y + 1, 1, w - 2, y + h, d - 2, "air"); b(1, y, 1, w - 2, y, d - 2, "oak_planks"); [b(u, y + 1, v, u, y + h, v, tr) for u in (0, w - 1) for v in (0, d - 1)]
    if h > 4: b(1, y + 4, 1, w - 2, y + 4, d - 2, "oak_planks"); [b(w - 2 - j, y + 1, d - 2, w - 2 - j, y + 1 + j, d - 2, "oak_planks") for j in range(4)]; [b(w - 2 - j, y + 2 + j, d - 2, w - 2 - j, y + 5 + j, d - 2, "air") for j in range(4)]
    b(1, y + 1, 0, 4, y + 3, 0, "white_steel"); b(5, y + 1, 1, 5, y + 3, 5, c); b(1, y + 1, 6, 5, y + 3, 6, c); b(5, y + 1, 3, 5, y + 2, 3, "air"); b(m, y + 1, 0, m, y + 2, 0, "air"); b(m, y + 1, d - 1, m, y + 2, d - 1, "air"); b(m - 1, y + 3, -1, m + 1, y + 3, -1, tr)       # garage left, door right of the middle
    lit = "cottage_window_lit" if what in ("tidy", "party") else "cottage_window"
    for e in range(h // 4):
        q = y + 2 + e * 4; us = ([m + 2, m + 3] if m + 3 < w - 1 else [m + 2]) + ([2, 3, 6] if e else []); [b(u, q, 0, u, q + 1, 0, lit if (u + k) % 3 else "cottage_window") for u in us if u < w - 1]; [b(s, q, v, s, q + 1, v, "cottage_window") for s in (0, w - 1) for v in (3, d - 4)]; b(3, q, d - 1, 5, q + 1, d - 1, "cottage_window")
    top = y + h + 1; [b(-1, top + min(v + 1, d - v) // 1 - 0 - (min(v + 1, d - v) + 1) // 2, v, w, top + min(v + 1, d - v) - (min(v + 1, d - v) + 1) // 2, v, rf) for v in range(-1, d + 1)]
    for v in range(d): q = min(v + 1, d - v); n = q - (q + 1) // 2; [b(u, top, v, u, top + n - 1, v, c) for u in (0, w - 1) if n > 0]
    b(w - 3, top, d // 2 + 1, w - 3, top + 5, d // 2 + 1, "red_brick_old"); b(m, y + 3, d // 2, m, y + 3, d // 2, "lamp") if what in ("tidy", "party", "fort", "telescope") else None
    b(6, y + 1, 1, 7, y + 1, 1, ("red_wool", "blue_wool", "green_wool", "orange_wool")[k % 4]) if w > 12 else None; b(6, y + 1, d - 2, 6, y + 1, d - 2, "furnace"); b(7, y + 1, d - 2, 8, y + 1, d - 2, "polished_marble"); b(1, y + 1, 7, 1, y + 2, 7, "bookshelf")
    if h > 4: b(1, y + 5, 2, 2, y + 5, 3, ("pink_wool", "blue_wool", "yellow_wool", "lilac_wool")[k % 4]); b(w - 2, y + 5, 2, w - 2, y + 6, 2, "bookshelf"); b(1, y + 5, d - 3, 1, y + 5, d - 3, "crate")
    return b, T, w, d, h
cst = {}
for k, ((x, z, w, d, f, what), y) in enumerate(zip(L, Y)):
    b, T, w, d, h = home(x, z, w, d, f, y, k, what); top = y + h + 1
    if what == "tidy": [b(u, y + 1, -2, u, y + 1, -2, ("tulip", "daisy", "poppy")[u % 3]) for u in range(7, w)]; b(0, y + 1, -6, 0, y + 1, -1, "oak_leaves"); b(w, y + 1, -6, w, y + 1, -1, "oak_leaves"); b(2, y + 1, -5, 3, y + 1, -2, "container_blue"); b(2, y + 2, -4, 3, y + 2, -3, "glass"); cst["tidy"] = T(2, 3)
    elif what == "tree": u, v = T(8, 6); b(5, y + 3, 3, 11, top + 6, 9, "air"); a.tree(u, y + 1, v, 1.7, "oak_log", "maple_leaves", 5); b(5, y, 4, 10, y, 8, "grass_block")
    elif what == "fort": [b(u, y + 1, -3, u, y + 3 + u % 2, -3, "driftwood") for u in range(-1, w + 1) if u != w // 2 + 2]; [b(e, y + 1, v, e, y + 3 + v % 2, v, "driftwood") for e in (-1, w) for v in range(-3, d)]; [b(u, y + 2, 0, u, y + 3, 0, "spruce_planks") for u in (w // 2 + 4, w // 2 + 5) if u < w - 1]; b(1, top + 3, d // 2 - 1, 5, top + 3, d // 2 + 1, "spruce_planks"); b(1, top + 4, d // 2 - 1, 1, top + 4, d // 2 + 1, "crate"); b(3, y + 1, -6, 3, y + 2, -4, "crate"); cst["fort"] = T(w - 2, 5)
    elif what == "burned": s = (slice(x, x + (w if f in "ns" else d)), slice(y + 1, top + 8), slice(z, z + (d if f in "ns" else w))); m_ = noise3(s[0].stop - s[0].start, s[1].stop - s[1].start, s[2].stop - s[2].start, 5, "burn"); hh = np.arange(s[1].stop - s[1].start)[None, :, None] / 16.0; q = a.v[s]; q[(m_ * 0.75 + hh > 0.72) & (q > 1)] = 1; q[(q > 1) & (m_ > 0.35)] = V("black_wool"); a.v[s] = q; [b(u, y, v, u, y, v, "ash") for u in range(1, w - 1) for v in range(1, d - 1) if (u * 3 + v) % 4]
    elif what == "party": [b(u, y + 1, -3, u, y + 1, -3, "oak_planks") for u in range(7, 12)]; q0, q1 = T(0, -5), T(w - 1, -5); rope_lights(a, (q0[0], y + 5, q0[1]), (q1[0], y + 5, q1[1]), 1, 2); [b(u, y + 1, -5, u, y + 4, -5, "spruce_log") for u in (0, w - 1)]; [b(u, y + 1, -4, u, y + 1, -4, c) for u, c in ((6, "pink_wool"), (10, "yellow_wool"), (12, "blue_wool"))]
    elif what == "vines": q0, q1 = T(-1, -1), T(w, d); a.vines(0.05, k, 7, (slice(min(q0[0], q1[0]) - 1, max(q0[0], q1[0]) + 2), slice(y + 1, top + 8), slice(min(q0[1], q1[1]) - 1, max(q0[1], q1[1]) + 2))); [b(u, y + 1, v, u, y + 1 + (u + v) % 2, v, "oak_leaves") for u, v in ((-1, 2), (-1, 3), (w, 4), (7, -1), (9, -1), (w, 7))]
    elif what == "van": b(1, y + 1, -8, 3, y + 3, -2, "container_yellow"); b(1, y + 3, -8, 3, y + 3, -7, "glass"); b(1, y + 1, -9, 3, y + 1, -9, "container_yellow"); b(2, y + 4, -5, 2, y + 4, -3, "crate"); b(1, y + 4, -4, 3, y + 4, -4, "barrel")
    elif what == "garden": [b(u, y, v, u, y, v, "coarse_dirt") or b(u, y + 1, v, u, y + 1, v, ("wild_wheat", "berry_bush", "sunflower", "wild_wheat")[v % 4]) for u in range(6, w) for v in range(-6, -1) if u != w // 2 + 2 and v % 2]
    elif what == "bunker":                                          # under the lawn: tins for thirty years
        q = T(w // 2 - 3, -6); [b(u, y - 9, v, u, y - 1, v, "old_concrete") for u in range(-1, w + 1) for v in range(1, d - 1)]; b(0, y - 8, 2, w - 1, y - 4, d - 3, "air"); [(b(3 + j, y - 8 + j - 1, d - 3, 3 + j, y - 8 + j - 1, d - 2, "metal_grate"), b(3 + j, y - 8 + j, d - 3, 3 + j, min(y - 8 + j + 3, y), d - 2, "air")) for j in range(1, 9)]; b(9, y, d - 3, 12, y, d - 2, "air"); [b(3 + j, y - 8 + j - 1, d - 3, 3 + j, y - 8 + j - 1, d - 2, "metal_grate") for j in range(1, 9)]; b(12, y, d - 3, 12, y, d - 2, "metal_grate"); b(11, y + 1, d - 3, 12, y + 3, d - 2, "air"); b(w - 2, y + 1, d - 3, w - 2, y + 1, d - 3, "air")
        [b(u, y - 8 + e, 2, u, y - 8 + e, 2, ("crate", "barrel", "bookshelf")[(u + e) % 3]) for u in range(1, w - 1) for e in (0, 1, 2)]; b(0, y - 8, 5, 1, y - 8, 7, "green_wool"); b(6, y - 4, 5, 6, y - 4, 5, "lamp"); b(w - 1, y - 8, 4, w - 1, y - 7, 8, "metal_panel"); b(w - 1, y - 7, 5, w - 1, y - 7, 5, "azure_lamp"); q = T(w - 2, 3); cst["bunker"] = (q[0], y - 8, q[1])
    elif what == "flag": q = T(w - 1, -4); a.box(q[0], y + 1, q[1], q[0], y + 10, q[1], "white_steel"); a.box(q[0] + 1, y + 7, q[1], q[0] + 5, y + 9, q[1], "nation_flag")
    elif what == "telescope": b(5, top + 1, 4, 11, top + 1, 9, "oak_planks"); b(5, top + 2, 4, 11, top + 6, 9, "air"); [b(u, top + 2, v, u, top + 2, v, "oak_planks") for u in range(5, 12) for v in (4, 9)]; [b(u, top + 2, v, u, top + 2, v, "oak_planks") for u in (5, 11) for v in range(4, 10)]; q0, q1 = T(8, 7), T(8, 5); a.box(q0[0], top + 2, q0[1], q0[0], top + 3, q0[1], "black_iron"); a.line((q0[0], top + 4, q0[1]), (q0[0] + 2, top + 7, q0[1] - 2), "white_steel", 0.6)
    elif what == "crash": q = T(6, -1); a.car(q[0], y + 1, q[1], "x" if f in "we" else "z", "container_red", 4); b(5, y + 1, 0, 8, y + 3, 1, "air")

# water tower with the name on it, a pool somebody skates in, swings, a yellow bus, a sign at the gate for phase two
u, v = 72, 48; y = g.y(u, v); [a.line((u + s * 5, y + 1, v + e * 5), (u + s * 3, y + 27, v + e * 3), "white_steel", 0.6) for s in (-1, 1) for e in (-1, 1)]; [a.walls(u - 5 + q // 9, y + q, v - 5 + q // 9, u + 5 - q // 9, y + q, v + 5 - q // 9, "old_steel") for q in (9, 18)]; a.cyl(u, y + 28, v, 7, y + 28, "metal_grate"); a.cyl(u, y + 29, v, 5.4, y + 36, "plaster_cream"); a.cyl(u, y + 32, v, 5.6, y + 33, "container_red"); a.cone(u, y + 37, v, 5.8, y + 40, "roof_slate", 0.5); a.cyl(u, y + 1, v, 1.2, y + 28, "old_steel") ; a.spiral(u + 0, v, y, y + 28, "metal_grate", 2, "old_steel", floors=(y + 28,)); a.cyl(u, y + 29, v, 4, y + 35, "air"); a.box(u + 3, y + 29, v - 1, u + 6, y + 31, v + 1, "air"); a.spiral(u, v, y, y + 28, "metal_grate", 2, "old_steel", floors=(y + 28,)); wt = (u - 3, y + 29, v)
x, z = 24, 88; y = int(np.median(g.H[x:x + 26, z:z + 14])); s = g.town[x:x + 26, z:z + 14]; a.box(x, y - 4, z, x + 25, y, z + 13, "old_concrete"); a.box(x, y + 1, z, x + 25, y + 9, z + 13, "air"); [a.box(x + 3 + min(q, 0), y - q, z + 2 + 0, x + 20, y - q, z + 11, "air") for q in range(4)]; a.box(x + 3, y - 4, z + 2, x + 20, y - 4, z + 11, "plaster_blue"); [a.box(x + 3, y - 3, z + 2, x + 3 + q, y - 3 + (3 - q), z + 11, "plaster_blue") for q in range(4)]; [a.box(x + 20 - q, y - 3, z + 2, x + 20, y - 3 + (3 - q) - 0, z + 11, "plaster_blue") for q in range(4)]; a.box(x + 22, y + 1, z + 5, x + 23, y + 1, z + 9, "red_wool"); a.box(x + 24, y + 1, z + 1, x + 24, y + 4, z + 1, "white_steel"); a.box(x + 23, y + 4, z + 1, x + 24, y + 4, z + 3, "white_steel"); a.box(x + 5, y - 3, z + 3, x + 6, y - 3, z + 3, "forest_floor")
x, z = 60, 160; y = g.y(x, z); a.box(x, y + 7, z, x + 12, y + 7, z, "container_red"); [a.line((x + e, y + 7, z), (x + e, y + 1, z + s * 3), "container_red", 0.4) for e in (0, 12) for s in (-1, 1)]; [(a.box(x + 2 + q * 3, y + 3, z + q % 2, x + 2 + q * 3, y + 6, z + q % 2, "black_iron"), a.box(x + 2 + q * 3, y + 2, z + q % 2, x + 3 + q * 3, y + 2, z + q % 2, "container_yellow")) for q in range(3)]
x, z = 96, 14; y = g.y(100, 20); a.box(x, y + 1, z, x + 3, y + 5, z + 12, "container_yellow"); a.box(x, y + 3, z + 1, x + 3, y + 4, z + 11, "glass"); a.box(x, y + 2, z, x + 3, y + 2, z + 12, "black_iron"); a.box(x + 1, y + 2, z + 1, x + 2, y + 4, z + 11, "air"); a.box(x + 1, y + 1, z + 1, x + 2, y + 1, z + 11, "polished_slate"); a.box(x + 3, y + 2, z + 10, x + 3, y + 4, z + 11, "air"); a.box(x + 4, y + 1, z + 10, x + 4, y + 1, z + 11, "metal_grate"); [a.box(x + 1, y + 2, z + q, x + 1, y + 2, z + q, "green_wool") for q in (3, 5, 7)]; bus = (x + 1, y + 2, z + 1)
x, z = 110, 10; y = g.y(x, z); a.box(x, y + 1, z, x, y + 6, z, "plaster_white"); a.box(x + 11, y + 1, z, x + 11, y + 6, z, "plaster_white"); a.box(x - 1, y + 3, z, x + 12, y + 7, z, "plaster_cream"); a.box(x, y + 4, z + 1, x + 7, y + 4, z + 1, "container_green"); a.box(x, y + 6, z + 1, x + 10, y + 6, z + 1, "container_red")
for k, (x, z, ax) in enumerate(((97, 60, "z"), (102, 34, "z"), (60, 126, "x"), (134, 121, "x"), (164, 58, "x"), (40, 47, "x"), (128, 67, "x"))): a.car(x, g.y(x, z) + 1, z, ax, ("container_blue", "container_green", "white_steel", "orange_wool", "polished_slate", "container_red", "gold_block")[k], k)
def yard(x, y, z, k):
    if k % 5 == 0: a.box(x, y, z, x + 1, y + k % 2, z + 1, "oak_leaves")
    else: a.tree(x, y, z, 0.8 + k % 5 / 8, "maple_log", ("maple_leaves", "goldleaf_leaves", "oak_leaves", "maple_leaves")[k % 4], k)
g.scatter(85, yard, gap=2); g.plants(0.4, ("tall_grass", "tall_grass", "fallen_leaves", "fallen_leaves", "wildflower", "daisy", "tall_grass", "dry_grass"))
tx, tz = L[0][0], L[0][1]; a.v[tx - 7:tx + 24, Y[0] + 1, tz - 3:tz + 16][np.isin(a.v[tx - 7:tx + 24, Y[0] + 1, tz - 3:tz + 16], [V(q) for q in ("tall_grass", "fallen_leaves", "wildflower", "dry_grass")])] = 1         # one of them still mows
for x, z in ((104, 44), (92, 78), (88, 112), (62, 121), (118, 112), (146, 122), (78, 52), (128, 61), (106, 92)): y = g.y(x, z); (a.box(x, y + 1, z, x, y + 7, z, "old_steel"), a.box(x, y + 8, z, x, y + 8, z, "lamp"))

p.chest(a, *cst["bunker"], "settlement", "vault"); q = cst["fort"]; p.chest(a, q[0], Y[2] + 1, q[1], "military", "chest"); q = cst["tidy"]; p.chest(a, q[0], Y[0] + 1, q[1], "settlement", "chest"); p.chest(a, *wt, "ruin_common", "chest"); p.chest(a, *bus, "ruin_common", "crate")
p.pad(74, 26, y=109, at=(0, 0)); p.pad(50, 24, y=109, at=(-40, 10)); p.pad(50, 24, y=109, at=(40, 10)); p.pad(46, 22, y=109, at=(0, -38))
a.homely("maple", kitchen=True)
