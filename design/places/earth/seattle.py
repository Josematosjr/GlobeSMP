"""Seattle: a saucer on three legs, a one-rail train that still waits at its stop, a fish market over the water with a wall nobody should touch,
houses that float, glass flowers, and under the old bridge something that has been holding a car for a very long time."""
from town import *
from city import Building, Ground, front, mounds

p = Place("earth_seattle", "Seattle", "earth", lat=47.3, lon=-122.7, shift=(30, -110), r=205, kind="city", loot="city", lights=34,
          text="It rained here for a hundred years. The coffee is cold, the amplifiers are not.")
W, D, H, S = 330, 292, 140, 14
a = p.piece("city", W, H, D, sit="fixed", y=100 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "seattle", edge=13, rough=32)
X, Z, r = g.X, g.Z, rng("seattle")
XS, ZS = np.array([92, 134, 176, 218, 260, 300]), np.array([28, 70, 112, 154, 196, 238])
HF = g.relief(mounds((262, 60, 21, 78), (262, 236, 12, 62)), XS, ZS); lay = g.top
QX = lambda z: 72 + 4 * np.sin(z / 30.0)                        # the quay
sound = (X < QX(Z)) & (X > 22 + 5 * np.sin(Z / 19)) & (Z > 24 + 4 * np.sin(X / 11)) & (Z < D - 24)
lake = (np.hypot((X - 206) / 1.6, Z - 262) < 25) & (Z < D - 14); wet = sound | lake
centre = (X > 98) & (X < 170) & (Z > 34) & (Z < 106); market = (X > QX(Z)) & (X < 128) & (Z > 118) & (Z < 190)
HF[wet] = S
road, walk = np.zeros((W, D), bool), np.zeros((W, D), bool)
for c in XS: walk |= np.abs(X - c) <= 5; road |= np.abs(X - c) <= 3
for c in ZS: walk |= np.abs(Z - c) <= 5; road |= np.abs(Z - c) <= 3
off = centre | market | wet | (X < QX(Z) + 6); road &= ~off & g.town; walk &= ~off & ~road & g.town
lay(road, "asphalt"); lay(walk, "pavement"); g.road, g.walk = road, walk; g.taken |= road | walk | off
for y in range(S - 5, S + 1): a.v[:, y][wet & g.town] = V("mud" if y == S - 5 else "water" if y <= S - 2 else "air")
for y in range(S + 1, S + 30): a.v[:, y][wet & g.town] = 1
rim = wet & ~(np.roll(wet, 1, 0) & np.roll(wet, -1, 0) & np.roll(wet, 1, 1) & np.roll(wet, -1, 1))
for y in range(S - 4, S - 1): a.v[:, y][rim & (X > 60)] = V("old_concrete")
rock = rim & (X < 60)
for y in range(S - 4, S - 1): a.v[:, y][rock] = V("mossy_stone")
quay = (X >= QX(Z)) & (X < QX(Z) + 6) & (Z > 20) & (Z < D - 20); lay(quay, "driftwood")
def ladder(x, z, dx, dz, m="driftwood"):
    """A way out of the water: three steps along dx, dz up to the bank."""
    for j in range(3): a.box(x + dx * j, S - 4, z + dz * j, x + dx * j + (dz != 0), S - 2 + j, z + dz * j + (dx != 0), m); a.box(x + dx * j, S - 1 + j, z + dz * j, x + dx * j + (dz != 0), S + 5, z + dz * j + (dx != 0), "air")
for z in (44, 110, 200, 250): x = int(QX(z)) - 2; ladder(x, z, 1, 0)
for z in (60, 140, 220): x = int(22 + 5 * np.sin(z / 19)) + 2; ladder(x, z, -1, 0, "mossy_stone")

# ---- the saucer
nx, nz = 120, 84; TOP = S + 88; ST = "plaster_white"
a.cyl(nx, S, nz, 17, S, "polished_granite"); a.cyl(nx, S + 1, nz, 11, S + 6, "tower_glass", inner=10); a.cyl(nx, S + 7, nz, 13, S + 7, ST); a.cyl(nx, S + 1, nz, 9.6, S + 6, "air")
for t in np.arange(3) * 2 * np.pi / 3 + 0.52:                     # three pairs of legs, a narrow waist
    c, s_ = np.cos(t), np.sin(t)
    for e in (-1.6, 1.6):
        q = lambda y: 12.5 - 8.6 * np.sin(min(1, (y - S) / 62) * np.pi / 2) if y < S + 62 else 3.9 + (y - S - 62) / 26 * 5.5
        for y in range(S + 1, TOP): R = q(y); a.box(round(nx + R * c - e * s_), y, round(nz + R * s_ + e * c), round(nx + R * c - e * s_), y, round(nz + R * s_ + e * c), ST); (a.box(round(nx + (R + 1) * c - e * s_), y, round(nz + (R + 1) * s_ + e * c), round(nx + (R + 1) * c - e * s_), y, round(nz + (R + 1) * s_ + e * c), ST) if y < S + 40 or y > S + 72 else None)
    for y in range(S + 12, TOP, 9): R = q(y); a.line((round(nx + R * c - 1.6 * s_), y, round(nz + R * s_ + 1.6 * c)), (round(nx + R * c + 1.6 * s_), y, round(nz + R * s_ - 1.6 * c)), ST, 0.5)
