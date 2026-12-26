"""Los Angeles: white letters on a dry hill, one of them lying on its face. A picture palace with its last film still in the machine, a street that is only fronts,
a knot of motorways with everyone still on their way home, an observatory, a pier, and a black pool that never lets go."""
from town import *
from city import Building, Ground, front, mounds, street_things

p = Place("earth_los_angeles", "Los Angeles", "earth", lat=33.95, lon=-118.35, shift=(-6, 70), r=222, kind="city", loot="city", lights=40,
          text="Everybody here was about to be somebody.")
W, D, H, S = 350, 300, 150, 14
a = p.piece("city", W, H, D, sit="fixed", y=100 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "la", edge=12, rough=32)
X, Z, r = g.X, g.Z, rng("la")
XS, ZS = np.array([92, 136, 180, 224, 268, 312]), np.array([98, 140, 182, 224, 266])
HF = g.relief(mounds((96, 40, 34, 66), (150, 34, 40, 66), (210, 32, 36, 62), (268, 44, 38, 68)), XS, np.array([20, 98, 140, 182, 224, 266]), soft=22); lay = g.top
SH = lambda z: 40 + 4 * np.sin(z / 26.0)                         # where the sand starts
sea = (X < SH(Z)) & (Z > 150); g.town &= ~sea; g.taken |= sea; a.v[sea[:, None, :] & np.ones((1, H, 1), bool)] = 0
beach = (X < SH(Z) + 32) & (Z > 144); hill = (HF > S) | (Z < 90)
studio = (X > 98) & (X < 175) & (Z > 188) & (Z < 262); tar = (X > 230) & (X < 262) & (Z > 230) & (Z < 260); stack_ = (np.hypot(X - 224, Z - 182) < 32)
road = np.zeros((W, D), bool)
for c in XS: road |= np.abs(X - c) < 3.4
for c in ZS: road |= np.abs(Z - c) < 3.4
road |= np.abs(X - (SH(Z) + 38)) < 3.2; road &= ~beach & ~(hill & (Z < 92)) & ~studio & (X > 60)
g.streets(road, "asphalt", 2, "pavement"); g.taken |= beach | hill | studio | tar | stack_
g.lay(beach, "sand"); g.lay(road & ((np.abs(Z[:, :, None] - ZS) < 0.6).any(axis=2) & (X % 6 < 3) | (np.abs(X[:, :, None] - XS) < 0.6).any(axis=2) & (Z % 6 < 3)), "asphalt_line")
lay(hill & (noise2(W, D, 9, "dry") > 0.5) & (HF > S), "steppe_grass"); lay(hill & (noise2(W, D, 6, "dr2") > 0.68) & (HF > S), "coarse_dirt")
dep = SH(Z) + 14 - X
for lim in (0, 9): m = beach & g.town & (dep > lim); a.v[:, S - (lim > 0)][m] = 1; a.v[:, S - 1 - (lim > 0)][m] = V("sand")

# ---- the road up the hill
def carve(f, n, w, name):
    """A track along f(t) -> x, z that climbs at most one block a step."""
    y0 = None; m = np.zeros((W, D), bool)
    for k in range(n + 1):
        x, z = f(k / n); y = int(HF[int(round(x)), int(round(z))]); y0 = y if y0 is None else y0 + int(np.clip(y - y0, -1, 1) if k % 3 == 0 else 0)
        q = (np.hypot(X - x, Z - z) < w) & ~m & g.town
        for i, j in zip(*np.nonzero(q)): h = HF[i, j]; a.v[i, S:y0, j] = V("stone"); a.v[i, y0, j] = V(name); a.v[i, y0 + 1:y0 + 5 + max(0, h - y0), j] = 1; HF[i, j] = y0
        m |= q
    return m
ox, oz = 268, 40; OF = int(HF[ox, oz]) - 3
trail = carve(lambda t: (300 - 46 * np.sin(t * np.pi * 2.5) * (1 - t * 0.55) - 32 * t, 92 - 34 * t), 330, 2.3, "gravel")

# ---- the letters
FONT = {"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"], "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."], "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"], "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."], "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"], "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."]}
for i, ch in enumerate("HOLLYWOOD"):
    x0 = 104 + i * 11; z = 57 + (i % 3); y0 = int(HF[x0:x0 + 8, z].max())
    if i == 4:                                                     # this one gave up
        for j, line in enumerate(FONT[ch]): [a.box(x0 + u, int(HF[x0 + u, z + 3 + j]) + 1, z + 3 + j, x0 + u, int(HF[x0 + u, z + 3 + j]) + 1, z + 3 + j, "plaster_white") for u, c in enumerate(line) if c == "#"]
        continue
    for j, line in enumerate(FONT[ch]):
        for u, c in enumerate(line):
            if c == "#" and not (i == 7 and j < 2 and u > 2): a.box(x0 + int(u * 1.6), y0 + 1 + int((6 - j) * 1.6), z, x0 + int(u * 1.6 + 1.2), y0 + 2 + int((6 - j) * 1.6), z, "plaster_white")
    for u in (0, 7): [a.box(x0 + u, int(HF[x0 + u, z]) + 1, z - 1, x0 + u, y0 + 9, z - 1, "rusty_steel")]; a.line((x0 + u, y0 + 8, z - 1), (x0 + u, int(HF[x0 + u, z - 5]), z - 5), "rusty_steel", 0.4)

