"""The Star Dig: a tent camp on the floor of a crater that everybody thought was empty. They dug, and it was still warm. Two years later they dug again,
forty steps away, and found the same shape in the rock with nothing in it."""
from land import *

p = Place("earth_star_dig", "The Star Dig", "earth", lat=35.03, lon=-111.02, shift=(0, 6), r=92, kind="industrial", loot="science", lights=14,
          text="Core sample 9: iron, glass, iron, glass, iron, a heartbeat, glass.")
W, D, H, S = 156, 146, 66, 28
a = p.piece("camp", W, H, D, sit="fixed", y=97 - S, base="stone"); a.either = True
V, r = p.num, rng("dig"); GS, CO, WS = "girder_steel", "old_concrete", "white_steel"
g = Land(p, a, S, "dig", lambda X, Z: 2.2 * noise2(W, D, 30, "dg"), edge=8, rough=20, soft=14, corner=44); X, Z = g.X, g.Z
PX, PZ, QX, QZ = 62, 58, 112, 88; q = np.hypot(X - PX, Z - PZ) + 2.4 * (noise2(W, D, 9, "pit") - 0.5); q2 = np.hypot(X - QX, Z - QZ) + 2 * (noise2(W, D, 8, "pit2") - 0.5)
pit = q < 31; g.F = np.where(pit, -np.minimum(21, np.ceil(np.maximum(0, 31 - q) / 4.2) * 3.5), g.F); pit2 = q2 < 15; g.F = np.where(pit2, -np.minimum(12, np.maximum(0, 15 - q2) * 1.5), g.F); g.taken |= (q < 35) | (q2 < 18)
rim = (q >= 31) & (q < 35) | (q2 >= 15) & (q2 < 18); g.F[rim] = 0
# the ramp: one turn and a half down the benches
for k in np.arange(0, 230, 0.4):
    t = 2.2 + k / 27.0; e = 31.5 - 20.5 * k / 230; h = -21 * k / 230; m = np.hypot(X - PX - e * np.cos(t), Z - PZ - e * np.sin(t)) < 1.9; g.F[m] = np.round(h); g.road |= m