a.cyl(nx, S + 1, nz, 2.9, TOP, "white_steel"); a.cyl(nx, S + 1, nz, 2.3, TOP, "air")
a.cyl(nx, S + 30, nz, 7, S + 30, ST); a.cyl(nx, S + 31, nz, 6.4, S + 32, "tower_glass"); a.cyl(nx, S + 33, nz, 7, S + 33, ST); a.cyl(nx, S + 31, nz, 5.4, S + 32, "air"); a.cyl(nx, S + 31, nz, 2.9, S + 32, "white_steel"); a.cyl(nx, S + 30, nz, 2.3, S + 33, "air")
for y, R, m in ((0, 9, ST), (1, 13, ST), (2, 16, "orange_wool"), (3, 17.4, ST), (8, 17.4, ST), (9, 14, "orange_wool"), (10, 11, ST), (11, 8, ST), (12, 5, ST)): a.cyl(nx, TOP + y, nz, R, TOP + y, m)
a.cyl(nx, TOP + 4, nz, 15, TOP + 7, "tower_glass"); a.cyl(nx, TOP + 4, nz, 14, TOP + 7, "air"); [a.box(round(nx + 15 * np.cos(t)), TOP + 4, round(nz + 15 * np.sin(t)), round(nx + 15 * np.cos(t)), TOP + 7, round(nz + 15 * np.sin(t)), ST) for t in np.arange(24) * np.pi / 12]
a.cyl(nx, TOP, nz, 2.3, TOP + 3, "air"); a.cyl(nx, TOP + 3, nz, 17.4, TOP + 3, "polished_granite", inner=2.6); [a.box(round(nx + 9 * np.cos(t)), TOP + 4, round(nz + 9 * np.sin(t)), round(nx + 9 * np.cos(t)), TOP + 4, round(nz + 9 * np.sin(t)), "spruce_planks") for t in np.arange(10) * np.pi / 5]; [a.box(round(nx + 11 * np.cos(t)), TOP + 7, round(nz + 11 * np.sin(t)), round(nx + 11 * np.cos(t)), TOP + 7, round(nz + 11 * np.sin(t)), "lamp") for t in np.arange(6) * np.pi / 3]
a.cone(nx, TOP + 13, nz, 2, TOP + 30, ST, 0.3); a.box(nx, TOP + 31, nz, nx, TOP + 32, nz, "lamp"); a.spiral(nx, nz, S, TOP + 3, "metal_grate", 1, "old_steel", floors=(S + 30, TOP + 3)); a.box(nx - 1, S + 1, nz + 2, nx + 1, S + 3, nz + 12, "air"); a.box(nx - 1, S + 31, nz + 2, nx + 1, S + 32, nz + 4, "air")

# ---- glass flowers in a glass house, and the building that melted
lay(centre & (HF == S) & (np.hypot(X - nx, Z - nz) > 17.4), "grass_block"); lay(centre & ((np.abs(X - 134) < 2.4) | (np.abs(Z - 70) < 2.4)) & (np.hypot(X - nx, Z - nz) > 17.4), "path_stones")
gx0, gz0 = 102, 38
for x in range(gx0, gx0 + 25): [a.box(x, S + 1, gz0 + v, x, S + 1 + int(9 * np.sqrt(max(0, 1 - ((v - 7) / 7.6) ** 2))), gz0 + v, "white_steel" if x % 6 == 0 else "glass") for v in range(15)]; [a.box(x, S + 1, gz0 + v, x, int(S + 9 * np.sqrt(max(0, 1 - ((v - 7) / 7.6) ** 2))), gz0 + v, "air") for v in range(1, 14)] if gx0 < x < gx0 + 24 else None
a.box(gx0 + 24, S + 1, gz0 + 6, gx0 + 24, S + 3, gz0 + 8, "air"); a.box(gx0, S + 1, gz0 + 6, gx0, S + 3, gz0 + 8, "air")
for k in range(34):
    x, z = int(r.integers(gx0 + 2, gx0 + 23)), int(r.integers(gz0 + 1, gz0 + 14)); c = ("red_glass", "yellow_glass", "blue_glass", "purple_glass", "green_glass", "amber_lamp", "azure_lamp")[k % 7]; h = int(r.integers(1, 5))
    if abs(z - gz0 - 7) < 2: continue
    a.box(x, S + 1, z, x, S + min(h, 6 if abs(z - gz0 - 7) < 5 else 3), z, c)
