"""Hagia Sophia: rose walls under a heap of domes, four minarets, a gold-lined hall, and an old cistern full of columns beneath the garden."""
from kit import *

p = Place("earth_hagia_sophia", "Hagia Sophia", "earth", lat=41.0086, lon=28.98, shift=(0, -112), r=112, kind="ruin",
          text="A church, a mosque, a museum, a mosque. Now it belongs to the pigeons and the light.")
W, D, H, G = 196, 178, 92, 12
a = p.piece("great house", W, H, D, sit="ground", y=-G, base="dirt")
a.either = True
V = p.num
r = rng("hagia")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_ = noise2(W, D, 28, "h1"), noise2(W, D, 8, "h2")
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 18
yard = edge > 5
a.v[:, G][yard] = np.where(n1 > 0.5, V("grass_block"), V("savanna_grass"))[yard]
F = G + 1
R, B, L, S, M = "plaster_rose", "red_brick_old", "roof_slate", "marble_pillar", "polished_marble"
cx, cz = 112, 78
# ---- paving round it and the forecourt
a.v[:, G][yard & (np.abs(X - cx) < 58) & (np.abs(Z - cz) < 48)] = V("path_stones")
a.v[:, G][yard & (X > 14) & (X < 60) & (np.abs(Z - cz) < 34)] = V("travertine")
a.cyl(34, G, cz, 8, G, M); a.cyl(34, F, cz, 8, F, M, inner=6.6); a.cyl(34, G, cz, 6.6, G, "water"); a.cyl(34, G - 1, cz, 7, G - 1, M); a.cyl(34, G, cz, 1.6, F + 2, M); a.cyl(34, F + 3, cz, 3, F + 3, M)
for t in range(8): an = t * math.pi / 4; x, z = round(34 + math.cos(an) * 11), round(cz + math.sin(an) * 11); a.box(x, F, z, x, F + 6, z, S) if t != 3 else a.box(x, F, z, x, F + 2, z, S)
# ---- the lower body: aisles and galleries on two floors
x0, x1, z0, z1 = cx - 42, cx + 40, cz - 35, cz + 35
a.room(x0, F, z0, x1, F + 23, z1, R, M, L); a.walls(x0, F + 11, z0, x1, F + 11, z1, B); a.walls(x0, F + 23, z0, x1, F + 23, z1, B)
a.box(x0 + 1, F + 11, z0 + 1, x1 - 1, F + 11, z1 - 1, M)                       # gallery floor
a.room(x0 - 9, F, z0 + 6, x0, F + 13, z1 - 6, R, M, L); a.walls(x0 - 9, F + 13, z0 + 6, x0, F + 13, z1 - 6, B)
for z in range(z0 + 5, z1 - 3, 6):
    for y in (F + 4, F + 15):
        for x in (x0, x1): a.box(x, y, z, x, y + 3, z + 1, "glass"); a.box(x, y + 4, z, x, y + 4, z + 1, B)
for x in range(x0 + 5, x1 - 3, 6):
    for y in (F + 4, F + 15):
        for z in (z0, z1): a.box(x, y, z, x + 1, y + 3, z, "glass"); a.box(x, y + 4, z, x + 1, y + 4, z, B)
# ---- the nave and the great cube over the crossing
NW = 16
a.box(x0 + 2, F + 23, cz - NW - 2, x1 - 2, F + 30, cz + NW + 2, R)
a.box(cx - 19, F + 23, cz - 19, cx + 19, F + 42, cz + 19, R); a.walls(cx - 19, F + 41, cz - 19, cx + 19, F + 42, cz + 19, B)
for u in (-1, 1):                                                               # buttress towers
    for w in (-1, 1): a.box(cx + u * 14, F, cz + w * 25, cx + u * 21, F + 36, cz + w * 38, R); a.box(cx + u * 14, F + 37, cz + w * 25, cx + u * 21, F + 37, cz + w * 38, L); a.box(cx + u * 15, F + 38, cz + w * 27, cx + u * 20, F + 38, cz + w * 36, L)
