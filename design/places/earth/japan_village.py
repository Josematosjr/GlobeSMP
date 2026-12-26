"""A mountain village in Japan: houses under steep thatch, flooded rice terraces, a red bridge, a hundred steps of gates up to the shrine,
a pagoda among cherry trees and a hot spring behind the bamboo."""
from town import *

p = Place("earth_mountain_village", "Kazeyama Village", "earth", lat=36.26, lon=136.91, shift=(-66, 18), r=112, kind="settlement", loot="settlement", lights=30,
          text="Thatch as steep as praying hands, so the snow slides off. Count the gates on the way up. Nobody gets the same number twice.")
W, D, H, G = 214, 214, 84, 7
a = p.piece("village", W, H, D, sit="ground", y=-G, base="dirt")
a.either = True
V = p.num
r = rng("jp")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3_ = noise2(W, D, 30, "j1"), noise2(W, D, 9, "j2"), noise2(W, D, 4, "j3")
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 20 + (n2_ - 0.5) * 8
SX, SZ, TOPH = 66, 48, G + 33          # the shrine hill
PX_, PZ = 160, 62                      # the pagoda's knoll
q = np.hypot((X - SX) / 1.12, Z - SZ) + (n1 - 0.5) * 14 + (n2_ - 0.5) * 6
hill = np.where(np.hypot(X - SX, Z - SZ) < 18, 33, np.clip((58 - q) * 0.88, 0, 33))
q = np.hypot(X - PX_, Z - PZ) + (n1 - 0.5) * 10
knoll = np.where(np.hypot(X - PX_, Z - PZ) < 13, 9, np.clip((32 - q) * 0.55, 0, 9))
g = G + np.maximum(hill, knoll) * np.clip(edge / 14, 0, 1) + (n2_ - 0.5) * 1.2
# rice terraces: basins that step down from the south-west corner of the hill to the stream
stepx = X + 9 * np.sin(Z / 13.0) + (n2_ - 0.5) * 4
field = (X > 14) & (X < 74) & (Z > 118) & (Z < 200) & (edge > 10)
lev = np.clip(np.floor((74 - stepx) / 11.0), 0, 5)
rim = ((74 - stepx) % 11.0 < 1.5) | (np.abs((Z + lev * 7) % 27) < 1.3) | ~((X > 15.5) & (Z > 119.5) & (Z < 198.5))
g = np.where(field, G + 1 + lev, g)
# stream from the gorge between the two hills to the south
strx = 116 + 13 * np.sin(Z / 21.0) + 5 * np.sin(Z / 8.0)
sd = np.abs(X - strx) - 2.6 - n3_ * 1.2
g = np.clip(np.round(g), 1, H - 30).astype(int)
g = np.where((sd < 2.4) & (g > G), np.minimum(g, G + np.maximum(0, sd * 1.2).astype(int)), g)
bed = (sd < 0) & (edge > 3)
mine = edge > 3
yy = np.arange(H)[None, :, None]
a.v[np.broadcast_to(mine[:, None, :] & (yy < g[:, None, :]), a.v.shape)] = V("dirt")
a.v[np.broadcast_to(mine[:, None, :] & (yy < g[:, None, :] - 3), a.v.shape)] = V("stone")
a.v[np.broadcast_to(mine[:, None, :] & (yy > g[:, None, :]) & (yy < G + 50), a.v.shape)] = 1
xs, zs = np.nonzero(mine); a.v[xs, g[xs, zs], zs] = V("grass_block")
for y in range(G - 2, G + 1): a.v[:, y][bed] = V("water") if y == G - 1 else (1 if y == G else V("gravel"))
beach = (sd >= 0) & (sd < 1.2) & (edge > 3)  # a gravel edge, one step down, so nobody is stuck in the water
a.v[:, G - 1][beach] = V("gravel"); a.v[:, G:G + 4][np.repeat(beach[:, None, :], 4, 1)] = 1
gy = lambda x, z: int(g[min(W - 1, max(0, int(x))), min(D - 1, max(0, int(z)))])
taken = bed | (sd < 1.5) | ~mine | (edge < 7)
xs, zs = np.nonzero(field & mine)
for x, z in zip(xs, zs):
    y = g[x, z]
    if rim[x, z]: a.v[x, y, z] = V("coarse_dirt" if (x + z) % 5 else "grass_block"); a.v[x, y - 1, z] = V("dirt")
    else:
        a.v[x, y, z] = V("water"); a.v[x, y - 1, z] = V("mud")
        if n1[x, z] > 0.42 and z % 2 and r.random() < 0.85: a.v[x, y + 1, z] = V("wheat_sprout" if n1[x, z] < 0.6 else "tall_grass")
