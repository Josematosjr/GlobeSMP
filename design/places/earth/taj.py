"""The Taj Mahal: white marble on its terrace, four towers leaning a little outwards, a long pool that still holds the picture of it."""
from kit import *

p = Place("earth_taj_mahal", "Taj Mahal", "earth", lat=27.1751, lon=78.0421, shift=(70, 40), r=132, kind="ruin",
          text="One half of the garden went wild. The marble never noticed.")
W, D, H, G = 160, 232, 84, 4
a = p.piece("tomb", W, H, D, sit="ground", y=-G, base="dirt")
a.either = True
V = p.num
r = rng("taj")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_ = noise2(W, D, 26, "t1"), noise2(W, D, 7, "t2")
cx, cz = 80, 58
M, I, C = "white_marble", "marble_inlay", "polished_marble"
RS, RC = "red_sandstone", "red_sandstone_bricks"
# ---- garden: a cross of paths and water, four quarters, the west side gone wild
gz0, gz1 = 104, 208
yard = (X >= 12) & (X <= 147) & (Z >= 12) & (Z <= 218)
a.v[:, G][yard] = V("grass_block")
wild = yard & (Z > gz0) & (X < cx - 10)


def paint(m, name, y=G): a.v[:, y][m] = V(name)


paint(yard & (Z <= gz0) & (Z >= 14), RS)
paint(yard & (np.abs(X - cx) < 13) & (Z > gz0), RS); paint(yard & (np.abs(Z - 156) < 9), RS); paint(yard & ((X < 17) | (X > 142) | (Z > 212)), RS)
for x in (cx - 40, cx + 40): paint(yard & (np.abs(X - x) < 1.6) & (Z > gz0), RS)
for z in (130, 182): paint(yard & (np.abs(Z - z) < 1.6), RS)
paint((np.abs(X - cx) < 5) & (Z > gz0 + 4) & (Z < 206), C); paint((np.abs(Z - 156) < 4) & (X > 22) & (X < 138), C)
pool = ((np.abs(X - cx) < 4) & (Z > gz0 + 5) & (Z < 205)) | ((np.abs(Z - 156) < 3) & (X > 23) & (X < 137))
paint(pool, "water"); paint(pool, C, G - 1)
sq = (np.abs(X - cx) < 11) & (np.abs(Z - 156) < 11)
a.v[:, G + 1][sq] = V(C); a.v[:, G + 1][(np.abs(X - cx) < 9) & (np.abs(Z - 156) < 9)] = V("water"); a.v[:, G][sq] = V(C)
for z in range(gz0 + 10, 206, 8):
    if abs(z - 156) > 13: a.box(cx, G + 1, z, cx, G + 1, z, "marble_pillar") if r.random() < 0.7 else None
for s in (-1, 1): a.box(cx + s * 11, G + 1, 154, cx + s * 12, G + 1, 158, RS); a.box(cx - 2, G + 1, 156 + s * 11, cx + 2, G + 1, 156 + s * 12, RS)
# cypresses in rows, those in the west overgrown or gone
for z in range(gz0 + 6, 208, 7):
    for x in (cx - 16, cx + 16, cx - 34, cx + 34):
        if abs(z - 156) < 12: continue
        if x < cx and r.random() < 0.45: continue
        h = int(r.integers(6, 10)); a.box(x, G + 1, z, x, G + 2, z, "cypress_log")
        for k in range(h): a.cyl(x, G + 2 + k, z, max(0.5, 1.9 - abs(k - 2) * 0.28), G + 2 + k, "cypress_leaves")
for k in range(60):
    x, z = int(r.integers(20, cx - 20)), int(r.integers(gz0 + 8, 206))
    if abs(z - 156) > 13 and a.v[x - 2:x + 3, G + 1:G + 5, z - 2:z + 3].max() < 2 and k < 34: a.tree(x, G + 1, z, 0.8 + r.random() * 0.8, "mangrove_log" if k % 4 == 0 else "oak_log", "oak_leaves", k)
