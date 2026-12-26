"""Rome: a great dome behind an oval of columns, a round castle on the river, a temple with a hole in its roof, a fountain as big as a palace,
broken columns in a sunken field, and between them warm crooked houses under umbrella pines."""
from town import *
from city import Ground, street_things

p = Place("earth_rome", "Rome", "earth", lat=41.9, lon=12.48, shift=(-330, -230), r=205, kind="city", loot="city", lights=30,
          text="Every road still leads here. It's just that nobody is on them.")
W, D, H, S = 336, 300, 104, 12
a = p.piece("city", W, H, D, sit="fixed", y=99 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "rome", edge=14)
X, Z, r = g.X, g.Z, rng("rome")
T, M, C, BR = "travertine", "white_marble", "marble_pillar", "ochre_bricks"
RIV = lambda z: 208 + 13 * np.sin((z - 40) / 46.0)
river = np.abs(X - RIV(Z)) < 11
quay = (np.abs(X - RIV(Z)) < 14) & ~river
OV = np.hypot((X - 116) / 30.0, (Z - 150) / 36.0)
forum = (X > 236) & (X < 312) & (Z > 218) & (Z < 282)
sq = [(np.abs(X - 256) < 13) & (np.abs(Z - 132) < 9), (np.abs(X - 288) < 13) & (np.abs(Z - 186) < 9), (np.abs(X - 286) < 12) & (np.abs(Z - 92) < 10)]
s0 = np.abs(Z - 150 - 5 * np.sin(np.maximum(0, X - 220) / 17)) < 3.4
road = (s0 & (X > 142)) | (np.abs(X - 256 - 4 * np.sin(Z / 22)) < 2.6) & (Z < 220) | (np.abs(X - 170 - 7 * np.sin(Z / 31)) < 2.4) | (np.abs(X - 92 - 5 * np.sin(Z / 27)) < 2.4) & (np.abs(Z - 150) > 48)
for z, k in ((62, 1), (212, 2), (258, 3), (104, 4)): road |= np.abs(Z - z - 5 * np.sin(X / 24 + k)) < 2.2
road |= (np.abs(X - 288 - 3 * np.sin(Z / 19)) < 2.4) & (Z > 60) & (Z < 212) | (np.abs(X - 40 - 4 * np.sin(Z / 25)) < 2.2) & (np.abs(Z - 150) > 48)
for m in sq: road |= m
road &= ~river & ~forum & (OV > 1.05) & ~((X < 90) & (np.abs(Z - 150) < 46))
g.streets(road, "path_stones", 1, "pavement")
g.taken |= river | quay | forum | (OV < 1.3) | (np.hypot(X - 176, Z - 150) < 26) | ((X < 90) & (np.abs(Z - 150) < 42))
g.lay(OV < 1.28, "pavement"); g.lay((OV < 1.0) & ((np.abs(np.arctan2(Z - 150, X - 116) * 8 / np.pi % 1 - 0.5) < 0.07) | (np.abs(OV - 0.55) < 0.03)), M)
# ---- the river between its walls
for y in range(S - 6, S + 1): a.v[:, y][(river | quay) & g.town] = V(T if y > S - 6 else "stone")
for y in range(S - 5, S + 1): a.v[:, y][river & g.town] = V("water" if y <= S - 2 else "air")
g.lay(river, "sand", S - 6); a.v[:, S + 1][quay & (np.abs(np.abs(X - RIV(Z)) - 11.5) < 0.6) & g.town & (Z.astype(int) % 9 < 7)] = V(T)
for z in range(26, D - 24, 22):          # stairs down to the water on both sides
    for s in (-1, 1):
        x = int(round(RIV(z) + s * 10.4))
        if g.town[x, z]:
            for k in range(3): a.box(x, S - 5, z + k, x, S - 2 + k, z + k, T); a.box(x, S - 1 + k, z + k, x, S + 3, z + k, "air")
            a.box(min(x, x + s * 2), S, z + 2, max(x, x + s * 2), S, z + 3, T); a.box(min(x, x + s * 2), S + 1, z + 1, max(x, x + s * 2), S + 3, z + 3, "air")
