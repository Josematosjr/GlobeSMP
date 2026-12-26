"""Chicago: black towers on a grey lake. A green river between walls, bridges stuck half open, a silver bean that still shows you the sky,
a pier with a wheel, an iron railway bent round the middle of town, and a theatre with half its name still lit."""
from town import *
from city import Building, Ground, street_things

p = Place("earth_chicago", "Chicago", "earth", lat=41.88, lon=-87.62, shift=(-110, 40), r=230, kind="city", loot="city", lights=40,
          text="The wind came first and it will be here after. In between there was music.")
W, D, H, S = 380, 330, 176, 12
a = p.piece("city", W, H, D, sit="fixed", y=99 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "chicago", edge=13)
X, Z, r = g.X, g.Z, rng("chicago")
RZ = lambda x: 78 + 7 * np.sin(x / 38.0)               # the river, west to east
river = (np.abs(Z - RZ(X)) < 10) | (np.abs(X - 92 - 4 * np.sin(Z / 30)) < 8) & (Z > 78) & (Z < 316); quay = np.zeros((W, D), bool)
for u in range(-3, 4):
    for v in range(-3, 4): quay |= np.roll(np.roll(river, u, 0), v, 1)
quay &= ~river; park = (X > 268) & (Z > 112) & (Z < 262)
XS, ZS = (28, 60, 124, 160, 196, 232, 266), (26, 48, 112, 146, 180, 214, 248, 282)
road = np.zeros((W, D), bool)
for x in XS: road |= np.abs(X - x) < 3.4
for z in ZS: road |= (np.abs(Z - z) < 3.2) & (X < 270)
road |= (np.abs(X - 334) < 4) & (Z > 92); road &= ~park | (np.abs(X - 334) < 4); road &= ~river & ~quay
g.streets(road, "asphalt", 3, "pavement"); g.lay(road & ((np.abs(X - 334) < 0.6) | (np.abs(X - 266) < 0.6)) & (Z.astype(int) % 6 < 3), "asphalt_line")
g.taken |= river | quay | park
for y in range(S - 6, S + 1): a.v[:, y][(river | quay) & g.town] = V("limestone_bricks" if y > S - 6 else "stone")
for y in range(S - 5, S + 1): a.v[:, y][river & g.town] = V("water" if y <= S - 2 else "air")
g.lay(quay, "limestone")
for x in range(30, 330, 34):                       # stairs down to the water
    for s in (-1, 1):
        z = int(round(RZ(x) + s * 9.3))
        if not (g.town[x, z] and river[x, z]) or 78 < x < 106: continue
        for k in range(3): a.box(x + k, S - 5, z, x + k, S - 2 + k, z, "limestone_bricks"); a.box(x + k, S - 1 + k, z, x + k, S + 4, z, "air")
        a.box(x + 2, S, min(z, z + 2 * s), x + 3, S, max(z, z + 2 * s), "limestone_bricks")


def bascule(at, axis, lift, seed):
    """A bridge of two leaves. lift: how far each one stands open, in degrees."""
    c = int(round(RZ(at))) if axis == "z" else int(round(92 + 4 * np.sin(at / 30)))
    half = 14 if axis == "z" else 12
    for s, deg in ((-1, lift[0]), (1, lift[1])):
        for k in np.arange(0, half, 0.45):
            t = np.radians(deg); o, y = c + s * (half - k * np.cos(t)), S + k * np.sin(t)
            for w in range(-4, 5): q = (at + w, round(y), round(o)) if axis == "z" else (round(o), round(y), at + w); a.box(*q, *q, "girder_red" if abs(w) == 4 else "metal_grate"); (a.box(q[0], q[1] + 1, q[2], q[0], q[1] + 1 + (int(k) % 3 == 0), q[2], "girder_red") if abs(w) == 4 else None)
    for s in (-1, 1):
        for w in (-1, 1): x, z = (at + w * 7, c + s * (half + 1)) if axis == "z" else (c + s * (half + 1), at + w * 7); a.box(x - 1, S + 1, z - 1, x + 1, S + 7, z + 1, "limestone_bricks"); a.hip(x - 1, S + 8, z - 1, x + 1, z + 1, "green_copper", 1, 2); a.box(x, S + 5, z + s if axis == "z" else z, x if axis == "z" else x + s, S + 5, z + s if axis == "z" else z, "cottage_window")