for u in (-1, 1): a.dome(cx + u * 18, F + 29, cz, 18.5, L, 14.5); a.dome(cx + u * 34, F + 22, cz - 10, 8, L, 8); a.dome(cx + u * 34, F + 22, cz + 10, 8, L, 8)
for u in (-1, 1):                                                               # the big arches on both sides
    for k in range(-17, 18): y = F + 23 + int(math.sqrt(max(0, 17.5 ** 2 - k * k))); a.box(cx + k, y - 1, cz + u * 19, cx + k, y, cz + u * 19, B)
a.cyl(cx, F + 43, cz, 18.6, F + 46, R); a.cyl(cx, F + 47, cz, 19, F + 47, B); a.dome(cx, F + 47, cz, 18, L, 12.5)
a.box(cx, F + 60, cz, cx, F + 64, cz, "gold_block"); a.box(cx - 1, F + 65, cz, cx - 1, F + 66, cz, "gold_block"); a.box(cx + 1, F + 65, cz, cx + 1, F + 66, cz, "gold_block")
# inside
IN = "ochre_bricks"
a.box(x0 + 5, F, cz - NW, x1 - 5, F + 27, cz + NW, "air")
for u in (-1, 1): a.dome(cx + u * 17, F + 27, cz, 16.8, IN, 14); a.dome(cx + u * 17, F + 26, cz, 15.6, "air", 13.4)
a.box(cx - 16, F, cz - 16, cx + 16, F + 41, cz + 16, "air")
a.cyl(cx, F + 41, cz, 16.6, F + 46, IN); a.dome(cx, F + 46, cz, 17, IN, 11.8); a.cyl(cx, F + 40, cz, 15.6, F + 46, "air"); a.dome(cx, F + 46, cz, 15.8, "air", 10.6)
for k in range(24):
    an = k * math.pi / 12
    for q in (16, 17, 18, 19): x, z = round(cx + math.cos(an) * q), round(cz + math.sin(an) * q); a.box(x, F + 44, z, x, F + 45, z, "glass" if q == 17 else "air")