def bridge(z, wide, statues, stone):
    x0, x1 = int(RIV(z)) - 15, int(RIV(z)) + 15
    for x in range(x0, x1 + 1):
        t = abs(x - (x0 + x1) / 2) / 15; top = S + round(2.4 * (1 - t ** 2))
        a.box(x, S - 1 if t < 0.85 else S - 5, z - wide, x, top, z + wide, stone); a.box(x, top + 1, z - wide, x, top + 1, z - wide, stone); a.box(x, top + 1, z + wide, x, top + 1, z + wide, stone); a.box(x, top + 1, z - wide + 1, x, top + 4, z + wide - 1, "air")
        if statues and (x - x0) % 6 == 3: [(a.box(x, top + 1, e, x, top + 2, e, stone), a.box(x, top + 3, e, x, top + 4, e, M), a.box(x, top + 4, e - 1, x, top + 4, e + 1, M)) for e in (z - wide, z + wide)]
    for x in (x0 + 10, x1 - 10): a.box(x - 1, S - 6, z - wide, x + 1, S, z + wide, stone)
bridge(150, 4, True, T); bridge(int(62 + 5 * np.sin(208 / 24 + 1)), 3, False, BR); bridge(int(212 + 5 * np.sin(208 / 24 + 2)), 3, False, T)

# ---- the basilica: nave, front with giant columns, a dome you can climb
bx, bz, F = 46, 150, S + 3
a.box(18, S, 112, 86, S + 2, 188, T)
a.box(20, F, 134, 82, F + 24, 166, T); a.box(34, F, 116, 60, F + 24, 184, T)
a.box(22, F, 136, 80, F + 21, 164, "air"); a.box(36, F, 118, 58, F + 21, 182, "air"); a.box(20, F - 1, 134, 82, F - 1, 166, "polished_marble"); a.box(34, F - 1, 116, 60, F - 1, 184, "polished_marble")
for x in range(62, 80, 5):
    for z in (141, 159): a.cyl(x, F, z, 1.3, F + 20, C); a.box(x - 1, F + 20, z - 1, x + 1, F + 21, z + 1, "gold_block")
for x in range(24, 80, 4): a.box(x, F + 21, 140, x, F + 21, 160, "gold_block" if x % 8 else T)
a.windows(20, F + 13, 134, 82, F + 17, 166, "glass", 2, 4, 5, 5); a.windows(34, F + 13, 116, 60, F + 17, 184, "glass", 2, 4, 5, 5)
a.gable(60, F + 25, 134, 82, 166, "roof_slate", T, "x", 0, 1)
a.gable(34, F + 25, 116, 60, 184, "roof_slate", T, "z", 0, 1)
a.box(80, F, 118, 86, F + 26, 182, T); a.box(81, F, 120, 85, F + 18, 180, "air")                                    # the front
for z in range(122, 182, 7): a.box(86, F, z, 88, F + 20, z + 1, C); a.box(86, F + 21, z - 1, 88, F + 21, z + 2, M)
for z in range(126, 180, 7): a.box(86, F, z - 1, 86, F + 8, z + 1, "air"); a.box(86, F + 12, z - 1, 86, F + 17, z + 1, "glass")
a.box(79, F, 147, 82, F + 9, 153, "air"); a.box(86, F + 22, 118, 88, F + 23, 182, M); a.box(85, F + 27, 118, 86, F + 27, 182, T)
for z in range(120, 182, 6): a.box(86, F + 28, z, 86, F + 30, z, M); a.box(86, F + 30, z - 1, 86, F + 30, z + 1, M)
a.box(86, S, 118, 92, S + 2, 182, T)
for k in range(3): a.box(92 - k, S + 1 + k, 118, 92 - k + 2 - k, S + 1 + k, 182, "air") if k else None
a.flight(93, S + 2, 122, 1, 0, 2, T, 1, -1, S + 1) if False else [a.box(92, S + 1, 118, 94 - k, S + 1 + k, 182, T) for k in range(2)]
R = 15; a.cyl(bx, F + 22, bz, R + 1.5, F + 40, T, inner=R - 1); a.cyl(bx, F + 21, bz, R - 1, F + 40, "air")
for k in range(16):
    u, v = bx + (R + 1.6) * np.cos(k * np.pi / 8), bz + (R + 1.6) * np.sin(k * np.pi / 8); a.box(round(u), F + 26, round(v), round(u), F + 39, round(v), C)
    u, v = bx + R * np.cos((k + 0.5) * np.pi / 8), bz + R * np.sin((k + 0.5) * np.pi / 8); a.box(round(u) - 1, F + 29, round(v) - 1, round(u) + 1, F + 35, round(v) + 1, "glass")
