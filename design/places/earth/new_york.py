"""New York: the tip of Manhattan after the sea came up. Downtown stands in two blocks of water, midtown is a
forest with towers in it, and one skyscraper has come to rest against its neighbour."""
from city import *

p = Place("earth_new_york", "New York", "earth", lat=40.74, lon=-73.99, shift=(130, 60), r=390, kind="city", loot="city", lights=40,
          text="Eight million people used to argue here at once. Now you can hear the pigeons.")
W, D, H, G = 520, 660, 172, 16
a = p.piece("city", W, H, D, sit="sea", y=-G, base="stone")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
r = rng("ny")
V = p.num
S = G + 3  # street level uptown; downtown sinks to G - 2
# ---- the island: broad in the north, rounded to a point in the south
n1, n2_ = noise2(W, D, 40, "isl"), noise2(W, D, 8, "isl2")
mid = 205 + (Z - 330) * 0.03
half = 152 * np.sqrt(np.clip((D - 34 - Z) / 250, 0, 1)) + (n2_ - 0.5) * 5
inside = half - np.abs(X - mid)                      # > 0 on the island
bank = X - (438 + (n1 - 0.5) * 34 + 20 * np.sin(Z / 70))  # Brooklyn on the east side
level = np.clip(np.round(S - np.clip((Z - 330) / 32, 0, 5.2)), G - 2, S).astype(int) * np.ones((W, 1), int)
floor = np.where(inside > 0, level, 0)
floor = np.where(inside <= 0, np.clip(G + inside * 0.8 - 3, 3 + n1 * 2, G - 3), floor)
floor = np.where(bank > 0, np.minimum(G + 2, G - 1 + bank * 0.3), np.maximum(floor, np.clip(G + bank * 0.7 - 2, 0, G - 2)))
north = Z < 26  # joins the land behind
floor = np.where(north & (floor < G - 4), G - 4, floor).astype(int)
for y in range(0, S + 1): a.v[:, y][floor >= y] = V("stone")
xs, zs = np.nonzero((inside <= 0) & (floor < G))
a.v[xs, floor[xs, zs], zs] = np.where(noise2(W, D, 14, "bed")[xs, zs] < 0.62, V("gravel"), V("sand"))  # wide patches: few, large faces
land = (bank > 4) | ((Z <= 20 + n2_ * 16) & (inside > 0))
for y in range(G + 1, S + 6): a.v[:, y][floor < y] = 1
xs, zs = np.nonzero(land); a.v[xs, floor[xs, zs], zs] = V("sand")
wild = land & (floor >= G + 2) | ((Z <= 20 + n2_ * 16) & (inside > 3))  # the land's own ground
for y in range(0, S + 6): a.v[:, y][wild] = 0
floor = np.where(wild, G + 2, floor)
quay = (inside > 0) & (inside < 3)
AV, ST = [52, 108, 164, 222, 278, 334], [26 + 47 * k for k in range(13)]
AW, SW = 11, 9
road, walk = np.zeros((W, D), bool), np.zeros((W, D), bool)
for x in AV: road[x + 2:x + AW - 2] = True; walk[x:x + AW] = True
for z in ST: road[:, z + 2:z + SW - 2] = True; walk[:, z:z + SW] = True
walk &= ~road
isl = (inside > 3) & (Z > 20 + n2_ * 16)
road &= isl; walk = isl & ~road
line = np.zeros((W, D), bool)
for x in AV: line[x + 5] = (np.arange(D) % 6 < 3)
xs, zs = np.nonzero(isl)
a.v[xs, floor[xs, zs], zs] = np.where(road[xs, zs], np.where(line[xs, zs], V("asphalt_line"), V("asphalt")), V("pavement"))
xs, zs = np.nonzero(quay)
for dy in (0, 1): a.v[xs, floor[xs, zs] + dy, zs] = V("grey_ashlar")
for q in (("asphalt", "moss_block", 0.24, 6), ("pavement", "mossy_pavement", 0.4, 5), ("pavement", "grass_block", 0.16, 5), ("asphalt", "grass_block", 0.10, 9), ("grey_ashlar", "mossy_ashlar", 0.4, 6)):
    a.swap(q[0], q[1], q[2], q[3], 3, (slice(None), slice(G - 3, S + 3), slice(None)), rough=0.06)