for z in range(0, D):  # keep the water from spilling: solid under every rim
    pass
taken |= field


def lane(pts, w=1.6, name="path_stones"):
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(z1 - z0))) + 1
        for k in range(n + 1):
            x, z = x0 + (x1 - x0) * k / n, z0 + (z1 - z0) * k / n
            m = np.hypot(X - x, Z - z) < w
            for u, v in zip(*np.nonzero(m)):
                if mine[u, v] and not bed[u, v] and g[u, v] <= G + 9: a.v[u, g[u, v], v] = V(name if r.random() < 0.75 else "gravel"); taken[u, v] = True


lane([(82, 206), (84, 160), (88, 128), (SX + 6, 112)]); lane([(86, 146), (106, 146)]); lane([(128, 146), (190, 140)]); lane([(150, 143), (158, 110), (PX_, PZ + 28)]); lane([(150, 144), (146, 190)])


# bare rock where the stream has cut into the hills
for u, v in zip(*np.nonzero((sd < 7) & (g > G + 1) & mine)):
    if beach[u, v]: continue
    for y in range(G - 1, g[u, v] + (sd[u, v] < 3.5)): a.v[u, y, v] = V("mossy_stone" if n3_[u, v] > 0.5 else "stone")
# ---- the red bridge
def bridge(z, x0, x1):
    m = (x0 + x1) / 2
    for x in range(x0, x1 + 1):
        y = G + int(round(3.2 * (1 - ((x - m) / ((x1 - x0) / 2)) ** 2) + 0.2))
        a.box(x, y + 1, z - 2, x, y + 6, z + 2, "air"); a.box(x, y, z - 1, x, y, z + 1, "spruce_planks"); a.box(x, y, z - 2, x, y + 1, z - 2, "red_lacquer"); a.box(x, y, z + 2, x, y + 1, z + 2, "red_lacquer")
        if x in (x0, x1, int(m)): a.box(x, y + 2, z - 2, x, y + 2, z - 2, "dark_beam"); a.box(x, y + 2, z + 2, x, y + 2, z + 2, "dark_beam")
    taken[x0 - 1:x1 + 2, z - 3:z + 4] = True


sx = int(strx[0, 146]); bridge(146, sx - 9, sx + 9)
sx = int(strx[0, 186]); a.box(sx - 6, G + 1, 185, sx + 6, G + 1, 186, "driftwood"); a.box(sx - 7, G + 1, 185, sx - 7, G + 1, 186, "driftwood")


# ---- houses with steep thatch
def flat(x, z, w, d, y):
    a.box(x - 1, G - 4, z - 1, x + w, y - 1, z + d, "cobblestone"); a.box(x - 1, y, z - 1, x + w, y + 26, z + d, "air"); taken[max(0, x - 3):x + w + 3, max(0, z - 3):z + d + 3] = True