a.cyl(bx, F + 22, bz, R - 1.6, F + 40, "air")
a.dome(bx, F + 41, bz, R + 1.5, "green_copper", 19, 1.8); a.cyl(bx, F + 41, bz, R + 2.4, F + 41, M, inner=R - 1); a.cyl(bx, F + 59, bz, 3, F + 65, M, inner=2); a.cone(bx, F + 66, bz, 3, F + 70, "green_copper"); a.box(bx, F + 70, bz, bx, F + 73, bz, "gold_block"); a.cyl(bx, F + 58, bz, 2, F + 61, "air")
for k in (0, 1): a.cyl(bx, F, bz, 4, F, M); a.box(bx - 1, F + 1, bz - 1, bx + 1, F + 1, bz + 1, "gold_block")
for q in ((-3, -3), (3, -3), (-3, 3), (3, 3)): a.box(bx + q[0], F + 1, bz + q[1], bx + q[0], F + 11, bz + q[1], "dark_beam")
a.box(bx - 4, F + 12, bz - 4, bx + 4, F + 12, bz + 4, "gold_block"); a.hip(bx - 4, F + 13, bz - 4, bx + 4, bz + 4, "dark_beam", 0, 2)
# a stair in the corner tower up to a gallery round the drum
a.room(26, F, 122, 34, F + 29, 130, T, None, T); a.box(27, F, 123, 33, F + 24, 129, "air"); a.box(27, F + 25, 123, 33, F + 25, 129, T); a.spiral(30, 126, F - 1, F + 25, T, 1, C, floors=(F + 25,)); a.box(34, F, 125, 36, F + 2, 127, "air"); a.box(34, F + 26, 125, 34, F + 28, 127, "air"); a.box(34, F + 25, 124, 58, F + 25, 128, T)
a.box(35, F + 26, 122, 58, F + 34, 130, "air"); a.walls(34, F + 26, 121, 58, F + 26, 131, T); a.box(34, F + 26, 123, 34, F + 28, 129, "air"); a.box(44, F + 25, 126, 48, F + 25, 139, T); a.box(45, F + 26, 128, 47, F + 28, 139, "air"); a.cyl(bx, F + 25, bz, R, F + 25, T, inner=R - 3); a.cyl(bx, F + 26, bz, R - 3, F + 26, "black_iron", inner=R - 4); a.box(45, F + 26, 134, 47, F + 28, 138, "air")
# ---- the oval: columns two deep, statues above, an obelisk
for q in range(0, 360, 5):
    t = np.radians(q)
    if abs(np.cos(t)) > 0.86: continue
    for k in (1.06, 1.2):
        u, v = 116 + 30 * k * np.cos(t), 150 + 36 * k * np.sin(t); a.box(round(u), S + 1, round(v), round(u), S + 9, round(v), C)
ring = (OV > 1.03) & (OV < 1.25) & (np.abs(X - 116) / 30 < 0.95); a.v[:, S + 10][ring] = V(T); a.v[:, S + 11][ring & (OV < 1.21)] = V(T); a.v[:, S + 12][ring & (OV < 1.07) & ((X + Z).astype(int) % 5 == 0)] = V(M)
a.box(114, S + 1, 148, 118, S + 3, 152, T); a.box(115, S + 4, 149, 117, S + 20, 151, "polished_granite"); a.box(116, S + 21, 150, 116, S + 24, 150, "polished_granite"); a.box(116, S + 25, 150, 116, S + 25, 150, "gold_block"); fountain(a, 116, S + 1, 132, 4, T); fountain(a, 116, S + 1, 168, 4, T)

