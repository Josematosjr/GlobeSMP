"""The Colosseum in Rome at full size, half its outer ring fallen, with a corner of the Forum beside it."""
from kit import *

p = Place("earth_colosseum", "Colosseum", "earth", lat=41.8902, lon=12.4922, r=158, kind="ruin", lights=0,
          text="Fifty thousand people once cheered here. Now ivy holds the upper arches together.")
W, D, H = 300, 260, 62
G = 7  # ground surface layer inside the piece; below it lies the pit under the arena
a = p.piece("arena", W, H, D, sit="ground", y=-G, base="dirt")
cx, cz = 128, 118
A, B = 94.0, 78.0
x, z = np.arange(W)[:, None] - cx + 0.0, np.arange(D)[None, :] - cz + 0.0
rho = np.sqrt((x / A) ** 2 + (z / B) ** 2) + 1e-6
dist = (1 - rho) * rho / np.sqrt((x / A ** 2) ** 2 + (z / B ** 2) ** 2 + 1e-12)  # blocks inside the outer edge
th = np.arctan2(z / B, x / A)
tt = np.linspace(-np.pi, np.pi, 4001)
seg = np.hypot(np.diff(A * np.cos(tt)), np.diff(B * np.sin(tt)))
arc = np.concatenate([[0], np.cumsum(seg)])
BAYS = 80
u = np.interp(th, tt, arc) / arc[-1] * BAYS
bw = arc[-1] / BAYS
off = np.abs(u - np.floor(u) - 0.5) * bw  # blocks from the middle of a bay
edge = bw / 2 - off
far = (np.abs(((th - 0.9 + np.pi) % (2 * np.pi)) - np.pi)) / 1.25  # below 1: the side where the outer ring fell
ragged = noise2(W, D, 14, "col") * 0.5 + noise2(W, D, 5, "col2") * 0.25 - 0.37
fallen = far + ragged < 1.0
stone, worn, moss = p.num("travertine"), p.num("worn_travertine"), p.num("mossy_travertine")


def put(mask, y0, y1, m):
    for y in range(y0, y1 + 1): a.v[:, G + y][mask] = m


# plaza
floor = (dist < 0) & (dist > -9 - 5 * noise2(W, D, 9, "plaza"))
put(floor & (noise2(W, D, 4, "pl") > 0.3), 0, 0, p.num("mossy_pavement"))
put(dist >= 0, 0, 0, p.num("worn_travertine"))
put(dist >= 0, 1, 50, 1)
# outer ring, storeys of 12, then the second wall behind it
FL = [0, 12, 24, 36]
for ring, (d0, d1, tall) in enumerate([(0, 3, 48), (10, 13, 36), (20, 22, 24)]):
    wall = (dist >= d0) & (dist < d1)
    put(wall, 1, tall, stone)
    for k, f in enumerate(FL):
        if f >= tall: break
        half = 2.6 - 0.2 * ring
        if k == 3:  # attic: small square windows, every second bay
            put(wall & (off < 1.2) & (np.floor(u) % 2 == 0), f + 5, f + 7, 1)
            continue
        spring = 6
        for y in range(f + (1 if k == 0 else 2), f + 11):
            q = half if y <= f + spring else math.sqrt(max(0, half ** 2 - (y - f - spring) ** 2)) if y - f - spring < half else -1
            if q > 0: a.v[:, G + y][wall & (off < q)] = 1
    if ring == 0:  # half columns and cornices
        rim = (dist >= -1) & (dist < 0)
        put(rim & (edge < 0.9), 1, 47, stone)
        for f in (11, 12, 23, 24, 35, 36, 47, 48): put(rim, f, f, stone)
        put(rim & (dist > -0.6) & (edge < 0.9), 48, 49, stone)
# passages between the rings, their floors broken in places
br = noise2(W, D, 8, "br")
for f, d1 in ((12, 20), (24, 14), (36, 10)):
    put((dist >= 3) & (dist < d1) & (br > 0.34), f, f, worn)
