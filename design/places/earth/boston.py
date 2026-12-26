"""Boston: brick on brick. Bow fronts climbing to a golden dome, a steeple that once held two lanterns, a market under a copper dome,
a ball park with one enormous green wall, a frigate still tied to her wharf, and a harbour that tastes faintly of tea."""
from town import *
from craft import ship
from city import Building, Ground, front, mounds

p = Place("earth_boston", "Boston", "earth", lat=42.36, lon=-71.05, shift=(118, 150), r=205, kind="city", loot="city", lights=34,
          text="One lamp if they come by land, two if by sea. Nobody ever agreed on a sign for the sky.")
W, D, H, S = 330, 292, 130, 14
a = p.piece("city", W, H, D, sit="fixed", y=98 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "boston", edge=12, rough=30)
X, Z, r = g.X, g.Z, rng("boston")
SX = lambda z: 56 + 3 * np.sin(z / 27.0)
g.town &= X > SX(Z); g.taken = ~g.town; a.v[(~g.town)[:, None, :] & np.ones((1, H, 1), bool)] = 0
XS, ZS = np.array([72, 112, 152, 196, 240, 284]), np.array([28, 68, 108, 150, 210, 256])
HF = g.relief(mounds((196, 74, 20, 74), (92, 256, 9, 44), (104, 48, 7, 40)), XS, ZS); lay = g.top
garden = (X > 158) & (X < 278) & (Z > 156) & (Z < 204); field = (X > 202) & (Z > 214) ; market = (X > 78) & (X < 146) & (Z > 114) & (Z < 144)
road, walk = np.zeros((W, D), bool), np.zeros((W, D), bool)
for c in XS: walk |= np.abs(X - c) <= 5; road |= np.abs(X - c) <= 3
for c in ZS: walk |= np.abs(Z - c) <= 5; road |= np.abs(Z - c) <= 3
off = garden | field | market; road &= ~off & g.town; walk &= ~off & ~road & g.town
old = (np.hypot(X - 190, Z - 76) < 80) | (X < 112)
lay(road & old, "cobblestone"); lay(road & ~old, "asphalt"); lay(walk, "red_brick_old"); lay(walk & (np.minimum(np.abs(X[:, :, None] - XS).min(axis=2), np.abs(Z[:, :, None] - ZS).min(axis=2)) < 4.5), "stone_bricks")
g.road, g.walk = road, walk; g.taken |= road | walk | off

# ---- a red line in the pavement: follow it and you see everything
trail = [(74, 270), (74, 210), (112, 210), (112, 108), (152, 108), (152, 68), (112, 68), (112, 28), (74, 28)]
for (x0, z0), (x1, z1) in zip(trail, trail[1:]): m = (X >= min(x0, x1)) & (X <= max(x0, x1)) & (Z >= min(z0, z1)) & (Z <= max(z0, z1)); lay(m & (road | walk), "red_lacquer")