# ---- the round castle by the river
cx, cz = 176, 150
a.walls(cx - 23, S + 1, cz - 23, cx + 21, S + 7, cz + 23, BR, 2); [a.cyl(cx + q[0], S + 1, cz + q[1], 4.5, S + 10, BR) for q in ((-22, -22), (20, -22), (-22, 22), (20, 22))]
a.box(cx - 23, S + 1, cz - 2, cx - 21, S + 5, cz + 2, "air"); a.box(cx + 19, S + 1, cz - 2, cx + 23, S + 5, cz + 2, "air"); g.lay((np.abs(X - cx) < 21) & (np.abs(Z - cz) < 21), "pavement")
a.cyl(cx, S + 1, cz, 17, S + 24, BR); a.cyl(cx, S + 25, cz, 18, S + 26, T); a.cyl(cx, S + 27, cz, 18, S + 27, BR, inner=17); a.cyl(cx, S + 1, cz, 14, S + 9, "air"); a.cyl(cx, S + 11, cz, 14, S + 23, "air"); a.cyl(cx, S + 10, cz, 14, S + 10, "stone_bricks")
for k in range(0, 360, 15): u, v = cx + 17.4 * np.cos(np.radians(k)), cz + 17.4 * np.sin(np.radians(k)); a.box(round(u), S + 28, round(v), round(u), S + 28, round(v), BR)
a.box(cx - 18, S + 1, cz - 1, cx - 13, S + 4, cz + 1, "air"); a.box(cx + 13, S + 1, cz - 1, cx + 18, S + 4, cz + 1, "air")
a.spiral(cx, cz, S, S + 26, "stone_bricks", 2, T, floors=(S + 10, S + 26)); a.room(cx - 8, S + 26, cz - 12, cx + 8, S + 35, cz - 5, BR, None, T); a.windows(cx - 8, S + 29, cz - 12, cx + 8, S + 32, cz - 5, "glass", 2, 2, 3); a.box(cx - 1, S + 27, cz - 5, cx + 1, S + 29, cz - 5, "air")
a.box(cx, S + 36, cz - 9, cx, S + 38, cz - 9, T); a.box(cx, S + 39, cz - 9, cx, S + 42, cz - 9, "green_copper"); [a.line((cx, S + 41, cz - 9), (cx + s * 5, S + 45, cz - 9), "green_copper", 0.8) for s in (-1, 1)]; a.box(cx, S + 43, cz - 9, cx, S + 43, cz - 9, "gold_block")

# ---- the temple with the open eye
ox, oz = 256, 104
a.cyl(ox, S, oz, 17, S, T); a.cyl(ox, S + 1, oz, 16.4, S + 15, BR, inner=13.6); a.cyl(ox, S + 1, oz, 13.6, S + 15, "air"); a.cyl(ox, S, oz, 13.6, S, "polished_marble"); a.dome(ox, S + 16, oz, 16, "worn_travertine", 12, 1.9); a.cyl(ox, S + 16, oz, 16.8, S + 17, T, inner=14); a.cyl(ox, S + 24, oz, 2.7, S + 30, "air")
g.lay(np.hypot(X - ox, Z - oz) < 3, "polished_granite"); g.lay((np.hypot(X - ox, Z - oz) < 13) & ((X.astype(int) + 2) % 6 < 2) & ((Z.astype(int) + 2) % 6 < 2), "polished_granite")
a.box(ox - 12, S, oz + 13, ox + 12, S, oz + 26, T); a.box(ox - 12, S + 12, oz + 13, ox + 12, S + 13, oz + 26, T); a.box(ox - 11, S + 1, oz + 13, ox + 11, S + 11, oz + 26, "air"); a.box(ox - 2, S + 1, oz + 11, ox + 2, S + 8, oz + 17, "air"); a.gable(ox - 12, S + 14, oz + 14, ox + 12, oz + 26, T, T, "z", 0, 1)
for x in range(ox - 11, ox + 12, 3):
    for z in (oz + 25, oz + 20):
        if abs(x - ox) > 3 or z > oz + 21: a.cyl(x, S + 1, z, 0.9, S + 11, "polished_granite")