q = r.random((W, D)); f = yard & (a.v[:, G] == V("grass_block")) & (a.v[:, G + 1] < 2)
a.v[:, G + 1][f & wild & (q < 0.4)] = V("tall_grass"); a.v[:, G + 1][f & wild & (q < 0.08)] = V("fern"); a.v[:, G + 1][f & ~wild & (q < 0.05)] = V("wildflower"); a.v[:, G + 1][f & ~wild & (q > 0.97)] = V("poppy")
# ---- outer wall with a great gate in the south
for x0, z0, x1, z1 in ((12, 12, 13, 218), (146, 12, 147, 218), (12, 217, 147, 218)): a.box(x0, G + 1, z0, x1, G + 6, z1, RC); a.box(x0, G + 7, z0, x1, G + 7, z1, RS)
for x, z in ((12, 218), (147, 218), (12, 104), (147, 104)):
    a.cyl(x, G, z, 4.4, G + 11, RC); a.cyl(x, G + 12, z, 5, G + 12, C); a.cyl(x, G + 13, z, 3.6, G + 16, "marble_pillar", inner=2.6); a.dome(x, G + 17, z, 4, M, 4.5)
gx, gz = cx, 214
a.box(gx - 17, G + 1, gz - 7, gx + 17, G + 21, gz + 6, RC); a.arch("z", gz - 7, 14, gx, G + 1, 5, rise=9); a.box(gx - 12, G + 1, gz - 3, gx + 12, G + 9, gz + 2, "air")
for s in (-7, 6):
    a.walls(gx - 8, G + 1, gz + s, gx + 8, G + 18, gz + s, I); a.arch("z", gz + s, 1, gx, G + 1, 5, rise=9)
    for q in (-13, 13): a.arch("z", gz + s, 1, gx + q, G + 3, 2, "marble_inlay", rise=3); a.arch("z", gz + s, 1, gx + q, G + 12, 2, "marble_inlay", rise=3)
for q in range(-15, 16, 3): a.box(gx + q, G + 22, gz - 6, gx + q, G + 23, gz - 6, RC); a.dome(gx + q, G + 24, gz - 6, 1.3, M, 1.6)
for x in (gx - 17, gx + 17):
    for z in (gz - 7, gz + 6): a.cyl(x, G + 1, z, 2.6, G + 24, RS); a.dome(x, G + 25, z, 3, M, 4)
# ---- terrace of marble
a.box(cx - 45, G + 1, cz - 45, cx + 45, G + 6, cz + 45, M); a.walls(cx - 46, G + 6, cz - 46, cx + 46, G + 6, cz + 46, C)
for x in range(cx - 42, cx + 43, 6):
    for z in (cz - 45, cz + 45): a.box(x - 1, G + 2, z, x + 1, G + 4, z, I)
for z in range(cz - 42, cz + 43, 6):
    for x in (cx - 45, cx + 45): a.box(x, G + 2, z - 1, x, G + 4, z + 1, I)
F = G + 6
a.walls(cx - 45, F + 1, cz - 45, cx + 45, F + 1, cz + 45, C)
for s in (-1, 1): a.box(cx + s * 9 - 3, F + 1, cz + 45, cx + s * 9 + 3, F + 1, cz + 45, "air"); a.flight(cx + s * 9, F, cz + 46, 0, 1, 6, C, 3, -1, G)
m = (np.abs(X - cx) < 44) & (np.abs(Z - cz) < 44) & (((X + Z) % 6 < 1) | ((X - Z) % 6 < 1)); a.v[:, F][m] = V(I)
# ---- the tomb: a square with cut corners, four great arches
R = 26
body = (np.maximum(np.abs(X - cx), np.abs(Z - cz)) <= R) & (np.abs(X - cx) + np.abs(Z - cz) <= R * 1.68)
for y in range(F + 1, F + 26): a.v[:, y][body] = V(M)
rimm = body & ~((np.maximum(np.abs(X - cx), np.abs(Z - cz)) <= R - 1) & (np.abs(X - cx) + np.abs(Z - cz) <= R * 1.68 - 1.4))
for y in (F + 26,): a.v[:, y][rimm] = V(C)
for y in (F + 1, F + 12, F + 24): a.v[:, y][rimm] = V(I)
for ax, s in (("z", 1), ("z", -1), ("x", 1), ("x", -1)):
    e = (cz if ax == "z" else cx) + s * R
    at = e - 6 if s > 0 else e
    if ax == "z":
        a.box(cx - 10, F + 1, e, cx + 10, F + 30, e - s * 2, M); a.walls(cx - 10, F + 1, e, cx + 10, F + 30, e, I); a.arch("z", at, 7, cx, F + 1, 7, rise=14); a.box(cx - 7, F + 1, e - s * 6, cx + 7, F + 20, e - s * 6, M)
        a.arch("z", min(e - s * 6, e - s * 6), 1, cx, F + 1, 2, rise=4); a.arch("z", e - s * 6, 1, cx, F + 11, 2, "marble_inlay", rise=3)
    else:
        a.box(e, F + 1, cz - 10, e - s * 2, F + 30, cz + 10, M); a.walls(e, F + 1, cz - 10, e, F + 30, cz + 10, I); a.arch("x", at, 7, cz, F + 1, 7, rise=14); a.box(e - s * 6, F + 1, cz - 7, e - s * 6, F + 20, cz + 7, M)
        a.arch("x", e - s * 6, 1, cz, F + 1, 2, rise=4); a.arch("x", e - s * 6, 1, cz, F + 11, 2, "marble_inlay", rise=3)
    for q in (-16, 16):  # two storeys of smaller arches beside them
        for y in (F + 2, F + 14):
            if ax == "z": a.box(cx + q - 3, y, e, cx + q + 3, y + 8, e - s, "air")
            else: a.box(e, y, cz + q - 3, e - s, y + 8, cz + q + 3, "air")
    for q in (-10, 10): (a.box(cx + q, F + 31, e, cx + q, F + 34, e, C) if ax == "z" else a.box(e, F + 31, cz + q, e, F + 34, cz + q, C))
