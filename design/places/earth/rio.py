"""The hill over the bay: a figure with open arms on top, a road that winds round it, painted houses hanging on the lower turns."""
from kit import *

p = Place("earth_rio", "Hill of the Open Arms", "earth", lat=-22.9519, lon=-43.2105, shift=(135, -165), r=122, kind="ruin",
          text="Both arms are still open. It takes four hundred steps to find out if that is for you.")
W, D, H, G = 214, 214, 134, 6
a = p.piece("hill", W, H, D, sit="ground", y=-G, base="granite")
a.either = True
V = p.num
r = rng("rio")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3 = noise2(W, D, 36, "o1"), noise2(W, D, 12, "o2"), noise2(W, D, 4, "o3")
F = G + 1
cx, cz, TOP = 107, 107, 82
ang = np.arctan2(Z - cz, X - cx); d = np.hypot(X - cx, Z - cz)
R = 88 + 7 * np.sin(ang * 3 + 1) + 5 * np.sin(ang * 5) + (n2_ - 0.5) * 5
t = np.clip(d / R, 0, 1)
prof = lambda t: TOP * (1 - t ** 1.25) ** 1.5 * 0.82 + TOP * 0.18 * (t < 0.99) * (1 - t)
hh = np.where(d < 13, TOP, np.minimum(TOP, prof(np.clip((d - 9) / (R - 9), 0, 1)) * 1.12 + (n2_ - 0.5) * 7 * np.clip(t * 4, 0, 1) * (t < 0.95)))
hh = np.clip(hh, 0, None)
# a second, smaller hump, bare rock, to the west
d2 = np.hypot(X - 34, Z - 70); hh = np.maximum(hh, np.clip(40 * (1 - (d2 / 27) ** 2.4), 0, 40))
rim = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n2_ - 0.5) * 10
yard = rim > 4
hh = np.where(yard, np.minimum(hh, rim * 1.2), 0)
top = (G + hh).astype(int)
Y = np.arange(H)[None, :, None]
a.v[(Y > G) & (Y <= top[:, None, :])] = V("granite")
gx, gz = np.gradient(hh); steep = np.hypot(gx, gz) + (n3 - 0.5) * 0.5
for x, z in zip(*np.nonzero(yard)):
    k = steep[x, z]
    if k < 1.35 and d2[x, z] > 18: a.v[x, max(1, top[x, z] - 1):top[x, z] + 1, z] = V("jungle_grass" if n1[x, z] > 0.45 else "grass_block")
    elif k < 1.6: a.v[x, top[x, z], z] = V("moss_block")
# ---- the road: one and a half turns round the hill, always as high as the slope is there
used = np.zeros((W, D), bool); used[cx - 17:cx + 18, cz - 17:cz + 18] = True
road = []
y = float(G); th = math.pi * 0.5
while y < G + TOP - 0.6:
    lvl = y - G; c, s = math.cos(th), math.sin(th)
    ray = np.arange(12, 104); px = np.clip((cx + ray * c).astype(int), 0, W - 1); pz = np.clip((cz + ray * s).astype(int), 0, D - 1)
    ok = np.nonzero(hh[px, pz] >= lvl)[0]; rad = float(ray[ok[-1]]) if len(ok) else 12.0
    if road: rad = road[-1][3] + np.clip(rad - road[-1][3], -0.45, 0.35)
    road.append((cx + rad * c, y, cz + rad * s, rad, th)); step = 1 / max(rad, 8); th += step; y += 0.155 if rad > 30 else 0.21 if rad > 20 else 0.3
for x, yy, z, rad, th in road:
    yi = int(yy); c, s = math.cos(th), math.sin(th)
    for q in np.arange(-3, 3.1, 0.5):
        u, w = round(x + c * q), round(z + s * q)
        if not (2 < u < W - 3 and 2 < w < D - 3): continue
        a.box(u, max(1, min(yi - 3, top[u, w] - 1)), w, u, yi - 1, w, "granite"); a.box(u, yi, w, u, yi, w, "pavement" if abs(q) < 2.6 else "stone_bricks"); a.box(u, yi + 1, w, u, yi + 5, w, "air"); used[u, w] = True
