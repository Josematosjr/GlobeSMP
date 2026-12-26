"""Valle Florido: a high valley of flowers and coffee. Palm-board houses in two colors each, a park with a bandstand, a store with a table for dominoes,
a field cut into the hill where the seventh inning never ended, and a cold pool under a waterfall."""
from land import *

p = Place("earth_valle_florido", "Valle Florido", "earth", lat=18.909, lon=-70.746, shift=(-18, -14), r=122, kind="settlement", loot="settlement", lights=14,
          text="Bottom of the seventh, two out, a man on second. Somebody will be right back with the ball.")
W, D, H, S = 200, 160, 74, 12
a = p.piece("valley", W, H, D, sit="fixed", y=113 - S, base="stone"); a.either = True
V, r = p.num, rng("florido")
def hills(X, Z): return 25 * ease((66 - Z) / 50) * (0.7 + 0.3 * np.cos((X - 60) / 26.0)) + 16 * ease((X - 146) / 44) + 5 * noise2(W, D, 24, "vf") * ease((np.hypot(X - 92, Z - 98) - 34) / 30)
g = Land(p, a, S, "florido", hills, edge=9, rough=28, soft=22); X, Z = g.X, g.Z
stream = lambda x: 124 + 9 * np.sin(x / 19.0) + 3 * np.sin(x / 7.0)
road = g.trail([(14, 104), (44, 102), (70, 100), (112, 100), (138, 96), (160, 84), (172, 64), (164, 44)], 2.2, "coarse_dirt"); g.trail([(92, 100), (92, 80), (88, 62), (72, 48), (52, 40), (40, 26)], 1.9, "coarse_dirt"); g.trail([(88, 62), (108, 52), (124, 38), (120, 22)], 1.7, "coarse_dirt"); g.trail([(94, 102), (96, 116), (98, 136), (104, 150)], 1.8, "coarse_dirt"); g.trail([(50, 102), (46, 82), (34, 70)], 1.7, "coarse_dirt")
g.pond(((np.abs(Z - stream(X)) < 2.8) & (X < 168) | (np.hypot((X - 160) / 1.2, Z - stream(160)) < 9)) & ~((np.abs(X - 97) < 4)) | (np.abs(X - 97) < 4) & (np.abs(Z - stream(X)) < 2.8), -1, 3, "gravel", 0.55)
fz = int(stream(160)); hump = 17 * ease(1.25 - np.hypot(np.maximum(0, X - 176) / 17, (Z - fz) / 30)) * (X >= 168); hump[(X >= 168) & (X < 181) & (np.abs(Z - fz) < 8)] = 15; g.F = np.where(X >= 168, np.maximum(g.F, hump * np.clip(np.minimum(g.edge - 9, g.rim - 3) / 12, 0, 1)), g.F); g.taken[162:182, fz - 14:fz + 14] = True
park = g.plot(76, 74, 13, 20, 0, (90, 84), name="path_stones"); chy = g.plot(100, 74, 16, 22, 1, (94, 84)); cof = g.plot(24, 40, 22, 20, 1, wall="mossy_stone"); ball = g.plot(110, 106, 42, 42, 1, y=S)
spots = [(20, 90, 11, 9, "s"), (34, 108, 11, 9, "n"), (56, 88, 11, 9, "s"), (56, 107, 12, 9, "n"), (72, 107, 13, 10, "n"), (104, 104, 11, 9, "n"), (120, 82, 11, 9, "s"), (140, 82, 11, 9, "s"), (96, 60, 10, 10, "s"), (70, 60, 11, 9, "e"), (54, 48, 11, 9, "s"), (110, 34, 9, 11, "e"), (128, 44, 10, 11, "w"), (96, 38, 11, 10, "s"), (150, 98, 12, 9, "n"), (30, 74, 10, 9, "e"), (80, 136, 11, 9, "e"), (56, 24, 10, 10, "w")]
DR = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}
Y = [g.plot(x, z, w, d, 2, (min(W - 2, x + w // 2 + DR[f][0] * (w // 2 + 4)), min(D - 2, z + d // 2 + DR[f][1] * (d // 2 + 4))), wall="mossy_stone") for x, z, w, d, f in spots]
g.done(clear=18)
C = (("plaster_blue", "yellow_wool"), ("plaster_rose", "container_blue"), ("container_green", "plaster_cream"), ("yellow_wool", "container_red"), ("orange_wool", "blue_wool"), ("lilac_wool", "plaster_white"), ("pink_wool", "container_green"), ("plaster_white", "container_red"), ("blue_wool", "plaster_white"))

def casita(x, z, w, d, f, y, k):
    """Low and wide: a dark band at the foot, boards above, a front step under a small roof, thatch or tin, a kitchen of its own behind some."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); c, t = C[k % 9]; m = w // 2; tin = k % 3 != 0; rf = ("white_steel", "container_red", "verdigris")[k % 3] if tin else "thatch"
    b(0, y, 0, w - 1, y, d - 1, "old_concrete"); b(0, y + 1, 1, w - 1, y + 4, d - 1, c); b(0, y + 1, 1, w - 1, y + 1, d - 1, t); [b(u, y + 1, v, u, y + 4, v, t) for u in (0, w - 1) for v in (1, d - 1)]; b(1, y + 1, 2, w - 2, y + 4, d - 2, "air"); b(1, y, 2, w - 2, y, d - 2, ("red_brick_old", "polished_granite", "oak_planks")[k % 3])
    b(m, y + 1, 1, m, y + 3, 1, "air"); [(b(u, y + 2, 1, u, y + 3, 1, "cottage_window_lit" if (u + k) % 3 == 0 else "cottage_window"), b(u - 1, y + 2, 1, u - 1, y + 3, 1, t), b(u + 1, y + 2, 1, u + 1, y + 3, 1, t)) for u in (2, w - 3)]; [b(e, y + 2, d // 2 + 1, e, y + 3, d // 2 + 1, "cottage_window") for e in (0, w - 1)]; b(m, y + 1, d - 1, m, y + 3, d - 1, "air")
    if k % 2: [b(u, y + 5 + min(v + 1, d - v), v, u, y + 5 + min(v + 1, d - v), v, rf) for u in range(-1, w + 1) for v in range(-1, d + 1)]; [b(u, y + 5, v, u, y + 4 + min(v + 1, d - v), v, c) for u in (0, w - 1) for v in range(1, d)]; b(0, y + 5, 1, w - 1, y + 5, 1, c); b(0, y + 5, d - 1, w - 1, y + 5, d - 1, c)
    else: [b(q, y + 5 + q, q, w - 1 - q, y + 5 + q, d - 1 - q, rf) for q in range(-1, min(w, d) // 2 + 1) if q <= w - 1 - q and q <= d - 1 - q]; b(1, y + 5, 2, w - 2, y + 5, d - 2, "air")
    [b(u, y + 1, 0, u, y + 4, 0, t) for u in (m - 3, m + 3)]; b(m - 3, y + 4, -1, m + 3, y + 4, 0, rf); b(m - 1, y, -1, m + 1, y, -1, "old_concrete"); b(m + 2, y + 1, 0, m + 2, y + 1, 0, "spruce_planks"); b(1, y + 1, d - 3, 1, y + 1, d - 2, C[(k + 3) % 9][1] if "wool" in C[(k + 3) % 9][1] else "red_wool"); b(w - 2, y + 1, d - 2, w - 2, y + 1, d - 2, ("furnace", "crate", "barrel")[k % 3]); b(w - 2, y + 1, 2, w - 2, y + 2, 2, "bookshelf" if k % 4 == 0 else "crate" if k % 4 == 1 else "air"); b(m, y + 4, d // 2, m, y + 4, d // 2, "lamp")
    [b(u, y + 1, -1, u, y + 1, -1, ("poppy", "orchid", "sunflower", "lavender")[(k + u) % 4]) for u in (0, w - 1) if k % 3]
    return T(1, 3)
ins = [casita(*q, y, k) for k, (q, y) in enumerate(zip(spots, Y))]

# the store: everything on shelves up to the roof, a counter, a domino table outside with the last hand still on it
x, z = 72, 107; y = Y[4]; a.box(x, y + 7, z, x + 12, y + 8, z, "container_red") ; a.box(x + 2, y + 1, z + 5, x + 10, y + 1, z + 5, "dark_beam"); a.box(x + 5, y + 1, z + 5, x + 5, y + 1, z + 5, "air"); a.box(x + 2, y + 1, z + 8, x + 5, y + 3, z + 8, "bookshelf"); a.box(x + 8, y + 1, z + 8, x + 10, y + 3, z + 8, "crate"); a.box(x + 1, y + 1, z - 4, x + 1, y + 1, z - 4, "plaster_white"); [a.box(x + 1 + u, y + 1, z - 4 + v, x + 1 + u, y + 1, z - 4 + v, "oak_planks") for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1))]
# the park with its bandstand, benches and royal palms
x, z, y = 82, 84, park; a.cyl(x, y + 1, z, 4.4, y + 1, "polished_limestone"); [a.box(round(x + 4 * np.cos(t)), y + 2, round(z + 4 * np.sin(t)), round(x + 4 * np.cos(t)), y + 5, round(z + 4 * np.sin(t)), "plaster_white") for t in np.arange(8) * np.pi / 4 + 0.39]; a.cone(x, y + 6, z, 5.4, y + 10, "container_red", 0.6); a.box(x, y + 11, z, x, y + 11, z, "gold_block"); a.box(x, y + 5, z, x, y + 5, z, "lamp"); a.box(x + 4, y + 1, z - 1, x + 5, y + 1, z + 1, "path_stones")
for u, v in ((77, 75), (87, 75), (77, 92), (87, 92)): a.box(u, y, v, u, y, v, "grass_block"); a.palm(u, y + 1, v, 12, u + v)
[a.box(u, y + 1, v, u + 2, y + 1, v, "plaster_white") for u, v in ((80, 76), (80, 92))]; [a.box(76 + q, y + 1, v, 76 + q, y + 1, v, ("poppy", "orchid", "daisy")[q % 3]) for q in range(2, 11) for v in (74, 93) if a.v[76 + q, y + 1, v] == 1 and not a.v[76 + q, y, v] == 0]
# the church, blue and white, bell in a wall over the door
x, z, y = 100, 74, chy; b, T = front(a, x, z, 22, 16, "w"); a.room(x + 2, y, z + 5, x + 15, y + 8, z + 16, "plaster_white", "polished_granite"); a.gable(x + 2, y + 9, z + 5, x + 15, z + 16, "container_blue", "plaster_white", "x", 1, 1); a.box(x + 1, y, z + 3, x + 2, y + 12, z + 18, "plaster_white"); a.box(x + 1, y + 13, z + 6, x + 2, y + 16, z + 15, "plaster_white"); a.box(x + 1, y + 17, z + 8, x + 2, y + 19, z + 13, "plaster_white"); a.box(x + 1, y + 20, z + 10, x + 2, y + 23, z + 11, "container_blue"); a.box(x + 1, y + 1, z + 9, x + 2, y + 4, z + 12, "air"); [a.box(x + 1, y + 14, q, x + 2, y + 16, q + 1, "air") for q in (z + 8, z + 12)]; [a.box(x + 1, y + 15, q, x + 1, y + 16, q, "gold_block") for q in (z + 8, z + 13)]; a.walls(x + 1, y + 1, z + 3, x + 2, y + 1, z + 18, "container_blue"); a.box(x + 1, y + 1, z + 9, x + 2, y + 1, z + 12, "air")
[(a.box(u, y + 3, v, u + 1, y + 6, v, ("blue_glass", "yellow_glass", "red_glass")[u % 3])) for u in range(x + 5, x + 14, 4) for v in (z + 5, z + 16)]; [a.box(u, y + 1, v, u, y + 1, v + 2, "oak_planks") for u in range(x + 4, x + 12, 2) for v in (z + 6, z + 12)]; a.box(x + 13, y + 1, z + 9, x + 13, y + 1, z + 12, "polished_marble"); a.box(x + 14, y + 3, z + 10, x + 14, y + 6, z + 11, "gold_block"); a.box(x + 8, y + 8, z + 10, x + 8, y + 8, z + 11, "lantern")
# the field: red dirt, white lines, benches, a scoreboard that stopped at 7
x0, z0, y = 113, 144, S; q = np.minimum(X - x0, z0 - Z); ang = np.arctan2(z0 - Z, X - x0); rad = np.hypot(X - x0, Z - z0); fair = (X >= x0) & (Z <= z0) & (X < 151) & (Z > 106); fair &= g.H == S; inf = fair & (rad < 24); g.top(inf & ~((X > x0 + 3) & (X < x0 + 15) & (Z < z0 - 3) & (Z > z0 - 15)), "red_sand"); g.top(fair & ((X == x0) | (Z == z0)), "plaster_white")
[a.box(x0 + u, y, z0 - v, x0 + u + 1, y, z0 - v + 1, "plaster_white") for u, v in ((0, 1), (17, 1), (17, 18), (0, 18))]; a.cyl(x0 + 9, y + 0, z0 - 9, 2, y, "red_sand"); a.box(x0 + 9, y + 1, z0 - 9, x0 + 9, y + 1, z0 - 9, "plaster_white"); [a.box(x0 - 2, y + 1, z, x0 - 2, y + 4, z, "metal_grate") for z in range(z0 - 6, z0 + 3)]; [a.box(x, y + 1, z0 + 2, x, y + 4, z0 + 2, "metal_grate") for x in range(x0 - 2, x0 + 7)]
bx, bz = 138, 107; by = g.y(bx, bz); [a.box(bx + u, by + 1, bz, bx + u, by + 3, bz, "spruce_log") for u in (0, 11)]; a.box(bx - 1, by + 4, bz, bx + 12, by + 9, bz, "container_green"); [a.box(bx + u, by + 7, bz + 1, bx + u, by + 7, bz + 1, "yellow_wool") for u in range(0, 7)]; [a.box(bx + u, by + 5, bz + 1, bx + u, by + 5, bz + 1, "plaster_white") for u in range(0, 6)]
# coffee: rows on the slopes, a drying floor, the mill
row = (Z > 14) & (Z < 60) & (X > 60) & (X < 156) & g.town & ~g.taken & (g.edge > 14) & (Z.astype(int) % 4 == 0); g.top(row, "coarse_dirt"); g.taken |= (row | np.roll(row, 1, 1)) & (X > 60)
for u, v in zip(*np.nonzero(row)):
    if (u * 7 + v) % 11: a.box(u, g.H[u, v] + 1, v, u, g.H[u, v] + 1 + (u + v) % 2, v, "berry_bush" if (u * 3 + v) % 4 == 0 else "mangrove_leaves") if (u * 3 + v) % 4 else a.box(u, g.H[u, v] + 1, v, u, g.H[u, v] + 1, v, "berry_bush")
x, z, y = 24, 40, cof; a.box(x, y, z, x + 21, y, z + 19, "old_concrete"); [a.box(x + 1 + u * 5, y, z + 11, x + 4 + u * 5, y, z + 18, ("red_sand", "coarse_dirt", "roof_tile_brown", "red_sand")[u]) for u in range(4)]; a.room(x + 1, y, z + 1, x + 19, y + 6, z + 8, "container_green", "old_concrete"); a.gable(x + 1, y + 7, z + 1, x + 19, z + 8, "white_steel", "container_green", "x", 1, 1); a.box(x + 8, y + 1, z + 8, x + 11, y + 4, z + 8, "air"); a.cyl(x + 4, y + 1, z + 4, 1.6, y + 4, "copper_block"); a.box(x + 4, y + 5, z + 4, x + 4, y + 10, z + 4, "old_steel"); [a.box(x + 14 + u % 4, y + 1, z + 2 + u // 4 * 2, x + 14 + u % 4, y + 1 + u % 3 // 2, z + 2 + u // 4 * 2, "hay_bale" if u % 2 else "crate") for u in range(8)]; a.box(x + 10, y + 6, z + 4, x + 10, y + 6, z + 4, "lamp"); a.windows(x + 1, y + 2, z + 1, x + 19, y + 4, z + 1, "cottage_window", 1, 2, 3)
# the waterfall and its pool, a cave under it
top = S + 15; a.box(168, S - 4, fz - 7, 170, top, fz + 7, "mossy_stone"); a.box(168, S - 4, fz - 4, 179, S + 6, fz + 4, "stone"); a.box(169, S, fz - 3, 178, S + 5, fz + 3, "air"); a.box(169, S - 1, fz - 3, 178, S - 1, fz + 3, "gravel"); a.box(167, S - 3, fz - 1, 167, top + 1, fz + 1, "water"); a.box(167, top + 1, fz - 1, 178, top + 1, fz + 1, "water"); [a.box(u, top + 1, fz + s, u + 1, top + 1, fz + s, "mossy_stone") for u in range(168, 180) for s in (-2, 2)]; a.box(168, S, fz + 2, 169, S + 3, fz + 3, "air"); a.box(165, S - 1, fz + 2, 168, S - 1, fz + 4, "mossy_stone"); a.box(166, S, fz + 2, 168, S + 3, fz + 4, "air"); a.box(163, S - 1, fz + 4, 166, S - 1, fz + 9, "mossy_stone"); a.box(163, S, fz + 4, 166, S + 3, fz + 9, "air"); a.box(173, S + 5, fz, 173, S + 5, fz, "glow_moss"); a.box(170, S, fz - 3, 170, S, fz - 3, "glow_shroom")
# the bridge on the road, flowers under glass, plantains, pines above and flame trees below
yb = S + 1; zc = int(stream(97)); a.box(94, yb, zc - 5, 100, yb, zc + 5, "spruce_planks"); [a.box(e, yb + 1, v, e, yb + 1, v, "bamboo_log") for e in (94, 100) for v in range(zc - 5, zc + 6)]; a.box(95, S - 5, zc - 4, 99, S, zc - 4, "mossy_stone"); a.box(95, S - 5, zc + 4, 99, S, zc + 4, "mossy_stone")
fl = (X > 14) & (X < 88) & (Z > 134) & (Z < 154) & g.town & ~g.taken & (g.H == S); fk = ("tulip", "poppy", "lavender", "sunflower", "daisy", "orchid", "bluebell")
for u, v in zip(*np.nonzero(fl)):
    if v % 4: a.box(u, S + 1, v, u, S + 1, v, fk[v // 4 % 7])
g.taken |= fl
def wood(x, y, z, k):
    if y > S + 11: a.pine(x, y, z, 10 + k % 6)
    elif k % 4 == 0: a.tree(x, y, z, 1.0, "acacia_log", "crimson_leaves", k)
    elif k % 4 == 1: a.palm(x, y, z, 10 + k % 4, k)
    elif k % 4 == 2: a.box(x, y, z, x, y + 2, z, "bamboo_log"); [a.box(x + u, y + 3 - abs(u + v) // 2, z + v, x + u, y + 3 - abs(u + v) // 2, z + v, "bamboo_leaves") for u, v in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2))]
    else: a.tree(x, y, z, 0.8 + k % 3 / 6, "mangrove_log", "mangrove_leaves", k)
g.scatter(85, wood, gap=2); g.plants(0.14, ("tall_grass", "fern", "orchid", "daisy", "poppy", "wildflower"))
for x, z in ((66, 97), (92, 96), (110, 96), (134, 92), (44, 98), (95, 74), (88, 104), (30, 100), (102, 120)): y = g.y(x, z); a.lamp(x, y + 1, z, 4, "spruce_log") if a.v[x, y + 1, z] == 1 else None
rope_lights(a, (77, park + 8, 78), (88, park + 8, 90))

p.chest(a, 177, S, fz + 1, "settlement", "vault"); p.chest(a, 24 + 17, cof + 1, 40 + 6, "farm", "chest"); p.chest(a, 113, chy + 1, 80, "ruin_common", "chest"); p.chest(a, ins[4][0], Y[4] + 1, ins[4][1], "settlement", "chest"); p.chest(a, ins[11][0], Y[11] + 1, ins[11][1], "settlement", "crate")
p.pad(74, 26, y=113, at=(0, 6)); p.pad(48, 24, y=113, at=(-44, 0)); p.pad(48, 24, y=113, at=(44, 0))
a.homely("acacia")