for x, l in ((28, (0, 0)), (60, (0, 38)), (124, (0, 0)), (160, (52, 56)), (196, (0, 0)), (232, (44, 0)), (266, (0, 0))): bascule(x, "z", l, x)
for z, l in ((112, (0, 0)), (146, (48, 50)), (180, (0, 0)), (214, (0, 0)), (248, (30, 0)), (282, (0, 0))): bascule(z, "x", l, z)
bx = 334; a.box(bx - 5, S, int(RZ(bx)) - 13, bx + 5, S, int(RZ(bx)) + 13, "old_concrete"); g.road[bx - 4:bx + 5, 60:100] |= g.town[bx - 4:bx + 5, 60:100]

# ---- the black giant: nine tubes that stop at different heights
def giant(x, z, t, hs):
    for i in range(3):
        for j in range(3):
            h = hs[i][j]; X0, Z0 = x + i * t, z + j * t; a.box(X0, S + 1, Z0, X0 + t, S + h, Z0 + t, "black_iron")
            for y in range(S + 3, S + h - 1, 4): a.windows(X0, y, Z0, X0 + t, y + 1, Z0 + t, "tower_glass", 2, 2, 1, 9, "tower_glass_lit", 0.05, y)
            for y in (S + 32, S + 72, S + 104): (a.walls(X0, y, Z0, X0 + t, y + 3, Z0 + t, "dark_concrete") if y + 4 < h + S else None)
    X1, Z1 = x + 3 * t, z + 3 * t; a.box(x + 2, S + 1, z + 2, X1 - 2, S + 8, Z1 - 2, "air"); a.box(x + 1, S, z + 1, X1 - 1, S, Z1 - 1, "polished_granite"); a.box(x + t + 2, S + 1, Z1 - 2, X1 - t - 2, S + 5, Z1, "air"); [a.box(u, S + 1, v, u, S + 8, v, "dark_concrete") for u in (x + t, x + 2 * t) for v in (z + t, z + 2 * t)]
    cx, cz, top = x + t + t // 2, z + t + t // 2, S + hs[1][1]; a.box(cx - 2, S + 1, cz - 2, cx + 2, top + 1, cz + 2, "air"); a.walls(cx - 3, S + 1, cz - 3, cx + 3, S + 8, cz + 3, "polished_slate"); a.box(cx - 1, S + 1, cz + 3, cx + 1, S + 3, cz + 3, "air")
    a.box(x + t + 1, top - 5, z + t + 1, x + 2 * t - 1, top - 1, z + 2 * t - 1, "air"); a.box(x + t + 1, top - 6, z + t + 1, x + 2 * t - 1, top - 6, z + 2 * t - 1, "polished_granite"); a.walls(x + t, top - 5, z + t, x + 2 * t, top - 3, z + 2 * t, "tower_glass"); a.spiral(cx, cz, S, top - 6, "metal_grate", 1, "girder_steel", floors=(top - 6,)); [a.box(cx - 2, y, cz - 2, cx - 2, y, cz - 2, "lantern") for y in range(S + 14, top - 8, 12)]
    a.box(x + t - 2, top - 5, cz - 1, x + t, top - 3, cz + 1, "air") ; a.box(x + t - 3, top - 6, cz - 1, x + t, top - 6, cz + 1, "tower_glass"); a.walls(x + t - 3, top - 5, cz - 2, x + t, top - 2, cz + 2, "glass"); a.box(x + t - 2, top - 5, cz - 1, x + t, top - 3, cz + 1, "air")       # a glass box over the drop
    for u in (cx - 4, cx + 4): a.box(u, top + 1, cz, u, top + 6, cz, "white_steel"); a.box(u, top + 7, cz, u, min(H - 3, top + 24), cz, "container_red" if u < cx else "white_steel"); a.box(u, min(H - 2, top + 25), cz, u, min(H - 2, top + 25), cz, "lamp")
    return cx, cz, top - 6
