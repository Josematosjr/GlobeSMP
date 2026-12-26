"""Statue of Liberty at half again her real size, green copper on a star-shaped fort, standing in the shallows with a cracked crown."""
from kit import *

p = Place("earth_statue_of_liberty", "Statue of Liberty", "earth", lat=40.74, lon=-73.99, shift=(-20, 520), r=80, kind="landmark", loot="city",
          text="Still holding the light up. Somebody ought to tell her the ships have stopped coming.")
W, H, D, G = 150, 160, 150, 14
a = p.piece("island", W, H, D, sit="sea", y=-G, base="stone")
c = 75
X, Z = np.arange(W)[:, None] - c, np.arange(D)[None, :] - c
V = p.num
n = noise2(W, D, 14, "isl")
d = np.sqrt((X / 66.0) ** 2 + (Z / 58.0) ** 2) + (n - 0.5) * 0.25
h = np.where(d < 1, np.minimum(G + 2, G - 2 + (1 - d) * 22), G - 3 - (d - 1) * 30)
h = np.clip(h, 1, G + 2).astype(int)
near = d < 1.35
for y in range(0, G + 8):
    a.v[:, y][near & (y <= h)] = V("stone"); a.v[:, y][near & (y > h)] = V("water") if y <= G else 1
xs, zs = np.nonzero(near)
top = np.where(h >= G + 2, V("grass_block"), np.where(h >= G - 1, V("sand"), V("gravel")))
a.v[xs, h[xs, zs], zs] = top[xs, zs]
S = G + 3
# ---- eleven-pointed star fort
ang = np.arctan2(Z + 0.0, X + 0.0)
rad = np.sqrt(X ** 2 + Z ** 2)
star = 34 + 8 * (np.abs(((ang * 11 / (2 * math.pi)) % 1) - 0.5) * 2) ** 1.0
for y in range(S - 1, S + 8):
    a.v[:, y][rad < star] = V("grey_ashlar")
a.v[:, S + 8][(rad < star) & (rad > star - 2)] = V("grey_ashlar")
a.v[:, S + 7][rad < star - 2] = V("mossy_pavement")
a.box(c - 2, S, c + 26, c + 2, S + 4, c + 46, "air"); a.box(c - 2, S - 1, c + 26, c + 2, S - 1, c + 46, "pavement")  # way in from the south
P0 = S + 8
# ---- pedestal, tapering, with a balcony and columns on each face
for k in range(40):
    y = P0 + k
    q = 15 - k * 0.09 if k < 34 else 13.5
    if k in (0, 1, 2): q = 17
    if k in (20, 21, 34, 35, 36): q = 15
    a.box(int(c - q), y, int(c - q), int(c + q), y, int(c + q), "worn_limestone" if k % 7 else "grey_ashlar")
for s in range(4):
    for u in range(-8, 9, 4):
        for k in range(23, 33):
            if u % 8 == 0: continue
        x, z = [(c + u, c + 13), (c + u, c - 13), (c + 13, c + u), (c - 13, c + u)][s]
        for w in (-1, 0, 1):
            xx, zz = (x + w, z) if s < 2 else (x, z + w)
            o = [(0, 1), (0, -1), (1, 0), (-1, 0)][s]
            for t in range(-1, 3): a.box(xx + o[0] * t, P0 + 23, zz + o[1] * t, xx + o[0] * t, P0 + 31, zz + o[1] * t, "air")
a.box(c - 4, S, c - 4, c + 4, P0 + 39, c + 4, "air")  # stair well
a.box(c - 2, S, c + 4, c + 2, S + 4, c + 26, "air"); a.box(c - 4, S - 1, c - 4, c + 4, S - 1, c + 4, "pavement")
# ---- the statue. y0 = her feet
F = P0 + 40
body = np.zeros(a.v.shape, bool)
Y = np.arange(H)[None, :, None]
XX, ZZ = X[:, None, :].astype(float), Z[:, None, :].astype(float)
XX, ZZ = np.broadcast_to(X, (W, D))[:, None, :].astype(float), np.broadcast_to(Z, (W, D))[:, None, :].astype(float)
A = np.arctan2(ZZ, XX)
R = np.sqrt((XX / 1.0) ** 2 + (ZZ / 0.86) ** 2)
t = (Y - F) / 46.0  # feet to shoulders
prof = np.interp(t, [0, 0.03, 0.2, 0.45, 0.62, 0.72, 0.85, 0.95, 1.0, 1.04], [10.8, 10.6, 9.4, 8.4, 7.8, 7.4, 8.2, 7.6, 5.0, 2.8])
folds = np.sin(A * 13 + np.sin(Y * 0.11) * 1.2) * np.interp(t, [0, 0.6, 0.8, 1], [1.1, 0.8, 0.3, 0])
sash = 1.0 * (np.abs(((Y - F) * 0.55 - XX * 0.75) - 15) < 2.2) * (t > 0.3) * (t < 0.95)
body |= (t >= 0) & (t <= 1.04) & (R < prof + folds + sash)
ny = F + 46
body |= (Y >= ny) & (Y < ny + 5) & (R < 2.9)  # neck
hy = ny + 9
body |= ((XX / 4.3) ** 2 + ((Y - hy) / 6.2) ** 2 + ((ZZ - 0.4) / 4.6) ** 2) < 1  # head
body |= ((XX / 4.9) ** 2 + ((Y - hy - 0.5) / 5.6) ** 2 + ((ZZ + 1.8) / 4.6) ** 2) < 1  # hair
a.v[body] = V("green_copper")
f = c + 5  # she faces south
a.box(c - 1, hy - 1, f, c, hy + 1, f, "green_copper"); a.box(c - 1, hy - 1, f + 1, c, hy - 1, f + 1, "green_copper")
for e in (-3, 2): a.box(c + e, hy + 1, f - 1, c + e + 0, hy + 1, f, "dark_green_copper")
a.box(c - 1, hy - 3, f - 1, c + 1, hy - 3, f - 1, "dark_green_copper")
a.box(c - 5, hy + 3, c - 4, c + 5, hy + 5, c + 5, "green_copper")  # diadem with windows
for u in range(-4, 5, 2): a.box(c + u, hy + 4, c + 5, c + u, hy + 4, c + 5, "cottage_window_lit")
a.box(c - 4, hy + 6, c - 3, c + 4, hy + 6, c + 4, "keep")
for k in range(7):
    if k == 2: continue  # one ray has broken off
    b = math.radians(8 + 164 * k / 6)
    a.line((c + math.cos(b) * 5, hy + 5 + math.sin(b) * 2, c + 1), (c + math.cos(b) * 15, hy + 5 + math.sin(b) * 12, c + 3), "green_copper", 0.5)
