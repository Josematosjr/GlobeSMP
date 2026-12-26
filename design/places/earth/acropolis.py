"""The Acropolis: a rock with walls on it, temples in white marble, a theatre in its side, an old quarter of small houses at its foot."""
from kit import *

p = Place("earth_acropolis", "Acropolis", "earth", lat=37.9715, lon=23.7257, shift=(20, -125), r=128, kind="ruin",
          text="They rebuilt one column a year. There are eleven left to do.")
W, D, H, G = 232, 190, 72, 6
a = p.piece("rock", W, H, D, sit="ground", y=-G, base="limestone")
a.either = True
V = p.num
r = rng("acro")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3 = noise2(W, D, 30, "a1"), noise2(W, D, 10, "a2"), noise2(W, D, 4, "a3")
F = G + 1
M, S, C = "white_marble", "marble_pillar", "polished_marble"
cx, cz, TOP = 118, 74, 34
u, v = (X - cx) / 84, (Z - cz) / 44
e = (np.abs(u) ** 2.6 + np.abs(v) ** 2.4) ** (1 / 2.5) + (n2_ - 0.5) * 0.05
hh = np.where(e < 0.8, TOP, np.where(e < 0.97, TOP * np.clip((0.97 - e) / 0.17, 0, 1) ** 0.55, 0))
rampart = (e < 0.8)
apron = np.clip((1.24 - e) / 0.27, 0, 1) * 9 + (n2_ - 0.5) * 3          # softer slope at the foot
rim = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n2_ - 0.5) * 8
yard = rim > 3
hh = np.where(yard, np.minimum(np.maximum(hh, apron), rim * 1.0), 0); hh = np.clip(hh, 0, None)
# a road up the west end, ramp of seven wide
for x in range(4, 44):
    k = np.clip((x - 4) / 34, 0, 1) * TOP; zr = slice(cz - 5, cz + 6); hh[x, zr] = k
for x in range(36, 62): hh[x, cz - 9:cz + 10] = np.clip((x - 4) / 34, 0, 1) * TOP
top = np.round(G + hh).astype(int)
Y = np.arange(H)[None, :, None]
a.v[(Y > G) & (Y <= top[:, None, :])] = V("limestone")
gx, gz = np.gradient(hh); steep = np.hypot(gx, gz) + (n3 - 0.5) * 0.4
for x, z in zip(*np.nonzero(yard)):
    if hh[x, z] >= TOP - 0.4: a.v[x, top[x, z], z] = V("limestone" if n2_[x, z] > 0.45 else "coarse_dirt" if n3[x, z] > 0.62 else "sandstone")
    elif steep[x, z] < 0.95: a.v[x, top[x, z], z] = V("savanna_grass" if n1[x, z] > 0.42 else "grass_block")
    elif n3[x, z] > 0.55: a.v[x, top[x, z], z] = V("worn_limestone")
T = G + TOP
# ---- the wall round the top
edge = rampart & ~(np.roll(rampart, 1, 0) & np.roll(rampart, -1, 0) & np.roll(rampart, 1, 1) & np.roll(rampart, -1, 1))
for x, z in zip(*np.nonzero(edge)):
    if x < 56 and abs(z - cz) < 12: continue
    a.box(x, T - 7 - int(n1[x, z] * 9), z, x, T + 1 + (n2_[x, z] > 0.35), z, "limestone_bricks" if n3[x, z] > 0.35 else "worn_limestone")
for x in range(4, 46):                                                     # the ramp: worn marble slabs with steps
    y = int(top[x, cz]); a.box(x, y, cz - 4, x, y, cz + 4, C if x % 5 else M)
    for q in (-6, 6): a.box(x, max(1, y - 6), cz + q, x, y + 1, cz + q, "limestone_bricks")


def column(x, z, y, h, broken=0, r0=1.45, cap=True):
    k = h - broken
    if k <= 0: a.box(x, y, z, x, y, z, S); return
    a.cyl(x, y, z, r0, y + k - 1, S)
    if not broken and cap: a.box(x - 1, y + h - 1, z - 1, x + 1, y + h - 1, z + 1, C)


# ---- gateway: two halls of columns either side of the ramp's end
gx0 = 48
a.box(gx0 - 2, T, cz - 16, gx0 + 16, T, cz + 16, C)
for z in (-14, -9, -4, 4, 9, 14):
    for x in (gx0, gx0 + 13): column(x, cz + z, T + 1, 12, 0 if abs(z) < 12 else int(r.integers(0, 6)), 1.2)
