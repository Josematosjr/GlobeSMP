"""The Great Wall on its ridge: walkway and battlements over hill after hill, seven watchtowers, each with its own fate."""
from kit import *

p = Place("earth_great_wall", "Great Wall", "earth", lat=40.4319, lon=116.5704, shift=(-215, 30), r=215, kind="ruin",
          text="It was built to keep someone out. Nobody is left to say whom.")
W, D, H, G = 400, 150, 88, 6
a = p.piece("ridge", W, H, D, sit="ground", y=-G, base="stone")
a.either = True
V = p.num
r = rng("wall")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3 = noise2(W, D, 40, "g1"), noise2(W, D, 13, "g2"), noise2(W, D, 4, "g3")
F = G + 1
xs = np.arange(W)
line = 74 + 26 * np.sin(xs / 61 + 0.4) + 9 * np.sin(xs / 24 + 1)
ridge = 30 + 17 * np.sin(xs / 49 + 0.9) + 8 * np.sin(xs / 21)
ends = np.minimum(xs - 6, W - 7 - xs)
ridge = np.minimum(np.clip(ridge, 6, None), ends * 0.8)
TOW = [34, 88, 146, 198, 251, 306, 362]
for t in TOW: ridge[t - 7:t + 8] = ridge[t - 7:t + 8].min()
way = np.array([min(ridge[j] + abs(i - j) for j in range(max(0, i - 60), min(W, i + 61))) for i in xs])
way = np.clip(np.round(way), 0, None).astype(int) + G      # the floor you walk on
zc = np.round(line).astype(int)
# ---- the ridge under it: steep crags on the north side, softer woods on the south
off = Z - line[:, None]
sl = np.where(off < 0, 0.95 + (n1 - 0.5) * 0.7, 0.62 + (n1 - 0.5) * 0.5)
base = (way - G - 5)[:, None]
hh = base - np.clip(np.abs(off) - 5, 0, None) * sl + (n2_ - 0.5) * 9 * np.clip(np.abs(off) - 4, 0, 10) / 10
rim = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n2_ - 0.5) * 8
hh = np.minimum(hh, rim * 0.8); hh = np.clip(hh, 0, None)
top = (G + hh).astype(int)
Y = np.arange(H)[None, :, None]
a.v[(Y > G) & (Y <= top[:, None, :])] = V("stone")
yard = rim > 3
gx, gz = np.gradient(hh); steep = np.hypot(gx, gz) + (n3 - 0.5) * 0.5
for x in range(W):
    for z in range(D):
        if yard[x, z]:
            k = steep[x, z]; a.v[x, top[x, z], z] = V("stone") if k > 1.02 else V("mossy_stone") if k > 0.93 else V("autumn_grass") if n1[x, z] > 0.52 else V("grass_block")
# ---- the wall itself
B, S, C = "stone_bricks", "grey_ashlar", "polished_slate"
gap = (222, 236)                              # here it has come down
heap = [way[x] - 4 * math.sin((x - gap[0]) / (gap[1] - gap[0]) * math.pi) for x in range(gap[0], gap[1] + 1)]
heap = np.array([max(heap[j] - abs(i - j) for j in range(len(heap))) for i in range(len(heap))]).round().astype(int)
for x in range(6, W - 6):
    y, z = way[x], zc[x]
    if gap[0] <= x <= gap[1]:
        h = int(heap[x - gap[0]]); a.box(x, G, z - 3, x, h, z + 3, "cobblestone")
        for q in (-6, -5, -4, 4, 5, 6): a.box(x, G, z + q, x, int(h - abs(q) + r.integers(0, 3)), z + q, "cobblestone" if r.random() < 0.6 else B)
        continue
    lo = max(1, int(top[x, max(0, z - 5):z + 6].min()) - 2)
    a.box(x, lo, z - 4, x, y, z + 4, B); a.box(x, y - 4, z - 4, x, y - 4, z + 4, S); a.box(x, y, z - 3, x, y, z + 3, S)
    a.box(x, y + 1, z - 3, x, y + 7, z + 3, "air")
    for q in (-4, 4): a.box(x, y + 1, z + q, x, y + (3 if x % 4 < 2 else 2) if q < 0 else y + 1 + (x % 9 < 2), z + q, B)
    if x % 4 == 2: a.box(x, y + 1, z - 4, x, y + 1, z - 4, "air")
