"""Machu Picchu: a town of roofless stone houses on a saddle, terraces falling away on both sides, the steep peak behind it."""
from kit import *

p = Place("earth_machu_picchu", "Machu Picchu", "earth", lat=-13.1631, lon=-72.545, r=112, kind="ruin",
          text="The stones fit so well that not even grass gets between them. The stairs go on to the very top.")
W, D, H = 190, 220, 82
B = 6  # layer of the land around the foot
a = p.piece("ridge", W, H, D, sit="fixed", y=168 - B, base="stone")
V = p.num
r = rng("machu")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3_ = noise2(W, D, 26, "m1"), noise2(W, D, 8, "m2"), noise2(W, D, 4, "m3")
cx, cz = 95, 130
TOP = B + 24
# ---- the saddle: a long flat town, then steps of three down to the land
t = np.sqrt((np.maximum(0, np.abs(X - cx) - 27 - (n1 - 0.5) * 12) / 1.0) ** 2 + (np.maximum(0, np.abs(Z - cz) - 48) / 1.0) ** 2)
stepw = 5.0
k = np.floor(t / stepw)
h = np.where(t <= 0, TOP, TOP - 3 * (k + 1))
wall = (t > 0) & ((t / stepw - k) * stepw > stepw - 1.3)
h = np.where(wall & (t > 0), h, h)
stair = (np.abs(Z - 112) < 1.6) | (np.abs(Z - 150) < 1.6) | (np.abs(X - 86) < 1.6) & (Z > cz)
h = np.where(stair & (t > 0), TOP - np.floor(t * 3 / stepw), h)
h = np.maximum(h, B - 1)
town = t <= 0
# ---- the peak in the north, with a path winding up
px, pz, PT = 92, 42, B + 69
d = np.sqrt((X - px) ** 2 + ((Z - pz) * 1.05) ** 2) + (n1 - 0.5) * 10 + (n2_ - 0.5) * 6
peak = np.where(d < 40, PT - np.maximum(0, d - 4) ** 0.9 * 2.5 + (n3_ - 0.5) * 3, 0)
h = np.maximum(h, np.round(peak)).astype(int)
top = np.hypot(X - px, Z - pz) < 6; h[top] = PT - 2
path, ang, y = np.zeros((W, D), bool), math.pi / 2, float(TOP)
rad = lambda yy: 5 + max(0, (PT - yy) / 2.5) ** (1 / 0.9)
h0 = h.copy()
while y < PT - 2:
    q = 4.0  # out to where the slope passes this height
    while q < 44 and h0[int(px + math.cos(ang) * q), min(D - 1, max(0, int(pz + math.sin(ang) * q)))] >= y + 1: q += 0.5
    x0, z0 = px + math.cos(ang) * q, pz + math.sin(ang) * q 
    m = (np.abs(X - x0) < 1.6) & (np.abs(Z - z0) < 1.6)
    m &= ~path | (h <= y)
    h[m] = int(y); path |= m
    ang += 0.8 / max(3.5, q); y += 0.36
for zz in range(int(pz + rad(TOP)) - 2, cz - 46): h[px - 2:px + 3, zz] = TOP; path[px - 2:px + 3, zz] = True
for yy in range(0, H):
    a.v[:, yy][(h >= yy) & (h >= B)] = V("stone")
    a.v[:, yy][(h < yy) & ((h >= B) | (yy > B)) & (yy > B - 1)] = 1
rock = (peak >= TOP) & ~path & ~top
xs, zs = np.nonzero(h >= B)
mat = np.where(rock, np.where(n3_ > 0.52, V("grass_block"), V("mossy_stone")), V("grass_block"))
mat = np.where(path | (stair & (t > 0)), V("grey_ashlar"), mat)
a.v[xs, h[xs, zs], zs] = mat[xs, zs]
# terrace faces: fitted stone wherever the ground drops
drop = np.zeros((W, D), int)
for ax_, s in ((0, 1), (0, -1), (1, 1), (1, -1)): drop = np.maximum(drop, h - np.roll(h, s, ax_))
for x, z in zip(*np.nonzero((drop > 1) & (h >= B) & (h <= TOP) & ~rock)):
    a.v[x, max(0, h[x, z] - min(4, drop[x, z])):h[x, z] + 1, z] = V("grey_ashlar")


# ---- houses without roofs: thick walls, narrow doors, tall gables
def hut(x, z, w, d, door="s", gable=True, roof=False, tall=4):
    x1, z1, g = x + w - 1, z + d - 1, TOP
    if not town[x:x1 + 1, z:z1 + 1].all(): return
    a.walls(x, g + 1, z, x1, g + tall, z1, "grey_ashlar"); a.box(x + 1, g + 1, z + 1, x1 - 1, g + tall, z1 - 1, "air"); a.box(x + 1, g, z + 1, x1 - 1, g, z1 - 1, "coarse_dirt")
    if gable:
        for u in range(d):
            e = min(u, d - 1 - u)
            for q in (x, x1): a.box(q, g + tall + 1, z + u, q, g + tall + e, z + u, "grey_ashlar") if e else None
    for u in range(x + 2, x1 - 1, 3): a.box(u, g + 2, z if door != "n" else z1, u, g + 3, z if door != "n" else z1, "air")
    mx, mz = (x + x1) // 2, (z + z1) // 2
    q = {"s": (mx, z1), "n": (mx, z), "e": (x1, mz), "w": (x, mz)}[door]
    a.box(q[0], g + 1, q[1], q[0], g + 3, q[1], "air")
    if roof:
        a.gable(x, g + tall + 1, z, x1, z1, "roof_thatch", None, "x", 1, 1)


