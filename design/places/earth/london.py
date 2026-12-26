"""London: the clock tower and its palace on the river, the bridge with two towers, the old castle, a domed cathedral with a hole in the dome,
a great wheel, brick terraces, red buses and one underground station. The river keeps coming up the steps."""
from town import *
from city import street_things

p = Place("earth_london", "London", "earth", lat=51.5055, lon=-0.0754, shift=(-20, 62), r=250, kind="city", loot="city", lights=30,
          text="The clock stopped at teatime. Somebody still winds it, or something does.")
W, D, H, G = 430, 340, 104, 12
a = p.piece("city", W, H, D, sit="sea", y=-G, base="stone")
a.either = True
V = p.num
S = G + 4
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
r = rng("london")
n1, n2_, n3_ = noise2(W, D, 40, "a"), noise2(W, D, 8, "b"), noise2(W, D, 4, "c")
RZ = lambda x: 178 + 20 * np.sin((x - 30) / 72.0)
rz = RZ(X); dist = np.abs(Z - rz)
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 56 + (n2_ - 0.5) * 10
wet = (dist < 26) & (edge > -20)
bankw = (dist < 29) & ~wet
town = (edge > 22) & ~wet
BX = 300                       # the bridge
road = np.zeros((W, D), bool)
for z in (34, 104, 258, 312): road |= np.abs(Z - z - 5 * np.sin(X / 60.0 + z)) < 4.4
for x in (44, 172, 236, 388): road |= (np.abs(X - x - 4 * np.sin(Z / 50.0 + x)) < 4) & (dist > 29)
road |= (np.abs(X - BX) < 4.6) & (dist > 29); road |= (dist > 32) & (dist < 38)
walk = np.zeros((W, D), bool)
for u in range(-3, 4):
    for v in range(-3, 4): walk |= np.roll(np.roll(road, u, 0), v, 1)
walk |= dist < 41
road &= town; walk &= town & ~road
ground = np.where(wet, 2 + n2_ * 4, S).astype(int)
ground = np.where(bankw, G, ground)
use = town | wet | (bankw & (edge > 22))
for y in range(0, S + 1): a.v[:, y][use & (ground >= y)] = V("stone")
for y in range(0, S + 10): a.v[:, y][use & (ground < y)] = V("water") if y < G else 1
def lay(m, y, name): a.v[:, y][m] = V(name)
lay(town & ~bankw, S, "grass_block"); lay(town & ~bankw, S - 1, "dirt"); lay(walk & ~bankw, S, "pavement"); lay(road & ~bankw, S, "asphalt"); lay(bankw & use, G, "worn_limestone")
xs, zs = np.nonzero(wet); a.v[xs, ground[xs, zs], zs] = V("mud")
wall = (dist >= 29) & (dist < 30.5) & town
for y in range(G - 6, S + 2): a.v[:, y][wall] = V("grey_ashlar")
taken = ~town | bankw | (dist < 42) | road | walk


def clear(x, z, w, d, base="pavement", h=60):
    a.box(x, S + 1, z, x + w - 1, min(H - 1, S + h), z + d - 1, "air"); a.box(x, S, z, x + w - 1, S, z + d - 1, base); taken[max(0, x - 2):x + w + 2, max(0, z - 2):z + d + 2] = True


# ---- the palace on the river: a long carved front with pinnacles, and the clock tower at its corner
gs, gt = "travertine", "gothic_tracery"
px, pz = 62, int(RZ(110)) - 70
clear(px - 2, pz - 4, 104, 36)
a.room(px + 12, S + 1, pz + 6, px + 98, S + 16, pz + 26, gs, "marble_inlay", None)
a.gable(px + 12, S + 17, pz + 6, px + 98, pz + 26, "roof_slate", gs, "x", 0)
for x in range(px + 15, px + 97, 4):
    for z in (pz + 6, pz + 26):
        a.box(x, S + 3, z, x + 1, S + 7, z, "cottage_window"); a.box(x, S + 10, z, x + 1, S + 14, z, "cottage_window"); a.box(x, S + 8, z, x + 1, S + 9, z, gt)
        o = -1 if z == pz + 6 else 1
        a.box(x + 2, S + 1, z + o, x + 2, S + 18, z + o, gt); a.box(x + 2, S + 19, z + o, x + 2, S + 20, z + o, gs)
for x in range(px + 20, px + 96, 12):
    for z in (pz + 11, pz + 21): a.box(x, S + 1, z, x, S + 16, z, gt)