GX, GZ = 129, 186
gi = giant(GX, GZ, 9, ((62, 104, 84), (104, 132, 132), (84, 104, 62))); g.take(GX, GZ, 28, 28, 1)

# ---- two corncobs with cars in them, by the river
for cx, cz in ((180, 98 - 1), (212, 97)):
    if g.taken[cx - 8:cx + 9, cz - 6:cz + 7].mean() > 0.75: continue
    pass
def corncob(cx, cz, h):
    a.cyl(cx, S + 1, cz, 8, S + h, "old_concrete"); g.take(cx - 10, cz - 10, 21, 21, 0)
    for y in range(S + 3, S + h, 3):
        low = y < S + 26
        for k in range(16):
            t = k * np.pi / 8; [a.box(round(cx + d * np.cos(t + o)), y, round(cz + d * np.sin(t + o)), round(cx + d * np.cos(t + o)), y, round(cz + d * np.sin(t + o)), "old_concrete") for d in (8.6, 9.4) for o in (-0.09, 0, 0.09)]
        a.cyl(cx, y + 1, cz, 8, y + 2, "air" if low else "tower_glass", inner=5 if low else 7)
        if low: [a.box(round(cx + 7 * np.cos(t)), y + 1, round(cz + 7 * np.sin(t)), round(cx + 7 * np.cos(t)), y + 1, round(cz + 7 * np.sin(t)), str(r.choice(["container_blue", "container_red", "container_yellow", "white_steel", "rusty_steel"]))) for t in np.arange(0, 6.28, 0.7) if r.random() < 0.75]
    a.cyl(cx, S + h + 1, cz, 4, S + h + 5, "old_concrete")
