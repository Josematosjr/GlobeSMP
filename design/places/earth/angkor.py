"""Angkor Wat: a moat, three rising galleries and five towers like lotus buds, with the jungle coming back over the north side."""
from kit import *

p = Place("earth_angkor_wat", "Angkor Wat", "earth", lat=13.41, lon=103.87, shift=(-30, 125), r=122, kind="ruin",
          text="Trees have learned to stand on the walls. The five towers still catch the first light.")
W, D, H, G = 230, 190, 74, 8
a = p.piece("temple", W, H, D, sit="ground", y=-G, base="dirt")
a.either = True
V = p.num
r = rng("angkor")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3_ = noise2(W, D, 28, "a1"), noise2(W, D, 8, "a2"), noise2(W, D, 4, "a3")
cx, cz = 126, 95           # under the middle tower; the front looks west
T, M, C = "temple_stone", "mossy_temple_stone", "temple_carving"


def ring(hx, hz): return np.maximum(np.abs(X - cx) - hx, np.abs(Z - cz) - hz)


# ---- moat with stepped banks, and the way across
q = ring(82, 74) + (n2_ - 0.5) * 1.5
moat = (q > 0) & (q < 13)
for y in range(0, G + 1):
    lim = np.where((q < 6.5), q, 13 - q)  # steps down from both sides
    wet = moat & (lim > (G - y) * 0.9)
    a.v[:, y][moat] = V(T); a.v[:, y][wet] = V("water") if y < G else 1
a.v[:, G][(q > -1.6) & (q <= 0)] = V(T); a.v[:, G][(q >= 13) & (q < 14.6)] = V(T)
for x, z in zip(*np.nonzero(moat & (q > 4) & (q < 9) & (r.random((W, D)) < 0.09))): a.v[x, G, z] = V("lily_pad") if a.v[x, G, z] == 1 else a.v[x, G, z]
a.box(20, G - 7, cz - 5, 60, G, cz + 5, T); a.box(18, G + 1, cz - 4, 60, G + 6, cz + 4, "air"); a.box(18, G, cz - 4, 62, G, cz + 4, M)
for s in (-5, 5):
    for x in range(22, 60, 3): a.box(x, G + 1, cz + s, x, G + 1, cz + s, T)
    a.box(20, G + 2, cz + s, 60, G + 2, cz + s, T)
    a.box(17, G + 1, cz + s, 19, G + 5, cz + s, T); a.box(16, G + 3, cz + s, 16, G + 5, cz + s, C)  # raised hood of the stone snake


