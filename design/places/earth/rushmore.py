"""Four faces in a granite mountain. Tunnels behind them, a terrace of broken flags below, a visitor hall gone dark."""
from kit import *

p = Place("earth_four_faces", "The Four Faces", "earth", lat=43.8791, lon=-103.4591, shift=(20, -70), r=112, kind="ruin",
          text="Rain has worn the noses. They still look the same way they always did.")
W, D, H, G = 190, 180, 98, 6
a = p.piece("mountain", W, H, D, sit="ground", y=-G, base="stone")
a.either = True
V = p.num
r = rng("rush")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
Y = np.arange(H)[None, :, None] + 0.0
n1, n2_, n3 = noise2(W, D, 34, "r1"), noise2(W, D, 11, "r2"), noise2(W, D, 4, "r3")
F = G + 1
cx, cz = 95, 52                               # the mountain; the faces look south
# ---- the mountain: a broad ridge, steep in front, cracked into columns
u = (X - cx) / (84 + n1 * 12); v = (Z - cz) / (42 + n2_ * 8)
hh = 74 * np.clip(1 - np.abs(u) ** 2.3, 0, 1) ** 0.75 * np.clip(1 - np.abs(v) ** 2.6, 0, 1) ** 0.6
hh = hh * (0.84 + 0.3 * n1) + (n2_ - 0.5) * 12 * (hh > 6) + (np.floor(n3 * 3) - 1) * 1.5 * (hh > 10)
front = Z > cz + 20
hh = np.where(front & (np.abs(X - cx) < 50) & (Z > cz + 34), np.minimum(hh, 30 - (Z - cz - 34) * 1.7 + n2_ * 8), hh)
hh = np.clip(hh, 0, H - G - 4)
top = (G + hh).astype(int)
YI = np.arange(H)[None, :, None]
rock = (YI > G) & (YI <= top[:, None, :])
a.v[rock] = V("stone")
yard = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 20 > 5
flat = yard & (hh < 1)
a.v[:, G][yard] = V("grass_block")
# ---- the faces, carved out of the front: each is a set of rounded shapes
fz = cz + 26                                  # the plane of the cheeks


def blob(x, y, z, rx, ry, rz, name="limestone", cut=False):
    x0, x1, y0, y1, z0, z1 = int(x - rx - 1), int(x + rx + 2), int(y - ry - 1), int(y + ry + 2), int(z - rz - 1), int(z + rz + 2)
    gx, gy, gz = np.ogrid[x0:x1, y0:y1, z0:z1]
    m = ((gx - x) / rx) ** 2 + ((gy - y) / ry) ** 2 + ((gz - z) / rz) ** 2 <= 1
    part = a.v[x0:x1, y0:y1, z0:z1]; part[m] = 1 if cut else V(name)


