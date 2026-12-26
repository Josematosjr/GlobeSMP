"""Petra: a town cut into rose cliffs. A crack in the rock leads to the great carved front; tombs, a theatre and a street behind."""
from kit import *

p = Place("earth_petra", "Petra", "earth", lat=30.3285, lon=35.4444, r=128, kind="ruin",
          text="Walk the crack in the rock until it opens. Everything here was carved from the top down, and nobody left a ladder.")
W, D, H = 200, 236, 74
B = 5
a = p.piece("rock", W, H, D, sit="ground", y=-B, base="rose_sandstone")
a.either = True
V = p.num
r = rng("petra")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3_ = noise2(W, D, 30, "p1"), noise2(W, D, 9, "p2"), noise2(W, D, 4, "p3")
R, C, S, N = "rose_sandstone", "rose_carving", "red_sandstone", "sandstone"
G = B  # floor of the valley
# ---- open ground: a square, a street running south, and the winding crack to the north
sq = np.hypot((X - 100) / 1.05, (Z - 98) / 0.95)
street = np.abs(X - (100 + 26 * np.sin((Z - 98) / 45.0))) - 21 - (n1 - 0.5) * 12
crackx = 100 + 17 * np.sin((Z - 72) / 13.0) * np.clip((74 - Z) / 22, 0, 1) + 7 * np.sin(Z / 5.1) * np.clip((74 - Z) / 22, 0, 1)
crack = np.where(Z < 80, np.abs(X - crackx) - 2.2 - n3_ * 0.9, 99)
gap = np.minimum(sq - 24 - (n2_ - 0.5) * 7, np.where(Z > 98, street, 99))
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 22 + (n2_ - 0.5) * 9
# the cliffs: a flat broken top, sheer inside, in ledges on the outside
topy = G + 41 + np.round((n1 - 0.5) * 22 + (n2_ - 0.5) * 9)
out = np.clip((edge - 3) / 34, 0, 1)
ledge = np.round(np.floor(out * 7 + n2_ * 0.9) / 7 * (topy - G)) + G
wall = np.clip(np.minimum(gap, crack * 9) * 5.0 + (n3_ - 0.5) * 5, 0, 99)
h = np.minimum(ledge, G + wall)
h = np.where((gap <= 0) | (crack <= 0) | (edge < 3), G, h)
h = np.clip(np.round(h), G, H - 6).astype(int)
# the great front stands in a rock of its own, grown together with the west cliff
q = np.maximum(np.maximum((90 - X) / 34, (X - 90) / 33), np.abs(Z - 137) / 16) + (n1 - 0.5) * 0.16 + (n2_ - 0.5) * 0.12
h = np.maximum(h, np.where(q < 1.08, np.round(G + 51 + (n1 - 0.5) * 12 + (n2_ - 0.5) * 6 - np.clip(q - 0.78, 0, 1) * 62 + n3_ * 3), 0)).clip(G, H - 6).astype(int)
yy = np.arange(H)[None, :, None]
band = (np.arange(H)[None, :, None] + np.round(n1 * 7 + n2_ * 2)[:, None, :]).astype(int)
rock = (yy > G) & (yy <= h[:, None, :])
a.v[np.broadcast_to(rock, a.v.shape)] = V(R)
a.v[rock & ((band % 11) == 0)] = V(N); a.v[rock & ((band % 11) == 5) & (r.random(a.v.shape) < 0.7)] = V(S)
top = np.take_along_axis(a.v, h[:, None, :], 1)[:, 0, :]
inside = edge > 3
a.v[:, G][inside] = np.where(n2_ > 0.55, V("red_sand"), np.where(n3_ > 0.66, V(N), V("sand")))[inside]
# overhangs that nearly close the crack above the path
for q in range(16):
    z = 8 + q * 4; x = int(100 + 17 * math.sin((z - 72) / 13.0) * min(1, max(0, (74 - z) / 22)) + 7 * math.sin(z / 5.1) * min(1, max(0, (74 - z) / 22)))
    y = G + 14 + int(r.integers(0, 14))
    s = 1 if q % 2 else -1
    if h[min(W - 1, x + 7), z] > y + 3 and h[max(0, x - 7), z] > y + 3: a.box(x + s * 1, y, z - 2, x + s * 4, y + 3, z + 1, R)


def floor(x0, z0, x1, z1, name): a.box(x0, G, z0, x1, G, z1, name)


def column(x, z, y0, y1):
    a.box(x, y0, z, x, y1, z, S); a.box(x - 1, y0, z - 1, x + 1, y0, z + 1, C); a.box(x - 1, y1, z - 1, x + 1, y1, z + 1, C)


# ---- the great front: faces north across the square, cut deep into the cliff at its south-east side
# the front is drawn as a flat wall in a niche, so make the niche first
def front_z(x0, x1, z, s, height):
    """Clears a niche and leaves a smooth wall at z; s: the way it faces (-1 north, 1 south)."""
    a.box(x0 - 2, G + 1, z, x1 + 2, G + height + 2, z - s * 26, R)
    a.box(x0, G + 1, z + s, x1, G + height, z + s * 14, "air")