for k, (x, yy, z, rad, th) in enumerate(road):     # a low wall on the open side
    u, w = round(x + math.cos(th) * 3.6), round(z + math.sin(th) * 3.6)
    if k % 11 < 8 and yy > G + 5 and 2 < u < W - 3 and 2 < w < D - 3 and a.v[u, int(yy), w] != V("pavement") and a.v[u, int(yy) + 1, w] < 2: a.box(u, max(1, int(yy) - 3), w, u, int(yy) + 1, w, "stone_bricks" if k % 3 else "mossy_bricks")
    if 1 < u < W - 1 and 1 < w < D - 1: used[u, w] = True
# ---- painted houses along the first turn, on both sides, stacked on the slope
PAINT = ["plaster_rose", "plaster_blue", "plaster_ochre", "plaster_cream", "plaster_white", "red_brick_old", "painted_red_planks"]
last = -99; homes = []
for k in range(14, int(len(road) * 0.52)):
    x, yy, z, rad, th = road[k]
    if k - last < 7: continue
    for side in (1, -1):
        w0, d0 = int(r.integers(3, 5)), int(r.integers(3, 5)); dist = 4.5 + max(w0, d0)
        hx, hz = round(x + math.cos(th) * side * dist), round(z + math.sin(th) * side * dist)
        x0, x1, z0, z1 = hx - w0, hx + w0 - int(r.integers(0, 2)), hz - d0, hz + d0
        if x0 < 6 or z0 < 6 or x1 > W - 7 or z1 > D - 7 or used[x0:x1 + 1, z0:z1 + 1].any() or r.random() < 0.18: continue
        y0 = int(yy) + (0 if side > 0 else 0); fl = 1 + int(r.random() < 0.45) + int(r.random() < 0.15); col = PAINT[int(r.integers(0, 7))]
        g = int(top[x0:x1 + 1, z0:z1 + 1].min()); a.box(x0, max(1, g - 1), z0, x1, y0, z1, "red_brick_old" if r.random() < 0.5 else "old_concrete")
        for yb in range(y0 - 4, g, -4):       # older rooms below, walled up long ago
            a.walls(x0, yb, z0, x1, yb + 3, z1, PAINT[int(r.integers(0, 7))]); a.walls(x0, yb, z0, x1, yb, z1, "old_concrete")
            for q in range(x0 + 2, x1 - 1, 3): a.box(q, yb + 2, z0, q, yb + 2, z0, "cottage_window"); a.box(q, yb + 2, z1, q, yb + 2, z1, "cottage_window")
            for q in range(z0 + 2, z1 - 1, 3): a.box(x0, yb + 2, q, x0, yb + 2, q, "cottage_window"); a.box(x1, yb + 2, q, x1, yb + 2, q, "cottage_window")
        for f in range(fl):
            yb = y0 + f * 4; a.room(x0, yb, z0, x1, yb + 3, z1, col, "oak_planks" if f else "old_concrete", "old_concrete")
            for q in range(x0 + 2, x1 - 1, 3): a.box(q, yb + 2, z0, q, yb + 2, z0, "cottage_window"); a.box(q, yb + 2, z1, q, yb + 2, z1, "cottage_window")
            for q in range(z0 + 2, z1 - 1, 3): a.box(x0, yb + 2, q, x0, yb + 2, q, "cottage_window"); a.box(x1, yb + 2, q, x1, yb + 2, q, "cottage_window" if r.random() < 0.7 else "air")
            if r.random() < 0.6: col = PAINT[int(r.integers(0, 7))]
        dx, dz = x - hx, z - hz              # the door looks at the road
        if abs(dx) > abs(dz): q = x1 if dx > 0 else x0; e = 1 if dx > 0 else -1; a.box(q, y0 + 1, hz, q, y0 + 2, hz, "air"); [a.box(q + e * i, y0, hz, q + e * i, y0, hz, "stone_bricks") or a.box(q + e * i, y0 + 1, hz, q + e * i, y0 + 3, hz, "air") for i in range(1, 4)]
        else: q = z1 if dz > 0 else z0; e = 1 if dz > 0 else -1; a.box(hx, y0 + 1, q, hx, y0 + 2, q, "air"); [a.box(hx, y0, q + e * i, hx, y0, q + e * i, "stone_bricks") or a.box(hx, y0 + 1, q + e * i, hx, y0 + 3, q + e * i, "air") for i in range(1, 4)]
        rf = y0 + fl * 4
        if r.random() < 0.4: a.cyl(x0 + 1, rf, z0 + 1, 1.2, rf + 1, "container_blue")
        if r.random() < 0.3: a.box(x0, rf, z1, x1, rf, z1, "metal_grate")
        if r.random() < 0.25: a.box(x0, rf - 1, z0, x1, rf - 1, z1, "rusty_steel")
        used[x0 - 1:x1 + 2, z0 - 1:z1 + 2] = True; homes.append((hx, y0 + 1, hz, x0, z0, x1, z1)); last = k
