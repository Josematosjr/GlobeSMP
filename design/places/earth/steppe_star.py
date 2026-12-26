"""Steppe Star: where people learned to leave. A pool deep enough to practise nothing in, with a station standing on its floor; an arm that spins you until
you are heavy; a dome of screens; and in the longest hangar on the plain, under its own fallen roof, a white ship that flew once, alone, and came back."""
from land import *

p = Place("earth_steppe_star", "Steppe Star", "earth", lat=45.96, lon=63.3, shift=(0, 0), r=124, kind="industrial", loot="science", lights=16,
          text="She went round twice with nobody on board. The seats were warm.")
W, D, H, S = 212, 184, 78, 24
a = p.piece("base", W, H, D, sit="fixed", y=108 - S, base="stone"); a.either = True
V, r = p.num, rng("steppe"); CO, GS, WC, LG = "grey_concrete", "steel_beam", "white_concrete", "light_grey_concrete"
g = Land(p, a, S, "steppe", lambda X, Z: 3 * noise2(W, D, 44, "ss"), edge=9, rough=24, soft=20, corner=54); X, Z = g.X, g.Z
RD = "concrete_tiles"
g.trail([(106, 180), (106, 150), (106, 118), (106, 92)], 3.4, RD, blend=8); g.trail([(20, 104), (60, 106), (106, 106), (150, 106), (194, 104)], 2.6, RD, blend=8); g.trail([(106, 106), (120, 88), (146, 84)], 2, RD); 
hy = g.plot(26, 22, 104, 50, 2, y=S); py = g.plot(118, 118, 52, 38, 2, y=S); cy = g.plot(38, 118, 40, 40, 2, y=S); my = g.plot(146, 62, 34, 34, 1, y=S); ty = g.plot(152, 22, 26, 26, 1, y=S, name=CO); g.plot(96, 74, 22, 18, 1, y=S, name=RD); g.plot(100, 90, 12, 8, 0, y=S)
g.done(grass="steppe_grass", clear=52); FL = S
# the hangar, its roof on the ship
x, z, y = 28, 24, hy; WW, DD, HH = 99, 45, 30
a.box(x, y, z, x + WW, y, z + DD, "concrete_tiles"); [a.box(x, y + 1, e, x + WW, y + HH, e, "light_blue_concrete") for e in (z, z + DD)]; a.box(x, y + 1, z, x, y + HH, z + DD, "light_blue_concrete"); [a.box(u, y + 1, e, u + 1, y + HH + 2, e, WC) for u in range(x, x + WW, 9) for e in (z - 1, z + DD + 1)]; [a.box(u, yy, e, u + 5, yy + 3, e, "light_blue_glass") for u in range(x + 3, x + WW - 5, 9) for yy in (y + 8, y + 20) for e in (z, z + DD)]
fall = noise2(W, D, 26, "roof") * 1.0 + np.exp(-((X - 86) / 20) ** 2 - ((Z - 40) / 18) ** 2) * 0.7
for u in range(x, x + WW + 1):
    for v in range(z, z + DD + 1):
        h = y + HH + 1 + round(5 * np.sqrt(max(0, 1 - ((v - z - DD / 2) / (DD / 2 + 0.6)) ** 2)))
        if fall[u, v] < 0.78: a.v[u, h, v] = V("corrugated_metal" if u % 9 else GS)
        elif u % 9 == 0 and fall[u, v] < 1.05: a.v[u, h, v] = V(GS)
        elif r.random() < 0.13 and not 47 < u < 106: a.v[u, y + 1, v] = V("corrugated_metal")
