"""A harbour town climbing the hill in rings: painted houses with red roofs, a fountain square, a church, a lighthouse,
terraces with vines and cypresses, and an observatory at the top. Kept in good order by nobody at all."""
from town import *

p = Place("earth_riviera_town", "Riviera Harbour Town", "earth", lat=43.75, lon=7.4, shift=(0, 60), r=128, kind="settlement", loot="settlement", lights=60,
          text="Every lamp is lit and every door is open. Supper is on the square, and there is always one more chair.")
W, D, H, G = 240, 230, 110, 14
a = p.piece("town", W, H, D, sit="sea", y=-G, base="stone")
V = p.num
r = rng("riv")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
cx, cz = 118, 150          # middle of the harbour basin
n1, n2_ = noise2(W, D, 30, "h"), noise2(W, D, 8, "h2")
R = np.sqrt(((X - cx) / 1.12) ** 2 + (Z - cz) ** 2)
north = Z < cz + 26 + (n1 - 0.5) * 16
RING, UP, Q0 = 15, 6, 44
ring = np.floor((R - Q0) / RING)
side = np.clip((np.minimum(X, W - 1 - X) - 4) / 50, 0, 1) * np.clip((Z - 4) / 34, 0, 1)
crest = np.where(ring < 0, 0, np.minimum(ring, 7) * UP)
hill = crest * np.clip(side * 1.15, 0, 1) * np.clip((cz + 30 - Z) / 46, 0, 1)
hill = np.where(ring <= 0, 0, np.round(hill))
g = np.where(north & (R > 30), G + 3 + hill, 0)
g = np.where((R <= 30) | ~north, np.clip(G - 3 - np.minimum(R * 0, 8) - (Z - cz + 20) * 0.05, 4, G - 3), g)
beach = ~north & (Z < cz + 34 + (n1 - 0.5) * 16) & (np.abs(X - cx) > 46)
g = np.where(beach, G + 1 - (Z - cz - 26) * 0.2, g).astype(int)
edge = np.minimum(np.minimum(X, W - 1 - X), Z) + (n2_ - 0.5) * 9
mine = (edge > 5) | (g < G)
for y in range(0, H):
    lay = a.v[:, y]
    lay[mine & (g >= y)] = V("stone")
    lay[mine & (g < y) & (y < G)] = V("water")
    if G - 1 < y < G + 62: lay[mine & (g < y)] = 1