# ---- brick rows
BR = ("red_brick_old", "red_brick_old", "brick_block", "red_brick_old", "mossy_brick_old", "plaster_cream")
def row(x, z, face, k, w=8, d=12, n=None):
    s = rng("bow", k, x, z); b, T = front(a, x, z, w, d, face); c = BR[int(s.integers(0, len(BR)))]; n = n or int(s.integers(3, 5)); door = ("container_red", "black_iron", "container_green", "container_blue", "purple_wool")[k % 5]; lit = s.random() < 0.35
    q = T(6, -1); F = int(HF[min(W - 1, q[0]), min(D - 1, q[1])]); top = F + 1 + n * 4
    b(0, S - 1, 0, w - 1, F, d - 1, "granite_bricks"); b(0, F + 1, 0, w - 1, top, d - 1, c); b(0, top + 1, 0, w - 1, top + 7, d - 1, "air"); b(0, F + 1, 0, w - 1, F + 1, 0, "granite_bricks")
    for f in range(n):
        y = F + 1 + f * 4; b(1, y, 1, w - 2, y + 2, d - 2, "air"); b(1, y - 1, 1, w - 2, y - 1, d - 2, "oak_planks"); G = "cottage_window_lit" if lit and s.random() < 0.6 else "cottage_window"
        for u in (2, 5): b(u, y + 1, d - 1, u, y + 2, d - 1, "cottage_window")
        for u, v in ((0, 9), (w - 1, 2), (w - 1, 9)): b(u, y + 1, v, u, y + 2, v, "cottage_window") if f else None
        b(1, y - (f == 0), -1, 4, y + 3, -1, c if f or k % 3 else "granite_bricks"); b(2, y - (f == 0), -2, 3, y + 3, -2, c if f or k % 3 else "granite_bricks"); b(2, y, -1, 3, y + 2, 0, "air"); b(2, y + 1, -2, 3, y + 2, -2, G); b(1, y + 1, -1, 1, y + 2, -1, G); b(4, y + 1, -1, 4, y + 2, -1, G); b(2, y + 3, -2, 3, y + 3, -2, "limestone")
        if f: b(6, y + 1, 0, 6, y + 2, 0, G); b(5, y + 1, 0, 5, y + 2, 0, "black_iron"); b(7, y + 1, 0, 7, y + 2, 0, "black_iron")
    for f in range(n - 1):
        y = F + 1 + f * 4
        for j in range(4): v = 4 + j if f % 2 == 0 else 8 - j; b(w - 2, y, v, w - 2, y + j, v, "spruce_planks"); b(w - 2, y + j + 1, v, w - 2, y + j + 3, v, "air")
        v = 8 if f % 2 == 0 else 4; b(w - 2, y + 4, v, w - 2, y + 6, v, "air")
    b(5, F + 1, 0, 7, F + 4, 0, "limestone"); b(6, F + 1, 0, 6, F + 3, 0, "air"); b(5, F + 2, 0, 5, F + 3, 0, door); b(6, F, -1, 6, F, -1, "granite_bricks")
    b(0, top, 0, w - 1, top, d - 1, "granite_bricks"); b(1, top, -1, 4, top, -1, "limestone"); b(2, top, -2, 3, top, -2, "limestone")
    if k % 4: [b(0, top + 1 + j, j, w - 1, top + 1 + j, d - 1 - j, "roof_slate") for j in range(3)]; b(5, top + 1, 0, 5, top + 2, 0, "cottage_window"); b(2, top + 1, 0, 2, top + 2, 0, "cottage_window")
    else: b(0, top + 1, 0, w - 1, top + 1, 0, "black_iron"); b(2, top + 1, 5, 4, top + 3, 7, "spruce_planks"); b(1, top + 1, 9, 5, top + 1, 9, "moss_block")
    b(0, top + 1, 8, 0, top + 5, 9, c); b(0, top + 6, 8, 0, top + 6, 8, "roof_tile_red")
    g.take(x, z, w if face in "ns" else d, d if face in "ns" else w, 0); return T(2, d - 3), F + 1

# ---- the golden dome on the hill
hx, hz = 218, 88; F = int(HF[204:233, 74:103].max()); q = (np.abs(X - hx) <= 16) & (np.abs(Z - hz) <= 14)
for y in range(S, F + 1): a.v[:, y][q] = V("granite_bricks")
for y in range(F + 1, F + 50): a.v[:, y][q] = 1
a.room(hx - 14, F, hz - 9, hx + 14, F + 13, hz + 6, "red_brick_old", "polished_marble", "granite_bricks"); a.windows(hx - 14, F + 2, hz - 9, hx + 14, F + 11, hz + 6, "cottage_window", 1, 3, 2, 2, "cottage_window_lit", 0.2, 2)
for j in range(14):                                                # steps down to the street in front
    y = F - j; z = hz + 15 + j
    if z > 108 or y < HF[hx, min(z, 108)]: break
    a.box(hx - 5, S, z, hx + 5, y, z, "granite_bricks"); a.box(hx - 5, y + 1, z, hx + 5, y + 6, z, "air")