[a.box(x, S + 8, gz0 + 7, x + 1, S + 8, gz0 + 7, ("red_glass", "yellow_glass", "azure_lamp", "purple_glass")[x % 4]) for x in range(gx0 + 2, gx0 + 23, 2)]
xx, yy, zz = np.arange(140, 169)[:, None, None], np.arange(H)[None, :, None], np.arange(38, 104)[None, None, :]; blob = np.zeros((29, H, 66), bool); tint = np.zeros((29, H, 66), int)
for i, (cx, cz, R, h) in enumerate(((152, 48, 9, 15), (156, 62, 11, 19), (150, 78, 9, 13), (157, 92, 10, 17))): m = np.hypot((xx - cx) / R, np.hypot((yy - S) / h, (zz - cz) / (R * 1.05))) < 1; tint[m & ~blob] = i; blob |= m
blob &= (yy > S); inn = np.zeros_like(blob); inn[2:-2, 1:-2, 2:-2] = blob[4:, 1:-2, 2:-2] & blob[:-4, 1:-2, 2:-2] & blob[2:-2, 1:-2, 4:] & blob[2:-2, 1:-2, :-4] & blob[2:-2, 3:, 2:-2]; sub = a.v[140:169, :, 38:104]
for i, m in enumerate(("container_red", "metal_panel", "container_blue", "gold_block")): sub[blob & (tint == i)] = V(m)
sub[inn] = 1; ii = np.broadcast_to(yy == S, blob.shape) & np.broadcast_to(blob[:, S + 1:S + 2, :], blob.shape); sub[ii] = V("polished_slate")
a.box(140, S + 1, 61, 150, S + 4, 63, "air"); [a.box(x, S + 1, z, x, S + 3, z, m) for x, z, m in ((152, 46, "black_iron"), (155, 46, "black_iron"), (153, 58, "red_lacquer"), (158, 58, "red_lacquer"), (150, 80, "black_iron"))]; a.box(151, S + 1, 90, 160, S + 1, 97, "spruce_planks"); a.box(152, S + 2, 96, 154, S + 4, 96, "black_iron"); a.box(157, S + 2, 96, 159, S + 4, 96, "black_iron"); a.box(155, S + 2, 93, 156, S + 3, 94, "red_lacquer"); [a.box(x, S + 12, z, x, S + 12, z, c) for x, z, c in ((156, 62, "station_violet"), (152, 50, "azure_lamp"), (157, 92, "amber_lamp"), (150, 78, "station_violet"))]

# ---- the train on one rail
RX = 176; RY = S + 11                                             # it runs down the avenue and right through the melted house
for z in range(44, 206):
    if not g.town[RX, z]: continue
    a.box(RX, RY, z, RX, RY + 1, z, "old_concrete")
    if z % 14 == 0 and not (np.abs(ZS - z) < 4).any(): a.box(RX, HF[RX, z] + 1, z, RX, RY - 1, z, "old_concrete"); a.box(RX - 1, RY - 1, z, RX + 1, RY - 1, z, "old_concrete")
for k in range(3):
    z0 = 116 + k * 12; a.box(RX - 1, RY + 2, z0, RX + 1, RY + 5, z0 + 10, "plaster_white"); a.box(RX - 1, RY + 3, z0 + 1, RX + 1, RY + 4, z0 + 9, "tower_glass"); a.box(RX, RY + 3, z0 + 1, RX, RY + 4, z0 + 9, "air"); a.box(RX - 1, RY + 2, z0, RX + 1, RY + 2, z0 + 10, ("container_red", "container_blue", "container_red")[k]); a.box(RX, RY + 3, z0 + 10, RX, RY + 4, z0 + 12, "air") if k < 2 else a.box(RX - 1, RY + 3, z0 + 10, RX + 1, RY + 4, z0 + 10, "tower_glass")
    a.box(RX, RY + 2, z0 + 11, RX, RY + 2, z0 + 11, "metal_grate") if k < 2 else None
[a.box(RX, RY + 3, z, RX, RY + 4, z + 2, "air") for z in (126, 138)]
a.box(RX + 2, RY + 2, 118, RX + 6, RY + 2, 140, "old_concrete"); a.box(RX + 7, RY + 3, 118, RX + 7, RY + 3, 140, "black_iron"); a.box(RX + 2, RY + 7, 118, RX + 7, RY + 7, 140, "red_lacquer"); [a.box(RX + 7, S + 1, z, RX + 7, RY + 6, z, "white_steel") for z in (118, 129, 140)]; a.box(RX + 1, RY + 3, 122, RX + 1, RY + 5, 123, "air")
for j in range(RY + 2 - S): z = 141 + j; y = RY + 1 - j; (a.box(RX + 4, S, z, RX + 6, y, z, "old_concrete"), a.box(RX + 4, y + 1, z, RX + 6, y + 5, z, "air"), a.box(RX + 7, y + 1, z, RX + 7, y + 1, z, "black_iron")) if y > HF[RX + 5, z] else None
g.taken[RX + 1:RX + 9, 114:158] = True

