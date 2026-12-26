"""Paris: the river loops past the iron tower, which has lost its left foot's paint and one of its lifts, cream houses
with slate roofs, a triumphal arch at the meeting of eight avenues, and the cathedral on its island."""
from city import *

p = Place("earth_paris", "Paris", "earth", lat=48.8584, lon=2.2945, shift=(0, 0), r=300, kind="city", loot="city", lights=30,
          text="The cafes closed. The light did not get the message.")
W, D, H, G = 520, 440, 150, 12
a = p.piece("city", W, H, D, sit="sea", y=-G, base="stone")
V = p.num
S = G + 4
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
r = rng("paris")
n1, n2_ = noise2(W, D, 40, "a"), noise2(W, D, 7, "b")
# ---- the river crosses from east to west with a bend
rz = 250 + 46 * np.sin((X - 60) / 118.0) + (X - 260) * 0.05
dist = np.abs(Z - rz)
isle = ((X - 392) / 58) ** 2 + ((Z - rz) / 15) ** 2 < 1
wet = (dist < 27) & ~isle
bankw = (dist < 30) & ~wet & ~isle
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 60 + (n2_ - 0.5) * 10
town = (edge > 26) & ~wet
street = np.zeros((W, D), bool); walk = np.zeros((W, D), bool)


def avenue(x0, z0, x1, z1, half=5, foot=3):
    dx, dz = x1 - x0, z1 - z0; L = math.hypot(dx, dz)
    t = ((X - x0) * dx + (Z - z0) * dz) / L; q = np.abs((X - x0) * dz - (Z - z0) * dx) / L
    on = (t > -2) & (t < L + 2)
    street[on & (q <= half)] = True; walk[on & (q <= half + foot)] = True


tx, tz = 150, 118           # the tower
ax, az = 330, 112           # the arch
for k in range(8):
    b = math.pi / 8 + k * math.pi / 4
    avenue(ax, az, ax + math.cos(b) * 330, az + math.sin(b) * 330, 5 if k % 2 else 4)
circle = np.sqrt((X - ax) ** 2 + (Z - az) ** 2)
street[(circle < 30) & (circle > 17)] = True; walk[circle < 34] = True
avenue(0, 360, W, 352, 4); avenue(236, 200, 236, 440, 4); avenue(120, 300, 130, 440, 4); avenue(392, 300, 392, 440, 4); avenue(30, 20, 30, 230, 4); avenue(30, 26, 280, 26, 4)
quay = (dist >= 30) & (dist < 40) & ~isle; street |= (dist >= 33) & (dist < 39) & ~isle; walk |= quay
park = (np.abs(X - tx) < 58) & (Z > 30) & (dist > 40) & (Z < 240)
street &= ~park; walk &= ~park; street &= town; walk &= town & ~street
# ground
ground = np.where(wet, 3 + n2_ * 3, S).astype(int)
ground = np.where(bankw, G + 1, ground)
use = town | wet
for y in range(0, S + 1): a.v[:, y][use & (ground >= y)] = V("stone")
for y in range(0, S + 12): a.v[:, y][use & (ground < y)] = V("water") if y <= G else 1
def lay(m, y, name): a.v[:, y][m] = V(name)
lay(town & ~bankw, S, "pavement"); lay(street, S, "asphalt"); lay(bankw, G + 1, "worn_limestone")
xs, zs = np.nonzero(wet); a.v[xs, ground[xs, zs], zs] = V("gravel")
wall = (dist >= 30) & (dist < 31.5) & ~isle & town
for y in range(G - 6, S + 2): a.v[:, y][wall & (y > G - 6)] = V("worn_limestone")
for y in range(G - 8, S + 2): a.v[:, y][isle & (((X - 392) / 55) ** 2 + ((Z - rz) / 13) ** 2 > 1)] = V("grey_ashlar")
lawn = park & town
lay(lawn, S, "grass_block")
for q in (("asphalt", "moss_block", 0.22, 6), ("pavement", "mossy_pavement", 0.4, 5), ("pavement", "grass_block", 0.14, 6), ("worn_limestone", "mossy_ashlar", 0.2, 6)): a.swap(*q[:4], 3, (slice(None), slice(G - 4, S + 3), slice(None)))

