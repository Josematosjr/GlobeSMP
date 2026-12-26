"""Berlin: a gate with green horses, a parliament under a glass egg you can walk up inside, a needle with a silver ball, grey blocks to get lost between,
and a painted wall that divides nothing any more. Below the avenue there is a station where trains never stopped."""
from town import *
from city import Building, Ground, street_things

p = Place("earth_berlin", "Berlin", "earth", lat=52.52, lon=13.4, shift=(-120, 110), r=225, kind="city", loot="city", lights=26,
          text="They tore the wall down in one night. It took the grass a hundred years to forget where it was.")
W, D, H, S = 372, 312, 150, 22
a = p.piece("city", W, H, D, sit="fixed", y=105 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "berlin", edge=13)
X, Z, r = g.X, g.Z, rng("berlin")
ST = "sandstone_bricks"
AZ = 168                                                       # the avenue
WX = lambda z: 118 + 10 * np.sin(z / 37.0)                     # where the wall ran
strip = (X > WX(Z) - 13) & (X < WX(Z) + 3); plaza = (np.abs(X - 140) < 20) & (np.abs(Z - AZ) < 22); lawn = (np.abs(X - 62) < 40) & (Z > 60) & (Z < 128); stones = (X > 146) & (X < 196) & (Z > 196) & (Z < 240); alex = np.hypot(X - 318, Z - 116) < 30
spree = np.abs(Z - 40 - 9 * np.sin(X / 34)) < 8
road = (np.abs(np.abs(Z - AZ) - 9) < 3) & (X > 158) | (np.abs(Z - AZ) < 5) & (X < 104) | (np.abs(X - 214 - 3 * np.sin(Z / 40)) < 3.4) | (np.abs(X - 274) < 3.4) | (np.abs(Z - 72) < 3.2) & (X > 128) | (np.abs(Z - 250) < 3.2) | (np.abs(X - 26) < 3) | (np.abs(Z - 122) < 3) & (X > 128) & (X < 290) | (np.abs(X - 330) < 3) & (Z > 150)
road &= ~strip & ~plaza & ~lawn & ~stones & ~alex & ~spree
g.streets(road, "asphalt", 3, "pavement"); bank = np.zeros((W, D), bool)
for u in (-3, 0, 3): bank |= np.roll(spree, u, 1)
g.taken |= strip | plaza | lawn | stones | alex | spree | bank | (np.abs(Z - AZ) < 14) & (X > 100)
g.lay(plaza, "path_stones"); g.lay((np.abs(Z - AZ) < 5.5) & (X > 160), "path_stones"); g.lay(alex, "pavement"); g.lay(strip, "sand"); g.lay(strip & (noise2(W, D, 7, "dt") > 0.35), "grass_block")
[a.tree(x, S + 1, AZ + s * 4, 0.8, "birch_log", "birch_leaves", x) for x in range(166, 352, 11) for s in (-1, 1) if g.town[x, AZ] and abs(x - 240) > 9]; [a.lamp(x + 5, S + 1, AZ, 5, "black_iron") for x in range(166, 346, 22) if g.town[x, AZ] and abs(x - 236) > 9]
for y in range(S - 5, S + 1): a.v[:, y][spree & g.town] = V("sand" if y == S - 5 else "water" if y <= S - 2 else "air")
lip = spree & ~(np.roll(spree, 1, 1) & np.roll(spree, -1, 1))
for y in range(S - 4, S - 1): a.v[:, y][lip & g.town] = V("stone_bricks")
for x in range(24, W - 24, 24):
    for s in (-1, 1):
        z = int(round(40 + 9 * np.sin(x / 34) + s * 7)); (a.box(x, S - 2, z, x + 2, S - 1, z + (s if s > 0 else 0), "stone_bricks"), a.box(x, S - 1, z, x + 2, S + 3, z, "air"), a.box(x, S - 2, z - s, x + 2, S - 2, z - s, "stone_bricks"), a.box(x, S - 1, z, x + 2, S - 1, z + s, "stone_bricks"), a.box(x, S, min(z, z + s), x + 2, S + 3, max(z, z + s), "air")) if g.town[x, z] else None
