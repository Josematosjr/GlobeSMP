"""A fishing village under a wall of rock in the far north: red cabins on stilts, racks of drying cod, a white church, a lighthouse on its skerry."""
from town import *

p = Place("earth_north_village", "Skarvoy Fishing Village", "earth", lat=67.93, lon=13.09, shift=(-14, -26), r=122, kind="settlement", loot="settlement", lights=30,
          text="Red cabins on stilts, fish still hung out to dry. In winter the lamps burn all day.")
W, D, H, G = 236, 214, 104, 14          # sea level is layer G - 1
a = p.piece("village", W, H, D, sit="sea", y=-G, base="stone")
a.either = True
V = p.num
r = rng("lof")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3_ = noise2(W, D, 30, "l1"), noise2(W, D, 9, "l2"), noise2(W, D, 4, "l3")
cx, cz = 118, 128          # middle of the bay
# ---- land: a shelf around a bay that opens to the south, a wall of peaks behind it
shore = np.hypot((X - cx) / 1.25, Z - cz) - 34 - (n2_ - 0.5) * 9 - (n1 - 0.5) * 10
south = Z - (150 + 12 * np.sin(X / 17.0) + (n1 - 0.5) * 24 - np.abs(X - cx) * 0.05)
sea = np.minimum(shore, -south)           # above 0: land, by how much
land = np.where(sea > 0, G + np.minimum(2 + sea * 0.10, 5) + (n2_ - 0.5) * 2.4, G - 3 + np.maximum(sea * 0.28, -9) + (n3_ - 0.5) * 1.5)
peak = np.zeros((W, D))
for x, z, h, w in ((52, 40, 58, 33), (88, 26, 40, 26), (124, 30, 70, 38), (160, 38, 47, 27), (190, 52, 60, 30), (30, 74, 26, 20)):
    q = np.hypot((X - x) * (1 + 0.12 * np.sin(z)), Z - z) / w + (n2_ - 0.5) * 0.34 + (n1 - 0.5) * 0.3
    peak = np.maximum(peak, h * np.clip(1.06 - q, 0, 1) ** 1.35)
peak += np.where(peak > 3, (n3_ - 0.5) * 5, 0)
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 26 + (n2_ - 0.5) * 8
g = np.where(sea > 0, land + peak * np.clip(edge / 16, 0, 1) * np.clip(sea / 22, 0, 1), land)
# the skerry with the lighthouse
sk = np.hypot((X - 186) / 1.3, Z - 176) + (n2_ - 0.5) * 7
g = np.where(sk < 17, np.maximum(g, G + 6 - sk * 0.42 + (n3_ - 0.5) * 2), g)
g = np.clip(np.round(g), 1, H - 14).astype(int)
g = np.where((edge < 30) & (g > G + 2) & (sk > 17), np.maximum(G + 2, np.minimum(g, G + 2 + (edge - 5) * 0.9)), g).astype(int)  # down to the open land at the rim
mine = edge > 4
yy = np.arange(H)[None, :, None]
a.v[np.broadcast_to(mine[:, None, :] & (yy <= g[:, None, :]), a.v.shape)] = V("stone")
a.v[np.broadcast_to(mine[:, None, :] & (yy > g[:, None, :]) & (yy < G), a.v.shape)] = V("water")
a.v[np.broadcast_to(mine[:, None, :] & (yy > g[:, None, :]) & (yy >= G) & (yy < G + 50), a.v.shape)] = 1
gy = lambda x, z: int(g[min(W - 1, max(0, int(x))), min(D - 1, max(0, int(z)))])
steep = np.zeros((W, D))
for ax in (0, 1): steep = np.maximum(steep, np.abs(np.gradient(g.astype(float), axis=ax)))
xs, zs = np.nonzero(mine)
for x, z in zip(xs, zs):
    y = g[x, z]
    if y < G - 1: n = "gravel" if n2_[x, z] > 0.55 else "sand"
    elif y < G + 1: n = "gravel" if n3_[x, z] > 0.5 else "sand"
    elif y > G + 40 + n2_[x, z] * 16 and steep[x, z] < 4: n = "snow_block"
    elif steep[x, z] < 1.6 or (steep[x, z] < 2.6 and n3_[x, z] > 0.5): n = "cold_grass"
    elif n2_[x, z] > 0.62: n = "mossy_stone"
    else: n = "granite" if n1[x, z] > 0.6 else "stone"
    a.v[x, y, z] = V(n)
    if n == "cold_grass": a.v[x, y - 1, z] = V("dirt")