# ---- subway holes: the road fell into the tunnel
for x, z, l in ((AV[2], 250, 30), (AV[4], 352, 24)):
    a.box(x + 2, 6, z - 30, x + 8, 11, z + l + 34, "air"); a.walls(x + 1, 5, z - 31, x + 9, 12, z + l + 35, "old_concrete")
    a.box(x + 2, 5, z - 30, x + 8, 5, z + l + 34, "gravel"); a.box(x + 4, 6, z - 30, x + 4, 6, z + l + 34, "rusty_steel"); a.box(x + 7, 6, z - 30, x + 7, 6, z + l + 34, "rusty_steel")
    top = noise2(9, l, 4, ("hole", x)) * 6
    for i in range(7):
        for k in range(l):
            if top[i, k] + min(k, l - k) * 0.5 > 4: a.box(x + 2 + i, 7, z + k, x + 2 + i, S + 1, z + k, "air")
            elif k % 3: a.box(x + 2 + i, 6, z + k, x + 2 + i, 6 + int(top[i, k]), z + k, "gravel")
    t = z + S - 2  # the train, behind the foot of the stairs
    a.box(x + 3, 6, t, x + 7, 9, t + 18, "white_steel"); a.box(x + 4, 7, t + 1, x + 6, 8, t + 17, "air")
    a.box(x + 3, 8, t + 2, x + 3, 8, t + 16, "office_window"); a.box(x + 7, 8, t + 2, x + 7, 8, t + 16, "office_window"); a.box(x + 5, 7, t, x + 5, 8, t, "air")
    for k in range(S - 6): a.box(x + 2, 6 + k, z + 1 + k, x + 3, 6 + k, z + 2 + k, "old_concrete"); a.box(x + 2, 7 + k, z + 1 + k, x + 3, 9 + k, z + 2 + k, "air")
p.chest(a, AV[2] + 5, 7, 250 + S + 6, "city", "crate")

# ---- what stands on each block. Column (between avenues), row (between streets)
def lot(c, k): return AV[c] + AW, ST[k] + SW, AV[c + 1] - 1, ST[k + 1] - 1


def free(x0, z0, x1, z1): return isl[x0, z0] and isl[x1, z0] and isl[x0, z1] and isl[x1, z1]