# ---- the market on the bluff, its red letters, its wall
lay(market, "path_stones"); mx = 86
a.room(mx, S, 124, mx + 14, S + 8, 184, "plaster_cream", "path_stones", "roof_tile_brown"); a.box(mx + 14, S + 1, 126, mx + 14, S + 5, 182, "air"); [a.box(mx + 14, S + 1, z, mx + 14, S + 8, z, "green_copper") for z in range(124, 185, 6)]; a.box(mx + 15, S + 6, 124, mx + 17, S + 6, 184, "green_copper"); a.windows(mx, S + 2, 124, mx + 14, S + 5, 184, "cottage_window", 2, 2, 2, 9)
a.box(mx + 14, S + 1, 126, mx + 14, S + 5, 182, "air"); [a.box(mx + 14, S + 1, z, mx + 14, S + 5, z, "green_copper") for z in range(130, 183, 12)]
for i, z in enumerate(range(127, 180, 7)):                        # fish on ice, fruit, flowers
    a.box(mx + 9, S + 1, z, mx + 11, S + 1, z + 4, "oak_planks"); [a.box(mx + 9 + (q % 3), S + 2, z + q // 3 + 1 - (q // 3 > 2), mx + 9 + (q % 3), S + 2, z + q // 3 + 1 - (q // 3 > 2), ((("ice", "iron_block"), ("orange_wool", "red_wool"), ("tulip", "sunflower"), ("green_wool", "yellow_wool"))[i % 4])[(q * 5 + i) % 2]) for q in range(9)]; a.box(mx + 10, S + 7, z + 2, mx + 10, S + 7, z + 2, "lamp")
    a.box(mx + 1, S + 1, z, mx + 3, S + 3, z + 3, ("bookshelf", "crate", "barrel", "bookshelf")[i % 4]); a.box(mx + 1, S + 1, z + 1, mx + 1, S + 3, z + 2, "air")
a.box(mx + 11, S + 9, 124, mx + 11, S + 12, 124, "old_steel"); a.box(mx + 11, S + 9, 160, mx + 11, S + 12, 160, "old_steel")
word = ["#...#.###.####.#..#.####.###", "##.##.#.#.#..#.#.#..#.....#.", "#.#.#.###.###..##...###...#.", "#...#.#.#.#.#..#.#..#.....#.", "#...#.#.#.#..#.#..#.####..#."]
for i, line in enumerate(word):
    for j, ch in enumerate(line): a.box(mx + 12, S + 17 - i, 170 - j, mx + 12, S + 17 - i, 170 - j, "container_red") if ch == "#" else None
for z in (143, 170): a.box(mx + 11, S + 9, z, mx + 11, S + 17, z, "old_steel")
a.cyl(mx + 11, S + 14, 136, 4, S + 14, "air"); [a.box(mx + 11, S + 14 + u, 134 + v, mx + 11, S + 14 + u, 134 + v, "lamp" if np.hypot(u, v) < 3 else "container_red") for u in range(-4, 5) for v in range(-4, 5) if np.hypot(u, v) < 4.3]; a.box(mx + 11, S + 9, 134, mx + 11, S + 10, 134, "old_steel"); a.box(mx + 12, S + 14, 134, mx + 12, S + 16, 134, "black_iron"); a.box(mx + 12, S + 14, 134, mx + 12, S + 14, 136, "black_iron")
a.box(118, S + 1, 122, 126, S + 9, 188, "red_brick_old"); a.windows(118, S + 2, 122, 126, S + 7, 188, "cottage_window", 2, 2, 3, 2, "cottage_window_lit", 0.4, 3); a.box(118, S + 10, 122, 126, S + 10, 188, "limestone"); a.box(118, S + 1, 150, 126, S + 6, 155, "air"); GUM = ("pink_wool", "lilac_wool", "yellow_wool", "green_wool", "container_blue", "orange_wool", "plaster_white", "red_wool")
for x in range(118, 127):                                           # the wall nobody should touch
    for y in range(S + 1, S + 7): [a.box(x, y, z, x, y, z, GUM[int(rng("gum", x, y, z).integers(0, 8))]) for z in (149, 156) if rng("gu", x, y, z).random() < 0.8]
g.taken[84:128, 118:190] = True
a.box(112, S + 1, 136, 114, S + 2, 137, "gold_block"); a.box(111, S + 2, 136, 111, S + 2, 137, "gold_block")       # the brass pig

# ---- piers: a ferry, a wheel
for z0, L in ((94, 34), (214, 30)):
    a.box(int(QX(z0)) - L, S, z0 - 4, int(QX(z0)) + 1, S, z0 + 4, "driftwood"); a.box(int(QX(z0)) - L, S + 1, z0 - 4, int(QX(z0)), S + 10, z0 + 4, "air"); [a.box(x, S - 5, z0 + s * 4, x, S - 1, z0 + s * 4, "dark_beam") for x in range(int(QX(z0)) - L, int(QX(z0)), 6) for s in (-1, 1)]
wy, wz, wx, R = S + 21, 214, 50, 18
for k in range(80): t = k * np.pi / 40; [a.box(wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t)), wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t)), "white_steel") for e in (-2, 2)]
for k in range(12):
    t = k * np.pi / 6; [a.line((wx + e, wy, wz), (wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t))), "white_steel", 0.4) for e in (-2, 2)]; y, z = round(wy + R * np.sin(t)), round(wz + R * np.cos(t)); a.box(wx - 1, y - 2, z - 1, wx + 1, y, z + 1, "tower_glass"); a.box(wx - 1, y - 3, z - 1, wx + 1, y - 3, z + 1, ("azure_lamp", "station_violet")[k % 2])