homes = ((92, 154, 9, 13, "w", "z"), (92, 174, 10, 14, "w", "z"), (134, 150, 13, 9, "n", "x"), (166, 146, 14, 10, "n", "x"), (131, 164, 9, 12, "e", "z"), (152, 160, 9, 13, "w", "z"), (152, 180, 10, 12, "w", "z"), (134, 124, 12, 9, "s", "x"), (168, 122, 13, 9, "s", "x"), (92, 124, 11, 9, "s", "x"))
for k, (x, z, w, d, door, al) in enumerate(homes):
    y = G + 1; flat(x, z, w, d, y)
    top = house(a, x, y, z, w, d, 1, "timber_frame" if k % 3 else "spruce_planks", "roof_thatch", seed=k, door=door, lit=0.8, beam="dark_beam", base="cobblestone", window="cottage_window", steep=2, thick=2, chimney=False, over=2, fh=4, floor="spruce_planks", inside=True)
    a.box(x + 1, y - 1, z + 1, x + w - 2, y - 1, z + d - 2, "spruce_planks")
    # a window high in each gable, a hearth, mats
    if al == "z":
        for q in (z, z + d - 1): a.box(x + w // 2, top + 2, q, x + w // 2, top + 3, q, "cottage_window_lit")
    else:
        for q in (x, x + w - 1): a.box(q, top + 2, z + d // 2, q, top + 3, z + d // 2, "cottage_window_lit")
    a.box(x + w // 2 - 1, y - 1, z + d // 2 - 1, x + w // 2 + 1, y - 1, z + d // 2 + 1, "hay_bale"); a.box(x + w // 2, y - 1, z + d // 2, x + w // 2, y - 1, z + d // 2, "cinder")
    m = {"n": (x + w // 2 + 1, z - 1), "s": (x + w // 2 + 1, z + d), "w": (x - 1, z + d // 2 + 1), "e": (x + w, z + d // 2 + 1)}[door]
    a.box(m[0], y + 2, m[1], m[0], y + 2, m[1], "paper_lantern")
p.chest(a, homes[3][0] + 1, G + 1, homes[3][1] + homes[3][3] - 2, "settlement", "crate")


# ---- gates and the long stair up to the shrine
def gate(x, z, y, h=6, half=3, big=False):
    for s in (-1, 1): a.box(x + s * half, y - 2, z, x + s * half, y + h, z, "red_lacquer"); a.box(x + s * half, y, z, x + s * half, y, z, "black_iron")
    a.box(x - half - 1, y + h - 2, z, x + half + 1, y + h - 2, z, "red_lacquer"); a.box(x - half - 2, y + h, z, x + half + 2, y + h, z, "red_lacquer"); a.box(x - half - 2, y + h + 1, z, x + half + 2, y + h + 1, z, "dark_beam")
    if big: a.box(x - half - 3, y + h + 1, z, x - half - 3, y + h + 2, z, "dark_beam"); a.box(x + half + 3, y + h + 1, z, x + half + 3, y + h + 2, z, "dark_beam"); a.box(x, y + h - 1, z, x, y + h - 1, z, "gold_block")


z, y, k = SZ + 15, TOPH, 0
while True:
    land = k % 9 == 8        # a landing now and then
    a.box(SX - 2, y - 3, z, SX + 2, y, z, "grey_ashlar" if k % 2 else "mossy_ashlar"); a.box(SX - 2, y + 1, z, SX + 2, y + 8, z, "air")
    for s in (-3, 3):
        if gy(SX + s, z) < y: a.box(SX + s, y - 3, z, SX + s, y, z, "mossy_stone")
        elif k % 2 == 0: a.box(SX + s, gy(SX + s, z), z, SX + s, gy(SX + s, z), z, "mossy_stone")
    taken[SX - 5:SX + 6, z] = True
    if k % 3 == 1: gate(SX, z, y + 1, 6)
    if not land: y -= 1
    z += 1; k += 1
    if y <= G or z > 128: break
gate(SX, min(z + 3, 122), G + 1, 9, 5, True)
lane([(SX, z), (SX + 6, 112)]) if z < 112 else None
# ---- the shrine on top
a.box(SX - 16, TOPH, SZ - 16, SX + 16, TOPH, SZ + 14, "gravel"); a.box(SX - 2, TOPH, SZ - 8, SX + 2, TOPH, SZ + 15, "path_stones"); a.box(SX - 16, TOPH + 1, SZ - 16, SX + 16, TOPH + 30, SZ + 14, "air"); taken[SX - 18:SX + 19, SZ - 18:SZ + 18] = True
for s in (-1, 1):
    a.box(SX + s * 5, TOPH + 1, SZ + 10, SX + s * 5, TOPH + 2, SZ + 10, "grey_ashlar"); a.box(SX + s * 5, TOPH + 3, SZ + 10, SX + s * 5, TOPH + 3, SZ + 10, "street_lantern"); a.box(SX + s * 5, TOPH + 4, SZ + 10, SX + s * 5, TOPH + 4, SZ + 10, "slate")
a.box(SX - 9, TOPH + 1, SZ - 13, SX + 9, TOPH + 2, SZ + 1, "grey_ashlar"); a.box(SX - 8, TOPH + 2, SZ - 12, SX + 8, TOPH + 2, SZ, "spruce_planks"); a.box(SX - 2, TOPH + 1, SZ + 2, SX + 2, TOPH + 1, SZ + 2, "grey_ashlar")
a.room(SX - 6, TOPH + 3, SZ - 11, SX + 6, TOPH + 8, SZ - 3, "plaster_white", None, None)
for x in (-8, -4, 4, 8):
    for q in (SZ - 13, SZ): a.box(SX + x, TOPH + 3, q if abs(x) < 9 else q, SX + x, TOPH + 8, q, "red_lacquer") if q == SZ else None
for x in (-6, -2, 2, 6): a.box(SX + x, TOPH + 3, SZ - 3, SX + x, TOPH + 8, SZ - 3, "red_lacquer"); a.box(SX + x, TOPH + 3, SZ - 11, SX + x, TOPH + 8, SZ - 11, "red_lacquer")
a.box(SX - 1, TOPH + 3, SZ - 3, SX + 1, TOPH + 6, SZ - 3, "air")
for q in range(3): a.box(SX - 11 + q, TOPH + 9 + q // 1, SZ - 15 + q, SX + 11 - q, TOPH + 9 + q, SZ + 3 - q, "roof_slate")
a.box(SX - 8, TOPH + 9, SZ - 12, SX + 8, TOPH + 11, SZ, "spruce_planks"); a.gable(SX - 8, TOPH + 12, SZ - 12, SX + 8, SZ, "roof_slate", "plaster_white", "x", 0, 1)
a.box(SX - 5, TOPH + 9, SZ - 10, SX + 5, TOPH + 9, SZ - 4, "air"); a.box(SX - 10, TOPH + 9, SZ + 3, SX - 10, TOPH + 9, SZ + 3, "roof_slate")
for s in (-1, 1): a.box(SX + s * 3, TOPH + 8, SZ - 1, SX + s * 3, TOPH + 8, SZ - 1, "paper_lantern"); a.box(SX + s * 4, TOPH + 3, SZ - 10, SX + s * 4, TOPH + 3, SZ - 10, "lantern")
a.box(SX - 1, TOPH + 3, SZ - 10, SX + 1, TOPH + 3, SZ - 10, "red_lacquer"); a.box(SX, TOPH + 4, SZ - 10, SX, TOPH + 4, SZ - 10, "gold_block")
p.chest(a, SX, TOPH + 3, SZ - 8, "ancient", "chest")
# ---- the pagoda: five roofs, a winding stair, a view from the top
y0 = G + 9; a.box(PX_ - 8, y0 - 2, PZ - 8, PX_ + 8, y0 + 1, PZ + 8, "grey_ashlar"); a.box(PX_ - 8, y0 + 2, PZ - 8, PX_ + 8, H - 1, PZ + 8, "air"); taken[PX_ - 11:PX_ + 12, PZ - 11:PZ + 12] = True
y = y0 + 1
for f, h in enumerate((8, 7, 7, 6, 6)):
    n = 11 - f
    b = 6 - (f + 1) // 2 if f else 6
    b = (6, 5, 5, 4, 4)[f]
    a.room(PX_ - b, y + 1, PZ - b, PX_ + b, y + h - 1, PZ + b, "plaster_white", None, None); a.box(PX_ - b, y, PZ - b, PX_ + b, y, PZ + b, "spruce_planks")
    for u in (-b, -b // 2, b // 2, b):
        for v in (-b, b): a.box(PX_ + u, y + 1, PZ + v, PX_ + u, y + h - 1, PZ + v, "red_lacquer"); a.box(PX_ + v, y + 1, PZ + u, PX_ + v, y + h - 1, PZ + u, "red_lacquer")
    for v in (-b, b): a.box(PX_ - 1, y + 2, PZ + v, PX_ + 1, y + 3, PZ + v, "cottage_window_lit"); a.box(PX_ + v, y + 2, PZ - 1, PX_ + v, y + 3, PZ + 1, "cottage_window_lit")
    e = b + 3
    a.walls(PX_ - e, y + h, PZ - e, PX_ + e, y + h, PZ + e, "roof_slate", 3); a.walls(PX_ - e + 2, y + h + 1, PZ - e + 2, PX_ + e - 2, y + h + 1, PZ + e - 2, "roof_slate", 3)
    for u in (-e, e):
        for v in (-e, e): a.box(PX_ + u, y + h + 1, PZ + v, PX_ + u, y + h + 1, PZ + v, "roof_slate"); a.box(PX_ + u, y + h - 1, PZ + v, PX_ + u, y + h - 1, PZ + v, "paper_lantern")
    y += h
a.box(PX_ - 3, y, PZ - 3, PX_ + 3, y, PZ + 3, "spruce_planks"); a.hip(PX_ - 4, y + 2, PZ - 4, PX_ + 4, PZ + 4, "roof_slate", 0, 1); a.box(PX_, y + 6, PZ, PX_, y + 12, PZ, "gold_block"); a.box(PX_ - 4, y + 1, PZ - 4, PX_ + 4, y + 1, PZ + 4, "roof_slate")
a.box(PX_ - 2, y - 4, PZ - 2, PX_ + 2, y - 1, PZ + 2, "air")
a.spiral(PX_, PZ, y0 + 1, y - 4, "spruce_planks", 1, "dark_beam")
a.box(PX_ - 1, y0 + 2, PZ + 6, PX_ + 1, y0 + 4, PZ + 6, "air"); a.flight(PX_, y0 + 1, PZ + 9, 0, 1, 10, "grey_ashlar", 2, -1, G - 1)
p.chest(a, PX_ + 3, y - 3, PZ + 3, "settlement", "chest")
# ---- the hot spring
bx, bz = 186, 100
m = np.hypot((X - bx) / 1.3, Z - bz) + (n2_ - 0.5) * 4
for u, v in zip(*np.nonzero((m < 9) & mine)):
    a.v[u, G - 2, v] = V("basalt"); a.v[u, G - 1:G + 3, v] = 1
    if m[u, v] < 6.5: a.v[u, G - 1, v] = V("water")
    else: a.v[u, G - 1:G + (m[u, v] > 7.7), v] = V("slate" if (u + v) % 3 else "stone")
    taken[u, v] = True
for k in range(7): t = k * 0.9; a.box(int(bx + math.cos(t) * 9.5), G, int(bz + math.sin(t) * 7.5), int(bx + math.cos(t) * 9.5) + 1, G + 1 + k % 2, int(bz + math.sin(t) * 7.5) + 1, "mossy_stone")
a.box(bx - 14, G + 1, bz - 2, bx - 14, G + 3, bz + 2, "bamboo_log"); a.box(bx - 14, G + 3, bz, bx - 14, G + 3, bz, "paper_lantern")
# ---- trees: cherries around houses and pagoda, maples on the hill, bamboo in the west, cedars at the back
for k in range(900):
    x, z = int(r.integers(9, W - 9)), int(r.integers(9, D - 9)); y = gy(x, z)
    if taken[x - 2:x + 3, z - 2:z + 3].any() or a.v[x, y, z] != V("grass_block"): continue
    near = min(np.hypot(x - PX_, z - PZ) - 6, np.hypot(x - 110, z - 150) - 10)
    if near < 26: a.tree(x, y + 1, z, 0.85 + r.random() * 0.3, "cherry_log", "cherry_leaves", k); gap = 5
    elif x < 40 and z < 116 and z > 60:
        h = int(r.integers(9, 15)); a.box(x, y + 1, z, x, y + h, z, "bamboo_log"); gap = 1
        for q in range(h - 5, h + 2, 2): a.box(x - 1, y + q, z, x + 1, y + q, z, "bamboo_leaves"); a.box(x, y + q, z - 1, x, y + q, z + 1, "bamboo_leaves")
        a.box(x, y + 1, z, x, y + h, z, "bamboo_log")
    elif np.hypot(x - SX, z - SZ) < 60: a.tree(x, y + 1, z, 0.8 + r.random() * 0.4, "maple_log", "maple_leaves", k); gap = 4
    elif k % 2:
        h = int(r.integers(12, 19)); gap = 4; a.box(x, y + 1, z, x, y + h, z, "spruce_log")
        for q in range(3, h + 2): a.cyl(x, y + q, z, max(0.4, (h + 2 - q) * 0.23 + (0.8 if q % 2 else 0)), y + q, "spruce_leaves")
        a.box(x, y + 1, z, x, y + h - 1, z, "spruce_log")
    else: continue
    taken[x - gap:x + gap + 1, z - gap:z + gap + 1] = True
for x, z in zip(*np.nonzero(mine)):
    y = g[x, z] + 1
    if a.v[x, y, z] > 1 or a.v[x, y - 1, z] != V("grass_block"): continue
    q = r.random(); c = np.hypot(x - PX_, z - PZ) < 30 or np.hypot(x - 110, z - 150) < 34
    n = "cherry_petals" if c and q < 0.16 else "tall_grass" if q < 0.1 else "fern" if q < 0.13 else "fallen_leaves" if q < 0.2 and np.hypot(x - SX, z - SZ) < 60 else None
    if n: a.v[x, y, z] = V(n)
p.pad(110, 50, flags="keep_plants")