def face(x, y, z, s, hair, beard=0, mou=0, glass=False, part=0, turn=0):
    """x, y: the bridge of the nose; s: size; turn: how far the nose looks aside."""
    b = lambda dx, dy, dz, rx, ry, rz, n="limestone", cut=False: blob(x + dx * s + turn * dz * s * 0.35, y + dy * s, z + dz * s, max(0.8, rx * s), max(0.8, ry * s), max(0.8, rz * s), n, cut)
    b(0, 0.4, -5, 9.8, 14.6, 10, hair)                                          # hair and skull
    b(0, -1, -1, 8.6, 13.4, 8.4); b(0, 8, 0, 8.2, 6, 7)                       # face, forehead
    b(0, -11.6, 2, 4.6, 3, 5.2)                                              # chin
    for q in (-1, 1):
        b(q * 4.1, 0.2, 7.2, 2.7, 1.9, 2.6, cut=True)                        # eye sockets
        b(q * 4.0, 0, 5.4, 1.9, 1.3, 1.5); b(q * 4.0, 0.1, 6.7, 0.9, 0.9, 0.7, "stone")
        b(q * 4.1, 2.6, 6.8, 3.4, 1.0, 1.9)                                  # brow
        b(q * 5.0, -4.4, 4.6, 2.9, 2.6, 3); b(q * 8.8, -1, -1, 1.2, 3.2, 2)   # cheeks, ears
    b(0, -1.2, 8, 1.3, 4.2, 2.4); b(0, -4.2, 8.8, 2.3, 1.5, 2.4)               # nose
    b(0, -7.7, 7.4, 3.5, 0.6, 1.5, "old_concrete"); b(0, -9, 6.4, 3, 1, 1.7)      # mouth, lower lip
    if hair and part: b(part * 3, 12, 0, 8, 4.2, 8, hair)
    if mou: b(0, -6.4, 8.2, 4.4, 1.5, 1.7, "old_concrete")
    if beard: b(0, -13, 2.6, 6, 4.8, 5.2, "old_concrete"); b(-6, -8.6, 1.6, 2.4, 6, 4, "old_concrete"); b(6, -8.6, 1.6, 2.4, 6, 4, "old_concrete")
    if glass:
        for q in (-1, 1):
            for t in range(24):
                an = t * math.pi / 12; gx, gy = round(x + (q * 4.1 + math.cos(an) * 2.9) * s), round(y + (0.2 + math.sin(an) * 2.5) * s); a.box(gx, gy, round(z + 7.4 * s), gx, gy, round(z + 7.9 * s), "stone")


# a hollow behind each so that the heads stand free of the rock
for x, y, q in ((cx - 41, G + 53, 1.12), (cx - 14, G + 51, 1.05), (cx + 11, G + 47, 0.98), (cx + 37, G + 49, 1.1)):
    x0, x1 = int(x - 13 * q), int(x + 13 * q)
    gx, gy, gz = np.ogrid[0:W, 0:H, 0:D]
    a.v[(gx > x0 - 3) & (gx < x1 + 3) & (gz > fz - 6) & (gy > y - 13 * q - np.clip(gz - fz, 0, 40) * 0.9 + np.abs(gx - x) * 0.25) & (a.v > 1)] = 1
face(cx - 41, G + 53, fz + 1, 1.12, "old_concrete", part=-0.6, turn=0.35)
face(cx - 14, G + 51, fz - 1, 1.05, "old_concrete", part=0.8, turn=0.1)
face(cx + 11, G + 47, fz - 5, 0.98, "old_concrete", mou=1, glass=True, part=0.4, turn=-0.15)
face(cx + 37, G + 49, fz - 1, 1.1, "old_concrete", beard=1, part=0.5, turn=-0.4)
# collars and coat of the first, only begun
blob(cx - 41, G + 32, fz + 2, 13, 8, 7, "limestone"); blob(cx - 41, G + 33, fz + 8, 1.6, 6, 2, "old_concrete")
# ---- slope of broken stone under them
m = (Z > cz + 30) & (Z < cz + 62) & (np.abs(X - cx) < 58)
scree = np.clip((cz + 62 - Z) * 0.62 * np.clip(1 - np.abs(X - cx) / 60, 0, 1) ** 0.5 + (n3 - 0.5) * 6 + (n2_ - 0.5) * 6, 0, 30)
for y in range(F, G + 30):
    q = m & (scree > y - G) & (a.v[:, y] < 2); a.v[:, y][q] = np.where(n3 > 0.6, V("limestone"), np.where(n3 > 0.35, V("stone"), V("gravel")))[q]