for e in (-3, 3): a.line((wx + e, S, wz - 9), (wx + e, wy, wz), "white_steel", 0.8); a.line((wx + e, S, wz + 9), (wx + e, wy, wz), "white_steel", 0.8)
a.box(wx - 1, S + 1, wz - 1, wx + 1, S + 3, wz + 1, "air")
fx, fz = 36, 160                                                    # the ferry, both ends the front
for z in range(fz - 26, fz + 27):
    w = int(round(7 * min(1, (27 - abs(z - fz)) / 7) ** 0.5)); a.box(fx - w, S - 4, z, fx + w, S, z, "navy_panel"); a.box(fx - w, S, z, fx + w, S, z, "metal_grate"); a.box(fx - w, S + 1, z, fx - w, S + 5, z, "plaster_white"); a.box(fx + w, S + 1, z, fx + w, S + 5, z, "plaster_white"); a.box(fx - w, S + 2, z, fx - w, S + 3, z, "glass" if z % 4 else "plaster_white"); a.box(fx + w, S + 2, z, fx + w, S + 3, z, "glass" if z % 4 else "plaster_white"); a.box(fx - w + 1, S + 1, z, fx + w - 1, S + 4, z, "air") if abs(z - fz) < 26 else None; a.box(fx - w, S + 5, z, fx + w, S + 5, z, "plaster_white")
a.box(fx - 5, S + 6, fz - 17, fx + 5, S + 9, fz + 17, "plaster_white"); a.windows(fx - 5, S + 7, fz - 17, fx + 5, S + 8, fz + 17, "glass", 3, 2, 1, 9); a.box(fx - 4, S + 6, fz - 16, fx + 4, S + 8, fz + 16, "air"); [a.box(fx - 3, S + 10, fz + e * 13 - 2, fx + 3, S + 13, fz + e * 13 + 2, "plaster_white") or a.box(fx - 3, S + 11, fz + e * 13 - 2, fx + 3, S + 12, fz + e * 13 + 2, "tower_glass") for e in (-1, 1)]; a.box(fx - 1, S + 10, fz - 2, fx + 1, S + 16, fz + 2, "container_green"); a.box(fx - 1, S + 15, fz - 2, fx + 1, S + 15, fz + 2, "plaster_white")
[a.car(fx + e, S + 1, fz + v, "z", c, v) for e, v, c in ((-4, -14, "container_red"), (3, -4, "white_steel"), (-4, 8, "container_yellow"))]
for j in range(6): a.box(fx + 1, S + 1, fz - 1 + j, fx + 2, S + j, fz - 1 + j, "metal_panel") if j else None; a.box(fx + 1, S + 1 + j, fz - 1 + j, fx + 2, S + 4 + j, fz - 1 + j, "air")
a.box(fx + 1, S + 5, fz + 5, fx + 2, S + 5, fz + 5, "metal_panel")
a.box(fx + 6, S, fz - 2, int(QX(fz)) + 1, S, fz + 2, "driftwood"); a.box(fx + 7, S + 1, fz - 2, int(QX(fz)) + 1, S + 5, fz + 2, "air"); a.box(fx + 6, S + 1, fz - 1, fx + 7, S + 4, fz + 1, "air"); a.box(fx - 4, S + 8, fz + 14, fx - 4, S + 8, fz + 14, "lamp")

