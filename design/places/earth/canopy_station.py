"""Canopy Station: a research camp that moved up into the trees and stopped writing home. Rope bridges between giants, a yellow raft lying on the leaves,
an airship still tied to its mast, white domes on the ground with the jungle on the inside, and a hole that glows, which is why they came."""
from land import *

p = Place("earth_canopy_station", "Canopy Station", "earth", lat=0.705, lon=24.5, shift=(0, 0), r=118, kind="settlement", loot="science", lights=16,
          text="Day 212. We have stopped counting species. Something has started counting us.")
W, D, H, S = 184, 164, 104, 24
a = p.piece("camp", W, H, D, sit="fixed", y=106 - S, base="stone"); a.either = True
V, r = p.num, rng("canopy"); LOG, LEAF, WD = "mangrove_log", "mangrove_leaves", "driftwood"
def hills(X, Z): return 7 * noise2(W, D, 40, "cn") + 9 * ease(1.2 - np.hypot(X - 148, Z - 126) / 26)
g = Land(p, a, S, "canopy", hills, edge=9, rough=26, soft=22, corner=40); X, Z = g.X, g.Z
HX, HZ, HR = 48, 116, 13; hole = np.hypot(X - HX, Z - HZ) + 3 * (noise2(W, D, 7, "hole") - 0.5)
trees = [(58, 40, 4.4, 50), (92, 26, 3.8, 46), (124, 44, 4.8, 54), (136, 78, 4.0, 48), (72, 74, 4.2, 47)]
ty = [g.plot(x - 7, z - 7, 15, 15, 0) for x, z, R, h in trees]
g.trail([(96, 158), (100, 136), (104, 112), (106, 92), (96, 78)], 2, "coarse_dirt"); g.trail([(104, 112), (82, 112), (64, 112)], 1.8, "coarse_dirt"); g.trail([(100, 136), (120, 132), (134, 128)], 1.8, "coarse_dirt"); g.trail([(106, 92), (118, 84), (128, 74)], 1.6, "coarse_dirt"); g.trail([(96, 78), (86, 62), (68, 50)], 1.6, "coarse_dirt"); g.trail([(64, 112), (62, 98), (72, 84)], 1.4, "coarse_dirt")
dy = g.plot(88, 84, 14, 14, 1, (104, 92)); dy = [dy, g.plot(110, 96, 18, 18, 1, (106, 104)), g.plot(84, 118, 15, 15, 1, (101, 126))]
hy = g.plot(137, 115, 22, 22, 1, wall="polished_granite"); cy = [g.plot(110, 118, 13, 7, 1, (110, 134)), g.plot(76, 138, 14, 8, 1, (98, 142)), g.plot(106, 142, 14, 8, 1, (99, 146))]
rim = int(np.median(g.F[(hole > HR) & (hole < HR + 4)])); g.F = np.where((hole < HR + 3) & ~g.road, rim, g.F); g.taken |= hole < HR + 5
g.done(grass="jungle_grass", clear=70)

