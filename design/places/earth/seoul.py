"""Seoul: a palace with painted eaves under a wooded hill, a stream that was dug out from beneath a motorway, tiled houses round small courtyards,
an alley of orange tents and stacked signs, a silver building without a single corner, and a tower where lovers left ten thousand locks."""
from town import *
from city import Building, Ground, front, mounds, street_things

p = Place("earth_seoul", "Seoul", "earth", lat=37.45, lon=127.2, r=200, kind="city", loot="city", lights=54,
          text="The locks on the hill are rusted shut. That was always the idea.")
W, D, H, S = 324, 292, 150, 14
a = p.piece("city", W, H, D, sit="fixed", y=101 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "seoul", edge=13, rough=32)
X, Z, r = g.X, g.Z, rng("seoul")
XS, ZS = np.array([150, 192, 236, 280]), np.array([28, 60, 92, 138, 178, 218, 256])
HF = g.relief(mounds((70, 216, 36, 78), (236, 46, 13, 64)), np.array([-10, 150, 192, 236, 280]), ZS); lay = g.top
palace = (X > 22) & (X < 142) & (Z > 18) & (Z < 132); hanok = (X > 158) & (Z < 90); hill = (X < 144) & (Z > 144); blob_ = (X > 240) & (X < 312) & (Z > 97) & (Z < 133); ring = np.hypot(X - 150, Z - 138) < 20
stream = (np.abs(Z - 158 - 1.6 * np.sin(X / 17)) < 4) & (X > 160) & (X < 306); cut = (np.abs(Z - 158) < 9) & (X > 158) & (X < 308); alley = (np.abs(Z - 198) < 3) & (X > 155) & (X < 276)
road, walk = np.zeros((W, D), bool), np.zeros((W, D), bool)
for c in XS: walk |= np.abs(X - c) <= 5; road |= np.abs(X - c) <= 3
for c in ZS[2:]: walk |= np.abs(Z - c) <= 5; road |= np.abs(Z - c) <= 3
walk |= np.hypot(X - 150, Z - 138) < 22; road |= ring; off = palace | hill & (HF > S) | (X < 144) & (Z > 144) | hanok | blob_ | (X < 146) & (Z < 134)
road &= ~off & g.town; walk &= ~off & ~road & g.town
lay(road, "asphalt"); lay(walk, "pavement"); g.road, g.walk = road, walk; g.taken |= road | walk | off | cut | alley
lay(np.hypot(X - 150, Z - 138) < 14, "grass_block"); lay(alley, "stone_bricks")
RT, RD = "roof_slate", "red_lacquer"
def eaves(x0, y, z0, x1, z1, deep=3, steps=None, ridge=True):
    """A grey tiled roof: painted beams, wide eaves, corners that lift, a white ridge with little beasts."""
    a.walls(x0, y - 2, z0, x1, y - 2, z1, "green_copper"); a.walls(x0 - 1, y - 1, z0 - 1, x1 + 1, y - 1, z1 + 1, "green_copper"); [a.box(x, y - 1, z, x, y - 1, z, ("container_red", "container_blue")[(x + z) // 2 % 2]) for x in range(x0 - 1, x1 + 2, 2) for z in (z0 - 1, z1 + 1)]; [a.box(x, y - 1, z, x, y - 1, z, ("container_red", "container_blue")[(x + z) // 2 % 2]) for z in range(z0 - 1, z1 + 2, 2) for x in (x0 - 1, x1 + 1)]
    n = steps if steps is not None else (min(x1 - x0, z1 - z0) + 2 * deep) // 2
    hs = [0, 0, 1] + [2 + k for k in range(40)]
    for k in range(n + 1): a.walls(x0 - deep + k, y + hs[k], z0 - deep + k, x1 + deep - k, y + hs[k], z1 + deep - k, RT) if x0 - deep + k <= x1 + deep - k and z0 - deep + k <= z1 + deep - k else None
    for sx, x in ((-1, x0 - deep), (1, x1 + deep)):
        for sz, z in ((-1, z0 - deep), (1, z1 + deep)): a.box(x, y + 1, z, x, y + 1, z, RT); a.box(x - sx, y + 1, z, x - sx, y + 1, z, RT); a.box(x, y + 1, z - sz, x, y + 1, z - sz, RT)
    if ridge and steps is None:
        yy = y + hs[n]; ax = x1 - x0 >= z1 - z0; m = (min(x1 - x0, z1 - z0) + 1) // 2; q = (x0 + m, (z0 + z1) // 2, x1 - m, (z0 + z1 + 1) // 2) if ax else ((x0 + x1) // 2, z0 + m, (x0 + x1 + 1) // 2, z1 - m); a.box(q[0], yy + 1, q[1], q[2], yy + 1, q[3], "plaster_white"); a.box(q[0], yy + 2, q[1], q[0], yy + 2, q[1], RT); a.box(q[2], yy + 2, q[3], q[2], yy + 2, q[3], RT)
    return y + hs[n]

# ---- the palace
AX = 82; lay(palace, "grass_block"); lay(palace & (Z > 60) & (np.abs(X - AX) < 34) & (Z < 128), "sand"); lay(palace & (np.abs(X - AX) < 4) & (Z > 60), "polished_granite")
def wall(x0, z0, x1, z1): a.box(x0, S + 1, z0, x1, S + 5, z1, "stone_bricks"); a.box(x0, S + 4, z0, x1, S + 5, z1, "plaster_ochre"); a.box(min(x0, x1) - (z0 != z1), S + 6, min(z0, z1) - (x0 != x1), max(x0, x1) + (z0 != z1), S + 6, max(z0, z1) + (x0 != x1), RT)
wall(34, 128, 130, 128); wall(34, 24, 130, 24); wall(34, 24, 34, 128); wall(130, 24, 130, 128); wall(48, 100, 116, 100)
# the great gate: a stone block with three arches and two roofs
a.box(AX - 17, S, 122, AX + 17, S + 10, 133, "stone_bricks"); a.box(AX - 17, S, 122, AX + 17, S, 133, "polished_granite"); [a.arch("z", 122, 12, AX + u, S + 1, w, "air", w) or a.box(AX + u - w, S + 1, 122, AX + u + w, S + 4, 133, "air") for u, w in ((0, 3), (-11, 2), (11, 2))]; a.walls(AX - 17, S + 11, 122, AX + 17, S + 11, 133, "polished_granite")
for f, (u, v) in enumerate(((14, 4), (11, 2))): y = S + 11 + f * 7; a.box(AX - u, y, 127 - v, AX + u, y + 5, 128 + v, RD); a.box(AX - u + 1, y, 128 - v, AX + u - 1, y + 5, 127 + v, "air"); a.windows(AX - u, y + 1, 127 - v, AX + u, y + 3, 128 + v, "cottage_window", 2, 3, 1, 9); eaves(AX - u, y + 5, 127 - v, AX + u, 128 + v, 3, 3 if f == 0 else None)
for s in (-1, 1): a.box(AX + s * 23, S + 1, 136, AX + s * 23 + 2, S + 2, 138, "polished_granite"); a.box(AX + s * 23, S + 3, 136, AX + s * 23 + 2, S + 5, 137, "limestone"); a.box(AX + s * 23, S + 5, 138, AX + s * 23 + 2, S + 6, 138, "limestone")       # the fire-eating beasts
a.box(AX - 3, S + 1, 100, AX + 3, S + 7, 100, "air"); [a.box(AX + u, S + 1, 100, AX + u, S + 7, 100, RD) for u in (-9, -4, 4, 9)]; a.box(AX - 9, S + 1, 100, AX + 9, S + 6, 100, "air"); [a.box(AX + u, S + 1, 100, AX + u, S + 7, 100, RD) for u in (-9, -4, 4, 9)]; eaves(AX - 9, S + 9, 99, AX + 9, 101, 2)
for q in range(8): [a.box(AX + s * 7, S + 1, 72 + q * 3, AX + s * 7, S + 2, 72 + q * 3, "polished_granite") for s in (-1, 1)]     # where every rank stood
for k in range(2): a.box(AX - 26 + k * 3, S + 1 + k * 2 - 1, 34 + k * 2, AX + 26 - k * 3, S + 2 + k * 2, 68 - k * 3, "granite_bricks"); a.walls(AX - 26 + k * 3, S + 3 + k * 2, 34 + k * 2, AX + 26 - k * 3, S + 3 + k * 2, 68 - k * 3, "polished_granite"); a.box(AX - 25 + k * 3, S + 3 + k * 2, 35 + k * 2, AX + 25 - k * 3, S + 3 + k * 2, 67 - k * 3, "air")
B = S + 4; [a.box(AX - 3, S, 72 - j, AX + 3, S + j, 72 - j, "polished_granite") or a.box(AX - 3, S + j + 1, 72 - j, AX + 3, S + j + 6, 72 - j, "air") for j in range(1, 5)]; a.box(AX - 3, S, 60, AX + 3, B, 68, "polished_granite"); a.box(AX - 3, B + 1, 60, AX + 3, B + 7, 68, "air"); a.box(AX - 3, S + 3, 69, AX + 3, S + 3, 69, "polished_granite"); a.box(AX - 3, S + 4, 69, AX + 3, S + 9, 69, "air")
a.box(AX - 16, B, 40, AX + 16, B + 1, 60, "granite_bricks"); a.box(AX - 14, B + 2, 41, AX + 14, B + 9, 59, RD); a.windows(AX - 14, B + 3, 41, AX + 14, B + 7, 59, "cottage_window", 3, 5, 1, 9); a.box(AX - 13, B + 2, 42, AX + 13, B + 22, 58, "air"); a.box(AX - 13, B + 1, 42, AX + 13, B + 1, 58, "polished_slate"); a.box(AX - 2, B + 2, 59, AX + 2, B + 7, 59, "air"); a.box(AX - 2, B + 1, 61, AX + 2, B + 1, 61, "polished_granite")
eaves(AX - 14, B + 11, 41, AX + 14, 59, 4, 6); a.box(AX - 10, B + 10, 44, AX + 10, B + 17, 56, RD); a.windows(AX - 10, B + 14, 44, AX + 10, B + 16, 56, "cottage_window", 3, 3, 1, 9); a.box(AX - 9, B + 9, 45, AX + 9, B + 17, 55, "air"); eaves(AX - 10, B + 19, 44, AX + 10, 56, 4); a.box(AX - 9, B + 18, 45, AX + 9, B + 18, 55, "green_copper"); a.box(AX - 1, B + 18, 49, AX + 1, B + 18, 51, "gold_block")
[a.box(AX + u, B + 2, z, AX + u, B + 17, z, RD) for u in (-9, 9) for z in (45, 55)]; a.box(AX - 4, B + 2, 43, AX + 4, B + 3, 47, RD); a.box(AX - 1, B + 4, 44, AX + 1, B + 4, 44, "gold_block"); a.box(AX, B + 5, 44, AX, B + 6, 44, "gold_block"); a.box(AX - 5, B + 4, 43, AX + 5, B + 8, 43, "container_blue"); a.box(AX - 4, B + 7, 43, AX - 3, B + 8, 43, "container_red"); a.box(AX + 3, B + 7, 43, AX + 4, B + 8, 43, "plaster_white"); [a.box(AX + u, B + 4, 43, AX + u, B + 4 + h, 43, "container_green") for u, h in ((-4, 1), (-2, 2), (0, 1), (2, 2), (4, 1))]; a.box(AX - 1, B + 2, 48, AX + 1, B + 2, 48, RD); [a.box(AX + u, B + 9, 50, AX + u, B + 9, 50, "paper_lantern") for u in (-6, 6)]
pond = (np.hypot(X - 116, Z - 48) < 12) & (X < 129); a.v[:, S][pond] = 1; a.v[:, S - 1][pond] = V("water"); a.v[:, S - 2][pond] = V("mud"); isl = np.hypot(X - 117, Z - 46) < 4.6; [a.v[:, y].__setitem__(isl, V("granite_bricks" if y < S else "grass_block")) for y in (S - 2, S - 1, S)]
a.cyl(117, S + 1, 46, 3, S + 1, "granite_bricks"); [a.box(117 + u, S + 2, 46 + v, 117 + u, S + 11, 46 + v, RD) for u, v in ((3, 0), (-3, 0), (0, 3), (0, -3), (2, 2), (-2, 2), (2, -2), (-2, -2))]; a.cone(117, S + 6, 46, 5, S + 7, RT, 3); a.cone(117, S + 11, 46, 5, S + 15, RT, 0.5); a.box(117, S + 16, 46, 117, S + 17, 46, "gold_block"); a.cyl(117, S + 2, 46, 1.6, S + 4, "air"); a.box(116, S, 50, 118, S, 62, "plaster_white"); a.box(116, S + 1, 50, 118, S + 4, 62, "air")
for k, (x, z) in enumerate(((42, 34), (44, 52), (40, 76), (42, 92), (122, 92), (124, 74), (100, 30), (62, 29), (110, 66), (126, 34), (54, 116), (110, 114))): a.tree(x, S + 1, z, 0.9 + (k % 3) * 0.2, ("cherry_log", "oak_log", "maple_log")[k % 3], ("cherry_leaves", "oak_leaves", "maple_leaves")[k % 3], k) if (a.v[x - 2:x + 3, S + 2:S + 8, z - 2:z + 3] < 2).all() else None

# ---- tiled houses on the slope, each round its own yard
def yard_house(x, z, face, k, w=15, d=14):
    b, T = front(a, x, z, w, d, face); q = T(3, -1); F = int(HF[q[0], q[1]]); s = rng("han", k); kind = k % 3
    b(0, S - 1, 0, w - 1, F, d - 1, "stone_bricks"); b(0, F + 1, 0, w - 1, F + 16, d - 1, "air"); b(1, F, 1, w - 2, F, d - 2, "sand"); b(0, F + 1, 0, w - 1, F + 3, 0, "stone_bricks"); b(0, F + 2, 0, w - 1, F + 2, 0, "plaster_ochre"); b(0, F + 4, 0, w - 1, F + 4, 0, RT); b(3, F + 1, 0, 4, F + 3, 0, "air"); b(2, F + 1, 0, 2, F + 4, 0, "dark_beam"); b(5, F + 1, 0, 5, F + 4, 0, "dark_beam"); b(1, F + 5, 0, 6, F + 5, 0, RT); b(1, F + 5, 1, 6, F + 5, 1, RT)
    def wing(u0, v0, u1, v1, open_):
        b(u0, F + 1, v0, u1, F + 1, v1, "granite_bricks"); b(u0, F + 2, v0, u1, F + 5, v1, "plaster_white"); b(u0 + 1, F + 2, v0 + 1, u1 - 1, F + 4, v1 - 1, "air"); b(u0 + 1, F + 1, v0 + 1, u1 - 1, F + 1, v1 - 1, "spruce_planks")
        for u in range(u0, u1 + 1, 3): b(u, F + 2, v0, u, F + 5, v0, "dark_beam"); b(u, F + 2, v1, u, F + 5, v1, "dark_beam")
        for v in range(v0, v1 + 1, 3): b(u0, F + 2, v, u0, F + 5, v, "dark_beam"); b(u1, F + 2, v, u1, F + 5, v, "dark_beam")
        if open_ == "v": [b(u, F + 2, v0, u + 1, F + 4, v0, "cottage_window_lit" if s.random() < 0.3 else "cottage_window") for u in range(u0 + 1, u1 - 1, 3)]; m = u0 + 3 * ((u1 - u0) // 6) + 1; b(m, F + 2, v0, m + 1, F + 4, v0, "air")
        else: e = u1 if u0 == 0 else u0; [b(e, F + 2, v, e, F + 4, v + 1, "cottage_window") for v in range(v0 + 1, v1 - 1, 3)]
        n = (min(u1 - u0, v1 - v0) + 2) // 2; hs = [0, 0, 1, 2, 3, 4, 5]
        for j in range(n + 1): y = F + 6 + hs[j]; along = u1 - u0 >= v1 - v0; (b(u0 - 1 if u0 else 0, y, v0 - 1 + j, min(w - 1, u1 + 1), y, min(d - 1, v1 + 1 - j), RT) if along else b(max(0, u0 - 1 + j), y, v0 - 1, min(w - 1, u1 + 1 - j), y, min(d - 1, v1 + 1), RT))
    if kind != 1: wing(0, 5, 5, d - 1, "u")
    if kind == 2: wing(w - 6, 5, w - 1, d - 1, "u")
    wing(0, 8, w - 1, d - 1, "v")
    [b(u, F + 1, 2, u, F + 1 + (u % 2), 2, "roof_tile_brown") for u in range(8, 13)]; b(w - 2, F + 1, 4, w - 2, F + 1, 5, "tulip"); b(w // 2, F + 4, 10, w // 2, F + 4, 10, "paper_lantern")      # jars of something fermenting
    q = T(w - 3, d - 3); return q[0], F + 2, q[1]
hz_, k = [], 0
lane = np.zeros((W, D), bool)
for z in (28, 60): lane |= np.abs(Z - z) <= 2
for x in (164, 192, 236, 280): lane |= np.abs(X - x) <= 2
lane &= hanok & g.town & (Z > 18); lay(lane, "path_stones"); g.taken |= lane
for z, face in ((32, "n"), (43, "s"), (64, "n"), (75, "s"), (12, "s")):
    for x in (169, 197, 212, 241, 257, 285):
        if x in (212, 257) and k % 5 == 4: k += 1; continue
        if (face == "s" and z != 12) : continue
        if g.town[x:x + 15, z:z + 14].all() and not lane[x:x + 15, z:z + 14].any(): hz_.append(yard_house(x, z, face, k)); k += 1; g.taken[x:x + 15, z:z + 14] = True
print("   ", k, "tiled houses")

# ---- the stream
for y in range(S - 6, S + 1): a.v[:, y][cut & g.town] = 1
a.v[:, S - 6][cut & g.town] = V("path_stones"); a.v[:, S - 6][stream] = V("water"); a.v[:, S - 7][stream] = V("gravel"); rimc = cut & ~(np.roll(cut, 1, 0) & np.roll(cut, -1, 0) & np.roll(cut, 1, 1) & np.roll(cut, -1, 1))
for y in range(S - 6, S + 1): a.v[:, y][rimc] = V("limestone_bricks")
a.v[:, S + 1][rimc & (X.astype(int) % 2 < 1)] = V("white_steel")
for x in range(172, 304, 11): a.box(x, S - 6, 153, x, S - 6, 163, "polished_granite"); a.box(x, S - 5, 153, x, S - 1, 163, "air")                 # stepping stones
for x in range(166, 304, 9): [a.box(x, S - 5, z, x, S - 5, z, ("reeds", "cattail", "tall_grass")[x % 3]) if a.v[x, S - 6, z] == V("path_stones") else None for z in (152, 164)]; a.box(x, S - 3, 150, x, S - 3, 150, "lamp"); a.box(x, S - 3, 166, x, S - 3, 166, "lamp")
for bx in (192, 236, 280): a.box(bx - 5, S, 148, bx + 5, S, 168, "pavement"); a.box(bx - 3, S, 148, bx + 3, S, 168, "asphalt"); a.box(bx - 5, S - 1, 148, bx + 5, S - 1, 168, "limestone_bricks"); [a.box(bx + s * 5, S + 1, 148, bx + s * 5, S + 1, 168, "limestone") for s in (-1, 1)]; a.box(bx - 4, S + 1, 148, bx + 4, S + 4, 168, "air")
for x0, zz, s in ((206, 150, 1), (252, 166, -1), (168, 166, -1)): [a.box(x0 + j, S - 6, zz + s, x0 + j, S - 6 + j, zz + s * 2, "limestone_bricks") or a.box(x0 + j, S - 5 + j, zz + s, x0 + j, S + 4, zz + s * 2, "air") for j in range(1, 7)]; a.box(x0 + 7, S - 6, zz, x0 + 8, S, zz + s * 2, "limestone_bricks"); a.box(x0 + 7, S + 1, zz, x0 + 8, S + 4, zz + s * 2, "air"); a.box(x0 + 7, S, zz - s, x0 + 8, S, zz - s, "pavement"); a.box(x0 + 7, S + 1, zz - s, x0 + 8, S + 3, zz - s, "air")
a.box(159, S - 6, 153, 160, S - 1, 163, "stone_bricks"); a.box(161, S - 5, 155, 161, S - 1, 161, "water")
for t in np.arange(0, 6 * np.pi, 0.06): R = 3.4 * (1 - t / 21); a.box(round(155 + R * np.cos(t)), S + 1 + int(t * 0.86), round(158 + R * np.sin(t)), round(155 + R * np.cos(t)), S + 2 + int(t * 0.86), round(158 + R * np.sin(t)), "container_red" if np.sin(t * 0.5) > 0 else "container_blue")

# ---- the old city gate, alone in the traffic
gx, gz = 150, 138; a.box(gx - 11, S, gz - 5, gx + 11, S + 8, gz + 5, "stone_bricks"); a.box(gx - 2, S + 1, gz - 5, gx + 2, S + 4, gz + 5, "air"); a.box(gx - 1, S + 5, gz - 5, gx + 1, S + 5, gz + 5, "air"); a.walls(gx - 11, S + 9, gz - 5, gx + 11, S + 9, gz + 5, "stone_bricks")
for f, (u, v) in enumerate(((9, 3), (7, 2))): y = S + 9 + f * 6; a.box(gx - u, y, gz - v, gx + u, y + 4, gz + v, RD); a.windows(gx - u, y + 1, gz - v, gx + u, y + 2, gz + v, "cottage_window", 2, 2, 1, 9); a.box(gx - u + 1, y, gz - v + 1, gx + u - 1, y + 4, gz + v - 1, "air"); eaves(gx - u, y + 5, gz - v, gx + u, gz + v, 3, 3 if f == 0 else None)

# ---- the hill: a path that winds up, the tower, the locks, the cable car
tx, tz = 70, 216; F = int(HF[tx, tz]) - 1; plat = np.hypot(X - tx, Z - tz) < 15
for y in range(S, F + 1): a.v[:, y][plat] = V("stone" if y < F else "polished_granite")
for y in range(F + 1, F + 12): a.v[:, y][plat] = 1
lip = np.maximum(HF, F - np.ceil(np.hypot(X - tx, Z - tz) - 14.5).astype(int)); up = (lip > HF) & ~plat & g.town      # the last steps up to it
for y in range(S, F + 1): a.v[:, y][up & (y < lip)] = V("stone"); a.v[:, y][up & (y == lip)] = V("grass_block")
HF[up] = lip[up]; HF[plat] = F; path = np.zeros((W, D), bool)
for t in np.arange(0, 1, 0.002): R = 66 - 52 * t; q = 0.35 + t * 2 * np.pi * 1.12; x, z = tx + R * np.cos(q), tz - R * np.sin(q) * 0.94; path |= np.hypot(X - x, Z - z) < 1.9
path &= hill & g.town & ~plat; lay(path, "path_stones")
a.cyl(tx, F + 1, tz, 9, F + 6, "tower_glass", inner=8); a.cyl(tx, F + 7, tz, 10, F + 7, "plaster_white"); a.cone(tx, F + 1, tz, 4.6, F + 44, "plaster_white", 3.6); a.cyl(tx, F + 1, tz, 2.4, F + 60, "air")
for y, R, m in ((44, 6, "plaster_white"), (45, 9, "plaster_white"), (46, 9.6, "tower_glass"), (47, 9.6, "tower_glass"), (48, 9.6, "tower_glass"), (49, 9.6, "azure_lamp"), (50, 8.4, "plaster_white"), (51, 8.4, "tower_glass"), (52, 8.4, "tower_glass"), (53, 8.4, "plaster_white"), (54, 6, "plaster_white")): a.cyl(tx, F + y, tz, R, F + y, m); (a.cyl(tx, F + y, tz, R - 1.1, F + y, "air") if m != "plaster_white" else None)
a.cyl(tx, F + 45, tz, 8.4, F + 45, "polished_granite"); a.cyl(tx, F + 45, tz, 2.4, F + 45, "air"); a.cyl(tx, F + 50, tz, 2.4, F + 53, "air"); a.cone(tx, F + 55, tz, 3, F + 66, "container_red", 1.5); [a.box(tx, y, tz, tx, y + 3, tz, ("container_red", "plaster_white")[(y // 4) % 2]) for y in range(F + 67, F + 86, 4)]; a.box(tx, F + 87, tz, tx, F + 87, tz, "lamp")
a.spiral(tx, tz, F, F + 45, "metal_grate", 1, "old_steel", floors=(F + 45,)); a.box(tx - 1, F + 1, tz + 2, tx + 1, F + 3, tz + 9, "air"); a.box(tx + 5, F + 48, tz + 5, tx + 5, F + 48, tz + 5, "lamp"); TF = F
for t in np.arange(0, 2 * np.pi, 0.05):                            # the fence you can no longer see for locks
    x, z = round(tx + 13.4 * np.cos(t)), round(tz + 13.4 * np.sin(t))
    if path[max(0, x - 3):x + 4, max(0, z - 3):z + 4].any(): continue
    for y in range(F + 1, F + 4): a.box(x, y, z, x, y, z, ("container_red", "gold_block", "pink_wool", "container_blue", "green_wool", "yellow_wool", "white_steel", "white_steel", "purple_wool")[int(rng("lock", x, y, z).integers(0, 9))])
p0, p1 = (138, S + 14, 176), (84, F + 12, 212)                     # the cable and two cabins
a.line(p0, p1, "black_iron", 0.4); a.room(134, S, 172, 143, S + 8, 181, "plaster_white", "polished_granite", "slate"); a.windows(134, S + 2, 172, 143, S + 5, 181, "cottage_window", 2, 3, 2, 9); a.box(143, S + 1, 175, 143, S + 3, 177, "air"); a.box(138, S + 9, 176, 138, S + 14, 176, "old_steel"); a.box(84, HF[84, 212], 212, 84, F + 12, 212, "old_steel")
for t, c in ((0.35, "container_red"), (0.72, "container_blue")): x, y, z = [round(p0[i] + (p1[i] - p0[i]) * t) for i in range(3)]; a.box(x, y - 2, z, x, y - 1, z, "old_steel"); a.box(x - 2, y - 6, z - 1, x + 2, y - 3, z + 1, c); a.box(x - 2, y - 5, z - 1, x + 2, y - 4, z + 1, "tower_glass")

# ---- the silver building without a corner
xx, yy, zz = np.arange(W)[:, None, None] * 1.0, np.arange(H)[None, :, None] * 1.0 - S, np.arange(D)[None, None, :] * 1.0
f1 = 1 - np.sqrt(((xx - 268) / 25) ** 2 + (yy / 17) ** 2 + ((zz - 114 - 5 * np.sin(xx / 13)) / 13) ** 2); f2 = 1 - np.sqrt(((xx - 294) / 16) ** 2 + (yy / 12) ** 2 + ((zz - 116) / 13) ** 2)
fld = np.maximum(f1, f2); hole = np.sqrt(((xx - 279) / 5) ** 2 + ((yy - 4) / 6) ** 2) < 1; body = (fld > 0) & (yy > 0) & ~hole; inner = (fld > 0.14) & (yy > 0) & ~(np.sqrt(((xx - 279) / 6.6) ** 2 + ((yy - 4) / 7.6) ** 2) < 1)
a.v[body] = V("iron_block"); pan = body & (((xx.astype(int) * 3 + yy.astype(int) * 5 + zz.astype(int) * 7) % 23) == 0); a.v[pan] = V("tower_glass_lit"); a.v[inner] = 1
fl = (fld[:, S + 1:S + 2, :] > 0) & (yy == 0); a.v[fl] = V("polished_marble"); a.v[(inner & (yy == 7) & (xx < 266))] = V("polished_marble")
a.box(243, S + 1, 112, 252, S + 4, 114, "air"); a.box(272, S + 1, 113, 276, S + 4, 115, "air"); a.box(282, S + 1, 115, 285, S + 4, 117, "air"); lay((np.abs(X - 279) < 4) & (Z > 97) & (Z < 133), "polished_marble"); lay((np.abs(Z - 113) < 2) & (X > 239) & (X < 246), "pavement")
for j in range(8): a.box(250 + j, S + 1, 117, 250 + j, S + j, 118, "polished_marble") if j else None; a.box(250 + j, S + j + 1, 117, 250 + j, S + j + 4, 118, "air")
a.box(258, S + 7, 117, 259, S + 7, 118, "polished_marble"); a.box(258, S + 8, 117, 258, S + 11, 118, "air"); [a.box(x, S + 6, 112, x, S + 6, 112, "lamp") for x in (252, 262)]; [a.box(x, S + 1, z, x + 1, S + 2, z, c) for x, z, c in ((256, 108, "red_lacquer"), (264, 107, "azure_lamp"), (290, 112, "gold_block"), (297, 118, "station_violet"))]
for q in range(130): x, z = int(r.integers(240, 312)), int(r.integers(98, 132)); a.box(x, S + 1, z, x, S + 1, z, "lamp" if q % 7 == 0 else "tulip") if a.v[x, S, z] == V("grass_block") and a.v[x, S + 1, z] == 1 and q % 7 else None

# ---- the alley: signs over signs, orange tents between
SIG = ("container_red", "container_blue", "container_yellow", "plaster_white", "container_green", "pink_wool", "orange_wool", "black_iron"); NEO = ("station_violet", "azure_lamp", "amber_lamp", "lamp", "red_glass", "lumite_lamp")
def stack(x, z, face, k, w=9, d=11):
    """A box of small businesses, each with its own sign: one floor noodles, the next a dentist, the next a singing room."""
    s = rng("stack", k); b, T = front(a, x, z, w, d, face); n = int(s.integers(3, 7)); c = ("old_concrete", "brick_block", "plaster_cream", "metal_panel", "red_brick_old")[int(s.integers(0, 5))]; top = S + 1 + n * 4
    b(0, S, 0, w - 1, S, d - 1, "old_concrete"); b(0, S + 1, 0, w - 1, top, d - 1, c); b(1, S + 1, 1, w - 2, S + 3, d - 2, "air"); b(1, S + 1, 0, 2, S + 3, 0, "air"); b(4, S + 1, 0, w - 2, S + 3, 0, "glass"); b(0, S + 4, -1, w - 1, S + 4, -1, SIG[int(s.integers(0, 8))]); b(w - 3, S + 1, 4, w - 3, S + 1, 6, "spruce_planks"); b(2, S + 1, d - 2, w - 3, S + 2, d - 2, "bookshelf" if k % 2 else "crate"); b(w // 2, S + 4, 4, w // 2, S + 4, 4, "lamp")
    for f in range(1, n):
        y = S + 1 + f * 4; b(1, y + 1, 0, w - 2, y + 2, 0, "office_window_lit" if s.random() < 0.45 else "office_window"); b(1, y + 1, d - 1, w - 2, y + 2, d - 1, "office_window"); m = SIG[int(s.integers(0, 8))]; b(1, y - 1, -1, w - 2 - int(s.integers(0, 3)), y, -1, m) if f > 1 or k % 2 else None; b(2, y, -1, 3, y, -1, NEO[int(s.integers(0, 6))]) if s.random() < 0.7 else None
        u = 0 if (f + k) % 2 else w - 1; b(u, y, -2, u, y + 2, -1, SIG[int(s.integers(0, 8))]); b(u, y + 1, -2, u, y + 1, -2, NEO[int(s.integers(0, 6))])
    b(0, top + 1, 0, w - 1, top + 1, 0, c); b(2, top + 1, 5, 4, top + 2, 7, "container_green" if k % 3 == 0 else "metal_panel"); g.take(x, z, w if face in "ns" else d, d if face in "ns" else w, 0); return T(w - 2, d - 3)
st, k = [], 0
for x in range(156, 276, 10):
    if any(x - 5 < c + 6 and x + 9 > c - 6 for c in (192, 236)): continue
    for face, z in (("s", 184), ("n", 202)): st.append(stack(x, z, face, k)); k += 1
for x in range(158, 274, 13):
    if min(abs(x + 2 - 192), abs(x + 2 - 236)) < 7: continue
    zz = 196 if (x // 13) % 2 else 199; a.box(x, S + 1, zz, x, S + 3, zz, "white_steel"); a.box(x + 4, S + 1, zz, x + 4, S + 3, zz, "white_steel"); a.box(x - 1, S + 4, zz - 1, x + 5, S + 4, zz + 1, "orange_wool"); a.box(x + 1, S + 1, zz, x + 3, S + 1, zz, "spruce_planks"); a.box(x + 2, S + 2, zz, x + 2, S + 2, zz, "furnace"); a.box(x, S + 3, zz, x, S + 3, zz, "paper_lantern")
for x in range(160, 274, 9): rope_lights(a, (x, S + 9, 195), (x, S + 9, 201), 1, 2) if min(abs(x - 192), abs(x - 236)) > 6 else None

# ---- the tallest one, open at the top like a pair of tweezers
bx, bz = 257, 236
if g.free(bx - 12, bz - 11, 24, 23):
    a.box(bx - 13, S, bz - 12, bx + 13, S, bz + 12, "polished_granite")
    for y in range(1, 118):
        q = 11.5 - 4.6 * (y / 118) ** 1.5; i = int(round(q)); a.box(bx - i, S + y, bz - i, bx + i, S + y, bz + i, "tower_glass" if y % 5 else "white_steel"); [a.box(bx + s * i, S + y, bz + e * i, bx + s * i, S + y, bz + e * i, "white_steel") for s in (-1, 1) for e in (-1, 1)]
        if y > 98: a.box(bx - 2, S + y, bz - i, bx + 2, S + y, bz + i, "air")
        if y % 5 == 2: [a.box(bx + s * i, S + y, bz + u, bx + s * i, S + y, bz + u + 1, "tower_glass_lit") for s in (-1, 1) for u in (-4, 2) if rng("lot", y, u, s).random() < 0.3]
    a.box(bx - 9, S + 1, bz - 9, bx + 9, S + 6, bz + 9, "air"); a.box(bx - 3, S + 1, bz - 3, bx + 3, S + 97, bz + 3, "old_concrete"); a.box(bx - 2, S + 1, bz - 2, bx + 2, S + 98, bz + 2, "air"); a.box(bx - 7, S + 92, bz - 7, bx + 7, S + 97, bz + 7, "air"); a.box(bx - 7, S + 91, bz - 7, bx + 7, S + 91, bz + 7, "polished_marble"); a.box(bx - 2, S + 92, bz - 2, bx + 2, S + 98, bz + 2, "air"); a.box(bx - 2, S + 98, bz - 8, bx + 2, S + 98, bz + 8, "tower_glass"); a.spiral(bx, bz, S, S + 91, "metal_grate", 1, "old_steel", floors=(S + 91,)); a.box(bx - 1, S + 1, bz + 3, bx + 1, S + 3, bz + 3, "air"); [a.box(bx + u, S + 1, bz + v, bx + u, S + 4, bz + v, "air") for u in (-1, 0, 1) for v in (-11, -10, 10, 11)]; a.box(bx + 5, S + 96, bz, bx + 5, S + 96, bz, "lamp"); g.take(bx - 13, bz - 12, 27, 25, 1); tall = True
else: tall = False

# ---- slabs of flats with a number on the side, offices, the rest
def flats(x, z, w, d, f, k): h = (int(rng("apt", k).integers(9, 17))) * 4; a.box(x, S, z, x + w - 1, S + h, z + d - 1, "plaster_white"); c = ("container_blue", "container_green", "plaster_ochre", "container_red")[k % 4]; a.windows(x, S + 2, z, x + w - 1, S + h - 1, z + d - 1, "office_window", 2, 2, 1, 2, "office_window_lit", 0.1, k); a.box(x, S + h - 8, z, x + w - 1, S + h - 7, z + d - 1, c); [a.box(q, S + h - 14 - j, z + d // 2 + v, q, S + h - 14 - j, z + d // 2 + v, c) for q in (x, x + w - 1) for j, v in (((0, 0), (1, 0), (2, 0), (3, 0), (4, 0)) if k % 3 == 0 else ((0, -1), (0, 0), (0, 1), (1, 1), (2, 0), (3, -1), (4, -1), (4, 0), (4, 1)))]; a.box(x + 1, S + 1, z + 1, x + w - 2, S + 4, z + d - 2, "air"); a.box(x + w // 2 - 1, S + 1, z, x + w // 2 + 1, S + 3, z + d - 1, "air"); a.box(x, S + h + 1, z, x + w - 1, S + h + 1, z + d - 1, "slate")
def tower(x, z, w, d, f, k): s = rng("se", k); b = Building(p, w, d, int(s.integers(7, 19)), ("glass", "slab", "glass", "stone")[k % 4], k, 1, float(s.choice([0.12, 0.25, 0.4])), 0.08); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete")
g.taken |= (HF != S)
n1 = g.lots(4000, 7, (22, 30), (9, 11), flats); n2 = g.lots(5000, 14, (14, 19), (14, 19), tower)
for q in range(9000):
    hor = r.random() < 0.6; x, z = int(r.integers(144, W - 14)), int(r.integers(90, D - 14)); q2 = (9, 11) if hor else (11, 9)
    if not g.free(x, z, *q2): continue
    f = [e for e in g.faces(x, z, *q2, far=4) if e in ("ns" if hor else "we")]
    if f: st.append(stack(x, z, f[0], k)); k += 1
print("   ", n1, "flats", n2, "towers", k, "stacks", "tall", tall)
for q in range(560):
    x, z = (int(r.integers(10, 142)), int(r.integers(146, D - 10))) if q > 300 else (int(r.integers(8, W - 8)), int(r.integers(8, D - 8))); y = HF[x, z]
    if not g.town[x, z] or a.v[x, y, z] != V("grass_block") or path[x - 2:x + 3, z - 2:z + 3].any() or palace[x, z] and 34 < x < 130 or (a.v[x - 2:x + 3, y + 3:y + 30, z - 2:z + 3] > 1).any(): continue
    c = q % 5; a.pine(x, y + 1, z, int(r.integers(8, 14))) if c == 0 else a.tree(x, y + 1, z, 0.7 + r.random() * 0.5, ("cherry_log", "maple_log", "oak_log", "maple_log")[c - 1], ("cherry_leaves", "maple_leaves", "oak_leaves", "goldleaf_leaves")[c - 1], q)
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1); low = (HF == S); street_things(a, S, g.road & sky & low & (np.hypot(X - 150, Z - 138) > 13), g.walk & sky & low, 5, 40, 30, 6)
a.swap("asphalt", "grass_block", 0.08, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); a.swap("stone_bricks", "mossy_bricks", 0.08, 5, 2); a.vines(0.004, 5, 8, (slice(150, W), slice(S + 1, S + 60), slice(90, D)))
a.spiral(tx, tz, TF, TF + 45, "metal_grate", 1, "old_steel", floors=(TF + 45,))

p.chest(a, AX - 7, B + 2, 47, "ancient", "vault"); p.chest(a, tx + 5, TF + 46, tz - 5, "city", "chest"); p.chest(a, 254, S + 1, 108, "city", "chest"); p.chest(a, *hz_[2], "settlement", "chest"); p.chest(a, st[4][0], S + 1, st[4][1], "city", "crate"); p.chest(a, 303, S - 5, 160, "ruin_common", "crate")
if tall: a.spiral(bx, bz, S, S + 91, "metal_grate", 1, "old_steel", floors=(S + 91,)); p.chest(a, bx + 6, S + 92, bz + 5, "city", "chest")
p.pad(125, 34, y=101, at=(-32, 0)); p.pad(125, 34, y=101, at=(35, 0))