a.box(gx0 - 1, T + 13, cz - 10, gx0 + 1, T + 14, cz + 10, M); a.box(gx0 + 12, T + 13, cz - 10, gx0 + 14, T + 14, cz + 10, M)
for k in range(10): a.box(gx0 - 1, T + 15 + k // 2, cz - 10 + k, gx0 + 1, T + 15 + k // 2, cz + 10 - k, M)
for q in range(-9, 10, 3): a.box(gx0 + 2, T + 14, cz + q, gx0 + 11, T + 14, cz + q, M) if q % 2 else None
a.walls(gx0 + 6, T + 1, cz - 16, gx0 + 7, T + 9, cz + 16, M)
for z, w in ((0, 2), (-7, 1), (7, 1), (-13, 1), (13, 1)): a.box(gx0 + 6, T + 1, cz + z - w, gx0 + 7, T + 5 + w * 2, cz + z + w, "air")
nx, nz = gx0 - 2, cz + 20                                                   # small temple on its bastion
a.box(nx - 6, T - 12, nz - 5, nx + 8, T, nz + 6, "limestone_bricks"); a.walls(nx - 2, T + 1, nz - 2, nx + 4, T + 7, nz + 3, M); a.box(nx + 4, T + 1, nz, nx + 4, T + 4, nz + 1, "air")
for z in range(-3, 5, 2): a.box(nx - 5, T + 1, nz + z, nx - 5, T + 7, nz + z, S); a.box(nx + 7, T + 1, nz + z, nx + 7, T + 7, nz + z, S)
a.box(nx - 5, T + 8, nz - 3, nx + 7, T + 8, nz + 4, C)
# ---- the great temple
px, pz, lx, lz = 134, 88, 33, 15                                            # centre, half sizes
for k in range(3): a.box(px - lx - 3 + k, T + 1 + k, pz - lz - 3 + k, px + lx + 3 - k, T + 1 + k, pz + lz + 3 - k, C)
B = T + 4; CH = 15
cols = []
for x in range(-lx + 1, lx, 5): cols += [(x, -lz + 1), (x, lz - 1)]
for z in range(-lz + 1, lz, 4): cols += [(-lx + 1, z), (lx - 2, z)]
for x, z in cols:
    lost = 0
    if z > 8 and -8 < x < 14: lost = int(r.choice([6, 10, 15, 9, 13]))      # the side that was blown open
    if z < -8 and -3 < x < 6: lost = int(r.choice([0, 7, 12]))
    column(px + x, pz + z, B, CH, lost)
ent = [(s, x) for s in (-1, 1) for x in range(-lx, lx + 1)]
for s, x in ent:
    if s > 0 and -10 < x < 16 or s < 0 and -4 < x < 7: continue
    z = pz + s * (lz - 1); a.box(px + x, B + CH, z - 1, px + x, B + CH + 2, z + 1, M)
    if x % 3 == 0: a.box(px + x, B + CH + 1, z + s, px + x, B + CH + 2, z + s, "marble_inlay")
    a.box(px + x, B + CH + 3, z - 1, px + x, B + CH + 3, z + 1, C)
for s, x in ((-1, -lx + 1), (1, lx - 2)):
    a.box(px + x - 1, B + CH, pz - lz, px + x + 1, B + CH + 3, pz + lz, M)
    for q in range(-lz + 2, lz - 1, 3): a.box(px + x + s * 1, B + CH + 1, pz + q, px + x + s * 1, B + CH + 2, pz + q, "marble_inlay")
    for k in range(lz):
        if s < 0 or k < 5: a.box(px + x, B + CH + 4 + k // 2, pz - lz + k, px + x, B + CH + 4 + k // 2, pz + lz - k, M)
# inner room, half standing, with the feet of a statue that is gone
a.walls(px - 22, B, pz - 8, px + 22, B + 11, pz + 8, M); a.box(px + 22, B, pz - 2, px + 22, B + 8, pz + 2, "air"); a.box(px - 22, B, pz - 2, px - 22, B + 8, pz + 2, "air"); a.walls(px - 8, B, pz - 8, px - 8, B + 9, pz + 8, M); a.box(px - 8, B, pz - 1, px - 8, B + 3, pz + 1, "air")
a.crumble(B + 5, 7, 9, 2, (slice(px - 12, px + 20), slice(B, B + 14), slice(pz - 9, pz + 10)))
for x in range(px - 4, px + 20, 5):
    for z in (-5, 5): column(x, pz + z, B, 9, int(r.integers(0, 9)), 0.6, False)
a.box(px - 4, B, pz - 3, px + 1, B + 1, pz + 3, C); a.box(px - 2, B + 2, pz - 2, px, B + 3, pz - 1, "gold_block"); a.box(px - 2, B + 2, pz + 1, px, B + 2, pz + 2, "gold_block")
a.rubble([M, C, S], 0.16, B, 3, (px - 8, pz + 4, px + 16, pz + lz), 3); a.rubble([M, C, S], 0.14, T + 1, 4, (px - 14, pz + lz + 4, px + 22, pz + lz + 9), 2)
for k in range(9): x, z = px - 12 + k * 4, pz + lz + 5 + k % 3; a.box(x, T + 1, z, x + 2, T + 1, z, S) if a.v[x, T, z] > 1 else None
a.flight(px + lx + 4, T, pz, 1, 0, 1, C, 4)
# a crane and scaffolding: someone was still repairing it
for z in range(pz - lz - 5, pz - lz + 1, 5):
    for x in range(px - 4, px + 9, 4): a.box(x, T + 1, z, x, B + CH + 3, z, "girder_steel")
for y in range(B + 3, B + CH + 3, 5): a.box(px - 4, y, pz - lz - 5, px + 8, y, pz - lz - 4, "oak_planks"); 
for k in range(B + CH - T): a.box(px + 9, T + 1 + k, pz - lz - 5, px + 9, T + 1 + k, pz - lz - 5, "girder_steel")
# ---- the porch of the maidens and its temple
ex, ez = 112, 46
a.box(ex - 13, T, ez - 8, ex + 15, T + 1, ez + 7, C); a.room(ex - 9, T + 1, ez - 5, ex + 9, T + 12, ez + 4, M, C, "roof_tile_red"); a.box(ex + 9, T + 2, ez - 1, ex + 9, T + 7, ez + 1, "air")
a.box(ex - 6, T + 12, ez - 4, ex + 4, T + 12, ez + 3, "air")
for z in (-6, -3, 0, 3, 6): column(ex + 13, ez + z, T + 2, 11, 0 if z != 6 else 6, 0.8)
a.box(ex + 9, T + 13, ez - 7, ex + 14, T + 14, ez + 4, M)
qx, qz = ex - 5, ez + 9
a.box(qx - 5, T + 1, qz - 4, qx + 5, T + 3, qz + 3, M); a.box(qx - 5, T + 10, qz - 4, qx + 5, T + 11, qz + 3, C)
for x in (-4, -1, 1, 4):                    # four figures carry the roof
    a.box(qx + x, T + 4, qz + 2, qx + x, T + 8, qz + 2, M); a.box(qx + x, T + 9, qz + 2, qx + x, T + 9, qz + 2, S); a.box(qx + x, T + 4, qz + 3, qx + x, T + 5, qz + 3, "worn_marble")
for x in (-4, 4): a.box(qx + x, T + 4, qz - 1, qx + x, T + 9, qz - 1, M)
a.tree(ex - 13, T + 1, ez - 12, 0.9, "oak_log", "acacia_leaves", 3)        # the olive tree
# ---- the theatre in the southern slope
tx, tz = 128, 128
d = np.hypot(X - tx, (Z - tz) * 1.0)
for rr in range(8, 27):
    m = (d >= rr) & (d < rr + 1) & (Z < tz + 3); y = F + (rr - 8) // 1 * 1
    y = G + (rr - 8) * 3 // 4 + 1
    for q in range(1, H):
        if q <= y: a.v[:, q][m & (a.v[:, q] < 2)] = V("limestone")
        elif q > y: a.v[:, q][m & (q < y + 14)] = 1
    a.v[:, y][m] = V(M if (rr % 2) else "limestone_bricks")
    aisle = m & (np.abs(np.arctan2(X - tx, tz + 3 - Z) % 0.62 - 0.31) < 0.03); a.v[:, y][aisle] = V("worn_limestone")
m = d < 8; a.v[:, G][m] = V("polished_marble"); [a.v.__setitem__((slice(None), y, slice(None)), np.where(m, 1, a.v[:, y])) for y in range(F, F + 12)]
m = (d >= 27) & (d < 28.6) & (Z < tz + 3)
for x, z in zip(*np.nonzero(m)): a.box(x, G, z, x, G + 16 + int(n3[x, z] * 3), z, "limestone_bricks") if top[x, z] < G + 18 else None
a.box(tx - 25, F, tz + 9, tx + 25, F + 13, tz + 11, "limestone_bricks")
for x in range(tx - 22, tx + 23, 6): a.arch("z", tz + 9, 3, x, F, 1, rise=4); a.arch("z", tz + 9, 3, x, F + 7, 1, rise=3)
a.crumble(F + 10, 5, 8, 6, (slice(tx - 26, tx + 27), slice(F + 6, F + 15), slice(tz + 8, tz + 13))); a.box(tx - 14, G, tz + 4, tx + 14, G, tz + 8, C)
# ---- the old quarter below, narrow lanes, small white and ochre houses
lots = 0
for bx in range(14, W - 14, 13):
    for bz in range(152, D - 8, 13):
        x0, z0 = bx + int(r.integers(0, 3)), bz + int(r.integers(0, 3)); w0, d0 = int(r.integers(7, 10)), int(r.integers(7, 10)); x1, z1 = min(W - 6, x0 + w0), min(D - 5, z0 + d0)
        if x1 - x0 < 6 or z1 - z0 < 6 or r.random() < 0.2 or (abs((x0 + x1) / 2 - 128) < 12 and z0 < 160): continue
        g = int(np.median(top[x0:x1 + 1, z0:z1 + 1])); fl = 1 + int(r.random() < 0.5); col = str(r.choice(["plaster_white", "plaster_cream", "plaster_ochre", "plaster_rose", "plaster_white"]))
        a.box(x0, G, z0, x1, g, z1, "limestone_bricks"); a.box(x0 - 1, g + 1, z0 - 1, x1 + 1, g + 12, z1 + 1, "air"); hgt = fl * 4
        for f in range(fl): a.room(x0, g + f * 4, z0, x1, g + f * 4 + 4, z1, col, "oak_planks" if f else "limestone_bricks", "oak_planks")
        for f in range(fl):
            for q in range(x0 + 2, x1 - 1, 3): a.box(q, g + 2 + f * 4, z0, q, g + 2 + f * 4, z0, "cottage_window"); a.box(q, g + 2 + f * 4, z1, q, g + 2 + f * 4, z1, "cottage_window")
        a.box(x0 + 3, g + 1, z1, x0 + 3, g + 2, z1, "air")
        for k in range((z1 - z0) // 2 + 2): a.box(x0 - 1, g + hgt + 1 + k // 2, z0 - 1 + k, x1 + 1, g + hgt + 1 + k // 2, z1 + 1 - k, "roof_tile_red") if z0 - 1 + k <= z1 + 1 - k else None
        if r.random() < 0.3: a.box(x0 - 1, g + hgt - 1, z0 - 1, x1 + 1, g + hgt + 9, z1 + 1, "air"); a.crumble(g + 3, 3, 5, lots, (slice(x0, x1 + 1), slice(g + 1, g + 12), slice(z0, z1 + 1))); a.rubble(["roof_tile_red", col, "oak_planks"], 0.3, g + 1, lots, (x0 + 1, z0 + 1, x1 - 1, z1 - 1), 2); a.box(x0 + 3, g + 1, z1, x0 + 3, g + 2, z1, "air")
        elif r.random() < 0.4: a.box(x1 - 1, g + 1, z0 + 1, x1 - 1, g + 1, z0 + 2, "bed"); a.box(x0 + 1, g + 1, z0 + 1, x0 + 1, g + 1, z0 + 1, "crafting_table")
        if lots == 4: a.box(x0 + 1, g + 1, z0 + 1, x0 + 2, g + 3, z0 + 2, "air"); p.chest(a, x0 + 1, g + 1, z0 + 1, "settlement", "crate")
        top[x0 - 1:x1 + 2, z0 - 1:z1 + 2] = H; lots += 1
# ---- cypresses, olives, dry grass
for k in range(420):
    x, z = int(r.integers(6, W - 6)), int(r.integers(6, D - 6)); y = top[x, z]
    if y > H - 20 or not yard[x, z] or steep[x, z] > 0.9 or hh[x, z] > TOP - 1 or np.hypot(x - tx, z - tz) < 32 or (x < 62 and abs(z - cz) < 13) or a.v[x, y, z] not in (V("savanna_grass"), V("grass_block")): continue
    if a.v[x - 2:x + 3, y + 1:y + 6, z - 2:z + 3].max() > 1 or r.random() < 0.3: continue
    if k % 3 == 0:
        h = int(r.integers(6, 11)); a.box(x, y + 1, z, x, y + 2, z, "cypress_log")
        for q in range(h): a.cyl(x, y + 2 + q, z, max(0.5, 1.7 - abs(q - 2) * 0.24), y + 2 + q, "cypress_leaves")
    else: a.tree(x, y + 1, z, 0.55 + r.random() * 0.4, "oak_log", "acacia_leaves", k)
a.swap(M, "worn_marble", 0.24, 6, 1, rough=0.1); a.swap(C, "worn_marble", 0.12, 6, 5, rough=0.1); a.swap("limestone_bricks", "mossy_travertine", 0.08, 6, 2, rough=0.06)
p.chest(a, px - 18, B, pz - 5, "ancient", "vault"); p.chest(a, ex - 7, T + 2, ez + 2, "ancient", "chest")
a.sweep(G); a.sweep(T)
p.pad(118, 48, flags="keep_plants")