[a.box(x + WW, y + 1, v, x + WW, y + HH, v, GS) for v in (z, z + 1, z + DD - 1, z + DD)]; a.box(x + WW, y + HH - 3, z, x + WW, y + HH, z + DD, "light_blue_concrete"); [a.box(x + WW, y + 1, v, x + WW, y + HH - 4, v, "light_blue_concrete") for v in range(z + 2, z + 11)]
# the ship: 56 long, white above, black below, wings swept back
sz = z + DD // 2; sx = 48; L = 56; X1, Y1, Z1 = a.X, a.Y, a.Z; t = (X1 - sx) / L; ok = (t >= 0) & (t <= 1); nose = np.clip((1 - t) / 0.22, 0, 1) ** 0.6; R = 5.6 * nose; yc = y + 9 - 1.6 * (1 - nose); dz = np.abs(Z1 - sz)
body = ok & ((dz / np.maximum(0.3, R)) ** 2.6 + (np.abs(Y1 - yc) / np.maximum(0.3, R)) ** 2.4 <= 1); a.v[body] = V(WC); wing = ok & (t < 0.82) & (np.abs(Y1 - y - 5) < 1.1) & (dz <= np.where(t < 0.42, 17 - 10 * t, np.maximum(0, 13 - (t - 0.42) * 24))); a.v[wing] = V(WC); a.v[(wing | body) & (Y1 <= y + 4.9)] = V("black_concrete"); a.v[body & (t > 0.93)] = V("grey_concrete"); a.v[wing & (Y1 > y + 5) & (np.abs(dz - (17 - 10 * t)) < 1) & (t < 0.42)] = V("black_concrete")
tail = (dz < 0.6) & (Y1 > y + 13) & (Y1 < y + 27) & (X1 > sx - 2 + (Y1 - y - 13) * 0.35 - 2) & (X1 < sx + 15 - (Y1 - y - 13) * 0.62); a.v[tail] = V(WC); a.v[tail & (Y1 > y + 23)] = V("red_concrete")
inn = ok & (t < 0.8) & (t > 0.05) & ((dz / 4.2) ** 2.6 + (np.abs(Y1 - yc) / 4.2) ** 2.4 <= 1) & (Y1 > y + 5); a.v[inn] = 1; a.v[inn & (Y1 < y + 7)] = V("light_grey_concrete"); a.v[inn & (Y1 < y + 7) & (np.abs(Z1 - sz) < 1)] = V("metal_grate")
a.box(sx + 16, y + 14, sz - 3, sx + 34, y + 16, sz + 3, "air")                    # bay doors open
[a.box(sx + 16, y + 14 + h, sz + s * (5 + h), sx + 34, y + 14 + h, sz + s * (5 + h), WC) for s in (-1, 1) for h in range(3)]
a.box(sx + 45, y + 11, sz - 4, sx + 47, y + 12, sz + 4, "black_glass"); a.box(sx + 43, y + 7, sz - 3, sx + 45, y + 11, sz + 3, "air"); a.box(sx + 43, y + 6, sz - 3, sx + 45, y + 6, sz + 3, "light_grey_concrete"); [a.box(sx + 44, y + 7, sz + s * 2, sx + 44, y + 7, sz + s * 2, "orange_wool") for s in (-1, 1)]; a.box(sx + 46, y + 7, sz - 2, sx + 46, y + 8, sz + 2, "exchange_terminal"); a.box(sx + 41, y + 7, sz - 1, sx + 43, y + 9, sz + 1, "air")
for i, j in ((9, -3), (9, 3), (13, 0)): [a.v.__setitem__((sx - k, yy, zz), V(GS)) for k in range(1, 4) for yy in range(y + i - 2, y + i + 3) for zz in range(sz + j - 2, sz + j + 3) if np.hypot(yy - y - i, zz - sz - j) <= 1.3 + k * 0.3]
[a.box(u, y + 1, sz + s, u + 1, y + 4, sz + s, "yellow_concrete") for u, s in ((sx + 4, -6), (sx + 4, 6), (sx + 40, 0))]
                                                                 # stairs up to the hatch
