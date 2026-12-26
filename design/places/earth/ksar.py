"""Ksar Zarif: a caravan town of mud and straw, stacked against the south wall of the mountains."""
from kit import *
from town import stall, rope_lights

p = Place("earth_caravan_town", "Ksar Zarif", "earth", lat=31.047, lon=-7.13, shift=(-64, 48), r=96, kind="settlement", lights=1,
          text="Every winter the rain takes a wall, and every spring somebody built it again. This is what five winters look like.")
Y0 = 114
T = [7, 14, 22, 30, 38]            # the layer you walk on, terrace by terrace
Z = [6, 39, 55, 71, 87, 105]       # where each terrace begins, going up the hill
X = [(4, 106), (7, 103), (13, 97), (21, 89), (32, 78)]
STAIR = [22, 80, 34, 55]           # the way up changes sides
a = p.piece("town", 112, 74, 112, sit="fixed", y=Y0, base="red_claystone")
r = rng("zarif")
MUD = ("mud_plaster", "mud_plaster", "red_claystone", "orange_claystone")

a.box(4, 0, 6, 106, T[0], 105, "red_claystone"); a.box(2, T[0] + 1, 2, 109, 73, 38, "air")
for i in range(1, 5): a.box(X[i][0], 0, Z[i], X[i][1], T[i], 105, "red_claystone"); a.box(X[i][0], T[i] + 1, Z[i], X[i][1], 73, Z[i + 1] - 1, "air")
for i in range(5): a.box(X[i][0], T[i], Z[i], X[i][1], T[i], Z[i + 1] - 1, "coarse_dirt" if i % 2 else "sandstone")
a.swap(["red_claystone"], "mud_plaster", 0.4, 7, 1)