# inside: an eight-sided hall under the dome, passages from each arch
a.cyl(cx, F + 1, cz, 13, F + 24, "air", squash=3); a.box(cx - 2, F + 1, cz - 21, cx + 2, F + 6, cz + 21, "air"); a.box(cx - 21, F + 1, cz - 2, cx + 21, F + 6, cz + 2, "air")
a.cyl(cx, F, cz, 13, F, C, squash=3); a.cyl(cx, F + 24, cz, 14, F + 27, M); a.dome(cx, F + 22, cz, 10, "air", 5)
for k in range(8): t = k * math.pi / 4 + 0.39; a.box(round(cx + math.cos(t) * 10), F + 1, round(cz + math.sin(t) * 10), round(cx + math.cos(t) * 10), F + 18, round(cz + math.sin(t) * 10), "marble_pillar")
a.walls(cx - 5, F + 1, cz - 5, cx + 5, F + 2, cz + 5, "gothic_tracery"); a.box(cx - 1, F + 1, cz + 5, cx + 1, F + 2, cz + 5, "air"); a.box(cx - 1, F + 1, cz - 2, cx + 1, F + 1, cz + 1, I)
for x in (-4, 4): a.box(cx + x, F + 1, cz - 4, cx + x, F + 1, cz - 4, "lantern"); a.box(cx + x, F + 1, cz + 4, cx + x, F + 1, cz + 4, "lantern")
# the great dome on its drum, four small ones around it
a.cyl(cx, F + 27, cz, 13, F + 34, M, inner=11); a.cyl(cx, F + 31, cz, 13.4, F + 32, I, inner=12)
for k in range(26):
    t = k / 25; q = 14.6 * math.cos(max(0, t - 0.16) / 0.84 * 1.5) ** 0.72 if t > 0.16 else 13.2 + t * 8.6
    a.cyl(cx, F + 35 + k, cz, max(0.7, q), F + 35 + k, M, inner=max(0.1, q - 1.6) if k < 21 else 0)
a.box(cx, F + 61, cz, cx, F + 67, cz, "gold_block"); a.box(cx - 1, F + 64, cz, cx + 1, F + 64, cz, "gold_block")
for u in (-17, 17):
    for v in (-17, 17):
        a.cyl(cx + u, F + 26, cz + v, 5, F + 27, C)
        for k in range(8): t = k * math.pi / 4; a.box(round(cx + u + math.cos(t) * 4), F + 28, round(cz + v + math.sin(t) * 4), round(cx + u + math.cos(t) * 4), F + 32, round(cz + v + math.sin(t) * 4), "marble_pillar")
        a.cyl(cx + u, F + 33, cz + v, 5.4, F + 33, C); a.dome(cx + u, F + 34, cz + v, 4.8, M, 6, 1.2); a.box(cx + u, F + 40, cz + v, cx + u, F + 42, cz + v, "gold_block")