free = [(x, z) for z in range(20, 60) for x in range(130, 262) if not g.taken[x - 10:x + 11, z - 10:z + 11].any()]
for k in range(2):
    fr = [(x, z) for x in range(16, 262) for z in range(14, 128) if not g.taken[x - 10:x + 11, z - 10:z + 11].any() and g.town[x, z]]
    if fr: c = fr[len(fr) * (k + 1) // 3]; corncob(c[0], c[1], 62 - k * 4)

# ---- the white clock tower and the gothic one, facing each other over the bridge
def clock(x, z):
    a.box(x, S + 1, z, x + 17, S + 44, z + 15, "white_marble"); a.windows(x, S + 4, z, x + 17, S + 42, z + 15, "office_window", 1, 3, 2, 1, "office_window_lit", 0.06, 1); a.box(x + 5, S + 45, z + 4, x + 12, S + 66, z + 11, "white_marble"); a.windows(x + 5, S + 60, z + 4, x + 12, S + 64, z + 11, "dark_concrete", 1, 5, 1, 9)
    for q in (z + 3, z + 12): [a.box(x + 8 + u, S + 53 + v, q, x + 8 + u, S + 53 + v, q, "gold_block" if np.hypot(u, v) > 3 else "black_iron") for u in range(-4, 5) for v in range(-4, 5) if np.hypot(u, v) < 4.3]; a.box(x + 8, S + 53, q, x + 8, S + 55, q, "white_steel"); a.box(x + 8, S + 53, q, x + 10, S + 53, q, "white_steel")
    a.hip(x + 5, S + 67, z + 4, x + 12, z + 11, "green_copper", 0, 2); a.box(x + 8, S + 75, z + 7, x + 8, S + 80, z + 7, "gold_block"); g.take(x, z, 18, 16, 1)
def crown(x, z):
    a.box(x, S + 1, z, x + 15, S + 58, z + 15, "gothic_stone"); a.windows(x, S + 4, z, x + 15, S + 56, z + 15, "office_window", 1, 3, 1, 1, "office_window_lit", 0.06, 2); a.cyl(x + 7.5, S + 59, z + 7.5, 5, S + 74, "gothic_stone"); a.windows(x + 3, S + 62, z + 3, x + 12, S + 70, z + 12, "dark_concrete", 1, 8, 2, 9)
    for q in ((0, 0), (15, 0), (0, 15), (15, 15)): a.box(x + q[0], S + 59, z + q[1], x + q[0], S + 68, z + q[1], "gothic_stone"); a.line((x + q[0], S + 67, z + q[1]), (x + 7 + (q[0] > 0), S + 73, z + 7 + (q[1] > 0)), "gothic_tracery")
    a.cone(x + 7.5, S + 75, z + 7.5, 5, S + 82, "gothic_stone", 1); a.box(x + 2, S + 1, z + 2, x + 13, S + 7, z + 13, "air"); a.box(x + 6, S + 1, z + 15, x + 9, S + 5, z + 15, "air"); a.box(x + 1, S, z + 1, x + 14, S, z + 14, "polished_granite"); a.box(x + 7, S + 7, z + 7, x + 8, S + 7, z + 8, "lamp"); g.take(x, z, 16, 16, 1)
for fn, w, d, want in ((clock, 18, 16, (214, 60)), (crown, 16, 16, (248, 58))):
    fr = [(np.hypot(x - want[0], z - want[1]), x, z) for x in range(130, 330) for z in range(14, 130) if g.town[x, z] and not g.taken[x - 1:x + w + 1, z - 1:z + d + 1].any()]
    if fr: _, x, z = min(fr); fn(x, z)

# ---- the elevated railway, once round the loop
L = S + 8; loop = [(160, 112), (232, 112), (232, 248), (160, 248)]
def track(p0, p1, gap=None):
    n = max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1])); ax = p0[1] == p1[1]
    for k in range(-3, n + 4):
        x, z = (p0[0] + (k if p1[0] > p0[0] else -k), p0[1]) if ax else (p0[0], p0[1] + (k if p1[1] > p0[1] else -k))
        if gap and gap[0] < k < gap[1]: continue
        a.box(x - (0 if ax else 3), L, z - (3 if ax else 0), x + (0 if ax else 3), L, z + (3 if ax else 0), "dark_beam"); [a.box(x if ax else x + e, L + 1, z + e if ax else z, x if ax else x + e, L + 1, z + e if ax else z, "rusty_steel") for e in (-2, -1, 1, 2)]; [a.box(x if ax else x + e, L + (k % 4 == 0), z + e if ax else z, x if ax else x + e, L + 1, z + e if ax else z, "girder_steel") for e in (-3, 3)]
        if k % 9 == 0: [a.box(x if ax else x + e, S + 1, z + e if ax else z, x if ax else x + e, L - 1, z + e if ax else z, "girder_steel") for e in (-4, 4)]; a.box(x - (0 if ax else 4), L - 1, z - (4 if ax else 0), x + (0 if ax else 4), L - 1, z + (4 if ax else 0), "girder_steel")
for k in range(4): track(loop[k], loop[(k + 1) % 4], (52, 66) if k == 2 else None)
for q in loop: a.box(q[0] - 3, L + 1, q[1] - 3, q[0] + 3, L + 1, q[1] + 3, "air"); a.box(q[0] - 3, L, q[1] - 3, q[0] + 3, L, q[1] + 3, "dark_beam")
for k in range(3):                              # a train that never got to the next stop
    z = 160 + k * 15; x = 232; a.box(x - 2, L + 2, z, x + 1, L + 6, z + 13, "white_steel"); a.box(x - 1, L + 3, z + 1, x, L + 5, z + 12, "air"); a.box(x - 2, L + 4, z + 1, x + 1, L + 5, z + 12, "glass"); a.box(x - 1, L + 3, z + 1, x, L + 5, z + 12, "air"); a.box(x - 2, L + 3, z, x + 1, L + 3, z + 13, "container_blue"); a.box(x - 1, L + 2, z + 1, x, L + 2, z + 12, "metal_grate"); a.box(x - 1, L + 3, z + 1, x, L + 3, z + 12, "air"); [a.box(x - 2, L + 3, q, x - 2, L + 5, q + 1, "air") for q in (z + 3, z + 9)]; a.box(x - 1, L + 3, z, x, L + 5, z, "air") if k else None; a.box(x - 1, L + 3, z + 13, x, L + 5, z + 13, "air") if k < 2 else None