for k in range(8): t = np.radians(k * 45 + 22.5); a.box(round(ox + 12.4 * np.cos(t)), S + 1, round(oz + 12.4 * np.sin(t)), round(ox + 12.4 * np.cos(t)), S + 1, round(oz + 12.4 * np.sin(t)), M); a.box(round(ox + 12.4 * np.cos(t)), S + 2, round(oz + 12.4 * np.sin(t)), round(ox + 12.4 * np.cos(t)), S + 4, round(oz + 12.4 * np.sin(t)), M)
g.take(ox - 18, oz - 18, 36, 48)

# ---- the fountain that is a palace
fx, fz = 288, 196
a.box(fx - 17, S + 1, fz, fx + 17, S + 21, fz + 14, "plaster_cream"); a.windows(fx - 17, S + 4, fz, fx + 17, S + 19, fz + 14, "cottage_window", 1, 3, 3, 2); a.hip(fx - 17, S + 22, fz, fx + 17, fz + 14, "roof_tile_red", 1, 1)
for x in (-7, -4, 4, 7): a.cyl(fx + x, S + 4, fz - 1, 0.8, S + 20, C)
a.box(fx - 9, S + 21, fz - 2, fx + 9, S + 23, fz, T); a.box(fx - 5, S + 24, fz - 1, fx + 5, S + 27, fz + 1, T); a.arch("z", fz - 1, 4, fx, S + 4, 2, "air") if False else a.box(fx - 2, S + 6, fz, fx + 2, S + 16, fz + 3, "air"); a.box(fx, S + 6, fz + 1, fx, S + 7, fz + 1, M); a.box(fx - 1, S + 8, fz + 1, fx, S + 10, fz + 1, M); a.box(fx + 1, S + 9, fz, fx + 1, S + 10, fz, M); a.box(fx, S + 11, fz + 1, fx, S + 12, fz + 1, M); a.box(fx - 2, S + 6, fz, fx - 2, S + 13, fz, "green_copper")
a.box(fx - 13, S - 1, fz - 11, fx + 13, S - 1, fz - 1, "azure_lamp"); a.box(fx - 13, S, fz - 11, fx + 13, S, fz - 1, "water"); a.walls(fx - 14, S, fz - 12, fx + 14, S + 1, fz - 1, T)
for k in range(60):
    x, z = int(r.integers(-11, 12)), int(r.integers(0, 5)); a.box(fx + x, S, fz - 1 - z, fx + x, S + 5 - z - int(r.integers(0, 2)), fz - 1 - z, "limestone" if k % 3 else M)
for x in (-6, -2, 2, 6): a.box(fx + x, S + 1, fz - 6, fx + x, S + 3, fz - 6, "water")
a.box(fx - 13, S, fz - 11, fx - 13, S, fz - 11, T); g.take(fx - 18, fz - 14, 37, 30)

# ---- steps up to the church with two towers
hx, hz, UP = 286, 24, 12
hill = (np.abs(X - hx) < 26 - np.maximum(0, 0)) & (Z < 52) & g.town
for y in range(S + 1, S + UP + 1): a.v[:, y][hill & (Z < 52 - 0.0 * y)] = V("stone" if y < S + UP else "pavement")
a.walls(hx - 26, S + 1, 12, hx + 26, S + UP + 1, 51, T); a.box(hx - 25, S + UP + 1, 12, hx + 25, S + UP + 6, 50, "air")
for k in range(UP):
    w = 9 + (4 if k < 5 else 0) + (k % 6 == 5); a.box(hx - w, S + 1, 52, hx + w, S + UP - k, 52 + k * 2 + 1, T); a.box(hx - w + 1, S + UP + 1 - k, 51, hx + w - 1, S + UP + 5, 52 + k * 2 + 1, "air") if k == 0 else None