# ---- the lake: floating houses, the bridge, and what lives under it
FL = (("red_lacquer", "roof_slate"), ("plaster_blue", "driftwood"), ("yellow_wool", "roof_slate"), ("container_green", "roof_tile_brown"), ("spruce_planks", "roof_tile_red"))
for i, x in enumerate((172, 183, 221, 232)):
    z = 250; a.box(x - 1, S - 3, z - 1, x + 8, S - 1, z + 8, "driftwood"); a.box(x - 1, S, z - 1, x + 8, S + 14, z + 8, "air"); house(a, x, S, z, 8, 7, 1 + (i % 2), FL[i][0], FL[i][1], i, "n", 0.7, "dark_beam", "driftwood")
a.box(170, S - 2, 246, 240, S - 1, 247, "driftwood"); a.box(170, S, 246, 240, S + 4, 247, "air"); [a.box(x, S - 1, 247, x + 1, S - 1, 249, "driftwood") for x in (176, 187, 225, 236)]
for j in range(2): a.box(174, S - 4, 245 - j, 176, S - 1 + j, 245 - j, "driftwood"); a.box(174, S + j, 245 - j, 176, S + 5, 245 - j, "air")
bx = 206                                                             # the old bridge goes over the water from the avenue
for z in range(238, D - 6):
    y = S + min(11, (z - 236)) if z < 270 else S + max(0, min(11, D - 8 - z)); a.box(bx - 4, y, z, bx + 4, y, z, "asphalt"); a.box(bx - 5, y, z, bx - 5, y + 1, z, "green_copper"); a.box(bx + 5, y, z, bx + 5, y + 1, z, "green_copper"); a.box(bx - 4, y + 1, z, bx + 4, y + 6, z, "air"); (a.box(bx - 5, y - 1, z, bx + 5, y - 1, z, "green_copper") if y > S + 1 else None); (a.box(bx - 5, S - 4, z, bx - 4, y - 1, z, "old_concrete"), a.box(bx + 4, S - 4, z, bx + 5, y - 1, z, "old_concrete")) if z in (248, 249, 268, 269) else None
tx, tz = bx, 257; T = "old_concrete"                                 # he sits in the dark, one hand on a car, one eye of glass
a.box(tx - 6, S - 4, tz - 3, tx + 6, S - 1, tz + 3, "mossy_concrete"); xx, yy, zz = np.arange(W)[:, None, None] - tx, np.arange(H)[None, :, None] - (S + 1), np.arange(D)[None, None, :] - (tz + 1); m = (np.sqrt((xx / 4.6) ** 2 + (yy / 6.6) ** 2 + (zz / 3.2) ** 2) < 1) & (yy >= -1); a.v[m] = V(T); a.box(tx - 2, S + 4, tz - 3, tx - 2, S + 4, tz - 2, "iron_block"); a.box(tx + 2, S + 4, tz - 3, tx + 2, S + 4, tz - 2, "black_iron"); a.box(tx, S + 2, tz - 4, tx, S + 3, tz - 2, T); a.box(tx - 3, S, tz - 3, tx + 3, S + 1, tz - 2, "mossy_concrete")
for s in (-1, 1): a.box(tx + s * 4, S, tz - 4, tx + s * 6, S + 1, tz + 2, T); [a.box(tx + s * u, S, tz - 5, tx + s * u, S, tz - 5, T) for u in (4, 6)]
a.box(tx - 7, S, tz - 4, tx - 5, S + 1, tz, "container_red"); a.box(tx - 7, S + 1, tz - 3, tx - 5, S + 1, tz - 2, "glass"); a.box(tx - 6, S + 2, tz - 5, tx - 5, S + 2, tz - 1, T)
a.box(tx - 8, S - 4, 248, tx + 8, S - 1, 254, "mossy_concrete"); a.box(tx - 3, S, 248, tx + 3, S + 3, 252, "air"); a.box(tx - 8, S, 248, tx + 8, S, 252, "air"); a.box(tx + 8, S - 2, 246, tx + 8, S - 1, 250, "driftwood"); a.box(tx - 8, S - 2, 246, tx - 8, S - 1, 250, "driftwood")