# ---- the towers
def tower(i, t):
    y, z = int(way[t]), int(zc[t]); x0, x1, z0, z1 = t - 6, t + 6, z - 6, z + 6
    a.box(x0, G + 1, z0, x1, y, z1, B); a.box(x0, y - 4, z0, x1, y - 4, z1, S); hgt = 7
    a.room(x0, y + 1, z0, x1, y + hgt, z1, B, S, C)
    for q in (x0, x1): a.box(q, y + 1, z - 1, q, y + 3, z + 1, "air"); a.box(q, y + 4, z, q, y + 4, z, "air")
    for q in (t - 3, t, t + 3):
        for w in (z0, z1): a.box(q, y + 2, w, q, y + 4, w, "air")
    a.walls(x0, y + hgt, z0, x1, y + hgt, z1, S)
    top_ = y + hgt
    a.walls(x0, top_ + 1, z0, x1, top_ + 1, z1, B)
    for q in range(0, 13, 3): 
        for w in (z0, z1): a.box(x0 + q, top_ + 2, w, min(x1, x0 + q + 1), top_ + 2, w, B)
        for w in (x0, x1): a.box(w, top_ + 2, z0 + q, w, top_ + 2, min(z1, z0 + q + 1), B)
    for k in range(hgt): a.box(t - 3 + k, y + 1 + k, z1 - 1, t - 3 + k, y + 1 + k, z1 - 1, S); a.box(t - 3 + k, y + 2 + k, z1 - 1, t - 3 + k, y + 5 + k, z1 - 1, "air") if k > 1 else None
    a.box(t - 2, top_, z1 - 1, t + 3, top_, z1 - 1, "air"); a.box(t + 3, top_, z1 - 1, t + 3, top_, z1 - 1, S)
    return y, z, top_


for i, t in enumerate(TOW):
    y, z, tp = tower(i, t)
    area = (slice(t - 8, t + 9), slice(y - 3, y + 24), slice(z - 8, z + 9))
    if i in (1, 5):   # a wooden hall with a curved roof on top
        for u in (-4, 4):
            for w in (-4, 3): a.box(t + u, tp + 1, z + w, t + u, tp + 4, z + w, "red_lacquer")
        for k in range(4): a.box(t - 6 + k, tp + 5 + k, z - 6 + k, t + 6 - k, tp + 5 + k, z + 5 - k, "roof_tile_brown" if i == 1 else "slate_roof")
        for u in (-7, 7):
            for w in (-7, 6): a.box(t + u, tp + 6, z + w, t + u, tp + 6, z + w, "roof_tile_brown" if i == 1 else "slate_roof")
        a.box(t - 2, tp + 9, z - 1, t + 2, tp + 9, z, "gold_block" if i == 1 else "dark_beam"); a.box(t, tp + 4, z - 1, t, tp + 4, z - 1, "paper_lantern")
    if i == 2:        # beacon: a stack of wood that was never lit
        a.cyl(t, tp + 1, z - 1, 2.6, tp + 1, "cobblestone"); a.cyl(t, tp + 2, z - 1, 1.9, tp + 3, "spruce_log"); a.cyl(t, tp + 4, z - 1, 1.1, tp + 4, "hay_bale")
    if i == 3: a.crumble(y + 4, 4, 5, i, area); a.settle(area); a.rubble(["cobblestone", B], 0.35, y + 1, i, (t - 5, z - 5, t + 5, z + 4), 2); a.box(t - 8, y + 1, z - 1, t + 8, y + 4, z + 1, "air")
    if i == 4:        # a tree grew through it
        a.box(t - 2, y, z - 3, t + 1, y, z, "coarse_dirt"); a.box(t - 3, tp, z - 4, t + 2, tp, z + 1, "air"); a.tree(t, y + 1, z - 2, 1.5, "maple_log", "maple_leaves", i)
    if i == 6: a.crumble(y + 6, 3, 6, i, area); a.settle(area); a.box(t - 8, y + 1, z - 1, t + 8, y + 4, z + 1, "air")
    if i in (0, 5): a.box(t - 4, y + 1, z - 4, t - 3, y + 1, z - 2, "hay_bale"); a.box(t + 4, y + 1, z - 4, t + 4, y + 2, z - 4, "barrel"); a.box(t, y + 6, z, t, y + 6, z, "lantern")
    if i == 0: p.chest(a, t - 4, y + 1, z + 3, "ruin_common", "crate")
    if i == 1: p.chest(a, t - 3, tp + 1, z - 3, "ancient", "vault")
    if i == 3: a.box(t + 1, y + 1, z - 4, t + 4, y + 3, z - 1, "air"); p.chest(a, t + 4, y + 1, z - 4, "ruin_common", "chest")
    if i == 5: p.chest(a, t + 4, tp + 1, z - 4, "ancient", "chest")
