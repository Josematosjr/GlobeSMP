"""Ten Thousand Suns: a field of mirrors in rings around one tower. Most still turn to look at it, so the top has never gone dark. Somebody laid
a hundred of them flat before leaving, and from the top of the tower you can see what they drew."""
from land import *

p = Place("earth_ten_thousand_suns", "Ten Thousand Suns", "earth", lat=34.79, lon=-117.04, shift=(-2, 16), r=106, kind="industrial", loot="industrial", lights=16,
          text="Wear the dark glasses. Even at night. Especially at night.")
W, D, H, S = 176, 160, 98, 14
a = p.piece("field", W, H, D, sit="fixed", y=98 - S, base="stone"); a.either = True
V, r = p.num, rng("suns"); CX, CZ = 88, 74; CO, WC, GS = "light_grey_concrete", "white_concrete", "steel_beam"
g = Land(p, a, S, "suns", lambda X, Z: 5 * noise2(W, D, 32, "su") * ease((np.hypot(X - CX, Z - CZ) - 58) / 20), edge=8, rough=22, soft=16, corner=48); X, Z = g.X, g.Z; q = np.hypot(X - CX, Z - CZ); an = np.arctan2(Z - CZ, X - CX)
g.trail([(90, 156), (90, 140), (88, 128), (88, 88)], 2.4, "concrete_tiles"); g.trail([(24, 74), (70, 74)], 1.4, "gravel"); g.trail([(106, 74), (152, 74)], 1.4, "gravel"); hub = q < 18; g.F[hub] = 0; g.taken |= hub; g.paint.append((hub & (q > 15), "concrete_tiles")); g.paint.append((q <= 15, "gravel"))
ty = g.plot(100, 128, 34, 20, 1, y=S); oy = g.plot(56, 130, 24, 14, 1, y=S)
g.done(grass="coarse_dirt", clear=80); 
sandy = g.town & ~g.road & ~hub & (noise2(W, D, 7, "sd") > 0.42); g.top(sandy, "sand"); 
# the mirrors
N = 0
for k, e in enumerate(np.arange(22, 70, 5.4)):
    m = int(2 * np.pi * e / 6.2)
    for i in range(m):
        t = 2 * np.pi * (i + 0.5 * (k % 2)) / m; x, z = CX + e * np.cos(t), CZ + e * np.sin(t); u, v = round(x), round(z)
        if not (6 < u < W - 6 and 6 < v < D - 6) or g.edge[u, v] < 6 or g.road[u - 1:u + 2, v - 1:v + 2].any() or (g.taken[u - 2:u + 3, v - 2:v + 3] & (q[u - 2:u + 3, v - 2:v + 3] > 18)).any(): continue
        y = g.y(u, v); c, s = np.cos(t), np.sin(t); N += 1
        pic = 24 < np.degrees(t) < 156 and 40 < e < 53 or min(np.hypot(x - CX - 27, z - CZ + 32), np.hypot(x - CX + 27, z - CZ + 32)) < 9.5; dead = r.random() < 0.06
        a.box(u, y + 1, v, u, y + (1 if pic else 2), v, GS)
        for j in (-1, 0, 1):
            for w in (-1, 0, 1):
                hh = (y + 2 if pic else y + 3 + w); d = (0.9 * w if not pic else 1.0 * w); i_, k_ = round(x + c * d - s * j), round(z + s * d + c * j)
                if dead and (j + w) % 2: continue
                a.v[i_, hh, k_] = V("light_blue_glass" if pic else "aluminium_block" if (j + w + i) % 3 else "polished_marble")
# the tower
def shell(y0, y1, R0, R1, n, t=1.2):
    for y in range(y0, y1 + 1): R = R0 + (R1 - R0) * (y - y0) / max(1, y1 - y0); a.cyl(CX, y, CZ, R, y, n); a.cyl(CX, y, CZ, R - t, y, "air")