for k in range(12): an = k * math.pi / 6; a.curve(lambda t, an=an: (cx + math.cos(an) * 15.4 * math.cos(t * 1.4), F + 46 + 10.6 * math.sin(t * 1.4), cz + math.sin(an) * 15.4 * math.cos(t * 1.4)), "gold_block", 30, 0.5)
for u in (-1, 1):                                                               # pendentives in the corners
    for w in (-1, 1):
        for k in range(14): a.box(cx + u * 16, F + 27 + k, cz + w * 16, cx + u * (16 - k // 2), F + 27 + k, cz + w * (16 - (k - k // 2) // 2), IN)
        a.box(cx + u * 16, F, cz + w * 16, cx + u * 21, F + 30, cz + w * 21, "grey_ashlar")   # the four piers
        for y in (F + 8, F + 18): a.walls(min(cx + u * 16, cx + u * 21), y, min(cz + w * 16, cz + w * 21), max(cx + u * 16, cx + u * 21), y, max(cz + w * 16, cz + w * 21), "gold_block")
for w in (-1, 1):                                                               # columns and arches to the aisles, windows above
    z = cz + w * 17
    a.box(cx - 15, F, z, cx + 15, F + 41, z, IN)
    for x in range(-13, 14, 5):
        a.box(cx + x, F, z, cx + x + 3 if x < 12 else cx + x, F + 7, z, "air"); a.box(cx + x - 1, F, z, cx + x - 1, F + 8, z, "verdigris"); a.box(cx + x - 1, F + 9, z, cx + x - 1, F + 9, z, "gold_block")
        a.box(cx + x, F + 12, z, cx + x + 2, F + 17, z, "air"); a.box(cx + x, F + 12, z, cx + x + 2, F + 12, z, "gothic_tracery"); a.box(cx + x - 1, F + 12, z, cx + x - 1, F + 18, z, S)
    for y, n in ((F + 25, 7), (F + 32, 5)):
        for k in range(n): x = cx - (n - 1) * 2 + k * 4; a.box(x, y, z, x + 1, y + 4, cz + w * 19, "glass"); a.box(x, y, z + w, x + 1, y + 4, cz + w * 19, "air"); a.box(x, y, z, x + 1, y + 4, z, "glass")
    a.box(cx - 15, F + 11, cz + w * 18, cx + 15, F + 11, cz + w * 34, M)
for u, cxx in ((1, x1), (-1, x0)):
    for z in (-7, -2, 3): a.box(cxx - 5 * (u > 0), F + 5, cz + z, cxx + 5 * (u < 0), F + 10, cz + z + 2, "air"); a.box(cxx, F + 5, cz + z, cxx, F + 10, cz + z + 2, "glass")
# gates: outer hall, nine doors, the middle one tall
for z in range(-24, 25, 8):
    w0 = 2 if z == 0 else 1; h = 8 if z == 0 else 4
    for x in (x0 - 9, x0, x0 + 1): a.box(x, F, cz + z - w0, x, F + h, cz + z + w0, "air")
a.box(x0 + 1, F, cz - 3, x0 + 6, F + 8, cz + 3, "air")
a.box(cx - 2, F, z0, cx + 2, F + 4, z0, "air"); a.box(cx - 2, F, z1, cx + 2, F + 4, z1, "air")
# ramps up to the galleries, hanging lamps, two marble urns, round shields
for w in (-1, 1): a.flight(x0 + 4, F, cz + w * 30, 1, 0, 11, "grey_ashlar", 1); a.box(x0 + 5, F + 11, cz + w * 30 - 1, x0 + 13, F + 11, cz + w * 30 + 1, "air"); a.flight(x0 + 4, F, cz + w * 30, 1, 0, 12, "grey_ashlar", 1)
for u in range(-12, 13, 8):
    for w in range(-12, 13, 8): a.box(cx + u, F + 7, cz + w, cx + u, F + 7, cz + w, "lantern") if r.random() < 0.7 else None
for u in (-1, 1):
    for w in (-1, 1): a.cyl(cx + u * 18, F + 22, cz + w * 15, 0.5, F + 22, "gold_block"); a.box(cx + u * 17, F + 20, cz + w * 15, cx + u * 20, F + 24, cz + w * 15, "black_wool"); a.box(cx + u * 18, F + 22, cz + w * 15, cx + u * 19, F + 22, cz + w * 15, "gold_block")
a.box(x1 - 9, F, cz - 5, x1 - 6, F + 1, cz + 5, M); a.box(x1 - 8, F + 2, cz + 5, x1 - 7, F + 6, cz + 6, S); a.flight(x1 - 13, F, cz + 5, 1, 0, 5, M)
for z in (-9, 9): a.dome(x0 + 12, F, cz + z, 1.9, "white_marble", 2.8)
for k in range(-14, 15, 7):
    for w in (-1, 1): a.box(cx + k, F + 24, cz + w * 16, cx + k, F + 24, cz + w * 16, "lamp")
for k in range(16): an = k * math.pi / 8; a.box(round(cx + math.cos(an) * 15.6), F + 43, round(cz + math.sin(an) * 15.6), round(cx + math.cos(an) * 15.6), F + 43, round(cz + math.sin(an) * 15.6), "lantern") if k % 2 else None
# ---- minarets, one of brick, one broken, one to climb
for i, (u, w) in enumerate(((-1, -1), (-1, 1), (1, -1), (1, 1))):
    x, z = cx + (-48 if u < 0 else 46), cz + w * 41; mat = B if i == 3 else "limestone_block"; tall = (70, 70, 66, 34)[i]
    a.box(x - 4, G, z - 4, x + 4, F + 13, z + 4, mat); a.cyl(x, F + 14, z, 3.5, F + tall - 14, mat)
    if i == 3: a.crumble(F + 24, 4, 4, 3, (slice(x - 5, x + 6), slice(F + 10, None), slice(z - 5, z + 6))); a.rubble([B, "cobblestone"], 0.3, F, 5, (x - 8, z + 5, x + 9, z + 11), 3); continue
    for y in (F + 34, F + 50): a.cyl(x, y, z, 5, y, M); a.cyl(x, y + 1, z, 5.4, y + 1, "gothic_tracery", inner=4.6); a.cyl(x, y - 1, z, 4.3, y - 1, mat)
    a.cone(x, F + tall - 13, z, 4.2, F + tall, "roof_slate", 0.3); a.box(x, F + tall, z, x, F + tall + 2, z, "gold_block")
    if i == 0:
        a.cyl(x, F, z, 2.6, F + 53, "air"); a.spiral(x, z, G, F + 50, "grey_ashlar", 1, mat, floors=(F + 50,)); a.box(x + 3, F, z, x + 4, F + 2, z, "air"); a.box(x + 2, F + 51, z, x + 4, F + 53, z, "air"); a.box(x - 2, F + 34 + 1, z, x - 4, F + 37, z, "air")
# ---- the cistern under the south garden
q0, q1, w0, w1 = 22, 92, 130, 164
a.box(q0, 0, w0, q1, G - 1, w1, "red_brick_old"); a.box(q0 + 1, 2, w0 + 1, q1 - 1, G - 2, w1 - 1, "air"); a.box(q0 + 1, 2, w0 + 1, q1 - 1, 2, w1 - 1, "water")
for x in range(q0 + 5, q1 - 2, 6):
    for z in range(w0 + 5, w1 - 2, 6):
        a.box(x, 2, z, x, G - 3, z, S if (x + z) % 4 else "worn_marble"); a.box(x - 1, G - 2, z, x + 1, G - 2, z, M); a.box(x, G - 2, z - 1, x, G - 2, z + 1, M)
        if (x, z) in ((q0 + 53, w0 + 29), (q0 + 59, w0 + 29)): a.box(x - 1, 2, z - 1, x + 1, 4, z + 1, "temple_carving")
for x in range(q0 + 8, q1 - 4, 12): a.box(x, G - 2, w0 + 14, x, G - 2, w0 + 14, "lantern")
a.box(q0 + 2, 3, w0 + 13, q1 - 6, 3, w0 + 14, "oak_planks"); a.box(q1 - 7, 3, w0 + 13, q1 - 6, 3, w1 - 4, "oak_planks"); a.box(q0 + 2, 2, w0 + 13, q0 + 4, 2, w0 + 14, "red_brick_old")
kx, kz = q0 + 2, w0 + 13                                                          # the way down: a small house with a stair
a.box(kx - 14, F, kz - 3, kx + 1, F + 5, kz + 4, R); a.box(kx - 13, F, kz - 2, kx, F + 4, kz + 3, "air"); a.box(kx - 15, F + 6, kz - 4, kx + 2, F + 6, kz + 5, "roof_tile_red")
a.box(kx - 14, F, kz, kx - 14, F + 2, kz + 1, "air")
for k in range(10): a.box(kx - 9 + k, G - 1 - k, kz, kx - 9 + k, G - k, kz + 1, "grey_ashlar"); a.box(kx - 9 + k, G + 1 - k, kz, kx - 9 + k, G + 4 - k if k > 2 else F + 4, kz + 1, "air")
a.box(kx, 4, kz, kx + 2, 6, kz + 1, "air")
# ---- garden: planes and cypresses
for k in range(150):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if a.v[x, G, z] not in (V("grass_block"), V("savanna_grass")) or a.v[x - 3:x + 4, F:F + 8, z - 3:z + 4].max() > 1 or (q0 - 14 < x < q1 and w0 < z < w1 and r.random() < 0.5): continue
    a.cypress(x, F, z, 8 + k % 6, "cypress_leaves", "cypress_log") if k % 3 else a.tree(x, F, z, 1.0 + r.random() * 0.6, "oak_log", "oak_leaves", k)
qq = r.random((W, D)); f = yard & (a.v[:, F] < 2) & np.isin(a.v[:, G], [V("grass_block"), V("savanna_grass")])
a.v[:, F][f & (qq < 0.12)] = V("tall_grass"); a.v[:, F][f & (qq < 0.03)] = V("tulip"); a.v[:, F][f & (qq > 0.99)] = V("poppy")
a.swap(R, "plaster_ochre", 0.1, 9, 1, rough=0.05); a.swap(R, B, 0.1, 5, 2, rough=0.06); a.swap(L, "mossy_ashlar", 0.05, 6, 3, rough=0.05); a.swap("path_stones", "moss_block", 0.08, 6, 4, rough=0.1)
a.vines(0.02, 5, 7, (slice(None), slice(F, F + 30), slice(None)))
p.chest(a, x1 - 8, F + 2, cz - 3, "ancient", "vault"); p.chest(a, cx + 8, F + 12, cz + 30, "ancient", "chest"); p.chest(a, q1 - 7, 4, w1 - 4, "ancient", "chest"); p.chest(a, cx - 45, F + 51, cz - 41, "ruin_common", "crate")
a.sweep(G)
p.pad(108, 44, y=99, flags="keep_plants")