# ---- the observatory
plat = (np.abs(X - ox) < 27) & (np.abs(Z - oz) < 15)
for y in range(S, OF + 1): a.v[:, y][plat & g.town] = V("stone" if y < OF else "path_stones")
for y in range(OF + 1, OF + 30): a.v[:, y][plat] = 1
lawn = plat & (Z > oz + 4) & (np.abs(X - ox) > 3); a.v[:, OF][lawn] = V("grass_block"); HF[plat] = OF
WH = "plaster_white"
a.room(ox - 22, OF, oz - 9, ox + 22, OF + 7, oz + 1, WH, "polished_marble"); a.windows(ox - 22, OF + 2, oz - 9, ox + 22, OF + 5, oz + 1, "office_window", 1, 4, 3, 9); a.walls(ox - 22, OF + 8, oz - 9, ox + 22, OF + 8, oz + 1, "limestone")
a.cyl(ox, OF, oz - 4, 9, OF + 11, WH); a.dome(ox, OF + 12, oz - 4, 9, "green_copper", 8, 1.3); a.cyl(ox, OF + 1, oz - 4, 7.6, OF + 12, "air"); a.cyl(ox, OF, oz - 4, 7.6, OF, "polished_marble"); a.box(ox - 1, OF + 12, oz - 4, ox + 1, OF + 21, oz + 6, "air"); a.box(ox - 2, OF + 1, oz + 1, ox + 2, OF + 5, oz + 6, "air"); [a.cyl(ox + s * 5, OF + 1, oz + 5, 1, OF + 9, WH) for s in (-1, 1)]
for s in (-1, 1):
    x = ox + s * 20; a.cyl(x, OF, oz - 4, 6, OF + 9, WH); a.dome(x, OF + 10, oz - 4, 6, "green_copper", 5, 1.3); a.cyl(x, OF + 1, oz - 4, 4.8, OF + 10, "air"); a.box(x - s * 6, OF + 1, oz - 5, x - s * 3, OF + 4, oz - 3, "air"); a.box(ox + s * 7, OF + 1, oz - 5, ox + s * 9, OF + 4, oz - 3, "air")
a.cyl(ox, OF + 1, oz - 4, 2.6, OF + 1, "red_lacquer"); a.box(ox, OF + 2, oz - 4, ox, OF + 4, oz - 4, "old_steel"); a.line((ox, OF + 5, oz - 6), (ox, OF + 13, oz + 1), "gold_block", 1.1)                  # the big telescope looks out through the slot
a.box(ox - 20, OF + 1, oz - 4, ox - 20, OF + 8, oz - 4, "gold_block"); a.box(ox - 20, OF + 2, oz - 4, ox - 20, OF + 2, oz - 4, "iron_block"); a.cyl(ox - 20, OF + 1, oz - 4, 2, OF + 1, "limestone", inner=1); a.cyl(ox + 20, OF + 4, oz - 4, 1.8, OF + 6, "azure_lamp"); a.box(ox + 20, OF + 1, oz - 4, ox + 20, OF + 3, oz - 4, "old_steel"); [a.box(ox + u, OF + 6, oz - 4, ox + u, OF + 6, oz - 4, "lamp") for u in (-12, 12)]
a.cone(ox, OF + 1, oz + 11, 2, OF + 9, WH, 0.8); a.box(ox, OF + 10, oz + 11, ox, OF + 10, oz + 11, "gold_block"); a.walls(ox - 26, OF + 1, oz - 14, ox + 26, OF + 1, oz + 14, WH)
a.box(ox - 2, OF + 1, oz + 14, ox + 2, OF + 4, oz + 14, "air")
for j in range(24):                                                 # steps from the last bend up to the terrace
    y = OF - j; z = oz + 15 + j
    if z >= D or y < HF[ox, z]: break
    a.box(ox - 2, S, z, ox + 2, y, z, "limestone"); a.box(ox - 2, y + 1, z, ox + 2, y + 6, z, "air")