taken = (g < G) | (g > G + 9) | (edge < 8)
# ---- a gravel road around the bay
road = mine & (shore > 9) & (shore < 12.4) & (south < -9) & (g < G + 8)
a.v[np.nonzero(road)[0], g[road], np.nonzero(road)[1]] = V("gravel"); taken |= road


def pile(x0, z0, x1, z1, top, every=4, name="dark_beam"):
    """Posts from a deck down to the ground or sea floor."""
    for x in list(range(x0, x1, every)) + [x1]:
        for z in list(range(z0, z1, every)) + [z1]: a.box(x, min(gy(x, z), top), z, x, top - 1, z, name)


def deck(x0, z0, x1, z1, y, name="spruce_planks"):
    a.box(x0, y, z0, x1, y, z1, name); a.box(x0, y + 1, z0, x1, y + 9, z1, "air"); pile(x0, z0, x1, z1, y); taken[max(0, x0 - 1):x1 + 2, max(0, z0 - 1):z1 + 2] = True


# ---- red cabins on stilts around the bay, all turned to the water
DY = G + 2
cab = 0
for k, deg in enumerate((196, 220, 243, 262, 281, 303, 326, 347)):
    b = math.radians(deg)
    x, z = int(cx + math.cos(b) * 38 * 1.25), int(cz + math.sin(b) * 36)
    side = abs(math.cos(b)) > 0.72
    w, d = ((7, 9), (9, 7), (8, 10), (9, 8))[k % 4]
    if side: w, d = max(w, d) + 1, min(w, d)
    else: w, d = min(w, d), max(w, d) + 1
    x0, z0 = x - w // 2, z - d // 2
    inx, inz = -np.sign(math.cos(b)) if side else 0, 0 if side else 1
    deck(x0 - 2, z0 - 2, x0 + w + 1, z0 + d + 1, DY)
    col = ("painted_red_planks", "painted_red_planks", "red_lacquer", "plaster_ochre", "painted_red_planks", "plaster_white", "painted_red_planks", "red_lacquer")[k]
    door = ("w" if inx < 0 else "e") if side else "s"
    house(a, x0, DY + 1, z0, w, d, 1 + (k % 3 == 1), col, ("roof_slate", "roof_slate", "cold_grass", "roof_slate")[k % 4], seed=k, door=door, lit=0.75, base="spruce_planks", trim="plaster_white", steep=1, chimney=k % 2 == 0)
    # a plank walk back to the road
    for q in range(0, 26):
        px, pz = int(round(x + math.cos(b) * q * 1.25)), int(round(z + math.sin(b) * q))
        if not (x0 - 2 <= px <= x0 + w + 1 and z0 - 2 <= pz <= z0 + d + 1):
            top = gy(px, pz)
            if top >= DY: break
            a.box(px - 1, DY, pz - 1, px + 1, DY, pz + 1, "driftwood"); a.box(px - 1, DY + 1, pz - 1, px + 1, DY + 4, pz + 1, "air")
    # a ladderless landing: steps down to the boats
    sx, sz = (x0 - 3 if inx < 0 else x0 + w + 2, z) if side else (x, z0 + d + 2)
    for s in range(3):
        u, v = (sx + int(inx) * s, sz) if side else (sx, sz + s)
        a.box(u - (0 if side else 1), DY - s, v - (1 if side else 0), u + (0 if side else 1), DY - s, v + (1 if side else 0), "driftwood")
        a.box(u - (0 if side else 1), DY - s + 1, v - (1 if side else 0), u + (0 if side else 1), DY + 4, v + (1 if side else 0), "air")
    a.box(x0 - 2, DY + 1, z0 - 2, x0 - 2, DY + 2, z0 - 2, "dark_beam"); a.box(x0 - 2, DY + 3, z0 - 2, x0 - 2, DY + 3, z0 - 2, "lantern")
    if k == 4: p.chest(a, x0 + 1, DY + 1, z0 + 1, "settlement", "crate")
