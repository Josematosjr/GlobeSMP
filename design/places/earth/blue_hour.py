"""Blue Hour Station: a power station in the marshes that was switched off in good order, on a Tuesday, by people who then ran. One cooling tower stands,
the other sat down. The pool under the reactor hall still gives off its own light, and the wood on that side of the fence never turns green again."""
from land import *

p = Place("earth_blue_hour", "Blue Hour Station", "earth", lat=51.33, lon=30.17, shift=(30, 22), r=118, kind="industrial", loot="industrial", lights=14,
          text="All dials read zero. That is what frightened them.")
W, D, H, S = 200, 180, 100, 20
a = p.piece("station", W, H, D, sit="fixed", y=108 - S, base="stone"); a.either = True
V, r = p.num, rng("blue"); CO, OC, GS, WC = "grey_concrete", "old_concrete", "steel_beam", "white_concrete"
g = Land(p, a, S, "blue", lambda X, Z: 3 * noise2(W, D, 36, "bh"), edge=9, rough=24, soft=18, corner=46); X, Z = g.X, g.Z
AS = "path_stones"
g.trail([(100, 176), (100, 150), (98, 122), (98, 100)], 3, AS); g.trail([(98, 118), (60, 116), (44, 104)], 2, AS); g.trail([(98, 118), (140, 118), (158, 108)], 2, AS); g.trail([(58, 116), (56, 92)], 1.8, AS)
T1, T2 = (44, 66, 25), (44, 134, 24)
for x, z, R in (T1, T2): m = np.hypot(X - x, Z - z) < R + 4; g.F[m] = 0; g.taken |= m
hy = g.plot(82, 34, 40, 62, 2, y=S); my = g.plot(126, 40, 46, 34, 2, y=S); ay = g.plot(112, 126, 34, 18, 1, y=S); sy = g.plot(140, 82, 34, 24, 1, y=S, name="gravel")
g.done(grass="grass_block", clear=78)
# cooling towers: a waist, legs crossed at the bottom, a cold garden inside
def cool(x, z, R, cut=None):
    c = 31.6 * R / 24; rr = np.hypot(X - x, Z - z); t = np.arctan2(Z - z, X - x); n = noise2(W, D, 12, ("ct", x))
    for h in range(0, 63):
        e = R * 14 / 24 * np.sqrt(1 + ((h - 44) / c) ** 2); m = (rr <= e) & (rr > e - 1.5); y = S + 1 + h
        if h < 7: m &= (np.abs(((np.degrees(t) + h * 1.6) % 12) - 6) < 1.5) | (np.abs(((np.degrees(t) - h * 1.6) % 12) - 6) < 1.5)
        if cut is not None: m &= h < cut + 26 * n + 16 * np.cos(t - 0.8)
        a.v[:, y][m] = V("light_grey_concrete" if h % 9 else "grey_concrete")
        if cut is None and h in (55, 56, 59, 60): a.v[:, y][m & ((np.degrees(t) // 15) % 2 == 0)] = V("red_concrete")
    b = rr < R - 2.4; a.v[:, S][b] = V("water"); a.v[:, S - 1][b] = V("mud"); pads = b & ((np.abs(X - x) < 1.6) | (np.abs(Z - z) < 1.6) | (rr < 5)); a.v[:, S][pads] = V("concrete_tiles"); [a.v[:, S].__setitem__(b & (rr > R - 4), V("concrete_tiles"))]
    return rr, b & ~pads
rr, wet = cool(*T1); a.v[:, S + 1][wet & (r.random((W, D)) < 0.25) & (rr < T1[2] - 4)] = V("lily_pad"); x, z, _ = T1; a.tree(x, S + 1, z, 1.5, "birch_log", "birch_leaves", 4); [a.lamp(x + i * 6, S + 1, z + j * 6, 2, GS, "azure_lamp") for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))]
rr, wet = cool(*T2, cut=8); x, z, R = T2
for k in range(130):                                                 # what sat down
    e, t = r.random() * (R + 7), r.random() * 6.28; u, v = round(x + e * np.cos(t)), round(z + e * np.sin(t)); s = int(r.integers(0, 3)); y = g.y(min(W - 1, max(0, u)), min(D - 1, max(0, v)))
    if g.town[u, v] and not g.road[u, v] and a.v[u, y + 1, v] <= 1: a.box(u, y + 1, v, u + s, y + 1 + s // 2, v + int(r.integers(0, 2)), "light_grey_concrete")
# the reactor block: hall, pool with its own light, crane; a red and white stack
x, z, y = 84, 36, hy; a.room(x, y, z, x + 35, y + 34, z + 34, WC, "concrete_tiles", CO)
for h in (11, 23, 34): a.walls(x, y + h, z, x + 35, y + h, z + 34, "blue_concrete")
[a.box(u, y + 14, e, u + 1, y + 20, e, "light_blue_glass") for u in range(x + 4, x + 32, 5) for e in (z, z + 34)]; hole = noise3(W, H, D, 7, "wall") + (a.Y > y + 18) * 0.15; m = (a.X > x + 26) & (a.X <= x + 35) & (a.Z < z + 14) & (a.Z >= z) & (a.Y > y + 9) & (a.Y <= y + 34) & (hole > 0.62); a.v[m & ((a.X == x + 35) | (a.Z == z) | (a.Y == y + 34))] = 1
P0, P1 = (x + 8, z + 8), (x + 26, z + 24); a.box(P0[0] - 1, 2, P0[1] - 1, P1[0] + 1, y - 1, P1[1] + 1, "light_blue_concrete"); a.box(P0[0] - 1, y, P0[1] - 1, P1[0] + 1, y, P1[1] + 1, "aluminium_block"); a.box(P0[0], 4, P0[1], P1[0], y - 1, P1[1], "water"); a.box(P0[0], y, P0[1], P1[0], y, P1[1], "air"); a.box(P0[0], 3, P0[1], P1[0], 3, P1[1], "azure_lamp"); [a.box(u, 4, v, u, 9, v, "azure_lamp" if (u + v) % 4 else "lumite_lamp") for u in range(P0[0] + 4, P1[0] - 3, 2) for v in range(P0[1] + 4, P1[1] - 3, 2)]
[a.box(u, yy, v, u, yy, v, "azure_lamp") for yy in (y - 1, y - 6) for u in range(P0[0] - 1, P1[0] + 2) for v in range(P0[1] - 1, P1[1] + 2) if (u in (P0[0] - 1, P1[0] + 1) or v in (P0[1] - 1, P1[1] + 1)) and (u + v) % (2 if yy == y - 1 else 4) == 0]; a.walls(P0[0] - 1, y + 1, P0[1] - 1, P1[0] + 1, y + 1, P1[1] + 1, "yellow_concrete"); a.box(P0[0] - 1, y + 1, P0[1] + 7, P0[0] - 1, y + 1, P0[1] + 9, "air"); a.box(P0[0], y, P0[1] + 7, P1[0], y, P0[1] + 9, "metal_grate"); a.box(P0[0], y - 1, P0[1], P0[0] + 1, y - 1, P0[1] + 3, "metal_grate"); a.box(P1[0] + 1, y + 1, P0[1] + 7, P1[0] + 1, y + 1, P0[1] + 9, "air"); a.box(P0[0] - 1, y + 1, P0[1] + 1, P0[0] - 1, y + 1, P0[1] + 2, "air")
a.box(x + 1, y + 26, z + 14, x + 34, y + 27, z + 16, "yellow_concrete"); a.box(x + 15, y + 24, z + 12, x + 20, y + 28, z + 18, "orange_concrete"); a.box(x + 17, y + 12, z + 15, x + 17, y + 24, z + 15, GS); a.box(x + 16, y + 10, z + 14, x + 18, y + 11, z + 16, "steel_block"); [a.box(u, y + 34, v, u, y + 34, v, "lamp") for u in (x + 6, x + 17) for v in (z + 6, z + 28)]
a.box(x + 14, y + 1, z + 34, x + 17, y + 5, z + 34, "air"); a.box(x + 14, y, z + 35, x + 17, y, z + 60, "concrete_tiles"); [a.box(x + u, y + 1, z + 30, x + u + 1, y + 1 + u % 3, z + 31, "yellow_concrete") for u in (24, 27, 30)]
kx, kz = x + 30, z + 44; [a.cyl(kx, y + 1 + h, kz, 4.6 - h / 34, y + 1 + h, "red_concrete" if (h // 8) % 2 else WC) for h in range(70)]; a.cyl(kx, y + 1, kz, 1.6, y + 71, "air"); a.cyl(kx, y + 30, kz, 5.4, y + 30, "metal_grate", inner=3.6); a.box(kx, y + 72, kz - 2, kx, y + 72, kz - 2, "red_glass")
# control room above the door side: a half ring of dials
cx, cz = x + 6, z + 46; a.box(x, y, z + 36, x + 12, y + 8, z + 58, WC); a.box(x + 1, y + 1, z + 37, x + 11, y + 7, z + 57, "air"); a.box(x, y, z + 36, x + 12, y, z + 58, "checker_tiles"); a.box(x + 12, y + 1, z + 45, x + 12, y + 3, z + 47, "air"); [a.box(x + 12, y + 3, v, x + 12, y + 5, v + 2, "cottage_window_lit") for v in (z + 38, z + 51)]
for v in range(z + 38, z + 57): b = 1 + int(2.2 * (abs(v - z - 47) / 9) ** 2); a.box(x + b, y + 1, v, x + b, y + 5, v, "light_grey_concrete"); a.box(x + b, y + 3, v, x + b, y + 3, v, ("amber_lamp", "red_glass", "azure_lamp", "white_concrete")[v % 4]); a.box(x + b, y + 5, v, x + b, y + 5, v, "exchange_terminal" if v % 3 == 0 else "light_grey_concrete")
[a.box(x + 6, y + 1, v, x + 6, y + 1, v, "smooth_stone") for v in range(z + 41, z + 54) if v % 5]; a.box(x + 8, y + 1, z + 47, x + 8, y + 1, z + 47, "red_wool"); a.box(x + 6, y + 8, z + 47, x + 6, y + 8, z + 47, "lamp"); a.box(x + 10, y + 1, z + 38, x + 11, y + 2, z + 38, "crate")
# the turbine hall
x, z, y = 128, 42, my; a.room(x, y, z, x + 41, y + 15, z + 29, "yellow_concrete", "concrete_tiles", "corrugated_metal"); a.box(x, y + 10, z, x + 41, y + 12, z, "light_blue_glass"); a.box(x, y + 10, z + 29, x + 41, y + 12, z + 29, "light_blue_glass"); [a.box(u, y + 1, e, u, y + 14, e, GS) for u in range(x, x + 42, 7) for e in (z, z + 29)]; a.box(x, y + 1, z + 13, x, y + 4, z + 16, "air"); a.box(119, y + 1, 55, 128, y + 4, 58, "air"); a.box(119, y, 55, 128, y, 58, "concrete_tiles"); a.box(119, y + 5, 54, 128, y + 5, 59, WC); a.box(120, y + 1, 54, 127, y + 4, 54, "light_blue_glass"); a.box(120, y + 1, 59, 127, y + 4, 59, "light_blue_glass"); a.box(x + 18, y + 1, z + 29, x + 21, y + 4, z + 29, "air")
for v0 in (z + 7, z + 21):
    for u in range(x + 8, x + 36): R = (4.2, 3.4, 4.2, 2.6)[(u - x - 8) // 7]; s, X3, Y3, Z3 = a.near(u, y + 4, v0, 5); a.v[s][(np.abs(X3 - u) < 0.5) & (np.hypot(Y3 - y - 4, Z3 - v0) <= R) & (Y3 > y)] = V(("green_concrete", "light_grey_concrete")[(u - x - 8) % 7 == 0])
    a.box(x + 14, y + 8, v0, x + 14, y + 13, v0, "copper_block"); a.box(x + 22, y + 8, v0, x + 22, y + 13, v0, "copper_block")
[a.box(u, y + 15, z + 14, u, y + 15, z + 14, "lamp") for u in range(x + 5, x + 40, 9)]; a.box(x + 38, y + 1, z + 2, x + 40, y + 2, z + 3, "crate"); a.box(x + 16, y + 1, z + 14, x + 16, y + 1, z + 15, "barrel")
# offices with a picture in small stones
x, z, y = 112, 126, ay; a.room(x, y, z, x + 33, y + 12, z + 15, WC, "parquet", CO); a.box(x + 1, y + 6, z + 1, x + 32, y + 6, z + 14, "parquet"); [a.box(u, yy, e, u + 2, yy + 1, e, "cottage_window_lit" if (u * yy) % 5 == 0 else "cottage_window") for u in range(x + 2, x + 31, 5) for yy in (y + 2, y + 8) for e in (z + 15,)]; a.box(x, y + 1, z + 6, x, y + 3, z + 8, "air"); [a.box(x - 1 - j, S, z + 6, x - 1 - j, S, z + 8, "concrete_tiles") for j in range(9)]
sun = lambda i, j: ("yellow_concrete" if np.hypot(i - 9, j - 7) < 2.6 else "orange_concrete" if (np.hypot(i - 9, j - 7) < 9 and int(np.degrees(np.arctan2(j - 7, i - 9)) // 15) % 2 == 0) else "light_blue_concrete" if j > 3 else "blue_concrete"); [a.box(x + 2 + i, y + 1 + j, z, x + 2 + i, y + 1 + j, z, sun(i % 22, j) if i < 20 else ("green_concrete", "white_concrete", "red_concrete")[(i + j) % 3]) for i in range(30) for j in range(11)]
a.spiral(x + 29, z + 11, y, y + 6, "parquet", 1, GS); [(a.box(u, y + 1 + f, z + 4, u + 1, y + 1 + f, z + 4, "oak_planks"), a.box(u, y + 1 + f, z + 6, u, y + 1 + f, z + 6, "red_wool")) for u in (x + 5, x + 11, x + 17, x + 23) for f in (0, 6)]; [a.box(u, y + yy, z + 7, u, y + yy, z + 7, "lamp") for u in (x + 8, x + 20) for yy in (6, 12)]; a.box(x + 2, y + 7, z + 12, x + 2, y + 8, z + 13, "bookshelf")
# transformers and the wires that go to nowhere
x, z, y = 140, 82, sy
for u, v in ((x + 4, z + 4), (x + 15, z + 4), (x + 26, z + 4), (x + 9, z + 15), (x + 21, z + 15)): a.box(u, y + 1, v, u + 4, y + 4, v + 4, "light_grey_concrete"); a.box(u, y + 2, v, u + 4, y + 2, v + 4, "corrugated_metal"); [a.box(u + i, y + 5, v + 2, u + i, y + 7, v + 2, "brown_concrete") for i in (0, 2, 4)]
for u in (x + 2, x + 31): [a.line((u, y + 1, z + 20 + s), (u, y + 20, z + 21), GS, 0.4) for s in (0, 3)]; a.box(u, y + 16, z + 16, u, y + 16, z + 23, GS)
for s in (16, 23): a.line((x + 2, y + 16, z + s), (x + 16, y + 13, z + s), "black_concrete", 0.2); a.line((x + 16, y + 13, z + s), (x + 31, y + 16, z + s), "black_concrete", 0.2)
[a.box(u, y + 1, v, u, y + 2, v, GS) for u in range(x, x + 34, 3) for v in (z, z + 23) if not 12 < u - x < 18]
# the wood that stays autumn, and what grows by the broken wall
near = np.hypot(X - 120, Z - 36)
def wood(x, y, z, k):
    e = near[x, z]
    if e < 26: (a.box(x, y, z, x, y, z, ("glow_shroom", "coil_fern", "glow_shroom")[k % 3]) if k % 3 else a.tree(x, y, z, 1.0, "duskwood_log", "glassleaf_leaves", k))
    elif e < 80 and z < 82: a.tree(x, y, z, 0.9 + k % 4 / 5, "maple_log", "maple_leaves" if k % 5 else "crimson_leaves", k, bare=k % 7 == 0)
    elif k % 2: a.tree(x, y, z, 1 + k % 3 / 4, "birch_log", "birch_leaves", k)
    else: a.pine(x, y, z, 11 + k % 6)
g.scatter(120, wood, gap=2); g.top((near < 86) & (Z < 84) & ~g.taken & ~g.road & g.town, "autumn_grass"); g.plants(0.16, ("tall_grass", "fern", "daisy", "dry_grass"))
for k, (u, v, c) in enumerate(((104, 150, "red_concrete"), (92, 158, "white_concrete"))): a.car(u, g.y(u, v) + 1, v, "z", c, k) if g.town[u, v] else None
[a.lamp(u, g.y(u, v) + 1, v, 5, GS, "street_lantern") for u, v in ((105, 160), (93, 130), (105, 112), (72, 121), (128, 122)) if a.v[u, g.y(u, v) + 1, v] < 2 and not g.road[u, v]]

p.chest(a, 84 + 31, hy + 1, 36 + 28, "science", "vault"); p.chest(a, 84 + 9, hy + 1, 36 + 39, "industrial", "chest"); p.chest(a, 128 + 39, my + 1, 42 + 26, "industrial", "chest"); p.chest(a, T1[0] + 2, S + 1, T1[1] + 3, "wild", "crate"); p.chest(a, 112 + 3, ay + 7, 126 + 3, "settlement", "crate")
p.pad(82, 28, y=108, at=(0, 0))