# ---- the steep little train up the east side, one red car stopped half way
for x in range(cx + 16, W - 8):
    z = cz - 12; y = int(top[x, z - 2:z + 3].max())
    for zz in range(z - 2, z + 3): used[x, zz] = True
    if a.v[x, y, z] == V("pavement") or a.v[x, y, z] == 1: continue
    if a.v[x - 1:x + 2, max(0, y - 5):y + 3, z].max() == V("pavement") or (a.v[x, G:, z] == V("pavement")).any(): continue
    a.box(x, y + 1, z - 2, x, y + 1, z + 2, "dark_beam") if x % 2 == 0 else a.box(x, y + 1, z - 1, x, y + 1, z + 1, "gravel")
    for q in (-1, 1): a.box(x, y + 2, z + q, x, y + 2, z + q, "old_steel")
    if 160 <= x <= 169:
        e = x in (160, 169); a.box(x, y + 3, z - 2, x, y + 7, z + 2, "painted_red_planks"); a.box(x, y + 4, z - 1, x, y + 6, z + 1, "air") if not e else a.box(x, y + 5, z - 1, x, y + 6, z + 1, "glass")
        if not e and x % 3: a.box(x, y + 5, z - 2, x, y + 6, z - 2, "glass"); a.box(x, y + 5, z + 2, x, y + 6, z + 2, "glass")
# ---- the top: terrace, chapel in the foot, the figure
T = G + TOP
a.cyl(cx, T - 6, cz, 17, T, "granite_bricks"); a.cyl(cx, T, cz, 16, T, "polished_granite"); a.cyl(cx, T + 1, cz, 17, T + 1, "stone_bricks", inner=16); a.cyl(cx, T + 2, cz, 17, T + 14, "air", inner=8)
x, yy, z, rad, th = road[-1]
for q in range(26):                          # the road meets the terrace
    x, yy, z, rad, th = road[-1]; u, w = cx + math.cos(th) * (18 - q * 0.35), cz + math.sin(th) * (18 - q * 0.35)
    a.cyl(round(u), T, round(w), 2.5, T, "polished_granite"); a.cyl(round(u), T + 1, round(w), 2.5, T + 4, "air")
M, N = "polished_limestone", "limestone"
a.box(cx - 5, T + 1, cz - 5, cx + 5, T + 8, cz + 5, "polished_basalt"); a.box(cx - 3, T + 1, cz - 3, cx + 3, T + 6, cz + 3, "air"); a.box(cx - 1, T + 1, cz + 3, cx + 1, T + 3, cz + 5, "air"); a.box(cx, T + 6, cz, cx, T + 6, cz, "lantern"); a.box(cx - 2, T + 1, cz - 3, cx + 2, T + 1, cz - 3, "white_marble")
B0 = T + 9                                   # the figure looks south over the sea
for k in range(24):                          # robe
    f = k / 23; w0, d0 = 4.6 - 1.2 * math.sin(f * 2.4), 3.4 - 0.7 * f
    g1, g2 = np.ogrid[-6:7, -5:6]; m = (np.abs(g1) / w0) ** 2.6 + (np.abs(g2) / d0) ** 2.6 <= 1
    a.v[cx - 6:cx + 7, B0 + k, cz - 5:cz + 6][m] = V(M)
    for q in (-3, 0, 3):
        zz = cz + int(d0); a.box(cx + q, B0 + k, zz, cx + q, B0 + k, zz, N) if k < 18 else None