# ---- the long pier with the fish hall
deck(cx - 3, cz - 16, cx + 3, cz + 26, DY); deck(cx - 3, cz - 44, cx + 3, cz - 16, DY)
deck(cx + 4, cz + 8, cx + 22, cz + 26, DY)
hx, hz = cx + 7, cz + 10
a.room(hx, DY + 1, hz, hx + 13, DY + 6, hz + 13, "painted_red_planks", None, None); a.gable(hx, DY + 7, hz, hx + 13, hz + 13, "roof_slate", "painted_red_planks", "z")
a.walls(hx, DY + 6, hz, hx + 13, DY + 6, hz + 13, "plaster_white"); a.box(hx, DY + 1, hz + 5, hx, DY + 4, hz + 8, "air"); a.box(hx + 13, DY + 1, hz + 5, hx + 13, DY + 4, hz + 8, "air")
for q in (2, 5, 8, 11): a.box(hx + q, DY + 3, hz, hx + q, DY + 4, hz, "cottage_window_lit"); a.box(hx + q, DY + 3, hz + 13, hx + q, DY + 4, hz + 13, "cottage_window_lit")
for q in range(3): a.box(hx + 2, DY + 1, hz + 2 + q * 4, hx + 4, DY + 1, hz + 2 + q * 4, "barrel"); a.box(hx + 9, DY + 1, hz + 2 + q * 4, hx + 11, DY + 1 + q % 2, hz + 2 + q * 4, "crate")
a.box(hx + 6, DY + 6, hz + 3, hx + 6, DY + 6, hz + 3, "lantern"); a.box(hx + 6, DY + 6, hz + 10, hx + 6, DY + 6, hz + 10, "lantern")
p.chest(a, hx + 11, DY + 1, hz + 11, "settlement", "chest")
for z in range(cz - 40, cz + 27, 11): a.box(cx - 3, DY + 1, z, cx - 3, DY + 3, z, "dark_beam"); a.box(cx - 3, DY + 4, z, cx - 3, DY + 4, z, "lantern")
for s in range(3): a.box(cx - 4 - s, DY - s, cz + 2, cx - 4 - s, DY - s, cz + 4, "driftwood"); a.box(cx - 4 - s, DY - s + 1, cz + 2, cx - 4 - s, DY + 4, cz + 4, "air")


# ---- racks of drying fish: poles like the frame of a roof, grey with cod
def rack(x, z, n, y=None):
    y = max(gy(x + i, z + j) for i in range(0, n, 3) for j in range(0, 9, 2)) if y is None else y
    if taken[x:x + n, z:z + 9].any(): return False
    for i in range(0, n, 4):
        for k in range(5):
            for zz in (z + k, z + 8 - k): a.box(x + i, y + 1 + k, zz, x + i, y + 1 + k, zz, "spruce_log")
        for zz in (z, z + 8): a.box(x + i, gy(x + i, zz), zz, x + i, y + 1, zz, "spruce_log")
    for k in (2, 3, 4):
        for zz in (z + k, z + 8 - k): a.box(x, y + 1 + k, zz, x + n - 1 - (n - 1) % 4, y + 1 + k, zz, "dark_beam")
        for zz in (z + k + 0, z + 8 - k):
            for i in range(n - (n - 1) % 4):
                if i % 4 and r.random() < 0.72: a.box(x + i, y + k, zz, x + i, y + k, zz, "worn_limestone" if r.random() < 0.5 else "driftwood") if k > 2 else None
    taken[x - 1:x + n + 1, z - 1:z + 10] = True
    return True


cnt = 0
for z in range(60, 170, 5):
    for x in range(12, W - 30, 7):
        n = 13 + 4 * (cnt % 3)
        if cnt < 7 and x + n < W - 8 and mine[x:x + n, z:z + 9].all() and (g[x:x + n, z:z + 9].max() - g[x:x + n, z:z + 9].min()) < 4 and sea[x, z] > 4: cnt += rack(x, z, n)
# ---- the church on its knoll
best = None
for z in range(66, 110):
    for x in range(20, W - 40):
        s = g[x:x + 12, z:z + 22]
        if taken[x - 1:x + 13, z - 1:z + 23].any() or not mine[x:x + 12, z:z + 22].all(): continue
        q = (s.max() - s.min()) * 3 + abs(x - 74) * 0.1 - s.mean() * 0.3
        if best is None or q < best[0]: best = (q, x, z, int(s.max()))
