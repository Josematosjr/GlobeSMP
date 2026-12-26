"""Cloudrest: a monastery on three terraces, high on the south side of the great mountains."""
from kit import *

p = Place("earth_mountain_monastery", "Cloudrest Monastery", "earth", lat=27.836, lon=86.764, shift=(-72, 84), r=96, kind="settlement", lights=1,
          text="A thousand and eight prayer wheels. Give one a push on your way in. It is lucky, and it is good manners.")
Y0, T1, T2, T3 = 184, 6, 13, 21     # world height of layer 0, and the layers of the three terraces
a = p.piece("monastery", 132, 60, 110, sit="fixed", y=Y0, base="stone")
m = 55
WHITE, RED, GOLD, BEAM, STONE = "plaster_white", "red_lacquer", "gold_block", "dark_beam", "grey_ashlar"
FLAGS = ("blue_wool", "wool", "red_wool", "green_wool", "yellow_wool")


def block(x, y, z, w, h, d, seed, door=None, floors=True):
    """A white house with leaning walls, a red band under the roof and dark window frames. Walk in through door = (side, offset)."""
    r = rng("cloud", seed)
    for k in range(0, h, 7):
        i = k // 7
        a.box(x + i, y + k, z + i, x + w - 1 - i, min(y + k + 6, y + h - 1), z + d - 1 - i, WHITE)
    i = (h - 1) // 7
    x0, z0, x1, z1 = x + i, z + i, x + w - 1 - i, z + d - 1 - i
    a.box(x0 + 1, y, z0 + 1, x1 - 1, y + h - 1, z1 - 1, "air")
    a.walls(x0, y + h - 3, z0, x1, y + h - 2, z1, RED); a.box(x0, y + h, z0, x1, y + h, z1, "path_stones"); a.walls(x0 - 1, y + h, z0 - 1, x1 + 1, y + h, z1 + 1, BEAM); a.walls(x0, y + h + 1, z0, x1, y + h + 1, z1, RED)
    for u, v in ((x0, z0), (x0, z1), (x1, z0), (x1, z1)): a.box(u, y + h + 2, v, u, y + h + 2, v, GOLD)
    for f in range(y + 2, y + h - 4, 5):
        j = (f - y) // 7
        for v in range(z + 3, z + d - 3, 4):
            for u, s in ((x + j, -1), (x + w - 1 - j, 1)): a.box(min(u, u - s * i), f, v, max(u, u - s * i), f + 1, v, "air"); a.box(u, f, v, u, f + 1, v, "cottage_window_lit" if r.random() < 0.35 else "cottage_window"); a.box(u, f + 2, v - 1, u, f + 2, v + 1, BEAM); a.box(u + s, f + 2, v, u + s, f + 2, v, RED)
        for u in range(x + 3, x + w - 3, 4):
            for v, s in ((z + j, -1), (z + d - 1 - j, 1)): a.box(u, f, min(v, v - s * i), u, f + 1, max(v, v - s * i), "air"); a.box(u, f, v, u, f + 1, v, "cottage_window_lit" if r.random() < 0.35 else "cottage_window"); a.box(u - 1, f + 2, v, u + 1, f + 2, v, BEAM)
    if floors:
        for f in range(y + 4, y + h - 3, 5): a.box(x0 + 1, f, z0 + 1, x1 - 1, f, z1 - 1, "spruce_planks"); a.box((x0 + x1) // 2, f - 1, (z0 + z1) // 2, (x0 + x1) // 2, f - 1, (z0 + z1) // 2, "lantern")
    if door:
        s, o = door
        if s in "we": u = x if s == "w" else x + w - 1; e = 1 if s == "w" else -1; a.box(min(u, u + e * i), y, z + o, max(u, u + e * i), y + 2, z + o + 1, "air"); a.box(u, y + 3, z + o - 1, u, y + 3, z + o + 2, RED)
        else: v = z if s == "n" else z + d - 1; e = 1 if s == "n" else -1; a.box(x + o, y, min(v, v + e * i), x + o + 1, y + 2, max(v, v + e * i), "air"); a.box(x + o - 1, y + 3, v, x + o + 2, y + 3, v, RED)
    return x0, z0, x1, z1


def chorten(x, y, z, r):
    """A white shrine with a golden spire."""
    a.box(x - r, y, z - r, x + r, y + 1, z + r, STONE); a.box(x - r + 1, y + 2, z - r + 1, x + r - 1, y + r, z + r - 1, WHITE); a.walls(x - r + 1, y + r, z - r + 1, x + r - 1, y + r, z + r - 1, RED)
    a.dome(x, y + r + 1, z, r - 0.8, WHITE, r); t = y + 2 * r + 1; a.box(x - 1, t, z - 1, x + 1, t + 1, z + 1, GOLD); a.cone(x, t + 2, z, 1.6, t + 2 + r + 1, GOLD, 0.3); a.box(x, t + 3 + r, z, x, t + 5 + r, z, GOLD)


def flags(p0, p1, sag):
    n = int(np.hypot(np.hypot(p1[0] - p0[0], p1[1] - p0[1]), p1[2] - p0[2])); last = None
    for k in range(n + 1):
        t = k / n; q = tuple(round(p0[i] + (p1[i] - p0[i]) * t - (sag * 4 * t * (1 - t) if i == 1 else 0)) for i in range(3))
        if q != last and k % 2 and a.v[q] < 2: a.v[q] = p.num(FLAGS[(k // 2) % 5])
        last = q


# the terraces
a.box(6, 0, 10, 128, T1, 100, "stone"); a.box(42, 0, 14, 128, T2, 96, STONE); a.box(80, 0, 10, 130, T3, 100, STONE)
a.box(4, T1 + 1, 8, 41, T1 + 30, 102, "air"); a.box(42, T2 + 1, 14, 79, T2 + 30, 96, "air"); a.box(80, T3 + 1, 10, 128, 59, 100, "air")
a.v[6:42, T1, 10:101] = p.num("grass_block"); a.box(42, T2, 14, 79, T2, 96, "path_stones"); a.box(80, T3, 10, 128, T3, 100, "path_stones")
for x in (42, 80):   # retaining walls with buttresses and a parapet
    top = T2 if x == 42 else T3
    for z in range(14, 97, 8): a.box(x - 1, 0, z, x - 1, top - 2, z + 1, STONE)
    a.box(x, top + 1, 14, x, top + 1, 96, WHITE); a.box(x, top + 2, 14, x, top + 2, 96, RED)
a.swap(STONE, "mossy_ashlar", 0.2, 6, 1)

# the way up: gate, stair, court, stair
a.box(6, T1, m - 2, 41, T1, m + 2, "path_stones")
a.box(0, T1, m - 2, 8, T1, m + 2, "path_stones")
for z in (m - 6, m + 4): a.box(9, T1 + 1, z, 13, T1 + 8, z + 2, WHITE); a.box(9, T1 + 7, z, 13, T1 + 8, z + 2, RED)
a.box(9, T1 + 7, m - 3, 13, T1 + 8, m + 3, RED); a.hip(9, T1 + 9, m - 6, 13, m + 6, "roof_tile_brown", 2, 1); a.box(11, T1 + 12, m - 3, 11, T1 + 12, m + 3, GOLD); a.box(11, T1 + 6, m, 11, T1 + 6, m, "paper_lantern")
for s in (-1, 1):    # walls of prayer wheels
    z0, z1 = (12, m - 7) if s < 0 else (m + 7, 98)
    a.box(10, T1 + 1, z0, 10, T1 + 4, z1, WHITE); a.box(9, T1 + 5, z0, 12, T1 + 5, z1, "roof_tile_brown")
    for z in range(z0 + 1, z1, 2): a.box(11, T1 + 1, z, 11, T1 + 1, z, BEAM); a.box(11, T1 + 2, z, 11, T1 + 3, z, GOLD if z % 4 else "copper_block")
    for z in range(z0, z1 + 1, 6): a.box(12, T1 + 1, z, 12, T1 + 4, z, RED)
n = T2 - T1
a.flight(42 - n, T1 + 1, m, 1, 0, n, "path_stones", 4, 1, T1); a.box(42, T2 + 1, m - 4, 42, T2 + 3, m + 4, "air")
n = T3 - T2
a.flight(80 - n, T2 + 1, m, 1, 0, n, "path_stones", 5, 1, T2); a.box(80, T3 + 1, m - 5, 80, T3 + 3, m + 5, "air")
for x, t in ((42, T2), (80, T3)):
    for z in (m - 6, m + 6): a.box(x, t + 1, z, x, t + 4, z, WHITE); a.box(x, t + 5, z, x, t + 5, z, GOLD)

# first terrace: shrines, a kitchen garden, a yak shed
chorten(26, T1 + 1, m - 26, 6)
for k, z in enumerate((m + 14, m + 23, m + 32)): chorten(30, T1 + 1, z, 3 + k % 2)
for x in range(16, 24, 2):
    for z in range(m + 12, m + 38): a.box(x, T1, z, x, T1, z, "coarse_dirt"); a.box(x, T1 + 1, z, x, T1 + 1, z, "wheat_crop" if (x * z) % 5 else "tall_grass")
a.box(15, T1 + 1, 14, 24, T1 + 3, 20, "cobblestone"); a.box(16, T1 + 1, 15, 23, T1 + 3, 20, "air"); a.box(14, T1 + 4, 13, 25, T1 + 4, 21, "roof_thatch"); a.box(17, T1 + 1, 16, 18, T1 + 1, 17, "hay_bale")

# second terrace: the monks' houses, a kitchen and tall poles
h1 = block(48, T2 + 1, 18, 26, 16, 16, 1, ("s", 11)); h2 = block(50, T2 + 1, 76, 24, 11, 15, 2, ("n", 10))
for (x0, z0, x1, z1), y, h, s in ((h1, T2 + 1, 16, 1), (h2, T2 + 1, 11, -1)):
    a.spiral(x0 + 3, z0 + 3, y - 1, y + h, "spruce_planks", 1, "spruce_log", floors=[f for f in range(y + 4, y + h - 3, 5)] + [y + h])
    for f in range(y, y + h - 5, 5):
        for u in range(x0 + 8, x1 - 1, 3): v = z1 - 1 if s < 0 else z0 + 1; a.box(u, f, v, u, f, v + s, "bed")
for z in (m - 13, m + 13):
    a.box(60, T2 + 1, z, 60, T2 + 18, z, "spruce_log"); a.box(60, T2 + 19, z, 60, T2 + 20, z, GOLD); [a.box(60, T2 + 6 + k * 2, z + 1, 60, T2 + 7 + k * 2, z + 1, FLAGS[k]) for k in range(5)]
a.cyl(60, T2 + 1, m, 2.4, T2 + 2, "copper_block"); a.cyl(60, T2 + 2, m, 1.4, T2 + 2, "cinder"); a.box(60, T2 + 3, m, 60, T2 + 3, m, "torch")

# third terrace: the great hall, open in front, under two golden roofs
hx, hz, hw, hd, hh = 90, m - 20, 32, 41, 14
x0, z0, x1, z1 = block(hx, T3 + 1, hz, hw, hh, hd, 3, ("w", 19), floors=False)
a.box(hx, T3 + 1, m - 3, hx + 1, T3 + 5, m + 3, "air"); a.box(hx, T3 + 6, m - 5, hx, T3 + 7, m + 5, RED)
a.box(hx - 6, T3 + 7, m - 9, hx - 1, T3 + 7, m + 9, RED); a.box(hx - 7, T3 + 8, m - 10, hx, T3 + 8, m + 10, "roof_tile_brown"); a.box(hx - 7, T3 + 9, m - 10, hx - 7, T3 + 9, m + 10, GOLD)
for z in range(m - 9, m + 10, 6): a.box(hx - 6, T3 + 1, z, hx - 6, T3 + 6, z, RED); a.box(hx - 6, T3 + 6, z - 1, hx - 6, T3 + 6, z + 1, GOLD)
for x in range(x0 + 5, x1 - 5, 6):
    for z in range(z0 + 5, z1 - 2, 6): a.box(x, T3 + 1, z, x, T3 + hh, z, RED); a.box(x - 1, T3 + hh - 1, z, x + 1, T3 + hh - 1, z, GOLD); a.box(x, T3 + 7, z + 1, x, T3 + 7, z + 1, "paper_lantern")
a.box(x0 + 1, T3, z0 + 1, x1 - 1, T3, z1 - 1, "spruce_planks"); a.box(hx, T3, m - 1, x1 - 8, T3, m + 1, "red_wool")
for x in range(x0 + 3, x1 - 9, 3): a.box(x, T3 + 1, m - 6, x, T3 + 1, m - 4, "yellow_wool"); a.box(x, T3 + 1, m + 4, x, T3 + 1, m + 6, "yellow_wool")
a.box(x1 - 6, T3 + 1, m - 5, x1 - 1, T3 + 2, m + 5, STONE); a.dome(x1 - 3, T3 + 3, m, 3, GOLD, 3); a.dome(x1 - 3, T3 + 6, m, 2, GOLD, 3); a.box(x1 - 3, T3 + 9, m, x1 - 3, T3 + 10, m, GOLD)
for z in (m - 4, m + 4): a.box(x1 - 5, T3 + 3, z, x1 - 5, T3 + 3, z, "torch")
a.box(x1 - 7, T3 + 1, m - 1, x1 - 7, T3 + 1, m + 1, STONE)
top = T3 + hh + 1
a.spiral(x0 + 3, z0 + 3, T3, top, "spruce_planks", 1, "spruce_log", floors=(top,))
a.room(hx + 9, top, m - 9, hx + 23, top + 5, m + 9, RED, "spruce_planks"); a.windows(hx + 9, top + 2, m - 9, hx + 23, top + 3, m + 9, "cottage_window_lit", 1, 2, 2); a.box(hx + 9, top + 1, m, hx + 9, top + 2, m, "air")
a.hip(hx + 9, top + 6, m - 9, hx + 23, m + 9, GOLD, 2, 1, 3); a.room(hx + 13, top + 9, m - 4, hx + 19, top + 11, m + 4, WHITE); a.hip(hx + 13, top + 12, m - 4, hx + 19, m + 4, GOLD, 1); a.box(hx + 16, top + 16, m, hx + 16, top + 19, m, GOLD)

# the watch tower and the library beside it
t = block(100, T3 + 1, 13, 13, 24, 13, 4, ("s", 5)); a.spiral((t[0] + t[2]) // 2, (t[1] + t[3]) // 2, T3, T3 + 25, "spruce_planks", 1, "spruce_log", floors=list(range(T3 + 5, T3 + 21, 5)) + [T3 + 25])
b = block(96, T3 + 1, 83, 24, 11, 15, 5, ("n", 11)); a.spiral(b[0] + 3, b[3] - 3, T3, T3 + 5, "spruce_planks", 1, "spruce_log", floors=(T3 + 5,))
for f in (T3 + 1, T3 + 6):
    for u in range(b[0] + 8, b[2] - 1, 3): a.box(u, f, b[3] - 4, u, f + 2, b[3] - 2, "bookshelf")

flags((60, T2 + 19, m - 13), (hx - 7, T3 + 10, m - 9), 3); flags((60, T2 + 19, m + 13), (hx - 7, T3 + 10, m + 9), 3); flags((60, T2 + 19, m - 13), (60, T2 + 19, m + 13), 4); flags((60, T2 + 19, m - 13), (11, T1 + 11, m - 5), 4); flags((60, T2 + 19, m + 13), (11, T1 + 11, m + 5), 4)
flags((106, T3 + 27, 19), (hx + 16, top + 16, m), 5); flags((108, T3 + 14, 90), (hx + 16, top + 16, m), 4)
a.swap(WHITE, "plaster_cream", 0.12, 7, 4); a.vines(0.01, 3, 4)
p.chest(a, x1 - 2, T3 + 3, m - 4, "ancient", "vault"); p.chest(a, b[2] - 2, T3 + 6, b[1] + 1, "settlement", "chest"); p.chest(a, h1[2] - 2, T2 + 1, h1[3] - 1, "settlement", "crate"); p.chest(a, (t[0] + t[2]) // 2 + 2, T3 + 26, (t[1] + t[3]) // 2 + 2, "ancient", "chest")
p.pad(34, 24, y=Y0 + T1, at=(-44, 0), flags="keep_plants"); p.pad(40, 22, y=Y0 + T1, at=(-24, 0)); p.pad(42, 22, y=Y0 + T2, at=(0, 0)); p.pad(50, 24, y=Y0 + T3, at=(40, 0))