fx, fz = 100, 70   # the crack arrives from the north, so the front stands south of the square and looks at whoever walks out
fz = 122
a.box(fx - 17, G + 1, fz, fx + 17, G + 45, fz + 22, R)
a.box(fx - 16, G + 1, fz - 16, fx + 16, G + 46, fz + 3, "air")
a.box(fx - 16, G + 1, fz + 4, fx + 16, G + 44, fz + 4, S)
floor(fx - 18, fz - 12, fx + 18, fz + 4, S)
# steps and porch
a.box(fx - 12, G + 1, fz - 1, fx + 12, G + 1, fz + 3, S)
for x in (-11, -7, -3, 3, 7, 11): column(fx + x, fz + 1 if abs(x) < 9 else fz + 2, G + 2, G + 16)
a.box(fx - 13, G + 17, fz, fx + 13, G + 18, fz + 3, C); a.box(fx - 14, G + 19, fz - 1, fx + 14, G + 19, fz + 3, S)
for k in range(6): a.box(fx - 8 + k, G + 20 + k, fz, fx + 8 - k, G + 20 + k, fz + 3, C if k % 2 else S)
# upper storey: a round temple between two broken gables
for sx in (-1, 1):
    for x in (8, 13): column(fx + sx * x, fz + 2, G + 26, G + 35)
    a.box(fx + sx * 7, G + 20, fz + 1, fx + sx * 14, G + 25, fz + 3, S); a.box(fx + sx * 7, G + 36, fz + 1, fx + sx * 14, G + 37, fz + 3, C)
    for k in range(4): a.box(fx + sx * (7 + k * 2), G + 38 + k, fz + 1, fx + sx * 14, G + 38 + k, fz + 3, S)
a.cyl(fx, fz + 2, 4.4, G + 26, G + 35, S); a.cyl(fx, fz + 2, 5.2, G + 36, G + 37, C)
for k in range(6): a.cyl(fx, fz + 2, 5.0 - k * 0.8, G + 38 + k, G + 38 + k, S)
a.box(fx, G + 44, fz + 2, fx, G + 45, fz + 2, C); a.dome(fx, G + 46, fz + 2, 1.6, C, up=False)
for x in (-3, 0, 3): a.box(fx + x, G + 28, fz - 3, fx + x, G + 33, fz - 2, "air")
a.box(fx - 1, G + 28, fz - 2, fx + 1, G + 33, fz - 2, C)
a.box(fx - 16, G + 20, fz - 1, fx + 16, G + 26, fz - 3, "air")
# the halls behind it
a.box(fx - 2, G + 2, fz + 3, fx + 2, G + 11, fz + 6, "air"); a.walls(fx - 3, G + 2, fz + 3, fx + 3, G + 12, fz + 4, C); a.box(fx - 2, G + 2, fz + 3, fx + 2, G + 11, fz + 6, "air")
a.box(fx - 9, G + 2, fz + 7, fx + 9, G + 13, fz + 21, "air"); a.box(fx - 9, G + 1, fz + 3, fx + 9, G + 1, fz + 21, S)
for x in (-10, 10): a.box(fx + x, G + 2, fz + 12, fx + int(x * 1.4), G + 7, fz + 16, "air"); a.box(fx + x, G + 1, fz + 12, fx + int(x * 1.4), G + 1, fz + 16, S)
a.box(fx - 2, G + 2, fz + 19, fx + 2, G + 3, fz + 21, C)
a.box(fx - 12, G + 1, fz - 2, fx + 12, G + 1, fz - 2, S)
for x in (-8, 8): a.box(fx + x, G + 2, fz + 8, fx + x, G + 2, fz + 8, "torch"); a.box(fx + x, G + 2, fz + 20, fx + x, G + 2, fz + 20, "torch")


# ---- tombs: a stepped front and a dark room, each one different, along the street
def tomb(x, z, s, w, t, kind):
    """x: where the valley wall is; s: the way inside (-1 west, 1 east)."""
    a.box(x - s * 12, G + 1, z - w - 1, x - s, G + t + 5, z + w + 1, "air")
    a.box(x, G + 1, z - w - 1, x + s * 12, G + t + 3, z + w + 1, R); a.box(x, G + 1, z - w, x, G + t, z + w, S)
    if kind % 3 == 0:
        for k in range(4):  # stairs meeting in the middle, as on the old tombs
            a.box(x, G + t + 1 + k, z - w, x, G + t + 1 + k, z - 2 - k, C); a.box(x, G + t + 1 + k, z + 2 + k, x, G + t + 1 + k, z + w, C)
    else:
        for k in range(min(5, w)): a.box(x, G + t + 1 + k, z - w + k, x, G + t + 1 + k, z + w - k, C if k % 2 else S)
    a.box(x - s, G + t - 2, z - w, x - s, G + t - 1, z + w, C)
    for q in range(-w + 1, w, 3 if kind % 2 else 4):
        if abs(q) > 1: a.box(x - s, G + 1, z + q, x - s, G + t - 3, z + q, S)
    a.box(x - s, G + 1, z - 1, x + s * 3, G + 5, z + 1, "air"); a.box(x - s, G + 6, z - 2, x - s, G + 6, z + 2, C)
    if kind % 2: a.box(x, G + 8, z - 3, x, G + 9, z - 3, "air"); a.box(x, G + 8, z + 3, x, G + 9, z + 3, "air")
    a.box(x + s * 3, G + 1, z - w + 1, x + s * 10, G + 6, z + w - 1, "air")
    floor(min(x, x + s * 10), z - w + 1, max(x, x + s * 10), z + w - 1, S)