xs, zs = np.nonzero(mine & (g >= G + 3)); a.v[xs, g[xs, zs], zs] = V("grass_block")
for k in (1, 2): a.v[xs, g[xs, zs] - k, zs] = V("dirt")
xs, zs = np.nonzero(mine & (g < G + 3)); a.v[xs, g[xs, zs], zs] = V("sand")
gy = lambda x, z: int(g[min(W - 1, max(0, int(x))), min(D - 1, max(0, int(z)))])
frac = (R - Q0) / RING - ring
up = np.zeros((W, D), bool)  # walls that hold the terraces
for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)): up |= (np.roll(g, sh, ax) < g - 1)
up &= mine & (g > G + 2) & (edge > 8)
xs, zs = np.nonzero(up)
for x, z in zip(xs, zs):
    lo = min(gy(x - 1, z), gy(x + 1, z), gy(x, z - 1), gy(x, z + 1)); a.v[x, max(0, lo - 1):g[x, z] + 1, z] = V("limestone_bricks" if (x // 9 + z // 9) % 3 else "stone_bricks")
lane = mine & (g >= G + 3) & (ring >= 0) & (ring < 7) & (frac < 0.27) & (edge > 12)
square = mine & (g == G + 3) & (R < Q0 + RING) & (R > 30)
def paint(m, names, w):
    xs, zs = np.nonzero(m); a.v[xs, g[xs, zs], zs] = r.choice([V(n) for n in names], len(xs), p=w)
paint(lane, ("path_stones", "cobblestone", "gravel"), (0.6, 0.28, 0.12)); paint(square, ("polished_limestone", "limestone_bricks", "path_stones"), (0.7, 0.2, 0.1))
quay = north & (R > 30) & (R < 32.5); paint(quay, ("limestone_bricks",), (1,))
for y in range(2, G + 4): a.v[:, y][quay] = V("limestone_bricks")
# ---- stairs up through the rings, like spokes
taken = lane | square | (g < G + 3) | ~mine | up
spokes = [math.radians(d) for d in (198, 226, 252, 281, 310, 341)]
for b in spokes:
    for k in range(int((Q0 + 2) * 2), int((Q0 + RING * 7.2) * 2)):
        q = k / 2
        x, z = cx + math.cos(b) * q * 1.12, cz + math.sin(b) * q
        if not (6 < x < W - 6 and 6 < z): break
        for w in (-1.5, -0.5, 0.5, 1.5):
            xx, zz = int(round(x - math.sin(b) * w)), int(round(z + math.cos(b) * w))
            t = q - Q0; f = t / RING - math.floor(t / RING)
            here, below = gy(xx, zz), gy(cx + math.cos(b) * (q - RING * 0.75) * 1.12, cz + math.sin(b) * (q - RING * 0.75))
            nxt = gy(cx + math.cos(b) * (q + 7) * 1.12, cz + math.sin(b) * (q + 7))
            y = here
            if nxt > here: y = here + int(max(0, 7 - ((math.ceil(t / RING) * RING) - t)) * (nxt - here) / 7)
            a.box(xx, here - 1, zz, xx, y, zz, "limestone_bricks"); a.box(xx, y + 1, zz, xx, y + 4, zz, "air")
            taken[max(0, xx - 1):xx + 2, max(0, zz - 1):zz + 2] = True

# ---- special buildings first
def flat(x, z, w, d, y, name="limestone_bricks"):
    a.box(x - 1, G - 2, z - 1, x + w, y - 1, z + d, name); a.box(x - 1, y, z - 1, x + w, y + 24, z + d, "air"); taken[max(0, x - 2):x + w + 2, max(0, z - 2):z + d + 2] = True


fountain(a, cx, G + 4, 100, 5, "polished_limestone"); taken[cx - 9:cx + 10, 90:110] = True
# church on the third ring, straight above the square
sx, sz = cx - 9, 50; y = gy(cx, 66) + 1
flat(sx, sz - 6, 19, 30, y)
a.room(sx, y, sz, sx + 14, y + 11, sz + 23, "plaster_cream", "polished_limestone", None)
for q in range(sz + 3, sz + 22, 5): a.box(sx, y + 4, q, sx, y + 8, q + 1, "cottage_window_lit"); a.box(sx + 14, y + 4, q, sx + 14, y + 8, q + 1, "cottage_window_lit")
a.gable(sx, y + 12, sz, sx + 14, sz + 23, "roof_tile_red", "plaster_cream", "z"); a.box(sx + 6, y, sz + 23, sx + 8, y + 4, sz + 23, "air")
for u in range(-2, 3):
    for v in range(-2, 3):
        if u * u + v * v < 6: a.box(sx + 7 + u, y + 9 + v, sz + 23, sx + 7 + u, y + 9 + v, sz + 23, "purple_glass" if (u + v) % 2 else "cottage_window_lit")
a.cyl(sx + 7, y, sz + 1, 6, y + 13, "plaster_cream", inner=5); a.box(sx + 2, y, sz + 1, sx + 12, y + 10, sz + 6, "air"); a.dome(sx + 7, y + 14, sz + 1, 6.4, "roof_tile_red", 6, 1.2); a.box(sx + 7, y + 20, sz + 1, sx + 7, y + 23, sz + 1, "gold_block")
for q in range(sz + 7, sz + 20, 3): a.box(sx + 3, y, q, sx + 5, y, q, "oak_planks"); a.box(sx + 9, y, q, sx + 11, y, q, "oak_planks")
a.box(sx + 6, y, sz - 1, sx + 8, y, sz - 1, "limestone_bricks"); a.box(sx + 7, y + 7, sz + 12, sx + 7, y + 7, sz + 12, "lantern")
tower_house(a, sx + 15, y, sz + 14, 7, 30, "plaster_cream", "roof_tile_red", "limestone_bricks")
a.box(sx + 4, y, sz - 2, sx + 10, y + 7, sz, "air"); a.box(sx + 6, y, sz - 1, sx + 8, y, sz - 1, "limestone_bricks")
p.chest(a, sx + 7, y, sz - 2, "settlement", "chest")
# observatory on the crown of the hill
ox, oz = 60, 34; oy = gy(ox, oz) + 1
flat(ox - 10, oz - 10, 21, 21, oy)
a.cyl(ox, oy, oz, 9, oy + 7, "plaster_white", inner=8); a.cyl(ox, oy - 1, oz, 9, oy - 1, "polished_limestone"); a.cyl(ox, oy + 8, oz, 9.6, oy + 8, "green_copper", inner=7.4)
a.dome(ox, oy + 9, oz, 9, "green_copper", 9, 1.2); a.box(ox - 1, oy + 11, oz, ox + 1, oy + 19, oz + 10, "air"); a.box(ox - 1, oy, oz + 7, ox + 1, oy + 2, oz + 10, "air")
a.line((ox, oy + 4, oz - 3), (ox, oy + 14, oz + 7), "white_steel", 1); a.box(ox - 1, oy, oz - 4, ox + 1, oy + 3, oz - 2, "old_steel")
p.chest(a, ox + 5, oy, oz, "science", "chest")
# lighthouse at the end of the mole
mole = [(cx + 34 + k * 0.62, cz + 8 + k) for k in range(0, 52)]
for x, z in mole: a.box(int(x) - 2, 2, int(z) - 2, int(x) + 2, G + 2, int(z) + 2, "stone_bricks"); 
for x, z in mole: a.box(int(x) - 1, G + 2, int(z) - 1, int(x) + 1, G + 2, int(z) + 1, "path_stones")
lx, lz = int(mole[-1][0]), int(mole[-1][1])
a.cyl(lx, 2, lz, 7, G + 2, "stone_bricks")
for k in range(26):
    rr = 4.4 - k * 0.055
    a.cyl(lx, G + 3 + k, lz, rr, G + 3 + k, "plaster_white" if (k // 5) % 2 == 0 else "red_wool", inner=rr - 1)
    b = k * 0.62
    for j in range(3): a.box(int(round(lx + math.cos(b + j * 0.3) * 1.9)), G + 3 + k, int(round(lz + math.sin(b + j * 0.3) * 1.9)), int(round(lx + math.cos(b + j * 0.3) * 1.9)), G + 3 + k, int(round(lz + math.sin(b + j * 0.3) * 1.9)), "oak_planks")
a.cyl(lx, G + 29, lz, 5, G + 29, "polished_limestone", inner=3.0); a.cyl(lx, G + 30, lz, 5, G + 30, "girder_steel", inner=4.2)
a.box(lx, G + 3, lz, lx, G + 31, lz, "dark_beam"); a.box(lx - 1, G + 31, lz - 1, lx + 1, G + 32, lz + 1, "lamp"); a.cyl(lx, G + 34, lz, 3, G + 34, "red_wool"); a.cyl(lx, G + 35, lz, 1.6, G + 35, "red_wool")
for q in ((2, 2), (-2, 2), (2, -2), (-2, -2)): a.box(lx + q[0], G + 30, lz + q[1], lx + q[0], G + 33, lz + q[1], "white_steel")
a.box(lx - 1, G + 3, lz - 5, lx, G + 5, lz - 3, "air")
p.chest(a, lx + 2, G + 3, lz + 1, "shipwreck", "crate")
# ---- houses along the rings, each looking down to the water
cols = ["plaster_white", "plaster_cream", "plaster_ochre", "plaster_rose", "plaster_blue", "plaster_cream", "plaster_ochre", "worn_limestone"]
seed, tops = 0, []
for k in range(0, 7):
    q = Q0 + RING * (k + 0.68)
    n = int(q * math.pi / 4)
    for j in range(n * 2):
        b = math.pi + math.pi * (j + 0.5) / (n * 2)
        x0, z0 = cx + math.cos(b) * q * 1.12, cz + math.sin(b) * q
        for w, d in ((10, 9), (8, 9), (9, 8), (7, 8), (7, 7)):
            x, z = int(round(x0 - w / 2)), int(round(z0 - d / 2))
            if x < 14 or z < 14 or x + w > W - 14 or z + d > cz + 10: continue
            if taken[x:x + w, z:z + d].any(): continue
            s = g[x:x + w, z:z + d]
            if s.max() - s.min() > (1 if d > 7 else 2): continue
            y = int(s.max()) + 1
            seed += 1
            fl = 3 if k < 2 and r.random() < 0.6 else (2 if r.random() < 0.75 else 1)
            dr = "s" if abs(math.cos(b)) < 0.7 else ("e" if math.cos(b) < 0 else "w")
            sh = "flat" if r.random() < 0.16 else ("hip" if r.random() < 0.3 else "gable")
            t = house(a, x, y, z, w, d, fl, cols[int(r.integers(0, 8))], "roof_tile_red" if r.random() < 0.8 else "roof_tile_brown", seed, dr, 0.55, shape=sh, trim="limestone_bricks" if r.random() < 0.4 else None, base="limestone_bricks")
            if sh == "flat": solar(a, x + 2, t + 1, z + 2, w - 4, 3)
            taken[x - 1:x + w + 1, z - 1:z + d + 1] = True
            tops.append((x, y, z, w, d, dr))
            if r.random() < 0.35:  # shade over the door
                c = "awning_red" if r.random() < 0.5 else "awning_blue"
                if dr == "s": a.box(x + 1, y + 3, z + d, x + w - 2, y + 3, z + d, c)
                elif dr == "e": a.box(x + w, y + 3, z + 1, x + w, y + 3, z + d - 2, c)
                else: a.box(x - 1, y + 3, z + 1, x - 1, y + 3, z + d - 2, c)
            break
q = tops[len(tops) // 2]; p.chest(a, q[0] + 1, q[1], q[2] + q[4] - 2, "settlement", "crate")
# ---- the square: stalls, lanterns on strings, banners
for i, (x, z, c, al) in enumerate(((cx - 26, 99, "awning_red", "x"), (cx - 34, 106, "awning_blue", "z"), (cx + 20, 98, "awning_blue", "x"), (cx + 32, 106, "awning_red", "z"), (cx + 13, 104, "gold_awning", "x"), (cx - 17, 105, "gold_awning", "x"))):
    if a.v[x, G + 4, z] < 2: stall(a, x, G + 4, z, c, al, (["hay_bale", "barrel", "crate", "crate"][i % 3], "bookshelf"))
posts = [(cx + int(math.cos(b) * 37 * 1.12), cz + int(math.sin(b) * 37)) for b in np.linspace(math.pi + 0.12, 2 * math.pi - 0.12, 13)]
for x, z in posts: a.box(x, G + 4, z, x, G + 8, z, "dark_beam"); a.box(x, G + 9, z, x, G + 9, z, "street_lantern")
for q0, q1 in zip(posts, posts[1:]): rope_lights(a, (q0[0], G + 9, q0[1]), (q1[0], G + 9, q1[1]), 2)
for k in range(110):  # lamps, pots and trees along the lanes
    x, z = int(r.integers(12, W - 12)), int(r.integers(12, cz))
    if lane[x, z] and a.v[x, g[x, z] + 1, z] < 2 and a.v[x, g[x, z], z] > 1:
        nb = [(x + i, z + j) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if a.v[x + i, g[x, z] + 2, z + j] > 1]
        if nb: a.box(x, g[x, z] + 1, z, x, g[x, z] + 1, z, "dark_beam" if k % 3 == 0 else "oak_leaves"); (a.box(x, g[x, z] + 2, z, x, g[x, z] + 2, z, "street_lantern") if k % 3 == 0 else None)
free = mine & ~taken & (g > G + 3)
for k in range(420):  # cypresses, olives and rows of vines where nothing was built
    x, z = int(r.integers(9, W - 9)), int(r.integers(8, cz + 10))
    if not free[x - 1:x + 2, z - 1:z + 2].all() or (a.v[x - 1:x + 2, g[x, z] + 1:g[x, z] + 4, z - 1:z + 2] > 1).any(): continue
    if k % 3 == 0: a.cypress(x, g[x, z] + 1, z, int(r.integers(8, 14)), "cypress_leaves", "cypress_log")
    elif k % 3 == 1: a.tree(x, g[x, z] + 1, z, 0.55 + r.random() * 0.2, seed=k)
    else: a[x, g[x, z] + 1, z] = ["lavender", "wildflower", "poppy"][k % 9 // 3]
    free[x - 2:x + 3, z - 2:z + 3] = False
a.vines(0.02, 3, 5, (slice(None), slice(G + 3, H), slice(0, cz)))
for k in range(16):  # palms and tables along the quay
    b = math.pi * (1.03 + 0.94 * k / 15); x, z = int(cx + math.cos(b) * 50 * 1.12), int(cz + math.sin(b) * 50)
    if (a.v[x - 2:x + 3, G + 4:G + 7, z - 2:z + 3] < 2).all() and g[x, z] == G + 3:
        if k % 2: a.box(x, G + 3, z, x, G + 3, z, "grass_block"); a.palm(x, G + 4, z, 8 + k % 3, k)
        else: a.box(x, G + 4, z, x, G + 5, z, "oak_planks"); a.box(x - 1, G + 6, z - 1, x + 1, G + 6, z + 1, ["gold_awning", "awning_red", "awning_blue"][k // 2 % 3])
# ---- boats at their moorings
for x, z, l, al, h, m in ((cx - 18, cz - 12, 9, "z", "plaster_blue", 0), (cx - 9, cz - 20, 9, "z", "red_wool", 0), (cx + 4, cz - 21, 11, "z", "plaster_white", 10), (cx + 15, cz - 14, 9, "z", "plaster_ochre", 0), (cx - 20, cz + 8, 13, "x", "dark_beam", 13), (cx + 2, cz + 26, 9, "x", "green_wool", 0), (cx - 40, cz + 48, 15, "x", "plaster_white", 15)):
    boat(a, x, G - 1, z, l, al, h, m)
for x in (cx - 13, cx + 10): a.box(x, G + 1, cz - 30, x + 1, G + 1, cz - 12, "driftwood"); a.box(x, 5, cz - 13, x, G, cz - 13, "dark_beam")
p.pad(118, 40, y=99, at=(0, -40)); p.pad(75, 30, y=86, flags="seabed", at=(0, 95)); p.pad(60, 30, y=85, flags="seabed", at=(0, 150))
