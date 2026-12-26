"""Washington: one long lawn with a needle in the middle, a dome at one end and a stone man in a chair at the other. Museums on both sides, a white house
with something under it, and a round temple among cherry trees."""
from town import *
from city import Building, Ground, street_things
from craft import jet

p = Place("earth_washington", "Washington", "earth", lat=38.89, lon=-77.03, shift=(110, 60), r=215, kind="city", loot="city", lights=24,
          text="The lawn was made for a million people. The deer think it was made for them.")
W, D, H, S = 372, 296, 150, 24
a = p.piece("city", W, H, D, sit="fixed", y=99 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "washington", edge=13)
X, Z, r = g.X, g.Z, rng("wash")
M, C, L, G_ = "white_marble", "marble_pillar", "limestone_bricks", "polished_granite"
CZ = 150
mall = (np.abs(Z - CZ) < 27) & (X > 26) & (X < 352)
road = ((np.abs(np.abs(Z - CZ) - 31) < 3.2) & (X > 60) & (X < 306)) | ((np.abs(np.abs(Z - CZ) - 66) < 3) & (X > 30)) | (np.abs(Z - 40) < 3) | (np.abs(Z - 256) < 3) & (X > 150)
for x in (132, 178, 224, 270, 346): road |= (np.abs(X - x) < 3) & (np.abs(Z - CZ) > 27)
road |= (np.abs((X - 230) - (CZ - 34 - Z) * 1.0) < 2.6) & (Z < 117) & (Z > 24)
house_ = (np.abs(X - 155) < 20) & (Z > 44) & (Z < 116); basin = np.hypot((X - 92) / 1.45, Z - 236) < 27 + (noise2(W, D, 16, "ba") - 0.5) * 6; ring = np.hypot((X - 92) / 1.35, Z - 236) < 45
road &= ~house_ & ~ring & ~((np.abs(X - 312) < 36) & (np.abs(Z - CZ) < 58))
g.streets(road, "asphalt", 3, "pavement"); g.lay(road & (np.abs(np.abs(Z - CZ) - 31) < 0.6) & (X.astype(int) % 6 < 3), "asphalt_line")
g.taken |= mall | house_ | ring | ((np.abs(X - 312) < 40) & (np.abs(Z - CZ) < 62)); g.road &= ~mall
g.lay(mall & (np.abs(np.abs(Z - CZ) - 17) < 2) & (X > 64), "path_stones")

