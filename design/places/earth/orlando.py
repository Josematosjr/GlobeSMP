"""Orlando: a park at the end of its season. A pale castle with blue points, a hill with a train still hanging at the top, a silver ball of triangles,
a crooked house nobody queues for, cups, a wheel, a river with plastic hippos and quite real alligators. The music box still turns over now and then."""
from town import *
from craft import ship
from city import Ground, front, mounds

p = Place("earth_orlando", "Orlando", "earth", lat=28.6, lon=-82.0, shift=(-40, 40), r=205, kind="city", loot="city", lights=60,
          text="The park closes at nine. Please keep your hands inside the ride until the end of the world.")
W, D, H, S = 330, 300, 125, 14
a = p.piece("park", W, H, D, sit="fixed", y=104 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "orlando", edge=13, rough=32)
X, Z, r = g.X, g.Z, rng("orlando")
cx, cz = 164, 132                                                 # the castle stands where all the paths meet
hub = np.hypot(X - cx, Z - cz); ang = np.arctan2(Z - cz, X - cx)
moat = (hub > 27) & (hub < 34)
path = (np.abs(X - cx) < 8) & (Z > cz) | (np.abs(hub - 41) < 5)
for t, n in ((-0.5, 0), (-1.25, 0), (-2.1, 0), (3.0, 0), (0.45, 0)): u = (X - cx) * np.cos(t) + (Z - cz) * np.sin(t); v = -(X - cx) * np.sin(t) + (Z - cz) * np.cos(t) + 5 * np.sin(u / 17.0); path |= (u > 40) & (u < 128) & (np.abs(v) < 3.6)
loop = np.abs(np.hypot((X - cx) / 1.18, (Z - cz - 4)) - 108) < 3.2; path |= loop
river = np.zeros((W, D), bool)
for t in np.arange(0, 1, 0.002): x, z = 60 + 34 * np.sin(t * 2 * np.pi) + 8 * np.sin(t * 6 * np.pi), 176 + 42 * np.cos(t * 2 * np.pi); river |= np.hypot(X - x, Z - z) < 5.4
lake = np.hypot((X - 262) / 1.25, Z - 214) < 24; water = (river | lake | moat) & g.town & ~((np.abs(X - cx) < 5) & (Z > cz))
path &= ~water & g.town
g.taken |= path | water; g.lay(path, "path_stones"); g.lay(path & (noise2(W, D, 8, "pp") > 0.6), "polished_granite"); g.lay((np.abs(X - cx) < 8) & (Z > cz + 46) & g.town & path & (np.abs(X - cx) > 5), "red_brick_old")
for y in range(S - 4, S + 1): a.v[:, y][water] = V("mud" if y == S - 4 else "water" if y < S - 1 else "air")
lip = water & ~(np.roll(water, 1, 0) & np.roll(water, -1, 0) & np.roll(water, 1, 1) & np.roll(water, -1, 1))
for y in range(S - 3, S - 1): a.v[:, y][lip] = V("limestone_bricks")
a.v[:, S - 1][lip & ((X + Z).astype(int) % 9 < 4)] = V("limestone_bricks")                                   # low ledges to climb out on
WH, BL = "plaster_white", "container_blue"

# ---- the castle: a gate you walk through, nine towers, a room at the top
a.cyl(cx, S, cz, 26, S, "polished_limestone"); a.cyl(cx, S - 3, cz, 26.6, S - 1, "limestone_bricks")
def tower(x, z, R, y1, cone_, m=WH, tip="gold_block", lit=True):
    a.cyl(x, S + 1, z, R, y1, m); a.cyl(x, y1 + 1, z, R + 1, y1 + 2, "limestone"); a.cone(x, y1 + 3, z, R + 1.2, y1 + 3 + cone_, BL, 0.3); a.box(x, y1 + 4 + cone_, z, x, y1 + 6 + cone_, z, tip)
    for y in range(S + 8, y1 - 2, 9): [a.box(round(x + R * u), y, round(z + R * v), round(x + R * u), y + 2, round(z + R * v), "cottage_window_lit" if lit and rng("ct", x, y, u).random() < 0.6 else "cottage_window") for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1))]