# the hole that glows
R0 = S + rim; m = hole < HR; B = R0 - 19
for u, v in zip(*np.nonzero(m)): a.v[u, B:R0 + 6, v] = 1; a.v[u, B - 1, v] = V("moss_block" if (u * 3 + v) % 4 else "mossy_stone")
for y in range(B, R0): q = (hole >= HR) & (hole < HR + 2.2); a.v[:, y][q] = np.where(noise2(W, D, 5, ("w", y // 3)) > 0.5, V("mossy_stone"), V("limestone"))[q]
pool = np.hypot((X - HX - 3) / 1.3, Z - HZ - 2) < 5.4; a.v[:, B - 4:B - 1].transpose(0, 2, 1)[pool & m] = V("water"); a.v[:, B - 5][pool & m] = V("lumite_lamp"); a.v[:, B - 1][pool & m] = V("water")
turns = 2.0; n = 150                                                 # a path down the wall, one step at a time
for q in np.arange(0, n + 0.1, 0.5):
    t = -0.3 + turns * 2 * np.pi * q / n; y = R0 - round(19 * q / n) - (1 if q else 0)
    for e in np.arange(HR - 2.0, HR + 1.2, 0.5): u, v = round(HX + e * np.cos(t)), round(HZ + e * np.sin(t)); y1 = max(B - 1, y); a.box(u, y1, v, u, y1, v, "polished_limestone" if int(q // 5) % 3 else "mossy_stone"); a.box(u, y1 + 1, v, u, y1 + 4, v, "air")
for q in range(110): t = r.random() * 6.28; e = HR + 0.4; y = int(r.integers(B + 2, R0 - 1)); u, v = round(HX + e * np.cos(t)), round(HZ + e * np.sin(t)); a.v[u, y, v] = V("lumite_lamp" if q % 3 == 0 else "lumite_crystal") if a.v[u, y, v] > 2 and a.v[u, y + 1, v] > 2 and a.v[u, y, v] != V("polished_limestone") else a.v[u, y, v]
x, z = HX - HR - 9, HZ - 2; a.box(x - 1, B - 1, z - 5, x + 8, B + 5, z + 5, "limestone"); a.box(x, B, z - 4, x + 7, B + 4, z + 4, "air"); a.box(x, B - 1, z - 4, x + 14, B - 1, z + 4, "moss_block"); a.box(x + 7, B, z - 1, x + 14, B + 2, z + 1, "air"); [a.cyl(x + u, B, z + v, 0.9, B + h, "lumite_crystal" if h > 2 else "azure_crystal") for u, v, h in ((1, -3, 3), (6, 3, 2), (1, 3, 4), (6, -3, 1))]; a.box(x + 3, B + 4, z, x + 3, B + 4, z, "lumite_lamp")
for u, v in zip(*np.nonzero(m & ~pool)):
    if a.v[u, B, v] == 1 and a.v[u, B - 1, v] in (V("moss_block"), V("mossy_stone")) and r.random() < 0.4: a.v[u, B, v] = V(("glow_shroom", "fern", "glow_shroom", "glow_shroom", "coil_fern")[int(r.integers(5))])

# the giants
P = S + 28
def giant(x, z, R, h, y, k):
    top = y + h; a.cone(x, y - 2, z, R + 3, y + 9, LOG, R); a.cone(x, y + 9, z, R, top, LOG, R * 0.55)
    for t in np.arange(6) * np.pi / 3 + k: a.line((x + R * np.cos(t), y + 8, z + R * np.sin(t)), (x + (R + 5) * np.cos(t), y, z + (R + 5) * np.sin(t)), LOG, 0.9)
    for j, t in enumerate(np.arange(6) * np.pi / 3 + k * 0.7): c, s = np.cos(t), np.sin(t); L = 11 + (j * 5 + k) % 5; yy = top - 9 + (j * 3 + k) % 8; a.line((x, yy - 5, z), (x + L * c, yy, z + L * s), LOG, 0.9); a.dome(x + L * c, yy - 1, z + L * s, 7 + (j + k) % 3, LEAF, 4 + j % 2); a.dome(x + L * c * 0.6, yy + 3, z + L * s * 0.6, 7, LEAF, 4)
    a.dome(x, top - 1, z, 9, LEAF, 5)
for k, ((x, z, R, h), y) in enumerate(zip(trees, ty)): giant(x, z, R, h, y, k)
for k, ((x, z, R, h), y) in enumerate(zip(trees, ty)):               # after the leaves: a deck round every trunk
    a.cyl(x, P + 1, z, 8.4, P + 5, "air", inner=R + 0.2); a.cyl(x, P, z, 8.4, P, WD, inner=R - 1); a.cyl(x, P + 1, z, 8.4, P + 1, "bamboo_log", inner=7.4); [a.line((x + 7 * np.cos(t), P - 1, z + 7 * np.sin(t)), (x + R * np.cos(t), P - 6, z + R * np.sin(t)), "dark_beam", 0.4) for t in np.arange(6) * np.pi / 3]; [a.box(round(x + 7.6 * np.cos(t)), P + 2, round(z + 7.6 * np.sin(t)), round(x + 7.6 * np.cos(t)), P + 2, round(z + 7.6 * np.sin(t)), "lantern") for t in (0.8, 2.9, 5.0)]
def bridge(i, j, sag=3):
    (x0, z0), (x1, z1) = trees[i][:2], trees[j][:2]; L = np.hypot(x1 - x0, z1 - z0); c, s = (x1 - x0) / L, (z1 - z0) / L; n = int(L * 3)
    for pas in range(2):
        for q in range(n + 1):
            d = L * q / n; t = min(1, max(0, (d - 7) / (L - 14))); y = P - round(sag * 4 * t * (1 - t))
            if d < 6.6 or d > L - 6.6: continue
            for e in np.arange(-1.2, 1.21, 0.4):
                u, v = round(x0 + c * d - s * e), round(z0 + s * d + c * e); a.box(u, y, v, u, y, v, WD if (int(d) % 2) else "spruce_planks"); a.box(u, y + 1, v, u, y + 4, v, "air")
            if pas:
                for e in (-2.2, 2.2): u, v = round(x0 + c * d - s * e), round(z0 + s * d + c * e); a.box(u, y + 1, v, u, y + 1, v, "bamboo_log") if a.v[u, y, v] <= 2 or a.v[u, y, v] in (V(LEAF),) else None
for i, j in ((4, 0), (0, 1), (1, 2), (2, 3), (3, 4)): bridge(i, j)
# two ways up: a steel tower by the south tree, and one by the east tree that goes on to the mast
def tower(x, z, y, top, dx, dz):
    [a.box(x + i * 2, y - 2, z + j * 2, x + i * 2, top + 1, z + j * 2, "girder_steel") for i in (-1, 1) for j in (-1, 1)]; a.box(x - 1, y + 1, z - 1, x + 1, top + 3, z + 1, "air"); a.box(x - 2, y, z - 2, x + 2, y, z + 2, "path_stones"); a.box(x - 2, top, z - 2, x + 2, top, z + 2, "metal_grate"); a.spiral(x, z, y, top, "metal_grate", 1, "girder_steel")
    [a.walls(x - 2, yy, z - 2, x + 2, yy, z + 2, "girder_steel") for yy in range(y + 6, top - 2, 7)]
# stairs hang outside the steel rings, so the rings are cut where people pass
sx, sz = trees[4][0] + 1, trees[4][1] + 11; sy = g.y(sx, sz); tower(sx, sz, sy, P, 0, -1); a.box(sx - 1, P, sz - 4, sx + 1, P, sz - 2, "metal_grate"); a.box(sx - 1, P + 1, sz - 5, sx + 1, P + 4, sz - 2, "air"); a.box(sx - 2, sy + 1, sz + 2, sx + 2, sy + 3, sz + 3, "air")
mx, mz = trees[3][0] + 11, trees[3][1]; my = g.y(mx, mz); MT = P + 26; tower(mx, mz, my, MT, -1, 0); a.box(mx - 2, P, mz - 2, mx + 2, P, mz + 2, "metal_grate"); a.spiral(mx, mz, my, MT, "metal_grate", 1, "girder_steel", floors=(P,)); a.box(mx - 4, P, mz - 1, mx - 2, P, mz + 1, "metal_grate"); a.box(mx - 5, P + 1, mz - 1, mx - 2, P + 4, mz + 1, "air"); a.box(mx - 3, my + 1, mz - 1, mx - 2, my + 3, mz + 1, "air"); a.box(mx, MT + 1, mz, mx, MT + 9, mz, "girder_steel"); a.box(mx, MT + 10, mz, mx, MT + 10, mz, "red_wool")
# the airship on its mast, nose to the tower
L, RR = 23, 7.5; ax, ay, az = mx, MT + 12, mz + 5 + L; q = ((a.X - ax) / RR) ** 2 + ((a.Y - ay) / RR) ** 2 + (np.abs(a.Z - az) / L) ** 2.3; sk = q <= 1; inn = ((a.X - ax) / (RR - 1)) ** 2 + ((a.Y - ay) / (RR - 1)) ** 2 + (np.abs(a.Z - az) / (L - 1)) ** 2.3 <= 1
rent = (noise3(W, H, D, 5, "rent") > 0.7) & (a.X > ax + 2) & (a.Y > ay); a.v[sk] = V("yellow_wool"); a.v[sk & (np.abs(a.Y - ay) < 1.4)] = V("plaster_white"); a.v[sk & (a.Z % 9 == 0)] = V("orange_wool"); a.v[inn] = 1; a.v[sk & ~inn & rent] = 1
for s in (-1, 1): a.box(ax + s * 3 - (0 if s > 0 else 6), ay, az + L - 7, ax + s * 9 if s > 0 else ax - 3, ay, az + L - 1, "orange_wool"); a.box(ax, ay + s * 3 - (0 if s > 0 else 6), az + L - 7, ax, ay + (9 if s > 0 else -3), az + L - 1, "orange_wool")
gx0, gz0 = ax - 2, mz + 14; gy = MT; a.box(gx0 - 1, gy, gz0, gx0 + 5, ay - 6, gz0 + 15, "plaster_white"); a.box(gx0, gy + 1, gz0 + 1, gx0 + 4, gy + 3, gz0 + 14, "air"); a.box(gx0 - 1, gy + 2, gz0 + 2, gx0 + 5, gy + 3, gz0 + 13, "cottage_window"); a.box(gx0, gy + 1, gz0 + 1, gx0 + 4, gy + 3, gz0 + 14, "air"); a.box(gx0, gy + 2, gz0 + 15, gx0 + 4, gy + 3, gz0 + 15, "glass"); a.box(ax - 1, gy + 1, gz0, ax + 1, gy + 3, gz0, "air"); a.box(ax, gy + 1, gz0 + 14, ax, gy + 1, gz0 + 14, "exchange_terminal"); a.box(gx0, gy + 1, gz0 + 6, gx0, gy + 1, gz0 + 9, "crate")
a.box(ax - 1, gy, mz + 2, ax + 1, gy, gz0 + 1, "metal_grate"); a.box(ax - 1, gy + 1, mz + 2, ax + 1, gy + 3, gz0, "air"); [a.box(ax + e, gy + 1, mz + 3, ax + e, gy + 1, gz0 - 1, "girder_steel") for e in (-2, 2)]
# the raft: a net held open by yellow tubes, lying across the crowns of the north trees
rx, rz = 92, 26; ry = ty[1] + trees[1][3] + 5
for e in (12, 11): [a.line((rx + e * np.cos(t), ry, rz + e * np.sin(t)), (rx + e * np.cos(t + np.pi / 3), ry, rz + e * np.sin(t + np.pi / 3)), "yellow_wool", 0.6) for t in np.arange(6) * np.pi / 3]
for u in range(rx - 12, rx + 13):
    for v in range(rz - 11, rz + 12):
        d, t = np.hypot(u - rx, v - rz), np.arctan2(v - rz, u - rx); f = (t % (np.pi / 3)) - np.pi / 6
        if d * np.cos(f) < 9.6: a.v[u, ry, v] = V("yellow_wool" if abs(np.sin(3 * t)) * d < 2.2 else "metal_grate"); a.v[u, ry + 1:ry + 5, v] = 1
a.box(rx - 3, ry + 1, rz - 7, rx + 2, ry + 3, rz - 4, "orange_wool"); a.box(rx - 2, ry + 1, rz - 6, rx + 1, ry + 2, rz - 4, "air"); a.box(rx + 4, ry + 1, rz - 3, rx + 5, ry + 1, rz - 3, "crate"); a.box(rx, ry + 1, rz - 6, rx, ry + 1, rz - 6, "blue_wool")
tx, tz = 92, 26 + 11                                                  # up to it from the deck, beside the trunk
a.box(tx - 2, P, tz - 4, tx + 2, P, tz + 2, WD); [a.box(tx + i * 2, P, tz + j * 2, tx + i * 2, ry, tz + j * 2, "bamboo_log") for i in (-1, 1) for j in (-1, 1)]; a.box(tx - 1, P + 1, tz - 1, tx + 1, ry + 4, tz + 1, "air"); a.box(tx - 2, ry, tz - 3, tx + 2, ry, tz + 2, "metal_grate"); a.box(tx - 1, P + 1, tz - 4, tx + 1, P + 3, tz + 1, "air"); a.spiral(tx, tz, P, ry, WD, 1, "bamboo_log"); a.box(tx - 2, ry + 1, tz - 5, tx + 2, ry + 4, tz + 2, "air"); a.box(tx, ry + 1, tz, tx, ry + 1, tz, "bamboo_log")
# on the ground: three domes joined by tubes, containers, a pad with a helicopter that isn't going anywhere
def dome(x, y, z, R, k):
    a.cyl(x, y, z, R + 0.6, y, "polished_limestone"); s, X3, Y3, Z3 = a.near(x, y + 1, z, R, R); q = np.sqrt((X3 - x) ** 2 + (Y3 - y - 1) ** 2 + (Z3 - z) ** 2); sh = (q <= R) & (q > R - 1.1) & (Y3 > y); a.v[s][(q <= R - 1.1) & (Y3 > y)] = 1
    rib = ((np.round(np.degrees(np.arctan2(Z3 - z, X3 - x))) % 45) < 8) | ((Y3 - y - 1) % 4 == 0); a.v[s] = np.where(sh, np.where(rib, V("plaster_white"), V("glass" if k == 1 else "plaster_white")), a.v[s])
dome(95, dy[0], 91, 7, 0); dome(119, dy[1], 105, 9, 1); dome(91, dy[2], 125, 7, 2)
a.box(101, dy[0] + 1, 90, 104, dy[0] + 3, 92, "air"); a.box(108, dy[1] + 1, 104, 112, dy[1] + 3, 106, "air"); a.box(97, dy[2] + 1, 124, 100, dy[2] + 3, 126, "air")
x, y, z = 95, dy[0], 91; [a.box(x - 5, y + 1, z + e, x - 4, y + 1, z + e, "green_wool") for e in (-2, 0, 2)]; a.box(x - 1, y + 1, z + 4, x + 2, y + 1, z + 4, "polished_marble"); a.box(x - 1, y + 2, z + 4, x - 1, y + 2, z + 4, "exchange_terminal"); a.box(x, y + 6, z, x, y + 6, z, "lamp"); a.box(x - 1, y + 1, z - 4, x + 1, y + 2, z - 4, "bookshelf")
x, y, z = 119, dy[1], 105; a.cyl(x, y, z, 7, y, "jungle_grass"); a.box(x - 8, y, z - 1, x + 6, y, z + 1, "path_stones"); a.tree(x + 2, y + 1, z - 4, 0.7, "duskwood_log", "glassleaf_leaves", 5); a.tree(x - 2, y + 1, z + 4, 0.6, "mangrove_log", "crimson_leaves", 2); [a.box(x + i, y + 1, z + j, x + i, y + 1, z + j, n) for i, j, n in ((-4, 3, "orchid"), (5, 3, "glow_shroom"), (4, 4, "coil_fern"), (-3, -4, "bulb_flower"), (-5, -3, "star_bloom"), (5, -3, "orchid"), (0, -5, "glow_shroom"))]; a.box(x + 6, y + 1, z, x + 6, y + 1, z, "lumite_lamp"); a.dome(x + 7, y + 5, z + 4, 3.4, "air", up=False)
x, y, z = 91, dy[2], 125; [a.box(x + i, y + 1, z + j, x + i + 1, y + 1, z + j, ("red_wool", "blue_wool", "orange_wool")[(i + j) % 3]) for i, j in ((-4, -3), (-4, 0), (-4, 3))]; a.box(x, y + 1, z - 2, x + 2, y + 1, z + 1, "spruce_planks"); a.box(x, y + 6, z, x, y + 6, z, "lamp"); a.box(x + 1, y + 1, z + 4, x + 2, y + 2, z + 4, "crate"); a.box(x - 1, y + 1, z - 5, x + 1, y + 1, z - 5, "furnace")
for (x, z), y, c, k in zip(((110, 118), (76, 138), (106, 142)), cy, ("container_blue", "container_red", "container_green"), range(3)):
    a.room(x, y, z, x + 11, y + 4, z + 5, c, "old_steel", c); [a.box(u, y + 1, z + e, u, y + 3, z + e, c) for u in range(x, x + 12) for e in (0, 5)]; e = 5 if k == 0 else 0; a.box(x + 5, y + 1, z + e, x + 6, y + 3, z + e, "air"); a.box(x + 8, y + 2, z + e, x + 9, y + 3, z + e, "glass"); a.box(x + 2, y + 4, z + 2, x + 2, y + 4, z + 2, "lamp"); a.box(x + 1, y + 1, z + 4 - e // 2, x + 3, y + 1, z + 4 - e // 2, "polished_marble"); a.box(x + 10, y + 1, z + 3, x + 10, y + 2, z + 4, ("crate", "barrel", "iron_block")[k]); solar(a, x + 1, y + 5, z + 1, 9, 3) if k != 1 else a.box(x + 2, y + 5, z + 2, x + 8, y + 5, z + 4, "moss_block")
x, y, z = 148, hy, 126; a.cyl(x, y, z, 10, y, "polished_slate"); a.cyl(x, y, z, 9, y, "yellow_wool", inner=8); [a.box(x + e, y, z - 4, x + e, y, z + 4, "plaster_white") for e in (-3, 3)]; a.box(x - 3, y, z, x + 3, y, z, "plaster_white"); [a.box(x + i * 9, y + 1, z + j * 5, x + i * 9, y + 1, z + j * 5, "amber_lamp") for i in (-1, 1) for j in (-1, 1)]
a.box(x - 2, y + 2, z - 3, x + 2, y + 5, z + 3, "orange_wool"); a.box(x - 1, y + 3, z - 2, x + 1, y + 4, z + 2, "air"); a.box(x - 2, y + 3, z - 3, x + 2, y + 4, z - 2, "glass"); a.box(x - 2, y + 3, z, x - 2, y + 4, z + 1, "air"); [a.box(x + e, y + 1, z - 4, x + e, y + 1, z + 4, "girder_steel") for e in (-2, 2)]; a.box(x, y + 4, z + 4, x, y + 5, z + 10, "orange_wool"); a.box(x, y + 5, z + 10, x, y + 8, z + 10, "plaster_white"); a.box(x, y + 6, z, x, y + 7, z, "girder_steel"); a.line((x - 8, y + 7, z - 3), (x + 8, y + 7, z + 3), "polished_slate", 0.4); a.line((x + 3, y + 7, z - 8), (x, y + 7, z), "polished_slate", 0.4)
[a.box(x - 11 - j, max(1, g.y(x - 11 - j, z + 2) - 1), z + 1, x - 11 - j, hy - j, z + 3, "polished_granite") for j in range(6) if hy - j >= g.y(x - 11 - j, z + 2)]
for u, v, c in ((70, 124, "orange_wool"), (66, 130, "yellow_wool"), (74, 128, "green_wool")):       # tents
    y = g.y(u, v); [a.box(u - 2, y + 1 + (2 - abs(q)), v + q, u + 2, y + 1 + (2 - abs(q)), v + q, c) for q in range(-2, 3)]; a.box(u + 3, y + 1, v, u + 3, y + 1, v, "crate")

def wild(x, y, z, k):
    if k % 7 == 0: a.tree(x, y, z, 1.6 + k % 3 / 4, LOG, LEAF, k)
    elif k % 7 < 3: a.palm(x, y, z, 7 + k % 7, k)
    elif k % 7 == 3: a.tree(x, y, z, 1.0, LOG, LEAF, k)
    else: a.box(x, y, z, x, y, z, "big_fern")
g.scatter(110, wild, gap=2)
for u, v in zip(*np.nonzero(g.town & ~g.road & (r.random((W, D)) < 0.2))): y = g.H[u, v]; a.v[u, y + 1, v] = V(("fern", "big_fern", "tall_grass", "orchid", "fern")[(u * 3 + v) % 5]) if a.v[u, y + 1, v] == 1 and a.v[u, y, v] == V("jungle_grass") else a.v[u, y + 1, v]
for u, v in ((101, 150), (101, 118), (103, 98), (90, 110), (70, 110), (118, 130), (82, 58)): y = g.y(u, v); a.lamp(u, y + 1, v, 3, "girder_steel", "azure_lamp") if a.v[u, y + 1, v] < 2 else None

p.chest(a, HX - HR - 9 + 1, B, HZ - 2, "science", "vault"); p.chest(a, ax + 1, gy + 1, gz0 + 12, "science", "chest"); p.chest(a, rx + 1, ry + 1, rz - 6, "wild", "chest"); p.chest(a, 95 - 3, dy[0] + 1, 91 - 4, "science", "chest"); p.chest(a, 76 + 8, cy[1] + 1, 138 + 4, "industrial", "crate")
p.pad(70, 34, y=106, at=(0, 0)); p.pad(40, 30, y=106, at=(-46, 20)); p.pad(40, 30, y=106, at=(46, 20))
a.homely("oak", kitchen=True)