# seats: a slope of steps on radial walls; where the seats are gone, the walls show
slope = np.clip(27 - np.floor((dist - 20) / 2.2) * 1.55, 4, 27)
seat = (dist >= 21) & (dist < 52)
bowl = np.sqrt((x / 44.0) ** 2 + (z / 28.0) ** 2) > 1
seat &= bowl
gone = (noise2(W, D, 22, "seat") * 0.7 + noise2(W, D, 7, "seat2") * 0.3) > 0.55
rad = (np.abs(((u * 2) % 1) - 0.5) * bw / 2 > bw / 4 - 0.75)
slab = seat & ~gone
for y in range(1, 30):
    m = slab & (y <= slope) & ((y > slope - 3) | rad)
    a.v[:, G + y][m] = worn if y < 6 else stone
    low = slope - 2 - 7 * noise2(W, D, 6, "low")
    a.v[:, G + y][seat & gone & rad & (y <= low)] = p.num("red_brick_old")
aisle = slab & (np.abs(((u / 5) % 1) - 0.5) * bw * 5 < 0.9)
for y in range(1, 30): a.v[:, G + y][aisle & (y == slope)] = 1
podium = bowl & (np.sqrt((x / 47.0) ** 2 + (z / 31.0) ** 2) <= 1)
put(podium, 1, 5, p.num("white_marble"))
# the pit below the arena: long walls, a few curved ones, a strip of wooden floor at one end
pit = ~bowl
for y in range(1, G): a.v[:, y][pit] = 1
a.v[:, 0][pit] = p.num("worn_travertine")
row = np.abs(z)
walls = pit & (((row % 6) < 1.4) | (np.abs(np.sqrt((x / 40.0) ** 2 + (z / 24.0) ** 2) - 0.97) < 0.03)) & ~((np.abs(x) % 13) < 2)
hh = 3 + 3 * noise2(W, D, 6, "pit")
for y in range(1, G): a.v[:, y][walls & (y <= hh)] = p.num("red_brick_old")
deck = pit & (x > 14 + 5 * noise2(W, D, 5, "deck"))
a.v[:, G][deck] = p.num("driftwood")
a.v[:, G][deck & (noise2(W, D, 3, "sandd") > 0.55)] = p.num("sand")
a.v[:, G][pit & ~deck] = 1
# the fallen side
lim = np.where(fallen, 23 + 9 * noise2(W, D, 10, "lim"), 60)
lim = np.where(fallen & (dist < 9), 1 + 5 * noise2(W, D, 6, "stump") * (noise2(W, D, 4, "stump2") > 0.45), lim)
lim = np.where(fallen & (dist < 0), 1, lim)
for y in range(1, 52):
    m = (y > lim) & (a.v[:, G + y] > 1)
    a.v[:, G + y][m] = 1
area = (slice(0, W), slice(G + 1, H), slice(0, 236))
a.crumble(49, 2.5, 8, 1, area)
a.holes(0.02, 5, 2, area)
a.settle((slice(0, W), slice(G, H), slice(0, D)))
a.swap("travertine", "worn_travertine", 0.3, 9, 3)
a.swap(["travertine", "worn_travertine"], "mossy_travertine", 0.16, 7, 4)
a.swap(["travertine", "worn_travertine"], "red_brick_old", 0.05, 6, 5)
heap = (fallen & (dist < 12) & (dist > -12))
r2 = noise2(W, D, 5, "heap") * 0.7 + noise2(W, D, 2, "heap2") * 0.3
rr = rng("heap")
for k in range(4):
    m = heap & (r2 > 0.56 + 0.07 * k) & (a.v[:, G + 1 + k] < 2)
    a.v[:, G + 1 + k][m] = rr.choice([stone, worn, moss], int(m.sum()))

# ---- a corner of the Forum: a triumphal arch and temple columns
ax, az = 40, 222
for bx, bz, wide, tall, deep in [(ax, az, 25, 21, 8)]:
    a.box(bx, G + 1, bz, bx + wide - 1, G + tall, bz + deep - 1, "white_marble")
    a.box(bx - 1, G + 15, bz - 1, bx + wide, G + 15, bz + deep, "worn_marble")
    a.box(bx - 1, G + tall, bz - 1, bx + wide, G + tall, bz + deep, "worn_marble")
    a.arch("z", bz, deep, bx + 12, G + 1, 3, rise=8)
    a.arch("z", bz, deep, bx + 4, G + 1, 1, rise=5)
    a.arch("z", bz, deep, bx + 20, G + 1, 1, rise=5)
    for c in (bx, bx + 8, bx + 16, bx + 24):
        for s in (bz - 1, bz + deep): a.box(c, G + 1, s, c, G + 14, s, "travertine")
    a.box(bx + 7, G + 17, bz - 1, bx + 17, G + 19, bz - 1, "marble_inlay")
    a.crumble(G + 20, 2.2, 5, 6, (slice(bx - 1, bx + wide + 1), slice(G + 16, G + tall + 2), slice(bz - 1, bz + deep + 1)))


