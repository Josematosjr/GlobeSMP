"""Anse Colibri: painted wooden houses round a small bay, a sugar mill without sails, an old fort on the point and a stage where the pans are still set up.
Every boat has a name. The last word on the harbour wall is 'later'."""
from land import *

p = Place("earth_anse_colibri", "Anse Colibri", "earth", lat=13.9, lon=-61.0, shift=(-15, 75), r=130, kind="settlement", loot="settlement", lights=16,
          text="Fish on Friday. Music on Friday. Everything else, some other day.")
W, D, H, S = 210, 176, 60, 14                                     # S is height 99; the sea stands at 96
a = p.piece("bay", W, H, D, sit="fixed", y=99 - S, base="stone"); a.either = True
V, r = p.num, rng("colibri"); SEA = S - 3
shore = lambda z: 62 - 26 * np.exp(-((z - 26) / 19.0) ** 2) - 14 * np.exp(-((z - 160) / 22.0) ** 2) + 4 * np.sin(z / 13.0)
def hills(X, Z): return 21 * ease((X - 128) / 60) * (0.55 + 0.45 * np.cos((Z - 95) / 48.0)) + 7 * np.exp(-(((X - 46) / 17) ** 2 + ((Z - 27) / 15) ** 2)) + 4 * noise2(W, D, 22, "ac") * ease((X - 110) / 40)
g = Land(p, a, S, "colibri", hills, edge=9, rough=26, soft=24); X, Z = g.X, g.Z
sea = X < shore(Z); g.F[sea] = -3 - np.minimum(6, (shore(Z) - X)[sea] / 5.0); sand = ~sea & (X < shore(Z) + 7) & (np.abs(Z - 92) > 25); g.F[sand & (Z > 48)] = np.round(-3 + (X - shore(Z))[sand & (Z > 48)] / 2.2)
quay = (X >= shore(Z) - 2) & (X < 74) & (np.abs(Z - 92) <= 25); g.F[quay] = 0; g.taken |= sea | sand | quay
main = g.trail([(80, 14), (80, 40), (81, 70), (80, 100), (80, 130), (84, 162)], 2.4, "cobblestone"); g.trail([(82, 92), (110, 92), (130, 86), (150, 92), (168, 84), (178, 70)], 2, "cobblestone"); g.trail([(81, 58), (104, 54), (124, 44), (140, 28)], 1.8, "path_stones"); g.trail([(81, 124), (106, 128), (128, 136), (150, 134)], 1.8, "path_stones"); g.trail([(80, 34), (66, 30), (54, 28)], 1.8, "path_stones")
C = (("plaster_rose", "plaster_white"), ("yellow_wool", "plaster_white"), ("plaster_blue", "plaster_cream"), ("container_green", "plaster_white"), ("lilac_wool", "plaster_white"), ("orange_wool", "plaster_cream"), ("plaster_white", "container_blue"), ("blue_wool", "yellow_wool"), ("pink_wool", "plaster_cream"), ("plaster_ochre", "container_red"))
spots = [(86, 64, 11, 12, "w"), (86, 78, 10, 11, "w"), (86, 98, 12, 11, "w"), (86, 112, 9, 12, "w"), (86, 134, 11, 11, "w"), (88, 148, 10, 10, "w"), (88, 38, 11, 12, "w"), (102, 74, 12, 11, "s"), (118, 96, 12, 11, "n"), (134, 70, 11, 11, "s"), (136, 96, 11, 12, "n"), (152, 70, 12, 10, "s"), (100, 38, 11, 11, "s"), (108, 60, 10, 11, "n"), (112, 113, 11, 10, "s"), (134, 118, 11, 11, "s"), (112, 134, 11, 11, "n"), (152, 98, 11, 11, "n"), (164, 94, 12, 10, "n"), (66, 126, 10, 9, "e")]
FR = {"n": (0, -3), "s": (0, 3), "w": (-3, 0), "e": (3, 0)}
def level(x, z, w, d, f, **k): u, v = FR[f]; return g.plot(x, z, w, d, 1, (min(W - 2, x + w // 2 + u * (w // 2 + 4) // 3), min(D - 2, z + d // 2 + v * (d // 2 + 4) // 3)), **k)
Y = [level(*q, wall="limestone") for q in spots]
chy = level(100, 14, 13, 22, "w", wall="limestone"); miy = level(150, 118, 20, 18, "w", wall="limestone"); foy = g.plot(34, 14, 26, 28, 0, y=S + 7, wall="polished_limestone", name="cobblestone"); loy = g.plot(176, 58, 12, 12, 1, wall="limestone")
g.done(clear=20)
i, k = np.nonzero((sea | sand & (g.H < S)) & g.town)
for u, v in zip(i, k): h = g.H[u, v]; a.v[u, h - 1:h + 1, v] = V("sand"); a.v[u, h + 1:SEA + 1, v] = V("water") if h < SEA else 1
g.top(sand, "sand"); g.top(quay, "limestone_bricks"); g.top(quay & ((X + Z).astype(int) % 7 == 0), "polished_limestone")
for z in range(67, 118):                                            # the quay wall, with steps out of the water
    x = int(np.ceil(shore(z) - 2)); a.box(x, SEA - 5, z, x + 1, S, z, "limestone_bricks"); a.box(x, S + 1, z, x, S + 1, z, "polished_limestone") if z % 6 < 2 else None
    if z % 16 < 3: [a.box(x + q, SEA + q + 1, z, x + q, S + 1, z, "air") or a.box(x + q, SEA - 3, z, x + q, SEA + q, z, "limestone_bricks") for q in range(3)]

def house_(x, z, w, d, f, y, k):
    """A Caribbean wooden house: raised on posts, a gallery along the front, shutters in the other color, fretwork, a steep tin roof."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); c, t = C[k % 10]; fl = 2 if k % 3 == 0 else 1; h = 5 * fl; tin = ("container_red", "roof_slate", "verdigris", "white_steel")[(k * 3) % 4]
    b(0, y, 0, w - 1, y, d - 1, "limestone_bricks"); b(0, y + 1, 3, w - 1, y + h, d - 1, c); b(1, y + 1, 4, w - 2, y + h, d - 2, "air"); b(1, y, 1, w - 2, y, d - 2, "oak_planks"); [b(u, y + 1, v, u, y + h, v, t) for u in (0, w - 1) for v in (3, d - 1)]; m = w // 2
    b(1, y + 5, 4, w - 2, y + 5, d - 2, "oak_planks") if fl == 2 else None
    for e in range(fl):
        q = y + 1 + e * 5; b(0, q - 1, 0, w - 1, q - 1, 2, "oak_planks"); [b(u, q, 0, u, q + 3, 0, t) for u in sorted({0, w - 1, m - 2, m + 2})]; b(0, q + 3, 0, w - 1, q + 3, 0, t); b(0, q, 0, w - 1, q, 0, t); b(m - 1, q, 0, m + 1, q, 0, "air") if e == 0 else None; b(m, q, 3, m, q + 2, 3, "air")
        for u in (2, w - 3): b(u, q + 1, 3, u, q + 2, 3, "cottage_window_lit" if (k + u + e) % 3 else "cottage_window"); [b(u + s, q + 1, 3, u + s, q + 2, 3, t) for s in (-1, 1) if u + s != m]
        [b(s, q + 1, v, s, q + 2, v, "cottage_window") for s in (0, w - 1) for v in range(5, d - 2, 3)]; b(m, q + 1, d - 1, m, q + 2, d - 1, "cottage_window")
    top = y + h + 1; b(0, top - 1, 0, w - 1, top - 1, 2, t)
    for v in range(-1, d + 1): q = min(v + 1, d - v); b(-1, top + q - 1, v, w, top + q - 1, v, tin); (b(0, top, v, 0, top + q - 2, v, c), b(w - 1, top, v, w - 1, top + q - 2, v, c)) if q > 1 and 0 <= v < d else None
    if fl == 2: [b(1 + j, y + 1, d - 2, 1 + j, y + 1 + j, d - 2, "oak_planks") for j in range(5)]; [b(1 + j, y + 2 + j, d - 2, 1 + j, y + 5 + j if j < 4 else y + 8, d - 2, "air") for j in range(5)]
    b(w - 2, y + 1, d - 3, w - 2, y + 1, d - 3, ("barrel", "crate", "furnace")[k % 3]); b(1, y + 1, 5, 1, y + 1, 6, ("red_wool", "yellow_wool", "blue_wool")[k % 3]); b(m, y + 4, 5, m, y + 4, 5, "lamp"); b(1, y + 1, 1, 1, y + 1, 1, ("lavender", "berry_bush", "crate")[k % 3]); b(w - 2, y + 1, 1, w - 2, y + 1, 1, "oak_planks"); b(m - 1, y, -1, m + 1, y, -1, "limestone_bricks")
    return T(w - 2, d - 2)
ins = [house_(x, z, w, d, f, y, k) for k, ((x, z, w, d, f), y) in enumerate(zip(spots, Y))]

# the church, yellow and white, open to the wind
x, z, y = 100, 14, chy; b, T = front(a, x, z, 22, 13, "w"); W1 = 22
b(0, y, 0, 21, y, 12, "limestone_bricks") ; a.box(x, y + 1, z, x + 12, y + 9, z + 21, "yellow_wool"); a.box(x + 1, y + 1, z + 1, x + 11, y + 9, z + 20, "air"); a.gable(x, y + 10, z, x + 12, z + 21, "container_red", "yellow_wool", "z", 1, 1); [(a.box(e, y + 2, v, e, y + 6, v + 1, ("blue_glass", "yellow_glass", "red_glass")[(v // 4) % 3]), a.box(e, y + 7, v, e, y + 7, v + 1, "plaster_white")) for e in (x, x + 12) for v in range(z + 3, z + 19, 5) if e > x or abs(v - z - 10) > 2]
a.box(x - 5, y, z + 8, x, y + 17, z + 13, "plaster_white"); a.box(x - 4, y + 1, z + 9, x - 1, y + 16, z + 12, "air"); a.box(x - 5, y + 1, z + 10, x, y + 3, z + 11, "air"); [a.box(x - 5 + u, y + 13, z + 8 + v, x - 5 + u, y + 15, z + 8 + v, "air") for u, v in ((0, 2), (0, 3), (5, 2), (5, 3), (2, 0), (3, 0), (2, 5), (3, 5))]; a.hip(x - 5, y + 18, z + 8, x, z + 13, "container_red", 1, 2); a.box(x - 3, y + 15, z + 10, x - 2, y + 16, z + 11, "gold_block"); [a.box(x + u, y + 1, z + v, x + u + 2, y + 1, z + v, "oak_planks") for u in (2, 8) for v in (3, 6, 15, 18)]; a.box(x + 5, y + 1, z + 2, x + 7, y + 1, z + 2, "polished_marble"); a.box(x + 6, y + 8, z + 10, x + 6, y + 8, z + 10, "lantern")
# the mill: a stone cone without its sails, rollers, a copper row under a roof, rum below
x, z, y = 160, 127, miy
for q in range(18): a.cyl(x, y + q, z, 6.2 - q / 7.0, y + q, "limestone_bricks" if q % 5 else "worn_limestone"); a.cyl(x, y + q, z, 4.8 - q / 7.0, y + q, "air") if q else None
a.cyl(x, y, z, 5, y, "cobblestone"); a.arch("x", x - 8, 5, z, y + 1, 1, "air", 1); a.box(x - 7, y + 1, z - 1, x - 4, y + 3, z + 1, "air"); [a.box(x + u, y + 1, z, x + u, y + 3, z, "black_iron") for u in (-1, 0, 1)]; a.box(x, y + 4, z, x, y + 18, z, "spruce_log"); [a.line((x - 3, y + 16, z), (x - 3 - 0, y + 16 + round(9 * np.sin(t)), z + round(9 * np.cos(t))), "driftwood", 0.5) for t in (0.5, 0.5 + np.pi / 2, 0.5 + np.pi)]; a.box(x - 3, y + 16, z, x, y + 16, z, "spruce_log")
a.box(x + 2, y + 5, z + 1, x + 2, y + 5, z + 1, "lantern"); [a.box(150 + q * 3, y + 1, 132, 151 + q * 3, y + 1 + q % 2, 134, "barrel") for q in range(2)]
# the fort on the point: thick walls, six guns still looking out to sea, a powder room
x, z, y = 34, 14, foy
a.box(x, SEA - 6, z, x + 25, y, z + 27, "polished_limestone") ; a.walls(x, y + 1, z, x + 25, y + 4, z + 27, "limestone_bricks", 2); [a.box(x + u, y + 4, z + v, x + u + 1, y + 4, z + v + 1, "air") for u, v in [(0, q) for q in range(3, 25, 5)] + [(q, 0) for q in range(3, 24, 5)] + [(q, 26) for q in range(3, 24, 5)]]; a.box(x + 24, y + 1, z + 12, x + 25, y + 3, z + 15, "air"); a.box(x + 2, y, z + 2, x + 23, y, z + 25, "cobblestone")
for u, v in ((3, 6), (3, 13), (3, 20)): a.box(x + u, y + 1, z + v, x + u + 1, y + 1, z + v + 1, "spruce_planks"); a.box(x, y + 2, z + v, x + u + 1, y + 2, z + v, "black_iron"); a.box(x + u, y + 1, z + v + 3, x + u, y + 1, z + v + 3, "black_iron")
a.room(x + 12, y, z + 3, x + 22, y + 5, z + 10, "limestone_bricks", "cobblestone", "limestone_bricks"); a.box(x + 12, y + 1, z + 6, x + 12, y + 3, z + 7, "air"); [a.box(x + 18 + q % 4, y + 1, z + 4 + q // 4 * 4, x + 18 + q % 4, y + 1 + q % 2, z + 4 + q // 4 * 4, "barrel") for q in range(8) if q != 7]; a.box(x + 16, y + 4, z + 6, x + 16, y + 4, z + 6, "lantern"); a.cyl(x + 22, y, z + 23, 4, y + 12, "limestone_bricks"); a.cyl(x + 22, y + 1, z + 23, 2.8, y + 11, "air"); a.box(x + 18, y + 1, z + 22, x + 19, y + 3, z + 23, "air"); a.spiral(x + 22, z + 23, y, y + 12, "limestone_bricks", 1, "black_iron", floors=(y + 12,)); a.cyl(x + 22, y + 13, z + 23, 4, y + 13, "limestone_bricks", inner=3); a.box(x + 22, y + 13, z + 20, x + 22, y + 20, z + 20, "driftwood"); [a.box(x + 22, y + 18 + q, z + 21 , x + 22, y + 18 + q, z + 24, ("yellow_wool", "blue_wool", "yellow_wool")[q]) for q in range(3)]
for x1 in range(60, 68): yy = g.y(x1, 28); a.box(x1, yy + 1, 26, x1, yy + 5, 30, "air")
for j in range(8): yy = foy - j; x1 = 60 + j; (a.box(x1, SEA - 4, 26, x1, yy, 29, "limestone_bricks"), a.box(x1, yy + 1, 26, x1, yy + 5, 29, "air")) if yy >= g.y(x1, 28) else None
# jetties, boats, nets
[a.box(x1, SEA + 2, 78, x1, SEA + 2, 81, "driftwood") for x1 in range(22, 62)]; [a.box(x1, 4, e, x1, SEA + 3, e, "spruce_log") for x1 in range(24, 60, 6) for e in (77, 82)]; a.box(22, SEA + 2, 74, 27, SEA + 2, 85, "driftwood"); a.box(58, S, 78, 63, S, 81, "limestone_bricks"); a.box(56, SEA + 2, 78, 60, SEA + 2, 81, "driftwood"); a.box(23, SEA + 3, 75, 24, SEA + 3, 76, "crate"); a.box(26, SEA + 3, 84, 26, SEA + 4, 84, "barrel"); a.lamp(27, SEA + 3, 74, 3, "spruce_log")
for k, (x1, z1, l, ax, c, mm) in enumerate(((34, 70, 9, "x", "plaster_blue", 0), (40, 88, 11, "x", "yellow_wool", 9), (28, 98, 9, "x", "container_red", 0), (44, 102, 8, "x", "container_green", 0), (18, 60, 13, "x", "plaster_white", 12), (30, 118, 10, "z", "pink_wool", 0), (46, 56, 8, "x", "orange_wool", 0))):
    if (g.H[x1:x1 + 11, z1 - 1:z1 + 2] < SEA - 1).all(): boat(a, x1, SEA, z1, l, ax, c, mm, "plaster_white")
x1 = int(shore(140)) + 3
for q in range(9): a.box(x1 - 4 + q, g.y(x1, 140) + 1, 138 + (0 if 0 < q < 8 else 1), x1 - 4 + q, g.y(x1, 140) + 2, 142 - (0 if 0 < q < 8 else 1), "container_blue"); a.box(x1 - 3 + q, g.y(x1, 140) + 2, 139, x1 - 3 + q, g.y(x1, 140) + 2, 141, "air") if q < 7 else None
# the square: market, stage with steel pans, a wall that says what it has always said
[stall(a, 66 if q % 2 else 73, S + 1, 70 + q * 7 // 2, ("awning_red", "awning_blue", "gold_awning")[q % 3], "z", (("orange_wool", "yellow_wool"), ("green_wool", "crate"), ("pink_wool", "barrel"))[q % 3]) for q in range(4)]
a.box(64, S + 1, 104, 73, S + 1, 113, "spruce_planks"); [a.box(u, S + 2, v, u, S + 6, v, "spruce_log") for u in (64, 73) for v in (104, 113)]; a.box(63, S + 7, 103, 74, S + 7, 114, "thatch"); a.box(65, S + 8, 105, 72, S + 8, 112, "thatch"); [a.box(66 + q % 3 * 3, S + 2, 106 + q // 3 * 4, 66 + q % 3 * 3, S + 2, 106 + q // 3 * 4, "iron_block") for q in range(6)]; a.box(69, S + 6, 108, 69, S + 6, 108, "lamp"); rope_lights(a, (66, S + 7, 84), (66, S + 7, 102)); rope_lights(a, (74, S + 7, 84), (74, S + 7, 102))
# lookout hut on the hill, cane, palms, a hammock
x, z, y = 176, 58, loy; [a.box(x + u, y + 1, z + v, x + u, y + 7, z + v, "spruce_log") for u in (1, 9) for v in (1, 9)]; a.box(x, y + 5, z, x + 10, y + 5, z + 10, "driftwood"); a.box(x + 1, y + 6, z + 1, x + 9, y + 8, z + 9, "air"); a.walls(x, y + 6, z, x + 10, y + 6, z + 10, "bamboo_log"); [a.box(x + u, y + 6, z + v, x + u, y + 9, z + v, "spruce_log") for u in (0, 10) for v in (0, 10)]; a.hip(x, y + 10, z, x + 10, z + 10, "thatch", 1); [a.box(x + 1 + j, y + 1, z + 11, x + 1 + j, y + 1 + j, z + 12, "driftwood") for j in range(5)]; a.box(x + 6, y + 5, z + 11, x + 7, y + 5, z + 12, "driftwood"); a.box(x + 5, y + 6, z + 10, x + 7, y + 6, z + 10, "air"); a.box(x + 8, y + 6, z + 1, x + 9, y + 6, z + 2, "crate"); a.box(x + 5, y + 9, z + 5, x + 5, y + 9, z + 5, "lantern")
cane = (X > 138) & (X < 176) & (Z > 146) & (Z < 168) & g.town & ~g.taken; g.top(cane, "coarse_dirt"); g.taken |= cane
for u, v in zip(*np.nonzero(cane)):
    if v % 3: a.box(u, g.H[u, v] + 1, v, u, g.H[u, v] + (2 if (u + v) % 3 else 3), v, "bamboo_leaves")
g.scatter(62, lambda x, y, z, k: a.palm(x, y, z, 7 + k % 6, k) if k % 3 else a.tree(x, y, z, 0.8 + k % 4 / 8, "mangrove_log", "crimson_leaves" if k % 6 == 0 else "mangrove_leaves", k), gap=3); g.scatter(40, lambda x, y, z, k: a.box(x, y, z, x, y, z, ("big_fern", "orchid", "berry_bush")[k % 3]), gap=1, seed=2); g.plants(0.12, ("fern", "tall_grass", "orchid", "poppy", "daisy", "big_fern"))
for z1 in (50, 62, 122, 136, 150, 164): x1 = int(shore(z1)) + 5; y1 = g.y(x1, z1); a.palm(x1, y1 + 1, z1, 9 + z1 % 4, z1) if g.town[x1, z1] and a.v[x1, y1 + 1, z1] == 1 else None
for x1, z1 in ((78, 66), (78, 86), (78, 100), (84, 127), (78, 48), (104, 88), (130, 91), (148, 96), (106, 124), (100, 58)): a.lamp(x1, g.y(x1, z1) + 1, z1, 3, "spruce_log") if a.v[x1, g.y(x1, z1) + 1, z1] == 1 else None

p.chest(a, 34 + 21, foy + 1, 14 + 8, "settlement", "vault"); p.chest(a, 162, miy + 1, 129, "farm", "chest"); p.chest(a, 184, loy + 6, 60, "wild", "crate"); p.chest(a, 23, SEA + 3, 84, "shipwreck", "chest"); p.chest(a, ins[7][0], Y[7] + 1, ins[7][1], "settlement", "crate")
p.pad(48, 24, y=99, at=(18, 0)); p.pad(40, 22, y=99, at=(40, -30)); p.pad(40, 22, y=99, at=(40, 28)); p.pad(26, 12, y=99, at=(2, -55))
a.homely("palm")
