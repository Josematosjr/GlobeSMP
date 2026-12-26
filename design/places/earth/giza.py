"""Giza: the Great Pyramid at full size with its inner passages, a smaller neighbour still wearing its smooth cap,
three queens' pyramids, a field of tombs and the Sphinx, all half swallowed by sand."""
from kit import *

p = Place("earth_giza", "Pyramids of Giza", "earth", lat=29.9792, lon=31.1342, r=232, kind="ruin", loot="ancient",
          text="Forty-five centuries old, and still the tallest thing for a week's walk in any direction.")
W, D, H = 460, 440, 150
G = 8
a = p.piece("plateau", W, H, D, sit="ground", y=-G, base="sand")
r = rng("giza")
X, Z = np.arange(W)[:, None], np.arange(D)[None, :]
lime, worn = p.num("limestone_block"), p.num("worn_limestone")


def pyramid(cx, cz, half, tall, seed, cap=0.0, chip=2.2):
    """Stepped courses of two blocks, corners and edges chipped by weather."""
    n = noise2(W, D, 6, ("chip", seed)) * chip + noise2(W, D, 23, ("chip2", seed)) * chip * 0.8
    d = np.maximum(np.abs(X - cx), np.abs(Z - cz)) + 0.0
    corner = np.minimum(np.abs(X - cx), np.abs(Z - cz)) / np.maximum(d, 1)
    top = (half - d) / half * tall
    rough = top - np.maximum(0, n - 0.9) - np.where(corner > 0.93, 2.5, 0)
    course = np.floor(rough / 2) * 2
    smooth = np.floor(top + 0.6)
    fringe = noise2(W, D, 15, ("fr", seed)) * 9
    h = np.where(top > tall * (1 - cap) + fringe - 4, smooth, course)
    m = h >= 0
    ys = np.arange(H - G)
    body = (ys[None, :, None] <= h[:, None, :]) & m[:, None, :]
    v = a.v[:, G:, :]
    band = rng("band", seed).random((H - G) // 2 + 1)[ys // 2][None, :, None]  # courses came from different quarries
    mix = noise3(W, H - G, D, 7, ("tone", seed)) * 0.4 + rng("t", seed).random((W, H - G, D)) * 0.35 + band * 0.4 > 0.64
    v[body] = np.where(mix, worn, lime)[body]
    if cap:
        shell = body & (ys[None, :, None] > (tall * (1 - cap) + fringe - 4)[:, None, :])
        v[shell] = p.num("plaster_cream")
    return h


gx, gz = 150, 160
pyramid(gx, gz, 115, 139, 1)
pyramid(335, 300, 78, 94, 2, cap=0.26)
for k, (cx, cz, s, t) in enumerate([(300, 92, 20, 17), (300, 140, 19, 21), (301, 188, 21, 12)]): pyramid(cx, cz, s, t, 10 + k, chip=4.0)

# ---- inside the Great Pyramid: down from the north face, up the gallery, to the king's chamber
door_z = gz - 104
y = G + 12
a.box(gx - 3, G + 1, door_z - 14, gx + 3, y - 1, door_z - 2, "worn_limestone")
for k in range(0, 34):  # entrance passage going south and down a little
    a.box(gx - 1, y - k // 3, door_z - 14 + k, gx + 1, y + 2 - k // 3, door_z - 14 + k, "air")
a.box(gx - 3, y - 1, door_z - 10, gx + 3, y + 4, door_z - 8, "worn_limestone")  # stone frame
a.box(gx - 1, y - 1, door_z - 14, gx + 1, y + 2, door_z - 2, "air")
z0, y0 = door_z + 19, y - 11
a.box(gx - 2, y0, z0, gx + 2, y0 + 3, z0 + 6, "air")
k = 0
z1, y1 = z0 + 6, y0
while z1 < gz - 30:  # low climbing passage: one up for every two along
    a.box(gx, y1, z1, gx + 1, y1 + 2, z1, "air"); z1 += 1
    if z1 % 2: y1 += 1
gal = z1
while z1 < gz + 8:  # the Grand Gallery, narrowing upwards in seven steps
    for s in range(7): a.box(gx - (4 - s // 2) + 1, y1 + s * 2, z1, gx + (4 - s // 2), y1 + s * 2 + 1, z1, "air")
    if (z1 - gal) % 8 == 3: a[gx - 3, y1 + 1, z1] = "torch"; a[gx - 3, y1, z1] = "limestone_block"
    z1 += 1
    if z1 % 2: y1 += 1
a.box(gx, y1, z1, gx + 1, y1 + 2, z1 + 5, "air")
kz = z1 + 6
a.box(gx - 8, y1 - 1, kz - 1, gx + 9, y1 + 9, kz + 10, "grey_ashlar")
a.box(gx - 7, y1, kz, gx + 8, y1 + 6, kz + 9, "air")
a.box(gx, y1, kz - 1, gx + 1, y1 + 2, kz - 1, "air")
a.box(gx - 5, y1, kz + 3, gx - 1, y1 + 1, kz + 5, "dark_concrete"); a.box(gx - 4, y1 + 1, kz + 4, gx - 2, y1 + 1, kz + 4, "air")
for q in (gx - 6, gx + 7):
    for w in (kz + 1, kz + 8): a.box(q, y1, w, q, y1, w, "worn_limestone"); a[q, y1 + 1, w] = "torch"
a.box(gx + 5, y1, kz + 4, gx + 5, y1, kz + 5, "gold_block")
p.chest(a, gx + 7, y1, kz + 5, "ancient", "vault")
for s in range(4): a.box(gx - 6, y1 + 11 + s * 4, kz + 1, gx + 7, y1 + 12 + s * 4, kz + 8, "air")  # relieving chambers
# queen's chamber, straight on from the foot of the gallery
qy = y1 - (z1 - gal) // 2
a.box(gx, qy, gal, gx + 1, qy + 2, gz - 4, "air")
a.box(gx - 5, qy, gz - 4, gx + 6, qy + 5, gz + 5, "air")
p.chest(a, gx - 4, qy, gz + 4, "ancient", "chest")

# ---- the Sphinx: lion body, paws, headdress
s = Piece(p, "sphinx", 78, 26, 26, None, "ground", 0, None, None)
sand_s, stripe = "worn_limestone", "limestone_block"
s.dome(24, 1, 13, 22, sand_s, ry=11)  # haunch and back
s.box(14, 1, 5, 56, 9, 20, sand_s)
s.box(16, 10, 7, 52, 11, 18, sand_s)
s.box(6, 1, 3, 22, 6, 8, sand_s); s.box(6, 1, 17, 22, 6, 22, sand_s)
s.box(56, 1, 3, 76, 4, 7, stripe); s.box(56, 1, 18, 76, 4, 22, stripe)  # paws
s.box(74, 1, 3, 77, 3, 7, sand_s); s.box(74, 1, 18, 77, 3, 22, sand_s)
s.box(50, 9, 8, 60, 14, 17, sand_s)  # chest and neck
s.box(52, 13, 5, 60, 22, 20, stripe)  # headdress
s.box(53, 22, 7, 61, 23, 18, stripe)
s.box(50, 8, 4, 54, 16, 6, stripe); s.box(50, 8, 19, 54, 16, 21, stripe)
s.box(57, 12, 8, 64, 21, 17, sand_s)  # face
s.box(64, 18, 9, 64, 18, 10, "dark_concrete"); s.box(64, 18, 15, 64, 18, 16, "dark_concrete")
s.box(65, 16, 12, 65, 16, 13, sand_s)  # what is left of the nose
s.box(64, 14, 10, 64, 14, 15, "worn_travertine")
for yy in range(8, 23, 2): s.v[50:61, yy][s.v[50:61, yy] == p.num(stripe)] = p.num("worn_limestone")
s.box(59, 1, 11, 60, 7, 14, "temple_carving")  # stele between the paws
for yy in range(1, 12, 3): s.v[10:56, yy][s.v[10:56, yy] == p.num(sand_s)] = p.num("limestone_block")
s.crumble(24, 1.0, 5, 3)
s.holes(0.03, 4, 5, names=[sand_s, stripe])
a.paste(s, 350, G, 96)

# ---- tombs, a causeway, a small temple
for k in range(26):
    x, z = 292 + (k % 5) * 17 + int(r.integers(0, 4)), 16 + (k // 5) * 13
    w, d, h = int(r.integers(9, 14)), int(r.integers(6, 9)), int(r.integers(2, 6))
    if k in (7, 13, 18, 22) or z > 76: continue
    a.box(x, G + 1, z, x + w, G + h, z + d, "worn_limestone")
    a.box(x + 1, G + h, z + 1, x + w - 1, G + h, z + d - 1, "limestone_block" if k % 3 else "sand")
    if k % 3 == 0: a.box(x + 2, G + 1, z + 2, x + w - 2, G + h - 1, z + d - 2, "air"); a.box(x + 4, G + 1, z, x + 5, G + 2, z + 1, "air")
p.chest(a, 292 + 3, G + 1, 20, "ruin_common", "crate")
a.box(293, G + 1, 18, 299, G + 3, 24, "worn_limestone"); a.box(294, G + 1, 19, 298, G + 2, 23, "air"); a.box(296, G + 1, 18, 296, G + 2, 18, "air")
p.chests.pop(); p.chest(a, 298, G + 1, 23, "ruin_common", "crate")
for k in range(80):  # causeway from the second pyramid to the Sphinx
    x, z = 338 + k // 3, 222 - k
    a.box(x, G, z, x + 5, G, z, "worn_limestone")
    if k % 9 < 6: a.box(x - 1, G + 1, z, x - 1, G + 1 + (k * 7) % 3, z, "limestone_block"); a.box(x + 6, G + 1, z, x + 6, G + 1 + (k * 5) % 3, z, "limestone_block")
for x in range(362, 392, 5):
    for z in range(134, 160, 6):
        h = int(r.integers(3, 9)); a.box(x, G + 1, z, x + 1, G + h, z + 1, "worn_limestone")
        if h == 8 and x < 385: a.box(x, G + 9, z, x + 6, G + 9, z + 1, "limestone_block")
a.box(358, G, 130, 394, G, 163, "limestone_block")

# ---- fallen blocks at the foot, drifts of sand against every wall
for k in range(420):
    t = r.random() * 6.283
    q = 118 + r.random() ** 2 * 26
    x, z = int(gx + np.clip(math.cos(t) * 1.5, -1, 1) * q), int(gz + np.clip(math.sin(t) * 1.5, -1, 1) * q)
    if 0 < x < W - 4 and 0 < z < D - 4: a.box(x, G + 1, z, x + int(r.integers(0, 3)), G + 1 + int(r.random() < 0.3), z + int(r.integers(0, 2)), "limestone_block" if k % 2 else "worn_limestone")
sand = noise2(W, D, 28, "dune") * 9 + noise2(W, D, 9, "dune2") * 2 - 5
tombs = np.zeros((W, D), bool); tombs[284:384, :92] = True  # only a thin drift here, so the doors stay open
solid = (a.v[:, G + 1] > 1)
grow = solid.copy()
for k in range(1, 9):
    g = grow.copy()
    g[2:] |= grow[:-2]; g[:-2] |= grow[2:]; g[:, 2:] |= grow[:, :-2]; g[:, :-2] |= grow[:, 2:]
    ring = g & ~grow
    for yy in range(1, 9):
        m = ring & (sand + 5 - k >= yy) & (a.v[:, G + yy] == 0) & ~(tombs & (yy > 1))
        a.v[:, G + yy][m] = p.num("sand")
    grow = g
a.flight(gx, G + 11, door_z - 15, 0, -1, 11, "worn_limestone", wide=2, up=-1, under=G + 1)  # up to the door
a.turf(G, 238, "sand", plants=("dead_bush",), share=0.004)
for k in range(9): a.palm(int(r.integers(396, 446)), G + 1, int(r.integers(175, 235)), 7 + k % 4, k)
a.box(408, G, 190, 432, G, 214, "sand")
p.pad(238, 80)
