"""Little Harrow: a farm village somebody put back together, stone by stone, and then was called away. Honey-colored cottages round a green with a duck pond,
a church, a windmill, a barn as long as a ship, fields like a quilt, and a maze of maize with a prize in the middle."""
from land import *

p = Place("earth_little_harrow", "Little Harrow", "earth", lat=51.83, lon=-1.93, shift=(0, 0), r=125, kind="settlement", loot="farm", lights=22,
          text="Winner, best kept village, nine years running. In the last three there was only one entry.")
W, D, H, S = 204, 184, 62, 12
a = p.piece("village", W, H, D, sit="fixed", y=101 - S, base="stone"); a.either = True
V, r = p.num, rng("harrow")
def hills(X, Z): return 11 * ease(1.2 - np.hypot((X - 44) / 34, (Z - 40) / 28)) + 4 * noise2(W, D, 36, "lh") * ease((np.hypot(X - 104, Z - 96) - 44) / 34)
g = Land(p, a, S, "harrow", hills, edge=9, rough=26, soft=16); X, Z = g.X, g.Z
brook = lambda x: 124 + 10 * np.sin(x / 24.0) + 3 * np.sin(x / 9.0)
pond = np.hypot((X - 100) / 1.35, Z - 92) < 8.5; g.pond(pond, -1, 3, "mud", 0.5); g.pond((np.abs(Z - brook(X)) < 2.6) & (np.abs(X - 118) > 4), -1, 3, "gravel", 0.55)
RD = "gravel"
g.trail([(8, 84), (40, 82), (66, 78), (92, 74), (118, 76), (134, 88), (134, 104), (118, 112), (92, 110), (74, 100), (68, 80)], 2.3, RD); g.trail([(118, 112), (118, 126), (120, 146), (126, 176)], 2.3, RD); g.trail([(134, 92), (160, 90), (194, 84)], 2.3, RD); g.trail([(92, 74), (96, 50), (104, 10)], 2.3, RD); g.trail([(62, 78), (52, 60), (46, 44)], 1.6, "path_stones")
g.pond((np.abs(Z - brook(X)) < 2.6) & (np.abs(X - 118) <= 4), -1, 3, "gravel", 0); g.road[113:123, 105:140] &= ~((np.abs(Z - brook(X)) < 2.6)[113:123, 105:140])
spots = [(98, 56, 13, 9, "s", "cot"), (114, 60, 12, 9, "s", "post"), (74, 60, 14, 9, "s", "cot"), (140, 78, 9, 13, "w", "pub"), (140, 96, 9, 12, "w", "cot"), (96, 116, 13, 9, "n", "smith"), (76, 112, 13, 9, "n", "cot"), (54, 92, 9, 13, "e", "school"), (28, 88, 13, 9, "n", "cot"), (152, 74, 12, 9, "s", "cot"), (168, 94, 13, 9, "n", "cot"), (104, 30, 9, 12, "w", "cot"), (106, 142, 9, 12, "e", "cot"), (128, 152, 9, 12, "w", "cot")]
DR = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}
Y = [g.plot(x, z, w, d, 3, (x + w // 2 + DR[f][0] * (w // 2 + 5), z + d // 2 + DR[f][1] * (d // 2 + 5))) for x, z, w, d, f, n in spots]
cy = g.plot(140, 40, 34, 24, 1); by = g.plot(28, 112, 16, 36, 1, name="coarse_dirt"); my = g.plot(40, 34, 12, 12, 1); gy = g.plot(154, 104, 20, 10, 1, y=S)
FL = [(58, 137, 33, 33), (150, 118, 40, 30), (150, 14, 40, 22), (10, 52, 26, 22), (56, 10, 34, 34), (112, 10, 32, 30), (176, 40, 20, 36)]
yf = [g.plot(x, z, w, d, 0, None, y=S) if k == 0 else None for k, (x, z, w, d) in enumerate(FL)]
for k, (x, z, w, d) in enumerate(FL): g.taken[x:x + w, z:z + d] = True
g.done()
ST = ("sandstone_bricks", "limestone_bricks", "worn_limestone", "polished_limestone")

def cottage(x, z, w, d, f, y, k, n):
    """Honey stone, deep thatch that comes down over the windows, a garden wall, roses."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); c = ST[k % 3]; th = n in ("cot", "pub") and k % 3 != 1; rf = "thatch" if th else ("roof_slate", "roof_tile_brown")[k % 2]; m = w // 2 - (k % 2); h = 7
    b(0, y, 0, w - 1, y, d - 1, "cobblestone"); b(0, y + 1, 0, w - 1, y + h, d - 1, c); b(1, y + 1, 1, w - 2, y + h, d - 2, "air"); b(1, y, 1, w - 2, y, d - 2, "oak_planks" if k % 2 else "path_stones"); b(1, y + 4, 1, w - 2, y + 4, d - 2, "oak_planks"); [b(u, y + 3, v, u, y + 3, v, "dark_beam") for u in range(2, w - 1, 3) for v in range(1, d - 1)]
    if k % 4 == 2: b(0, y + 4, 0, w - 1, y + h, d - 1, "plaster_cream"); b(1, y + 5, 1, w - 2, y + h, d - 2, "air"); [b(u, y + 4, e, u, y + h, e, "dark_beam") for u in range(0, w, 3) for e in (0, d - 1)]; b(0, y + 4, 0, w - 1, y + 4, 0, "dark_beam")
    b(m, y + 1, 0, m, y + 2, 0, "air"); b(m - 1, y + 3, -1, m + 1, y + 3, -1, rf); L = "cottage_window_lit"
    for u in range(2, w - 2, 3):
        if abs(u - m) > 1: b(u, y + 2, 0, u, y + 2, 0, L)
        b(u, y + 6, 0, u, y + 6, 0, L if (u + k) % 2 else "cottage_window"); b(u, y + 2, d - 1, u, y + 2, d - 1, L)
    [b(e, y + 2, d // 2, e, y + 2, d // 2, "cottage_window") for e in (0, w - 1)]
    o = 2 if th else 1; top = y + h + 1
    for v in range(-o, d + o): q = min(v + o, d - 1 + o - v); b(-1, top + q - o, v, w, top + q - o + (1 if th else 0), v, rf); (b(0, top, v, 0, top + q - o - 1, v, c), b(w - 1, top, v, w - 1, top + q - o - 1, v, c)) if 0 <= v < d and q - o > 0 else None
    b(w, y, d // 2 - 1, w, top + d // 2 + 3, d // 2 + 1, c); b(w - 2, y + 1, d // 2, w - 2, y + 1, d // 2, "furnace")
    [b(1 + j, y + 1, d - 2, 1 + j, y + 1 + j, d - 2, "oak_planks") for j in range(4)]; [b(1 + j, y + 2 + j, d - 2, 1 + j, y + 5 + j, d - 2, "air") for j in range(4)]; b(m, y + 3, d // 2, m, y + 3, d // 2, "lantern"); b(w - 2, y + 5, 1, w - 3, y + 5, 2, ("red_wool", "blue_wool", "green_wool")[k % 3]); b(w - 2, y + 5, d - 2, w - 2, y + 6, d - 2, "bookshelf")
    if n == "cot": b(2, y + 1, 1, 3, y + 1, 1, "oak_planks") if m > 4 else None; b(w - 3, y + 1, 1, w - 2, y + 1, 1, ("yellow_wool", "red_wool", "blue_wool")[k % 3]); b(w - 4, y + 1, d - 2, w - 4, y + 1, d - 2, "crafting_table")
    if n == "pub": b(2, y + 1, 4, 5, y + 1, 4, "redwood_planks"); [b(u, y + 1 + e, d - 3, u, y + 1 + e, d - 3, "barrel") for u in (w - 4, w - 5) for e in (0, 1)]; b(-1, y + 1, -4, -1, y + 6, -4, "dark_beam"); b(-1, y + 6, -4, 1, y + 6, -4, "dark_beam"); b(0, y + 4, -4, 1, y + 5, -4, "container_green"); [b(u, y + 1, -3, u + 1, y + 1, -3, "oak_planks") for u in (1, 9)]
    if n == "smith": b(2, y + 1, 3, 3, y + 1, 4, "brick_block"); b(3, y + 1, 3, 3, y + 1, 3, "magma_rock"); b(6, y + 1, 4, 7, y + 1, 4, "black_iron")
    if n == "post": b(2, y + 1, 4, w - 4, y + 1, 4, "dark_beam"); b(2, y + 1, 4, 2, y + 1, 4, "air"); q = T(w + 1, -3); a.box(q[0], y + 1, q[1], q[0], y + 3, q[1], "container_red"); q = T(w - 2, -4); a.box(q[0], y + 1, q[1], q[0], y + 3, q[1], "glass"); a.box(q[0], y + 4, q[1], q[0], y + 4, q[1], "container_red")
    if n == "school": [b(u, y + 1, v, u + 1, y + 1, v, "oak_planks") for u in (3, 7) for v in (2, 4)]; b(m, top + d // 2 + 2, d // 2, m, top + d // 2 + 5, d // 2, "gold_block")
    for u in range(-1, w + 1):
        if abs(u - m) > 1 and n in ("cot", "post"): b(u, y + 1, -3, u, y + 1, -3, "cobblestone"); b(u, y + 1, -1, u, y + 1, -1, ("poppy", "lavender", "tulip", "daisy", "bluebell")[(u + k) % 5]) if 0 <= u < w else None
    b(m, y, -3, m, y, -1, "path_stones"); b(0, y + 3, -1, 0, y + 6, -1, "berry_bush") if k % 2 else None
    return T(w - 2, 3)
ins = [cottage(x, z, w, d, f, y, k, n) for k, ((x, z, w, d, f, n), y) in enumerate(zip(spots, Y))]
# church with a square tower
x, z, y = 140, 40, cy; a.room(x + 10, y, z + 6, x + 32, y + 10, z + 17, "cobblestone", "path_stones"); a.box(x + 11, y + 10, z + 7, x + 31, y + 10, z + 16, "air"); a.gable(x + 10, y + 11, z + 6, x + 32, z + 17, "roof_slate", "cobblestone", "x", 1, 1); a.box(x + 2, y, z + 7, x + 10, y + 22, z + 16, "cobblestone"); a.box(x + 3, y + 1, z + 8, x + 9, y + 21, z + 15, "air"); a.walls(x + 1, y + 23, z + 6, x + 11, y + 23, z + 17, "limestone_bricks"); a.box(x + 2, y + 22, z + 7, x + 10, y + 22, z + 16, "limestone_bricks"); [a.box(u, y + 24, v, u, y + 24, v, "limestone_bricks") for u in range(x + 1, x + 12, 2) for v in (z + 6, z + 17)]; [a.box(u, y + 24, v, u, y + 24, v, "limestone_bricks") for u in (x + 1, x + 11) for v in range(z + 6, z + 18, 2)]
[(a.box(x + 5, y + 16, e, x + 7, y + 19, e, "air"), a.box(x + 5, y + 8, e, x + 7, y + 11, e, "yellow_glass")) for e in (z + 7, z + 16)]; a.box(x + 2, y + 1, z + 11, x + 2, y + 3, z + 12, "air"); a.box(x + 10, y + 1, z + 10, x + 10, y + 5, z + 13, "air"); a.spiral(x + 5, z + 13, y, y + 22, "oak_planks", 1, "dark_beam", floors=(y + 15, y + 22)); a.box(x + 3, y + 15, z + 8, x + 9, y + 15, z + 11, "oak_planks"); a.box(x + 5, y + 19, z + 10, x + 7, y + 21, z + 10, "gold_block"); a.box(x + 5, y + 20, z + 7, x + 7, y + 20, z + 7, "air")
[a.box(u, y + 3, e, u + 1, y + 8, e, ("blue_glass", "red_glass", "yellow_glass", "green_glass")[(u // 5) % 4]) for u in range(x + 13, x + 30, 5) for e in (z + 6, z + 17)]; a.box(x + 32, y + 3, z + 10, x + 32, y + 9, z + 13, "blue_glass"); [a.box(u, y + 1, v, u, y + 1, v + 2, "oak_planks") for u in range(x + 13, x + 27, 2) for v in (z + 7, z + 13)]; a.box(x + 29, y + 1, z + 10, x + 29, y + 1, z + 13, "polished_marble"); [a.box(u, y + 10, z + 11, u, y + 10, z + 11, "lantern") for u in (x + 15, x + 25)]; [a.box(x + 12 + q * 4, y + 1, v, x + 12 + q * 4, y + 2, v, ("mossy_stone", "worn_limestone")[q % 2]) for q in range(6) for v in (z + 1, z + 3, z + 21) if (q + v) % 3]; a.tree(x + 5, y + 1, z + 21, 1.0, "spruce_log", "spruce_leaves", 2)
# windmill
x, z, y = 46, 40, my
for q in range(17): a.cyl(x, y + q, z, 5.4 - q / 9, y + q, "brick_block" if q < 3 else "plaster_white"); a.cyl(x, y + q, z, 4.1 - q / 9, y + q, "air") if q else None
a.cyl(x, y, z, 4, y, "path_stones"); a.cone(x, y + 17, z, 4.8, y + 22, "container_blue", 1); a.box(x - 1, y + 1, z + 3, x, y + 3, z + 6, "air"); a.spiral(x, z, y, y + 9, "oak_planks", 1, "dark_beam", floors=(y + 9,)); a.cyl(x, y + 9, z, 2.9, y + 9, "oak_planks"); a.spiral(x, z, y, y + 9, "oak_planks", 1, "dark_beam", floors=(y + 9,)); a.box(x, y + 18, z + 3, x, y + 18, z + 7, "dark_beam"); a.box(x, y + 11, z + 4, x, y + 12, z + 5, "glass"); a.box(x - 2, y + 13, z, x - 2, y + 13, z, "lantern")
for t in np.arange(4) * np.pi / 2 + 0.45:
    for q in range(2, 16): u, v = x + q * np.cos(t), y + 18 + q * np.sin(t); a.box(round(u), round(v), z + 7, round(u), round(v), z + 7, "dark_beam"); (a.box(round(u - np.sin(t) * 1.2), round(v + np.cos(t) * 1.2), z + 7, round(u - np.sin(t) * 2.4), round(v + np.cos(t) * 2.4), z + 7, "wool")) if q > 3 else None
# the long barn, the engine, hay
x, z, y = 28, 112, by; a.room(x, y, z, x + 15, y + 8, z + 35, "driftwood", "coarse_dirt"); a.walls(x, y + 1, z, x + 15, y + 2, z + 35, "cobblestone"); a.gable(x, y + 9, z, x + 15, z + 35, "thatch", "driftwood", "z", 1, 1); [a.box(u, y + 1, z + 15, u, y + 7, z + 20, "air") for u in (x, x + 15)]; [(a.box(x + 3, y + 1, v, x + 3, y + 8, v, "oak_log"), a.box(x + 12, y + 1, v, x + 12, y + 8, v, "oak_log"), a.box(x + 1, y + 8, v, x + 14, y + 8, v, "oak_log")) for v in range(z + 5, z + 34, 6)]; [a.box(x + 1 + q % 2, y + 1, z + 1 + q, x + 2 + q % 2, y + 1 + q % 4, z + 1 + q, "hay_bale") for q in range(13)]; a.box(x + 7, y + 7, z + 10, x + 7, y + 7, z + 10, "lantern"); a.box(x + 7, y + 7, z + 26, x + 7, y + 7, z + 26, "lantern"); a.box(x + 10, y + 1, z + 32, x + 14, y + 2, z + 34, "crate")
x, z, y = 48, 120, g.y(48, 120); a.box(x + 2, y + 3, z - 1, x + 8, y + 5, z + 1, "container_green"); a.box(x + 8, y + 6, z, x + 8, y + 9, z, "black_iron"); a.box(x - 1, y + 2, z - 1, x + 1, y + 3, z + 1, "container_red"); a.box(x - 2, y + 7, z - 2, x + 9, y + 7, z + 2, "plaster_cream"); [a.box(u, y + 4, v, u, y + 6, v, "old_steel") for u in (x - 2, x + 9) for v in (z - 2, z + 2)]; [a.box(x + e, y + 1, z + s * 2, x + e + 3, y + 4, z + s * 2, "container_red") for e in (-1,) for s in (-1, 1)]; [a.box(x + 6, y + 1, z + s * 2, x + 7, y + 2, z + s * 2, "container_red") for s in (-1, 1)]
# fields, each with its own crop; the maze
rows = (None, ("wild_wheat", "wild_wheat"), ("sunflower", "sunflower"), ("lavender", "lavender"), ("wild_wheat", "poppy"), ("berry_bush", "berry_bush"), ("tulip", "daisy"))
hedge = np.zeros((W, D), bool)
for k, (x, z, w, d) in enumerate(FL):
    m = np.zeros((W, D), bool); m[x:x + w, z:z + d] = True; m &= g.town & (g.edge > 11) & ~g.road & (g.H >= S)
    ring = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); gate = np.zeros_like(m); gate[x + w // 2 - 1:x + w // 2 + 2] = True
    if k == 0: continue
    for u, v in zip(*np.nonzero(ring & ~gate)): a.box(u, g.H[u, v] + 1, v, u, g.H[u, v] + 1 + (u + v) % 7 // 6, v, "oak_leaves")
    c = rows[k]; al = k % 2
    for u, v in zip(*np.nonzero(m & ~ring)):
        q = u if al else v
        if q % 3 and a.v[u, g.H[u, v] + 1, v] == 1: a.v[u, g.H[u, v], v] = V("coarse_dirt"); a.v[u, g.H[u, v] + 1, v] = V(c[q % 3 - 1])
x, z, w, d = FL[0]; w, d = 33, 33; mz = np.ones((w, d), bool); rm = rng("maze"); st = [(1, 1)]; mz[1, 1] = False
while st:
    u, v = st[-1]; o = [(du, dv) for du, dv in ((2, 0), (-2, 0), (0, 2), (0, -2)) if 0 < u + du < w - 1 and 0 < v + dv < d - 1 and mz[u + du, v + dv]]
    if not o: st.pop(); continue
    du, dv = o[int(rm.integers(len(o)))]; mz[u + du // 2, v + dv // 2] = False; mz[u + du, v + dv] = False; st.append((u + du, v + dv))
mz[14:19, 14:19] = False; mz[1, 0] = False
for u in range(w):
    for v in range(d):
        if g.town[x + u, z + v]: a.box(x + u, S + 1, z + v, x + u, S + 4, z + v, "air"); a.v[x + u, S, z + v] = V("coarse_dirt"); a.box(x + u, S + 1, z + v, x + u, S + 3 + (u * 7 + v) % 5 // 4, z + v, "bamboo_leaves" if (u + v) % 3 else "hay_bale") if mz[u, v] else None
a.box(x + 16, S + 1, z + 15, x + 16, S + 4, z + 15, "dark_beam"); a.box(x + 15, S + 4, z + 15, x + 17, S + 4, z + 15, "red_wool"); a.box(x + 16, S + 5, z + 15, x + 16, S + 5, z + 15, "orange_wool"); prize = (x + 16, S + 1, z + 18)
# the bridge, ducks' island, benches, orchard, washing, lamps
zb = int(brook(118)); a.box(115, S, zb - 4, 121, S, zb + 4, "limestone_bricks"); a.box(116, S + 1, zb - 2, 120, S + 1, zb + 2, "limestone_bricks"); [(a.box(e, S + 1, zb - 4, e, S + 1, zb + 4, "limestone_bricks"), a.box(e, S + 2, zb - 2, e, S + 2, zb + 2, "limestone_bricks")) for e in (115, 121)]; a.box(116, S - 1, zb - 2, 120, S - 1, zb + 2, "water"); a.cyl(100, S - 4, 92, 2, S, "dirt"); a.cyl(100, S, 92, 2, S, "grass_block"); a.box(100, S + 1, 92, 100, S + 2, 92, "oak_planks"); a.box(99, S + 3, 91, 101, S + 3, 93, "thatch"); [a.box(u, S + 1, v, u + 2, S + 1, v, "oak_planks") for u, v in ((92, 80), (104, 80), (98, 104))]; a.tree(120, g.y(120, 96) + 1, 96, 1.9, "oak_log", "oak_leaves", 4); [a.box(round(120 + 3.4 * np.cos(t)), g.y(120, 96) + 1, round(96 + 3.4 * np.sin(t)), round(120 + 3.4 * np.cos(t)), g.y(120, 96) + 1, round(96 + 3.4 * np.sin(t)), "oak_planks") for t in np.arange(8) * 0.785 if abs(np.sin(t)) > 0.3]
[a.tree(u, g.y(u, v) + 1, v, 0.6, "oak_log", ("oak_leaves", "cherry_leaves", "oak_leaves")[(u + v) % 3], u + v) for u in range(156, 174, 6) for v in range(105, 114, 6) if a.v[u, g.y(u, v) + 1, v] == 1]
g.scatter(40, lambda x, y, z, k: a.tree(x, y, z, 0.8 + k % 5 / 7, "oak_log", ("oak_leaves", "oak_leaves", "cherry_leaves")[k % 3], k), gap=3); g.plants(0.1, ("daisy", "poppy", "bluebell", "tall_grass", "clover"))
for u, v in ((88, 78), (112, 80), (130, 84), (130, 106), (110, 107), (80, 106), (72, 86), (60, 84), (152, 86), (122, 132), (98, 66), (178, 84)): y = g.y(u, v); a.lamp(u, y + 1, v, 3, "black_iron", "street_lantern") if a.v[u, y + 1, v] < 2 and not pond[u, v] else None

p.chest(a, *prize, "farm", "vault"); p.chest(a, 148, cy + 16, 50, "ruin_common", "chest"); p.chest(a, 48, my + 10, 40, "farm", "chest"); p.chest(a, 40, by + 1, 142, "farm", "crate"); p.chest(a, ins[3][0], Y[3] + 1, ins[3][1], "settlement", "crate")
p.pad(76, 26, y=101, at=(0, 0)); p.pad(48, 22, y=101, at=(-46, 0)); p.pad(48, 22, y=101, at=(46, 0))
a.homely("oak")