_, kx, kz, ky = best
a.box(kx - 1, ky - 5, kz - 1, kx + 10, ky, kz + 20, "grey_ashlar"); a.box(kx - 1, ky + 1, kz - 1, kx + 10, ky + 20, kz + 20, "air")
taken[kx - 2:kx + 12, kz - 2:kz + 24] = True
a.room(kx, ky + 1, kz, kx + 9, ky + 6, kz + 15, "plaster_white", "spruce_planks", None); a.gable(kx, ky + 7, kz, kx + 9, kz + 15, "roof_slate", "plaster_white", "z")
for z in range(kz + 2, kz + 15, 4): a.box(kx, ky + 3, z, kx, ky + 5, z, "cottage_window_lit"); a.box(kx + 9, ky + 3, z, kx + 9, ky + 5, z, "cottage_window_lit")
a.room(kx + 3, ky + 1, kz + 14, kx + 6, ky + 17, kz + 18, "plaster_white", "spruce_planks", None); a.hip(kx + 3, ky + 18, kz + 14, kx + 6, kz + 18, "roof_slate", 0, 3); a.box(kx + 4, ky + 1, kz + 18, kx + 5, ky + 3, kz + 18, "air"); a.box(kx + 4, ky + 1, kz + 14, kx + 5, ky + 4, kz + 15, "air")
a.box(kx + 4, ky + 13, kz + 18, kx + 5, ky + 15, kz + 18, "cottage_window_lit")
for z in range(kz + 3, kz + 12, 2): a.box(kx + 2, ky + 1, z, kx + 3, ky + 1, z, "spruce_planks"); a.box(kx + 6, ky + 1, z, kx + 7, ky + 1, z, "spruce_planks")
a.box(kx + 4, ky + 1, kz + 1, kx + 5, ky + 1, kz + 1, "polished_granite"); a.box(kx + 4, ky + 6, kz + 6, kx + 4, ky + 6, kz + 6, "lantern")
for s in range(1, 7):  # steps down to the grass
    z = kz + 20 + s
    if gy(kx + 4, z) >= ky + 1 - s: break
    a.box(kx + 3, ky - 6, z, kx + 6, ky - s, z, "grey_ashlar")
# ---- lighthouse
lx, lz = 186, 176; ly = gy(lx, lz)
a.cyl(lx, ly - 4, lz, 6.2, ly, "granite_bricks"); a.v[lx - 6:lx + 7, ly + 1:ly + 30, lz - 6:lz + 7] = 1
for y in range(ly + 1, ly + 22):
    a.cyl(lx, y, lz, 4.6 - (y - ly) * 0.05, y, "painted_red_planks" if (y - ly) // 5 % 2 else "plaster_white", inner=3.0)
a.spiral(lx, lz, ly, ly + 21, "spruce_planks", 1, "dark_beam")
a.cyl(lx, ly + 21, lz, 5.6, ly + 21, "black_iron", inner=2.4); a.cyl(lx, ly + 22, lz, 5.4, ly + 22, "girder_steel", inner=4.6)
a.cyl(lx, ly + 22, lz, 3.2, ly + 25, "glass", inner=2.2); a.box(lx, ly + 22, lz + 3, lx, ly + 24, lz + 3, "air"); a.box(lx, ly + 24, lz, lx, ly + 25, lz, "lamp"); a.dome(lx, ly + 26, lz, 3.6, "painted_red_planks", 3)
a.box(lx - 1, ly + 1, lz + 3, lx + 1, ly + 3, lz + 5, "air"); a.box(lx, ly + 1, lz - 2, lx, ly + 1, lz - 2, "lantern")
p.chest(a, lx + 2, ly + 1, lz, "settlement", "crate")
# ---- boats
for x, z, l, al, h, m in ((cx - 20, cz + 8, 11, "z", "plaster_blue", 0), (cx - 32, cz - 6, 9, "x", "plaster_white", 0), (cx + 28, cz - 8, 9, "x", "green_wool", 0), (cx + 9, cz - 12, 9, "z", "plaster_ochre", 0), (cx - 14, cz + 40, 15, "x", "plaster_white", 12), (lx - 16, lz - 12, 7, "x", "red_wool", 0)):
    if gy(x, z) < G - 2: boat(a, x, G - 1, z, l, al, h, m)
# ---- low plants, stones, a few birches bent by the wind
free = mine & ~taken & (a.v[xs.min():, :, :].shape[0] > 0)
for x, z in zip(*np.nonzero(mine & (g > G + 1))):
    y = g[x, z] + 1
    if y >= H or a.v[x, y, z] > 1 or a.v[x, y - 1, z] != V("cold_grass"): continue
    q = r.random()
    if q < 0.13: a.v[x, y, z] = V("tall_grass")
    elif q < 0.15: a.v[x, y, z] = V("fern")
    elif q < 0.158: a.v[x, y, z] = V("bluebell")
    elif q < 0.163 and not taken[x, z]: a.v[x, y, z] = V("mossy_stone")
for k in range(60):
    x, z = int(r.integers(10, W - 10)), int(r.integers(50, D - 10))
    if not taken[x, z] and a.v[x, g[x, z], z] == V("cold_grass") and g[x, z] < G + 14: a.tree(x, g[x, z] + 1, z, 0.62, "birch_log", "birch_leaves", k)
p.pad(104, 44, y=99, at=(0, -44), flags="keep_plants"); p.pad(62, 30, y=86, flags="seabed", at=(0, 78)); p.pad(40, 26, y=86, flags="seabed", at=(70, 72))