plaza = (np.abs(X - cx) < 9) & (np.abs(Z - 128) < 30)
for s in (-1, 1):  # two quarters, one to each side of the green
    for row in range(3):
        z = 86 + row * 2
        while z < 172:
            w, d = int(r.integers(6, 9)), int(r.integers(6, 11))
            x = cx + s * (9 + row * 9) - (w if s < 0 else 0)
            hut(x, z, w, d, ["e", "w"][s > 0], r.random() < 0.8, r.random() < 0.13, int(r.integers(3, 5)))
            z += d + int(r.integers(2, 5))
hut(cx - 4, 164, 9, 7, "n", True, True)
# temple of the three windows
a.box(cx - 8, TOP + 1, 95, cx + 8, TOP + 5, 95, "grey_ashlar"); a.box(cx - 8, TOP + 1, 95, cx - 8, TOP + 4, 100, "grey_ashlar"); a.box(cx + 8, TOP + 1, 95, cx + 8, TOP + 4, 100, "grey_ashlar")
for u in (-5, 0, 5): a.box(cx + u - 1, TOP + 3, 95, cx + u, TOP + 4, 95, "air")
a.box(cx - 2, TOP + 1, 98, cx + 2, TOP + 1, 99, "grey_ashlar")
# the round tower of the sun
tx, tz = cx + 3, 150
a.box(tx - 4, TOP + 1, tz - 4, tx + 4, TOP + 6, tz + 4, "air"); a.cyl(tx, TOP + 1, tz, 4.6, TOP + 5, "grey_ashlar", inner=3.4); a.box(tx, TOP + 1, tz + 3, tx, TOP + 3, tz + 5, "air"); a.box(tx - 1, TOP + 1, tz - 1, tx + 1, TOP + 1, tz, "stone")
for u in (-2, 2): a.box(tx + u, TOP + 3, tz - 5, tx + u, TOP + 4, tz - 3, "air")
# the hitching post of the sun on its small pyramid
ix, iz = cx - 17, 108
for q in range(4): a.box(ix - 6 + q, TOP + 1 + q, iz - 6 + q, ix + 6 - q, TOP + 1 + q, iz + 6 - q, "grey_ashlar"); a.box(ix - 6 + q, TOP + 2 + q, iz - 6 + q, ix + 6 - q, TOP + 7, iz + 6 - q, "air")
a.box(ix - 1, TOP + 5, iz - 1, ix + 1, TOP + 5, iz + 1, "stone"); a.box(ix, TOP + 6, iz, ix, TOP + 7, iz, "stone")
# on the peak: a small walled lookout
a.walls(px - 3, PT - 1, pz - 3, px + 3, PT, pz + 3, "grey_ashlar"); a.box(px - 3, PT - 1, pz, px + 3, PT, pz, "air"); a.box(px, PT - 1, pz + 3, px, PT, pz + 3, "air"); a.box(px, PT - 1, pz - 3, px, PT, pz - 3, "air")
a.crumble(TOP + 7, 2.2, 5, 3, (slice(cx - 30, cx + 31), slice(TOP + 2, TOP + 12), slice(84, 176)), ("roof_thatch",))
a.swap("grey_ashlar", "mossy_ashlar", 0.3, 4, 1); a.swap("stone", "mossy_stone", 0.25, 6, 2, (slice(None), slice(B, H), slice(None)))
gr = (a.v[xs, h[xs, zs], zs] == V("grass_block")) & (a.v[xs, np.minimum(H - 1, h[xs, zs] + 1), zs] == 1) & (r.random(len(xs)) < np.where(plaza[xs, zs], 0.03, 0.12))
for x, z in zip(xs[gr], zs[gr]): a.v[x, h[x, z] + 1, z] = V(str(r.choice(["tall_grass"] * 8 + ["fern"] * 4 + ["wildflower", "orchid"])))
for q in range(34):
    x, z = int(r.integers(6, W - 6)), int(r.integers(6, D - 6))
    if B <= h[x, z] < TOP - 5 and not stair[x, z] and not path[x, z] and drop[x, z] < 2: a.tree(x, h[x, z] + 1, z, 0.7 + r.random() * 0.4, seed=q)
p.chest(a, px + 2, PT - 1, pz + 2, "ancient", "vault")
p.chest(a, cx + 6, TOP + 1, 97, "ancient", "chest")
p.chest(a, tx - 2, TOP + 1, tz + 1, "ruin_common", "crate")
# jungle around the foot, up to the bare mountains
foot = a.turf(B - 1, 92, "jungle_grass", soft=0.12, plants=("tall_grass", "fern", "big_fern", "orchid"), share=0.2)
for q in range(260):
    x, z = int(r.integers(4, W - 4)), int(r.integers(4, D - 4))
    if foot[x, z] and a.v[x, B, z] < 2 and a.v[x - 1:x + 2, B:B + 7, z - 1:z + 2].max() < 2: a.tree(x, B, z, 0.8 + r.random() * 0.9, seed=q) if q % 5 else a.v.__setitem__((x, slice(B, B + 2), z), V("mossy_stone"))
p.pad(96, 48, y=167, flags="keep_plants")