for j in range(7): a.box(sx + 30 - j, y + 1, sz + 12, sx + 30 - j, y + 1 + j, sz + 13, "yellow_concrete"); a.box(sx + 30 - j, y + 2 + j, sz + 12, sx + 30 - j, y + 5 + j, sz + 13, "air")
a.box(sx + 20, y + 7, sz + 4, sx + 23, y + 7, sz + 13, "metal_grate"); a.box(sx + 20, y + 8, sz + 3, sx + 23, y + 11, sz + 13, "air"); a.box(sx + 20, y + 6, sz + 3, sx + 23, y + 7, sz + 5, "metal_grate"); a.box(sx + 20, y + 7, sz + 3, sx + 23, y + 7, sz + 3, "air"); [a.box(sx + u, y + 1, sz + 13, sx + u, y + 6, sz + 13, GS) for u in (20, 23)]
for u, v, n in ((34, 30, "crate"), (36, 62, "barrel"), (112, 30, "crate"), (108, 62, "steel_block"), (92, 63, "crate")): a.box(u, y + 1, v, u + 1, y + 1 + u % 2, v + 1, n)
[a.box(u, y + 1, z + DD - 2, u, y + 1, z + DD - 2, "amber_lamp") for u in range(x + 6, x + WW, 14)]; a.box(x + 60, y + 1, z + DD, x + 63, y + 4, z + DD, "air")
# the pool, and the station on its floor
x, z, y = 120, 120, py; a.room(x, y, z, x + 47, y + 16, z + 33, WC, "white_concrete"); a.box(x, y + 16, z, x + 47, y + 16, z + 33, "corrugated_metal"); a.box(x + 5, y + 16, z + 8, x + 42, y + 16, z + 25, "light_blue_glass"); [a.box(u, y + 5, e, u + 4, y + 12, e, "light_blue_glass") for u in range(x + 4, x + 44, 8) for e in (z, z + 33)]; a.box(x, y + 1, z + 5, x, y + 4, z + 8, "air"); PB = 4
a.box(x + 5, PB - 1, z + 5, x + 42, y, z + 28, "mosaic_blue"); a.box(x + 6, PB, z + 6, x + 41, y - 1, z + 27, "water"); a.box(x + 6, y, z + 6, x + 41, y, z + 27, "air"); [a.box(x + 5, yy, v, x + 5, yy, v + 1, "azure_lamp") for yy in (8, 15) for v in range(z + 8, z + 26, 5)]; [a.box(x + 42, yy, v, x + 42, yy, v + 1, "azure_lamp") for yy in (8, 15) for v in range(z + 8, z + 26, 5)]
def can(x0, x1, yc, zc, R, n="aluminium_block"):
    for u in range(x0, x1 + 1): s, X3, Y3, Z3 = a.near(u, yc, zc, R + 1); d = np.hypot(Y3 - yc, Z3 - zc); m = np.abs(X3 - u) < 0.5; a.v[s][m & (d <= R)] = V(n if (u - x0) % 5 else "yellow_concrete"); a.v[s][m & (d <= R - 1)] = V("water") if x0 < u < x1 else V(n)