def kasbah(x, y, z, w, h, d, seed, door="n", towers=True, ruin=0.0, wall=None):
    """A mud house: thick at the foot, towers at the corners, a pattern cut into the top."""
    s = rng("kas", seed); wall = wall or MUD[int(s.integers(0, 4))]
    a.box(x, y, z, x + w - 1, y + h - 1, z + d - 1, wall); a.box(x + 1, y, z + 1, x + w - 2, y + h - 2, z + d - 2, "air"); a.box(x, y - 1, z, x + w - 1, y - 1, z + d - 1, "sandstone")
    a.walls(x, y + h, z, x + w - 1, y + h, z + d - 1, wall)
    for f in range(y + 3, y + h - 3, 4): a.box(x + 1, f, z + 1, x + w - 2, f, z + d - 2, "palm_planks")
    if h > 6: a.spiral(x + w - 4, z + d - 4, y - 1, y + h - 1, "palm_planks", 1, "palm_log", floors=list(range(y + 3, y + h - 3, 4)) + [y + h - 1])
    for u in range(x + 2, x + w - 2, 2):       # pattern of niches
        for v, e in ((z, -1), (z + d - 1, 1)): a.box(u, y + h - 2, v, u, y + h - 2, v, "ochre_bricks" if (u // 2) % 2 else wall); a.box(u, y + h, v, u, y + h, v, "air")
    for f in range(y + 1, y + h - 3, 4):
        for u in range(x + 3, x + w - 3, 3):
            for v in (z, z + d - 1):
                if s.random() < 0.55: a.box(u, f + (1 if f > y + 1 else 1), v, u, f + 1, v, "cottage_window_lit" if s.random() < 0.3 else "dark_beam")
    if towers:
        for u, v in ((x, z), (x + w - 1, z), (x, z + d - 1), (x + w - 1, z + d - 1)):
            if s.random() < ruin: continue
            for k in range(h + 4):
                q = 1 if k < h * 0.6 else 0; a.box(u - q, y + k, v - q, u + q, y + k, v + q, wall)
            a.box(u, y + h + 1, v, u, y + h + 4, v, wall); a.box(u - 1, y + h + 2, v - 1, u + 1, y + h + 3, v + 1, wall); a.box(u, y + h + 2, v - 1, u, y + h + 2, v + 1, "ochre_bricks"); a.box(u, y + h + 5, v, u, y + h + 5, v, "ochre_bricks")
    dx = x + w // 2 - 1; v = z if door == "n" else z + d - 1
    a.box(dx, y, v - 1, dx, y + 1, v + 1, "air"); a.box(dx - 1, y + 2, v, dx + 1, y + 2, v, "palm_log"); a.box(dx, y - 1, v, dx, y - 1, v, "sandstone")
    for q in ("bed", "barrel", "red_wool"):
        u, vv = x + 1 + int(s.integers(0, max(1, w - 6))), z + d - 2 if door == "n" else z + 1
        if a.v[u, y, vv] == 1: a.box(u, y, vv, u, y, vv, q)
    if ruin:
        area = (slice(max(0, x - 2), x + w + 2), slice(y + 2, None), slice(max(0, z - 2), z + d + 2)); a.crumble(y + h * (1 - ruin * 0.7), 4, 5, seed, area); a.settle((area[0], slice(y, None), area[2])); a.rubble([wall, "sand"], 0.3, y, 1, (x + 1, z + 1, x + w - 2, z + d - 2), 1)
        a.box(dx, y, v - 1, dx, y + 1, v + 1, "air")


# four rows of houses, no two the same size, a lane left along the front of every row
n = 0
for i in range(1, 4):
    x = X[i][0] + 1
    while x < X[i][1] - 7:
        w = int(r.integers(8, 14)); w = min(w, X[i][1] - x); d = int(r.integers(9, 11)); up = STAIR[i]
        if x - 3 < up < x + w + 2: x = up + 4; continue        # the stair to the next row
        kasbah(x + 1, T[i] + 1, Z[i + 1] - d, w - 2, int(r.choice([7, 8, 11, 12, 15])), d, n, "n", w > 9 and r.random() < 0.6, 0.55 if n in (3, 7, 11) else 0.0); x += w + int(r.integers(0, 2)); n += 1
    for u in range(X[i][0], X[i][1] + 1): a.box(u, T[i] + 1, Z[i], u, T[i] + 1, Z[i], "mud_plaster") if abs(u - STAIR[i - 1]) > 2 else None
for i in range(4): k = T[i + 1] - T[i]; a.flight(STAIR[i], T[i] + 1, Z[i + 1] - k, 0, 1, k, "sandstone_bricks", 2, 1, T[i]); a.box(STAIR[i] - 2, T[i + 1] + 1, Z[i + 1], STAIR[i] + 2, T[i + 1] + 3, Z[i + 1] + 1, "air")

# the granary fort on top
g = T[4] + 1
a.walls(34, g, 88, 76, g + 7, 104, "mud_plaster", 2); a.box(36, g, 90, 74, g + 9, 102, "air")
for u in range(34, 77, 2): a.box(u, g + 8, 88, u, g + 8, 88, "mud_plaster"); a.box(u, g + 8, 104, u, g + 8, 104, "mud_plaster")
for u, v, h in ((36, 90, 17), (74, 90, 14), (36, 102, 13), (74, 102, 20)):
    for k in range(h): q = 3 if k < h * 0.4 else 2; a.box(u - q, g + k, v - q, u + q, g + k, v + q, "mud_plaster")
    a.walls(u - 2, g + h, v - 2, u + 2, g + h, v + 2, "ochre_bricks"); [a.box(u + s, g + h + 1, v + t, u + s, g + h + 2, v + t, "mud_plaster") for s in (-2, 2) for t in (-2, 2)]; a.box(u, g + h - 4, v - 2, u, g + h - 3, v - 2, "dark_beam"); a.box(u - 2, g + h - 4, v, u - 2, g + h - 3, v, "dark_beam")
a.box(53, g, 87, 57, g + 3, 90, "air"); a.box(54, g + 4, 87, 56, g + 4, 90, "air")
for x in range(41, 70, 5):       # cells for grain, each with its own small door
    a.room(x, g - 1, 98, x + 4, g + 5, 103, "red_claystone", "sandstone"); a.box(x + 2, g, 98, x + 2, g + 1, 98, "air"); a.box(x + 2, g + 3, 98, x + 2, g + 4, 98, "dark_beam"); a.box(x + 1, g, 102, x + 1, g, 102, "hay_bale" if x % 2 else "barrel")
a.cyl(48, g - 1, 93, 2, g, "sandstone_bricks"); a.cyl(48, g - 1, 93, 1, g, "water")

# down in the valley: a wall with a gate, a market and an inn for caravans
b = T[0] + 1
a.walls(4, b, 6, 106, b + 5, 38, "mud_plaster", 2); a.box(6, b, 30, 104, b + 6, 38, "air")
for u in range(4, 107, 3): a.box(u, b + 6, 6, u, b + 6, 7, "mud_plaster")
for u in (4, 30, 80, 106):
    for k in range(10): q = 3 if k < 5 else 2; a.box(u - q if u > 4 else u, b + k, 5, u + q if u < 106 else u, b + k, 9, "mud_plaster")
    a.box(u, b + 10, 6, u, b + 11, 7, "ochre_bricks")
a.box(48, b, 3, 62, b + 10, 9, "mud_plaster"); a.box(52, b, 2, 58, b + 5, 11, "air"); a.box(53, b + 6, 2, 57, b + 6, 11, "air"); a.box(54, b + 7, 2, 56, b + 7, 11, "air"); [a.box(u, b + 8, 3, u, b + 9, 3, "ochre_bricks") for u in range(49, 62, 2)]; [a.box(u, b + 11, v, u, b + 12, v, "mud_plaster") for u in range(48, 63, 2) for v in (3, 9)]
a.box(52, T[0], 0, 58, T[0], 38, "sandstone_bricks")
goods = (("barrel", "orange_wool"), ("hay_bale", "red_wool"), ("yellow_wool", "blue_wool"), ("barrel", "copper_block"), ("purple_wool", "barrel"), ("hay_bale", "crate"))
for k, (x, z) in enumerate(((62, 14), (62, 20), (62, 26), (70, 17), (70, 24), (44, 14), (44, 20))): stall(a, x, b, z, "awning_red" if k % 2 else "awning_blue", "x" if k % 3 else "z", goods[k % 6])
a.cyl(50, T[0], 28, 3, b, "sandstone_bricks"); a.cyl(50, T[0], 28, 2, b, "water"); a.cyl(50, T[0] - 1, 28, 2, T[0] - 1, "sandstone")
# the inn: rooms round a yard
a.walls(80, b, 11, 103, b + 7, 33, "mud_plaster"); a.box(81, b, 12, 102, b + 8, 32, "air"); a.walls(81, b + 4, 12, 102, b + 4, 32, "palm_planks", 4)
for u, v in [(u, v) for u in range(85, 100, 4) for v in (16, 28)] + [(u, v) for v in (20, 24) for u in (85, 98)]: a.box(u, b, v, u, b + 7, v, "palm_log")
a.walls(81, b + 8, 12, 102, b + 8, 32, "palm_planks", 4); a.box(80, b, 21, 80, b + 2, 23, "air"); a.spiral(83, 30, T[0], b + 4, "palm_planks", 1, "palm_log", floors=(b + 4,)); a.cyl(91, T[0], 22, 2.5, b, "ochre_bricks"); a.cyl(91, T[0], 22, 1.5, b, "water"); [a.box(u, b, 13, u, b, 14, "hay_bale") for u in (88, 92, 96)]; [a.box(u, b + 5, 13, u, b + 5, 13, "bed") for u in range(86, 101, 3)]; a.box(91, b + 7, 16, 91, b + 7, 16, "lantern")
# tents by the west wall
for k, (x, z, c) in enumerate(((12, 14, "black_wool"), (24, 22, "red_wool"), (12, 28, "orange_wool"))):
    for h in range(5): a.box(x - 5 + h, b + h, z - 4, x - 5 + h, b + h, z + 4, c if (h + k) % 2 else "wool"); a.box(x + 5 - h, b + h, z - 4, x + 5 - h, b + h, z + 4, c if (h + k) % 2 else "wool")
    a.box(x, b, z - 4, x, b + 4, z - 4, "palm_log"); a.box(x, b, z + 4, x, b + 4, z + 4, "palm_log"); a.box(x - 2, b, z, x + 2, b, z, "red_wool" if k % 2 else "blue_wool"); a.box(x, b + 3, z, x, b + 3, z, "lantern")
for x, z, h in ((36, 13, 9), (38, 31, 11), (75, 33, 10), (34, 24, 8), (72, 11, 9), (17, 36, 7)): a.palm(x, b, z, h, x)
rope_lights(a, (45, b + 6, 12), (45, b + 6, 30)); rope_lights(a, (61, b + 7, 12), (79, b + 7, 28))

p.chest(a, 73 - 5, g, 100, "ancient", "vault"); p.chest(a, 101, b + 5, 13, "settlement", "chest"); p.chest(a, 12, b, 30, "settlement", "crate"); p.chest(a, 47, b, 33, "city", "crate")
p.pad(50, 26, y=Y0 + T[0], at=(-4, -40)); p.pad(40, 20, y=Y0 + T[0], at=(24, -34)); p.pad(48, 20, y=Y0 + T[1], at=(0, -4)); p.pad(40, 20, y=Y0 + T[2], at=(0, 14)); p.pad(34, 20, y=Y0 + T[3], at=(0, 30)); p.pad(24, 20, y=Y0 + T[4], at=(0, 44))