def columns(cells, y0, y1, rad=0.9): [a.cyl(x, y0, z, rad, y1, C) for x, z in cells]
def pediment(axis, at, c, half, y, deep, block=M):
    """A flat triangle over a row of columns."""
    for k in range(half // 2 + 1): (a.box(at, y + k, c - half + k * 2, at + deep, y + k, c + half - k * 2, block) if axis == "x" else a.box(c - half + k * 2, y + k, at, c + half - k * 2, y + k, at + deep, block))

# ---- the man in the chair
mx, F = 44, S + 6
for k in range(6): a.box(mx - 15 - (5 - k), S + 1, CZ - 24 - (5 - k), mx + 15 + (5 - k), S + 1 + k, CZ + 24 + (5 - k), L if k % 2 else M)
a.box(mx - 13, F + 1, CZ - 22, mx + 13, F + 17, CZ + 22, "air"); a.box(mx - 9, F + 1, CZ - 18, mx + 9, F + 17, CZ + 18, M); a.box(mx - 7, F + 1, CZ - 16, mx + 7, F + 16, CZ + 16, "air"); a.box(mx + 7, F + 1, CZ - 5, mx + 9, F + 13, CZ + 5, "air")
columns([(mx + s * 12, z) for s in (-1, 1) for z in range(CZ - 21, CZ + 22, 6)] + [(x, CZ + s * 21) for s in (-1, 1) for x in range(mx - 6, mx + 7, 6)], F + 1, F + 14)
a.box(mx - 14, F + 15, CZ - 23, mx + 14, F + 18, CZ + 23, M); a.box(mx - 7, F + 15, CZ - 16, mx + 7, F + 17, CZ + 16, "air"); a.box(mx - 11, F + 19, CZ - 20, mx + 11, F + 22, CZ + 20, L); a.box(mx - 9, F, CZ - 18, mx + 9, F, CZ + 18, "polished_marble"); [a.box(x, F + 18, z, x, F + 18, z, "glass") for x in range(mx - 5, mx + 6, 5) for z in range(CZ - 14, CZ + 15, 7)]
q = mx - 5                              # chair, legs, coat, head
a.box(q - 1, F + 1, CZ - 4, q + 4, F + 2, CZ + 4, L); a.box(q, F + 3, CZ - 3, q + 1, F + 9, CZ + 3, M); a.box(q + 1, F + 3, CZ - 3, q + 4, F + 6, CZ - 3, M); a.box(q + 1, F + 3, CZ + 3, q + 4, F + 6, CZ + 3, M); a.box(q + 1, F + 3, CZ - 2, q + 3, F + 5, CZ + 2, M); a.box(q + 4, F + 3, CZ - 2, q + 4, F + 5, CZ - 1, M); a.box(q + 4, F + 3, CZ + 1, q + 4, F + 5, CZ + 2, M); a.box(q + 1, F + 6, CZ - 1, q + 2, F + 10, CZ + 1, M); a.box(q + 1, F + 6, CZ - 2, q + 1, F + 9, CZ + 2, M); a.box(q + 1, F + 11, CZ - 1, q + 2, F + 13, CZ + 1, M); a.box(q + 1, F + 11, CZ - 1, q + 2, F + 11, CZ + 1, L); a.box(q, F + 13, CZ - 1, q + 2, F + 13, CZ + 1, L); [a.box(q + 6, F + 15, CZ + s * 4, q + 6, F + 15, CZ + s * 4, "lamp") for s in (-1, 1)]
a.flight(mx + 21, S + 6, CZ, 1, 0, 6, M, 8, -1, S + 1)

# ---- the long pool
a.box(74, S - 1, CZ - 9, 136, S, CZ + 9, "polished_granite"); a.box(76, S - 1, CZ - 7, 134, S - 1, CZ + 7, "polished_slate"); a.box(76, S, CZ - 7, 134, S, CZ + 7, "water")
for x in range(72, 140, 9): [a.tree(x, S + 1, CZ + s * 14, 1.0, "oak_log", "oak_leaves", x + s) for s in (-1, 1)]

# ---- the needle: hollow, with a stair and eight small windows
ox, oh = 162, 104
for y in range(oh): w = 5 if y < 40 else 4 if y < 82 else 3; a.box(ox - w, S + 1 + y, CZ - w, ox + w, S + 1 + y, CZ + w, M if y > 30 else "marble")
for k in range(5): a.box(ox - 3 + k * 0 - max(0, 0) + min(k, 3), S + oh + 1 + k, CZ - 3 + min(k, 3), ox + 3 - min(k, 3), S + oh + 1 + k, CZ + 3 - min(k, 3), M)
a.box(ox, S + oh + 6, CZ, ox, S + oh + 6, CZ, "iron_block"); a.box(ox - 2, S + 1, CZ - 2, ox + 2, S + 100, CZ + 2, "air"); a.spiral(ox, CZ, S, S + 96, "polished_marble", 1, C, floors=(S + 24, S + 48, S + 72, S + 96)); a.box(ox - 1, S + 1, CZ + 2, ox + 1, S + 4, CZ + 5, "air")
for s in (-1, 1): a.box(ox + s * 3, S + 98, CZ - 1, ox + s * 3, S + 98, CZ + 1, "glass"); a.box(ox - 1, S + 98, CZ + s * 3, ox + 1, S + 98, CZ + s * 3, "glass")
[a.box(ox - 2, S + y, CZ - 2, ox - 2, S + y, CZ - 2, "lantern") for y in range(12, 100, 14)]
g.lay(np.hypot(X - ox, Z - CZ) < 14, "polished_granite")
for k in range(0, 360, 20): c, s = np.cos(np.radians(k)), np.sin(np.radians(k)); a.box(round(ox + 16 * c), S + 1, round(CZ + 16 * s), round(ox + 16 * c), S + 9, round(CZ + 16 * s), "white_steel"); (a.box(round(ox + 16 * c) + 1, S + 7, round(CZ + 16 * s), round(ox + 16 * c) + 3, S + 9, round(CZ + 16 * s), "nation_flag") if k % 60 != 20 else None)

# ---- the dome at the end
cx, F = 312, S + 7
for k in range(4): a.box(cx - 30 - (3 - k) * 2, S + 1, CZ - 54 - (3 - k), cx + 24 + (3 - k), S + 1 + k * 2, CZ + 54 + (3 - k), L)
a.box(cx - 14, F + 1, CZ - 50, cx + 14, F + 19, CZ + 50, M); a.box(cx - 20, F + 1, CZ - 50, cx + 18, F + 19, CZ - 30, M); a.box(cx - 20, F + 1, CZ + 30, cx + 18, F + 19, CZ + 50, M); a.box(cx - 20, F + 1, CZ - 13, cx + 18, F + 23, CZ + 13, M)
for z0, z1, x0 in ((CZ - 50, CZ - 30, cx - 20), (CZ + 30, CZ + 50, cx - 20), (CZ - 29, CZ - 14, cx - 14), (CZ + 14, CZ + 29, cx - 14)):
    a.windows(x0, F + 3, z0, x0, F + 16, z1, "office_window", 1, 4, 2, 2, "office_window_lit", 0.1, z0); a.windows(cx + 18 if x0 < cx - 15 else cx + 14, F + 3, z0, cx + 18 if x0 < cx - 15 else cx + 14, F + 16, z1, "office_window", 1, 4, 2, 2)
a.box(cx - 21, F + 19, CZ - 51, cx + 19, F + 20, CZ - 29, L); a.box(cx - 21, F + 19, CZ + 29, cx + 19, F + 20, CZ + 51, L); a.box(cx - 15, F + 19, CZ - 30, cx + 15, F + 20, CZ + 30, L); a.box(cx - 21, F + 23, CZ - 14, cx + 19, F + 24, CZ + 14, L)
for z in (CZ - 48, CZ - 32, CZ + 32, CZ + 48): pass
for c, half, top in ((CZ - 40, 10, 18), (CZ + 40, 10, 18), (CZ, 13, 22)):
    a.box(cx - 25, F + 1, c - half, cx - 21, F + top, c + half, "air"); a.box(cx - 26, F, c - half, cx - 20, F, c + half, L); columns([(cx - 24, z) for z in range(c - half + 1, c + half, 4)], F + 1, F + top - 2); a.box(cx - 26, F + top - 1, c - half, cx - 20, F + top, c + half, M); pediment("x", cx - 26, c, half, F + top + 1, 6)
a.box(cx - 17, F + 1, CZ - 12, cx + 15, F + 21, CZ + 12, "air"); a.box(cx - 17, F, CZ - 12, cx + 15, F, CZ + 12, "polished_marble"); a.box(cx - 21, F + 1, CZ - 2, cx - 17, F + 7, CZ + 2, "air")
a.box(cx - 11, F + 1, CZ - 47, cx + 11, F + 17, CZ - 16, "air"); a.box(cx - 11, F + 1, CZ + 16, cx + 11, F + 17, CZ + 47, "air"); [a.box(cx - 3, F + 1, CZ + s * 14 - 2, cx + 3, F + 6, CZ + s * 14 + 2, "air") for s in (-1, 1)]; a.box(cx - 11, F, CZ - 47, cx + 11, F, CZ - 13, "red_wool"); a.box(cx - 11, F, CZ + 13, cx + 11, F, CZ + 47, "blue_wool")
for s, z0 in ((-1, CZ - 32), (1, CZ + 32)):          # two halls of seats round a rostrum
    for ro in range(3, 10, 2):
        for t in range(-80, 81, 7 if ro > 6 else 10): u, v = cx + round((ro) * np.sin(np.radians(t))), z0 + s * round(ro * np.cos(np.radians(t))) * -1; a.box(u, F + 1, v, u, F + 1 + (ro > 6), v, "dark_beam")
    a.box(cx - 4, F + 1, z0 + s * 10, cx + 4, F + 2, z0 + s * 12, "dark_beam"); a.box(cx - 3, F + 4, z0 + s * 14, cx + 3, F + 12, z0 + s * 14, "nation_flag"); [a.box(cx + u, F + 15, z0, cx + u, F + 15, z0, "lamp") for u in (-6, 6)]
R = 13
a.cyl(cx, F + 24, CZ, R + 3, F + 28, M); a.cyl(cx, F + 29, CZ, R, F + 43, M); a.cyl(cx, F + 21, CZ, R - 2, F + 43, "air")
for k in range(24): c, s = np.cos(k * np.pi / 12), np.sin(k * np.pi / 12); a.box(round(cx + (R + 1.6) * c), F + 29, round(CZ + (R + 1.6) * s), round(cx + (R + 1.6) * c), F + 39, round(CZ + (R + 1.6) * s), C)
for k in range(24): c, s = np.cos((k + 0.5) * np.pi / 12), np.sin((k + 0.5) * np.pi / 12); a.box(round(cx + (R - 0.4) * c), F + 31, round(CZ + (R - 0.4) * s), round(cx + (R - 0.4) * c), F + 37, round(CZ + (R - 0.4) * s), "glass")
a.cyl(cx, F + 40, CZ, R + 2.6, F + 41, M, inner=R - 2); a.dome(cx, F + 44, CZ, R + 0.6, M, 17, 1.8); a.cyl(cx, F + 60, CZ, 3, F + 66, C, inner=2); a.cyl(cx, F + 67, CZ, 3.4, F + 67, M); a.cone(cx, F + 68, CZ, 2.4, F + 71, M); a.box(cx, F + 71, CZ, cx, F + 74, CZ, "green_copper"); a.box(cx - 1, F + 73, CZ, cx + 1, F + 73, CZ, "green_copper")
a.holes(0.18, 7, 4, (slice(cx - 16, cx), slice(F + 44, F + 62), slice(CZ - 16, CZ)))
a.cyl(cx, F + 28, CZ, R - 1, F + 28, M, inner=R - 5); a.cyl(cx, F + 29, CZ, R - 4.6, F + 29, "black_iron", inner=R - 5.6)
a.box(cx + 9, F + 1, CZ - 11, cx + 15, F + 27, CZ - 5, "marble"); a.box(cx + 10, F + 1, CZ - 10, cx + 14, F + 31, CZ - 6, "air"); a.box(cx + 9, F + 1, CZ - 9, cx + 9, F + 3, CZ - 7, "air"); a.box(cx + 9, F + 28, CZ - 11, cx + 14, F + 28, CZ - 5, M); a.spiral(cx + 12, CZ - 8, F, F + 28, "polished_marble", 1, C, floors=(F + 28,)); a.box(cx + 6, F + 29, CZ - 8, cx + 10, F + 32, CZ - 5, "air"); a.box(cx + 13, F + 29, CZ - 12, cx + 15, F + 33, CZ - 4, M); a.box(cx + 10, F + 29, CZ - 11, cx + 14, F + 33, CZ - 11, M)
a.flight(cx - 27, F, CZ, -1, 0, 7, M, 8, -1, S + 1); a.box(cx - 26, F + 1, CZ - 6, cx - 21, F + 7, CZ + 6, "air"); columns([(cx - 24, z) for z in range(CZ - 12, CZ + 13, 4) if abs(z - CZ) > 2], F + 1, F + 20)

# ---- museums. Flying machines, old bones, a red castle
def hall(x0, z0, x1, z1, h, wall, door, seed):
    a.box(x0, S, z0, x1, S + h, z1, wall); a.box(x0 + 1, S + 1, z0 + 1, x1 - 1, S + h - 1, z1 - 1, "air"); a.box(x0 + 1, S, z0 + 1, x1 - 1, S, z1 - 1, "polished_granite"); m = (x0 + x1) // 2; q = z1 if door == "s" else z0; a.box(m - 2, S + 1, q, m + 2, S + 5, q, "air"); g.take(x0, z0, x1 - x0 + 1, z1 - z0 + 1, 2); [a.box(x, S + h - 1, (z0 + z1) // 2, x, S + h - 1, (z0 + z1) // 2, "lamp") for x in range(x0 + 6, x1 - 4, 10)]; return m
N0, N1, S0, S1 = CZ - 62, CZ - 38, CZ + 38, CZ + 62
m = hall(183, S0, 220, S1 - 2, 20, "polished_limestone", "n", 1); [a.box(x, S + 2, S0, x + 5, S + 18, S0, "tower_glass") for x in (185, 192, 206, 213)]; a.box(183, S + 20, S0, 220, S + 20, S1 - 2, "glass"); [a.box(x, S + 20, S0, x, S + 20, S1 - 2, "white_steel") for x in range(183, 221, 6)]
a.cyl(214, S + 1, S1 - 9, 2.4, S + 13, "white_steel"); a.cyl(214, S + 5, S1 - 9, 2.4, S + 6, "container_red"); a.cone(214, S + 14, S1 - 9, 2.4, S + 18, "white_steel"); [a.box(214 + q[0] * 3, S + 1, S1 - 9 + q[1] * 3, 214 + q[0] * 4, S + 3, S1 - 9 + q[1] * 4, "container_red") for q in ((1, 0), (-1, 0), (0, 1), (0, -1))]
fy, fz = S + 12, (S0 + S1) // 2 - 2       # an old flyer hanging from the roof
a.box(190, fy, fz - 8, 192, fy, fz + 8, "wool"); a.box(190, fy + 3, fz - 8, 192, fy + 3, fz + 8, "wool"); [a.box(191, fy + 1, fz + k, 191, fy + 2, fz + k, "dark_beam") for k in (-7, -3, 3, 7)]; a.box(187, fy + 1, fz, 200, fy + 1, fz, "spruce_planks"); a.box(199, fy + 1, fz - 3, 200, fy + 1, fz + 3, "wool"); a.box(200, fy + 2, fz, 200, fy + 4, fz, "container_red"); [a.box(191, fy + 4, fz + k, 191, S + 19, fz + k, "black_iron") for k in (-7, 7)]
a.cyl(204, S + 1, S1 - 10, 2.6, S + 3, "gold_block"); a.box(203, S + 4, S1 - 11, 205, S + 5, S1 - 9, "white_steel"); [a.line((204, S + 3, S1 - 10), (204 + q[0] * 4, S + 1, S1 - 10 + q[1] * 4), "old_steel") for q in ((1, 1), (-1, 1), (1, -1), (-1, -1))]
m = hall(229, N0, 266, N1, 18, "limestone_bricks", "s", 2); a.windows(229, S + 4, N1, 266, S + 14, N1, "office_window", 2, 8, 3, 9); a.box(m - 7, S + 1, N1 + 1, m + 7, S + 14, N1 + 5, "air"); columns([(m + k, N1 + 4) for k in range(-7, 8, 7 if False else 2) if abs(k) in (3, 5, 7)], S + 1, S + 13); a.box(m - 8, S + 14, N1, m + 8, S + 15, N1 + 5, L); pediment("z", N1, m, 8, S + 16, 5, L); a.cyl(m, S + 19, (N0 + N1) // 2, 9, S + 24, L, inner=7.4); a.cyl(m, S + 18, (N0 + N1) // 2, 7.4, S + 24, "air"); a.dome(m, S + 25, (N0 + N1) // 2, 9, "green_copper", 8, 1.6)
bz = (N0 + N1) // 2                         # bones, twenty blocks long
for x in range(238, 258): y = S + 7 + round(2 * np.sin((x - 238) / 19 * np.pi)); a.box(x, y, bz, x, y, bz, "plaster_white"); (a.box(x, y - 3, bz - 2, x, y - 1, bz - 2, "plaster_white"), a.box(x, y - 3, bz + 2, x, y - 1, bz + 2, "plaster_white"), a.box(x, y, bz - 1, x, y, bz + 1, "plaster_white")) if 243 < x < 253 and x % 2 else None
for x in (244, 251): [a.box(x, S + 1, bz + s * 2, x, S + 6, bz + s * 2, "plaster_white") for s in (-1, 1)]
[a.box(257 + k, S + 8 + k, bz, 257 + k, S + 8 + k, bz, "plaster_white") for k in range(5)]; a.box(261, S + 12, bz - 1, 264, S + 13, bz + 1, "plaster_white"); a.box(263, S + 13, bz - 1, 263, S + 13, bz - 1, "black_iron"); [a.box(238 - k, S + 7 - k // 2, bz, 238 - k, S + 7 - k // 2, bz, "plaster_white") for k in range(6)]
m = hall(229, S0 + 2, 266, S1 - 6, 13, "red_brick_old", "n", 3); a.windows(229, S + 3, S0 + 2, 266, S + 10, S1 - 6, "cottage_window", 1, 5, 3, 3); a.gable(229, S + 14, S0 + 2, 266, S1 - 6, "roof_slate", "red_brick_old", "x", 1, 1)
for x, z, h in ((229, S0 + 2, 24), (266, S0 + 2, 19), (m - 6, S0, 31), (m + 6, S0, 25), (266, S1 - 6, 22)): a.box(x - 2, S + 1, z - 2, x + 2, S + h, z + 2, "red_brick_old"); a.hip(x - 2, S + h + 1, z - 2, x + 2, z + 2, "roof_slate", 0, 3); a.windows(x - 2, S + h - 6, z - 2, x + 2, S + h - 3, z + 2, "dark_concrete", 1, 4, 1, 9)
a.box(m - 2, S + 1, S0 - 2, m + 2, S + 5, S0 + 2, "air")
m = hall(183, N0, 220, N1, 15, M, "s", 4); a.windows(183, S + 11, N1, 220, S + 13, N1, "glass", 3, 3, 1, 9); columns([(x, N1 + 3) for x in range(185, 220, 4) if abs(x - m) > 2], S + 1, S + 12); a.box(183, S + 13, N1 + 1, 220, S + 15, N1 + 4, M)
for k in range(12): x = 185 + k * 3; a.box(x, S + 4, N0 + 1, x + 1, S + 6 + k % 2, N0 + 1, ("blue_wool", "red_wool", "gold_block", "green_wool", "plaster_rose", "purple_wool")[k % 6])
for k in range(4): a.box(188 + k * 9, S + 1, N0 + 11, 189 + k * 9, S + 2, N0 + 12, M); a.box(188 + k * 9, S + 3, N0 + 11, 188 + k * 9, S + 6, N0 + 11, ("green_copper", M, "copper_block", "black_iron")[k])

# ---- the white house, and what is below it
wx, wz = 155, 74
a.box(wx - 17, S + 1, wz - 7, wx + 17, S + 13, wz + 7, "plaster_white"); a.box(wx - 16, S + 1, wz - 6, wx + 16, S + 12, wz + 6, "air"); a.box(wx - 16, S, wz - 6, wx + 16, S, wz + 6, "polished_marble"); a.box(wx - 16, S + 7, wz - 6, wx + 16, S + 7, wz + 6, "oak_planks"); a.windows(wx - 17, S + 3, wz - 7, wx + 17, S + 11, wz + 7, "cottage_window", 1, 3, 2, 3, "cottage_window_lit", 0.1); a.box(wx - 18, S + 13, wz - 8, wx + 18, S + 13, wz + 8, M); a.walls(wx - 18, S + 14, wz - 8, wx + 18, S + 14, wz + 8, M)
a.cyl(wx, S + 1, wz + 8, 6, S + 13, "plaster_white"); a.cyl(wx, S + 1, wz + 8, 4.6, S + 6, "air"); a.cyl(wx, S + 8, wz + 8, 4.6, S + 12, "air"); columns([(round(wx + 7.6 * np.cos(np.radians(t))), round(wz + 8 + 7.6 * np.sin(np.radians(t)))) for t in range(0, 181, 30)], S + 1, S + 12, 0.6); a.cyl(wx, S + 13, wz + 8, 8.4, S + 14, M); a.box(wx - 1, S + 1, wz + 12, wx + 1, S + 4, wz + 15, "air")
a.box(wx - 6, S + 1, wz - 13, wx + 6, S + 13, wz - 8, "air"); columns([(wx + k, wz - 12) for k in (-6, -3, 3, 6)], S + 1, S + 12); a.box(wx - 7, S + 13, wz - 13, wx + 7, S + 14, wz - 8, M); pediment("z", wz - 13, wx, 7, S + 15, 5); a.box(wx - 1, S + 1, wz - 8, wx + 1, S + 4, wz - 6, "air"); a.box(wx, S + 15, wz, wx, S + 24, wz, "white_steel"); a.box(wx + 1, S + 21, wz, wx + 5, S + 24, wz, "nation_flag")
for x in (wx - 6, wx + 6): a.box(x, S + 1, wz - 6, x, S + 12, wz + 6, "plaster_cream"); a.box(x, S + 1, wz - 1, x, S + 3, wz + 1, "air"); a.box(x, S + 8, wz - 1, x, S + 10, wz + 1, "air")
a.box(wx - 5, S + 1, wz + 3, wx - 2, S + 1, wz + 3, "dark_beam"); a.box(wx + 9, S + 1, wz - 4, wx + 14, S + 1, wz - 2, "dark_beam"); a.box(wx - 14, S + 1, wz - 5, wx - 9, S + 3, wz - 5, "bookshelf"); [a.box(x, S + 12, wz, x, S + 12, wz, "lamp") for x in (wx - 11, wx, wx + 11)]; [a.box(x, S + 6, wz + 4, x, S + 6, wz + 4, "lantern") for x in (wx - 11, wx, wx + 11)]
a.flight(wx + 9, S + 1, wz + 5, 1, 0, 7, "oak_planks", 0, 1, S + 1); a.box(wx + 8, S + 7, wz + 5, wx + 13, S + 7, wz + 5, "air"); a.box(wx + 9, S + 8, wz + 5, wx + 15, S + 11, wz + 5, "air")
B = S - 19; sx, sz = wx - 13, wz + 2
a.box(wx - 26, B - 1, wz - 14, wx + 24, B + 8, wz + 12, "dark_concrete"); a.box(wx - 16, B, wz - 3, wx - 8, S - 1, wz + 6, "dark_concrete"); a.box(sx - 2, B + 1, sz - 2, sx + 2, S, sz + 2, "air"); a.spiral(sx, sz, B, S, "metal_grate", 1, "old_steel", floors=(S,))
a.box(wx - 24, B + 1, wz - 2, wx + 22, B + 4, wz + 1, "air"); a.box(sx - 1, B + 1, wz - 1, sx + 1, B + 3, sz, "air"); a.box(wx - 24, B, wz - 2, wx + 22, B, wz + 1, "metal_grate"); a.box(wx - 4, B + 1, wz - 12, wx + 14, B + 6, wz - 4, "air"); a.box(wx + 3, B + 1, wz - 4, wx + 6, B + 3, wz - 3, "air"); a.box(wx + 1, B + 1, wz - 9, wx + 10, B + 1, wz - 7, "dark_beam"); a.box(wx - 4, B + 2, wz - 12, wx + 14, B + 5, wz - 12, "azure_lamp"); a.box(wx - 4, B + 3, wz - 12, wx + 14, B + 3, wz - 12, "black_iron"); a.box(wx + 4, B + 2, wz - 12, wx + 5, B + 5, wz - 12, "black_iron"); [a.box(x, B + 1, wz - 10, x, B + 1, wz - 10, "old_steel") for x in range(wx + 1, wx + 11, 3)]
a.box(wx - 20, B + 1, wz + 4, wx - 12 + 2, B + 5, wz + 10, "air") if False else None; a.box(wx + 4, B + 1, wz + 3, wx + 20, B + 5, wz + 10, "air"); a.box(wx + 11, B + 1, wz + 1, wx + 12, B + 3, wz + 3, "air"); [a.box(x, B + 1, wz + 9, x + 1, B + 4, wz + 10, "crate") for x in range(wx + 5, wx + 20, 3)]; [a.box(x, B + 5, wz, x, B + 5, wz, "lamp") for x in range(wx - 20, wx + 22, 10)]; a.box(wx + 13, B + 6, wz + 6, wx + 13, B + 6, wz + 6, "lamp"); a.box(wx + 5, B + 7, wz - 8, wx + 5, B + 7, wz - 8, "lamp"); a.box(wx - 25, B + 1, wz - 2, wx - 25, B + 4, wz + 1, "hazard_stripe")
a.walls(wx - 20, S + 1, 45, wx + 20, S + 3, 115, "black_iron"); [a.box(q, S + 1, z, q, S + 4, z, M) for q in (wx - 20, wx + 20) for z in range(45, 116, 10)]; a.box(wx - 3, S + 1, 115, wx + 3, S + 3, 115, "air"); a.box(wx - 3, S + 1, 45, wx + 3, S + 3, 45, "air"); fountain(a, wx, S + 1, 102, 4, M); g.lay((np.abs(X - wx) < 1.5) & (Z > 88) & (Z < 116), "path_stones"); g.lay((np.abs(X - wx) < 1.5) & (Z > 42) & (Z < 64), "path_stones")
for x, z in ((wx - 14, 94), (wx + 14, 98), (wx - 13, 108), (wx + 13, 54), (wx - 13, 53)): a.tree(x, S + 1, z, 1.1, "oak_log", "oak_leaves", x + z)

# ---- the round temple by the basin
a.v[:, S - 3][basin & g.town] = V("sand")
for y in (S - 2, S - 1): a.v[:, y][basin & g.town] = V("water")
a.v[:, S][basin & g.town] = 1
core = basin & np.roll(basin, 1, 0) & np.roll(basin, -1, 0) & np.roll(basin, 1, 1) & np.roll(basin, -1, 1); a.v[:, S - 1][basin & ~core] = V("path_stones"); g.lay(ring & ~basin & (np.hypot((X - 92) / 1.4, Z - 236) < 33), "path_stones")
tx, tz = 92, 200
a.cyl(tx, S - 3, tz, 17, S + 1, L); a.cyl(tx, S + 2, tz, 15, S + 2, M); a.cyl(tx, S + 3, tz, 13.6, S + 13, "air"); columns([(round(tx + 12.6 * np.cos(np.radians(t))), round(tz + 12.6 * np.sin(np.radians(t)))) for t in range(0, 360, 20)], S + 3, S + 12, 0.7); a.cyl(tx, S + 3, tz, 9.4, S + 12, M, inner=8); a.cyl(tx, S + 13, tz, 14, S + 14, M, inner=8); a.dome(tx, S + 15, tz, 11, M, 8, 1.6); a.box(tx - 2, S + 3, tz - 11, tx + 2, S + 9, tz + 11, "air"); a.box(tx - 11, S + 3, tz - 2, tx + 11, S + 9, tz + 2, "air"); a.box(tx, S + 3, tz, tx, S + 4, tz, "polished_granite"); a.box(tx, S + 5, tz, tx, S + 8, tz, "copper_block"); a.box(tx - 1, S + 7, tz, tx + 1, S + 7, tz, "copper_block"); a.flight(tx, S + 2, tz - 16, 0, -1, 2, M, 4, -1, S + 1); a.cyl(tx, S + 2, tz, 8, S + 2, G_); a.box(tx + 3, S + 14, tz, tx + 3, S + 14, tz, "lamp")
for k in range(0, 360, 14): x, z = round(92 + 52 * np.cos(np.radians(k))), round(236 + 39 * np.sin(np.radians(k))); (a.tree(x, S + 1, z, 0.8 + 0.25 * r.random(), "cherry_log", "cherry_leaves", k) if g.town[min(W - 1, max(0, x)), min(D - 1, max(0, z))] and 4 < x < W - 5 and 4 < z < D - 5 and abs(x - tx) + abs(z - tz) > 24 and not g.road[x, z] else None)

# ---- the town
def block(x, z, w, d, f, k):
    s = rng("wb", k); st = ("stone", "brick", "slab", "paris", "brickdeco")[int(s.integers(0, 5))]; b = Building(p, w, d, int(s.integers(2, 6)), st, k, 1, float(s.choice([0.12, 0.25, 0.4])), 0.05); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete")
n = g.lots(5000, 40, (13, 28), (12, 22), block)
print("   ", n, "blocks")
def row(x, z, w, d, f, k): s = rng("wr", k); house(a, x, S + 1, z, w, d, 3, ("red_brick_old", "plaster_cream", "plaster_blue", "brick_block", "plaster_rose")[int(s.integers(0, 5))], "roof_slate", k, f, 0.1, None, "limestone", "hip", trim=M)
print("   ", g.lots(3000, 26, (7, 10), (9, 12), row, gap=0), "row houses")
for k in range(150):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 9, z - 2:z + 3] > 1).any() or (a.v[x, S + 9:S + 40, z] > 1).any() or a.v[x, S, z] != V("grass_block") or (abs(z - CZ) < 15 and x > 176) or (abs(z - CZ) < 24 and x < 74): continue
    a.tree(x, S + 1, z, 0.7 + r.random() * 0.6, ("oak_log", "maple_log")[k % 2], ("oak_leaves", "maple_leaves")[k % 2], k)
sky = (a.v[:, S + 1:S + 34] < 2).all(axis=1)
street_things(a, S, g.road & sky, g.walk & sky, 5, 34, 34, 20)
a.swap("asphalt", "grass_block", 0.12, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); a.swap(M, "worn_marble", 0.12, 5, 8, (slice(0, W), slice(S + 1, H), slice(0, D))); up = (slice(0, W), slice(S + 1, H), slice(0, D)); a.vines(0.004, 5, 8, up); a.grow(0.015, 6, (slice(0, W), slice(S, H), slice(0, D)))
a.spiral(ox, CZ, S, S + 96, "polished_marble", 1, C, floors=(S + 24, S + 48, S + 72, S + 96)); a.spiral(cx + 12, CZ - 8, F, F + 28, "polished_marble", 1, C, floors=(F + 28,)); a.spiral(sx, sz, B, S, "metal_grate", 1, "old_steel", floors=(S,))

p.chest(a, wx + 18, B + 1, wz + 5, "military", "vault"); p.chest(a, ox + 2, S + 97, CZ + 2, "city", "chest"); p.chest(a, cx, F + 29, CZ - 10, "city", "chest"); p.chest(a, 186, S + 1, S1 - 5, "science", "chest"); p.chest(a, mx - 6, 0 + S + 7, CZ + 13, "ancient", "crate"); p.chest(a, 262, S + 1, N0 + 3, "science", "crate")
p.pad(150, 45, y=99, at=(-30, 0)); p.pad(150, 45, y=99, at=(30, 0))