a.box(px + 12, S + 9, pz + 7, px + 40, S + 9, pz + 25, "oak_planks")
for q in range(9): a.box(px + 41 + q, S + 1, pz + 8, px + 41 + q, S + 9 - q, pz + 10, "polished_limestone")
for x in (px + 30, px + 70): a.box(x, S + 1, pz + 6, x + 2, S + 5, pz + 6, "air"); a.box(x, S + 1, pz + 5, x + 2, S + 5, pz + 5, "air"); a.box(x, S + 1, pz + 26, x + 2, S + 5, pz + 27, "air")
for z in range(pz + 9, pz + 24, 3): a.box(px + 60, S + 1, z, px + 88, S + 1, z, "green_wool" if z % 2 else "dark_beam"); a.box(px + 70, S + 1, z, px + 72, S + 1, z, "air")
# the square tower at the far end
a.room(px + 88, S + 1, pz + 5, px + 101, S + 40, pz + 27, gs, None, "roof_slate")
for y in range(S + 6, S + 38, 8):
    for z in range(pz + 9, pz + 25, 5): a.box(px + 101, y, z, px + 101, y + 4, z + 1, "cottage_window"); a.box(px + 88, y + 12, z, px + 88, y + 14, z + 1, "cottage_window") if y < S + 26 else None
    for x in range(px + 91, px + 99, 5): a.box(x, y, pz + 27, x + 1, y + 4, pz + 27, "cottage_window"); a.box(x, y, pz + 5, x + 1, y + 4, pz + 5, "cottage_window")
for x in (px + 88, px + 101):
    for z in (pz + 5, pz + 27): a.box(x - 1, S + 1, z - 1, x + 1, S + 45, z + 1, gt); a.cone(x, S + 46, z, 1.4, S + 50, "roof_slate", 0.2)
a.box(px + 88, S + 1, pz + 14, px + 88, S + 6, pz + 18, "air"); a.box(px + 94, S + 41, pz + 16, px + 94, S + 52, pz + 16, "old_steel")
# the clock tower: a winding stair up to the bells
tx, tz = px + 4, pz + 16
a.room(tx - 6, S + 1, tz - 6, tx + 6, S + 38, tz + 6, gs, "marble_inlay", None)
for u in (-6, -3, 0, 3, 6):
    for v in (-7, 7):
        if abs(u) != 0: a.box(tx + u, S + 1, tz + v, tx + u, S + 38, tz + v, gt); a.box(tx + v, S + 1, tz + u, tx + v, S + 38, tz + u, gt)
for y in range(S + 8, S + 38, 8): a.box(tx - 7, y, tz - 7, tx + 7, y, tz + 7, gt); a.box(tx - 5, y, tz - 5, tx + 5, y, tz + 5, "oak_planks")
for y in range(S + 3, S + 36, 8):
    for s in (-1, 1): a.box(tx - 1, y, tz + s * 6, tx + 1, y + 3, tz + s * 6, "cottage_window"); a.box(tx + s * 6, y, tz - 1, tx + s * 6, y + 3, tz + 1, "cottage_window")
c0 = S + 39
a.room(tx - 7, c0, tz - 7, tx + 7, c0 + 13, tz + 7, gs, "oak_planks", "oak_planks")
for u in range(-6, 7):
    for v in range(-6, 7):
        d = math.hypot(u, v)
        if d < 6.4:
            n = "black_iron" if d > 5.5 else ("gold_block" if d > 4.9 and (abs(u) < 1 or abs(v) < 1) else "cottage_window_lit" if d < 5 and (u + v) % 7 == 9 else "plaster_white")
            if (u == 0 and 0 <= v <= 4) or (v == 0 and 0 <= u <= 3): n = "black_iron"
            for s in (-1, 1): a.box(tx + u, c0 + 7 + v, tz + s * 7, tx + u, c0 + 7 + v, tz + s * 7, n); a.box(tx + s * 7, c0 + 7 + v, tz + u, tx + s * 7, c0 + 7 + v, tz + u, n)
a.walls(tx - 8, c0 + 14, tz - 8, tx + 8, c0 + 14, tz + 8, "gold_block")
a.room(tx - 6, c0 + 14, tz - 6, tx + 6, c0 + 20, tz + 6, gs, "oak_planks", None)
for u in (-4, -1, 2):
    for s in (-1, 1): a.box(tx + u, c0 + 15, tz + s * 6, tx + u + 1, c0 + 19, tz + s * 6, "air"); a.box(tx + s * 6, c0 + 15, tz + u, tx + s * 6, c0 + 19, tz + u + 1, "air")