# right arm (west) raised with the torch
for k in range(27):
    q = k / 26
    x, y, z = c - 7 - q * 3.2, F + 41 + q * 27, c + q * 1.5
    r = 3.6 - q * 1.7
    s, sx, sy, sz = a.near(x, y, z, r + 1); a.v[s][((sx - x) ** 2 + (sy - y) ** 2 + (sz - z) ** 2) < r * r] = V("green_copper")
tx, ty, tz = c - 10, F + 68, c + 2
a.box(tx, ty, tz, tx, ty + 4, tz, "green_copper"); a.cyl(tx, ty + 5, tz, 3.4, ty + 5, "green_copper"); a.cyl(tx, ty + 6, tz, 3.4, ty + 6, "green_copper", inner=2.4)
a.cyl(tx, ty + 6, tz, 1.4, ty + 9, "gold_block" if "gold_block" in colors() else "container_yellow"); a.box(tx, ty + 10, tz, tx, ty + 11, tz, "lamp")
# left arm (east) with the tablet
a.line((c + 7, F + 40, c + 1), (c + 10, F + 28, c + 5), "green_copper", 2); a.line((c + 10, F + 28, c + 5), (c + 7, F + 29, c + 9), "green_copper", 1.5)
for k in range(15): a.box(c + 5 + k // 5, F + 25 + k, c + 8 + (k // 4), c + 11 + k // 5, F + 25 + k, c + 9 + (k // 4), "dark_green_copper")
a.box(c - 3, F, c + 9, c + 1, F + 1, c + 12, "green_copper")  # a foot under the hem
# ---- hollow with a stair to the crown
inner = (t >= 0) & (t <= 1.0) & (R < np.minimum(4.6, prof - 2)); a.v[inner] = 1
for y in range(S, hy + 4):
    k = (y - S) * 0.42
    q = 3.4 if y < ny - 3 else 1.6
    if y >= ny - 6: a.v[(np.sqrt(XX ** 2 + ZZ ** 2) < 2.3) & (Y == y)] = 1
    for j in range(5):
        x, z = c + math.cos(k + j * 0.13) * q, c + math.sin(k + j * 0.13) * q
        a.box(int(round(x)), y, int(round(z)), int(round(x)), y, int(round(z)), "old_steel")
    a.box(c, y, c, c, y, c, "girder_steel")
a.v[(((XX / 3.4) ** 2 + ((Y - hy - 3) / 2.2) ** 2 + ((ZZ - 0.4) / 3.6) ** 2) < 1)] = 1
a.box(c - 2, hy, c - 2, c + 2, hy, c + 3, "old_steel"); a.box(c - 1, hy, c - 1, c + 1, hy, c + 1, "air"); a.box(c, hy, c, c, hy, c, "girder_steel")
p.chest(a, c + 2, hy + 1, c + 3, "city", "chest")
p.chest(a, c - 3, S, c - 3, "city", "crate")
# ---- time
a.swap("green_copper", "dark_green_copper", 0.22, 6, 1)
a.swap("grey_ashlar", "mossy_ashlar", 0.4, 5, 1); a.swap("worn_limestone", "mossy_concrete", 0.14, 6, 1)
a.holes(0.02, 4, 3, (slice(c - 12, c + 13), slice(F + 6, F + 30), slice(c - 12, c + 13)), ("green_copper", "dark_green_copper"))
a.vines(0.05, 4, 12, (slice(None), slice(S, F + 26), slice(None)))
a.grow(0.25, 5, (slice(None), slice(S, P0 + 3), slice(None)), ("moss_block", "grass_block"), ("tall_grass", "wildflower", "fern"))
r = rng("trees")
for k in range(40):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if h[x, z] >= G + 2 and rad[x, z] > star[x, z] + 4 and abs(x - c) > 5: a.tree(x, G + 3, z, 0.7 + r.random() * 0.5, seed=k)
a.box(c - 3, G + 1, c + 44, c + 3, G + 1, W - 4, "driftwood")
for z in range(c + 58, W - 4, 6): a.box(c - 3, 2, z, c - 3, G, z, "dark_beam"); a.box(c + 3, 2, z, c + 3, G, z, "dark_beam")
a.box(c - 2, G + 2, c + 42, c + 2, G + 2, c + 47, "pavement")
p.pad(66, 30, y=88, flags="seabed")