AY = B0 + 20
for q in range(-17, 18):                     # arms with hanging sleeves
    drop = 1 + (int(4.5 - abs(abs(q) - 9) * 0.7) if 4 < abs(q) < 14 else 0); wide = 2 if abs(q) < 7 else 1
    a.box(cx + q, AY - max(0, drop), cz - wide, cx + q, AY + (1 if abs(q) < 14 else 0), cz + wide, M if abs(q) < 15 else N)
    if 4 < abs(q) < 14 and q % 2: a.box(cx + q, AY - drop, cz + wide, cx + q, AY - 1, cz + wide, N)
a.box(cx - 3, AY + 2, cz - 2, cx + 3, AY + 3, cz + 2, M); a.box(cx - 1, AY + 4, cz - 1, cx + 1, AY + 4, cz + 1, M)
g1, g2, g3 = np.ogrid[-4:5, -5:6, -4:5]; m = (g1 / 2.7) ** 2 + (g2 / 4.1) ** 2 + (g3 / 2.9) ** 2 <= 1; a.v[cx - 4:cx + 5, AY + 3:AY + 14, cz - 4:cz + 5][m] = V(M)
hd = AY + 8
a.box(cx - 2, hd - 4, cz - 3, cx + 2, hd + 2, cz - 2, N)       # hair
for q in (-1, 1): a.box(cx + q, hd + 1, cz + 3, cx + q, hd + 1, cz + 3, "granite"); a.box(cx + q, hd + 1, cz + 2, cx + q, hd + 1, cz + 2, "stone"); a.box(cx + 3 * q, hd - 3, cz - 1, cx + 3 * q, hd + 2, cz, N)
a.box(cx, hd - 1, cz + 3, cx, hd, cz + 3, M); a.box(cx - 1, hd - 4, cz + 2, cx + 1, hd - 3, cz + 2, N); a.box(cx - 1, hd - 2, cz + 3, cx + 1, hd - 2, cz + 3, N)
a.swap(M, "mossy_travertine", 0.05, 4, 3, (slice(None), slice(T + 1, None), slice(None)), rough=0.05)
# ---- forest on the hill
for k in range(900):
    x, z = int(r.integers(7, W - 7)), int(r.integers(7, D - 7)); y = top[x, z]
    if not yard[x, z] or used[x - 3:x + 4, z - 3:z + 4].any() or steep[x, z] > 1.35 or y > T - 14 or a.v[x, y, z] not in (V("jungle_grass"), V("grass_block")): continue
    if a.v[x - 2:x + 3, y + 3:y + 7, z - 2:z + 3].max() > 1: continue
    a.palm(x, y + 1, z, 7 + k % 5, k) if k % 5 == 0 else a.tree(x, y + 1, z, 0.7 + r.random() * 0.7, "mangrove_log" if k % 2 else "oak_log", "oak_leaves" if k % 3 else "mangrove_leaves", k)
q = r.random((W, D))
for x, z in zip(*np.nonzero(yard & (q < 0.2) & ~used)):
    y = top[x, z]
    if a.v[x, y + 1, z] < 2 and a.v[x, y, z] in (V("jungle_grass"), V("grass_block")): a.v[x, y + 1, z] = V("big_fern" if q[x, z] < 0.05 else "tall_grass" if q[x, z] < 0.17 else "orchid")
p.chest(a, cx + 2, T + 1, cz - 2, "ancient", "vault")
mid = homes[len(homes) // 2]; p.chest(a, mid[3] + 1, mid[1], mid[4] + 1, "city", "chest")
lo = homes[3]; p.chest(a, lo[5] - 1, lo[1], lo[6] - 1, "settlement", "crate")
print(len(homes), "houses,", len(road), "steps of road")
p.pad(108, 48, flags="keep_plants")