a.box(hx - 8, F + 1, hz + 6, hx + 8, F + 6, hz + 9, "red_brick_old"); [a.box(hx + u - 1, F + 1, hz + 6, hx + u + 1, F + 4, hz + 9, "air") for u in (-6, -2, 2, 6)]; a.box(hx - 7, F + 1, hz + 7, hx + 7, F + 5, hz + 8, "air"); a.box(hx - 8, F + 6, hz + 6, hx + 8, F + 6, hz + 9, "limestone"); [a.box(hx + u, F + 7, hz + 9, hx + u, F + 12, hz + 9, "marble_pillar") for u in range(-8, 9, 2)]; a.box(hx - 8, F + 13, hz + 6, hx + 8, F + 14, hz + 9, "plaster_white")
[a.box(hx - 8 + j * 2, F + 15 + j, hz + 5, hx + 8 - j * 2, F + 15 + j, hz + 9, "red_brick_old") for j in range(4)]; a.cyl(hx, F + 14, hz - 1, 8, F + 18, "plaster_white"); a.cyl(hx, F + 14, hz - 1, 6.6, F + 18, "air"); a.dome(hx, F + 19, hz - 1, 8, "gold_block", 8, 1.4); a.cyl(hx, F + 13, hz - 1, 5, F + 18, "air"); a.cyl(hx, F + 27, hz - 1, 1.5, F + 30, "plaster_white"); a.box(hx, F + 31, hz - 1, hx, F + 33, hz - 1, "gold_block")
a.box(hx - 12, F + 6, hz - 8, hx + 12, F + 6, hz + 5, "oak_planks"); a.cyl(hx, F + 6, hz - 1, 5, F + 6, "air"); [a.box(hx - 12 + j, F + 1, hz - 8, hx - 12 + j, F + 1 + j, hz - 7, "polished_marble") for j in range(6)]; [a.box(hx - 12 + j, F + 2 + j, hz - 8, hx - 12 + j, F + 5 + j + (j > 2) * 1, hz - 7, "air") for j in range(6)]; a.box(hx - 6, F + 7, hz - 8, hx - 4, F + 9, hz - 7, "air")
for u in range(-10, 11, 4): a.box(hx + u, F + 1, hz - 6, hx + u, F + 1, hz - 4, "dark_beam") if abs(u) > 1 else None
a.box(hx + 1, F + 7, hz + 4, hx + 1, F + 7, hz + 4, "oak_planks"); a.box(hx + 8, F + 11, hz - 1, hx + 11, F + 11, hz - 1, "driftwood")   # the wooden cod
a.box(hx, F + 18, hz - 1, hx, F + 18, hz - 1, "lamp"); g.take(hx - 16, hz - 14, 33, 29, 0); g.taken[hx - 6:hx + 7, hz + 14:110] = True; HD = F

# ---- the church with the two lanterns
cx, cz = 126, 36; F = int(HF[cx + 4, 34]); a.box(cx, S, cz - 2, cx + 14, F, cz + 24, "granite_bricks"); a.box(cx, F + 1, cz - 2, cx + 14, F + 60, cz + 24, "air")
a.room(cx, F, cz + 5, cx + 14, F + 11, cz + 24, "red_brick_old", "oak_planks"); a.gable(cx, F + 12, cz + 5, cx + 14, cz + 24, "roof_slate", "red_brick_old", "z", 1, 1); a.windows(cx, F + 3, cz + 6, cx + 14, F + 9, cz + 23, "cottage_window", 1, 5, 3, 9); a.room(cx + 4, F, cz - 1, cx + 10, F + 24, cz + 5, "red_brick_old", "oak_planks")
a.room(cx + 4, F + 25, cz - 1, cx + 10, F + 31, cz + 5, "plaster_white", "oak_planks"); a.box(cx + 5, F + 27, cz - 1, cx + 9, F + 30, cz + 5, "air"); a.box(cx + 4, F + 27, cz, cx + 10, F + 30, cz + 4, "air"); a.room(cx + 5, F + 32, cz, cx + 9, F + 37, cz + 4, "plaster_white"); a.cone(cx + 7, F + 38, cz + 2, 2.6, F + 52, "plaster_white", 0.4); a.box(cx + 7, F + 53, cz + 2, cx + 7, F + 54, cz + 2, "gold_block")
a.box(cx + 6, F + 1, cz - 1, cx + 8, F + 4, cz - 1, "air"); a.box(cx + 6, F + 1, cz + 5, cx + 8, F + 5, cz + 5, "air"); a.spiral(cx + 7, cz + 2, F, F + 25, "oak_planks", 1, "dark_beam", floors=(F + 25,)); [a.box(cx + u, F + 30, cz + 1, cx + u, F + 30, cz + 1, "lantern") for u in (6, 8)]
for z in range(cz + 9, cz + 21, 3): [a.box(cx + u, F + 1, z, cx + u + 3, F + 2, z, "plaster_white") for u in (2, 9)]; [a.box(cx + u, F + 1, z + 1, cx + u + 3, F + 1, z + 1, "dark_beam") for u in (2, 9)]
a.box(cx + 6, F + 1, cz + 21, cx + 8, F + 4, cz + 22, "plaster_white"); a.box(cx + 7, F + 11, cz + 14, cx + 7, F + 11, cz + 14, "lamp"); NC = F; g.take(cx, cz - 2, 15, 27, 1)