g.trail([(70, 142), (74, 122), (84, 108), (92, 96)], 2, "coarse_dirt"); g.trail([(84, 108), (56, 108), (38, 96), (34, 84)], 1.8, "coarse_dirt"); g.trail([(92, 96), (98, 74), (102, 54)], 1.8, "coarse_dirt"); g.trail([(38, 96), (43, 84)], 1.8, "coarse_dirt")
tents = [(52, 118, 7), (30, 104, 6), (92, 118, 6.5), (112, 114, 6), (18, 82, 5.5)]; ty = [g.plot(int(x - R - 1), int(z - R - 1), int(2 * R + 3), int(2 * R + 3), 0) for x, z, R in tents]
cons = [(108, 38, 12, 6), (108, 48, 12, 6), (120, 60, 6, 12)]; cy = [g.plot(x, z, w, d, 1) for x, z, w, d in cons]; dy = g.plot(94, 20, 13, 13, 1)
g.done(grass="red_sand", soil="red_sandstone", rock="red_sandstone", clear=46)
for y in range(S - 22, S): lay = ("red_sandstone", "orange_claystone", "red_claystone", "cream_claystone", "umber_claystone", "red_rock")[(y * 7 // 3) % 6]; w = (q < 40) | (q2 < 24); a.v[:, y][w & (g.H > y)] = V(lay)
g.top(pit & ~g.road & (q < 28), "orange_claystone"); g.top(g.road & pit, "coarse_dirt"); g.top(pit & (q < 7), "ash_rock"); g.top(pit2 & (q2 < 10), "ash_rock")
# the thing: a black stone the size of a house, cracked, light in the cracks
B = S - 21; cx, cz = PX, PZ; s, X3, Y3, Z3 = a.near(cx, B + 5, cz, 11, 10); n = noise3(W, H, D, 5, "st")[s]; n2 = noise3(W, H, D, 7, "cr")[s]; d = np.sqrt((X3 - cx) ** 2 + ((Y3 - B - 4) * 1.15) ** 2 + (Z3 - cz) ** 2) + 3 * (n - 0.5)
rock = (d < 8) & (Y3 > B - 3); a.v[s][rock] = V("moon_basalt"); crack = rock & (np.abs(n2 - 0.5) < 0.035); a.v[s][crack] = V("lumite_lamp"); a.v[s][rock & (np.abs(n2 - 0.5) >= 0.035) & (np.abs(n2 - 0.5) < 0.06)] = V("obsidian"); a.v[s][rock & (n > 0.8)] = V("iron_block"); a.v[s][(d < 4.6) & (Y3 >= B + 1)] = 1; a.v[s][(d < 4.6) & (Y3 == B)] = V("obsidian")
a.box(cx + 2, B + 1, cz - 1, cx + 10, B + 3, cz + 1, "air"); [a.box(cx + u, B + 1, cz - 2, cx + u, B + 4, cz - 2, GS) or a.box(cx + u, B + 1, cz + 2, cx + u, B + 4, cz + 2, GS) or a.box(cx + u, B + 4, cz - 2, cx + u, B + 4, cz + 2, GS) for u in (8, 10)]; a.box(cx - 2, B + 1, cz - 2, cx - 2, B + 1, cz - 2, "lumite_lamp"); [a.box(cx + i, B, cz + j, cx + i, B, cz + j, "lumite_lamp") for i, j in ((0, 0), (1, 2), (-1, -3), (3, -2))]
for t in np.arange(0, 6.28, 0.785): u, v = round(cx + 12 * np.cos(t)), round(cz + 12 * np.sin(t)); y = g.y(u, v); (a.box(u, y + 1, v, u, y + 4, v, GS), a.box(u, y + 5, v, u, y + 5, v, "azure_lamp")) if a.v[u, y + 1, v] == 1 and not g.road[u, v] else None
for t in (0.9, 3.4): u, v = cx + 33 * np.cos(t), cz + 33 * np.sin(t); a.line((u, S + 1, v), (u, S + 13, v), "container_yellow", 0.8); a.line((u, S + 13, v), (cx + 6 * np.cos(t), S + 15, cz + 6 * np.sin(t)), "container_yellow", 0.5); a.line((cx + 6 * np.cos(t), S + 15, cz + 6 * np.sin(t)), (cx + 6 * np.cos(t), B + 12, cz + 6 * np.sin(t)), "polished_slate", 0.3)
# the second pit: the shape, and nothing in it. What was in it went that way
y = S - 12; s, X3, Y3, Z3 = a.near(QX, y + 1, QZ, 8, 6); d = np.sqrt((X3 - QX) ** 2 + ((Y3 - y - 1) * 1.2) ** 2 + (Z3 - QZ) ** 2); a.v[s][(d < 7.6) & (d >= 6.4) & (Y3 <= y)] = V("obsidian"); a.v[s][(d < 6.4)] = 1
for k in np.arange(0, 34, 0.5):
    e = 6 + k; t = 0.25 + k / 60; u, v = QX + e * np.cos(t), QZ + e * np.sin(t); yy = y - 2 - round(min(4, k / 5)); s, X3, Y3, Z3 = a.near(u, yy + 2, v, 4, 4); d = np.sqrt((X3 - u) ** 2 + (Y3 - yy - 2) ** 2 + (Z3 - v) ** 2); m = (d < 2.7) & (Y3 >= yy); w = (d < 3.7) & (a.v[s] > 2); a.v[s][w] = V("obsidian"); a.v[s][m] = 1
ex, ez, ey = round(u), round(v), int(yy); a.dome(ex, ey + 1, ez, 5.6, "obsidian", up=False); a.dome(ex, ey + 1, ez, 4.6, "air", up=False); a.box(ex - 3, ey - 1, ez - 3, ex + 3, ey - 1, ez + 3, "obsidian"); [a.box(ex + i, ey - 1, ez + j, ex + i, ey - 1, ez + j, "lumite_lamp") for i, j in ((2, 2), (-2, 1), (1, -2))]
for k in np.arange(0, 34, 0.5):
    e = 6 + k; t = 0.25 + k / 60; u, v = QX + e * np.cos(t), QZ + e * np.sin(t); yy = int(y - 2 - round(min(4, k / 5))); [a.box(round(u - s * np.sin(t)), yy, round(v + s * np.cos(t)), round(u - s * np.sin(t)), yy + 2, round(v + s * np.cos(t)), "air") for s in (-1, 0, 1)]
for j in range(14): t = np.pi * 0.95; e = 17 - j; u, v = QX + e * np.cos(t), QZ + e * np.sin(t); yy = S - max(0, j - 1); [a.box(round(u), yy - 2, round(v) + s, round(u), yy, round(v) + s, "spruce_planks") or a.box(round(u), yy + 1, round(v) + s, round(u), yy + 4, round(v) + s, "air") for s in (-1, 0, 1)]
# tents like half moons, each with its own work in it
for k, ((x, z, R), y) in enumerate(zip(tents, ty)):
    c = ("plaster_white", "orange_wool", "plaster_white", "plaster_white", "orange_wool")[k]; a.cyl(x, y, z, R + 0.4, y, "metal_grate"); a.dome(x, y + 1, z, R, c); s, X3, Y3, Z3 = a.near(x, y + 1, z, R); dd = np.sqrt((X3 - x) ** 2 + (Y3 - y - 1) ** 2 + (Z3 - z) ** 2); an = np.degrees(np.arctan2(Z3 - z, X3 - x)) % 60; a.v[s][(dd <= R) & (dd > R - 1.1) & (an < 7) & (Y3 > y)] = V("old_steel"); a.v[s][(dd <= R) & (dd > R - 1.1) & (an > 26) & (an < 36) & (Y3 > y + 1) & (Y3 < y + 4)] = V("glass"); a.dome(x, y + 1, z, R - 1.2, "air")
    tx, tz = ((70, 122), (38, 98), (84, 108), (92, 108), (32, 88))[k]; t = np.arctan2(tz - z, tx - x)
    for e in np.arange(R - 2.5, R + 3, 0.5): [a.box(round(x + e * np.cos(t) - s * np.sin(t)), y + 1, round(z + e * np.sin(t) + s * np.cos(t)), round(x + e * np.cos(t) - s * np.sin(t)), y + 3, round(z + e * np.sin(t) + s * np.cos(t)), "air") for s in (-0.6, 0, 0.6)]
    a.box(x, y + int(R) - 1, z, x, y + int(R) - 1, z, "lamp"); u, v = x - round(3 * np.cos(t)), z - round(3 * np.sin(t))
    [a.box(u + i, y + 1, v + j, u + i, y + 1, v + j, n) for i, j, n in (((0, 0, "polished_marble"), (1, 0, "exchange_terminal"), (0, 1, "lumite_crystal")), ((0, 0, "red_wool"), (0, 2, "blue_wool"), (1, 0, "red_wool"), (1, 2, "blue_wool")), ((0, 0, "crafting_table"), (1, 1, "polished_marble"), (0, 1, "furnace")), ((0, 0, "iron_block"), (1, 0, "moon_basalt"), (0, 1, "obsidian")), ((0, 0, "green_wool"), (1, 0, "green_wool"), (0, 1, "crate")))[k]]
for k, ((x, z, w, d), y) in enumerate(zip(cons, cy)):
    c = ("container_blue", "container_yellow", "container_green")[k]; a.room(x, y, z, x + w - 1, y + 4, z + d - 1, c, "old_steel", c); (a.box(x, y + 1, z + 2, x, y + 3, z + 3, "air") if w > d else a.box(x, y + 1, z + 4, x, y + 3, z + 5, "air")); a.box(x + w - 2, y + 1, z + d - 2, x + w - 2, y + 2, z + d - 2, "crate"); a.box(x + w // 2, y + 4, z + d // 2, x + w // 2, y + 4, z + d // 2, "lamp"); solar(a, x + 1, y + 5, z + 1, w - 3, 3) if k == 0 else None
# the drill
x, z, y = 100, 26, dy; a.box(x - 6, y, z - 6, x + 6, y, z + 6, CO); [a.line((x + i * 5, y + 1, z + j * 5), (x + i, y + 28, z + j), "girder_red", 0.6) for i in (-1, 1) for j in (-1, 1)]; [a.walls(x - e, y + h, z - e, x + e, y + h, z + e, "girder_red") for h, e in ((8, 4), (15, 3), (22, 2))]; a.box(x, y + 1, z, x, y + 27, z, "polished_slate"); a.box(x - 1, y + 28, z - 1, x + 1, y + 29, z + 1, "container_yellow"); a.box(x - 3, y + 1, z + 3, x - 1, y + 3, z + 4, "container_yellow"); a.box(x + 5, y + 1, z - 2, x + 6, y + 2, z + 2, "barrel")
for k, (u, v, c) in enumerate(((76, 98, "container_orange"), (126, 100, "container_blue"), (44, 132, "container_green"))): (a.car(u, g.y(u, v) + 1, v, "x", c if c != "container_orange" else "container_yellow", k) if g.town[u, v] else None)
for t in np.arange(0.2, 6.3, 0.52):                                   # a ring of little machines that listen to the ground
    u, v = round(PX + 14 + 60 * np.cos(t)), round(PZ + 14 + 56 * np.sin(t))
    if 5 < u < W - 5 and 5 < v < D - 5 and g.edge[u, v] > 4 and not g.taken[u, v] and not g.road[u, v]: y = g.y(u, v); a.box(u, y + 1, v, u, y + 2, v, GS); a.box(u, y + 3, v, u, y + 3, v, "amber_lamp"); a.box(u + 1, y + 1, v, u + 1, y + 1, v, "iron_block")
def dust(x, y, z, k):
    if k % 4 == 0: a.cyl(x, y, z, 1.3, y + k % 2, "red_rock")
    elif k % 4 == 1: a.box(x, y, z, x, y + 1 + k % 3, z, "cactus")
    else: a.box(x, y, z, x, y, z, ("dead_bush", "agave")[k % 2])
g.scatter(44, dust, gap=1)

p.chest(a, cx - 3, B + 1, cz + 1, "ancient", "vault"); p.chest(a, ex + 1, ey, ez + 3, "science", "chest"); p.chest(a, 52 + 3, ty[0] + 1, 118 + 3, "science", "chest"); p.chest(a, 120 + 1, cy[2] + 1, 60 + 10, "industrial", "crate")
p.pad(66, 26, y=97, at=(0, 0))
