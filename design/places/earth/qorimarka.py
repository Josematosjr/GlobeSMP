"""Qorimarka: a town of terraces. Rings of fields sunk into the ground like a bowl, each one warmer than the last; stone steps up to a round house of the sun;
storehouses in a row, a weavers' yard hung with color, and a bridge of grass rope over the gorge, renewed every year by people who are late this year."""
from land import *

p = Place("earth_qorimarka", "Qorimarka", "earth", lat=-13.526, lon=-71.95, shift=(0, 0), r=122, kind="settlement", loot="settlement", lights=10,
          text="Potatoes on the third ring. Maize on the fifth. On the lowest, whatever you are most afraid to lose.")
W, D, H, S = 200, 176, 100, 34
a = p.piece("terraces", W, H, D, sit="fixed", y=154 - S, base="stone"); a.either = True
V, r = p.num, rng("qori"); BX, BZ = 60, 112
gx = lambda z: 158 + 5 * np.sin(z / 17.0) + 2 * np.sin(z / 6.0)
def hills(X, Z):
    h = 30 * ease(1.25 - np.hypot((X - 92) / 74, (Z - 38) / 56)); h = h + 3 * noise2(W, D, 26, "qm"); return np.where(h > 3, np.floor(h / 3) * 3, 0)
g = Land(p, a, S, "qori", hills, edge=9, rough=26, soft=16, corner=40); X, Z = g.X, g.Z; g.F = np.floor(g.F / 3 + 0.01) * 3
bowl = np.hypot((X - BX) / 1.12, Z - BZ); rings = np.clip(np.floor((44 - bowl) / 5.2), 0, 7); g.F = np.where(bowl < 44, -2 * rings, g.F); g.taken |= bowl < 46
gorge = np.abs(X - gx(Z)); cut = (gorge < 12) & g.town; g.F = np.where(cut, np.minimum(g.F, -22 + np.maximum(0, gorge - 5) ** 1.5 * 1.25), g.F); g.taken |= gorge < 14
g.trail([(142, 88, 3), (144, 100, -2), (150, 122, -10), (154, 140, -17), (157, 150, -21), (158, 158, -22)], 1.6, "path_stones", blend=3)
g.pond((gorge < 3.2) & ~g.road, -23, 3, "gravel", 0.6)
RD = "path_stones"
g.trail([(10, 74), (40, 66), (72, 64), (104, 72), (128, 82), (143, 88)], 2.2, RD); g.trail([(104, 72), (113, 60), (108, 51), (92, 47)], 2, RD); g.trail([(104, 72), (112, 100), (106, 130), (112, 164)], 2, RD); g.trail([(173, 88), (184, 92), (196, 96)], 1.8, RD); g.trail([(128, 82), (134, 62), (126, 44)], 1.6, RD)
spots = [(76, 72, 12, 8, "n"), (92, 78, 12, 8, "n"), (116, 88, 8, 12, "w"), (92, 96, 8, 12, "e"), (116, 104, 8, 12, "w"), (94, 118, 8, 11, "e"), (112, 126, 8, 12, "w"), (78, 50, 12, 8, "s"), (54, 52, 12, 8, "s"), (36, 54, 11, 8, "s"), (120, 60, 8, 11, "e"), (120, 144, 12, 8, "w"), (92, 146, 8, 12, "e"), (136, 34, 11, 8, "s"), (178, 78, 11, 8, "s"), (178, 100, 11, 8, "n")]
DR = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}
Y = [g.plot(x, z, w, d, 2, (x + w // 2 + DR[f][0] * (w // 2 + 4), z + d // 2 + DR[f][1] * (d // 2 + 4))) for x, z, w, d, f in spots]
sy = g.plot(80, 20, 26, 26, 0); wy = g.plot(120, 116, 22, 24, 1)
qs = [(30 + i * 9, 34 - i * 2) for i in range(5)]; Yq = [g.plot(x, z, 7, 10, 1) for x, z in qs]
g.done(grass="grass_block", clear=26)
g.hold("mossy_cobblestone", 2, None); m = g.hold("cobblestone", 2) & (noise2(W, D, 5, "wall") > 0.45)
for u, v in zip(*np.nonzero(m)):
    y = g.H[u, v]; k = y - 1
    while k > 0 and a.v[u, k, v] == V("cobblestone"): a.v[u, k, v] = V("mossy_stone"); k -= 1
drop = g.H - np.minimum.reduce([np.roll(g.H, s, k) for k in (0, 1) for s in (-1, 1)]); steep = (gorge < 15) & g.town & ~g.road & (drop >= 2) & (g.H > S - 21); [g.top(steep & (noise2(W, D, 4, n) > c), n) for n, c in (("granite", -9), ("mossy_stone", 0.3), ("mossy_cobblestone", 0.6))]
# crops on every shelf, each in its own color, thicker near the walls
CR = ("wild_wheat", "sunflower", "lavender", "berry_bush", "poppy", "wild_wheat", "clover", "amber_grass"); crop = g.town & ~g.road & (((bowl < 43) & (rings % 1 == 0)) | ((g.F >= 3) & ~g.taken)); nn = noise2(W, D, 18, "crop")
for u, v in zip(*np.nonzero(crop & (r.random((W, D)) < 0.62))):
    k = int(rings[u, v]) if bowl[u, v] < 43 else int(g.F[u, v] // 3 + nn[u, v] * 5); y = g.H[u, v]
    if a.v[u, y + 1, v] == 1 and a.v[u, y, v] == V("grass_block") and nn[u, v] > 0.3: a.v[u, y, v] = V("coarse_dirt"); a.v[u, y + 1, v] = V(CR[k % 8])
# floating steps in the ring walls, on two sides, and a water channel down one
for t, wd in ((0.35, 2), (2.6, 2), (4.4, 2)):
    c, s = np.cos(t), np.sin(t)
    for q in range(0, 100):
        R = 45 - q * 0.45; u, v = BX + 1.12 * R * c, BZ + R * s; k = 0 if R >= 44 else min(7, int((44 - R) // 5.2)); f = ((44 - R) / 5.2) % 1; y = S - 2 * k + (0 if f > 0.45 or k == 0 else 1)
        if R < 7: break
        for e in np.arange(-wd, wd + 0.1, 0.5): i, j = round(u - s * e), round(v + c * e); (a.box(i, y - 2, j, i, y, j, "polished_limestone"), a.box(i, y + 1, j, i, y + 4, j, "air"))
a.cyl(BX, S - 14, BZ, 3.4, S - 14, "polished_limestone"); a.box(BX, S - 13, BZ, BX, S - 12, BZ, "polished_granite"); a.box(BX, S - 11, BZ, BX, S - 11, BZ, "gold_block")

def home(x, z, w, d, f, y, k):
    """Fitted stone below, adobe above, gables like steps and a steep roof of grass; colored cloth at the door."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); c = ("plaster_ochre", "clay", "umber_claystone", "cream_claystone")[k % 4]; m = w // 2; h = 5 + k % 2
    b(0, y, 0, w - 1, y, d - 1, "cobblestone"); b(0, y + 1, 0, w - 1, y + 2, d - 1, "polished_granite" if k % 3 else "mossy_stone"); b(0, y + 3, 0, w - 1, y + h, d - 1, c); b(1, y + 1, 1, w - 2, y + h, d - 2, "air"); b(m, y + 1, 0, m, y + 3, 0, "air"); b(m - 1, y + 4, -1, m + 1, y + 4, -1, "dark_beam"); b(m + 1, y + 2, -1, m + 1, y + 3, -1, ("red_wool", "orange_wool", "purple_wool", "pink_wool")[k % 4])
    [b(u, y + 3, 0, u, y + 3, 0, "cottage_window_lit" if (k + u) % 2 else "cottage_window") for u in (2, w - 3)]; [b(e, y + 3, d // 2, e, y + 3, d // 2, "cottage_window") for e in (0, w - 1)]
    for v in range(-1, d + 1): q = min(v + 1, d - v); b(-1, y + h + 2 * q - 1, v, w, y + h + 2 * q, v, "thatch"); b(0, y + h + 1, v, 0, y + h + 2 * q - 2, v, c) if q > 1 else None; b(w - 1, y + h + 1, v, w - 1, y + h + 2 * q - 2, v, c) if q > 1 else None
    b(1, y + 1, d - 2, 2, y + 1, d - 2, ("red_wool", "blue_wool", "yellow_wool", "lilac_wool")[k % 4]); b(w - 2, y + 1, d - 2, w - 2, y + 1, d - 2, ("furnace", "barrel", "crate", "crafting_table")[k % 4]); b(m, y + h, d // 2, m, y + h, d // 2, "lantern"); b(w - 2, y + 1, 1, w - 2, y + 1, 1, "hay_bale" if k % 2 else "barrel"); b(m - 1, y, -2, m + 1, y, -1, "path_stones"); return T(1, 1)
ins = [home(*q, y, k) for k, (q, y) in enumerate(zip(spots, Y))]
# the house of the sun: a round wall of fitted stone, a gold line round it, four windows for four days of the year
x, z, y = 92, 32, sy; a.cyl(x, y, z, 12.5, y, "polished_granite"); a.cyl(x, y + 1, z, 11, y + 12, "polished_granite"); a.cyl(x, y + 1, z, 9, y + 12, "air"); a.cyl(x, y, z, 9, y, "polished_limestone"); a.cyl(x, y + 7, z, 11.2, y + 7, "gold_block"); a.cyl(x, y + 7, z, 9, y + 7, "air"); a.cyl(x, y + 13, z, 11.6, y + 13, "worn_limestone"); a.cyl(x, y + 13, z, 6, y + 13, "air"); [a.box(round(x + 8 * np.cos(t)), y + 1, round(z + 8 * np.sin(t)), round(x + 8 * np.cos(t)), y + 12, round(z + 8 * np.sin(t)), "gold_block" if q % 3 == 0 else "granite_bricks") for q, t in enumerate(np.arange(12) * np.pi / 6 + 0.26)]
for t in (0, np.pi, -np.pi / 2): u, v = x + 10 * np.cos(t), z + 10 * np.sin(t); a.box(round(u - 1.4 * abs(np.cos(t))) - (abs(np.sin(t)) > 0.5), y + 4, round(v - 1.4 * abs(np.sin(t))) - (abs(np.cos(t)) > 0.5), round(u + 1.4 * abs(np.cos(t))) + (abs(np.sin(t)) > 0.5), y + 6, round(v + 1.4 * abs(np.sin(t))) + (abs(np.cos(t)) > 0.5), "air")
a.box(x - 1, y + 1, z + 8, x + 1, y + 4, z + 13, "air"); a.box(x - 2, y + 5, z + 11, x + 2, y + 5, z + 11, "granite_bricks"); a.cyl(x, y + 1, z, 2.4, y + 1, "granite_bricks"); a.box(x, y + 2, z, x, y + 2, z, "polished_granite"); a.box(x, y + 3, z, x, y + 4, z, "gold_block")
for q in range(16): t = q * np.pi / 8; a.box(round(x + 5 * np.cos(t)), y, round(z + 5 * np.sin(t)), round(x + 5 * np.cos(t)), y, round(z + 5 * np.sin(t)), "gold_block" if q % 2 else "granite")
[a.box(u, y + 1, v, u, y + 1, v, "torch") for u, v in ((x - 6, z - 4), (x + 6, z - 4), (x - 6, z + 4), (x + 6, z + 4))]
# storehouses, round and square by turns
for i, ((x, z), y) in enumerate(zip(qs, Yq)):
    if i % 2: a.cyl(x + 3, y + 1, z + 5, 3.4, y + 6, "cobblestone"); a.cyl(x + 3, y + 1, z + 5, 2.2, y + 6, "air"); a.cone(x + 3, y + 7, z + 5, 4.6, y + 12, "thatch", 0.4)
    else: a.room(x, y, z + 1, x + 6, y + 5, z + 8, "cobblestone", "coarse_dirt"); a.box(x + 1, y + 5, z + 2, x + 5, y + 5, z + 7, "air"); a.gable(x, y + 6, z + 1, x + 6, z + 8, "thatch", "cobblestone", "z", 1, 2)
    a.box(x + 3, y + 1, z + 7, x + 3, y + 3, z + 9, "air"); a.box(x + 3, y + 1, z + 3, x + 4, y + 1 + i % 2, z + 3, ("hay_bale", "barrel", "crate")[i % 3]); a.box(x + 2, y + 1, z + 5, x + 2, y + 1, z + 5, "hay_bale")
# the weavers' yard: frames of dyed wool, vats, a loom
x, z, y = 122, 116, wy; [a.box(u, y + 1, z + v, u, y + 4, z + v, "spruce_log") for u in (x, x + 8, x + 16) for v in (2, 12, 21)]; [(a.box(x, y + 4, z + v, x + 16, y + 4, z + v, "spruce_log"), [a.box(x + 1 + q, y + 2, z + v, x + 1 + q, y + 3, z + v, ("red_wool", "orange_wool", "yellow_wool", "pink_wool", "purple_wool", "blue_wool", "green_wool")[(q // 2 + v) % 7]) for q in range(15) if q != 7]) for v in (2, 12, 21)]
[(a.cyl(x + 3 + q * 5, y + 1, z + 7, 1.6, y + 1, "clay"), a.box(x + 3 + q * 5, y + 1, z + 7, x + 3 + q * 5, y + 1, z + 7, ("red_wool", "blue_wool", "yellow_wool")[q])) for q in range(3)]; a.box(x + 5, y + 1, z + 17, x + 10, y + 1, z + 17, "acacia_planks"); a.box(x + 5, y + 2, z + 17, x + 10, y + 3, z + 17, "wool")
# the bridge: grass rope, sagging, between two stone heads
zb = 88; x0, x1 = int(gx(zb)) - 14, int(gx(zb)) + 14; yh = max(g.y(x0, zb), g.y(x1, zb), S)
for e in (x0, x1): a.box(e - 2, S - 26, zb - 3, e + 2, yh, zb + 3, "mossy_stone"); [a.box(e - 1, yh + 1, zb + s * 3, e + 1, yh + 5, zb + s * 3, "polished_granite") for s in (-1, 1)]; a.box(e - 2, yh + 1, zb - 2, e + 2, yh + 5, zb + 2, "air")
for x in range(x0 + 2, x1 - 1):
    t = (x - x0 - 2) / (x1 - x0 - 4); y = yh - round(5 * 4 * t * (1 - t)); a.box(x, y + 1, zb - 1, x, y + 4, zb + 1, "air"); a.box(x, y, zb - 1, x, y, zb + 1, "hay_bale" if x % 2 else "driftwood"); [a.box(x, y + 1, zb + s * 2, x, y + 1, zb + s * 2, "hay_bale") for s in (-1, 1)]
for s, e in ((-1, x0 - 3), (1, x1 + 3)):
    for j in range(7): x = e + s * j; y = yh - j; (a.box(x, g.y(x, zb), zb - 2, x, y, zb + 2, RD), a.box(x, y + 1, zb - 2, x, y + 4, zb + 2, "air")) if g.town[x, zb] and y >= g.y(x, zb) else (a.box(x, yh + 1, zb - 2, x, yh + 4, zb + 2, "air") if g.town[x, zb] and j < 1 else None)
# at the foot of the gorge, a door in the rock
x, z = int(gx(60)) - 9, 60; y = S - 21; a.box(x - 12, y - 1, z - 5, x + 6, y + 5, z + 5, "stone"); a.box(x - 11, y, z - 4, x - 2, y + 4, z + 4, "air"); a.box(x - 11, y - 1, z - 4, x - 2, y - 1, z + 4, "polished_granite"); a.box(x - 2, y, z - 1, x + 12, y + 3, z + 1, "air"); a.box(x - 2, y - 1, z - 1, x + 6, y - 1, z + 1, "polished_granite"); a.box(x + 7, y - 3, z - 2, x + 8, y - 2, z + 2, "polished_granite"); a.box(x + 7, y - 1, z - 2, x + 8, y - 1, z + 2, "air"); a.box(x + 2, y, z - 3, x + 2, y + 5, z - 2, "polished_granite"); a.box(x + 2, y, z + 2, x + 2, y + 5, z + 3, "polished_granite"); a.box(x + 2, y + 4, z - 3, x + 2, y + 5, z + 3, "gold_block"); [a.box(x - 11, y, z + v, x - 11, y + 2, z + v, "gold_block" if v % 2 else "granite_bricks") for v in range(-4, 5)]; a.box(x - 6, y + 4, z, x - 6, y + 4, z, "lantern"); a.box(x - 8, y, z - 3, x - 8, y, z - 3, "torch")
def green(x, y, z, k):
    if k % 4 == 0: a.box(x, y, z, x, y + 2 + k % 3, z, "cactus")
    elif k % 4 == 1: a.tree(x, y, z, 0.8, "oak_log", "mangrove_leaves", k)
    elif k % 4 == 2: a.cyl(x, y, z, 1.2, y + k % 2, "granite")
    else: a.box(x, y, z, x, y, z, "agave")
g.scatter(60, green, gap=2); g.plants(0.12, ("dry_grass", "tall_grass", "poppy", "dry_grass", "lavender"))
for u, v in ((44, 60), (72, 58), (108, 78), (124, 86), (106, 112), (102, 140), (100, 38)): y = g.y(u, v); a.lamp(u, y + 1, v, 3, "cobblestone", "lantern") if a.v[u, y + 1, v] < 2 else None

x, z = int(gx(60)) - 9, 60; p.chest(a, x - 9, S - 21, z + 2, "ancient", "vault"); p.chest(a, 92 - 5, sy + 1, 32, "ancient", "chest"); p.chest(a, qs[2][0] + 5, Yq[2] + 1, qs[2][1] + 3, "farm", "chest"); p.chest(a, 122 + 12, wy + 1, 116 + 17, "settlement", "chest"); p.chest(a, ins[14][0] + 1, Y[14] + 1, ins[14][1] + 1, "settlement", "crate")
p.pad(74, 28, y=154, at=(0, 0)); p.pad(48, 24, y=154, at=(-46, 0)); p.pad(48, 24, y=154, at=(46, 0))
a.homely("spruce")