# ---- a camp of someone who walked it, below the gap
cx, cz = 228, int(line[228]) + 34
cy = int(top[cx, cz]); a.box(cx - 5, cy - 2, cz - 4, cx + 5, cy, cz + 4, "coarse_dirt"); a.box(cx - 5, cy + 1, cz - 4, cx + 5, cy + 6, cz + 4, "air")
for k in range(3): a.box(cx - 4 + k, cy + 1 + k, cz - 3, cx - 4 + k, cy + 1 + k, cz + 1, "orange_wool"); a.box(cx + 1 - k, cy + 1 + k, cz - 3, cx + 1 - k, cy + 1 + k, cz + 1, "orange_wool")
a.box(cx + 3, cy + 1, cz + 3, cx + 3, cy + 1, cz + 3, "torch"); a.box(cx + 4, cy + 1, cz + 1, cx + 4, cy + 1, cz + 1, "crate")
# ---- woods in autumn colours
a.swap(B, "mossy_bricks", 0.14, 7, 1, rough=0.06); a.swap(S, "mossy_ashlar", 0.16, 6, 2, rough=0.06)
kinds = [("maple_log", "maple_leaves"), ("goldleaf_log", "goldleaf_leaves"), ("oak_log", "oak_leaves"), ("maple_log", "crimson_leaves")]
for k in range(1100):
    x, z = int(r.integers(7, W - 7)), int(r.integers(6, D - 6)); y = top[x, z]
    if not yard[x, z] or abs(z - line[x]) < 11 or steep[x, z] > 1.0 or n2_[x, z] < 0.36 or (abs(x - cx) < 9 and abs(z - cz) < 9): continue
    if a.v[x - 2:x + 3, y + 3:y + 7, z - 2:z + 3].max() > 1: continue
    if n1[x, z] < 0.36:
        h = int(r.integers(8, 13)); a.box(x, y + 1, z, x, y + h - 1, z, "spruce_log")
        for q in range(h - 1): a.cyl(x, y + 3 + q, z, max(0.4, (h - q) * 0.3 * (0.75 if q % 2 else 1.1)), y + 3 + q, "spruce_leaves")
        a.box(x, y + 1, z, x, y + h - 1, z, "spruce_log")
    else: a.tree(x, y + 1, z, 0.7 + r.random() * 0.6, *kinds[int(n3[x, z] * 7) % 4], seed=k)
q = r.random((W, D))
for x, z in zip(*np.nonzero(yard & (q < 0.16) & (np.abs(off) > 6))):
    y = top[x, z]
    if y + 1 < H and a.v[x, y + 1, z] < 2 and a.v[x, y, z] in (V("grass_block"), V("autumn_grass")): a.v[x, y + 1, z] = V("fallen_leaves" if q[x, z] < 0.03 else "tall_grass" if q[x, z] < 0.12 else "fern")
for x in (-130, -45, 45, 130): p.pad(92, 46, flags="keep_plants", at=(x, 0))