def put(x0, z0, x1, z1, style, floors, seed, crown=None, steps=None, ruin=None, lit=None, open_floors=2):
    if not free(x0, z0, x1, z1) or x1 - x0 < 8 or z1 - z0 < 8: return None
    b = Building(p, x1 - x0 + 1, z1 - z0 + 1, floors, style, seed, open_floors, ruin if ruin is not None else r.choice([0.15, 0.3, 0.45, 0.7]), lit if lit is not None else (0.02 if r.random() < 0.25 else 0), crown, steps)
    y = int(level[(x0 + x1) // 2, (z0 + z1) // 2]) + 1
    a.box(x0, G - 6, z0, x1, y - 1, z1, "old_concrete")
    b.set(a, x0, y, z0)
    return b, y


park = {(c, k) for c in (1, 2) for k in range(0, 4)}
special = {(2, 5): "empire", (3, 4): "chrysler", (1, 5): "lean", (0, 9): None, (1, 8): "flat", (3, 9): "bank", (2, 10): "twin", (1, 10): "free", (4, 4): "slab"}
seed = 0
for c in range(5):
    for k in range(12):
        if (c, k) in park: continue
        x0, z0, x1, z1 = lot(c, k)
        kind = special.get((c, k))
        seed += 10
        if kind == "empire":
            b, y = put(x0, z0, x1, z1, "deco", 31, seed, "spire", [(0.16, 0), (0.30, 5), (0.80, 10), (0.93, 13), (1.0, 16)], 0.0, 0.03, 4)
            p.chest(a, x0 + 6, y, z0 + 6, "city", "chest")
            q = b.last
            tx, tz = x0 - 2 + (q[0] + q[3]) // 2, z0 - 2 + (q[2] + q[5]) // 2
            a.box(tx - 3, y + q[4] + 1, tz - 3, tx + 3, y + q[4] + 3, tz + 3, "air"); a.box(tx, y + q[4] + 1, z0 - 2 + q[2] + 1, tx, y + q[4] + 2, tz, "air")
            a.spiral(tx, tz, y - 1, y + q[4], "old_concrete", r=2, pole="old_concrete")
            p.chest(a, x0 - 2 + q[0] + 1, y + q[4] + 1, z0 - 2 + q[2] + 2, "city", "vault")
        elif kind == "chrysler":
            put(x0 + 2, z0 + 2, x1 - 4, z1 - 2, "deco", 27, seed, "scales", [(0.3, 0), (0.45, 4), (1.0, 8)], 0.0, 0.03)
        elif kind == "lean":  # it came down as far as the tower next door
            put(x0, z0 + 20, x1, z1, "deco", 14, seed + 1, None, None, 0.5)
        elif kind == "flat":  # the wedge at the crossing
            put(x0 + 16, z0, x1, z1, "stone", 8, seed + 1, None, None, 0.3)
            n = 34
            for u in range(n):
                hw = max(1, int(u * 0.2) + 1)
                for y in range(0, 62):
                    band = y % 4
                    m = "worn_limestone" if band == 3 or u % 3 == 0 or u in (0, n - 1) else "office_window"
                    for s in (x0 + 7 - hw, x0 + 7 + hw): a.box(s, S + 1 + y - 2, z0 + u, s, S + 1 + y - 2, z0 + u, m if y > 4 or u % 3 == 0 else "worn_limestone")
                a.box(x0 + 7 - hw - 1, S + 61, z0 + u, x0 + 7 + hw + 1, S + 62, z0 + u, "worn_limestone")
                a.box(x0 + 7 - hw + 1, S - 1, z0 + u, x0 + 6 + hw, S + 59, z0 + u, "dark_concrete")
            a.box(x0 + 7 - 7, S - 1, z0 + n - 1, x0 + 7 + 7, S + 60, z0 + n - 1, "worn_limestone")
        elif kind == "twin":
            put(x0, z0, x0 + 20, z1, "glass", 22, seed + 1, ruin=0.5); put(x0 + 25, z0 + 3, x1, z1, "deco", 18, seed + 2, "copper", ruin=0.1)
        elif kind == "free":  # tall glass, turning into an octagon on the way up
            w0 = 40
            yb = int(level[(x0 + x1) // 2, (z0 + z1) // 2]) + 1
            a.box(x0, G - 6, z0, x1, yb - 1, z1, "old_concrete")
            for y in range(0, 138):
                f = y / 138
                hh = 18 - f * 3
                q = np.abs(X - (x0 + 21)), np.abs(Z - (z0 + 18))
                m = (np.maximum(*q) <= hh) & (q[0] + q[1] <= 2 * hh - f * 13)
                inner = (np.maximum(*q) <= hh - 1) & (q[0] + q[1] <= 2 * hh - f * 13 - 1.5)
                torn = y > 104 + (n2_ * 30)
                lay = a.v[:, yb + y]
                lay[m & ~torn] = V("old_steel") if y % 8 == 7 else V("tower_glass")
                edge = m & (np.abs(q[0] - q[1]) < 1.2 + f * 4) & ~inner
                lay[edge & ~torn] = V("white_steel")
                lay[inner & ~torn] = V("old_concrete") if y % 8 == 7 else (1 if y < 14 or y > 88 else V("dark_concrete"))
                post = inner & (X % 6 == 1) & (Z % 6 == 1)
                lay[post & (y < 128)] = V("old_steel")
            a.box(x0 + 20, yb, z0 - 1, x0 + 23, yb + 5, z0 + 3, "air")
            p.chest(a, x0 + 20, yb, z0 + 18, "city", "chest")
        elif kind == "slab":
            put(x0, z0 + 6, x0 + 13, z1, "slab", 26, seed + 1, ruin=0.3); put(x0 + 18, z0, x1, z1, "brickdeco", 9, seed + 2)
        else:
            down = k >= 8
            tall = 1.0 if down else (0.95 if k in (4, 5, 6) else (0.4 if k < 4 else 0.5))
            tall *= 0.65 + 0.35 * (1 - abs(c - 2) / 2.0)
            cut = int(r.integers(0, 6))
            mx, mz = x0 + int((x1 - x0) * (0.4 + r.random() * 0.2)), z0 + int((z1 - z0) * (0.4 + r.random() * 0.2))
            parts = [[(x0, z0, x1, z1)], [(x0, z0, mx - 2, z1), (mx + 1, z0, x1, z1)], [(x0, z0, x1, mz - 1), (x0, mz + 2, x1, z1)],
                     [(x0, z0, mx - 1, mz - 1), (mx + 2, z0, x1, mz - 1), (x0, mz + 2, x1, z1)], [(x0, z0, mx - 1, z1), (mx + 2, z0, x1, mz - 1), (mx + 2, mz + 2, x1, z1)],
                     [(x0, z0, mx - 1, mz - 1), (mx + 2, z0, x1, mz - 1), (x0, mz + 2, mx - 1, z1), (mx + 2, mz + 2, x1, z1)]][cut]
            for j, q in enumerate(parts):
                q = tuple(int(v) for v in q)
                f = tall * (0.45 + r.random() * 0.75)
                if r.random() < 0.06: # an empty lot, taken back by trees
                    if free(*q):
                        yy = int(level[q[0], q[1]])
                        a.box(q[0], yy, q[1], q[2], yy, q[3], "grass_block")
                        for t in range(5): a.tree(int(r.integers(q[0] + 2, q[2] - 1)), yy + 1, int(r.integers(q[1] + 2, q[3] - 1)), 0.8 + r.random() * 0.5, seed=seed + t)
                    continue
                if f < 0.36: put(*q, "brick", int(3 + f * 9), seed + j)
                else: put(*q, ["deco", "stone", "brickdeco", "glass", "slab", "deco"][int(r.integers(0, 6))], int(4 + f * 23), seed + j)
# ---- the leaning tower: a glass slab that slid until it met the Empire State's neighbour
b = Building(p, 22, 20, 24, "glass", 7771, 2, 0.35, 0.0)
bx, bz = lot(1, 5)[0] + 2, lot(1, 5)[1] - 1
for y in range(b.a.h): a.paste(b.a.v[:, y:y + 1], bx - 2 + int(max(0, y - 6) * 0.30), S + 1 + y - 3, bz - 2)
a.rubble(["dark_concrete", "old_concrete", "old_steel", "tower_glass"], 0.55, S + 1, 5, (bx - 8, bz - 6, bx + 26, bz + 24), 5)

# ---- the park: lawns, a lake with a bridge, a castle on a rock, woods
px0, pz0, px1, pz1 = AV[1] + AW, ST[0] + SW, AV[3] - 1, ST[4] - 1
hill = noise2(W, D, 30, "park") * 6 + noise2(W, D, 11, "park2") * 2 - 3
PX = (X >= px0) & (X <= px1) & (Z >= pz0) & (Z <= pz1)
edge = np.minimum(np.minimum(X - px0, px1 - X), np.minimum(Z - pz0, pz1 - Z))
ph = np.where(PX, S + np.clip(hill, -3, 7) * np.clip(edge / 8, 0, 1), 0)
lake = PX & (((X - 165) / 38) ** 2 + ((Z - 150) / 24) ** 2 + (n2_ - 0.5) * 0.7 < 1)
shore = ((X - 165) / 38) ** 2 + ((Z - 150) / 24) ** 2 + (n2_ - 0.5) * 0.7  # banks low enough to climb out
for q, h in ((1.5, 2), (1.35, 1), (1.24, 0), (1.12, -1)): ph = np.where(shore < q, np.minimum(ph, G + h), ph)
ph = np.where(lake, G - 3, ph).astype(int)
for y in range(G - 5, S + 9):
    m = PX & (y <= ph); a.v[:, y][m] = V("dirt"); a.v[:, y][PX & (y > ph)] = 1
xs, zs = np.nonzero(PX & ~lake); a.v[xs, ph[xs, zs], zs] = V("grass_block")
xs, zs = np.nonzero(lake); a.v[xs, ph[xs, zs], zs] = V("sand")
path = PX & ~lake & (np.abs(np.sin(X / 23 + np.sin(Z / 31) * 1.7) * 14 + (Z % 60) - 30) < 1.8)
xs, zs = np.nonzero(path); a.v[xs, ph[xs, zs], zs] = V("gravel")
a.walls(px0, S, pz0, px1, S + 1, pz1, "mossy_ashlar")
for q in ((px0, 60, px0, 66), (px1, 110, px1, 116), (150, pz1, 158, pz1)): a.box(q[0], S + 1, q[1], q[2], S + 1, q[3], "air")
woods = noise2(W, D, 24, "woods")
for k in range(210):
    x, z = int(r.integers(px0 + 3, px1 - 2)), int(r.integers(pz0 + 3, pz1 - 2))
    if lake[x, z] or path[x, z] or woods[x, z] < 0.4: continue
    a.tree(x, ph[x, z] + 1, z, 0.8 + r.random() * 0.7, seed=k)
xs, zs = np.nonzero(PX & ~lake & ~path & (r.random((W, D)) < 0.2))
for x, z in zip(xs, zs):
    if a.v[x, ph[x, z] + 1, z] < 2: a.v[x, ph[x, z] + 1, z] = V("tall_grass" if r.random() < 0.86 else ("wildflower" if r.random() < 0.6 else "fern"))
for k in range(-13, 14):  # bow bridge
    y = G + 1 + int(5 * math.cos(k / 13 * 1.35))
    a.box(166, y, 150 + k * 2, 170, y, 151 + k * 2, "worn_limestone"); a.box(165, y + 1, 150 + k * 2, 165, y + 1, 151 + k * 2, "white_marble"); a.box(171, y + 1, 150 + k * 2, 171, y + 1, 151 + k * 2, "white_marble")
cx, cz, cy = 138, 78, S + 5  # the small castle on its rock
a.dome(cx + 6, S - 3, cz + 5, 14, "stone", 9)
a.room(cx, cy, cz, cx + 12, cy + 6, cz + 9, "grey_ashlar", "grey_ashlar", "grey_ashlar"); a.walls(cx, cy + 7, cz, cx + 12, cy + 7, cz + 9, "grey_ashlar")
a.cyl(cx + 12, cy, cz + 9, 3.4, cy + 13, "grey_ashlar", inner=2); a.cone(cx + 12, cy + 14, cz + 9, 4, cy + 19, "roof_slate")
a.box(cx + 5, cy + 1, cz, cx + 7, cy + 3, cz, "air"); a.windows(cx, cy + 2, cz, cx + 12, cy + 4, cz + 9, "cottage_window", 1, 2, 3, 3)
for k in range(7): a.box(cx + 4, cy - k, cz - 1 - k, cx + 8, cy - k, cz - 1 - k, "stone"); a.box(cx + 4, cy - k + 1, cz - 1 - k, cx + 8, cy - k + 4, cz - 1 - k, "air")
p.chest(a, cx + 3, cy + 1, cz + 6, "city", "chest")

# ---- elevated railway along the first avenue, with a train that stopped for good
ex = AV[0] + 3
for z in range(20, 470):
    if 214 < z < 226 or 300 < z < 322: continue
    if not isl[ex, z] or not isl[ex + 5, z]: continue
    y = S + 8
    a.box(ex, y, z, ex + 5, y, z, "driftwood" if z % 2 else "girder_brown"); a.box(ex, y - 1, z, ex, y - 1, z, "girder_brown"); a.box(ex + 5, y - 1, z, ex + 5, y - 1, z, "girder_brown")
    a.box(ex + 1, y + 1, z, ex + 1, y + 1, z, "rusty_steel"); a.box(ex + 4, y + 1, z, ex + 4, y + 1, z, "rusty_steel")
    if z % 12 == 0:
        for q in (ex, ex + 5): a.box(q, int(level[q, z]) + 1, z, q, y - 2, z, "rusty_steel")
        a.box(ex, y - 2, z, ex + 5, y - 2, z, "rusty_steel")
for k in range(3):
    z = 236 + k * 17
    a.box(ex, S + 10, z, ex + 5, S + 13, z + 15, "white_steel" if k != 1 else "rusty_steel"); a.box(ex + 1, S + 10, z + 1, ex + 4, S + 12, z + 14, "air"); a.box(ex + 1, S + 9, z + 1, ex + 4, S + 9, z + 14, "old_steel")
    for u in range(z + 2, z + 14):
        if u % 4: a.box(ex, S + 11, u, ex, S + 11, u, "office_window"); a.box(ex + 5, S + 11, u, ex + 5, S + 11, u, "office_window")
        else: a.box(ex, S + 10, u, ex, S + 12, u, "air")
for q in (ex + 6, ex + 7):  # a small station with stairs to the street
    a.box(q, S + 8, 252, q, S + 8, 268, "driftwood"); a.box(q, S + 9, 252, q, S + 12, 268, "air"); a.flight(q, S + 8, 269, 0, 1, 8, "rusty_steel", wide=0, up=-1)
a.box(ex + 6, S + 13, 254, ex + 7, S + 13, 266, "green_copper")
for u in (254, 260, 266): a.box(ex + 7, S + 1, u, ex + 7, S + 12, u, "rusty_steel")
for u in range(255, 267): a.box(ex + 5, S + 10, u, ex + 5, S + 12, u, "air") if u % 4 == 0 else None
p.chest(a, ex + 3, S + 10, 258, "city", "crate")

# ---- the old stone bridge across the river
bz, y0 = ST[9] + 1, G + 22
bx0, bx1 = 338, 516
t1, t2 = 372, 440
def deck(x): return y0 - int(max(0, 352 - x) * 0.9) - int(max(0, x - 470) * 0.55)
for x in range(322, bx1):
    y = max(int(floor[min(W - 1, x), bz + 4]), deck(x))
    if 398 < x + r.integers(-2, 3) < 416: continue
    a.box(x, y, bz - 1, x, y, bz + 11, "driftwood" if 3 < x % 9 else "oak_planks"); a.box(x, y - 1, bz - 2, x, y, bz - 2, "girder_steel"); a.box(x, y - 1, bz + 12, x, y, bz + 12, "girder_steel"); a.box(x, y - 1, bz + 5, x, y - 1, bz + 5, "girder_steel")
    a.box(x, y + 1, bz - 2, x, y + 1, bz - 2, "girder_steel"); a.box(x, y + 1, bz + 12, x, y + 1, bz + 12, "girder_steel")
    a.box(x, y + 1, bz - 1, x, y + 5, bz + 11, "air")
    if (x < 362 or x > 470) and x % 14 < 4: a.box(x, 3, bz - 1, x, y - 2, bz + 11, "grey_ashlar")
for tx in (t1, t2):
    a.box(tx - 4, 2, bz - 5, tx + 4, G + 62, bz + 15, "grey_ashlar"); a.box(tx - 5, 2, bz - 6, tx + 5, G + 4, bz + 16, "grey_ashlar"); a.box(tx - 5, G + 60, bz - 6, tx + 5, G + 63, bz + 16, "worn_limestone")
    for c0 in (bz + 1, bz + 9):  # two pointed gothic arches
        for h in range(0, 30):
            hw = 2 if h < 20 else max(0, 2 - (h - 20) // 3)
            if h < 27: a.box(tx - 5, y0 + 1 + h, c0 - hw, tx + 5, y0 + 1 + h, c0 + hw, "air")
def cab(x):
    if x < t1: return y0 + 3 + (G + 60 - y0 - 3) * max(0, (x - 326) / (t1 - 326)) ** 1.3
    if x > t2: return y0 - 6 + (G + 60 - y0 + 6) * max(0, (bx1 - 12 - x) / (bx1 - 12 - t2)) ** 1.3
    return y0 + 6 + (G + 54 - y0) * ((x - (t1 + t2) / 2) / ((t2 - t1) / 2)) ** 2
for z in (bz - 2, bz + 5, bz + 12):
    last = None
    for x in range(328, bx1 - 12):
        y = int(cab(x))
        if z == bz + 12 and 400 < x < 420: last = None; continue
        a.box(x, min(y, last or y), z, x, max(y, last or y), z, "old_steel"); last = y
        if x % 5 == 0 and y > deck(x) + 2 and not (396 < x < 418): a.box(x, deck(x) + 1, z, x, y, z, "girder_steel")
# ---- piers, a ferry aground, trees on the far bank
for z, l in ((280, 34), (330, 26), (372, 38), (415, 22)):
    e = int(np.nonzero(isl[:, z])[0].min())
    a.box(max(2, e - l), G + 1, z, e + 2, G + 1, z + 9, "driftwood")
    for x in range(max(2, e - l), e, 5): a.box(x, 3, z, x, G, z, "dark_beam"); a.box(x, 3, z + 9, x, G, z + 9, "dark_beam")
    if l > 30: a.room(max(4, e - l + 4), G + 2, z + 1, e - 6, G + 7, z + 8, "painted_red_planks", None, None); a.gable(max(4, e - l + 4), G + 8, z + 1, e - 6, z + 8, "roof_slate", "painted_red_planks")
fx, fz = 372, 300
for k in range(46):
    hw = int(5.5 * min(1, k / 8, (46 - k) / 5 + 0.3)); y = G - 2 + k // 16
    a.box(fx - hw, y - 2, fz + k, fx + hw, y + 2, fz + k, "container_red"); a.box(fx - hw, y + 3, fz + k, fx + hw, y + 3, fz + k, "oak_planks")
    if hw > 1: a.box(fx - hw + 1, y - 1, fz + k, fx + hw - 1, y + 2, fz + k, "air")
    if 10 < k < 38: a.box(fx - 4, y + 4, fz + k, fx + 4, y + 7, fz + k, "white_steel"); a.box(fx - 3, y + 4, fz + k, fx + 3, y + 6, fz + k, "air"); a.box(fx - 4, y + 5, fz + k, fx - 4, y + 6, fz + k, "office_window" if k % 4 else "white_steel"); a.box(fx + 4, y + 5, fz + k, fx + 4, y + 6, fz + k, "office_window" if k % 4 else "white_steel")
a.cyl(fx, G + 8, fz + 24, 2.2, G + 14, "container_red", inner=1)
for k in range(70):
    x, z = int(r.integers(440, W - 2)), int(r.integers(4, D - 4))
    if land[x, z] and floor[x, z] >= G and (a.v[x - 2:x + 3, floor[x, z] + 1:floor[x, z] + 8, max(0, z - 2):z + 3] < 2).all(): a.tree(x, floor[x, z] + 1, z, 0.8 + r.random() * 0.6, seed=900 + k)
for k in range(9):
    x, z = 488 - int(r.integers(0, 14)), 26 + k * 66 + int(r.integers(0, 24))
    if land[x, z] and abs(z - bz) > 40: 
        b = Building(p, 26, 22 + k % 3 * 4, 3 + k % 4, "brick", 5000 + k, 1, 0.6, 0.0); a.box(x, G - 4, z, x + 25, G + 2, z + 21 + k % 3 * 4, "old_concrete"); b.set(a, x, G + 3, z)

# ---- wrecks, lamps, young trees; then the water
flat = isl & ~PX
sx = np.where(flat, level, -1)
for lv in range(G - 2, S + 1): street_things(a, lv, road & (sx == lv), walk & (sx == lv) & (a.v[:, lv + 1] < 2), lv, 46 if lv == S else 12, 34 if lv == S else 8, 60 if lv == S else (10 if lv > G else 0))
low = a.v[:, :G]  # the sea ends one layer below G
hollow = low < 2
deepest = np.minimum.accumulate(~hollow[:, ::-1], axis=1)[:, ::-1]  # solid all the way up to the surface
tunnels = np.zeros((W, D), bool)
for x, z, l in ((AV[2], 250, 30), (AV[4], 352, 24)): tunnels[x:x + 11, z - 33:z + l + 37] = True
keep_dry = np.repeat((tunnels & (Z < 330))[:, None, :], G, 1)
low[hollow & ~keep_dry] = V("water")
a.v[:, G][a.v[:, G] < 1] = 1
for c in p.chests:
    if c["y"] + 1 < G: a.v[c["x"], c["y"] + 1, c["z"]] = V("water")
s = (slice(0, 440), slice(G, S + 8), slice(None))
p.pad(230, 60, y=98, at=(0, -190)); p.pad(150, 60, y=98, at=(-60, -40)); p.pad(120, 50, y=98, at=(210, 60)); p.pad(90, 50, y=98, at=(230, 220))
for z in (-60, 40, 140, 240): p.pad(70, 30, y=84, flags="seabed", at=(-300, z))