# ---- moss, pines on ledges and around
surf = np.zeros((W, D), int); solid = a.v > 1
surf = H - 1 - np.argmax(solid[:, ::-1], axis=1)
wood = (n2_ > 0.56) & (hh > 3) & (np.abs(Z - cz) < 34) & ~((Z > cz + 12) & (np.abs(X - cx) < 62))
for x, z in zip(*np.nonzero(wood)): a.v[x, surf[x, z], z] = V("moss_block" if n3[x, z] > 0.5 else "grass_block")
hall0 = (np.abs(X - cx) < 34) & (Z > 112)
for k in range(420):
    x, z = int(r.integers(6, W - 6)), int(r.integers(6, D - 6)); y = surf[x, z]
    if hall0[x, z] or not yard[x, z] or a.v[x, y, z] not in (V("grass_block"), V("moss_block")) or y > H - 16: continue
    if a.v[x - 1:x + 2, y + 1:y + 9, z - 1:z + 2].max() > 1 or r.random() < 0.35: continue
    h = int(r.integers(8, 14)); a.box(x, y + 1, z, x, y + h - 1, z, "spruce_log")
    for q in range(h - 1): a.cyl(x, y + 3 + q, z, max(0.4, (h - q) * 0.3 * (0.75 if q % 2 else 1.1)), y + 3 + q, "spruce_leaves") if y + 3 + q < H else None
    a.box(x, y + 1, z, x, y + h - 1, z, "spruce_log")
# ---- the avenue of flags, the terrace, the hall
P, B, C = "granite_bricks", "stone_bricks", "old_concrete"
a.box(cx - 9, G, 128, cx + 9, G, D - 1, "polished_granite"); a.box(cx - 26, G, 112, cx + 26, G, 130, "polished_granite")
a.box(cx - 26, G, 112, cx + 26, G, 112, B)
for x in (cx - 9, cx + 9):
    for z in range(133, 178, 8):
        h = int(r.choice([9, 9, 6, 3])); a.box(x - 1, F, z - 1, x + 1, F + h - 1, z + 1, P); a.box(x, F + h, z, x, F + h, z, B)
        if h > 6: a.box(x + (2 if x < cx else -2), F + 7, z, x + (3 if x < cx else -3), F + 7, z, "metal_grate"); a.box(x + (3 if x < cx else -3), F + 4, z, x + (3 if x < cx else -3), F + 6, z, r.choice(["red_wool", "blue_wool", "wool", "orange_wool"])) if r.random() < 0.75 else None