TT = S + 62; shell(S + 1, TT, 6.4, 4.2, CO); a.cyl(CX, S, CZ, 8, S, "smooth_stone"); [a.cyl(CX, y, CZ, 6.7 - (y - S) / 28, y, "orange_concrete", inner=5.4 - (y - S) / 28) for y in range(S + 12, TT - 2, 12)]
a.cyl(CX, TT + 1, CZ, 7.4, TT + 1, "metal_grate"); a.cyl(CX, TT + 2, CZ, 7.4, TT + 2, GS, inner=6.7); a.cyl(CX, TT + 1, CZ, 1.9, TT + 1, "air")
for y in range(TT + 2, TT + 15): a.cyl(CX, y, CZ, 5.2, y, "amber_lamp" if (y - TT) % 5 < 3 else "black_concrete", inner=3.8); [a.v.__setitem__((round(CX + 4.6 * np.cos(t)), y, round(CZ + 4.6 * np.sin(t))), V("black_concrete")) for t in np.arange(8) * np.pi / 4]
a.cyl(CX, TT + 15, CZ, 6.2, TT + 16, WC); a.cyl(CX, TT + 17, CZ, 4, TT + 18, "red_concrete"); a.box(CX, TT + 19, CZ, CX, TT + 26, CZ, GS); a.box(CX, TT + 27, CZ, CX, TT + 27, CZ, "red_glass"); a.cyl(CX, TT + 2, CZ, 3.7, TT + 14, "air")
a.spiral(CX, CZ, S, TT + 1, "metal_grate", 1, GS); a.box(CX - 1, S + 1, CZ + 3, CX + 1, S + 3, CZ + 8, "air"); a.box(CX - 1, TT + 2, CZ + 3, CX + 1, TT + 4, CZ + 5, "air"); a.box(CX - 1, TT + 1, CZ + 2, CX + 1, TT + 1, CZ + 5, "metal_grate"); a.box(CX + 2, TT + 1, CZ - 2, CX + 3, TT + 1, CZ + 2, "metal_grate"); a.cyl(CX, TT + 15, CZ, 3, TT + 15, "lamp")
# the salt: two silver tanks and the pipes, the hall with the turbine
x, z, y = 100, 128, ty; a.room(x, y, z, x + 33, y + 10, z + 19, WC, "concrete_tiles", "corrugated_metal"); [a.box(u, y + 1, e, u, y + 9, e, "orange_concrete") for u in range(x + 3, x + 33, 6) for e in (z, z + 19)]; a.box(x, y + 7, z + 1, x, y + 8, z + 18, "light_blue_glass"); a.box(x, y + 1, z + 7, x, y + 4, z + 10, "air"); [a.box(x - 1 - j, S, z + 7, x - 1 - j, S, z + 10, "concrete_tiles") for j in range(9)]
for u in range(x + 8, x + 27): R = 3.4 if u < x + 18 else 2.6; s, X3, Y3, Z3 = a.near(u, y + 4, z + 9.5, 5); m = (np.abs(X3 - u) < 0.5) & (np.hypot(Y3 - y - 4, Z3 - z - 9.5) <= R); a.v[s][m] = V("blue_concrete" if (u - x) % 5 else "steel_beam")
a.box(x + 9, y + 1, z + 7, x + 25, y + 1, z + 12, CO); a.line((x + 12, y + 7, z + 9), (x + 12, y + 9, z + 9), "copper_block", 0.8); [a.box(u, y + 9, z + 9, u, y + 9, z + 9, "lamp") for u in (x + 5, x + 18, x + 30)]; a.box(x + 28, y + 1, z + 16, x + 31, y + 1, z + 17, "crate"); a.box(x + 30, y + 1, z + 3, x + 32, y + 3, z + 3, "steel_block")
for tx, tz, R in ((146, 126, 6), (147, 143, 6)):
    if g.town[tx - 6:tx + 7, tz - 6:tz + 7].all(): yy = g.y(tx, tz); a.cyl(tx, yy - 2, tz, R + 0.6, yy, CO); a.cyl(tx, yy + 1, tz, R, yy + 8, "aluminium_block"); a.dome(tx, yy + 9, tz, R, WC, 3); a.cyl(tx, yy + 5, tz, R + 0.3, yy + 5, "red_concrete", inner=R - 0.6); a.line((tx - R, yy + 3, tz), (134, S + 3, tz if tz < 146 else 146), "copper_block", 0.5)
x, z, y = 56, 130, oy; a.room(x, y, z, x + 23, y + 5, z + 13, WC, "parquet", WC); a.box(x + 1, y + 2, z, x + 22, y + 4, z, "grey_glass"); a.box(x + 23, y + 1, z + 5, x + 23, y + 3, z + 7, "air"); [a.box(x + 24 + j, S, z + 5, x + 24 + j, S, z + 7, "concrete_tiles") for j in range(8)]; [(a.box(u, y + 1, z + 2, u + 1, y + 1, z + 2, "smooth_stone"), a.box(u, y + 2, z + 2, u, y + 2, z + 2, "exchange_terminal")) for u in (x + 3, x + 8, x + 13)]; a.box(x + 15, y + 1, z + 7, x + 15, y + 4, z + 12, WC); a.box(x + 2, y + 1, z + 11, x + 6, y + 1, z + 11, "orange_wool"); a.box(x + 9, y + 1, z + 9, x + 11, y + 1, z + 10, "parquet"); a.box(x + 8, y + 5, z + 6, x + 8, y + 5, z + 6, "lamp"); [a.box(u, y + 6, v, u, y + 6, v, "solar_glass") for u in range(x + 2, x + 22) for v in range(z + 2, z + 12) if v % 4]; a.box(x + 18, y + 1, z + 11, x + 20, y + 2, z + 11, "crate")
a.box(CX - 6, S + 1, CZ + 9, CX - 6, S + 2, CZ + 12, "copper_block"); a.box(CX + 6, S + 1, CZ + 9, CX + 6, S + 3, CZ + 11, "aluminium_block")
def scrub(x, y, z, k):
    if k % 3 == 0: a.box(x, y, z, x, y + 1 + k % 4, z, "cactus")
    elif k % 3 == 1: a.box(x, y, z, x, y, z, "agave")
    else: a.box(x, y, z, x, y, z, "dead_bush")
g.scatter(60, scrub, gap=2, where=q > 72); [a.lamp(u, S + 1, v, 4, GS, "street_lantern") for u, v in ((85, 100), (91, 116), (85, 126), (94, 142)) if a.v[u, S + 1, v] <= 1]

p.chest(a, CX + 3, TT + 2, CZ, "science", "vault"); p.chest(a, 100 + 31, ty + 1, 128 + 17, "industrial", "chest"); p.chest(a, 56 + 21, oy + 1, 130 + 11, "science", "chest"); p.chest(a, CX - 4, S + 1, CZ, "industrial", "crate")
p.pad(72, 26, y=98, at=(0, 0))