for bx in (62, 214, 274): zc = int(round(40 + 9 * np.sin(bx / 34))); [a.box(bx - 4, S + (1 if abs(k) < 6 else 0), zc + k, bx + 4, S + (1 if abs(k) < 6 else 0), zc + k, "red_brick_old") for k in range(-11, 12)]; [a.box(bx + w, S + 2 if abs(k) < 6 else S + 1, zc + k, bx + w, S + 2 if abs(k) < 6 else S + 1, zc + k, "red_brick_old") for w in (-4, 4) for k in range(-9, 10)]

# ---- the gate
gx = 140
for i, z in enumerate((-17, -11, -4, 4, 11, 17)): a.box(gx - 5, S + 1, AZ + z - 0, gx + 5, S + 18, AZ + z, ST); [a.cyl(gx + s * 6, S + 1, AZ + z, 1.3, S + 17, ST) for s in (-1, 1)]
a.box(gx - 8, S + 18, AZ - 19, gx + 8, S + 21, AZ + 19, ST); a.box(gx - 9, S + 22, AZ - 20, gx + 9, S + 22, AZ + 20, "sandstone"); a.box(gx - 6, S + 23, AZ - 11, gx + 6, S + 27, AZ + 11, ST); a.box(gx - 7, S + 28, AZ - 12, gx + 7, S + 28, AZ + 12, "sandstone")
GC = "green_copper"                                             # horses, a chariot, wings, a staff
for z in (-5, -2, 2, 5): a.box(gx + 1, S + 31, AZ + z, gx + 5, S + 32, AZ + z, GC); a.box(gx + 5, S + 33, AZ + z, gx + 6, S + 34, AZ + z, GC); a.box(gx + 7, S + 34, AZ + z, gx + 7, S + 34, AZ + z, GC); [a.box(gx + q, S + 29, AZ + z, gx + q, S + 30, AZ + z, GC) for q in (1, 5)]
a.box(gx - 5, S + 30, AZ - 2, gx - 1, S + 31, AZ + 2, GC); [a.cyl(gx - 3, S + 29, AZ + z, 1, S + 31, GC) for z in (-3, 3)]; a.box(gx - 3, S + 32, AZ, gx - 3, S + 37, AZ, GC); a.box(gx - 3, S + 35, AZ - 3, gx - 3, S + 36, AZ + 3, GC); a.box(gx - 1, S + 33, AZ + 1, gx - 1, S + 41, AZ + 1, GC); a.box(gx - 1, S + 40, AZ, gx - 1, S + 40, AZ + 2, "gold_block")
for s in (-1, 1): a.room(gx - 5, S, AZ + s * 27 - 5, gx + 5, S + 9, AZ + s * 27 + 5, ST, "polished_granite", "sandstone"); a.box(gx - 1, S + 1, AZ + s * 22, gx + 1, S + 4, AZ + s * 22, "air"); a.gable(gx - 5, S + 10, AZ + s * 27 - 5, gx + 5, AZ + s * 27 + 5, "green_copper", ST, "z", 1, 1)
g.take(gx - 8, AZ - 34, 17, 68, 1)

# ---- the parliament, and the ramp inside the glass
rx, rz = 62, 94
g.lay(lawn, "grass_block"); a.box(rx - 32, S, rz - 16, rx + 32, S + 1, rz + 16, "limestone")
a.box(rx - 30, S + 1, rz - 14, rx + 30, S + 20, rz + 14, ST); a.windows(rx - 30, S + 4, rz - 14, rx + 30, S + 18, rz + 14, "office_window", 2, 5, 3, 2, "office_window_lit", 0.06, 1); a.walls(rx - 31, S + 20, rz - 15, rx + 31, S + 20, rz + 15, "limestone")
for q in ((-28, -12), (28, -12), (-28, 12), (28, 12)): a.box(rx + q[0] - 4, S + 1, rz + q[1] - 4, rx + q[0] + 4, S + 28, rz + q[1] + 4, ST); a.walls(rx + q[0] - 5, S + 28, rz + q[1] - 5, rx + q[0] + 5, S + 28, rz + q[1] + 5, "limestone"); a.windows(rx + q[0] - 4, S + 21, rz + q[1] - 4, rx + q[0] + 4, S + 26, rz + q[1] + 4, "office_window", 1, 4, 2, 9)
a.box(rx - 12, S + 1, rz + 15, rx + 12, S + 19, rz + 20, "air"); [a.cyl(rx + q, S + 2, rz + 19, 1.1, S + 17, "sandstone") for q in (-11, -7, -3, 3, 7, 11)]; a.box(rx - 13, S + 18, rz + 14, rx + 13, S + 20, rz + 20, ST); [a.box(rx - 13 + k * 2, S + 21 + k, rz + 15, rx + 13 - k * 2, S + 21 + k, rz + 20, ST) for k in range(7)]
for k in range(1): a.box(rx - 13, S, rz + 15, rx + 13, S + 1, rz + 21, "limestone"); a.box(rx - 11, S + 1, rz + 22, rx + 11, S + 1, rz + 22, "limestone") if False else None
a.box(rx - 24, S + 2, rz - 12, rx + 24, S + 18, rz + 12, "air"); a.box(rx - 24, S + 1, rz - 12, rx + 24, S + 1, rz + 12, "polished_granite"); a.box(rx - 2, S + 2, rz + 12, rx + 2, S + 7, rz + 15, "air"); a.box(rx - 24, S + 19, rz - 12, rx + 24, S + 20, rz + 12, ST)
for k in range(4):                                             # purple seats in a bow, the eagle on the wall
    R = 6 + k * 2; [a.box(round(rx + R * np.cos(t)), S + 2, round(rz - 4 + R * np.sin(t) * 0.75), round(rx + R * np.cos(t)), S + 2, round(rz - 4 + R * np.sin(t) * 0.75), "purple_wool") for t in np.arange(0.25, 2.9, 0.16) if abs(t - 1.57) > 0.18]