a.box(cx - 15, S + 1, cz - 13, cx + 15, S + 18, cz + 13, WH); a.walls(cx - 16, S + 19, cz - 14, cx + 16, S + 19, cz + 14, "limestone"); [a.box(x, S + 20, z, x + 1, S + 21, z, WH) for x in range(cx - 16, cx + 16, 4) for z in (cz - 14, cz + 14)]; a.windows(cx - 15, S + 7, cz - 13, cx + 15, S + 15, cz + 13, "cottage_window", 1, 5, 4, 9, "cottage_window_lit", 0.4, 3); a.box(cx - 14, S + 1, cz - 12, cx + 14, S + 17, cz + 12, "air")
for x, z, R, h, c in ((cx - 17, cz + 14, 4, 26, 13), (cx + 17, cz + 14, 4, 26, 13), (cx - 17, cz - 14, 4, 30, 14), (cx + 17, cz - 14, 4, 30, 14), (cx - 8, cz + 13, 3, 34, 13), (cx + 8, cz + 13, 3, 34, 13)): tower(x, z, R, S + h, c)
a.box(cx - 10, S + 19, cz - 9, cx + 10, S + 34, cz + 8, WH); a.hip(cx - 10, S + 35, cz - 9, cx + 10, cz + 8, BL, 1, 2); a.windows(cx - 10, S + 22, cz - 9, cx + 10, S + 30, cz + 8, "cottage_window", 1, 5, 3, 9, "cottage_window_lit", 0.4, 5); a.box(cx - 9, S + 19, cz - 8, cx + 9, S + 33, cz + 7, "air"); a.box(cx - 14, S + 18, cz - 12, cx + 14, S + 18, cz + 12, "polished_marble")
tower(cx, cz - 6, 5, S + 60, 20); tower(cx - 9, cz - 8, 2.4, S + 46, 11); tower(cx + 9, cz - 8, 2.4, S + 50, 11)
a.arch("z", cz + 9, 18, cx, S + 1, 4, "air", 5); a.arch("z", cz - 15, 8, cx, S + 1, 4, "air", 5); a.box(cx - 14, S + 1, cz - 12, cx + 14, S + 17, cz - 11, "air"); a.box(cx - 4, S, cz + 13, cx + 4, S, cz + 46, "polished_granite"); a.box(cx - 4, S - 3, cz + 26, cx + 4, S - 1, cz + 36, "limestone_bricks"); [a.box(cx + s * 5, S + 1, cz + 25, cx + s * 5, S + 2, cz + 37, WH) for s in (-1, 1)]
a.arch("z", cz + 12, 4, cx, S + 8, 3, "glass", 3); [a.box(cx + u, S + 8 + v, cz + 13, cx + u, S + 8 + v, cz + 13, ("red_glass", "blue_glass", "yellow_glass", "purple_glass", "green_glass")[(u * 2 + v) % 5]) for u in range(-3, 4) for v in range(6) if abs(u) + v < 8]
for k in range(8): x = cx - 12 + (k % 2) * 24; z = cz - 9 + (k // 2) * 6; a.cyl(x, S + 1, z, 1, S + 17, "limestone")
a.box(cx - 1, S + 16, cz, cx + 1, S + 16, cz, "gold_block"); [a.box(cx + u, S + 14, cz + v, cx + u, S + 14, cz + v, "lamp") for u, v in ((-2, 0), (2, 0), (0, 2), (0, -2))]; a.box(cx, S + 14, cz, cx, S + 17, cz, "gold_block")
a.cyl(cx, S + 1, cz - 6, 2.9, S + 56, "air"); a.box(cx - 2, S + 19, cz - 1, cx + 2, S + 22, cz - 1, "air"); a.cyl(cx, S + 54, cz - 6, 3.9, S + 59, "air"); a.cyl(cx, S + 53, cz - 6, 4.4, S + 53, "polished_marble"); a.box(cx - 1, S + 1, cz - 2, cx + 1, S + 4, cz - 1, "air"); a.box(cx - 1, S + 19, cz - 2, cx + 1, S + 21, cz - 1, "air"); a.spiral(cx, cz - 6, S, S + 53, "polished_limestone", 1, "gold_block", floors=(S + 18, S + 53)); a.box(cx + 3, S + 57, cz - 6, cx + 3, S + 57, cz - 6, "lamp"); [a.box(cx + u * 5, S + 55, cz - 6 + v * 5, cx + u * 5, S + 57, cz - 6 + v * 5, "air") for u, v in ((1, 0), (-1, 0), (0, -1), (0, 1))]
[a.box(cx + u, S + 19, cz + 3, cx + u, S + 19, cz + 3, c) for u, c in ((-6, "red_lacquer"), (6, "gold_block"))]; a.box(cx - 3, S + 19, cz + 5, cx + 3, S + 19, cz + 6, "dark_beam")

# ---- the street in: shops like a toy town, a station at the gate
TOY = (("plaster_rose", WH), ("plaster_blue", "plaster_cream"), ("yellow_wool", WH), ("container_green", "plaster_cream"), ("lilac_wool", WH), ("red_brick_old", "plaster_cream"), ("plaster_ochre", "container_red"), (WH, "container_blue"))
shops = []
for i, z in enumerate(range(cz + 54, cz + 124, 11)):
    for face, x in (("w", cx + 9), ("e", cx - 9 - 12)):
        if not g.town[x:x + 13, z:z + 11].all(): continue
        k = i * 2 + (face == "e"); b, T = front(a, x, z, 11, 13, face); c, t = TOY[k % 8]; h = 9 + (k * 3) % 4
        b(0, S, 0, 10, S, 12, "spruce_planks"); b(0, S + 1, 0, 10, S + h, 12, c); b(1, S + 1, 1, 9, S + 4, 11, "air"); b(1, S + 2, 0, 3, S + 3, 0, "glass"); b(7, S + 2, 0, 9, S + 3, 0, "glass"); b(4, S + 1, 0, 6, S + 3, 0, "air"); b(0, S + 5, -1, 10, S + 5, -1, ("awning_red", "awning_blue", "gold_awning")[k % 3]); [b(u, S + 7, 0, u, S + 8, 0, "cottage_window_lit" if k % 2 else "cottage_window") for u in (2, 5, 8)]; b(0, S + h, 0, 10, S + h, 0, t); b(3, S + h + 1, 0, 7, S + h + 1 + k % 3, 0, t); b(1, S + h + 1, 1, 9, S + h + 1, 11, "roof_slate")
        b(1, S + 1, 6, 9, S + 1, 6, "dark_beam"); b(5, S + 1, 6, 5, S + 1, 6, "air"); b(1, S + 1, 11, 9, S + 3, 11, ("bookshelf", "crate", "barrel")[k % 3]); [b(u, S + 2, 6, u, S + 2, 6, ("pink_wool", "yellow_wool", "blue_wool", "green_wool", "red_wool")[(u + k) % 5]) for u in (2, 4, 7, 8)]; b(5, S + 5, 5, 5, S + 5, 5, "lamp"); g.take(x, z, 13, 11, 0); shops.append((T(8, 9), k))
for z in range(cz + 50, cz + 128, 12): [a.lamp(cx + s * 7, S + 1, z, 4, "black_iron") for s in (-1, 1)] if g.town[cx, z] else None; rope_lights(a, (cx - 7, S + 7, z + 6), (cx + 7, S + 7, z + 6), 2, 2) if z < D - 24 else None

# ---- the big hill: a wooden frame, a red rail, the train at the top and never coming down
def rail(f, n, post="white_steel", track="container_red", every=26, w=1):
    last = None
    for k in range(n):
        x, y, z = f(k / n); x2, y2, z2 = f((k + 1) / n); q = np.hypot(x2 - x, z2 - z) or 1; ux, uz = -(z2 - z) / q, (x2 - x) / q; i, h, j = round(x), round(y), round(z)
        if not (4 < i < W - 5 and 4 < j < D - 5): continue
        if k % every == 0 and h > S + 1 and not water[i, j]: a.box(i, S + 1 if a.v[i, S, j] > 1 else S - 3, j, i, h - 1, j, post)
        for e in (-w, w): a.box(round(x + ux * e), h, round(z + uz * e), round(x + ux * e), h, round(z + uz * e), track)
        if k % 6 == 0: a.box(i, h, j, i, h, j, post)
C0 = (258, 86)
def coaster(t):
    q = 2 * np.pi * t; x = C0[0] + 46 * np.cos(q) * (1 - 0.12 * np.cos(3 * q)); z = C0[1] + 42 * np.sin(q) * (1 + 0.15 * np.cos(2 * q))
    hs = [2, 2, 44, 46, 8, 30, 6, 22, 5, 13, 3, 2]; u = t * 12; i = int(u) % 12; e = u - int(u); e = (1 - np.cos(e * np.pi)) / 2; return x, S + hs[i] * (1 - e) + hs[(i + 1) % 12] * e, z
rail(coaster, 900, every=14)
for k in range(5):                                                 # the train
    x, y, z = [round(q) for q in coaster(0.243 + k * 0.0125)]; a.box(x - 1, y + 1, z - 1, x + 1, y + 1, z + 1, ("container_blue", "container_yellow")[k % 2]); a.box(x, y + 2, z, x, y + 2, z, "black_iron")
sx, _, sz = [round(q) for q in coaster(0.04)]; a.box(sx - 6, S + 1, sz - 9, sx - 3, S + 2, sz + 9, "spruce_planks"); [a.box(sx - 6 + v, S + 1, sz - 9 + e, sx - 6 + v, S + 6, sz - 9 + e, "white_steel") for v in (0, 9) for e in (0, 18)]; a.box(sx - 7, S + 7, sz - 10, sx + 4, S + 7, sz + 10, "container_red"); a.box(sx - 8, S + 1, sz - 2, sx - 7, S + 1, sz + 2, "spruce_planks"); a.box(sx - 4, S + 6, sz, sx - 4, S + 6, sz, "lamp"); cst = (sx - 5, S + 3, sz + 7)
g.taken |= (np.hypot(X - C0[0], Z - C0[1]) < 56) & (np.hypot(X - C0[0], Z - C0[1]) > 34)

# ---- the ball of triangles
bx, bz = 90, 84; xx, yy, zz = np.arange(W)[:, None, None] - bx, np.arange(H)[None, :, None] - (S + 26), np.arange(D)[None, None, :] - bz; d = np.sqrt(xx ** 2 + yy ** 2 + zz ** 2)
sh = (d < 20.5) & (d > 18.6); a.v[sh] = V("white_steel"); th = np.arctan2(zz, xx) * 12 / np.pi; ph = np.arcsin(np.clip(yy / np.maximum(d, 1), -1, 1)) * 14 / np.pi; a.v[sh & ((np.floor(th + ph).astype(int) + np.floor(th - ph).astype(int)) % 2 == 0)] = V("iron_block"); a.v[sh & ((np.floor(th * 1.0).astype(int) * 7 + np.floor(ph).astype(int) * 5) % 17 == 0)] = V("tower_glass_lit"); a.v[d <= 18.6] = 1
for t in np.arange(3) * 2 * np.pi / 3 + 0.5: [a.line((round(bx + 21 * np.cos(t + e)), S + 1, round(bz + 21 * np.sin(t + e))), (round(bx + 13 * np.cos(t)), S + 12, round(bz + 13 * np.sin(t))), WH, 1.2) for e in (-0.22, 0.22)]
a.cyl(bx, S, bz, 24, S, "polished_marble"); a.cyl(bx, S + 1, bz, 3.4, S + 10, WH); a.cyl(bx, S + 1, bz, 2.4, S + 19, "air")
for y, R in ((S + 18, 15.6), (S + 30, 18.0)): a.cyl(bx, y, bz, R, y, "polished_slate"); a.cyl(bx, y, bz, R - 2, y, "station_floor")
a.spiral(bx, bz, S, S + 30, "metal_grate", 1, "old_steel", floors=(S + 18, S + 30)); a.box(bx - 1, S + 1, bz + 2, bx + 1, S + 3, bz + 4, "air")
for k in range(12): t = k * np.pi / 6 + 0.26; a.box(round(bx + 12 * np.cos(t)), S + 19, round(bz + 12 * np.sin(t)), round(bx + 12 * np.cos(t)), S + 21, round(bz + 12 * np.sin(t)), ("container_red", "station_violet", "azure_lamp", "gold_block")[k % 4])
[a.box(bx + round(R * np.cos(t)), S + 31 + h, bz + round(R * np.sin(t)), bx + round(R * np.cos(t)), S + 31 + h, bz + round(R * np.sin(t)), c) for R, t, h, c in ((6, 0.4, 3, "lamp"), (9, 1.6, 4, "azure_lamp"), (12, 3.0, 3, "amber_lamp"), (8, 4.2, 5, "station_violet"), (13, 5.3, 2, "red_glass"))]; g.take(bx - 24, bz - 24, 49, 49, 1); g.lay((np.abs(Z - 84) < 3) & (X > 112) & (X < 130) & ~water, "path_stones")

# ---- the crooked house on its little hill
hx, hz = 178, 40; md = np.hypot((X - hx) / 1.3, Z - hz); mh = np.where((md < 22) & g.town, np.round(7 * (0.5 + 0.5 * np.cos(np.pi * md / 22))), 0).astype(int)
for y in range(S, S + 8): a.v[:, y][(mh > 0) & (S + mh > y)] = V("dirt"); a.v[:, y][(mh > 0) & (S + mh == y)] = V("grass_block")
B = S + 7; a.box(hx - 10, S, hz - 8, hx + 10, B, hz + 7, "mossy_stone"); a.box(hx - 14, B + 1, hz - 12, hx + 14, B + 34, hz + 14, "air"); DK = "duskwood_planks"
a.room(hx - 10, B, hz - 7, hx + 9, B + 6, hz + 6, DK, "spruce_planks"); a.room(hx - 9, B + 6, hz - 6, hx + 8, B + 12, hz + 5, DK, "spruce_planks"); a.windows(hx - 10, B + 2, hz - 7, hx + 9, B + 4, hz + 6, "cottage_window", 1, 3, 3, 9, "cottage_window_lit", 0.3, 1); a.windows(hx - 9, B + 8, hz - 6, hx + 8, B + 10, hz + 5, "cottage_window", 1, 3, 3, 9, "cottage_window_lit", 0.3, 2); a.gable(hx - 9, B + 13, hz - 6, hx + 8, hz + 5, "roof_slate", DK, "x", 1, 1)
for k in range(4): a.box(hx + 6 + k // 2, B + 1 + k * 6, hz + 2 + k % 2, hx + 11 + k // 2, B + 6 + k * 6, hz + 7 + k % 2, DK); a.box(hx + 7 + k // 2, B + 1 + k * 6, hz + 3 + k % 2, hx + 10 + k // 2, B + 5 + k * 6, hz + 6 + k % 2, "air"); a.box(hx + 11 + k // 2, B + 3 + k * 6, hz + 4 + k % 2, hx + 11 + k // 2, B + 4 + k * 6, hz + 5 + k % 2, "cottage_window_lit" if k % 2 else "cottage_window")       # the tower leans a little more with every floor
a.cone(hx + 10, B + 25, hz + 5, 5, B + 34, "roof_slate", 0.4); a.box(hx - 11, B + 1, hz + 7, hx + 5, B + 1, hz + 10, "spruce_planks"); [a.box(hx + u, B + 2, hz + 10, hx + u, B + 5, hz + 10, "dark_beam") for u in (-11, -6, -1, 4)]; a.box(hx - 12, B + 6, hz + 7, hx + 6, B + 6, hz + 11, "roof_slate"); a.box(hx - 3, B + 1, hz + 6, hx - 1, B + 4, hz + 6, "air"); a.box(hx - 4, B + 1, hz + 10, hx, B + 1, hz + 10, "spruce_planks")
for j in range(10): y = B + 1 - j; z = hz + 11 + j; (a.box(hx - 4, S, z, hx, max(S, y), z, "mossy_cobblestone"), a.box(hx - 4, max(S, y) + 1, z, hx, max(S, y) + 5, z, "air"))
[a.box(hx - 8 + j, B + 1, hz - 6, hx - 8 + j, B + 1 + j, hz - 5, "spruce_planks") for j in range(6)]; [a.box(hx - 8 + j, B + 2 + j, hz - 6, hx - 8 + j, B + 5 + j, hz - 5, "air") for j in range(6)]; a.box(hx - 2, B + 7, hz - 6, hx, B + 9, hz - 5, "air"); a.box(hx - 7, B + 1, hz + 1, hx - 1, B + 1, hz + 2, "dark_beam"); [a.box(hx + u, B + 2, hz + 1, hx + u, B + 2, hz + 1, "torch") for u in (-6, -4, -2)]; a.box(hx + 3, B + 1, hz - 5, hx + 5, B + 2, hz - 5, "bookshelf"); a.box(hx + 1, B + 5, hz, hx + 1, B + 5, hz, "station_violet"); a.box(hx - 5, B + 11, hz, hx - 5, B + 11, hz, "red_glass")
g.taken |= mh > 0; g.take(hx - 5, hz + 20, 7, 12, 0); g.lay((np.abs(X - hx + 2) < 2.4) & (Z > hz + 18) & (hub > 45) & (Z < cz), "path_stones")
for k in range(16): x, z = hx - 24 + (k * 11) % 50, hz - 14 + (k * 7) % 34; (a.box(x, int(S + mh[x, z]) + 1, z, x, int(S + mh[x, z]) + 2, z, "mossy_stone") if a.v[x, int(S + mh[x, z]) + 1, z] == 1 and abs(x - hx + 2) > 4 else None)

# ---- the jungle river: a boat, plastic hippos, and a few guests who were never plastic
isl = np.hypot((X - 60) / 24, (Z - 176) / 32) < 1
for z0, x0, x1 in ((176, 82, 108), (134, 58, 62)):
    if x1 - x0 > 9: a.box(x0, S, z0 - 2, x1, S, z0 + 2, "driftwood"); a.box(x0, S + 1, z0 - 2, x1, S + 5, z0 + 2, "air"); [a.box(x, S + 1, z0 + s * 2, x, S + 1, z0 + s * 2, "bamboo_log") for x in range(x0, x1 + 1) for s in (-1, 1) if x % 3]; [a.box(x, S - 3, z0, x, S - 1, z0, "dark_beam") for x in range(x0 + 2, x1, 6)]
g.lay((np.abs(Z - 176) < 2) & (X > 104) & (X < 124) & ~path, "path_stones")
q = lambda t: (60 + 34 * np.sin(t * 2 * np.pi) + 8 * np.sin(t * 6 * np.pi), 176 + 42 * np.cos(t * 2 * np.pi))
bx2, bz2 = [round(v) for v in q(0.06)]; boat(a, bx2 - 5, S - 2, bz2, 11, "x", "container_green"); a.box(bx2 - 3, S + 2, bz2 - 1, bx2 + 3, S + 2, bz2 + 1, "red_wool"); [a.box(bx2 + u, S - 1, bz2 + v, bx2 + u, S + 1, bz2 + v, "dark_beam") for u in (-3, 3) for v in (-1, 1)]
for t in (0.42, 0.47, 0.55, 0.9): x, z = [round(v) for v in q(t)]; a.box(x, S - 3, z - 1, x + 2, S - 2, z + 1, "polished_slate"); a.box(x + 3, S - 2, z, x + 3, S - 2, z, "pink_wool"); a.box(x, S - 1, z - 1, x, S - 1, z - 1, "polished_slate"); a.box(x, S - 1, z + 1, x, S - 1, z + 1, "polished_slate")
for t in (0.16, 0.33, 0.68, 0.8): x, z = [round(v) for v in q(t)]; a.box(x, S - 2, z, x + 5, S - 2, z, "container_green"); a.box(x + 1, S - 1, z, x + 1, S - 1, z, "moss_block"); a.box(x + 6, S - 2, z, x + 7, S - 2, z, "moss_block")
for k in range(5): a.box(50 + k * 2, S + 1 + k * 3, 166 + k * 2, 70 - k * 2, S + 3 + k * 3, 186 - k * 2, "temple_stone" if k % 2 else "mossy_stone")
for j in range(15): a.box(58, S + 1, 201 - j, 62, S + 1 + j, 201 - j, "limestone_bricks") if S + 1 + j <= S + 15 else None
for j in range(15): a.box(58, S + 2 + j, 201 - j, 62, S + 7 + j, 201 - j, "air")
a.box(56, S + 15, 172, 64, S + 21, 180, "temple_stone"); a.box(57, S + 16, 173, 63, S + 20, 179, "air"); a.box(59, S + 16, 180, 61, S + 18, 180, "air"); a.box(58, S + 16, 181, 62, S + 19, 186, "air"); a.box(58, S + 15, 180, 62, S + 15, 187, "limestone_bricks"); a.box(58, S + 22, 174, 62, S + 23, 178, "mossy_stone"); a.box(59, S + 18, 173, 61, S + 19, 173, "gold_block"); a.box(57, S + 20, 176, 57, S + 20, 176, "lantern")
g.lay((np.abs(X - 60) < 2.4) & (Z > 198) & (Z < 210) & ~water, "path_stones"); g.lay(isl & (np.hypot((X - 60) / 17, (Z - 176) / 25) > 0.93) & (np.hypot((X - 60) / 17, (Z - 176) / 25) < 1.1) & ~water, "path_stones"); g.taken[36:86, 142:212] = True

# ---- a lake with a pirate who never sailed, and a wheel beside it
sp = ship(p, 34, "oak_planks", "dark_beam", 0, "wool", 1.0, 9); c = sp.d // 2
for i, x in enumerate((8, 18, 27)): sp.box(x, 1, c, x, 25 - (i != 1) * 4, c, "spruce_log"); [(sp.box(x, y + 4, c - 4, x, y + 4, c + 4, "dark_beam"), sp.box(x + 1, y, c - 3, x + 1, y + 3, c + 3, "black_wool" if i == 1 else "red_wool")) for y in (10, 16) if y + 5 < 25 - (i != 1) * 4]
sp.box(15, 1, c - 1, 21, 9, c + 1, "air"); [sp.box(17 + j, 1, c - 1, 17 + j, 4 - j, c + 1, "oak_planks") for j in range(4)]; sp.box(3, 1, c - 1, 24, 1, c + 1, "oak_planks"); [sp.box(17 + j, 5 - j, c - 1, 17 + j, 9, c + 1, "air") for j in range(4)]
a.paste(sp, 242, S - 5, 214 - c); pir = (248, S - 3, 214); a.box(256, S, 214 + 5, 259, S, 241, "driftwood"); a.box(256, S + 1, 214 + 4, 259, S + 5, 241, "air")
def wheel(x, z, w, d, f, k):
    wx, wz, R = x + w // 2, z + d // 2, 21; wy = S + 25; a.box(x, S, z, x + w - 1, S, z + d - 1, "polished_granite")
    for q_ in range(90): t = q_ * np.pi / 45; [a.box(wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t)), wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t)), ("azure_lamp" if q_ % 9 == 0 else "white_steel")) for e in (-2, 2)]
    for q_ in range(14): t = q_ * np.pi / 7; y, zz_ = round(wy + R * np.sin(t)), round(wz + R * np.cos(t)); [a.line((wx + e, wy, wz), (wx + e, y, zz_), "white_steel", 0.4) for e in (-2, 2)]; a.box(wx - 1, y - 3, zz_ - 1, wx + 1, y - 1, zz_ + 1, "tower_glass"); a.box(wx - 1, y - 4, zz_ - 1, wx + 1, y - 4, zz_ + 1, ("container_red", "container_yellow", "container_blue", "container_green", "pink_wool")[q_ % 5])
    for e in (-3, 3): a.line((wx + e, S, wz - 10), (wx + e, wy, wz), "container_blue", 0.9); a.line((wx + e, S, wz + 10), (wx + e, wy, wz), "container_blue", 0.9)