# ---- the iron tower
F, iron = S + 1, "girder_brown"
TH = 126
def halfw(y):  # half the width of the whole tower at a height
    t = y / TH
    return 28 * math.exp(-3.25 * t) + 1.2 * (1 - t)
for y in range(0, 100):
    o, legw = halfw(y), max(3.0, 11 - y * 0.10)
    if o < 7.0: break
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((int(round(tx + sx * o)), int(round(tx + sx * (o - legw)))))
            z0, z1 = sorted((int(round(tz + sz * o)), int(round(tz + sz * (o - legw)))))
            solid = (y % 9 == 0)
            a.walls(x0, F + y, z0, x1, F + y, z1, iron)
            for q in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)): a.box(q[0], F + y, q[1], q[0], F + y, q[1], "rusty_steel")
            if y < 5: a.box(x0 - 1, F + y, z0 - 1, x1 + 1, F + y, z1 + 1, "worn_limestone") if y < 3 else None
top0 = y
for y in range(top0, 112):
    o = max(1.6, halfw(y))
    a.walls(int(round(tx - o)), F + y, int(round(tz - o)), int(round(tx + o)), F + y, int(round(tz + o)), iron)
    for q in ((-1, -1), (1, -1), (-1, 1), (1, 1)): a.box(int(round(tx + q[0] * o)), F + y, int(round(tz + q[1] * o)), int(round(tx + q[0] * o)), F + y, int(round(tz + q[1] * o)), "rusty_steel")
for s in range(4):  # the great arches between the feet
    for k in range(-18, 19):
        y = F + 6 + int(round(17 * math.sqrt(max(0, 1 - (k / 18.5) ** 2))))
        o = int(round(halfw(y - F))) - 1
        for w in (0, 1):
            q = [(tx + k, tz - o + w), (tx + k, tz + o - w), (tx - o + w, tz + k), (tx + o - w, tz + k)][s]
            a.box(q[0], y, q[1], q[0], y + 1, q[1], "girder_brown"); 
            if w == 0 and k % 3 == 0: a.box(q[0], y, q[1], q[0], F + 27, q[1], "girder_brown")
for y, extra, th in ((27, 3, 4), (54, 2, 3), (110, 3, 2)):  # three floors
    o = int(round(halfw(y) + extra))
    a.box(tx - o, F + y, tz - o, tx + o, F + y, tz + o, "old_steel"); a.walls(tx - o, F + y - 1, tz - o, tx + o, F + y - 1, tz + o, "rusty_steel")
    a.walls(tx - o, F + y + 1, tz - o, tx + o, F + y + 1, tz + o, iron)
    if y < 100:
        h = o - 9 if y == 27 else o - 5
        if h > 2: a.box(tx - h, F + y - 1, tz - h, tx + h, F + y, tz + h, "air")
        a.walls(tx - o + 3, F + y + 1, tz - o + 3, tx + o - 3, F + y + 3, tz + o - 3, "office_window"); a.walls(tx - o + 3, F + y + 4, tz - o + 3, tx + o - 3, F + y + 4, tz + o - 3, "rusty_steel", 2)
        for q in (-1, 0, 1): a.box(tx + q, F + y + 1, tz - o + 3, tx + q, F + y + 3, tz + o - 3, "air"); a.box(tx - o + 3, F + y + 1, tz + q, tx + o - 3, F + y + 3, tz + q, "air")
a.room(tx - 2, F + 111, tz - 2, tx + 2, F + 114, tz + 2, "office_window", None, "old_steel"); a.box(tx, F + 115, tz, tx, F + 124, tz, "girder_steel"); a.box(tx, F + 125, tz, tx, F + 125, tz, "lamp")
# stairs: up the south-east foot, then around the shaft
def step(x, y, z): a.box(x - 1, y, z, x + 1, y, z, "old_steel"); a.box(x - 1, y + 1, z, x + 1, y + 3, z, "air")
for y in range(0, 28):
    o = halfw(y) - max(3.0, 11 - y * 0.10) / 2
    x = int(round(tx + o)); z = int(round(tz + o))
    q = [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (0, 1)][y % 8]
    a.box(x - 2, F + y, z - 2, x + 2, F + y, z + 2, "air")
    for j in range(2): q = [(0, 0), (1, 0), (2, 0), (3, 0), (3, 1), (3, 2), (3, 3), (2, 3), (1, 3), (0, 3), (0, 2), (0, 1)][(y * 1 + j) % 12]; a.box(x - 2 + q[0], F + y, z - 2 + q[1], x - 2 + q[0], F + y, z - 2 + q[1], "old_steel")