a.box(rx - 4, S + 2, rz - 10, rx + 4, S + 3, rz - 9, "dark_beam"); [a.box(rx + u, S + 8 + v, rz - 12, rx + u, S + 8 + v, rz - 12, "iron_block") for u in range(-5, 6) for v in range(-3, 5) if abs(u) + abs(v - 1) < 6 and not (abs(u) > 1 and v == -1)]
DY = S + 21; R = 12; a.cyl(rx, DY, rz, R + 1, DY, "white_steel"); a.cyl(rx, S + 19, rz, 4, DY, "air")
for y in range(0, 17):                                         # the glass egg, open on top
    q = R * np.sqrt(max(0.05, 1 - (y / 18.5) ** 2)); a.cyl(rx, DY + 1 + y, rz, q, DY + 1 + y, "white_steel" if y % 5 == 4 else "glass", inner=q - 1.1)
for t in np.arange(0, 2 * np.pi * 1.9, 0.03):                  # the ramp, one step at a time
    y = DY + 1 + int(t / 0.44); q = R * np.sqrt(max(0.05, 1 - ((y - DY + 1) / 18.5) ** 2)) - 1.6
    if y > DY + 13: break
    for d in (0, 1, 1.8): a.box(round(rx + (q - d) * np.cos(t)), y - 1 if False else y, round(rz + (q - d) * np.sin(t)), round(rx + (q - d) * np.cos(t)), y, round(rz + (q - d) * np.sin(t)), "white_steel")
for y in range(DY - 1, DY + 12): a.cone(rx, y, rz, 1.4 + (y - DY + 1) * 0.16, y, "iron_block", 1.4 + (y - DY + 1) * 0.16) if (y % 1 == 0 and y > DY - 2) else None
a.box(rx + 22, S + 2, rz - 6, rx + 28, S + 24, rz, ST); a.box(rx + 23, S + 2, rz - 5, rx + 27, S + 25, rz - 1, "air"); a.spiral(rx + 25, rz - 3, S + 1, S + 20, "polished_granite", 1, "white_steel", floors=(S + 20,)); a.box(rx + 22, S + 2, rz - 4, rx + 22, S + 4, rz - 2, "air"); a.box(rx + 22, S + 21, rz - 4, rx + 22, S + 23, rz - 2, "air"); a.box(rx + 22, S + 24, rz - 6, rx + 28, S + 24, rz, "limestone"); a.box(rx + 12 - 1, DY + 1, rz - 4, rx + 14, DY + 4, rz - 2, "air"); a.box(rx + 24, S + 20, rz - 5, rx + 27, S + 20, rz - 1, ST); a.spiral(rx + 25, rz - 3, S + 1, S + 20, "polished_granite", 1, "white_steel", floors=(S + 20,)); a.box(rx + 13, DY, rz - 4, rx + 14, DY, rz - 2, "white_steel")
g.take(rx - 32, rz - 18, 66, 44, 1)

