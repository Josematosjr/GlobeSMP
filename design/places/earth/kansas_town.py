"""An empty farming town on the plains: one main street, a water tower, grain elevators on a dead railway, fields still growing by themselves,
and the bare stripe where a tornado went straight through the middle of it."""
from town import *

p = Place("earth_prairie_town", "Harlan Crossing", "earth", lat=38.6, lon=-98.4, r=124, kind="ruin", loot="farm",
          text="Population: painted over. The storm took the east half in four minutes, and the west half left in four years.")
W, D, H, G = 240, 206, 62, 4
a = p.piece("town", W, H, D, sit="ground", y=-G, base="dirt")
a.either = True
V = p.num
r = rng("kan")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3_ = noise2(W, D, 30, "k1"), noise2(W, D, 9, "k2"), noise2(W, D, 4, "k3")
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 22 + (n2_ - 0.5) * 8
mine = edge > 3
taken = ~mine
MZ, RZ = 96, 58             # main street and the railway
# the track of the storm: from the south-west to the north-east
storm = np.abs((X - 150) + (Z - 100) * 0.62 + 9 * np.sin(Z / 19.0)) / 1.18 - 9 - (n2_ - 0.5) * 7


def paint(m, names, w, y=G):
    xs, zs = np.nonzero(m & mine); a.v[xs, y, zs] = r.choice([V(n) for n in names], len(xs), p=w)


paint(np.ones((W, D), bool), ("grass_block", "steppe_grass", "coarse_dirt"), (0.12, 0.84, 0.04))
# ---- fields, each with its own rows
fields = ((8, 8, 64, 48, "x", "wild_wheat"), (70, 8, 128, 46, "z", "sunflower"), (176, 8, 232, 46, "x", "wild_wheat"), (8, 140, 70, 198, "z", "wild_wheat"), (78, 152, 132, 198, "x", "berry_bush"), (182, 128, 232, 198, "z", "wild_wheat"))
for k, (x0, z0, x1, z1, al, crop) in enumerate(fields):
    f = (X >= x0) & (X <= x1) & (Z >= z0) & (Z <= z1) & (storm > 0)
    row = (X if al == "z" else Z).astype(int) % 3
    row = np.broadcast_to(row, (W, D))
    paint(f, ("coarse_dirt", "dirt"), (0.6, 0.4))
    grow = f & (row > 0) & (n1 + 0.3 * n3_ < (0.72, 0.66, 0.8, 0.75, 0.6, 0.7)[k]) & (r.random((W, D)) < 0.9)
    if crop == "sunflower":
        a.v[:, G + 1][grow & mine] = V("sunflower_stem"); a.v[:, G + 2][grow & mine] = V("sunflower")
    else: a.v[:, G + 1][grow & mine] = V(crop)
    wild = f & ~grow & (r.random((W, D)) < 0.14); a.v[:, G + 1][wild & mine] = V("dry_grass")
    for x in range(x0 - 1, x1 + 2):  # wire fence, half fallen
        for z in (z0 - 1, z1 + 1):
            if 0 <= z < D and mine[min(W - 1, x), z] and storm[min(W - 1, x), z] > 2 and x % 4 == 0 and r.random() < 0.8: a.box(x, G + 1, z, x, G + 1 + (r.random() < 0.6), z, "driftwood")
    for z in range(z0 - 1, z1 + 2):
        for x in (x0 - 1, x1 + 1):
            if 0 <= x < W and z < D and mine[x, z] and storm[x, z] > 2 and z % 4 == 0 and r.random() < 0.8: a.box(x, G + 1, z, x, G + 1 + (r.random() < 0.6), z, "driftwood")
    taken |= f