a.box(tx + 11, F + 27, tz + 11, tx + 24, F + 27, tz + 24, "old_steel"); a.box(tx + 15, F + 27, tz + 15, tx + 17, F + 30, tz + 17, "air")
ring = [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (4, 1), (4, 2), (4, 3), (4, 4), (3, 4), (2, 4), (1, 4), (0, 4), (0, 3), (0, 2), (0, 1)]
a.box(tx - 13, F + 27, tz - 2, tx + 13, F + 27, tz + 2, "old_steel")
for y in range(27, 111):
    a.box(tx - 1, F + y, tz - 1, tx + 1, F + y, tz + 1, "air") if y > 27 else None
    g = 2 if y < 88 else 1
    rr = ring if g == 2 else [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (0, 1)]
    a.box(tx, F + y, tz, tx, F + y, tz, "girder_steel")
    for j in range(2 if g == 2 else 1): q = rr[(y + j) % len(rr)]; a.box(tx - g + q[0], F + y, tz - g + q[1], tx - g + q[0], F + y, tz - g + q[1], "old_steel")
for q in ring + [(k, l) for k in range(5) for l in range(5)]:  # hole for the stair in the floors
    for y in (54, 110): a.box(tx - 2 + q[0], F + y, tz - 2 + q[1], tx - 2 + q[0], F + y, tz - 2 + q[1], "air" if y == 54 or (abs(q[0] - 2) < 2 and abs(q[1] - 2) < 2) else "old_steel")
for y in (54,):
    for j in range(2): q = ring[(y + j) % 16]; a.box(tx - 2 + q[0], F + y, tz - 2 + q[1], tx - 2 + q[0], F + y, tz - 2 + q[1], "old_steel")
q = [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (0, 1)][110 % 8]; a.box(tx - 1 + q[0], F + 110, tz - 1 + q[1], tx - 1 + q[0], F + 110, tz - 1 + q[1], "old_steel"); a.box(tx, F + 54, tz, tx, F + 54, tz, "girder_steel"); a.box(tx, F + 110, tz, tx, F + 114, tz, "girder_steel")
p.chest(a, tx + 2, F + 111, tz - 1, "city", "vault")
p.chest(a, tx - 12, F + 28, tz + 9, "city", "chest")
a.swap(iron, "rusty_steel", 0.10, 9, 1, (slice(tx - 40, tx + 41), slice(F, H), slice(tz - 40, tz + 41)))