a.box(224, L + 1, 158, 229, L + 2, 206, "spruce_planks"); a.box(224, L + 3, 158, 224, L + 3, 206, "girder_steel"); a.box(223, L + 8, 162, 229, L + 8, 202, "green_copper"); [a.box(225, L + 3, z, 225, L + 7, z, "girder_steel") for z in range(162, 204, 10)]; [a.box(227, L + 7, z, 227, L + 7, z, "lantern") for z in range(166, 202, 10)]; [a.box(224, S + 1, z, 224, L, z, "girder_steel") for z in range(158, 207, 12)]
a.flight(226, S + 1, 158 - 10, 0, 1, 10, "metal_grate", 1, 1, S + 1); a.box(225, L + 3, 157, 227, L + 7, 160, "air")
for m in range(224, 230): g.taken[m, 144:210] = True

# ---- the park on the lake: the bean, the shell, the fountain with horses of water
g.lay(park, "grass_block"); g.lay(park & ((np.abs(Z - 186) < 2) | (np.abs(X - 300) < 2) | (np.hypot(X - 300, Z - 146) < 17) | (np.hypot(X - 300, Z - 226) < 21)), "path_stones"); g.lay((np.abs(X - 334) < 4) & park, "asphalt")
cx, cz = 300, 146
for x in range(cx - 13, cx + 14):
    for z in range(cz - 8, cz + 9):
        for y in range(0, 11):
            u, w, q = (x - cx) / 12.5, (z - cz) / 7.4, (y - 5 - 1.4 * (abs(x - cx) < 5)) / 5.2; d = u * u + w * w + q * q
            if d < 1 and not ((abs(x - cx) < 6 - y * 0.9) and y < 5): a.box(x, S + 1 + y, z, x, S + 1 + y, z, "iron_block" if (x * 3 + y * 5 + z) % 11 else "clear_ice")
sx, sz = 308, 118                                    # a stage under curled steel
for t in range(0, 181, 3):
    for k, d in ((0, 11), (1, 12.5), (2, 14)): x, y = round(sx + d * np.cos(np.radians(t))), round(S + 1 + d * 0.9 * np.sin(np.radians(t)) + (3 * np.sin(t / 14) if k else 0)); a.box(x, max(S + 1, y), sz + k * 2 - 2, x, max(S + 1, y), sz + k * 2 - 1, "white_steel")
a.box(sx - 9, S + 1, sz - 4, sx + 9, S + 1, sz + 3, "spruce_planks"); [a.box(sx + q, S + 2, sz - 2, sx + q, S + 2, sz - 2, "black_iron") for q in (-5, 0, 5)]; a.box(sx, S + 9, sz, sx, S + 9, sz, "lamp")
fx, fz = 300, 226
for k, (R, y) in enumerate(((13, 1), (8, 3), (4.4, 6))): a.cyl(fx, S + 1, fz, R, S + y, "rose_sandstone"); a.cyl(fx, S + y, fz, R - 1, S + y, "water"); a.cyl(fx, S + y, fz, R, S + y, "rose_sandstone", inner=R - 1)
a.box(fx, S + 7, fz, fx, S + 14, fz, "water"); [a.box(round(fx + 10 * np.cos(t)), S + 2, round(fz + 10 * np.sin(t)), round(fx + 10 * np.cos(t)), S + 3, round(fz + 10 * np.sin(t)), "green_copper") for t in (0.8, 2.4, 3.9, 5.5)]
for k in range(60):
    x, z = int(r.integers(272, 328)), int(r.integers(116, 258))
    if g.town[x, z] and a.v[x, S, z] == V("grass_block") and (a.v[x - 2:x + 3, S + 1:S + 8, z - 2:z + 3] < 2).all(): a.tree(x, S + 1, z, 0.7 + r.random() * 0.5, "maple_log", ("maple_leaves", "goldleaf_leaves", "oak_leaves")[k % 3], k)