# ---- four towers; you can climb the south-eastern one, the north-western one has lost its top
for k, (u, v) in enumerate(((-40, -40), (40, -40), (-40, 40), (40, 40))):
    x, z = cx + u, cz + v; top = (24, 46, 46, 46)[k]
    a.cyl(x, F + 1, z, 3.6, F + top, M, inner=2.3)
    for y in range(F + 15, F + top, 15): a.cyl(x, y, z, 4.8, y, C, inner=2.3)
    if k: 
        a.cyl(x, F + top, z, 4.8, F + top, C, inner=2.2)
        for q in range(8): t = q * math.pi / 4; a.box(round(x + math.cos(t) * 3), F + top + 1, round(z + math.sin(t) * 3), round(x + math.cos(t) * 3), F + top + 4, round(z + math.sin(t) * 3), "marble_pillar")
        a.cyl(x, F + top + 5, z, 3.8, F + top + 5, C); a.dome(x, F + top + 6, z, 3.4, M, 4.4); a.box(x, F + top + 11, z, x, F + top + 12, z, "gold_block")
    else: a.crumble(F + 22, 4, 4, 9, (slice(x - 5, x + 6), slice(F + 6, F + 40), slice(z - 5, z + 6)))
    d = -1 if v > 0 else 1
    a.box(x, F + 1, z + d * 3, x, F + 3, z + d * 4, "air")
    if k == 3:
        a.spiral(x, z, F, F + top, C, 1, M); a.box(x - 1, F + top + 1, z + 2, x + 1, F + top + 3, z + 3, "air")
a.rubble([M, C, "worn_marble"], 0.3, F + 1, 4, (cx - 44, cz - 44, cx - 28, cz - 28), 3)
# ---- the red halls left and right
for s in (-1, 1):
    hx = cx + s * 60; x0, x1 = hx - 7, hx + 7
    a.box(x0, G + 1, cz - 22, x1, G + 14, cz + 22, RC); a.box(x0 + 2, G + 1, cz - 20, x1 - 2, G + 11, cz + 20, "air"); f = x0 if s > 0 else x1
    for v, w, h in ((-15, 3, 5), (0, 5, 8), (15, 3, 5)):
        a.arch("x", f - (0 if s > 0 else 1), 2, cz + v, G + 1, w, rise=h - 2); a.cyl(hx, G + 15, cz + v, 5 + (v == 0) * 1.6, G + 15, RS); a.dome(hx, G + 16, cz + v, 5 + (v == 0) * 1.6, M, 6 + (v == 0) * 2, 1)
    a.walls(x0, G + 14, cz - 22, x1, G + 15, cz + 22, RS); a.box(x0 + 2, G, cz - 20, x1 - 2, G, cz + 20, RS)
    a.box(hx, G + 1, cz - 9, hx, G + 1, cz - 9, "lantern"); a.box(hx, G + 1, cz + 9, hx, G + 1, cz + 9, "lantern")
a.crumble(G + 13, 6, 6, 3, (slice(10, 32), slice(G + 5, G + 30), slice(cz + 4, cz + 26))); a.settle((slice(10, 32), slice(G, G + 30), slice(cz + 2, cz + 26))); a.rubble([RC, RS, M], 0.35, G + 1, 7, (12, cz + 6, 27, cz + 24), 3)
a.swap(M, "worn_marble", 0.22, 7, 2, rough=0.1); a.swap(RC, "mossy_bricks", 0.05, 6, 4, rough=0.1); a.swap(RS, "coarse_dirt", 0.05, 6, 5, (slice(None), slice(G, G + 1), slice(gz0, None)), rough=0.1); a.swap(RS, "moss_block", 0.1, 6, 6, (slice(0, cx), slice(G, G + 1), slice(gz0, None)), rough=0.1)
a.vines(0.025, 4, 7, (slice(0, cx - 20), slice(G + 1, G + 20), slice(None)))
a.sweep(G)
p.chest(a, cx, F + 1, cz - 4, "ancient", "vault"); p.chest(a, cx + 40, F + 47, cz + 38, "ancient", "chest"); p.chest(a, cx + 62, G + 1, cz - 17, "ruin_common", "crate")
p.pad(124, 44, flags="keep_plants")