spots = []
for k, (z, s) in enumerate(((150, 1), (152, -1), (170, 1), (176, -1), (190, 1), (200, -1), (208, 1))):
    c = 100 + 26 * math.sin((z - 98) / 45.0)
    x = int(c + s * 23)
    w = (5, 7, 6, 4, 8, 6, 5)[k]; t = (11, 15, 9, 12, 17, 10, 13)[k]
    tomb(x, z, s, w, t, k); spots.append((x, z, s, w))
# ---- the theatre: rows of seats cut from the rock on the west side of the square
tx, tz = 74, 98
rr = np.hypot(X - tx, (Z - tz))
for k in range(9):
    m = (rr >= 7 + k * 1.9) & (rr < 7 + (k + 1) * 1.9 + 0.1) & (X < tx + 3)
    a.v[:, G + 1:G + 30][np.broadcast_to(m[:, None, :], (W, 29, D))] = 1
    a.v[:, G + 1:G + 2 + k][np.broadcast_to(m[:, None, :], (W, 1 + k, D))] = V(S if k % 2 else N)
m = (rr < 7) & (X < tx + 4); a.v[:, G][m] = V(S); a.v[:, G + 1:G + 30][np.broadcast_to(m[:, None, :], (W, 29, D))] = 1
a.box(tx + 4, G + 1, tz - 12, tx + 5, G + 3, tz + 12, S); a.box(tx + 4, G + 1, tz - 9, tx + 5, G + 3, tz - 6, "air"); a.box(tx + 4, G + 1, tz + 6, tx + 5, G + 3, tz + 9, "air")
for q in range(-10, 11, 4): column(tx + 4, tz + q, G + 4, G + 9) if q % 3 else None
# ---- paving, fallen columns, a camp of the last visitors
for z in range(140, 232):
    c = int(100 + 26 * math.sin((z - 98) / 45.0))
    for x in range(c - 3, c + 4):
        if inside[x, z] and r.random() < 0.8: a.v[x, G, z] = V(S)
    if z % 9 == 0 and z < 222:
        for s in (-6, 6):
            t = int(r.integers(1, 9)); a.box(c + s, G + 1, z, c + s, G + t, z, S)
            if t < 4: a.box(c + s + 1, G + 1, z + 1, c + s + 1 + int(r.integers(2, 5)), G + 1, z + 1, S)
gx, gz = 116, 92
for k in range(5): a.box(gx - 4 + k, G + 1 + k, gz - 4, gx - 4 + k, G + 1 + k, gz + 4, "awning_red"); a.box(gx + 4 - k, G + 1 + k, gz - 4, gx + 4 - k, G + 1 + k, gz + 4, "awning_red")
a.box(gx + 7, G + 1, gz + 6, gx + 7, G + 1, gz + 6, "crate"); a.box(gx, G + 1, gz + 7, gx, G + 1, gz + 7, "torch")
# ---- age and life
a.rubble([R, N, S], 0.13, G + 1, 3, (78, 78, 126, 112), 2)
a.v[(a.v == V(S)) & (noise3(W, H, D, 5, "pw") > 0.6)] = V(R)
ground = (h == G) & inside & (a.v[:, G + 1] < 2)
for x, z in zip(*np.nonzero(ground & (r.random((W, D)) < 0.012))): a.v[x, G + 1, z] = V("dead_bush")
roof = (h > G + 6) & (r.random((W, D)) < 0.02)
for x, z in zip(*np.nonzero(roof)):
    if h[x, z] + 1 < H and a.v[x, h[x, z], z] > 1 and a.v[x, h[x, z] + 1, z] < 2: a.v[x, h[x, z] + 1, z] = V(str(r.choice(["dead_bush", "tall_grass"])))
for x, z in ((86, 84), (112, 82), (90, 112)): a.palm(x, G + 1, z, 8, x)
p.chest(a, fx, G + 4, fz + 20, "ancient", "vault")
x, z, s, w = spots[3]; p.chest(a, x + s * 9, G + 1, z, "ancient", "chest")
x, z, s, w = spots[4]; p.chest(a, x + s * 9, G + 1, z + 3, "ruin_common", "crate")
p.pad(112, 46, flags="")