# ---- a club in a cellar: black walls, a stage, a stack of amplifiers
def club(x, z):
    a.box(x, S - 7, z, x + 19, S + 6, z + 15, "red_brick_old"); a.box(x + 1, S - 6, z + 1, x + 18, S - 1, z + 14, "air"); a.box(x + 1, S - 7, z + 1, x + 18, S - 7, z + 14, "spruce_planks"); a.walls(x, S - 6, z, x + 19, S - 1, z + 15, "black_iron"); a.box(x + 1, S + 1, z + 1, x + 18, S + 5, z + 14, "air"); a.box(x + 1, S, z + 1, x + 18, S, z + 14, "old_concrete")
    a.box(x + 1, S - 6, z + 1, x + 5, S - 6, z + 14, "dark_beam"); [a.box(x + 1, S - 5, z + v, x + 1, S - 5 + (v % 3), z + v + 1, "black_iron") for v in (2, 4, 9, 11)]; a.box(x + 3, S - 5, z + 7, x + 3, S - 4, z + 7, "red_lacquer"); a.box(x + 2, S - 5, z + 8, x + 2, S - 5, z + 8, "gold_block"); [a.box(x + 5, S - 1, z + v, x + 5, S - 1, z + v, c) for v, c in ((3, "station_violet"), (7, "red_glass"), (11, "azure_lamp"))]
    a.box(x + 15, S - 6, z + 2, x + 15, S - 5, z + 9, "dark_beam"); a.box(x + 18, S - 5, z + 2, x + 18, S - 3, z + 9, "bookshelf"); a.box(x + 16, S - 1, z + 5, x + 16, S - 1, z + 5, "lamp")
    [(a.box(x + 9 + j, S - 6, z + 12, x + 9 + j, S - 6 + j, z + 14, "old_concrete"), a.box(x + 9 + j, S - 5 + j, z + 12, x + 9 + j, S - 2 + j, z + 14, "air")) for j in range(7)]
    a.box(x + 8, S + 1, z, x + 10, S + 4, z, "air"); a.box(x + 8, S + 1, z + 15, x + 10, S + 4, z + 15, "air"); [a.box(x + u, S + 5, zz, x + u, S + 5, zz, ("station_violet", "red_glass")[u % 2]) for u in range(5, 15) for zz in (z - 1, z + 16)]; a.windows(x, S + 2, z, x + 19, S + 4, z + 15, "cottage_window", 2, 2, 3, 3); a.walls(x, S + 7, z, x + 19, S + 7, z + 15, "limestone")
    g.take(x, z, 20, 16, 1); return x + 2, S - 5, z + 13
cl = next((club(x, z) for x, z in ((224, 160), (224, 118), (182, 160), (266, 160), (140, 200)) if g.free(x, z, 20, 16)), None)

# ---- towers downtown, wooden houses up the hills
def tower(x, z, w, d, k): s = rng("st", k); b = Building(p, w, d, int(np.clip(20 - abs(z - 134) / 12 + s.normal(0, 4), 6, 23)), ("glass", "slab", "brickdeco", "glass", "stone")[k % 5], k, 1, float(s.choice([0.12, 0.25, 0.4])), 0.07); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete"); b.set(a, x, S + 1, z)
n = 0
for i in range(1, 5):
    for j in range(2, 4):
        for u in (6, 21):
            for v in (6, 21):
                x, z = XS[i] + u, ZS[j] + v
                if n < 15 and g.free(x, z, 14, 14) and np.ptp(HF[x:x + 14, z:z + 14]) == 0: tower(x, z, 14, 14, n); g.take(x, z, 14, 14, 0); n += 1
COL = (("container_green", "plaster_cream"), ("plaster_blue", "plaster_white"), ("spruce_planks", "container_red"), ("plaster_cream", "container_green"), ("container_red", "plaster_white"), ("driftwood", "plaster_white"), ("plaster_ochre", "dark_beam"), ("navy_panel", "plaster_cream"))
def bungalow(x, z, face, k, w=10, d=12):
    """A craftsman's house: a deep porch on tapered posts, a wide roof, one window in the gable."""
    s = rng("cr", k); b, T = front(a, x, z, w, d, face); c, t = COL[k % 8] if k % 3 else COL[(k * 5) % 8]; q = T(5, -1); F = int(HF[min(W - 1, q[0]), min(D - 1, q[1])]); G = "cottage_window_lit" if s.random() < 0.3 else "cottage_window"; e = 5 + (k % 4 == 0) * 4
    b(0, S - 1, 0, w - 1, F, d - 1, "mossy_cobblestone"); b(0, F + 1, 0, w - 1, F + 18, d - 1, "air"); b(0, F + 1, 3, w - 1, F + e - 1, d - 1, c); b(1, F + 1, 4, w - 2, F + 3, d - 2, "air"); b(1, F, 1, w - 2, F, d - 2, "oak_planks")
    if e > 5: b(1, F + 5, 4, w - 2, F + 7, d - 2, "air"); [b(1, F + 1, 5 + j, 1, F + 1 + j, 5 + j, "oak_planks") for j in range(4)]; [b(1, F + 2 + j, 5 + j, 1, F + 5 + j - (j == 3), 5 + j, "air") for j in range(4)]; b(1, F + 5, 9, 1, F + 7, 9, "air")
    for u in (0, w - 1): b(u, F + 1, 0, u, F + 4, 0, t); b(u, F + 1, 0, u, F + 2, 0, "cobblestone")
    b(0, F + 1, 0, w - 1, F + 1, 0, t); b(4, F + 1, 0, 5, F + 1, 0, "air")
    for y in range(F + 1, F + e, 4): b(1, y + 1, 3, 2, y + 2, 3, G); b(7, y + 1, 3, 8, y + 2, 3, G); [b(u, y + 1, v, u, y + 2, v, "cottage_window") for u in (0, w - 1) for v in (6, 9)]; b(3, y + 1, d - 1, 4, y + 2, d - 1, "cottage_window")
    b(5, F + 1, 3, 5, F + 2, 3, "air"); y = F + e
    for j in range(6): b(-1 + j, y + j, -1, -1 + j, y + j, d, ("roof_slate", "roof_tile_brown", "roof_slate")[k % 3]); b(w - j, y + j, -1, w - j, y + j, d, ("roof_slate", "roof_tile_brown", "roof_slate")[k % 3]); (b(j, y + j, 0, w - 1 - j, y + j, 0, t), b(j, y + j, d - 1, w - 1 - j, y + j, d - 1, c)) if j < 5 else None
    b(4, y + 1, 0, 5, y + 2, 0, G); b(8, y, 8, 8, y + 5, 8, "red_brick_old")
    g.take(x, z, w if face in "ns" else d, d if face in "ns" else w, 1); return T(2, d - 3), F + 1