def gallery(hx, hz, y, h=6, doors=True, seed=0, w=5):
    """A covered walk around a rectangle: solid wall inside, pillars outside, a curved stone roof."""
    x0, z0, x1, z1 = cx - hx, cz - hz, cx + hx, cz + hz
    a.walls(x0, y, z0, x1, y, z1, T, w)
    a.walls(x0 + w - 1, y + 1, z0 + w - 1, x1 - w + 1, y + h, z1 - w + 1, T)
    for x in range(x0, x1 + 1, 3):
        for z in (z0, z1): a.box(x, y + 1, z, x, y + h - 1, z, T)
    for z in range(z0, z1 + 1, 3):
        for x in (x0, x1): a.box(x, y + 1, z, x, y + h - 1, z, T)
    a.walls(x0, y + h, z0, x1, y + h, z1, C)
    for k in range(3): a.walls(x0 + (k + 1) // 2, y + h + k + (1 if k else 0) - (1 if k else 0) + (k > 0), z0 + (k + 1) // 2, x1 - (k + 1) // 2, y + h + k + (k > 0), z1 - (k + 1) // 2, M if k % 2 else T, w - ((k + 1) // 2) * 2)
    if doors:
        for s in (-1, 1): gate(cx + s * (hx - 2), cz, y, "x", h); gate(cx, cz + s * (hz - 2), y, "z", h)


def gate(x, z, y, axis, h):
    a.box(x - 4, y, z - 4, x + 4, y + h + 2, z + 4, T); a.box(x - 3, y + 1, z - 3, x + 3, y + h, z + 3, "air")
    for s in (-1, 1):
        a.box(x - 1 if axis == "z" else x + s * 4, y + 1, z + s * 4 if axis == "z" else z - 1, x + 1 if axis == "z" else x + s * 4, y + 4, z + s * 4 if axis == "z" else z + 1, "air")
        a.box(x + s * 4 if axis == "z" else x - 1, y + 1, z - 1 if axis == "z" else z + s * 4, x + s * 4 if axis == "z" else x + 1, y + 4, z + 1 if axis == "z" else z + s * 4, "air")
    for k in range(4): a.box(x - 3 + k, y + h + 3 + k, z - 3 + k, x + 3 - k, y + h + 3 + k, z + 3 - k, C if k % 2 else T)


def bud(x, z, y, R, h):
    """A tower shaped like a lotus bud: stepped corners, a fringe on every storey."""
    for k in range(h):
        t = k / h
        rr = R * (1 - t ** 2.1) * (1.04 - 0.1 * t) + (0.9 if k % 4 == 3 else 0)
        s, SX, SY, SZ = a.near(x, y + k, z, R + 2, 1)
        dx, dz = np.abs(SX - x), np.abs(SZ - z)
        m = (np.maximum(dx, dz) <= rr) & (dx + dz <= rr * 1.62) & (SY == y + k)
        a.v[s][np.broadcast_to(m, a.v[s].shape)] = V(C if k % 4 == 3 else (M if k % 4 == 1 else T))
    a.box(x, y + h, z, x, y + h + 3, z, T)


def steps(x, z, y0, y1, dx, dz, wide=3):
    """Stairs from y1 at (x, z) down and outward to y0."""
    a.flight(x, y1, z, dx, dz, y1 - y0, T, wide=wide, up=-1, under=y0)


# ---- the outer wall with its long western gate
gallery(74, 66, G + 1, 5, True, 1)
for s in (-1, 1): bud(cx - 72, cz + s * 13, G + 9, 4.5, 8); gate(cx - 72, cz + s * 13, G + 1, "x", 5)
bud(cx - 72, cz, G + 9, 5.5, 11)
gate(cx - 72, cz, G + 1, "x", 5)
a.box(cx - 80, G + 1, cz - 1, cx - 77, G + 1, cz + 1, T)
a.box(cx - 68, G + 1, cz - 4, cx - 48, G + 1, cz + 4, M); a.box(cx - 69, G + 1, cz - 1, cx - 69, G + 1, cz + 1, T)
for s in (-5, 5): a.box(cx - 67, G + 2, cz + s, cx - 49, G + 2, cz + s, T)
for s in (-1, 1):  # two libraries and two ponds in the outer court
    x, z = cx - 58, cz + s * 30
    a.box(x - 7, G + 1, z - 4, x + 7, G + 2, z + 4, T); a.room(x - 5, G + 3, z - 3, x + 5, G + 7, z + 3, T); a.gable(x - 5, G + 8, z - 3, x + 5, z + 3, M, T); a.box(x - 5, G + 3, z - 1, x + 5, G + 5, z + 1, "air")
    steps(x + 8, z, G, G + 2, 1, 0, 1); steps(x - 8, z, G, G + 2, -1, 0, 1)
# ---- first, second and third terrace
a.box(cx - 46, G + 1, cz - 40, cx + 46, G + 3, cz + 40, T); a.walls(cx - 47, G + 3, cz - 41, cx + 47, G + 3, cz + 41, C)
gallery(44, 38, G + 3, 6, True, 2)
for s in (-1, 1): steps(cx + s * 47, cz, G, G + 3, s, 0); steps(cx, cz + s * 41, G, G + 3, 0, s)
a.box(cx - 30, G + 4, cz - 26, cx + 30, G + 9, cz + 26, T); a.walls(cx - 31, G + 9, cz - 27, cx + 31, G + 9, cz + 27, C); a.walls(cx - 31, G + 6, cz - 27, cx + 31, G + 6, cz + 27, C)
gallery(28, 24, G + 9, 5, True, 3)
for s in (-1, 1): steps(cx + s * 31, cz, G + 3, G + 9, s, 0); steps(cx, cz + s * 27, G + 3, G + 9, 0, s)
for sx in (-1, 1):
    for sz in (-1, 1): bud(cx + sx * 26, cz + sz * 22, G + 16, 3.6, 9)
for k in range(11): a.box(cx - 19 + k // 3, G + 10 + k, cz - 19 + k // 3, cx + 19 - k // 3, G + 10 + k, cz + 19 - k // 3, C if k % 4 == 3 else T)
P = G + 20
for s in (-1, 1): a.box(cx + s * 20, G + 10, cz - 3, cx + s * 30, G + 24, cz + 3, "air"); a.box(cx - 3, G + 10, cz + s * 20, cx + 3, G + 24, cz + s * 26, "air")  # the steep stairs come down through the third gallery
for s in (-1, 1): steps(cx + s * 17, cz, G + 9, P, s, 0, 2); steps(cx, cz + s * 17, G + 9, P, 0, s, 2)
gallery(14, 14, P, 5, True, 4, 4)
for sx in (-1, 1):
    for sz in (-1, 1): bud(cx + sx * 12, cz + sz * 12, P + 6, 4.6, 17)
a.box(cx - 5, P + 1, cz - 5, cx + 5, P + 12, cz + 5, T)
bud(cx, cz, P + 9, 7.6, 29)
a.box(cx - 3, P + 1, cz - 3, cx + 3, P + 7, cz + 3, "air"); a.arch("x", cx - 6, 13, cz, P + 1, 1, rise=3); a.arch("z", cz - 6, 13, cx, P + 1, 1, rise=3)
for s in (-1, 1): a.box(cx + s * 9 - 1, P + 1, cz - 1, cx + s * 9 + 1, P + 4, cz + 1, "air"); a.box(cx - 1, P + 1, cz + s * 9 - 1, cx + 1, P + 4, cz + s * 9 + 1, "air")
a.box(cx - 1, P + 1, cz - 1, cx + 1, P + 1, cz + 1, C); a.box(cx, P + 2, cz, cx, P + 2, cz, "torch")
for s in (-1, 1):  # doors from the third gallery to the foot of the pyramid
    for q in (-1, 1): a.box(cx + s * 24, G + 10, cz + q * 12 - 1, cx + s * 24, G + 12, cz + q * 12 + 1, "air")
# ---- time: the north side has fallen in, trees on the walls
north = (slice(None), slice(G + 1, H), slice(0, cz - 28))
a.crumble(G + 9, 3.4, 9, 3, (slice(0, W), slice(G + 2, G + 14), slice(0, 60)))
a.holes(0.05, 5, 2, north)
a.settle((slice(0, W), slice(G + 1, G + 16), slice(0, 62)))
a.rubble([T, M, C], 0.35, G + 1, 4, (cx - 74, cz - 66, cx + 74, cz - 41), 3)
a.swap(T, M, 0.36, 7, 1); a.swap(T, "stone", 0.05, 4, 6)
a.grow(0.08, 5, (slice(None), slice(G + 1, G + 40), slice(None)), ("moss_block",), ("fern", "tall_grass", "orchid"))
a.vines(0.05, 3, 8, (slice(None), slice(G + 2, H - 10), slice(None)))
for k, (x, z, y) in enumerate(((cx - 40, cz - 63, G + 8), (cx + 22, cz - 64, G + 8), (cx + 71, cz - 30, G + 8), (cx - 20, cz - 36, G + 11))):  # strangler figs
    for b in range(9):
        t = b * 0.7; q = 2 + b % 3
        a.line((x + math.cos(t), y, z + math.sin(t)), (x + math.cos(t) * q * 1.4, G + 1, z + math.sin(t) * q * 1.4), "birch_log")
    a.tree(x, y, z, 2.0, "birch_log", "oak_leaves", k)
far = ring(82, 74) > 15
land = (ring(82, 74) <= -1.6) | (ring(82, 74) + (n2_ - 0.5) * 1.5 >= 14.6)
a.v[:, G][land & (a.v[:, G] == 0)] = np.where(n1 > 0.63, V("coarse_dirt"), V("jungle_grass"))[land & (a.v[:, G] == 0)]
rim = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + n2_ * 8 < 7
a.v[:, G][rim & (a.v[:, G] > 1) & ~((np.abs(Z - cz) < 6) & (X < 30))] = 0
free = (a.v[:, G + 1] < 1) & (a.v[:, G] > 1) & land
a.v[:, G + 1][free & (r.random((W, D)) < 0.2)] = V("tall_grass"); a.v[:, G + 1][free & (r.random((W, D)) < 0.05)] = V("big_fern")
for k in range(70):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if land[x, z] and a.v[x - 3:x + 4, G + 1:G + 9, z - 3:z + 4].max() < 2 or (land[x, z] and far[x, z]): a.tree(x, G + 1, z, 0.9 + r.random() * 0.7, seed=k) if k % 3 else a.palm(x, G + 1, z, 9 + k % 5, k)
p.chest(a, cx + 2, P + 1, cz + 2, "ancient", "vault")
p.chest(a, cx - 60, G + 3, cz + 32, "ancient", "chest")
p.chest(a, cx + 30, G + 4, cz + 32, "ruin_common", "crate")
p.pad(128, 50, flags="keep_plants")