# ---- a glass house on stilts, looking at all of it
sx, sz = 72, 62; F = int(HF[60:85, 50:70].max()) + 1; a.box(sx - 9, F, sz - 6, sx + 9, F, sz + 10, "limestone"); a.box(sx - 9, F + 1, sz - 6, sx + 9, F + 5, sz + 10, "air"); [a.box(sx + u, S, sz + v, sx + u, F - 1, sz + v, "white_steel") for u in (-8, 8) for v in (-5, 3, 9)]; a.box(sx - 9, F + 1, sz - 6, sx + 9, F + 4, sz + 2, "tower_glass"); a.box(sx - 8, F + 1, sz - 5, sx + 8, F + 4, sz + 1, "air"); a.box(sx - 11, F + 5, sz - 8, sx + 11, F + 5, sz + 4, "plaster_white"); a.box(sx - 9, F + 1, sz - 6, sx - 4, F + 4, sz - 6, "red_brick_old"); a.box(sx - 7, F, sz + 5, sx + 4, F, sz + 8, "water"); a.box(sx - 7, F - 1, sz + 5, sx + 4, F - 1, sz + 8, "azure_lamp"); a.box(sx, F + 1, sz + 2, sx + 1, F + 3, sz + 2, "air"); a.box(sx + 3, F + 1, sz - 3, sx + 6, F + 1, sz - 2, "orange_wool"); a.box(sx + 3, F + 1, sz - 4, sx + 6, F + 2, sz - 4, "orange_wool"); a.box(sx - 3, F + 4, sz - 1, sx - 3, F + 4, sz - 1, "lamp")
for j in range(40):
    y = F - 1 - j; x = sx + 10 + j; h = HF[x, sz + 6]
    a.box(x, S, sz + 5, x, y, sz + 7, "limestone") if y >= h else None; a.box(x, max(y, h) + 1, sz + 5, x, max(y, h) + 5, sz + 7, "air")
    if y < h: break
a.box(sx + 9, F + 1, sz + 5, sx + 9, F + 4, sz + 7, "air"); house_ = (sx - 6, F + 1, sz - 4)

# ---- the boulevard: a star for everyone, the picture palace, the tower of records
for x in range(98, 306, 5):
    for z in (93, 103):
        if g.walk[x, z]: a.box(x, S, z, x, S, z, "gold_block"); [a.box(x + u, S, z + v, x + u, S, z + v, "polished_slate") for u, v in ((1, 0), (-1, 0)) if g.walk[x + u, z + v]]