# ---- main street, a cross road, the railway
road = np.abs(Z - MZ) < 4.6; cross = (np.abs(X - 104) < 3.4) & (Z > RZ - 14)
paint((road | cross) & (n3_ + n2_ * 0.4 < 0.95), ("asphalt", "gravel"), (0.93, 0.07)); paint((np.abs(Z - MZ) < 0.6) & (X.astype(int) % 7 < 4), ("asphalt_line",), (1,))
walk = (np.abs(Z - MZ) >= 4.6) & (np.abs(Z - MZ) < 8) & (X > 34) & (X < 200) & ~cross; paint(walk, ("pavement", "mossy_pavement", "coarse_dirt"), (0.7, 0.22, 0.08))
a.v[:, G + 1][(road | cross | walk) & mine] = 1
taken |= road | cross | walk
rail = np.abs(Z - RZ) < 3.2; paint(rail, ("gravel",), (1,)); taken |= np.abs(Z - RZ) < 4.5; a.v[:, G + 1:G + 6][np.repeat((rail & mine)[:, None, :], 5, 1)] = 1
for x in range(2, W - 2):
    for z in (RZ - 1, RZ + 1):
        if mine[x, z] and storm[x, z] > -2: a.v[x, G, z] = V("rusty_steel")
    if x % 3 == 0 and mine[x, RZ] and storm[x, RZ] > -4: a.v[x, G, RZ] = V("dark_beam")


def clear(x, z, w, d, h=26, base="cobblestone", keep=False):
    a.box(x, G + 1, z, x + w - 1, G + h, z + d - 1, "air"); a.box(x, G, z, x + w - 1, G, z + d - 1, base); taken[max(0, x - 1):x + w + 1, max(0, z - 1):z + d + 1] = True