for k in range(UP):
    for s in (-1, 1):
        if k % 3 == 1: w = 9 + (4 if k < 5 else 0); a.box(hx + s * w, S + UP - k + 1, 52 + k * 2, hx + s * w, S + UP - k + 1, 53 + k * 2, "azalea_bush" if "azalea_bush" in [] else "cherry_leaves")
a.box(hx - 8, S + UP + 1, 14, hx + 8, S + UP + 16, 34, "plaster_ochre"); a.box(hx - 7, S + UP + 1, 15, hx + 7, S + UP + 14, 33, "air"); a.gable(hx - 8, S + UP + 17, 14, hx + 8, 34, "roof_tile_red", "plaster_ochre", "z", 1, 1)
for s in (-1, 1): tower_house(a, hx + s * 8 - 3, S + UP + 1, 32, 7, 26, "plaster_ochre", "roof_slate", T)
a.box(hx - 1, S + UP + 1, 33, hx + 1, S + UP + 4, 39, "air"); a.box(hx - 2, S + UP + 8, 34, hx + 2, S + UP + 11, 34, "glass"); a.box(hx, S + UP + 1, 44, hx, S + UP + 13, 44, "polished_granite"); a.box(hx, S + UP + 14, 44, hx, S + UP + 14, 44, "gold_block"); [a.box(hx + s * 4, S + UP + 1, z, hx + s * 5, S + UP + 1, z, "dark_beam") for z in range(17, 30, 3) for s in (-1, 1)]
boat(a, hx - 4, S + 1, 84, 8, "x", "limestone"); g.take(hx - 27, 8, 54, 72)