# ---- the pier, its wheel, its glass hall
pz, px0 = 40, 276; pier = (np.abs(Z - pz) < 13) & (X > px0) & (X < 372); g.town |= pier; g.taken |= pier
for y in range(0, S + 1): a.v[:, y][pier] = V("old_concrete" if y < S else "driftwood")
for y in range(S + 1, S + 14): a.v[:, y][pier] = 1
g.lay(pier & (np.abs(np.abs(Z - pz) - 12) < 1), "old_concrete"); wx, R = 318, 21; cy = S + R + 4
for t in np.arange(0, 360, 1.1): c, s = np.cos(np.radians(t)), np.sin(np.radians(t)); a.box(round(wx + R * c), round(cy + R * s), pz - 1, round(wx + R * c), round(cy + R * s), pz + 1, "white_steel")
for t in range(0, 360, 30): c, s = np.cos(np.radians(t)), np.sin(np.radians(t)); a.line((wx, cy, pz), (round(wx + R * c), round(cy + R * s), pz), "white_steel"); (a.box(round(wx + (R + 2) * c) - 1, round(cy + (R + 2) * s) - 1, pz - 1, round(wx + (R + 2) * c) + 1, round(cy + (R + 2) * s) + 1, pz + 1, ("container_red", "container_blue")[(t // 30) % 2]) if t not in (120, 300, 270) else None)
[a.line((wx + s * 10, S + 1, pz + e * 4), (wx, cy, pz + e * 3), "white_steel", 0.8) for s in (-1, 1) for e in (-1, 1)]; a.box(wx, cy, pz - 3, wx, cy, pz + 3, "lamp")
a.room(284, S, pz - 9, 298, S + 9, pz + 9, "red_brick_old", "polished_granite", "green_copper"); a.windows(284, S + 3, pz - 9, 298, S + 7, pz + 9, "cottage_window", 2, 4, 2, 9); a.box(284, S + 1, pz - 2, 298, S + 5, pz + 2, "air"); [a.box(q, S + 10, pz - 8, q + 3, S + 20, pz - 5, "red_brick_old") for q in (284, 295)]; [a.hip(q, S + 21, pz - 8, q + 3, pz - 5, "green_copper", 0, 2) for q in (284, 295)]
a.cyl(356, S + 1, pz, 9, S + 8, "red_brick_old", inner=8); a.cyl(356, S + 1, pz, 8, S + 8, "air"); a.dome(356, S + 9, pz, 9, "green_copper", 8, 1.5); a.box(346, S + 1, pz - 1, 349, S + 4, pz + 1, "air"); a.box(356, S + 15, pz, 356, S + 15, pz, "lamp"); [stall(a, q, S + 1, pz + 7, ("awning_red", "awning_blue")[i % 2]) for i, q in enumerate((330, 338))]

# ---- the theatre: a tall sign, a canopy of bulbs, a hall in red and gold
def theatre(x, z):
    a.box(x, S + 1, z, x + 21, S + 20, z + 20, "ochre_bricks"); a.box(x + 1, S + 1, z + 2, x + 20, S + 17, z + 19, "air"); a.box(x + 1, S, z + 1, x + 20, S, z + 19, "red_wool"); a.arch("z", z, 2, x + 10, S + 10, 6, "gold_block", 6); a.box(x + 7, S + 1, z, x + 14, S + 4, z + 2, "air")
    a.box(x + 3, S + 6, z - 4, x + 18, S + 8, z - 1, "container_red"); [a.box(x + q, S + 6 + (q % 2), z - 5, x + q, S + 6 + (q % 2), z - 5, "lamp" if r.random() < 0.7 else "black_iron") for q in range(3, 19)]; a.box(x + 2, S + 9, z - 3, x + 4, S + 30, z - 2, "container_red"); [a.box(x + 3, S + y, z - 4, x + 3, S + y + 1, z - 4, "amber_lamp" if y % 6 < 4 and y < 24 else "white_steel") for y in range(11, 29, 3)]
    a.box(x + 2, S + 1, z + 13, x + 19, S + 2, z + 19, "spruce_planks"); a.box(x + 1, S + 3, z + 13, x + 4, S + 15, z + 13, "red_wool"); a.box(x + 17, S + 3, z + 13, x + 20, S + 15, z + 13, "red_wool"); a.box(x + 1, S + 14, z + 13, x + 20, S + 17, z + 13, "gold_block"); [a.box(x + 3, S + 1, q, x + 9, S + 1, q, "red_wool") or a.box(x + 12, S + 1, q, x + 18, S + 1, q, "red_wool") for q in range(z + 5, z + 9, 2)]; a.box(x + 1, S + 1, z + 12, x + 1, S + 1, z + 12, "spruce_planks"); a.box(x + 10, S + 16, z + 8, x + 11, S + 16, z + 9, "gold_block"); a.box(x + 10, S + 15, z + 8, x + 11, S + 15, z + 9, "lamp")
    a.box(x + 1, S + 7, z + 2, x + 20, S + 7, z + 6, "gold_block"); a.box(x + 10, S + 1, z + 12, x + 11, S + 1, z + 12, "spruce_planks"); g.take(x, z - 5, 22, 26, 0); return x + 17, S + 3, z + 17
fr = [(np.hypot(x - 200, z - 190), x, z) for x in range(100, 262) for z in range(116, 300) if not g.taken[x:x + 22, z:z + 21].any() and g.road[x + 5:x + 17, z - 8:z].any()]
th = None
if fr: _, x, z = min(fr); th = theatre(x, z)

# ---- everything else
def block(x, z, w, d, f, k):
    s = rng("cb", k); near = np.hypot(x - 195, z - 170); st = ("deco", "glass", "slab", "brickdeco", "stone")[int(s.integers(0, 5))] if near < 95 else ("brick", "brick", "slab", "brickdeco")[int(s.integers(0, 4))]; fl = int(np.clip(24 - near / 8 + s.normal(0, 4), 3, 28)) if near < 120 else int(s.integers(2, 6))
    b = Building(p, w, d, fl, st, k, 1 if s.random() < 0.6 else 0, float(s.choice([0.12, 0.25, 0.4])), 0.05); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete"); q2 = a.v[x:x + w, S + 1:S + 130, z:z + d]; q2[q2 == V("old_concrete")] = V(("old_concrete", "limestone_bricks", "polished_granite", "old_concrete", "gothic_stone")[int(s.integers(0, 5))])
print("   ", g.lots(9000, 60, (15, 28), (14, 26), block, gap=0) + g.lots(6000, 40, (11, 15), (11, 16), lambda x, z, w, d, f, k: block(x, z, w, d, f, 500 + k), gap=0), "blocks")
for k in range(80):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 30, z - 2:z + 3] > 1).any() or a.v[x, S, z] != V("grass_block"): continue
    a.tree(x, S + 1, z, 0.7 + r.random() * 0.5, "maple_log", ("maple_leaves", "goldleaf_leaves")[k % 2], k)
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1); street_things(a, S, g.road & (a.v[:, S + 1:S + 6] < 2).all(axis=1), g.walk & sky, 5, 50, 44, 20)
a.swap("asphalt", "grass_block", 0.10, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); a.vines(0.004, 5, 8, (slice(0, W), slice(S + 1, H), slice(0, D))); a.grow(0.015, 6, (slice(0, W), slice(S, H), slice(0, D)))
a.spiral(gi[0], gi[1], S, gi[2], "metal_grate", 1, "girder_steel", floors=(gi[2],))

p.chest(a, gi[0] + 3, gi[2] + 1, gi[1] + 3, "city", "vault"); p.chest(a, 231, L + 3, 200, "city", "chest"); p.chest(a, 360, S + 1, pz + 3, "city", "chest")
if th: p.chest(a, *th, "city", "chest")
p.chest(a, sx + 8, S + 2, sz - 3, "city", "crate"); p.chest(a, 296, S + 1, pz + 7, "city", "crate")
p.pad(155, 45, y=99, at=(-40, 0)); p.pad(145, 45, y=99, at=(30, 0))