# ---- shops with tall fronts along the main street, no two the same
walls_ = ("red_brick_old", "painted_red_planks", "plaster_cream", "driftwood", "mossy_brick_old", "plaster_blue", "red_brick_old", "plaster_ochre", "driftwood", "limestone_bricks")
x = 38
for k in range(18):
    north = k < 9
    if k == 9: x = 38
    w = (9, 11, 8, 10, 13, 9, 12, 8, 10, 12, 9, 10, 8, 14, 9, 11, 9, 10)[k]
    if x < 109 and x + w > 98: x = 109
    d = 11 + k % 3 * 2; fl = 1 + (k % 4 in (1, 2)); wall = walls_[(k * 3) % 10]
    z = MZ - 8 - d if north else MZ + 8
    clear(x, z, w, d); f = z + d - 1 if north else z          # f: the street side
    h = fl * 5
    a.room(x, G + 1, z, x + w - 1, G + h, z + d - 1, wall, None, None); a.box(x, G + h + 1, z, x + w - 1, G + h + 1, z + d - 1, "slate")
    a.box(x + 1, G, z + 1, x + w - 2, G, z + d - 2, "oak_planks")
    if fl == 2:
        a.box(x + 1, G + 5, z + 1, x + w - 2, G + 5, z + d - 2, "oak_planks"); back = z + 1 if north else z + d - 2
        for q in range(5): a.box(x + 1 + q, G + 1, back, x + 1 + q, G + 1 + q, back, "oak_planks"); a.box(x + 1 + q, G + 2 + q, back, x + 1 + q, G + 5 + q, back, "air")
        for q in range(2, w - 2, 3): a.box(x + q, G + 7, f, x + q + (w > 9), G + 8, f, "cottage_window"); a.box(x + q, G + 7, z if f != z else z + d - 1, x + q, G + 8, z if f != z else z + d - 1, "cottage_window")
    top = G + h + 2 + k % 3; a.box(x, G + h + 1, f, x + w - 1, top, f, wall)       # the front stands taller than the shop
    if k % 3 == 1: a.box(x + 2, top + 1, f, x + w - 3, top + 1, f, wall)
    a.box(x, top + (1 if k % 3 != 1 else 0), f, x + 1, top + (1 if k % 3 != 1 else 0), f, wall)
    door = x + (1 if k % 2 else w - 3)
    a.box(x + 1, G + 2, f, x + w - 2, G + 3, f, "cottage_window"); a.box(door, G + 1, f, door + 1, G + 3, f, "air"); a.box(door, G, f, door + 1, G, f, "oak_planks")
    s = 1 if north else -1
    if k % 5 != 3:
        aw = ("awning_red", "awning_blue", "driftwood", "awning_red", "container_green")[k % 5]
        a.box(x, G + 5, f + s, x + w - 1, G + 5, f + s * 2, aw)
        if k % 2: a.box(x, G + 1, f + s * 3, x, G + 5, f + s * 3, "dark_beam"); a.box(x + w - 1, G + 1, f + s * 3, x + w - 1, G + 5, f + s * 3, "dark_beam"); a.box(x, G + 5, f + s * 3, x + w - 1, G + 5, f + s * 3, aw)
    a.box(x + 2, G + 1, z + d // 2, x + w - 4, G + 1, z + d // 2, "spruce_planks")
    for q in range(3):
        u, v = x + 1 + int(r.integers(0, w - 2)), z + 2 + int(r.integers(0, d - 4))
        if a.v[u, G + 1, v] < 2: a.v[u, G + 1, v] = V(("barrel", "crate", "bookshelf")[q])
    if k == 4: a.box(x + 3, G + h + 2, f, x + 9, G + h + 4, f, "container_yellow"); shop = (x, z, w, d)
    if k == 13: bank = (x, z, w, d)
    x += w + (0 if k % 4 == 0 else 1 if k % 4 < 3 else 6)
# ---- petrol station at the west end
clear(12, MZ - 22, 18, 13, base="old_concrete"); a.room(13, G + 1, MZ - 21, 21, G + 5, MZ - 14, "white_steel", None, "white_steel"); a.box(14, G + 2, MZ - 14, 18, G + 3, MZ - 14, "cottage_window"); a.box(20, G + 1, MZ - 14, 20, G + 3, MZ - 14, "air")
a.box(14, G + 6, MZ - 12, 29, G + 6, MZ - 5, "bridge_red"); a.v[14:30, G, MZ - 12:MZ - 4] = V("old_concrete")
for x, z in ((15, MZ - 11), (28, MZ - 11), (15, MZ - 6), (28, MZ - 6)): a.box(x, G + 1, z, x, G + 5, z, "white_steel")
for x in (19, 24): a.box(x, G + 1, MZ - 9, x, G + 2, MZ - 8, "container_red"); a.box(x, G + 3, MZ - 9, x, G + 3, MZ - 8, "white_steel")
a.box(33, G + 1, MZ - 10, 33, G + 9, MZ - 10, "rusty_steel"); a.box(33, G + 8, MZ - 13, 33, G + 11, MZ - 9, "container_yellow")
# ---- grain elevators on the railway: white concrete tubes joined in a row, one with its side torn out
for k, x in enumerate((52, 62, 72, 82)):
    a.cyl(x, G, RZ + 14, 6, G + 36, "old_concrete" if k % 2 else "plaster_white", inner=4.7); a.cyl(x, G + 36, RZ + 14, 6, G + 36, "old_concrete")
    a.cyl(x, G + 1, RZ + 14, 4.6, G + 1 + (3, 7, 2, 0)[k], "sand"); taken[x - 7:x + 8, RZ + 7:RZ + 22] = True
a.box(46, G + 37, RZ + 10, 88, G + 43, RZ + 18, "white_steel"); a.box(47, G + 37, RZ + 11, 87, G + 42, RZ + 17, "air"); a.box(47, G + 36, RZ + 11, 87, G + 36, RZ + 17, "old_concrete")
for x in range(49, 88, 5): a.box(x, G + 39, RZ + 10, x + 1, G + 40, RZ + 10, "office_window"); a.box(x, G + 39, RZ + 18, x + 1, G + 40, RZ + 18, "office_window")
a.room(88, G + 1, RZ + 9, 98, G + 48, RZ + 19, "old_concrete", "old_concrete", "old_steel"); a.box(88, G + 37, RZ + 12, 88, G + 40, RZ + 16, "air")
a.spiral(93, RZ + 14, G, G + 36, "old_steel", 2, "girder_steel", floors=(G + 36,)); a.box(89, G + 36, RZ + 12, 90, G + 36, RZ + 16, "old_steel"); a.box(92, G + 1, RZ + 19, 94, G + 3, RZ + 19, "air")
for y in range(G + 5, G + 46, 8): a.box(93, y, RZ + 9, 93, y + 1, RZ + 9, "office_window"); a.box(98, y, RZ + 14, 98, y + 1, RZ + 14, "office_window")
a.box(64, G + 24, RZ + 8, 80, G + 31, RZ + 8, "air")
a.box(82 - 1, G + 1, RZ + 19, 82 + 1, G + 3, RZ + 21, "air"); a.holes(0.5, 4, 5, (slice(76, 90), slice(G + 10, G + 30), slice(RZ + 15, RZ + 22)))
p.chest(a, 50, G + 37, RZ + 14, "industrial", "chest")
# wagons
for k, (x, c) in enumerate(((20, "container_red"), (40, "rusty_steel"), (60, "painted_red_planks"), (190, "container_green"))):
    a.box(x, G + 2, RZ - 2, x + 15, G + 2, RZ + 2, "rusty_steel"); a.room(x, G + 3, RZ - 2, x + 15, G + 7, RZ + 2, c, None, c); a.box(x + 6, G + 3, RZ - 2, x + 9, G + 6, RZ - 2, "air")
    if k % 2 == 0: a.box(x + 6, G + 3, RZ + 2, x + 9, G + 6, RZ + 2, "air")
    for q in (2, 4, 11, 13): a.box(x + q, G + 1, RZ - 1, x + q, G + 1, RZ - 1, "black_iron"); a.box(x + q, G + 1, RZ + 1, x + q, G + 1, RZ + 1, "black_iron")
    a.box(x + 7, G + 1, RZ - 3, x + 8, G + 1, RZ - 3, "driftwood")
# ---- water tower
tx, tz = 124, 76; taken[tx - 9:tx + 10, tz - 9:tz + 10] = True
for u in (-6, 6):
    for v in (-6, 6): a.line((tx + u, G, tz + v), (tx + u * 0.62, G + 24, tz + v * 0.62), "rusty_steel")
for y in (G + 8, G + 16):
    q = 6 - (y - G) * 0.095
    a.walls(int(tx - q), y, int(tz - q), int(tx + q), y, int(tz + q), "girder_steel")
a.cyl(tx, G + 24, tz, 7.6, G + 24, "old_steel"); a.cyl(tx, G + 25, tz, 6.6, G + 34, "white_steel", inner=5.4); a.cyl(tx, G + 25, tz, 6.6, G + 25, "white_steel"); a.cone(tx, G + 35, tz, 7.2, G + 40, "bridge_red", 0.6)
a.spiral(tx, tz, G, G + 24, "old_steel", 1, "rusty_steel"); a.box(tx - 1, G + 25, tz - 1, tx + 1, G + 27, tz + 1, "air"); a.swap("white_steel", "rusty_steel", 0.16, 3, 8, (slice(tx - 8, tx + 9), slice(G + 24, G + 36), slice(tz - 8, tz + 9)))
a.cyl(tx, G + 25, tz, 5.3, G + 33, "air"); a.box(tx - 1, G + 25, tz + 5, tx + 1, G + 27, tz + 7, "air"); a.cyl(tx, G + 24, tz, 7.6, G + 24, "old_steel", inner=1.9); a.walls(tx - 8, G + 25, tz - 8, tx + 8, G + 25, tz + 8, "air")
a.spiral(tx, tz, G + 16, G + 24, "old_steel", 1, "rusty_steel")
# ---- white church at the south end of the cross road
cx, cz = 96, 128; clear(cx - 1, cz - 4, 13, 24, 34)
a.room(cx, G + 1, cz, cx + 10, G + 7, cz + 18, "plaster_white", "oak_planks", None); a.gable(cx, G + 8, cz, cx + 10, cz + 18, "roof_slate", "plaster_white", "z", 1, 1)
for z in range(cz + 3, cz + 17, 4): a.box(cx, G + 3, z, cx, G + 6, z, "cottage_window"); a.box(cx + 10, G + 3, z, cx + 10, G + 6, z, "cottage_window")
a.room(cx + 3, G + 1, cz - 3, cx + 7, G + 18, cz + 1, "plaster_white", "oak_planks", None); a.hip(cx + 3, G + 19, cz - 3, cx + 7, cz + 1, "roof_slate", 0, 4); a.box(cx + 5, G + 29, cz - 1, cx + 5, G + 31, cz - 1, "old_steel")
for q in (cz - 3, cz + 1): a.box(cx + 4, G + 1, q, cx + 6, G + 3, q, "air")
a.box(cx + 4, G + 14, cz - 3, cx + 6, G + 16, cz - 3, "air"); a.box(cx + 5, G + 16, cz - 1, cx + 5, G + 17, cz - 1, "gold_block")
for z in range(cz + 5, cz + 15, 2): a.box(cx + 1, G + 1, z, cx + 3, G + 1, z, "oak_planks"); a.box(cx + 7, G + 1, z, cx + 9, G + 1, z, "oak_planks")
# ---- the farm: house, barn, silo, wind pump, tractor
clear(140, 150, 26, 16, 24, "coarse_dirt"); bx, bz = 141, 151
a.room(bx, G + 1, bz, bx + 22, G + 7, bz + 13, "painted_red_planks", None, None)
for k, y in enumerate(range(G + 8, G + 16)):
    o = (0, 0, 1, 1, 2, 3, 5, 6)[k]; a.box(bx, y, bz + o, bx + 22, y, bz + o, "roof_tile_brown"); a.box(bx, y, bz + 13 - o, bx + 22, y, bz + 13 - o, "roof_tile_brown")
    for e in (bx, bx + 22): a.box(e, y, bz + o + 1, e, y, bz + 12 - o, "painted_red_planks")
a.box(bx, G + 16, bz + 6, bx + 22, G + 16, bz + 7, "roof_tile_brown"); a.box(bx, G + 1, bz + 4, bx, G + 6, bz + 9, "air"); a.box(bx, G + 7, bz + 4, bx, G + 7, bz + 9, "plaster_white"); a.box(bx + 22, G + 1, bz + 5, bx + 22, G + 5, bz + 8, "air")
a.box(bx, G + 10, bz + 5, bx, G + 12, bz + 8, "air"); a.box(bx + 11, G + 7, bz + 1, bx + 21, G + 7, bz + 12, "oak_planks")
for q in range(7): a.box(bx + 4 + q, G + 1, bz + 1, bx + 4 + q, G + 1 + q, bz + 2, "oak_planks"); a.box(bx + 4 + q, G + 2 + q, bz + 1, bx + 4 + q, G + 5 + q, bz + 2, "air") if q > 2 else None
for q in range(9): u, v = bx + 12 + int(r.integers(0, 9)), bz + 4 + int(r.integers(0, 8)); a.box(u, G + 8, v, u, G + 8 + int(r.integers(0, 2)), v, "hay_bale")
for q in range(6): u, v = bx + 13 + int(r.integers(0, 8)), bz + 2 + int(r.integers(0, 2)); a.box(u, G + 1, v, u, G + 1 + q % 2, v, "hay_bale")
p.chest(a, bx + 20, G + 8, bz + 2, "farm", "chest")
a.cyl(171, G, 155, 4.4, G + 20, "worn_limestone", inner=3.3); a.dome(171, G + 21, 155, 4.6, "old_steel", 3.6, 1); a.box(171, G + 1, 151, 171, G + 2, 151, "air"); taken[165:177, 149:161] = True
clear(140, 126, 15, 13, 24); house(a, 141, G + 1, 127, 13, 11, 2, "plaster_white", "roof_slate", seed=9, door="s", lit=0, beam=None, trim="plaster_white", floor="oak_planks", chimney=True); a.box(140, G + 5, 138, 154, G + 5, 141, "roof_slate"); a.box(140, G, 138, 154, G, 141, "driftwood")
for x in (140, 145, 149, 154): a.box(x, G + 1, 141, x, G + 4, 141, "plaster_white")
wx, wz = 172, 136; taken[wx - 4:wx + 5, wz - 4:wz + 5] = True
for u in (-2, 2):
    for v in (-2, 2): a.line((wx + u, G + 1, wz + v), (wx + u // 2, G + 15, wz + v // 2), "girder_steel")
for k in range(8): t = k * math.pi / 4; a.line((wx + math.cos(t), G + 17 + math.sin(t), wz + 2), (wx + math.cos(t) * 4.4, G + 17 + math.sin(t) * 4.4, wz + 2), "white_steel")
a.box(wx, G + 16, wz - 4, wx, G + 18, wz - 3, "bridge_red"); a.box(wx, G + 17, wz - 3, wx, G + 17, wz + 2, "rusty_steel"); a.box(wx - 2, G, wz + 5, wx + 2, G + 1, wz + 8, "cobblestone"); a.box(wx - 1, G + 1, wz + 6, wx + 1, G + 1, wz + 7, "water")
trx, trz = 120, 160
a.box(trx, G + 2, trz, trx + 5, G + 3, trz + 2, "container_green"); a.box(trx + 4, G + 4, trz, trx + 6, G + 5, trz + 2, "glass"); a.box(trx + 4, G + 6, trz, trx + 6, G + 6, trz + 2, "container_green"); a.box(trx + 1, G + 4, trz + 1, trx + 1, G + 5, trz + 1, "rusty_steel")
for v in (-1, 3): a.box(trx + 4, G + 1, trz + v, trx + 6, G + 3, trz + v, "black_wool"); a.box(trx + 5, G + 2, trz + v, trx + 5, G + 2, trz + v, "container_yellow"); a.box(trx, G + 1, trz + v, trx + 1, G + 2, trz + v, "black_wool")
# ---- the storm: bare ground, everything on it torn off, the pieces thrown to the north-east
hit = (storm < 0) & mine
fringe = (storm < 5) & mine
for y in range(G + 1, H):
    lay = a.v[:, y]
    keep = 1 + (n3_ * 3).astype(int)
    lay[hit & (lay > 1) & (y > G + keep) & (np.abs(X - tx) > 9)] = 1
paint(hit & (a.v[:, G] != V("asphalt")) & (n3_ < 0.62), ("coarse_dirt", "dirt", "gravel"), (0.6, 0.3, 0.1))
a.crumble(G + 7, 5, 5, 4, (slice(134, 200), slice(G + 3, G + 30), slice(70, 124)))
a.settle((slice(110, 200), slice(G, G + 34), slice(60, 126)))
bits = [V(n) for n in ("driftwood", "oak_planks", "red_brick_old", "plaster_white", "slate", "painted_red_planks", "rusty_steel")]
for k in range(420):
    t = r.random(); z = int(D * (1 - t)); x = int(150 - (z - 100) * 0.62 + r.normal(0, 11))
    if 4 < x < W - 5 and 4 < z < D - 5 and mine[x, z] and a.v[x, G + 1, z] < 2:
        a.v[x, G + 1, z] = bits[int(r.integers(0, 7))]
        if r.random() < 0.3: a.box(x, G + 1, z, x + int(r.integers(1, 4)), G + 1, z, ("driftwood", "oak_planks")[k % 2])
# a car and a roof where they do not belong
a.box(176, G + 1, 74, 181, G + 1, 76, "container_blue"); a.box(177, G + 2, 74, 180, G + 2, 76, "cottage_window"); a.gable(184, G + 1, 84, 194, 92, "roof_slate", None, "x", 0)
# ---- power poles, dead cars, weeds
for x in range(14, W - 10, 17):
    if storm[x, MZ + 7] > 2 and a.v[x, G + 1, MZ + 7] < 2 and mine[x, MZ + 7]: a.box(x, G + 1, MZ + 7, x, G + 10, MZ + 7, "dark_beam"); a.box(x, G + 9, MZ + 5, x, G + 9, MZ + 9, "dark_beam")
for k, (x, z, c) in enumerate(((46, MZ - 3, "container_blue"), (70, MZ + 2, "bridge_red"), (90, MZ - 3, "container_green"), (120, MZ + 3, "white_steel"), (24, MZ + 2, "container_yellow"))):
    a.box(x, G + 1, z, x + 5, G + 1, z + 1, c); a.box(x + 1, G + 2, z, x + 4, G + 2, z + 1, "cottage_window"); a.box(x + 1, G + 3, z, x + 4, G + 3, z + 1, c)
a.swap(["container_blue", "bridge_red", "container_green", "white_steel"], "rusty_steel", 0.3, 3, 4, (slice(None), slice(G, G + 5), slice(MZ - 5, MZ + 6)))
free = mine & (a.v[:, G + 1] < 2) & np.isin(a.v[:, G], [V("steppe_grass"), V("grass_block"), V("coarse_dirt"), V("gravel")])
q = r.random((W, D)); a.v[:, G + 1][free & (q < 0.24)] = V("dry_grass"); a.v[:, G + 1][free & (q < 0.05)] = V("tall_grass"); a.v[:, G + 1][free & (q < 0.012)] = V("dead_bush")
for x, z in ((136, 142), (88, 140), (112, 122), (12, 118), (30, 124), (206, 112)): a.tree(x, G + 1, z, 1.1, seed=x, bare=x % 4 == 0)
x, z, w, d = shop; p.chest(a, x + w - 2, G + 1, z + 1, "settlement", "crate")
x, z, w, d = bank; p.chest(a, x + 1, G + 1, z + d - 2, "settlement", "crate")
p.pad(122, 46)