a.box(tx - 1, c0 + 17, tz - 1, tx + 1, c0 + 19, tz + 1, "container_yellow")
a.box(tx, c0 + 20, tz, tx, c0 + 20, tz, "old_steel")
a.hip(tx - 6, c0 + 21, tz - 6, tx + 6, tz + 6, "roof_slate", 1, 2); a.box(tx, c0 + 34, tz, tx, min(H - 1, c0 + 38), tz, "gold_block")
a.spiral(tx, tz, S, c0, "oak_planks", 2, "dark_beam", floors=(c0,))
a.spiral(tx + 4, tz - 4, c0, c0 + 14, "oak_planks", 1, "dark_beam", floors=(c0 + 14,))
a.box(tx - 1, S + 1, tz - 7, tx + 1, S + 4, tz - 6, "air")
p.chest(a, tx + 4, c0 + 15, tz + 4, "city", "chest")
# ---- the bridge with two towers
zc = int(RZ(BX)); DK = S + 6
for z in range(zc - 62, zc + 63):
    q = abs(z - zc); y = DK if q < 40 else max(S, DK - (q - 40 + 2) // 3)
    if y <= S and q > 58: continue
    a.box(BX - 7, y + 1, z, BX + 7, y + 8, z, "air"); a.box(BX - 7, S if q > 30 else y - 1, z, BX + 7, y, z, "grey_ashlar" if q > 30 else "old_steel")
    a.box(BX - 4, y, z, BX + 4, y, z, "asphalt"); a.box(BX - 6, y, z, BX - 5, y, z, "pavement"); a.box(BX + 5, y, z, BX + 6, y, z, "pavement")
    for s in (-7, 7): a.box(BX + s, y + 1, z, BX + s, y + 1, z, "plaster_blue" if q < 40 else "grey_ashlar")
    taken[BX - 9:BX + 10, z] = True
for s in (-1, 1):
    z = zc + s * 17
    a.box(BX - 9, 1, z - 6, BX + 9, DK, z + 6, "grey_ashlar")
    a.room(BX - 8, DK + 1, z - 5, BX + 8, DK + 34, z + 5, "limestone_bricks", None, None); a.box(BX - 4, DK + 1, z - 5, BX + 4, DK + 9, z + 5, "air"); a.box(BX - 8, DK + 10, z - 5, BX + 8, DK + 10, z + 5, "limestone_bricks")
    a.box(BX - 4, DK, z - 6, BX + 4, DK, z + 6, "asphalt")
    for x in (-5, 5): a.box(BX + x, DK + 1, z - 5, BX + x, DK + 10, z + 5, "limestone_bricks")
    for y in (DK + 13, DK + 21, DK + 28):
        for zz in (z - 5, z + 5):
            for x in (-5, -1, 3): a.box(BX + x, y, zz, BX + x + 1, y + 3, zz, "cottage_window")
        for x in (-8, 8): a.box(BX + x, y, z - 1, BX + x, y + 3, z + 1, "cottage_window")
        a.walls(BX - 8, y + 5, z - 5, BX + 8, y + 5, z + 5, "gothic_tracery")
    for y in (DK + 18, DK + 26, DK + 34): a.box(BX - 7, y, z - 4, BX + 7, y, z + 4, "oak_planks")
    for x in (-8, 8):
        for zz in (z - 5, z + 5): a.box(BX + x - 1, DK + 1, zz - 1, BX + x + 1, DK + 38, zz + 1, "limestone_bricks"); a.cone(BX + x, DK + 39, zz, 1.5, DK + 45, "roof_slate", 0.2)
    a.hip(BX - 7, DK + 35, z - 4, BX + 7, z + 4, "roof_slate", 0, 2); a.box(BX, DK + 43, z, BX, DK + 48, z, "gold_block")
    a.box(BX + 5, DK + 1, z - 1, BX + 7, DK + 10, z + 1, "air")   # the stair is in the east pier, open to the road
    a.spiral(BX + 6, z, DK, DK + 26, "old_steel", 1, "girder_steel", floors=(DK + 10, DK + 18, DK + 26))
for s in (-6, 6):  # the high walkways
    a.box(BX + s - 1, DK + 26, zc - 12, BX + s + 1, DK + 26, zc + 12, "old_steel"); a.box(BX + s - 1, DK + 27, zc - 14, BX + s + 1, DK + 30, zc + 14, "air")
    for q in (-2, 2): a.box(BX + s + q, DK + 26, zc - 12, BX + s + q, DK + 30, zc + 12, "girder_steel"); a.box(BX + s + q, DK + 26, zc - 12, BX + s + q, DK + 26, zc + 12, "plaster_blue"); a.box(BX + s + q, DK + 30, zc - 12, BX + s + q, DK + 30, zc + 12, "plaster_blue")
for s in (-7, 7):  # chains down to the banks
    for d in (-1, 1): a.curve(lambda t: (BX + s, DK + 24 - 22 * (1 - (1 - t) ** 2) + 2 * t, zc + d * (22 + t * 24)), "plaster_blue", 40, 0.5)
a.box(BX - 7, DK - 1, zc - 2, BX + 7, DK, zc + 1, "air"); a.box(BX + 5, DK, zc - 2, BX + 6, DK, zc + 1, "driftwood")   # the middle has dropped out; planks lead over
for z in (zc - 45, zc + 45):
    for s in (-1, 1): a.box(BX + s * 7, S, z - 1, BX + s * 8, DK + 8, z + 1, "limestone_bricks")
p.chest(a, BX - 5, DK + 27, zc - 20, "city", "crate")
# ---- the old castle beside it: a ring wall and a square keep with four caps
kx, kz = 350, int(RZ(350)) - 76
clear(kx - 24, kz - 24, 52, 50, "grass_block")
a.walls(kx - 22, S + 1, kz - 22, kx + 24, S + 8, kz + 22, "grey_ashlar", 3); a.walls(kx - 22, S + 8, kz - 22, kx + 24, S + 8, kz + 22, "grey_ashlar", 3)
for k in range(-22, 25, 3): a.box(kx + k, S + 9, kz - 22, kx + k + 1, S + 9, kz - 22, "grey_ashlar"); a.box(kx + k, S + 9, kz + 22, kx + k + 1, S + 9, kz + 22, "grey_ashlar")
for x in (kx - 21, kx + 23):
    for z in (kz - 21, kz + 21): a.cyl(x, S + 1, z, 4.6, S + 12, "grey_ashlar"); a.cyl(x, S + 13, z, 4.6, S + 13, "grey_ashlar", inner=3.4)
a.box(kx - 1, S + 1, kz + 19, kx + 2, S + 5, kz + 24, "air"); a.box(kx - 23, S + 1, kz - 1, kx - 19, S + 4, kz + 1, "air")
a.room(kx - 11, S + 1, kz - 11, kx + 12, S + 20, kz + 11, "gothic_stone", "stone", None); a.walls(kx - 10, S + 1, kz - 10, kx + 11, S + 20, kz + 10, "gothic_stone")
for f in (7, 14, 20): a.box(kx - 9, S + f, kz - 9, kx + 10, S + f, kz + 9, "oak_planks")
for x in (kx - 11, kx + 12):
    for z in (kz - 11, kz + 11): a.cyl(x, S + 1, z, 3.4, S + 25, "gothic_stone"); a.dome(x, S + 26, z, 3.2, "roof_slate", 4); a.box(x, S + 30, z, x, S + 31, z, "gold_block")
for k in range(-8, 10, 3): a.box(kx + k, S + 21, kz - 11, kx + k + 1, S + 21, kz - 11, "gothic_stone"); a.box(kx + k, S + 21, kz + 11, kx + k + 1, S + 21, kz + 11, "gothic_stone")
for y in (S + 3, S + 10, S + 16):
    for k in (-6, 0, 6):
        for z in (kz - 11, kz - 10, kz + 10, kz + 11): a.box(kx + k, y, z, kx + k, y + 2, z, "cottage_window" if z in (kz - 11, kz + 11) else "air")
a.box(kx, S + 1, kz + 10, kx + 1, S + 3, kz + 11, "air")
for f0, f1, z in ((0, 7, kz - 9), (7, 14, kz + 8), (14, 20, kz - 9)):
    for q in range(f1 - f0): a.box(kx - 8 + q, S + f0 + 1, z, kx - 8 + q, S + f0 + 1 + q, z + 1, "oak_planks"); a.box(kx - 8 + q, S + f0 + 2 + q, z, kx - 8 + q, S + f0 + 5 + q, z + 1, "air")
p.chest(a, kx + 8, S + 15, kz + 7, "ancient", "vault")
for k in range(6): a.box(kx - 6 + k * 3, S + 1, kz - 1, kx - 6 + k * 3, S + 2, kz - 1, "gold_block" if k == 3 else "iron_block" if k % 2 else "polished_granite")
# ---- the domed cathedral
qx, qz = 204, 54
clear(qx - 16, qz - 16, 66, 34, "worn_limestone"); w0 = "worn_limestone"
a.room(qx - 14, S + 1, qz - 8, qx + 46, S + 14, qz + 8, w0, "marble_inlay", "roof_slate"); a.room(qx + 8, S + 1, qz - 15, qx + 24, S + 14, qz + 15, w0, "marble_inlay", "roof_slate")
a.box(qx - 13, S + 1, qz - 7, qx + 45, S + 13, qz + 7, "air"); a.box(qx + 9, S + 1, qz - 14, qx + 23, S + 13, qz + 14, "air")
a.cyl(qx + 16, S + 14, qz, 10.5, S + 24, w0, inner=9); a.cyl(qx + 16, S + 14, qz, 8.9, S + 23, "air"); a.box(qx + 8, S + 14, qz - 8, qx + 24, S + 14, qz + 8, w0); a.cyl(qx + 16, S + 14, qz, 8.4, S + 14, "air")
for k in range(16): t = k * math.pi / 8; a.box(int(round(qx + 16 + math.cos(t) * 12)), S + 15, int(round(qz + math.sin(t) * 12)), int(round(qx + 16 + math.cos(t) * 12)), S + 22, int(round(qz + math.sin(t) * 12)), "polished_limestone")
a.cyl(qx + 16, S + 23, qz, 13, S + 23, w0, inner=9); a.dome(qx + 16, S + 25, qz, 10.6, "dark_green_copper", 12, 1.3)
a.cyl(qx + 16, S + 37, qz, 2.6, S + 42, w0, inner=1.4); a.cone(qx + 16, S + 43, qz, 2.8, S + 46, "dark_green_copper", 0.3); a.box(qx + 16, S + 47, qz, qx + 16, S + 49, qz, "gold_block")
for z in (-8, 6):  # two towers at the front
    a.room(qx - 16, S + 1, qz + z - 1, qx - 10, S + 24, qz + z + 5 - 2, w0, None, None); a.dome(qx - 13, S + 25, qz + z + 1, 3.2, "dark_green_copper", 4)
    a.box(qx - 14, S + 18, qz + z - 1, qx - 12, S + 21, qz + z + 3, "air")
for z in range(-6, 7, 3): a.box(qx - 17, S + 1, qz + z, qx - 17, S + 9, qz + z, "polished_limestone")
a.box(qx - 18, S + 10, qz - 7, qx - 15, S + 11, qz + 7, w0); a.box(qx - 17, S + 1, qz - 2, qx - 9, S + 6, qz + 2, "air"); a.box(qx - 14, S + 1, qz - 2, qx - 13, S + 6, qz + 2, "air")
for x in list(range(qx - 6, qx + 7, 5)) + list(range(qx + 27, qx + 44, 5)):
    for z in (qz - 8, qz + 8): a.box(x, S + 4, z, x + 1, S + 10, z, "purple_glass" if x % 2 else "cottage_window")
a.holes(0.4, 5, 7, (slice(qx + 16, qx + 28), slice(S + 26, S + 37), slice(qz - 10, qz + 2)))
a.rubble(["dark_green_copper", w0, "slate"], 0.3, S + 1, 5, (qx + 10, qz - 7, qx + 26, qz + 6), 2)
for x in range(qx + 28, qx + 38, 2): a.box(x, S + 1, qz - 6, x, S + 1, qz - 2, "oak_planks"); a.box(x, S + 1, qz + 2, x, S + 1, qz + 6, "oak_planks")
p.chest(a, qx + 44, S + 1, qz, "city", "chest"); a.box(qx + 41, S + 1, qz - 4, qx + 41, S + 1, qz - 2, "marble_pillar")
# ---- the great wheel on the south bank
wx, wz, R = 118, int(RZ(118)) + 46, 29; WY = S + R + 4
taken[wx - R - 3:wx + R + 4, wz - 8:wz + 9] = True; road[wx - R:wx + R, wz - 6:wz + 7] = False
s0 = (slice(max(0, wx - R - 3), wx + R + 4), slice(S + 1, H), slice(wz - 4, wz + 5)); a.v[s0] = 1
for z in (wz - 1, wz + 1): a.curve(lambda t: (wx + math.cos(t * 2 * math.pi) * R, WY + math.sin(t * 2 * math.pi) * R, z), "white_steel", 220, 0.5)
for k in range(24):
    t = k * math.pi / 12; ex, ey = wx + math.cos(t) * R, WY + math.sin(t) * R
    a.line((wx, WY, wz), (ex, ey, wz), "girder_steel", 0.4)
    if k % 2 == 0 and k != 6:
        ex, ey = round(wx + math.cos(t) * (R + 0)), round(WY + math.sin(t) * (R + 0))
        a.box(ex - 1, ey - 1, wz - 3, ex + 1, ey + 1, wz - 2, "glass"); a.box(ex, ey, wz - 3, ex, ey, wz - 2, "air"); a.box(ex - 1, ey - 1, wz - 3, ex + 1, ey - 1, wz - 2, "white_steel")
a.box(wx - 1, WY - 1, wz - 2, wx + 1, WY + 1, wz + 4, "old_steel")
for s in (-1, 1): a.line((wx, WY, wz + 4), (wx + s * 15, S, wz + 7), "white_steel", 1)
a.box(wx - 8, S + 1, wz - 6, wx + 8, S + 1, wz + 1, "old_concrete"); a.box(wx - 1, S + 1, wz - 3, wx + 1, S + 1, wz - 3, "white_steel")
# ---- underground: a red sign, stairs, a platform and a train
ux, uz = 150, 116; UY = 3
taken[ux - 40:ux + 14, uz - 2:uz + 16] = True
a.box(ux - 42, UY - 1, uz - 1, ux + 14, UY + 8, uz + 13, "dark_concrete"); a.box(ux - 40, UY + 1, uz + 1, ux + 12, UY + 6, uz + 11, "air"); a.box(ux - 40, UY, uz + 1, ux + 12, UY, uz + 5, "pavement"); a.box(ux - 40, UY - 1, uz + 6, ux + 12, UY - 1, uz + 11, "gravel"); a.box(ux - 40, UY, uz + 6, ux + 12, UY, uz + 11, "air")
a.box(ux - 40, UY, uz + 5, ux + 12, UY, uz + 5, "hazard_stripe"); a.box(ux - 41, UY + 1, uz, ux + 13, UY + 5, uz, "plaster_white")
for x in range(ux - 36, ux + 10, 9): a.box(x, UY + 1, uz + 4, x, UY + 6, uz + 4, "plaster_white"); a.box(x + 4, UY + 6, uz + 3, x + 4, UY + 6, uz + 3, "lamp" if x % 2 else "old_steel"); a.box(x + 3, UY + 3, uz, x + 5, UY + 4, uz, "container_red")
a.room(ux - 38, UY, uz + 7, ux - 10, UY + 5, uz + 10, "container_red", "old_steel", "white_steel"); a.box(ux - 37, UY + 2, uz + 7, ux - 11, UY + 3, uz + 7, "cottage_window"); a.box(ux - 37, UY + 2, uz + 10, ux - 11, UY + 3, uz + 10, "cottage_window")
for x in (ux - 33, ux - 24, ux - 15): a.box(x, UY + 1, uz + 7, x + 1, UY + 3, uz + 7, "air"); a.box(x, UY, uz + 6, x + 1, UY, uz + 6, "hazard_stripe")
for q in range(S - UY + 1):  # the way down
    x = ux + 11 - q
    if x < ux - 6: break
    a.box(x, S - q, uz + 1, x, S - q, uz + 3, "old_steel"); a.box(x, S - q + 1, uz + 1, x, S + 2 if S - q + 5 > S - 3 else S - q + 5, uz + 3, "air"); a.box(x, S - q + 1, uz, x, S + 1, uz, "plaster_white"); a.box(x, S - q + 1, uz + 4, x, S + 1, uz + 4, "plaster_white") if S - q > UY + 6 else None
a.box(ux + 12, S, uz, ux + 14, S, uz + 4, "pavement"); a.box(ux + 12, S + 1, uz + 1, ux + 14, S + 4, uz + 3, "air")
for z in (uz, uz + 4): a.box(ux + 12, S + 1, z, ux + 12, S + 6, z, "container_blue")
a.box(ux + 12, S + 6, uz, ux + 12, S + 6, uz + 4, "container_red"); a.box(ux + 12, S + 7, uz + 1, ux + 12, S + 9, uz + 3, "container_red"); a.box(ux + 12, S + 8, uz, ux + 12, S + 8, uz + 4, "container_blue")
p.chest(a, ux - 37, UY + 1, uz + 8, "city", "crate")
# ---- what came later: a tall splinter of glass south of the river and a few office blocks, all long empty
from city import Building
hx, hz = 250, 270
for (x, z, w, d, fl, st, sd) in ((190, 268, 24, 20, 13, "glass", 41), (322, 266, 22, 24, 9, "slab", 42), (246, 116, 26, 20, 8, "brickdeco", 43), (56, 44, 24, 22, 7, "stone", 44), (394, 262, 18, 24, 11, "glass", 45)):
    if x + w > W - 8 or not town[x:x + w, z:z + d].all(): continue
    a.box(x - 1, S + 1, z - 1, x + w, S + 60, z + d, "air"); a.box(x - 1, S, z - 1, x + w, S, z + d, "pavement")
    Building(p, w, d, fl, st, sd, 1, 0.5, 0.02).set(a, x, S + 1, z); taken[x - 3:x + w + 3, z - 3:z + d + 3] = True
clear(hx - 13, hz - 11, 26, 26, "pavement", 88)
for y in range(S + 1, H - 2):
    k = (y - S) / (H - S); q = 12 * (1 - k) + 0.6
    if y > H - 20 and (y * 7) % 5 < 2: continue
    x0, x1, z0, z1 = int(hx - q), int(hx + q), int(hz + 2 - q * 0.9), int(hz + 2 + q * 0.9)
    n = "old_steel" if (y - S) % 8 == 0 else "tower_glass"
    a.walls(x0, y, z0, x1, y, z1, n)
    if (y - S) % 8 == 0 and q > 2: a.box(x0 + 1, y, z0 + 1, x1 - 1, y, z1 - 1, "dark_concrete")
    elif q > 5: a.box(hx - 3, y, hz, hx + 3, y, hz + 5, "dark_concrete")
a.box(hx - 1, S + 1, hz - 12, hx + 1, S + 4, hz - 7, "air"); a.holes(0.12, 6, 21, (slice(hx - 13, hx + 14), slice(S + 14, H), slice(hz - 11, hz + 15)), ("tower_glass",))
# ---- brick terraces: rows of narrow houses, every one a little different
cols = ("red_brick_old", "red_brick_old", "mossy_brick_old", "plaster_cream", "plaster_white", "limestone_bricks")
hk = 0
for z in range(8, D - 18):
    for x in range(8, W - 14):
        w, d = 7, 10
        if taken[x, z] or taken[x:x + w, z:z + d].any() or not town[x:x + w, z:z + d].all(): continue
        near_s = walk[x + 3, min(D - 1, z + d + 2)] or walk[x + 3, min(D - 1, z + d)] or walk[x + 3, z + d + 1]
        near_n = walk[x + 3, z - 1] or walk[x + 3, z - 2]
        if not (near_s or near_n): continue
        hk += 1; block = (x // 40 * 7 + z // 30 * 3) % 6
        wl = cols[(block + (hk % 9 == 0)) % 6]
        fl = 2 + (block + x // 50) % 2
        house(a, x, S + 1, z, w, d, fl, wl, "roof_slate" if block % 2 else "roof_tile_brown", seed=hk, door="s" if near_s else "n", lit=0.05, base="worn_limestone", trim="plaster_white" if block % 3 == 0 else None, chimney=True, over=0)
        taken[x:x + w, z:z + d] = True
        if r.random() < 0.16:   # a fallen one
            top = S + 2 + int(r.integers(0, 6)); a.crumble(top, 3, 4, hk, (slice(x, x + w), slice(S + 2, S + 24), slice(z, z + d))); a.rubble([wl, "slate"], 0.4, S + 1, hk, (x, z, x + w - 1, z + d - 1), 2)
        elif hk == 30: p.chest(a, x + 1, S + 1, z + 5, "settlement", "crate")
# ---- red buses, phone boxes, wrecks, trees in the squares
def bus(x, z, along="z", tilt=0):
    l, w = 11, 3
    q = (x, z, x + w, z + l) if along == "z" else (x, z, x + l, z + w)
    a.box(q[0], S + 2, q[1], q[2], S + 9, q[3], "bridge_red"); a.box(q[0] + 1, S + 3, q[1] + 1, q[2] - 1, S + 5, q[3] - 1, "air"); a.box(q[0] + 1, S + 7, q[1] + 1, q[2] - 1, S + 8, q[3] - 1, "air")
    for y in (S + 4, S + 7):
        a.walls(q[0], y, q[1], q[2], y, q[3], "cottage_window")
        for c in ((q[0], q[1]), (q[2], q[1]), (q[0], q[3]), (q[2], q[3])): a.box(c[0], y, c[1], c[0], y, c[1], "bridge_red")
    e = l - 2
    if along == "z": a.box(q[0], S + 3, q[3] - 2, q[0], S + 5, q[3] - 1, "air"); wh = [(c, q[1] + k) for c in (q[0], q[2]) for k in (2, e - 1)]
    else: a.box(q[2] - 2, S + 3, q[3], q[2] - 1, S + 5, q[3], "air"); wh = [(q[0] + k, c) for c in (q[1], q[3]) for k in (2, e - 1)]
    for c in wh: a.box(c[0], S + 1, c[1], c[0], S + 2, c[1], "black_wool")


bus(BX - 3, zc - 84); bus(170, 226); bus(98, 256, "x"); bus(208, 102, "x")
for x, z in ((180, 110), (228, 98), (308, 98), (110, 264), (164, 252), (310, 250)):
    x += next((k for k in range(0, 12) if walk[x + k, z] and a.v[x + k, S + 1, z] < 2), 0)
    if a.v[x, S + 1, z] < 2 and not road[x, z]: a.box(x, S + 1, z, x, S + 3, z, "bridge_red"); a.box(x, S + 2, z, x, S + 2, z, "red_glass"); a.box(x, S + 4, z, x, S + 4, z, "white_steel")
street_things(a, S, road & (dist > 60), walk & (a.v[:, S + 1] < 2) & (dist > 30.5), 9, 34, 60, 30)
grass = town & ~taken & (a.v[:, S + 1] < 2) & (a.v[:, S] == V("grass_block"))
for k in range(260):
    x, z = int(r.integers(6, W - 6)), int(r.integers(6, D - 6))
    if grass[x - 2:x + 3, z - 2:z + 3].all() and a.v[x - 3:x + 4, S + 1:S + 6, z - 3:z + 4].max() < 2: a.tree(x, S + 1, z, 0.9 + r.random() * 0.7, seed=k)
q = r.random((W, D)); f = grass & (a.v[:, S + 1] < 2)
a.v[:, S + 1][f & (q < 0.2)] = V("tall_grass"); a.v[:, S + 1][f & (q < 0.04)] = V("wildflower"); a.v[:, S + 1][f & (q < 0.02)] = V("fern")
for q in (("asphalt", "moss_block", 0.16, 6), ("pavement", "mossy_pavement", 0.4, 5), ("pavement", "grass_block", 0.1, 6), ("worn_limestone", "mossy_ashlar", 0.2, 6), ("grey_ashlar", "mossy_ashlar", 0.25, 6), ("travertine", "mossy_travertine", 0.12, 6), ("limestone_bricks", "worn_limestone", 0.2, 5), ("red_brick_old", "mossy_brick_old", 0.14, 5)): a.swap(*q[:4], 3)
a.vines(0.02, 5, 8, (slice(None), slice(S + 1, S + 40), slice(None)))
for x, l, c, m in ((40, 13, "dark_beam", 0), (190, 15, "container_green", 0), (250, 11, "plaster_white", 10), (390, 11, "plaster_blue", 0)): boat(a, x, G - 1, int(RZ(x)) + 8, l, "x", c, m)
# steps from the river to the streets
for x in (30, 160, 226, 270, 372, 410):
    for s in (-1, 1):
        e = int(round(RZ(x) + s * 29)); f = int(round(RZ(x) + s * 25))
        a.box(x - 1, 2, f - s, x + 1, G - 1, f + s, "worn_limestone")
        a.flight(x, G + 1, e, 0, s, 4, "worn_limestone", 1, 1, G)
        for k in range(4): a.box(x - 1, G + 2 + k, e + s * k, x + 1, S + 3, e + s * k, "air")
p.pad(185, 60, y=100, at=(-60, 0)); p.pad(185, 60, y=100, at=(60, 0))
for x in (-215, 215): p.pad(22, 24, y=88, flags="seabed", at=(x, int(RZ(x + W // 2) - D // 2)))