def column(x0, z0, h, whole=True, m="worn_marble"):
    a.box(x0 - 1, G + 1, z0 - 1, x0 + 2, G + 1, z0 + 2, "travertine")
    a.box(x0, G + 2, z0, x0 + 1, G + h, z0 + 1, m)
    if whole: a.box(x0 - 1, G + h + 1, z0 - 1, x0 + 2, G + h + 1, z0 + 2, "white_marble")


for k in range(3): column(236 + k * 6, 214, 17)
a.box(235, G + 19, 213, 250, G + 20, 216, "white_marble")
a.box(228, G, 208, 262, G, 238, "worn_marble")
r = rng("cols")
for k in range(15):
    x0, z0 = [(230 + (k % 6) * 6, 234), (228, 212 + (k % 5) * 6), (96 + k * 9, 236 + (k % 2) * 6)][k % 3]
    column(x0, z0, int(r.integers(2, 9)), False)
for k in range(9):  # fallen drums
    x0, z0 = int(r.integers(80, 225)), int(r.integers(212, 252))
    a.box(x0, G + 1, z0, x0 + int(r.integers(2, 6)), G + 2, z0 + 1, "worn_marble")
road = np.abs(np.arange(D)[None, :] - (228 + 6 * np.sin(np.arange(W)[:, None] / 40.0))) < 3.2
m = road & (a.v[:, G] == 0) & (noise2(W, D, 3, "road") > 0.28)
a.v[:, G][m] = p.num("mossy_pavement")
a.vines(0.04, 1, 9, (slice(0, W), slice(G + 1, H), slice(0, D)))
a.grow(0.07, 2, (slice(0, W), slice(G, H), slice(0, D)))
a.grow(0.22, 5, (slice(80, 180), slice(0, G + 2), slice(80, 160)))
for k, (x0, z0, s) in enumerate([(14, 40, 1.5), (20, 190, 1.7), (232, 40, 1.4), (246, 176, 1.8), (196, 232, 1.3), (22, 238, 1.2), (276, 120, 1.6)]): a.tree(x0, G + 1, z0, s, seed=k)
for k, (x0, z0) in enumerate([(6, 90), (10, 96), (238, 70), (243, 78), (270, 206), (274, 212), (278, 204), (34, 214), (72, 218)]): a.cypress(x0, G + 1, z0, 9 + k * 5 % 6)
a.turf(G, 172, "grass_block", plants=("tall_grass", "wildflower", "berry_bush", "tall_grass", "fern"), share=0.09)
# the way of the gladiators: a passage under the seats, stairs down into the pit, and a winding stair to the upper arches
a.box(cx - 96, G + 1, cz - 2, cx - 42, G + 6, cz + 2, "air")
a.box(cx - 96, G, cz - 2, cx - 42, G, cz + 2, "mossy_pavement")
a.box(cx - 42, 1, cz - 2, cx - 25, G + 3, cz + 2, "air")
a.flight(cx - 42, G, cz, 1, 0, G, "worn_travertine", wide=2, up=-1, under=1)
a.box(cx - 91, G + 24, cz - 22, cx - 74, G + 24, cz - 8, "worn_travertine")
a.spiral(cx - 86, cz - 16, G, G + 24, "worn_travertine", r=2, pole="travertine", floors=(G + 12,))
p.chest(a, cx - 30, 1, cz + 3, "ancient", "vault")
p.chest(a, ax + 12, G + 1, az + 12, "ruin_common", "crate")
p.chest(a, cx - 80, G + 25, cz - 12, "ancient", "chest")
p.pad(168, 60, flags="keep_plants")