# ---- houses fill what the streets leave: rows of eaves at one height, no two alike
block = town & ~street & ~walk & ~park & ~bankw & (dist > 40) & (circle > 36)
free = block.copy()
seed = 0
for z in range(4, D - 14, 4):
    for x in range(4, W - 14, 4):
        if not free[x, z]: continue
        for w, d in ((26, 20), (20, 24), (18, 16), (13, 13)):
            w += int(r.integers(-2, 3)); d += int(r.integers(-2, 3))
            if x + w < W and z + d < D and free[x:x + w, z:z + d].all(): break
        else: continue
        free[max(0, x - 1):x + w + 1, max(0, z - 1):z + d + 1] = False
        seed += 1
        k = r.random()
        if k < 0.08:
            lay_ = (slice(x, x + w), S, slice(z, z + d)); a.v[lay_] = V("grass_block"); a.tree(x + w // 2, S + 1, z + d // 2, 1.1, seed=seed); continue
        b = Building(p, w, d, int(r.integers(3, 6)), "paris" if k < 0.93 else "stone", seed, 1 if k < 0.3 else 0, float(r.choice([0.1, 0.25, 0.4, 0.65])), 0.05 if r.random() < 0.3 else 0.0)
        b.set(a, x, S + 1, z)

# ---- the triumphal arch
x0, z0, x1, z1 = ax - 13, az - 8, ax + 13, az + 8
a.box(x0, S + 1, z0, x1, S + 30, z1, "worn_limestone"); a.box(x0 - 1, S + 24, z0 - 1, x1 + 1, S + 25, z1 + 1, "gothic_stone"); a.box(x0 - 1, S + 1, z0 - 1, x1 + 1, S + 2, z1 + 1, "gothic_stone"); a.walls(x0 - 1, S + 31, z0 - 1, x1 + 1, S + 31, z1 + 1, "gothic_stone")
a.arch("z", z0 - 1, z1 - z0 + 3, ax, S + 1, 5, "air", 13); a.arch("x", x0 - 1, x1 - x0 + 3, az, S + 1, 3, "air", 9)
for s in (-1, 1):
    for z in (z0 - 1, z1 + 1): a.box(ax + s * 9 - 2, S + 6, z, ax + s * 9 + 2, S + 14, z, "temple_carving"); a.box(ax + s * 9 - 3, S + 19, z, ax + s * 9 + 3, S + 21, z, "temple_carving")
a.box(ax, S + 1, az, ax, S + 1, az, "torch")
# ---- the cathedral on the island
ix, iz, f = 356, int(rz[392, 0] if rz.shape[1] == 1 else rz[392, 0]), "gothic_stone"
iz = int(250 + 46 * math.sin((392 - 60) / 118.0) + (392 - 260) * 0.05)
a.room(ix, S + 1, iz - 9, ix + 58, S + 20, iz + 9, f, "pavement", None)
a.gable(ix, S + 21, iz - 9, ix + 58, iz + 9, "roof_slate", f, "x")
for z in range(-1, 2, 2):  # two towers at the west front
    a.room(ix - 8, S + 1, iz + z * 6 - 5, ix + 2, S + 44, iz + z * 6 + 5, f, "pavement", "roof_slate")
    a.walls(ix - 9, S + 44, iz + z * 6 - 5, ix + 3, S + 45, iz + z * 6 + 5, "gothic_tracery")
    for u in (-2, 2): a.box(ix - 8, S + 30, iz + z * 6 + u - (1 if u > 0 else 0), ix + 2, S + 40, iz + z * 6 + u + (1 if u < 0 else 0), "air")
    a.box(ix - 9, S + 24, iz + z * 6 - 5, ix - 9, S + 25, iz + z * 6 + 5, "gothic_tracery")
for u in range(-4, 5):
    for y in range(-4, 5):
        if u * u + y * y < 20: a.box(ix - 8, S + 19 + y, iz + u, ix - 8, S + 19 + y, iz + u, "cottage_window_lit" if (abs(u) + abs(y)) % 3 else "gothic_tracery")
for z in (-6, 0, 6): a.arch("x", ix - 9, 13, iz + z, S + 1, 1 if z else 2, "air", 5)
a.box(ix - 7, S + 1, iz - 3, ix + 4, S + 14, iz + 3, "air"); a.box(ix + 1, S + 1, iz - 8, ix + 56, S + 19, iz + 8, "air"); a.box(ix + 1, S + 1, iz - 8, ix + 1, S + 1, iz + 8, "air")
for x in range(ix + 6, ix + 54, 7):
    for z in (-5, 5): a.box(x, S + 1, iz + z, x, S + 19, iz + z, "worn_limestone")
    for z in (-9, 9):
        a.box(x + 2, S + 6, iz + z, x + 4, S + 15, iz + z, "cottage_window"); a.box(x + 3, S + 16, iz + z, x + 3, S + 16, iz + z, "cottage_window")
        for k in range(6): a.box(x, S + 15 - k * 2 + 1, iz + z + (k + 1) * (1 if z > 0 else -1), x, S + 17 - k * 2 + 1, iz + z + (k + 1) * (1 if z > 0 else -1), f)
        a.box(x, S + 1, iz + z + 7 * (1 if z > 0 else -1), x, S + 9, iz + z + 7 * (1 if z > 0 else -1), f)
a.cyl(ix + 58, S + 1, iz, 9, S + 18, f, inner=8); a.box(ix + 50, S + 1, iz - 5, ix + 58, S + 17, iz + 5, "air"); a.cone(ix + 58, S + 19, iz, 9.5, S + 26, "roof_slate")
a.cone(ix + 34, S + 29, iz, 3, S + 62, "roof_slate", 0.3)
m = noise2(W, D, 6, "burn")  # the roof fell in over the nave
for y in range(S + 20, S + 36): a.v[ix + 8:ix + 28, y, iz - 11:iz + 12][m[ix + 8:ix + 28, iz - 11:iz + 12] > 0.36] = 1
a.rubble(["gothic_stone", "roof_slate", "dark_beam"], 0.45, S + 1, 2, (ix + 8, iz - 7, ix + 28, iz + 7), 3)
p.chest(a, ix + 52, S + 1, iz, "ruin_common", "chest")
# ---- bridges: stone arches, one of them broken
def bridge(x, half, broken=False):
    zc = int(250 + 46 * math.sin((x - 60) / 118.0) + (x - 260) * 0.05)
    for z in range(zc - 42, zc + 43):
        if isle[x, min(D - 1, z)]: continue
        up = S + int(3 * math.cos((z - zc) / 42 * 1.5))
        if broken and 2 < z - zc < 13 + r.integers(0, 3): continue
        w = (z - zc) % 18 - 9
        soff = G + 1 + int(math.sqrt(max(0, 81 - w * w)) * 0.45) if abs(z - zc) < 28 else S
        a.box(x - half, soff if abs(w) < 8 else 3, z, x + half, up, z, "worn_limestone"); a.box(x - half + 1, up, z, x + half - 1, up, z, "mossy_pavement" if r.random() < 0.4 else "pavement")
        a.box(x - half, up + 1, z, x - half, up + 1, z, "worn_limestone"); a.box(x + half, up + 1, z, x + half, up + 1, z, "worn_limestone"); a.box(x - half + 1, up + 1, z, x + half - 1, up + 4, z, "air")
        if (z - zc) % 14 == 0: a.box(x - half, up + 2, z, x - half, up + 4, z, "old_steel"); a.box(x - half, up + 5, z, x - half, up + 5, z, "street_lantern")
bridge(150, 6); bridge(236, 5, True); bridge(300, 5); bridge(424, 4)
# ---- trees in rows, wrecks, boats
trees = [(tx + s * u, z) for s in (-1, 1) for u in (40, 48) for z in range(36, 236, 11)]
for k, (x, z) in enumerate(trees):
    if park[x, z] and town[x, z] and r.random() < 0.8: a.tree(x, S + 1, z, 0.9 + r.random() * 0.4, seed=k)
for k in range(260):
    x, z = int(r.integers(2, W - 2)), int(r.integers(2, D - 2))
    if lawn[x, z] and a.v[x, S + 1, z] < 2: a.v[x, S + 1, z] = V(["tall_grass", "tall_grass", "wildflower", "fern"][k % 4])
street_things(a, S, street, walk & (a.v[:, S + 1] < 2), 5, 60, 60, 70)
for k, x in enumerate((70, 196, 270, 470)):
    zc = int(250 + 46 * math.sin((x - 60) / 118.0) + (x - 260) * 0.05)
    a.box(x, G - 1, zc - 2, x + 16, G + 1, zc + 2, ["dark_beam", "container_green", "white_steel", "dark_beam"][k]); a.box(x + 1, G, zc - 1, x + 15, G + 1, zc + 1, "air"); a.box(x + 4, G, zc - 2, x + 12, G + 3, zc + 2, "cottage_window"); a.box(x + 5, G, zc - 1, x + 11, G + 2, zc + 1, "air"); a.box(x + 4, G + 4, zc - 2, x + 12, G + 4, zc + 2, "driftwood")
p.pad(215, 60, y=100, at=(-60, 0)); p.pad(215, 60, y=100, at=(60, 0))
for x in (-305, 305):
    z = int(250 + 46 * math.sin((x + 260 - 60) / 118.0) + x * 0.05) - 220
    p.pad(20, 25, y=88, flags="seabed", at=(x, z))