# ---- the needle with the silver ball
tx, tz = 318, 116
a.cyl(tx, S + 1, tz, 6, S + 8, "old_concrete"); a.cone(tx, S + 9, tz, 5, S + 84, "old_concrete", 3.4); a.cyl(tx, S + 1, tz, 2.6, S + 92, "air")
xx, yy, zz = np.arange(W)[:, None, None] - tx, np.arange(H)[None, :, None] - (S + 90), np.arange(D)[None, None, :] - tz; q = np.s_[tx - 13:tx + 14, S + 77:S + 104, tz - 13:tz + 14]; d = np.sqrt(xx[q[0]] ** 2 + yy[:, q[1]] ** 2 + zz[:, :, q[2]] ** 2); b = a.v[q]; b[(d <= 11.4)] = 1; sh = (d <= 11.4) & (d > 10.2); b[sh] = V("iron_block"); band = np.broadcast_to((yy[:, q[1]] >= 0) & (yy[:, q[1]] <= 2), d.shape); b[sh & band] = V("tower_glass"); b[np.broadcast_to(yy[:, q[1]] == -1, d.shape) & (d < 11)] = V("polished_granite"); lit = np.broadcast_to(yy[:, q[1]] == 5, d.shape); b[sh & lit] = V("container_red")
a.cyl(tx, S + 77, tz, 3.8, S + 88, "old_concrete"); a.cyl(tx, S + 77, tz, 2.6, S + 93, "air"); a.cyl(tx, S + 89, tz, 5, S + 89, "polished_granite"); a.cyl(tx, S + 101, tz, 2, S + 106, "old_concrete"); [a.box(tx - (y < S + 116), y, tz - (y < S + 116), tx + (y < S + 116), y, tz + (y < S + 116), "container_red" if (y // 4) % 2 else "white_steel") for y in range(S + 107, S + 126)]; a.box(tx, S + 126, tz, tx, S + 126, tz, "lamp")
a.spiral(tx, tz, S, S + 89, "metal_grate", 1, "old_steel", floors=(S + 89,)); a.box(tx - 1, S + 1, tz + 2, tx + 1, S + 4, tz + 7, "air"); [a.box(tx + s * 6, S + 95, tz, tx + s * 6, S + 95, tz, "lamp") for s in (-1, 1)]
for k in range(8): t = k * np.pi / 4 + 0.39; a.line((round(tx + 7 * np.cos(t)), S + 6, round(tz + 7 * np.sin(t))), (round(tx + 17 * np.cos(t)), S + 2 + (k % 2) * 5, round(tz + 17 * np.sin(t))), "white_steel", 1.1)
cx, cz = 298, 98; a.cyl(cx, S + 1, cz, 1, S + 4, "old_steel"); a.cyl(cx, S + 5, cz, 3.4, S + 8, "metal_panel"); [a.box(round(cx + 3 * np.cos(t)), S + 6, round(cz + 3 * np.sin(t)), round(cx + 3 * np.cos(t)), S + 7, round(cz + 3 * np.sin(t)), ("container_red", "container_blue", "container_yellow")[int(t * 3) % 3]) for t in np.arange(0, 6.28, 0.5)]   # the clock that told every city's time

# ---- the wall: painted on one side, a watchtower, lamps, a gap people walk through now
paints = ("container_red", "container_blue", "container_yellow", "container_green", "purple_wool", "pink_wool", "plaster_white", "orange_wool", "azure_lamp", "black_iron")
for z in range(14, D - 14):
    x = int(round(WX(z)))
    if not g.town[x, z] or abs(z - AZ) < 26 or abs(z - 40 - 9 * np.sin(x / 34)) < 9 or 246 < z < 254 or rng("gap", z // 9).random() < 0.25: continue
    n = noise2(W, D, 5, "graf")[x, z]; [a.box(x, S + y, z, x, S + y, z, "old_concrete" if rng("gw", z // 3, y // 2).random() < 0.25 else paints[int((noise2(W, D, 6, ("gr", y // 2))[x, z] * 13 + z // 11) % 10)]) for y in range(1, 5)]; a.box(x, S + 5, z, x, S + 5, z, "limestone"); a.box(x - 12, S + 1, z, x - 12, S + 3, z, "old_concrete") if z % 40 < 24 else None
for z in (92, 218): x = int(WX(z)) - 6; a.box(x - 1, S + 1, z - 1, x + 1, S + 9, z + 1, "old_concrete"); a.box(x - 3, S + 10, z - 3, x + 3, S + 14, z + 3, "old_concrete"); a.box(x - 2, S + 11, z - 2, x + 2, S + 13, z + 2, "air"); a.windows(x - 3, S + 12, z - 3, x + 3, S + 12, z + 3, "office_window", 5, 1, 1, 9); a.box(x + 2, S + 1, z, x + 2, S + 10, z, "old_steel") if False else None
for x, z in ((int(WX(250)) - 5, 246),): a.box(x - 3, S + 1, z - 2, x + 3, S + 4, z + 1, "plaster_white"); a.box(x - 2, S + 1, z - 1, x + 2, S + 3, z, "air"); a.box(x, S + 1, z + 1, x, S + 2, z + 1, "air"); a.box(x - 4, S + 5, z - 3, x + 4, S + 5, z + 2, "slate"); a.box(x + 6, S + 1, z, x + 6, S + 5, z, "white_steel"); a.box(x + 5, S + 4, z, x + 7, S + 6, z, "plaster_white"); [a.box(x + q, S + 1, z + 5, x + q + 1, S + 1, z + 6, "sand") for q in (-4, -2, 0)]

# ---- a beer garden under chestnut trees
g.lay(stones, "gravel"); a.walls(147, S + 1, 197, 195, S + 1, 239, "moss_block"); a.box(168, S + 1, 197, 174, S + 1, 197, "air"); a.box(195, S + 1, 214, 195, S + 1, 220, "air"); a.box(168, S + 1, 239, 174, S + 1, 239, "air")
for i, x in enumerate(range(154, 192, 9)):
    for k, z in enumerate(range(204, 236, 10)):
        if (i + k) % 2: a.tree(x, S + 1, z, 1.0, "oak_log", ("oak_leaves", "goldleaf_leaves")[(i * k) % 2], i * 7 + k)
        else: a.box(x - 3, S + 1, z, x + 3, S + 1, z, "spruce_planks"); [a.box(x - 3, S + 1, z + e, x + 3, S + 1, z + e, "dark_beam") for e in (-2, 2)]
house(a, 178, S + 1, 224, 14, 11, 1, "plaster_cream", "roof_tile_red", 77, "w", 0.3, "dark_beam"); a.box(152, S + 1, 234, 158, S + 2, 236, "barrel"); [rope_lights(a, (150, S + 6, z), (176, S + 6, z), 1, 4) for z in (209, 229)]

# ---- the ghost station below the avenue
Y, s0, s1 = S - 16, 196, 292
a.box(s0 - 3, Y - 2, AZ - 13, s1 + 3, Y + 9, AZ + 13, "stone"); a.box(s0, Y - 1, AZ - 10, s1, Y + 6, AZ + 10, "air"); a.box(s0, Y - 1, AZ - 4, s1, Y, AZ + 4, "polished_slate"); a.box(s0, Y - 2, AZ - 10, s1, Y - 2, AZ + 10, "gravel"); [a.box(s0, Y - 1, AZ + z, s1, Y - 1, AZ + z, "rusty_steel") for z in (-8, -6, 6, 8)]
for s in (-1, 1): a.box(s0, Y, AZ + s * 11, s1, Y + 6, AZ + s * 11, "green_copper"); a.box(s0, Y + 3, AZ + s * 11, s1, Y + 3, AZ + s * 11, "plaster_white"); [a.box(x, Y + 2, AZ + s * 11, x + 7, Y + 4, AZ + s * 11, "plaster_white") for x in range(s0 + 8, s1 - 8, 26)]; [a.box(x + 1, Y + 3, AZ + s * 11, x + 6, Y + 3, AZ + s * 11, "black_iron") for x in range(s0 + 8, s1 - 8, 26)]
for x in range(s0 + 4, s1, 8): a.box(x, Y + 1, AZ, x, Y + 6, AZ, "green_copper"); a.box(x - 1, Y + 6, AZ - 2, x + 1, Y + 6, AZ + 2, "green_copper"); (a.box(x + 4, Y + 6, AZ, x + 4, Y + 6, AZ, "lamp") if x % 3 else None)
for k in range(2): q = s0 + 12 + k * 17; a.box(q, Y - 1, AZ + 5, q + 15, Y + 4, AZ + 9, "container_yellow"); a.box(q + 1, Y + 1, AZ + 6, q + 14, Y + 3, AZ + 8, "air"); a.box(q, Y + 2, AZ + 5, q + 15, Y + 3, AZ + 9, "glass"); a.box(q + 1, Y + 1, AZ + 6, q + 14, Y + 3, AZ + 8, "air"); [a.box(u, Y + 2, AZ + 5, u, Y + 3, AZ + 9, "container_yellow") for u in (q, q + 5, q + 10, q + 15)]; a.box(q + 1, Y + 1, AZ + 6, q + 14, Y + 3, AZ + 8, "air"); [a.box(u, Y + 1, AZ + 5, u + 1, Y + 3, AZ + 5, "air") for u in (q + 3, q + 11)]; a.box(q + 1, Y, AZ + 6, q + 14, Y, AZ + 8, "metal_grate")
ex = 240; a.box(ex - 6, Y + 7, AZ - 2, ex + 12, S - 1, AZ + 2, "stone")
n = S - Y; x0 = ex - 7; a.flight(x0 + n, Y + 1, AZ, -1, 0, n, "polished_granite", 1, 1, Y + 1) if False else None
for k in range(n): x = x0 + k; a.box(x, Y, AZ - 1, x, Y + 1 + k if Y + 1 + k <= S else S, AZ + 1, "polished_granite"); a.box(x, Y + 2 + k, AZ - 1, x, min(S + 5, Y + 6 + k), AZ + 1, "air")
a.box(x0, S + 1, AZ - 2, x0 + n - 1, S + 1, AZ - 2, "black_iron"); a.box(x0, S + 1, AZ + 2, x0 + n - 1, S + 1, AZ + 2, "black_iron"); a.box(x0 + n - 5, S, AZ - 1, x0 + n - 1, S + 4, AZ + 1, "air") ; [a.box(x0 + k, S, AZ - 1, x0 + k, min(S, Y + 1 + k), AZ + 1, "polished_granite") for k in range(n - 1, n)]; a.box(x0 + n, S, AZ - 1, x0 + n + 1, S, AZ + 1, "path_stones"); a.box(x0 + n, S + 1, AZ - 1, x0 + n + 1, S + 4, AZ + 1, "air"); a.box(x0 - 1, S + 1, AZ - 2, x0 - 1, S + 7, AZ - 2, "black_iron"); a.box(x0 - 2, S + 6, AZ - 2, x0, S + 8, AZ - 2, "container_blue"); a.box(x0 - 1, S + 7, AZ - 2, x0 - 1, S + 7, AZ - 2, "plaster_white")
g.taken[ex - 12:ex + 16, AZ - 6:AZ + 7] = True

# ---- the domed church and the hall of columns by the river
def dom(x, z):
    a.box(x, S + 1, z, x + 27, S + 20, z + 23, "gothic_stone"); a.windows(x, S + 5, z, x + 27, S + 16, z + 23, "glass", 2, 9, 4, 9); a.cyl(x + 14, S + 21, z + 12, 10, S + 28, "gothic_stone"); a.dome(x + 14, S + 29, z + 12, 10.6, GC, 11, 1.3); a.cyl(x + 14, S + 40, z + 12, 2, S + 43, "gothic_stone"); a.box(x + 14, S + 44, z + 12, x + 14, S + 48, z + 12, "gold_block"); a.box(x + 13, S + 47, z + 12, x + 15, S + 47, z + 12, "gold_block")
    for q in ((3, 3), (24, 3), (3, 20), (24, 20)): a.cyl(x + q[0], S + 21, z + q[1], 3, S + 27, "gothic_stone"); a.dome(x + q[0], S + 28, z + q[1], 3.4, GC, 5, 1.3)
    a.box(x + 2, S + 1, z + 2, x + 25, S + 19, z + 21, "air"); a.cyl(x + 14, S + 19, z + 12, 8.6, S + 37, "air"); a.box(x + 1, S, z + 1, x + 26, S, z + 22, "polished_marble"); a.box(x + 12, S + 1, z + 21, x + 16, S + 8, z + 23, "air"); [a.box(q, S + 1, v, q + 6, S + 1, v, "dark_beam") for q in (x + 5, x + 17) for v in range(z + 9, z + 20, 3)]; a.box(x + 12, S + 1, z + 3, x + 16, S + 3, z + 4, "white_marble"); a.box(x + 14, S + 4, z + 3, x + 14, S + 8, z + 3, "gold_block"); a.box(x + 13, S + 7, z + 3, x + 15, S + 7, z + 3, "gold_block"); a.box(x + 14, S + 18, z + 12, x + 14, S + 19, z + 12, "lamp")
    return x + 23, S + 1, z + 4
fr = [(np.hypot(x - 230, z - 88), x, z) for x in range(130, 330) for z in range(46, 160) if not g.taken[x - 1:x + 29, z - 1:z + 25].any()]
dm = None
if fr: _, x, z = min(fr); dm = dom(x, z); g.take(x, z, 28, 24, 1)

# ---- old houses round courtyards, and the big grey slabs further out
def old(x, z, w, d, f, k):
    s = rng("ab", k); b = Building(p, w, d, int(s.integers(3, 5)), "paris" if s.random() < 0.6 else "stone", k, 1, float(s.choice([0.12, 0.25, 0.4])), 0.05); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete"); q = a.v[x:x + w, S + 1:S + 40, z:z + d]; q[q == V("gothic_stone")] = V(("plaster_cream", "plaster_ochre", "plaster_rose", "gothic_stone", "plaster_white")[int(s.integers(0, 5))])
def platte(x, z, w, d, f, k):
    s = rng("pl", k); h = int(s.integers(6, 12)) * 4; c = ("container_yellow", "container_red", "container_blue", "plaster_blue", "container_green")[k % 5]; a.box(x, S, z, x + w - 1, S + h, z + d - 1, "old_concrete"); a.windows(x, S + 3, z, x + w - 1, S + h - 1, z + d - 1, "office_window", 3, 2, 1, 2, "office_window_lit", 0.05, k)
    for y in range(S + 2, S + h, 4): [a.box(q + (4 if o > 0 else 0), y, z - 1 if o < 0 else z + d, q + 2 + (4 if o > 0 else 0), y + 1, z - 1 if o < 0 else z + d, c) for o in (-1, 1) for q in range(x + 1, x + w - 7, 8)]
    a.box(x + 1, S + 1, z + 1, x + w - 2, S + 4, z + d - 2, "air"); a.box(x + w // 2 - 1, S + 1, z, x + w // 2 + 1, S + 3, z + d - 1, "air"); a.walls(x, S + h + 1, z, x + w - 1, S + h + 1, z + d - 1, "metal_panel")
print("   ", g.lots(5000, 9, (30, 46), (11, 13), platte), "slabs", g.lots(6000, 44, (14, 27), (13, 23), old), "old")
def cabin(x, z, w, d, f, k): house(a, x, S + 1, z, w, d, 1, ("container_green", "spruce_planks", "plaster_blue")[k % 3], "roof_tile_red", k, f, 0.1)
print("   ", g.lots(3000, 14, (7, 9), (6, 8), cabin, street=False), "garden huts")
for k in range(150):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 40, z - 2:z + 3] > 1).any() or a.v[x, S, z] != V("grass_block") or strip[x, z]: continue
    a.tree(x, S + 1, z, 0.7 + r.random() * 0.6, ("oak_log", "birch_log")[k % 2], ("oak_leaves", "birch_leaves")[k % 2], k)
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1); street_things(a, S, g.road & sky, g.walk & sky, 5, 36, 36, 20)
a.swap("asphalt", "grass_block", 0.10, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); up = (slice(0, W), slice(S + 1, H), slice(0, D)); a.vines(0.004, 5, 8, up); a.grow(0.015, 6, (slice(0, W), slice(S, H), slice(0, D)))
a.spiral(tx, tz, S, S + 89, "metal_grate", 1, "old_steel", floors=(S + 89,)); a.spiral(rx + 25, rz - 3, S + 1, S + 20, "polished_granite", 1, "white_steel", floors=(S + 20,))

p.chest(a, tx + 6, S + 90, tz + 4, "city", "vault"); p.chest(a, rx + 5, DY + 1, rz + 5, "city", "chest"); p.chest(a, s1 - 2, Y + 1, AZ + 2, "city", "chest"); p.chest(a, gx + 3, S + 1, AZ + 30, "military", "crate"); p.chest(a, rx - 20, S + 2, rz - 9, "city", "crate")
if dm: p.chest(a, *dm, "ancient", "chest")
p.pad(150, 45, y=105, at=(-40, 0)); p.pad(150, 45, y=105, at=(40, 0))