# ---- the old field: everything that fell stayed where it was
for y, m in ((S, forum), (S - 1, forum & (np.minimum(np.minimum(X - 236, 312 - X), np.minimum(Z - 218, 282 - Z)) > 3))): a.v[:, y][m & g.town] = 1 if y == S else V("air")
g.lay(forum, "grass_block", S - 2); g.lay(forum & (noise2(W, D, 7, "fo") > 0.5), "path_stones", S - 2); g.lay(forum & (np.minimum(np.minimum(X - 236, 312 - X), np.minimum(Z - 218, 282 - Z)) <= 3), "path_stones", S - 1)
g.lay(forum & (np.abs(Z - 250 - 3 * np.sin(X / 9)) < 3), "stone_bricks", S - 2)
Q = S - 1
def ruin_temple(x, z, w, d, h, seed):
    s = rng("rt", seed); a.box(x, Q, z, x + w, Q + 1, z + d, T); a.box(x + w // 2 - 2, Q, z + d + 1, x + w // 2 + 2, Q, z + d + 1, T)
    for u in range(x + 1, x + w, 4):
        for v in range(z + 1, z + d, 4):
            if u not in (x + 1, x + 1 + 4 * ((w - 2) // 4)) and v not in (z + 1, z + 1 + 4 * ((d - 2) // 4)): continue
            k = h if s.random() < 0.55 else int(s.integers(0, h)); a.cyl(u, Q + 2, v, 0.9, Q + 2 + k, C); (a.box(u - 1, Q + 3 + k, v - 1, u + 1, Q + 3 + k, v + 1, M) if k == h else None)
    a.box(x + 1, Q + h + 4, z + d - 2, x + w - 6, Q + h + 5, z + d, T)
ruin_temple(242, 224, 21, 14, 11, 1); ruin_temple(286, 226, 14, 14, 13, 2); ruin_temple(284, 262, 18, 13, 8, 3)
a.box(264, Q, 244, 270, Q + 15, 257, M); a.box(263, Q + 12, 243, 271, Q + 12, 258, T); a.arch("x", 264, 7, 250, Q, 3, "air", 3); a.box(263, Q + 16, 243, 271, Q + 16, 258, T); [a.cyl(q, Q, v, 0.8, Q + 11, C) for q in (263, 271) for v in (244, 257)]   # the arch over the old road
for k in range(16): x, z = int(r.integers(240, 306)), int(r.integers(222, 278)); (a.line((x, Q, z), (x + int(r.integers(-6, 7)), Q, z + int(r.integers(-6, 7))), C, 0.7) if (a.v[x - 3:x + 4, Q, z - 3:z + 4] < 2).all() else None)
a.box(245, Q, 262, 262, Q + 4, 276, BR); a.box(246, Q, 263, 261, Q + 4, 275, "air"); a.crumble(Q + 2, 3, 5, 5, (slice(244, 264), slice(Q, Q + 5), slice(261, 278))); a.box(252, Q, 262, 254, Q + 3, 262, "air")
a.box(274, S - 1, 217, 276, S - 1, 220, T); a.box(274, S, 216, 276, S, 217, T)

# ---- the houses
WALL = ("plaster_ochre", "plaster_rose", "plaster_cream", "ochre_bricks", "plaster_ochre", "sandstone", "red_brick_old")
def home(x, z, w, d, f, k):
    s = rng("home", k); house(a, x, S + 1, z, w, d, int(s.integers(2, 5)), WALL[int(s.integers(0, 7))], "roof_tile_red" if s.random() < 0.8 else "roof_tile_brown", k, f, 0.12, None, T, "hip" if s.random() < 0.55 else "gable", trim=T if s.random() < 0.5 else None)
    if s.random() < 0.3 and w > 9 and d > 9: u, v = (x + w // 2, z - 1 if f == "n" else z + d) if f in "ns" else (x - 1 if f == "w" else x + w, z + d // 2); a.box(u - (f in "ns"), S + 4, v - (f in "we"), u + (f in "ns"), S + 4, v + (f in "we"), ("awning_red", "awning_blue")[k % 2])
n = g.lots(7000, 105, (9, 17), (9, 16), home, gap=0)
print("   ", n, "houses")
for k in range(9): (lambda q: stall(a, 249 + k % 3 * 6, S + 1, 137 + k // 3 * 4, ("awning_red", "awning_blue")[k % 2]) if k < 4 else None)(0)
for k in range(150):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if g.free(x - 2, z - 2, 5, 5) or (forum[x, z] and k % 3 == 0 and (a.v[x - 2:x + 3, Q:Q + 9, z - 2:z + 3] < 2).all() and a.v[x, Q - 1, z] > 1):
        y = Q if forum[x, z] else S + 1
        if k % 3: a.cypress(x, y, z, int(r.integers(9, 16)))
        else: h = int(r.integers(8, 13)); a.box(x, y, z, x, y + h, z, "spruce_log"); a.cyl(x, y + h, z, 4.2, y + h + 1, "spruce_leaves"); a.cyl(x, y + h + 2, z, 2.6, y + h + 2, "spruce_leaves")
        g.take(x - 1, z - 1, 3, 3, 0)
street_things(a, S, g.road & (np.abs(Z - 150) < 9), g.walk, 3, 7, 34, 20)
a.swap("path_stones", "grass_block", 0.12, 7, 3); a.swap("pavement", "mossy_pavement", 0.25, 6, 4); a.swap(T, "worn_travertine", 0.3, 5, 8); a.vines(0.005, 5, 7); a.grow(0.02, 6)
a.spiral(30, 126, F - 1, F + 25, T, 1, C, floors=(F + 25,)); a.spiral(cx, cz, S, S + 26, "stone_bricks", 2, T, floors=(S + 10, S + 26))

p.chest(a, bx + 1, F + 1, bz - 3, "ancient", "vault"); p.chest(a, bx, F + 26, bz - 13, "ancient", "chest"); p.chest(a, cx + 5, S + 27, cz - 10, "ancient", "chest"); p.chest(a, ox, S + 1, oz - 12, "ancient", "crate"); p.chest(a, hx, S + UP + 1, 16, "city", "crate"); p.chest(a, 247, Q, 274, "ancient", "crate")
p.pad(165, 40, y=99, at=(0, 0))