px, pz = 141, 104; a.box(px, S, pz, px + 33, S, pz + 34, "path_stones"); a.box(px, S + 1, pz + 9, px + 33, S + 17, pz + 34, "red_lacquer"); a.box(px + 1, S + 1, pz + 10, px + 32, S + 16, pz + 33, "air"); a.box(px, S + 18, pz + 9, px + 33, S + 18, pz + 34, "dark_beam")
for s in (0, 1): x = px + 1 + s * 26; a.room(x, S, pz, x + 5, S + 13, pz + 9, "sandstone_bricks", "path_stones"); a.hip(x, S + 14, pz, x + 5, pz + 9, "green_copper", 1, 1); [a.box(x + 2, y, pz - 1, x + 3, y, pz - 1, "lamp") for y in range(S + 3, S + 12, 2)]
for k in range(9): a.box(px + 6 + k, S + 14 + k + (k > 3) * k // 2, pz + 5, px + 27 - k, S + 14 + k + (k > 3) * k // 2 + 1, pz + 14, "green_copper")
a.box(px + 7, S + 1, pz + 5, px + 26, S + 13, pz + 8, "air"); [a.cyl(px + u, S + 1, pz + 6, 1.2, S + 13, "red_lacquer") for u in (9, 24)]; a.box(px + 11, S + 9, pz + 8, px + 22, S + 13, pz + 8, "gold_block"); a.box(px + 13, S + 10, pz + 7, px + 20, S + 12, pz + 7, "container_green"); a.box(px + 13, S + 1, pz + 9, px + 20, S + 6, pz + 9, "air"); [a.box(px + 9 + (k * 5) % 16, S, pz + 1 + (k * 3) % 5, px + 9 + (k * 5) % 16, S, pz + 1 + (k * 3) % 5, "limestone") for k in range(12)]
a.box(px + 4, S + 3, pz + 32, px + 29, S + 13, pz + 32, "plaster_white"); [a.box(px + 5 + u, S + 5 + v, pz + 31, px + 5 + u, S + 5 + v, pz + 31, c) for u, v, c in ((3, 1, "black_iron"), (4, 1, "black_iron"), (4, 2, "black_iron"), (4, 3, "black_iron"), (14, 1, "red_wool"), (14, 2, "red_wool"), (14, 3, "black_iron"), (19, 5, "yellow_wool"), (20, 5, "yellow_wool"), (19, 6, "yellow_wool"), (20, 6, "yellow_wool"))]
for z in range(pz + 14, pz + 29, 2): [a.box(px + u, S + 1, z, px + v, S + 1, z, "red_wool") for u, v in ((3, 14), (19, 30))]
[a.box(px + s, S + 6, z, px + s, S + 6, z, "paper_lantern") for s in (1, 32) for z in range(pz + 13, pz + 31, 6)]; a.box(px + 1, S + 8, pz + 10, px + 32, S + 8, pz + 13, "dark_beam"); a.box(px + 15, S + 9, pz + 11, px + 18, S + 10, pz + 12, "black_iron"); a.box(px + 16, S + 10, pz + 13, px + 17, S + 10, pz + 13, "lamp")
for j in range(8): a.box(px + 2 + j, S + 1, pz + 10, px + 2 + j, S + 1 + j, pz + 11, "dark_beam"); a.box(px + 2 + j, S + 2 + j, pz + 10, px + 2 + j, S + 5 + j, pz + 11, "air")
g.take(px, pz, 34, 35, 1)
rx, rz = 200, 119                                                   # thirteen records on a needle
for f in range(12): y = S + 1 + f * 4; a.cyl(rx, y, rz, 11, y + 3, "office_window" if f else "glass", inner=10); a.cyl(rx, y, rz, 10, y + 3, "dark_concrete"); a.cyl(rx, y + 3, rz, 12.6, y + 3, WH); [a.box(round(rx + 11 * np.cos(t)), y, round(rz + 11 * np.sin(t)), round(rx + 11 * np.cos(t)), y + 1, round(rz + 11 * np.sin(t)), "office_window_lit") for t in np.arange(0, 6.28, 0.3) if rng("cap", f, int(t * 10)).random() < 0.2]
a.cyl(rx, S + 1, rz, 9.6, S + 3, "air"); a.cyl(rx, S, rz, 13, S, "polished_slate"); a.box(rx - 1, S + 1, rz - 12, rx + 1, S + 3, rz - 9, "air"); a.box(rx - 1, S + 1, rz + 9, rx + 1, S + 3, rz + 12, "air"); a.cyl(rx, S + 49, rz, 4, S + 52, WH); a.cone(rx, S + 53, rz, 1.4, S + 72, "white_steel", 0.4); a.box(rx, S + 73, rz, rx, S + 73, rz, "red_glass"); a.cyl(rx, S + 1, rz, 2, S + 1, "black_iron"); a.box(rx, S + 2, rz, rx, S + 2, rz, "gold_block"); a.box(rx + 6, S + 3, rz, rx + 6, S + 3, rz, "lamp"); g.take(rx - 13, rz - 13, 27, 27, 1)

# ---- the studio: stages, a street with nothing behind it, a rocket nobody flew
g.lay(studio, "sand"); a.walls(98, S + 1, 188, 174, S + 6, 261, "plaster_ochre"); a.walls(98, S + 7, 188, 174, S + 7, 261, "roof_tile_red"); a.box(130, S + 1, 188, 138, S + 7, 188, "air"); [a.box(x, S + 1, 186, x + 2, S + 12, 189, "plaster_cream") for x in (127, 139)]; a.box(127, S + 11, 187, 141, S + 14, 188, "plaster_cream"); a.box(130, S + 12, 186, 138, S + 13, 186, "container_red"); g.lay((np.abs(X - 134) < 4) & (Z > 180) & (Z < 258) & (X > 98), "asphalt")
stages = []
for i, (x, z) in enumerate(((102, 192), (102, 226), (144, 192))):
    w, d = 24 if i < 2 else 27, 30
    a.room(x, S, z, x + w, S + 12, z + d, "plaster_cream", "polished_slate"); 
    for u in range(w + 1): y = S + 13 + int(round(5 * np.sqrt(max(0, 1 - ((u - w / 2) / (w / 2 + 0.5)) ** 2)))); a.box(x + u, S + 13, z, x + u, y, z, "plaster_cream"); a.box(x + u, S + 13, z + d, x + u, y, z + d, "plaster_cream"); a.box(x + u, y, z, x + u, y, z + d, "slate"); a.box(x + u, S + 12, z + 1, x + u, y - 1, z + d - 1, "air") if 0 < u < w else None
    e = x + w if i < 2 else x; a.box(e, S + 1, z + 11, e, S + 8, z + 18, "air"); a.box(e, S + 1, z + 11, e, S + 8, z + 12, "container_green"); [a.box(e + (1 if i < 2 else -1), S + 7 + v, z + 24 + u, e + (1 if i < 2 else -1), S + 7 + v, z + 24 + u, "container_blue") for u, v in (((0, 0), (0, 1), (0, 2), (0, 3)), ((0, 3), (1, 3), (1, 2), (0, 1), (0, 0), (1, 0)), ((0, 3), (1, 3), (1, 2), (0, 2), (1, 1), (0, 0), (1, 0), (1, 1)))[i]]; stages.append((x, z, w, d))
x, z, w, d = stages[0]                                              # stage 1: a living room with three walls
a.box(x + 4, S + 1, z + 4, x + 14, S + 6, z + 4, "plaster_rose"); a.box(x + 4, S + 1, z + 4, x + 4, S + 6, z + 12, "plaster_rose"); a.box(x + 5, S, z + 5, x + 14, S, z + 12, "red_wool"); a.box(x + 7, S + 3, z + 4, x + 10, S + 5, z + 4, "cottage_window_lit"); a.box(x + 6, S + 1, z + 9, x + 6, S + 1, z + 11, "container_green"); a.box(x + 9, S + 1, z + 9, x + 11, S + 1, z + 10, "dark_beam"); [a.box(x + u, S + 1, z + v, x + u, S + 4, z + v, "old_steel") or a.box(x + u, S + 5, z + v, x + u, S + 6, z + v, "lamp") for u, v in ((17, 6), (8, 17), (17, 16))]; a.box(x + 14, S + 1, z + 15, x + 14, S + 3, z + 15, "dark_beam"); a.box(x + 13, S + 3, z + 14, x + 14, S + 4, z + 15, "black_iron")
x, z, w, d = stages[1]                                              # stage 2: a moon made of plaster
a.box(x + 1, S, z + 1, x + w - 1, S, z + d - 1, "regolith"); a.box(x + 1, S + 1, z + 1, x + 1, S + 11, z + d - 1, "black_wool"); a.box(x + 1, S + 1, z + 1, x + w - 1, S + 11, z + 1, "black_wool"); [a.box(x + 1, S + 3 + (k * 5) % 8, z + 3 + (k * 7) % 25, x + 1, S + 3 + (k * 5) % 8, z + 3 + (k * 7) % 25, "lamp") for k in range(12)]; a.box(x + 1, S + 7, z + 18, x + 1, S + 9, z + 20, "container_blue"); a.box(x + 7, S + 3, z + 9, x + 11, S + 5, z + 13, "iron_block"); a.cone(x + 9, S + 6, z + 11, 2, S + 8, "gold_block", 1); [a.line((x + 9 + u, S + 3, z + 11 + v), (x + 9 + u * 2, S + 1, z + 11 + v * 2), "old_steel", 0.5) for u in (-2, 2) for v in (-2, 2)]; a.box(x + 16, S + 1, z + 15, x + 16, S + 4, z + 15, "white_steel"); a.box(x + 16, S + 3, z + 16, x + 16, S + 4, z + 18, "container_red")
FR = ("driftwood", "plaster_ochre", "container_red", "spruce_planks", "plaster_white", "brick_block")
for i, z in enumerate(range(228, 258, 7)):                          # the street of fronts
    for s, x in ((1, 143), (-1, 166)): h = 6 + (i * 3 + s) % 4; a.box(x, S + 1, z, x, S + h, z + 6, FR[(i + (s > 0) * 2) % 6]); a.box(x, S + 1, z + 3, x, S + 3, z + 3, "air"); a.box(x, S + 5, z + 1, x, S + 5, z + 1, "cottage_window"); a.box(x, S + 5, z + 5, x, S + 5, z + 5, "cottage_window"); a.box(x + s, S + 4, z, x + s * 2, S + 4, z + 6, "driftwood"); a.box(x + s * 2, S + 1, z, x + s * 2, S + 3, z, "dark_beam"); a.line((x - s, S + h - 1, z + 3), (x - s * 4, S + 1, z + 3), "oak_planks", 0.4)
a.box(150, S + 1, 257, 160, S + 14, 257, "container_blue"); a.box(150, S + 1, 257, 160, S + 4, 257, "plaster_ochre"); a.box(156, S + 9, 256, 158, S + 11, 256, "yellow_wool")

# ---- the knot: two motorways, one over the other over the streets, and the ramps between them
cx, cz = 224, 182
def deck(f, n, w):
    for k in range(n + 1):
        x, y, z = f(k / n); x2, y2, z2 = f(min(1, k / n + 0.01)); q = np.hypot(x2 - x, z2 - z) or 1; ux, uz = -(z2 - z) / q, (x2 - x) / q
        for e in np.arange(-w, w + 0.1, 0.5): i, j = round(x + ux * e), round(z + uz * e); (a.box(i, round(y), j, i, round(y), j, "old_concrete" if abs(e) > w - 0.6 else "asphalt"), a.box(i, round(y) + 1, j, i, round(y) + (1 if abs(e) > w - 0.6 else 5), j, "old_concrete" if abs(e) > w - 0.6 else "air")) if g.town[min(W - 1, max(0, i)), min(D - 1, max(0, j))] else None
up = lambda t, top: S + top * min(1, min(t, 1 - t) * 4.6)
deck(lambda t: (cx - 13, up(t, 9), 118 + 150 * t), 420, 5); deck(lambda t: (150 + 160 * t, up(t, 17), cz - 14), 460, 5)
deck(lambda t: (cx - 13 + 30 * (1 - np.cos(t * np.pi / 2)), S + 9 + 8 * t, cz + 22 - 36 * np.sin(t * np.pi / 2)), 160, 3)
for x, z, y in [(cx - 13, z, None) for z in range(128, 262, 14)] + [(x, cz - 14, None) for x in range(160, 304, 14)]:
    col = a.v[x, S + 1:S + 24, z]; t = np.nonzero(col == V("asphalt"))[0]
    if len(t) and (a.v[x, S + 1:S + 1 + t[-1], z] < 2).all() and not road[x, z]: a.box(x - 1, S, z - 1, x + 1, S + t[-1], z + 1, "old_concrete")
for k in range(26):                                                 # everyone still on their way home
    if k % 2: z = 146 + k * 4; x, y = cx - 13 + (-3 if k % 4 == 1 else 1), S + 10; al = "z"
    else: x = 184 + k * 4; z, y = cz - 14 + (-3 if k % 4 else 1), S + 18; al = "x"
    if g.town[x, z] and a.v[x, y - 1, z] == V("asphalt") and (a.v[x - 1:x + 6, y, z - 1:z + 6] < 2).mean() > 0.8: a.car(x, y, z, al, ("container_red", "container_blue", "white_steel", "rusty_steel", "container_yellow", "pink_wool")[k % 6], k)
g.taken[cx - 21:cx - 5, 114:270] = True; g.taken[146:314, cz - 22:cz - 6] = True

# ---- the black pool
g.lay(tar, "grass_block"); pool = (np.hypot((X - 246) / 1.2, Z - 245) + (noise2(W, D, 6, "tar") - 0.5) * 5 < 10); a.v[:, S][pool] = 1; a.v[:, S - 1][pool] = V("black_wool"); a.v[:, S - 1][pool & (noise2(W, D, 4, "tb") > 0.62)] = V("black_sand")
def mammoth(x, y, z, s, c="roof_tile_brown"): a.box(x - 3, y + 3, z - 1, x + 3, y + 6, z + 1, c); a.box(x + s * 4, y + 4, z - 1, x + s * 5, y + 8, z + 1, c); a.box(x + s * 2, y + 7, z, x + s * 3, y + 7, z, c); [a.box(x + u, y, z + v, x + u, y + 2, z + v, c) for u in (-3, 3) for v in (-1, 1)]; a.box(x + s * 6, y + 2, z, x + s * 6, y + 6, z, c); [a.box(x + s * 6, y + 3, z + v, x + s * 7, y + 3, z + v, "plaster_white") or a.box(x + s * 8, y + 4, z + v, x + s * 8, y + 5, z + v, "plaster_white") for v in (-1, 1)]
mammoth(244, S - 3, 246, 1); mammoth(252, S + 1, 233, -1); mammoth(236, S + 1, 256, 1)

# ---- the pier
z0 = 218; a.box(2, S, z0 - 8, 60, S, z0 + 8, "driftwood"); a.box(2, S + 1, z0 - 8, 60, S + 30, z0 + 8, "air"); [a.box(x, 0, z0 + s * 8, x, S - 1, z0 + s * 8, "dark_beam") for x in range(3, 58, 6) for s in (-1, 0, 1)]; a.walls(2, S + 1, z0 - 8, 58, S + 1, z0 + 8, "white_steel"); a.box(58, S + 1, z0 - 7, 60, S + 1, z0 + 7, "air"); a.box(60, S, z0 - 8, 74, S, z0 + 8, "driftwood"); a.box(60, S + 1, z0 - 8, 74, S + 8, z0 + 8, "air")
[a.box(66, S + 1, z0 + s * 7, 66, S + 9, z0 + s * 7, "container_blue") for s in (-1, 1)]; a.box(66, S + 8, z0 - 7, 66, S + 11, z0 + 7, "container_blue"); [a.box(66 + 1, S + 9, z0 + v, 67, S + 10, z0 + v, "lamp") for v in range(-6, 7, 2)]
wy, R, wx = S + 18, 15, 20
for k in range(64): t = k * np.pi / 32; [a.box(round(wx + R * np.cos(t)), round(wy + R * np.sin(t)), z0 + e, round(wx + R * np.cos(t)), round(wy + R * np.sin(t)), z0 + e, ("container_yellow", "container_red")[k // 8 % 2]) for e in (-2, 2)]
for k in range(10): t = k * np.pi / 5; x, y = round(wx + R * np.cos(t)), round(wy + R * np.sin(t)); [a.line((wx, wy, z0 + e), (x, y, z0 + e), "white_steel", 0.4) for e in (-2, 2)]; a.box(x - 1, y - 3, z0 - 1, x + 1, y - 2, z0 + 1, ("container_red", "container_blue", "container_yellow", "container_green")[k % 4]); a.box(x - 1, y, z0 - 1, x + 1, y, z0 + 1, "awning_red")
for e in (-3, 3): a.line((wx - 8, S, z0 + e), (wx, wy, z0 + e), "white_steel", 0.8); a.line((wx + 8, S, z0 + e), (wx, wy, z0 + e), "white_steel", 0.8)
for k in range(300): t = k / 300 * 2 * np.pi; x, z = 46 + 9 * np.cos(t), z0 + 6.4 * np.sin(t); y = S + 7 + 4 * np.sin(3 * t); a.box(round(x), round(y), round(z), round(x), round(y), round(z), "container_yellow"); (a.box(round(x), S + 1, round(z), round(x), round(y) - 1, round(z), "white_steel") if k % 25 == 0 else None)
house(a, 41, S + 1, z0 - 3, 10, 6, 1, "container_red", "roof_tile_red", 5, "w", 0.6, "white_steel", "driftwood")

# ---- downtown: a white hall with a stepped top, a round crown, glass
def hall(x, z):
    a.box(x, S + 1, z, x + 27, S + 14, z + 23, WH); a.windows(x, S + 3, z, x + 27, S + 12, z + 23, "office_window", 1, 2, 2, 2, "office_window_lit", 0.1, 3); a.box(x + 7, S + 1, z + 5, x + 20, S + 66, z + 18, WH); a.windows(x + 7, S + 17, z + 5, x + 20, S + 62, z + 18, "office_window", 1, 3, 2, 1, "office_window_lit", 0.1, 4); [a.box(x + 8 + k, S + 67 + k * 2, z + 6 + k, x + 19 - k, S + 68 + k * 2, z + 17 - k, "limestone") for k in range(6)]; a.box(x + 13, S + 79, z + 11, x + 14, S + 82, z + 12, "lamp")
    a.box(x + 1, S + 1, z + 1, x + 26, S + 7, z + 22, "air"); a.box(x + 1, S, z + 1, x + 26, S, z + 22, "polished_marble"); a.box(x + 1, S + 8, z + 1, x + 26, S + 8, z + 22, WH); a.box(x + 11, S + 1, z + 9, x + 16, S + 62, z + 14, WH); a.box(x + 12, S + 1, z + 10, x + 16, S + 66, z + 14, "air"); a.box(x + 17, S + 1, z + 9, x + 17, S + 62, z + 15, WH); a.box(x + 11, S + 1, z + 15, x + 17, S + 62, z + 15, WH); a.box(x + 8, S + 62, z + 6, x + 19, S + 66, z + 17, "air"); a.box(x + 7, S + 63, z + 8, x + 20, S + 65, z + 15, "office_window"); a.box(x + 8, S + 62, z + 6, x + 19, S + 65, z + 17, "air"); a.box(x + 8, S + 61, z + 6, x + 19, S + 61, z + 17, "polished_marble")
    a.spiral(x + 14, z + 12, S, S + 61, "limestone", 1, "old_steel", floors=(S + 61,)); a.box(x + 13, S + 1, z + 15, x + 15, S + 3, z + 15, "air"); a.box(x + 11, S + 1, z + 23, x + 16, S + 5, z + 23, "air"); a.box(x + 11, S + 1, z, x + 16, S + 5, z, "air"); a.box(x + 9, S + 65, z + 7, x + 9, S + 65, z + 7, "lamp"); g.take(x, z, 28, 24, 1); return x, z
cands = [(np.hypot(x - 280, z - 190), x, z) for x in range(228, 316) for z in range(100, 262) if g.free(x, z, 28, 24)]; hl = hall(*min(cands)[1:]) if cands else None
def tower(x, z, w, d, f, k):
    s = rng("lat", k); fl = int(np.clip(21 - np.hypot(x - 280, z - 170) / 9 + s.normal(0, 3), 5, 22)); b = Building(p, w, d, fl, ("glass", "slab", "glass", "stone", "deco")[k % 5], k, 1, float(s.choice([0.12, 0.25, 0.4])), 0.07); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete")
    if k == 0: y = S + 1 + b.top; a.cyl(x + w // 2, y, z + d // 2, min(w, d) / 2 - 1, y + 9, "tower_glass", inner=min(w, d) / 2 - 2); [a.box(round(x + w // 2 + (min(w, d) / 2 - 1) * np.cos(t)), y, round(z + d // 2 + (min(w, d) / 2 - 1) * np.sin(t)), round(x + w // 2 + (min(w, d) / 2 - 1) * np.cos(t)), y + 11, round(z + d // 2 + (min(w, d) / 2 - 1) * np.sin(t)), WH) for t in np.arange(0, 6.28, 0.52)]
keep = g.taken.copy(); g.taken |= X < 226; n1 = g.lots(5000, 12, (15, 20), (15, 20), tower); g.taken = keep | (g.taken & (X >= 226))
def donut(x, z, w, d, f, k):
    a.box(x + 1, S, z + 1, x + w - 2, S, z + d - 2, "path_stones"); a.room(x + 2, S, z + 2, x + 9, S + 4, z + 8, WH, "polished_marble", "container_red"); a.box(x + 3, S + 2, z + 8, x + 8, S + 3, z + 8, "glass"); a.box(x + 2, S + 1, z + 4, x + 2, S + 3, z + 5, "air"); a.box(x + 7, S + 1, z + 4, x + 7, S + 1, z + 7, "spruce_planks")
    for t in np.arange(0, 6.28, 0.05): [a.box(round(x + 5.5 + (5.4 + e) * np.cos(t)), round(S + 13 + (5.4 + e) * np.sin(t)), z + 5 + v, round(x + 5.5 + (5.4 + e) * np.cos(t)), round(S + 13 + (5.4 + e) * np.sin(t)), z + 5 + v, "pink_wool" if v == 1 or e > 0 else "ochre_bricks") for e in (-1.4, 0, 1.2) for v in (-1, 0, 1) if not (abs(e) > 1 and v == -1)]
    [a.box(round(x + 5.5 + 5.6 * np.cos(t)), round(S + 13 + 5.6 * np.sin(t)), z + 7, round(x + 5.5 + 5.6 * np.cos(t)), round(S + 13 + 5.6 * np.sin(t)), z + 7, ("yellow_wool", "blue_wool", "green_wool", "plaster_white")[int(t * 5) % 4]) for t in np.arange(0, 6.28, 0.6)]
n2 = g.lots(3000, 1, (12, 13), (12, 13), donut)
def bungalow(x, z, w, d, f, k):
    """White walls, red tiles, a pool that has gone green."""
    e = 5 if w > 13 else 0; c = ("plaster_white", "plaster_cream", "plaster_rose", "plaster_ochre", "plaster_white", "plaster_blue")[k % 6]; house(a, x, S + 1, z, w - e, d, 1 + (k % 5 == 0), c, ("roof_tile_red", "roof_tile_brown", "roof_tile_red")[k % 3], k, f if f != "e" or not e else "s", 0.15, None, "limestone", ("hip", "gable", "flat")[k % 3], trim="dark_beam" if k % 2 else None, chimney=k % 3 == 1)
    if e: a.box(x + w - 4, S, z + 2, x + w - 1, S, z + d - 3, "azure_lamp" if k % 4 == 0 else "water"); a.box(x + w - 4, S - 1, z + 2, x + w - 1, S - 1, z + d - 3, "polished_marble"); a.box(x + w - 4, S, z + 2, x + w - 1, S, z + d - 3, "water") if k % 4 == 0 else None
n3 = g.lots(9000, 44, (9, 17), (9, 13), bungalow)
print("   ", "hall", hl, "towers", n1, "donut", n2, "bungalows", n3)

# ---- palms in rows, huts on the sand, scrub on the hill
for x in range(98, W - 10, 11):
    for z in (91, 105, 133, 147, 217, 231): a.palm(x, S + 1, z, 11 + (x * z) % 5, x + z) if g.town[x, z] and a.v[x, S, z] in (V("pavement"), V("grass_block"), V("gold_block")) and (a.v[x - 1:x + 2, S + 1:S + 18, z - 1:z + 2] < 2).all() else None
for i, z in enumerate((166, 192, 246, 270)): x = int(SH(z)) + 20; (a.box(x - 2, S, z - 2, x + 2, S + 1, z + 2, "sand"), [a.box(x + u, S + 1, z + v, x + u, S + 3, z + v, WH) for u in (-2, 2) for v in (-2, 2)], a.box(x - 3, S + 4, z - 3, x + 3, S + 4, z + 3, WH), a.room(x - 1, S + 4, z - 2, x + 2, S + 7, z + 2, "plaster_blue"), a.box(x - 1, S + 5, z - 1, x - 1, S + 6, z + 1, "air"), a.box(x - 2, S + 8, z - 3, x + 3, S + 8, z + 3, "container_blue"), a.flight(x, S + 4, z + 4, 0, 1, 4, WH, 0, -1, S + 1)) if g.town[x, min(D - 9, z + 8)] else None
for k in range(420):
    x, z = int(r.integers(10, W - 10)), int(r.integers(10, D - 10)); y = int(HF[x, z])
    if not g.town[x, z] or trail[x - 2:x + 3, z - 2:z + 3].any() or (a.v[x - 1:x + 2, y + 2:y + 24, z - 1:z + 2] > 1).any() or a.v[x, y + 1, z] > 1: continue
    t = a.v[x, y, z]
    if hill[x, z] and y > S and t in (V("grass_block"), V("steppe_grass"), V("coarse_dirt")): a.tree(x, y + 1, z, 0.4 + r.random() * 0.3, "oak_log", "oak_leaves", k) if k % 5 == 0 else a.box(x, y + 1, z, x, y + 1, z, ("dry_grass", "agave", "dead_bush", "cactus")[k % 4])
    elif t in (V("grass_block"), V("sand")) and not studio[x, z] and not tar[x, z]: a.palm(x, y + 1, z, int(r.integers(8, 14)), k) if k % 3 == 0 else None
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1); street_things(a, S, g.road & sky, g.walk & sky, 5, 60, 20, 0)
a.swap("asphalt", "sand", 0.06, 7, 3, (slice(0, W), slice(S, S + 1), slice(0, D))); a.swap("pavement", "mossy_pavement", 0.12, 6, 4); a.vines(0.002, 5, 8, (slice(226, W), slice(S + 1, S + 60), slice(100, D)))
if hl: a.spiral(hl[0] + 14, hl[1] + 12, S, S + 61, "limestone", 1, "old_steel", floors=(S + 61,)); p.chest(a, hl[0] + 18, S + 62, hl[1] + 16, "city", "chest")

p.chest(a, ox + 4, OF + 1, oz - 7, "science", "vault"); p.chest(a, px + 29, S + 1, pz + 30, "city", "chest"); p.chest(a, stages[1][0] + 5, S + 1, stages[1][1] + 26, "science", "chest"); p.chest(a, *house_, "city", "chest"); p.chest(a, 254, S + 1, 256, "ruin_common", "crate"); p.chest(a, 49, S + 1, z0 + 1, "city", "crate")
for q in ((-60, 85, -50), (30, 95, -45), (85, 80, -40), (-45, 72, 50), (30, 95, 45), (85, 80, 50)): p.pad(q[1], 26, y=100, at=(q[0], q[2]))