rows, k = [], 0
for i in range(len(XS)):
    x1 = XS[i + 1] if i + 1 < len(XS) else W - 6
    for j in range(len(ZS)):
        z1 = ZS[j + 1] if j + 1 < len(ZS) else D - 4
        for x in range(XS[i] + 7, x1 - 14, 12):
            for face, z in (("n", ZS[j] + 7), ("s", z1 - 18)):
                if g.free(x - 1, z - 1, 12, 14) and (face == "n" or j + 1 < len(ZS)) and np.ptp(HF[x:x + 10, z:z + 12]) < 9: rows.append(bungalow(x, z, face, k)); k += 1
print("   ", n, "towers", k, "houses", "club", cl is not None)
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1)
for q in range(260):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8)); y = HF[x, z]
    if not g.town[x, z] or a.v[x, y, z] != V("grass_block") or wet[max(0, x - 3):x + 4, max(0, z - 3):z + 4].any() or (a.v[x - 2:x + 3, y + 1:y + 40, z - 2:z + 3] > 1).any(): continue
    a.pine(x, y + 1, z, int(r.integers(10, 19))) if q % 3 else a.tree(x, y + 1, z, 0.9, "maple_log", "oak_leaves", q)
for q in range(150):
    x, z = int(r.integers(80, W - 12)), int(r.integers(12, D - 40)); y = HF[x, z]
    if road[x, z] and q % 3 == 0 and np.ptp(HF[x - 4:x + 6, z - 4:z + 6]) == 0 and (a.v[x - 1:x + 6, y + 1, z - 1:z + 6] < 2).all(): a.car(x, y + 1, z, "x" if min(abs(ZS - z)) < 4 else "z", ("container_green", "container_blue", "white_steel", "rusty_steel", "container_yellow")[q % 5], q)
    elif walk[x, z] and q % 3 and (a.v[x - 1:x + 2, y + 1:y + 8, z - 1:z + 2] < 2).all(): a.lamp(x, y + 1, z, 4, "black_iron")
pud = (noise2(W, D, 7, "rain") > 0.72) & road & sky & (HF == S) & (g.edge > 20)       # it still rains
for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1)): pud &= np.roll(sky & (HF == S), (u, v), (0, 1)) & (a.v[:, S] != 1)
a.v[:, S - 1][pud] = V("asphalt"); a.v[:, S][pud] = V("water")
a.swap("asphalt", "moss_block", 0.12, 6, 3); a.swap("pavement", "mossy_pavement", 0.45, 6, 4); a.vines(0.006, 5, 8, (slice(118, W), slice(S + 1, H), slice(108, 240)))
a.spiral(nx, nz, S, TOP + 3, "metal_grate", 1, "old_steel", floors=(S + 30, TOP + 3))

p.chest(a, nx + 11, TOP + 4, nz + 4, "city", "vault"); p.chest(a, RX, RY + 3, 148, "city", "chest"); p.chest(a, fx - 3, S + 6, fz - 12, "shipwreck", "chest"); p.chest(a, tx - 3, S, 252, "ruin_common", "chest"); p.chest(a, mx + 5, S + 1, 158, "settlement", "crate")
if cl: p.chest(a, *cl, "city", "chest")
(q, y) = rows[5]; p.chest(a, q[0], y, q[1], "city", "crate")
p.pad(125, 34, y=100, at=(-30, 0)); p.pad(125, 34, y=100, at=(35, 0))