def cups(x, z, w, d, f, k):
    mx, mz = x + w // 2, z + d // 2; a.cyl(mx, S, mz, 11, S, "purple_wool"); a.cyl(mx, S, mz, 8, S, "lilac_wool"); a.cyl(mx, S, mz, 4, S, "yellow_wool"); a.cyl(mx, S + 1, mz, 1.6, S + 2, WH); a.cyl(mx, S + 3, mz, 2.2, S + 5, "pink_wool"); a.box(mx + 3, S + 4, mz, mx + 4, S + 4, mz, "pink_wool"); a.box(mx, S + 6, mz, mx, S + 6, mz, "gold_block")
    for q_ in range(7): t = q_ * 2 * np.pi / 7; u, v = round(mx + 8 * np.cos(t)), round(mz + 8 * np.sin(t)); c_ = ("container_red", "yellow_wool", "container_blue", "green_wool", "pink_wool", "orange_wool", "plaster_white")[q_]; a.cyl(u, S + 1, v, 2.3, S + 2, c_, inner=1.4); a.box(u, S + 1, v, u, S + 1, v, "gold_block"); a.box(u + 3, S + 2, v, u + 3, S + 2, v, c_)
def carousel(x, z, w, d, f, k):
    mx, mz = x + w // 2, z + d // 2; a.cyl(mx, S, mz, 9, S, "gold_block"); a.cyl(mx, S, mz, 8, S, "spruce_planks"); a.cyl(mx, S + 1, mz, 1.6, S + 7, "red_lacquer"); a.cyl(mx, S + 7, mz, 9.6, S + 7, WH); a.cyl(mx, S + 7, mz, 8.4, S + 7, "gold_block")
    for y in range(6): R = 9.6 - y * 1.7; [a.box(int(i), S + 8 + y, int(j), int(i), S + 8 + y, int(j), ("red_wool", WH)[int((np.arctan2(j - mz, i - mx) + np.pi) * 12 / np.pi / 2 % 2)]) for i in range(mx - 10, mx + 11) for j in range(mz - 10, mz + 11) if np.hypot(i - mx, j - mz) <= R]
    a.box(mx, S + 14, mz, mx, S + 15, mz, "gold_block")
    for q_ in range(12): t = q_ * np.pi / 6; R = 7 if q_ % 2 else 4.6; u, v = round(mx + R * np.cos(t)), round(mz + R * np.sin(t)); a.box(u, S + 1, v, u, S + 6, v, "gold_block"); a.box(u, S + 2 + q_ % 3 // 2, v, u, S + 2 + q_ % 3 // 2, v, ("wool", "black_wool", "roof_tile_brown", "pink_wool")[q_ % 4]); a.box(u, S + 6, v, u, S + 6, v, "lamp") if q_ % 3 == 0 else None
def drop(x, z, w, d, f, k): mx, mz = x + w // 2, z + d // 2; a.cyl(mx, S, mz, 6, S, "polished_slate"); [a.box(mx + u, S + 1, mz + v, mx + u, S + 62, mz + v, "container_yellow" if (u + v) else "old_steel") for u in (-1, 1) for v in (-1, 1)]; [a.walls(mx - 1, y, mz - 1, mx + 1, y, mz + 1, "container_red") for y in range(S + 4, S + 62, 4)]; a.walls(mx - 3, S + 55, mz - 3, mx + 3, S + 56, mz + 3, "container_blue"); a.box(mx - 3, S + 63, mz - 3, mx + 3, S + 63, mz + 3, "container_red"); a.box(mx, S + 64, mz, mx, S + 68, mz, "lamp")
def bumper(x, z, w, d, f, k):
    a.box(x, S, z, x + w - 1, S, z + d - 1, "metal_panel"); [a.box(u, S + 1, v, u, S + 7, v, "container_blue") for u in (x, x + w - 1) for v in (z, z + d - 1)]; a.walls(x, S + 1, z, x + w - 1, S + 1, z + d - 1, "container_yellow"); a.box(x + w // 2 - 1, S + 1, z, x + w // 2 + 1, S + 1, z, "air"); a.box(x + w // 2 - 1, S + 1, z + d - 1, x + w // 2 + 1, S + 1, z + d - 1, "air"); a.box(x - 1, S + 8, z - 1, x + w, S + 8, z + d, "metal_grate"); a.walls(x - 1, S + 7, z - 1, x + w, S + 7, z + d, "container_red"); [a.box(u, S + 7, z - 1, u, S + 7, z - 1, "lamp") for u in range(x, x + w, 3)]
    for q_ in range(6): u, v = x + 3 + (q_ * 5) % (w - 7), z + 3 + (q_ * 7) % (d - 6); c_ = ("container_red", "container_green", "pink_wool", "container_blue", "orange_wool", "purple_wool")[q_]; a.box(u, S + 1, v, u + 2, S + 1, v + 1, c_); a.box(u, S + 2, v, u, S + 2, v + 1, "black_iron"); a.box(u, S + 3, v, u, S + 7, v, "old_steel")
def cinema(x, z, w, d, f, k): a.box(x, S, z, x + w - 1, S, z + d - 1, "polished_marble"); a.cyl(x + w // 2, S + 1, z + d // 2, w // 2 - 1, S + 5, "container_blue", inner=w // 2 - 2); a.dome(x + w // 2, S + 6, z + d // 2, w // 2 - 1, "navy_panel", w // 2 - 2, 1.3); [a.box(x + w // 2 + u, S + 6 + h, z + d // 2 + v, x + w // 2 + u, S + 6 + h, z + d // 2 + v, "lamp") for u, h, v in ((0, 9, 0), (5, 7, 0), (-5, 7, 0), (0, 7, 5), (0, 7, -5), (7, 4, 4), (-7, 4, -4)) if a.v[x + w // 2 + u, S + 6 + h, z + d // 2 + v] > 1]; [a.box(x + w // 2 + u - 1, S + 1, z + d // 2 + v - 1, x + w // 2 + u + 1, S + 3, z + d // 2 + v + 1, "air") for u, v in ((w // 2 - 1, 0), (1 - w // 2, 0), (0, d // 2 - 1), (0, 1 - d // 2))]; [a.box(x + w // 2 - 5, S + 1, v, x + w // 2 + 5, S + 1, v, "red_wool") for v in range(z + 6, z + d - 6, 3)]
got = []
for nm, f_, sz in (("wheel", wheel, (11, 46)), ("carousel", carousel, (21, 21)), ("cups", cups, (24, 24)), ("bumper", bumper, (20, 17)), ("drop", drop, (14, 14)), ("stars", cinema, (24, 24))):
    ok = [(abs(np.hypot(x + sz[0] / 2 - cx, z + sz[1] / 2 - cz) - 76), x, z) for x in range(14, W - sz[0] - 12, 2) for z in range(14, D - sz[1] - 12, 2) if g.free(x - 1, z - 1, sz[0] + 2, sz[1] + 2)]
    if ok: _, x, z = min(ok); f_(x, z, *sz, "s", 0); g.take(x, z, *sz, 1); got.append((nm, x, z))
print("   ", got)

# ---- under everything: the corridors where the smiles were put on
Y = S - 11; a.box(cx - 4, Y - 1, cz - 10, cx + 4, Y + 5, cz + 96, "old_concrete"); a.box(cx - 2, Y, cz - 8, cx + 2, Y + 3, cz + 94, "air"); a.box(cx - 2, Y - 1, cz - 8, cx + 2, Y - 1, cz + 94, "polished_granite"); a.box(cx - 3, Y + 2, cz - 8, cx - 3, Y + 2, cz + 94, "container_yellow"); a.box(cx + 3, Y + 2, cz - 8, cx + 3, Y + 2, cz + 94, "container_red"); [a.box(cx, Y + 4, z, cx, Y + 4, z, "lamp") for z in range(cz, cz + 94, 9)]
rooms = []
for i, z in enumerate((cz + 8, cz + 30, cz + 52, cz + 74)):
    s = 1 if i % 2 else -1; x0, x1 = (cx + 4, cx + 18) if s > 0 else (cx - 18, cx - 4); a.box(x0 - (s < 0), Y - 1, z - 1, x1 + (s > 0), Y + 5, z + 11, "old_concrete"); a.box(x0 if s > 0 else x0 + 1, Y, z, x1 - 1 if s > 0 else x1, Y + 3, z + 10, "air"); a.box(cx + s * 3, Y, z + 4, cx + s * 4, Y + 2, z + 6, "air"); a.box((x0 + x1) // 2, Y + 4, z + 5, (x0 + x1) // 2, Y + 4, z + 5, "lamp"); far = x1 - 1 if s > 0 else x0 + 1; rooms.append((far - s, Y, z + 9))
    if i in (0, 2):                                                # heads on a shelf, all facing the door
        a.box(far, Y, z + 1, far, Y, z + 8, "metal_panel"); a.box(far, Y + 2, z + 1, far, Y + 2, z + 8, "metal_panel"); [a.box(far, Y + 1 + h * 2, z + 1 + q_ * 2, far, Y + 1 + h * 2, z + 1 + q_ * 2, ("black_wool", "yellow_wool", "wool", "orange_wool", "blue_wool", "pink_wool", "green_wool", "roof_tile_brown")[q_ + h * 4]) for q_ in range(4) for h in (0, 1)]
    elif i == 1: a.box(far, Y, z + 1, far, Y + 3, z + 8, "metal_panel"); [a.box(far, Y + 1 + q_ % 2, z + 1 + q_, far, Y + 1 + q_ % 2, z + 1 + q_, ("azure_lamp", "red_glass", "amber_lamp")[q_ % 3]) for q_ in range(8)]; a.box(far - s * 2, Y, z + 3, far - s * 2, Y, z + 6, "dark_beam")
    else: [a.box(far - s * u, Y, z + v, far - s * u, Y + 1, z + v, "crate") for u, v in ((0, 1), (1, 1), (0, 3), (3, 8), (4, 8))]
a.box(cx - 3, Y - 1, cz - 9, cx + 3, S, cz - 3, "old_concrete"); a.box(cx - 2, Y, cz - 8, cx + 2, S, cz - 4, "air"); a.box(cx - 2, Y, cz - 3, cx + 2, Y + 3, cz - 3, "air"); a.spiral(cx, cz - 6, Y - 1, S, "polished_limestone", 1, "gold_block"); a.box(cx - 2, S, cz - 4, cx + 2, S, cz - 4, "polished_limestone"); a.spiral(cx, cz - 6, Y - 1, S + 53, "polished_limestone", 1, "gold_block", floors=(S + 18, S + 53))
z = cz + 95                                                         # and out again behind the shops
for j in range(12): a.box(cx - 2, Y - 1, z + j, cx + 2, Y - 1 + j, z + j, "old_concrete"); a.box(cx - 2, Y + j, z + j, cx + 2, Y + 4 + j if Y + 4 + j < S else S + 4, z + j, "air"); (a.box(cx - 3, Y - 1, z + j, cx - 3, min(S, Y + 5 + j), z + j, "old_concrete"), a.box(cx + 3, Y - 1, z + j, cx + 3, min(S, Y + 5 + j), z + j, "old_concrete"))
[a.box(cx + s * 3, S + 1, z + 5, cx + s * 3, S + 1, z + 11, "black_iron") for s in (-1, 1)]; a.box(cx - 3, S + 1, z + 4, cx + 3, S + 1, z + 4, "black_iron")

# ---- carts, benches, palms, a car park with one tram
for k in range(40):
    x, z = int(r.integers(20, W - 20)), int(r.integers(20, D - 20)); near = path[x - 6:x + 7, z - 6:z + 7].any()
    if near and g.free(x - 1, z - 1, 7, 5) and k < 24: stall(a, x, S + 1, z, ("awning_red", "awning_blue", "gold_awning")[k % 3], "x", (("pink_wool", "blue_wool"), ("yellow_wool", "crate"), ("orange_wool", "barrel"), ("ice", "red_wool"))[k % 4]); g.take(x, z, 5, 3, 1)
print("   shops", len(shops))
grow = g.town & ~g.taken & ~path & ~water
for k in range(700):
    x, z = int(r.integers(10, W - 10)), int(r.integers(10, D - 10))
    jungle = isl[x, z] and not (48 < x < 72 and 164 < z < 204) or (np.hypot((X[x, 0] - 60) / 50, (Z[0, z] - 176) / 60) < 1 and not water[x, z] and not path[x, z] and not (abs(z - 176) < 5))
    if not (grow[x, z] and k < 330 or jungle) or a.v[x, S, z] != V("grass_block") or (a.v[x - 2:x + 3, S + 1:S + 28, z - 2:z + 3] > 1).any(): continue
    if jungle: a.palm(x, S + 1, z, int(r.integers(8, 14)), k) if k % 3 == 0 else a.tree(x, S + 1, z, 0.8 + r.random() * 0.6, "mangrove_log", "mangrove_leaves", k) if k % 3 == 1 else a.box(x, S + 1, z, x, S + 1, z, "big_fern")
    elif k % 4 == 0: a.palm(x, S + 1, z, 9, k)
    elif k % 4 == 1: a.cyl(x, S + 1, z, 1.3, S + 2, "oak_leaves"); a.cone(x, S + 3, z, 1.6, S + 6, "oak_leaves", 0.3)
    else: a.tree(x, S + 1, z, 0.8 + r.random() * 0.4, "oak_log", "oak_leaves", k)
jg = (np.hypot((X - 60) / 52, (Z - 176) / 62) < 1) & ~water & ~path & g.town                                    # the jungle round the river, planted thick
for k in range(900):
    x, z = int(r.integers(12, 110)), int(r.integers(116, 238))
    if not jg[x, z] or a.v[x, S, z] != V("grass_block") or a.v[x, S + 1, z] > 1 or 54 < x < 66 and 168 < z < 208: continue
    if k % 5 == 0 and not (a.v[x - 1:x + 2, S + 1:S + 14, z - 1:z + 2] > 1).any(): (a.palm(x, S + 1, z, int(r.integers(9, 15)), k) if k % 2 else a.tree(x, S + 1, z, 0.9 + r.random() * 0.7, "mangrove_log", "mangrove_leaves", k))
    elif k % 5 == 1: a.cyl(x, S + 1, z, 1.2 + r.random(), S + 1 + k % 2, "mangrove_leaves") if not path[x - 3:x + 4, z - 3:z + 4].any() and not water[x - 3:x + 4, z - 3:z + 4].any() and (a.v[x - 3:x + 4, S + 1:S + 3, z - 3:z + 4] < 2).all() else None
    else: a.box(x, S + 1, z, x, S + 1, z, "big_fern" if k % 3 else "tall_grass")
bed = g.town & (hub > 47) & (hub < 51) & ~path & (a.v[:, S] == V("grass_block")) & (a.v[:, S + 1] < 2); n = np.broadcast_to(((ang * 14).astype(int)) % 5, bed.shape)
for i, f_ in enumerate(("tulip", "poppy", "lavender", "daisy", "bluebell")): a.v[:, S + 1][bed & (n == i)] = V(f_)
a.swap("path_stones", "grass_block", 0.10, 6, 3, (slice(0, W), slice(S, S + 1), slice(0, D))); a.vines(0.004, 5, 8, (slice(0, W), slice(S + 1, S + 40), slice(0, D)))
a.spiral(cx, cz - 6, Y - 1, S + 53, "polished_limestone", 1, "gold_block", floors=(S + 18, S + 53)); a.spiral(bx, bz, S, S + 30, "metal_grate", 1, "old_steel", floors=(S + 18, S + 30))

p.chest(a, cx - 3, S + 54, cz - 5, "city", "vault"); p.chest(a, *rooms[2], "city", "chest"); p.chest(a, bx + 14, S + 31, bz + 3, "science", "chest"); p.chest(a, 62, S + 16, 174, "ancient", "chest"); p.chest(a, *pir, "shipwreck", "chest"); p.chest(a, hx - 7, B + 7, hz + 3, "ruin_common", "chest"); (x, z), k = shops[3]; p.chest(a, x, S + 1, z, "settlement", "crate")
p.pad(130, 34, y=104, at=(-30, 0)); p.pad(130, 34, y=104, at=(32, 0))