can(x + 10, x + 24, PB + 5, z + 16, 3.2); can(x + 27, x + 37, PB + 6, z + 16, 2.8, WC); a.box(x + 24, PB + 5, z + 15, x + 27, PB + 6, z + 17, GS); a.box(x + 24, PB + 5, z + 16, x + 27, PB + 6, z + 16, "water"); a.box(x + 15, PB + 4, z + 19, x + 17, PB + 6, z + 20, "water"); a.box(x + 16, PB + 7, z + 9, x + 17, PB + 7, z + 13, GS); a.box(x + 13, PB + 7, z + 8, x + 20, PB + 7, z + 9, "solar_glass"); a.box(x + 31, PB + 9, z + 15, x + 32, PB + 11, z + 17, GS); a.box(x + 28, PB + 12, z + 15, x + 35, PB + 12, z + 17, "solar_glass"); a.box(x + 12, PB + 8, z + 15, x + 13, PB + 8, z + 16, "water")
[a.box(x + 6, y - 1 - j, z + 6 + j, x + 7, y - 1 - j, z + 6 + j, "metal_grate") for j in range(4)]; a.box(x + 38, y - 1, z + 24, x + 41, y - 1, z + 27, "metal_grate"); a.box(x + 20, y + 13, z + 1, x + 21, y + 13, z + 32, "yellow_concrete"); a.box(x + 20, y + 6, z + 14, x + 20, y + 12, z + 14, GS); a.box(x + 19, y + 3, z + 13, x + 21, y + 5, z + 15, "white_concrete"); [a.box(x + 44, y + 1, v, x + 44, y + 2, v, "orange_concrete") for v in range(z + 10, z + 24, 3)]; [a.box(u, y + 15, v, u, y + 15, v, "lamp") for u in (x + 3, x + 44) for v in (z + 4, z + 29)]
# the arm that makes you heavy
x, z, y = 58, 138, cy; a.cyl(x, y, z, 19, y, "smooth_stone"); a.cyl(x, y + 1, z, 19, y + 9, "blue_concrete"); a.cyl(x, y + 1, z, 17.6, y + 9, "air"); a.cyl(x, y + 7, z, 19, y + 8, "light_blue_glass", inner=17.6); a.dome(x, y + 10, z, 19, "copper_roof", 7, shell=1.2); a.cyl(x, y, z, 17, y, "checker_tiles", inner=12); a.cyl(x, y + 1, z, 2.6, y + 5, LG); a.line((x - 9, y + 6, z - 5), (x + 13, y + 6, z + 7), "orange_concrete", 1.0); a.box(x + 12, y + 4, z + 6, x + 15, y + 8, z + 9, WC); a.box(x + 13, y + 5, z + 7, x + 14, y + 7, z + 8, "air"); a.box(x + 13, y + 5, z + 9, x + 14, y + 6, z + 9, "air"); a.box(x - 11, y + 5, z - 7, x - 9, y + 7, z - 5, "steel_block"); a.box(x - 1, y + 1, z - 19, x + 1, y + 3, z - 17, "air"); a.box(x - 1, S, z - 30, x + 1, S, z - 18, RD); a.box(x, y + 16, z, x, y + 16, z, "lamp"); [a.box(x + i, y + 1, z + j, x + i, y + 1, z + j, "amber_lamp") for i, j in ((0, 15), (-15, 0), (15, 0))]; a.flight(x + 13, y + 1, z + 13, 0, -1, 4, "yellow_concrete", 1)
# mission control: a round room, one wall all sky
x, z, y = 163, 79, my; a.cyl(x, y, z, 15.6, y, "smooth_stone"); a.cyl(x, y + 1, z, 15, y + 5, WC); a.dome(x, y + 6, z, 15, "steel_block", 10); a.dome(x, y + 6, z, 13.8, "black_concrete", 9); a.dome(x, y + 6, z, 12.8, "air", 8); a.cyl(x, y + 1, z, 13.4, y + 6, "air"); a.cyl(x, y, z, 13.4, y, "parquet")
s, X3, Y3, Z3 = a.near(x, y + 6, z, 14, 10); star = (a.v[s] == V("black_concrete")) & (Y3 > y + 5) & (noise3(W, H, D, 2, "stars")[s] > 0.84); a.v[s][star] = V("lumite_lamp")
for R in (5, 8, 11): [a.box(round(x + R * np.cos(t)), y + 1, round(z + R * np.sin(t)), round(x + R * np.cos(t)), y + 1, round(z + R * np.sin(t)), LG) or (a.box(round(x + R * np.cos(t)), y + 2, round(z + R * np.sin(t)), round(x + R * np.cos(t)), y + 2, round(z + R * np.sin(t)), "exchange_terminal") if k % 3 == 0 else None) for k, t in enumerate(np.arange(-1.2, 1.2, 0.8 / R))]
a.box(x - 16, y + 1, z + 4, x - 12, y + 3, z + 6, "air"); a.box(x - 20, S, z + 4, x - 14, S, z + 6, RD); a.cyl(x, y + 1, z, 1.6, y + 1, "smooth_stone"); a.dome(x, y + 4, z, 1.6, "azure_lamp", up=False); a.box(x, y + 2, z, x, y + 2, z, GS)
# engines on a test stand; rockets on a lawn
x, z, y = 165, 35, ty; [a.box(x + i * 8, y + 1, z + j * 8, x + i * 8 + 1, y + 22, z + j * 8 + 1, GS) for i in (-1, 1) for j in (-1, 1)]; [a.box(x - 8, y + h, z - 8, x + 9, y + h, z + 9, "metal_grate") for h in (12, 22)]; a.box(x - 5, y + 12, z - 5, x + 6, y + 12, z + 6, "air"); a.cone(x, y + 5, z, 4.4, y + 12, "copper_block", 1.8); a.cone(x, y + 5, z, 3.4, y + 11, "air", 1); a.cyl(x, y + 13, z, 3.4, y + 25, WC); a.cyl(x, y + 16, z, 3.6, y + 17, "red_concrete"); a.cone(x, y - 1, z, 5, y + 1, "black_concrete", 3); a.spiral(x + 6, z - 6, y, y + 12, "metal_grate", 1, GS, floors=(y + 12,)); a.box(x + 5, y + 13, z - 7, x + 8, y + 15, z - 4, "air")
for k, (u, v, h, c, d) in enumerate(((88, 160, 26, WC, "red_concrete"), (124, 166, 18, "green_concrete", "yellow_concrete"), (92, 146, 14, "red_concrete", WC))):
    yy = g.y(u, v); a.cyl(u, yy, v, 4.6, yy + 1, LG); a.cyl(u, yy + 4, v, 2.3, yy + h, c); a.cone(u, yy + 2, v, 3, yy + 4, GS, 2); a.cone(u, yy + h, v, 2.3, yy + h + 7, d, 0.2); a.cyl(u, yy + h // 2, v, 2.4, yy + h // 2 + 1, d); [a.line((u + i * 2, yy + 9, v + j * 2), (u + i * 4, yy + 2, v + j * 4), d, 0.4) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))]
u, v = 106, 83; a.cone(u, S + 1, v, 4, S + 3, "polished_granite", 3); a.curve(lambda t: (u + 2.5 * np.sin(t * 2.2), S + 3 + 30 * t, v), "aluminium_block", 120, 0.8); a.box(u + 2, S + 33, v - 1, u + 4, S + 37, v + 1, "gold_block"); a.box(u + 3, S + 38, v, u + 3, S + 39, v, "gold_block")
def plain(x, y, z, k):
    if k % 5 == 0: a.tree(x, y, z, 0.9, "birch_log", "birch_leaves", k)
    elif k % 5 == 1: a.cyl(x, y, z, 1.3, y, "granite")
    else: a.box(x, y, z, x, y, z, "berry_bush")
g.scatter(40, plain, gap=2)
for u, v in zip(*np.nonzero(g.town & ~g.taken & ~g.road & (r.random((W, D)) < 0.13))): yy = g.H[u, v]; a.v[u, yy + 1, v] = V(("dry_grass", "tall_grass", "poppy", "dry_grass", "tulip")[(u + v * 3) % 5]) if a.v[u, yy + 1, v] == 1 else a.v[u, yy + 1, v]
[a.lamp(u, g.y(u, v) + 1, v, 5, GS, "street_lantern") for u, v in ((100, 170), (112, 142), (100, 124), (40, 100), (76, 112), (134, 112), (170, 101)) if a.v[u, g.y(u, v) + 1, v] < 2 and not g.road[u, v]]

p.chest(a, sx + 43, hy + 7, sz + 3, "science", "vault"); p.chest(a, 120 + 36, PB + 5, 120 + 16, "science", "chest"); p.chest(a, 58 + 13, cy + 5, 138 + 7, "science", "chest"); p.chest(a, 163 - 12, my + 1, 79 - 3, "industrial", "chest"); p.chest(a, 165 - 6, ty + 13, 35 + 7, "industrial", "crate")
p.pad(92, 30, y=108, at=(0, 0))