a.walls(cx - 27, F, 110, cx + 27, F, 131, B); a.box(cx - 8, F, 131, cx + 8, F, 131, "air")
hx, hz = cx - 27, 132
for s in (-1, 1):
    x0, x1 = (cx - 34, cx - 13) if s < 0 else (cx + 13, cx + 34)
    a.room(x0, F, 140, x1, F + 6, 160, P, "polished_granite", C); d = x1 if s < 0 else x0
    for z in range(143, 158, 4): a.box(d, F + 1, z, d, F + 4, z + 1, "glass")
    a.box(d, F, 149, d, F + 3, 151, "air"); a.box(x0 + 3, F + 6, 144, x0 + 6, F + 6, 147, "air")
    for z in (144, 156): a.box((x0 + x1) // 2 - 4, F, z, (x0 + x1) // 2 + 4, F, z, "oak_planks")
    a.box((x0 + x1) // 2, F + 5, 150, (x0 + x1) // 2, F + 5, 150, "lamp")
a.crumble(F + 5, 4, 5, 8, (slice(cx + 13, cx + 36), slice(F, F + 9), slice(139, 162))); a.settle((slice(cx + 13, cx + 36), slice(F, F + 9), slice(139, 162)))
a.rubble([P, C, "gravel"], 0.3, F, 9, (cx + 14, 141, cx + 33, 159), 3)
p.chest(a, cx - 30, F, 157, "ruin_common", "crate")
# ---- the hidden hall: a tunnel from the terrace's east end, stairs up through the rock, a room behind the second face
ty = F
sx = cx + 48
a.box(sx - 2, G, 100, sx + 2, G, 116, "gravel"); a.box(cx + 26, G, 113, sx + 2, G, 116, "gravel")
a.box(sx - 3, F, 80, sx + 3, F + 5, 104, "granite")
a.box(sx - 1, F, 60, sx + 1, F + 3, 106, "air"); a.walls(sx - 2, F, 104, sx + 2, F + 4, 104, "oak_log"); a.box(sx - 1, F, 104, sx + 1, F + 3, 104, "air")
for z in range(66, 104, 9):
    a.box(sx - 2, F, z, sx - 2, F + 4, z, "oak_log"); a.box(sx + 2, F, z, sx + 2, F + 4, z, "oak_log"); a.box(sx - 2, F + 4, z, sx + 2, F + 4, z, "oak_log"); a.box(sx - 1, F + 3, z, sx - 1, F + 3, z, "lantern")
rows = 40                                     # the long stair climbs west behind the faces
sz = 56
a.box(sx - 2, F, sz - 2, sx + 2, F + 4, 62, "air"); a.box(sx - 2, G, sz - 2, sx + 2, G, 62, "polished_granite")
for k in range(rows):
    x = sx - 3 - k; y = F + k
    if y > G + 34: y = G + 35
    a.box(x, y, sz - 1, x, y, sz + 1, "polished_granite"); a.box(x, y + 1, sz - 1, x, y + 4, sz + 1, "air"); a.box(x, y - 1, sz - 2, x, y - 1, sz + 2, "granite")
    if k % 8 == 4: a.box(x, y + 3, sz - 1, x, y + 3, sz - 1, "lantern")
ry = G + 35; rx = cx - 14
a.room(rx - 9, ry + 1, sz - 9, rx + 14, ry + 9, sz + 5, "polished_granite", "polished_granite", "polished_granite")
a.box(rx + 14, ry + 1, sz - 1, rx + 14, ry + 4, sz + 1, "air"); a.box(rx + 13, ry + 1, sz - 1, rx + 20, ry + 4, sz + 1, "air"); a.box(rx + 13, ry, sz - 1, rx + 20, ry, sz + 1, "polished_granite")
for x in range(rx - 6, rx + 12, 4): a.box(x, ry + 1, sz - 8, x + 1, ry + 3, sz - 8, "bookshelf"); a.box(x, ry + 6, sz - 8, x, ry + 6, sz - 8, "lamp")
a.box(rx - 1, ry + 1, sz - 3, rx + 3, ry + 1, sz - 1, "stone_bricks")
# from the hall a passage and a last stair to a lookout on top of the ridge
a.box(rx - 13, ry + 1, sz - 1, rx - 9, ry + 4, sz + 1, "air"); a.box(rx - 13, ry, sz - 1, rx - 9, ry, sz + 1, "polished_granite")
a.cyl(rx - 16, ry, sz, 5, H - 3, "granite"); 
lt = int(top[rx - 20:rx - 12, sz - 4:sz + 5].max()) + 1
a.spiral(rx - 16, sz, ry, lt, "polished_granite", 2, "granite"); a.box(rx - 14, ry + 1, sz - 1, rx - 12, ry + 3, sz + 1, "air")
a.v[rx - 22:rx - 10, lt + 1:, sz - 6:sz + 7] = 1
a.cyl(rx - 16, lt, sz, 5, lt, "granite", inner=3.4); a.cyl(rx - 16, lt + 1, sz, 5, lt + 1, "stone_bricks", inner=4.2)
p.chest(a, rx - 7, ry + 1, sz - 7, "ancient", "vault"); p.chest(a, sx + 1, F, 60, "city", "chest")
q = r.random((W, D)); f = flat & (a.v[:, F] < 2) & (a.v[:, G] == V("grass_block"))
a.v[:, F][f & (q < 0.14)] = V("tall_grass"); a.v[:, F][f & (q < 0.02)] = V("wildflower"); a.v[:, F][f & (q > 0.985)] = V("fern")
a.swap("stone", "granite", 0.2, 12, 1, rough=0.0); a.swap("stone", "cobblestone", 0.1, 5, 2, rough=0.0); a.swap("limestone", "old_concrete", 0.14, 5, 8, rough=0.05); a.swap("polished_granite", "granite", 0.12, 4, 3, (slice(None), slice(G, F), slice(108, None)))
a.sweep(G)
p.pad(100, 50, flags="keep_plants")