# ---- the market
lay(market, "path_stones"); mx, mz = 80, 122
a.room(mx, S, mz, mx + 13, S + 13, mz + 14, "red_brick_old", "oak_planks"); a.windows(mx, S + 2, mz, mx + 13, S + 12, mz + 14, "cottage_window", 1, 3, 2, 2, "cottage_window_lit", 0.3, 5); a.gable(mx, S + 14, mz, mx + 13, mz + 14, "roof_slate", "red_brick_old", "x", 1, 1); a.box(mx + 13, S + 1, mz + 6, mx + 13, S + 4, mz + 8, "air"); a.box(mx, S + 1, mz + 6, mx, S + 4, mz + 8, "air"); a.cyl(mx + 7, S + 20, mz + 7, 2.6, S + 25, "plaster_white"); a.dome(mx + 7, S + 26, mz + 7, 2.6, "green_copper", 3, 1); a.box(mx + 7, S + 29, mz + 7, mx + 7, S + 31, mz + 7, "gold_block"); a.box(mx + 6, S + 32, mz + 7, mx + 9, S + 32, mz + 7, "green_copper"); a.box(mx + 9, S + 33, mz + 7, mx + 9, S + 33, mz + 7, "green_copper")
a.box(mx + 1, S + 7, mz + 1, mx + 12, S + 7, mz + 13, "oak_planks"); [a.box(mx + 2 + j, S + 1, mz + 1, mx + 2 + j, S + 1 + j, mz + 2, "oak_planks") for j in range(7)]; [a.box(mx + 2 + j, S + 2 + j, mz + 1, mx + 2 + j, S + 5 + j, mz + 2, "air") for j in range(7)]; a.box(mx + 9, S + 8, mz + 1, mx + 11, S + 11, mz + 2, "air"); a.box(mx + 7, S + 6, mz + 7, mx + 7, S + 6, mz + 7, "lamp")
qx = 100; a.room(qx, S, mz + 1, qx + 43, S + 10, mz + 13, "polished_granite", "path_stones"); a.windows(qx, S + 2, mz + 1, qx + 43, S + 8, mz + 13, "cottage_window", 2, 2, 2, 2, "cottage_window_lit", 0.4, 3); a.gable(qx, S + 11, mz + 1, qx + 43, mz + 13, "green_copper", "polished_granite", "x", 1, 1); a.box(qx + 15, S + 11, mz, qx + 28, S + 16, mz + 14, "polished_granite"); a.dome(qx + 21.5, S + 17, mz + 7, 7, "green_copper", 6, 1.3); a.box(qx + 16, S + 9, mz + 2, qx + 27, S + 16, mz + 12, "air"); a.cyl(qx + 21.5, S + 14, mz + 7, 5, S + 20, "air")
for x in (qx, qx + 43): a.box(x, S + 1, mz + 6, x, S + 4, mz + 8, "air"); e = -2 if x == qx else 2; [a.cyl(x + e, S + 1, z, 0.8, S + 9, "marble_pillar") for z in (mz + 3, mz + 6, mz + 9, mz + 12)] if x == qx else None
[stall(a, x, S + 1, z, ("awning_red", "awning_blue", "gold_awning")[(x + z) % 3], "x", (("hay_bale", "barrel"), ("crate", "oak_planks"), ("pink_wool", "ice"), ("orange_wool", "green_wool"))[(x // 7) % 4]) for x in range(qx + 3, qx + 38, 7) for z in (mz + 2, mz + 10) if not qx + 15 < x < qx + 23]; [a.box(x, S + 9, mz + 7, x, S + 9, mz + 7, "lamp") for x in (qx + 6, qx + 36)]; a.box(qx + 21, S + 19, mz + 7, qx + 21, S + 19, mz + 7, "lamp")
for x in range(qx - 2, 146, 9): [a.tree(x, S + 1, z, 0.6, "maple_log", ("maple_leaves", "goldleaf_leaves")[x % 2], x) for z in (116, 142)]

# ---- the garden: a lagoon, swans you pedal, a very small grand bridge
lay(garden, "grass_block"); lag = (np.hypot((X - 218) / 1.9, Z - 180 - 4 * np.sin(X / 9)) < 15) & (np.abs(X - 218) < 27); a.v[:, S][lag] = 1; a.v[:, S - 1][lag] = V("water"); a.v[:, S - 2][lag] = V("water"); a.v[:, S - 3][lag] = V("mud"); sh = lag & ~(np.roll(lag, 2, 0) & np.roll(lag, -2, 0) & np.roll(lag, 2, 1) & np.roll(lag, -2, 1)); a.v[:, S - 2][sh] = V("mud"); a.v[:, S - 1][lag & ~(np.roll(lag, 1, 0) & np.roll(lag, -1, 0) & np.roll(lag, 1, 1) & np.roll(lag, -1, 1))] = V("granite_bricks")
lay(garden & ~lag & ((np.abs(X - 218) < 2) | (np.abs(np.hypot((X - 218) / 1.7, Z - 180) - 21) < 1.2)), "gravel")
a.box(216, S, 162, 220, S, 198, "granite_bricks"); [a.box(x, S + 1, 162, x, S + 1, 198, "black_iron") for x in (215, 221)]; [a.box(x, S - 2, z - 1, x + 2, S + 9, z + 1, "granite_bricks") for x in (214, 220) for z in (172, 188)]; a.box(216, S + 1, 160, 220, S + 8, 200, "air"); [a.curve(lambda t, x=x: (x, S + 9 - 7 * (1 - (2 * t - 1) ** 2), 172 + 16 * t), "black_iron", 40, 0.3) for x in (215, 221)]; [a.box(x, S + 9, z, x, S + 9, z, "lamp") for x in (215, 221) for z in (172, 188)]
for x, z in ((200, 178), (236, 184), (205, 187)): a.box(x, S, z - 1, x + 6, S, z + 1, "dark_beam"); [a.box(x + u, S + 1, z - 1, x + u, S + 1, z + 1, "container_green") for u in (3, 5)]; a.box(x, S + 1, z - 1, x + 1, S + 2, z + 1, "plaster_white"); a.box(x - 1, S + 2, z, x, S + 5, z, "plaster_white"); a.box(x - 2, S + 5, z, x - 2, S + 5, z, "orange_wool")
for k, (x, z) in enumerate(((170, 162), (184, 168), (166, 180), (178, 196), (194, 200), (250, 162), (264, 172), (272, 188), (256, 200), (240, 201), (196, 160), (270, 160))): a.tree(x, S + 1, z, 1.0 + (k % 3) * 0.2, "maple_log", ("maple_leaves", "goldleaf_leaves", "maple_leaves")[k % 3], k)
[a.box(174 + i * 2, S + 1, 176, 174 + i * 2, S + 1 + (i == 0), 176, "roof_tile_brown") for i in range(6)]     # a duck and her ducklings

# ---- the ball park
fx, fz = 262, 248; lay(field & g.town, "path_stones"); hx0, hz0 = 236, 272                                # home plate in the south-west
ang = np.degrees(np.arctan2(hz0 - Z, X - hx0)); dist = np.hypot(X - hx0, Z - hz0); play = (ang > -3) & (ang < 93) & (dist < 50) & (Z > 224) & (X < 296) | (np.hypot(X - hx0, Z - hz0) < 9); play &= g.town
lay(play, "grass_block"); lay(play & (((X + Z) // 5) % 2 < 1), "moss_block"); base_ = (np.abs(X - hx0 - 9) + np.abs(Z - hz0 + 9) < 21) & play; lay(base_ & ~((X > hx0 + 2) & (X < hx0 + 15) & (Z < hz0 - 2) & (Z > hz0 - 15)), "red_sand"); lay(np.hypot(X - hx0 - 9, Z - hz0 + 9) < 2.4, "red_sand"); [a.box(hx0 + u, S, hz0 - v, hx0 + u, S, hz0 - v, "plaster_white") for u, v in ((0, 0), (17, 0), (17, 17), (0, 17))]
a.box(230, S + 1, 220, 298, S + 14, 222, "container_green"); [a.box(x, S + 15, 222, x, S + 17, 222, "white_steel") for x in range(230, 299, 6)]; a.box(242, S + 3, 223, 262, S + 7, 223, "green_wool"); [a.box(x, S + 5, 223, x + 1, S + 6, 223, "plaster_white") for x in range(244, 262, 3)]; a.box(231, S + 1, 221, 297, S + 4, 221, "air"); a.box(230, S + 1, 221, 230, S + 3, 221, "air"); [a.box(x, S + 4, 221, x, S + 4, 221, "lamp") for x in range(236, 297, 14)]; a.box(280, S + 15, 220, 290, S + 24, 221, "black_iron"); a.box(281, S + 16, 222, 289, S + 23, 222, "container_red"); a.box(283, S + 18, 222, 287, S + 21, 222, "plaster_white")
stand = g.town & field & ~play & (Z > 224) & (X > 206)
near = np.full((W, D), 99.0)
for u in range(1, 14):
    m = np.zeros((W, D), bool)
    for t in np.arange(0, 6.283, 0.2): m |= np.roll(np.roll(play, int(round(u * np.cos(t))), 0), int(round(u * np.sin(t))), 1)
    near[m & (near > 90)] = u
st = stand & (near < 13) & (X < 304)
for u in range(1, 13): m = st & (near == u); [a.v.__setitem__((slice(None), y), np.where(m, V("old_concrete" if y < S + u else ("container_red" if u < 7 else "container_green")), a.v[:, y])) for y in range(S + 1, S + u + 1)]
aisle = st & (X.astype(int) % 12 < 2)
for u in range(1, 13): a.v[:, S + u][aisle & (near == u)] = V("old_concrete")
gate = (np.abs(Z - 262) < 2) & (X < 240) & (X > 206) & stand
for y in range(S + 1, S + 6): a.v[:, y][gate & (near < 14)] = 1
a.v[:, S][gate] = V("path_stones"); a.v[:, S + 6][gate & (near > 6)] = V("old_concrete")
for x, z in ((214, 252), (296, 280)): (a.box(x, S + 1, z, x, S + 30, z, "white_steel"), a.box(x - 3, S + 28, z, x + 3, S + 33, z, "lamp")) if g.town[x, z] else None

# ---- the obelisk
ox, oz = 92, 234; F = int(HF[ox - 5:ox + 6, oz - 5:oz + 6].max()); q = np.hypot(X - ox, Z - oz) < 10
for y in range(S, F + 1): a.v[:, y][q] = V("grass_block" if y == F else "stone")
for y in range(F + 1, F + 80): a.v[:, y][q] = 1
a.box(ox - 6, F, oz - 6, ox + 6, F, oz + 6, "granite_bricks"); a.cone(ox, F + 1, oz, 4.4, F + 58, "polished_granite", 3.2, True); a.cone(ox, F + 59, oz, 3, F + 63, "polished_granite", 0.2, True); a.box(ox - 2, F + 1, oz - 2, ox + 2, F + 57, oz + 2, "air"); a.spiral(ox, oz, F, F + 53, "granite_bricks", 1, "polished_granite", floors=(F + 53,)); a.box(ox - 1, F + 1, oz - 5, ox + 1, F + 3, oz - 2, "air"); [a.box(ox + e * 3, F + 55, oz, ox + e * 4, F + 56, oz, "air") for e in (-1, 1)]; [a.box(ox, F + 55, oz + min(e * 3, e * 4), ox, F + 56, oz + max(e * 3, e * 4), "air") for e in (-1, 1)]; OB = F; g.take(ox - 9, oz - 9, 19, 19, 1)
for j in range(9):
    z = oz - 10 - j
    if F - j >= HF[ox, z] and z > 215: a.box(ox - 2, S, z, ox + 2, F - j, z, "granite_bricks")

# ---- the mirror tower and the church it holds
tx, tz = 292, 116
for y in range(S + 1, S + 92):
    for k in range(-24, 25): x0 = tx + k // 2; a.box(x0, y, tz + 18 + k // 2 - 5, x0, y, tz + 18 + k // 2 + 5, "tower_glass_lit" if rng("jh", y // 4, k // 3).random() < 0.05 else "tower_glass") if x0 < W - 10 else None
g.take(tx - 11, tz + 1, 24, 32, 0); a.box(tx - 1, S + 1, tz + 11, tx + 1, S + 4, tz + 25, "air")
qx2, qz2 = 246, 114; a.room(qx2, S, qz2, qx2 + 28, S + 13, qz2 + 26, "sandstone_bricks", "polished_granite"); a.box(qx2 + 1, S + 1, qz2 + 1, qx2 + 27, S + 12, qz2 + 25, "air"); a.windows(qx2, S + 4, qz2, qx2 + 28, S + 10, qz2 + 26, "glass", 2, 6, 3, 9); a.hip(qx2, S + 14, qz2, qx2 + 28, qz2 + 26, "roof_tile_red", 1, 1); a.box(qx2 + 8, S + 14, qz2 + 7, qx2 + 20, S + 30, qz2 + 19, "sandstone_bricks"); a.windows(qx2 + 8, S + 21, qz2 + 7, qx2 + 20, S + 27, qz2 + 19, "glass", 1, 6, 2, 9); a.hip(qx2 + 8, S + 31, qz2 + 7, qx2 + 20, qz2 + 19, "roof_tile_red", 0, 2); a.box(qx2 + 9, S + 12, qz2 + 8, qx2 + 19, S + 29, qz2 + 18, "air"); a.box(qx2 + 12, S + 1, qz2 + 26, qx2 + 16, S + 6, qz2 + 26, "air"); [a.cyl(q[0], S + 13, q[1], 2, S + 24, "sandstone_bricks") or a.cone(q[0], S + 25, q[1], 2.4, S + 31, "roof_tile_red", 0.4) for q in ((qx2 + 1, qz2 + 25), (qx2 + 27, qz2 + 25))]; [a.box(u, S + 1, z, u + 7, S + 1, z, "dark_beam") for u in (qx2 + 4, qx2 + 17) for z in range(qz2 + 9, qz2 + 23, 3)]; a.box(qx2 + 14, S + 28, qz2 + 13, qx2 + 14, S + 28, qz2 + 13, "lamp"); g.take(qx2, qz2, 29, 27, 1)

# ---- the wharves
i, k_ = np.nonzero(g.town & ~np.roll(g.town, 1, 0) & (X < 70))
for x, z in zip(i, k_): a.box(x, 0, z, x + 1, S, z, "granite_bricks")
for z0, w, n in ((60, 7, 40), (128, 9, 48), (188, 6, 34)):
    a.box(60 - n, S, z0 - w // 2, 60, S, z0 + w // 2, "driftwood"); a.box(60 - n, S + 1, z0 - w // 2, 60, S + 8, z0 + w // 2, "air"); [a.box(x, 0, z0 + s * (w // 2), x, S - 1, z0 + s * (w // 2), "dark_beam") for x in range(60 - n, 58, 7) for s in (-1, 1)]; [a.box(x, S + 1, z0 + s * (w // 2), x, S + 1, z0 + s * (w // 2), "dark_beam") for x in range(60 - n, 58, 7) for s in (-1, 1)]
    for j in range(3): a.box(48 + j, 0, z0 + w // 2 + 1, 48 + j, S - 2 + j, z0 + w // 2 + 1, "driftwood"); a.box(48 + j, S - 1 + j, z0 + w // 2 + 1, 48 + j, S + 4, z0 + w // 2 + 1, "air")
[house(a, x, S + 1, 125, 9, 7, 1 + x % 2, ("container_red", "driftwood", "plaster_blue")[x % 3], "roof_slate", x, "e", 0.4, "dark_beam", "driftwood") for x in (18, 34)]
def moor(L, x, z, masts, wood, rib, seed):
    q = ship(p, L, wood, rib, 0, "wool", 1.0, seed); c = q.d // 2; m = L // 2 - 1; B = max(3, L // 7)
    for i in range(masts):                                         # rigged in full: she was looked after longer than the town
        mx_ = int(L * (0.36 + 0.32 * i)) if masts < 3 else int(L * (0.2 + 0.28 * i)); t = 27 - 3 * abs(i - 1); q.box(mx_, 1, c, mx_, t, c, "spruce_log")
        for y, e in ((11, B), (17, B - 1), (22, B - 2)):
            if y + 3 < t: q.box(mx_, y + 4, c - e - 1, mx_, y + 4, c + e + 1, "dark_beam"); q.box(mx_ + 1, y, c - e, mx_ + 1, y + 3, c + e, "wool"); q.box(mx_ + 1, y, c - e + 1, mx_ + 1, y, c + e - 1, "air")
    q.box(m, 1, c - 1, m + 5, 9, c + 1, "air"); [q.box(m + 1 + j, 1, c - 1, m + 1 + j, 4 - j, c + 1, "oak_planks") for j in range(4)]; q.box(m, 1, c - 1, m, 5, c + 1, wood)
    q.box(3, 1, c - 1, L - 14, 1, c + 1, "oak_planks"); [q.box(u, 2, c + e, u, 2, c + e, "barrel" if u % 3 else "crate") for u in range(6, m - 2, 2) for e in (-2, 2)]; q.box(m + 5, 4, c, m + 5, 4, c, "air")
    a.paste(q, x, S - 5, z); return x + 8, S - 3, z + c
fri = moor(46, 4, 107, 3, "black_iron", "plaster_white", 3); tea = moor(30, 22, 41, 2, "oak_planks", "dark_beam", 5)
for z0, x0, x1 in ((118, 26, 29), (52, 38, 41)): z1 = 123 if z0 == 118 else 56; a.box(x0, S, z0, x1, S, z1, "oak_planks"); a.box(x0, S + 1, z0, x1, S + 4, z1, "air")
for k in range(26): x, z = int(r.integers(14, 52)), int(r.integers(30, 42)); a.box(x, S - 2, z, x, S - 2, z, "crate")
print("   ", fri, tea)

# ---- everything else is brick
n = 0
def tower(x, z, w, d, seed): s = rng("bt", seed); b = Building(p, w, d, int(s.integers(6, 15)), ("stone", "brickdeco", "slab", "deco")[seed % 4], seed, 1, float(s.choice([0.12, 0.25])), 0.08); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete"); b.set(a, x, S + 1, z)
for x, z in ((159, 115), (176, 115), (159, 131), (176, 131)):
    if g.free(x, z, 15, 14): tower(x, z, 15, 14, n); g.take(x, z, 15, 14, 0); n += 1
rows, k = [], 0
for i in range(len(XS) - 1):
    for j in range(len(ZS) - 1):
        for x in range(XS[i] + 6, XS[i + 1] - 13, 8):
            for face, z in (("n", ZS[j] + 6), ("s", ZS[j + 1] - 17)):
                if not g.taken[x:x + 8, z:z + 12].any() and not (face == "s" and ZS[j + 1] - ZS[j] < 37): rows.append(row(x, z, face, k)); k += 1
for z in range(32, 250, 8):
    if not g.taken[290:302, z:z + 8].any() and np.ptp(HF[288, z:z + 8]) < 3: rows.append(row(290, z, "w", k)); k += 1
print("   ", n, "towers", k, "brick houses")
for k in range(110):
    x, z = int(r.integers(58, W - 8)), int(r.integers(8, D - 8)); y = HF[x, z]
    if not g.town[x, z] or a.v[x, y, z] not in (V("grass_block"),) or field[x, z] or lag[x, z] or (a.v[x - 2:x + 3, y + 1:y + 40, z - 2:z + 3] > 1).any(): continue
    a.tree(x, y + 1, z, 0.6 + r.random() * 0.6, "maple_log", ("maple_leaves", "goldleaf_leaves", "maple_leaves", "oak_leaves")[k % 4], k)
for k in range(150):
    x, z = int(r.integers(58, W - 12)), int(r.integers(12, D - 12)); y = HF[x, z]
    if road[x, z] and k % 3 == 0 and np.ptp(HF[x - 4:x + 6, z - 4:z + 6]) == 0 and (a.v[x - 1:x + 6, y + 1, z - 1:z + 6] < 2).all(): a.car(x, y + 1, z, "x" if min(abs(ZS - z)) < 4 else "z", ("container_yellow", "container_blue", "white_steel", "rusty_steel")[k % 4], k)
    elif walk[x, z] and k % 3 and (a.v[x, y + 1:y + 8, z] < 2).all() and (a.v[x - 1:x + 2, y + 1:y + 4, z - 1:z + 2] < 2).all(): a.lamp(x, y + 1, z, 4, "black_iron")
a.swap("asphalt", "grass_block", 0.07, 7, 3); a.swap("cobblestone", "mossy_cobblestone", 0.3, 6, 3); a.vines(0.005, 5, 8, (slice(58, W), slice(S + 1, H), slice(0, 212)))
a.spiral(ox, oz, OB, OB + 53, "granite_bricks", 1, "polished_granite", floors=(OB + 53,)); a.spiral(cx + 7, cz + 2, NC, NC + 25, "oak_planks", 1, "dark_beam", floors=(NC + 25,))

p.chest(a, *fri, "shipwreck", "vault"); p.chest(a, cx + 9, NC + 26, cz + 4, "ancient", "chest"); p.chest(a, hx + 11, HD + 7, hz - 6, "city", "chest"); p.chest(a, ox + 2, OB + 54, oz + 2, "city", "chest"); p.chest(a, 250, S + 1, 221, "city", "crate"); p.chest(a, *tea, "shipwreck", "crate")
(q, y) = rows[9]; p.chest(a, q[0], y, q[1], "city", "crate")
for q in ((-20, 80, -60), (-20, 80, 60), (60, 90, -50), (60, 90, 50), (20, 90, 0)): p.pad(q[1], 26, y=98, at=(q[0], q[2]))
