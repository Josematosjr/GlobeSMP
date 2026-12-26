"""Moscow: a cathedral like a box of sweets, a red fortress with a star on every tower, a square wide enough for armies, a shop under a glass sky,
one of the seven stone giants, and far below it all a railway station with chandeliers."""
from town import *
from city import Building, Ground, street_things

p = Place("earth_moscow", "Moscow", "earth", lat=55.75, lon=37.62, shift=(0, 0), r=205, kind="city", loot="city", lights=40,
          text="The clock on the gate is four minutes slow. In three hundred years nobody has climbed up to tell it.")
W, D, H, S = 330, 306, 172, 30
a = p.piece("city", W, H, D, sit="fixed", y=110 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "moscow", edge=14)
X, Z, r = g.X, g.Z, rng("moscow")
RB, WH = "red_brick_old", "plaster_white"
FORT = [(34, 70), (96, 58), (148, 92), (148, 168), (140, 232), (84, 252), (38, 214), (26, 140)]
inside = np.ones((W, D), bool)
for (x0, z0), (x1, z1) in zip(FORT, FORT[1:] + FORT[:1]): inside &= ((x1 - x0) * (Z - z0) - (z1 - z0) * (X - x0)) >= 0
square = (X > 154) & (X < 202) & (Z > 84) & (Z < 268)
road = (np.abs(X - 254 - 4 * np.sin(Z / 40)) < 4) | (np.abs(Z - 78 - 6 * np.sin(X / 45)) < 4) & (X > 150) | (np.abs(Z - 274) < 3) & (X > 60) | (np.abs(Z - 40 - 5 * np.sin(X / 30)) < 3.5) | (np.abs(X - 304) < 3) | (np.abs(Z - 208 - 3 * np.sin(X / 20)) < 3) & (X > 200) | (np.abs(X - 206) < 2.5) & (Z < 100) | (np.abs(Z - 140) < 3) & (X > 244)
fort = np.zeros((W, D), bool)
for u in (-9, 0, 9):
    for v in (-9, 0, 9): fort |= np.roll(np.roll(inside, u, 0), v, 1)
road &= ~fort & ~square
g.streets(road, "asphalt", 3, "pavement"); g.lay(road & ((X.astype(int) + Z.astype(int)) % 9 < 4) & ((np.abs(X - 254 - 4 * np.sin(Z / 40)) < 0.6) | (np.abs(Z - 78 - 6 * np.sin(X / 45)) < 0.6)), "asphalt_line")
g.lay(square, "cobblestone"); g.lay(square & (np.abs(np.abs(X - 178) - 17) < 1), "polished_granite"); g.lay(square & (Z.astype(int) % 24 < 1), "polished_granite")
g.taken |= square | fort

def onion(cx, y, cz, R, one, two=None, twist=3, lean=1.0, cross=True):
    """A dome like an onion: fat below the middle, drawn out to a point. two: a second colour, wound round it."""
    n = int(round(R * 2.6))
    for k in range(n + 1):
        t = k / n; q = R * (0.72 + 0.55 * np.sin(min(1, t / 0.32) * np.pi / 2) if t < 0.32 else 1.27 * (1 - ((t - 0.32) / 0.68)) ** 0.8 * (1 - 0.28 * (t - 0.32))) * 0.95; q = max(q, 0.4)
        s = np.s_[int(cx - R * 1.4 - 1):int(cx + R * 1.4 + 3), y + k, int(cz - R * 1.4 - 1):int(cz + R * 1.4 + 3)]
        xx, zz = np.arange(s[0].start, s[0].stop)[:, None] - cx, np.arange(s[2].start, s[2].stop)[None, :] - cz; m = np.hypot(xx, zz) <= q; w = np.floor((np.arctan2(zz, xx) / (2 * np.pi) * 8 + t * twist)).astype(int) % 2 if two else np.zeros(m.shape, int)
        layer = a.v[s]; layer[m & (w == 0)] = V(one); layer[m & (w == 1)] = V(two or one)
    if cross: t = y + n; a.box(cx, t, cz, cx, t + 4, cz, "gold_block"); a.box(cx - 1, t + 3, cz, cx + 1, t + 3, cz, "gold_block")

def star(cx, y, cz): a.box(cx, y, cz, cx, y + 3, cz, "gold_block"); a.box(cx, y + 4, cz, cx, y + 8, cz, "red_glass"); a.box(cx - 2, y + 6, cz, cx + 2, y + 6, cz, "red_glass"); a.box(cx - 1, y + 5, cz, cx + 1, y + 5, cz, "red_glass"); a.box(cx, y + 6, cz, cx, y + 6, cz, "lamp")

# ---- the fortress
def wall(p0, p1):
    n = int(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1])))
    for k in range(n + 1):
        x, z = round(p0[0] + (p1[0] - p0[0]) * k / n), round(p0[1] + (p1[1] - p0[1]) * k / n); a.box(x - 2, S, z - 2, x + 2, S + 10, z + 2, RB)
    for k in range(n + 1):
        x, z = p0[0] + (p1[0] - p0[0]) * k / n, p0[1] + (p1[1] - p0[1]) * k / n; L = np.hypot(p1[0] - p0[0], p1[1] - p0[1]); ox, oz = (p1[1] - p0[1]) / L, -(p1[0] - p0[0]) / L
        a.box(round(x + ox * 2), S + 11, round(z + oz * 2), round(x + ox * 2), S + 11, round(z + oz * 2), RB)
        if k % 4 < 2: a.box(round(x + ox * 2), S + 12, round(z + oz * 2), round(x + ox * 2), S + 13 + (k % 4 == 0), round(z + oz * 2), RB)
for q0, q1 in zip(FORT, FORT[1:] + FORT[:1]): wall(q0, q1)
def tower(x, z, w, h, kind, gate=None):
    a.box(x - w, S, z - w, x + w, S + h, z + w, RB); a.box(x - w + 2, S + 1, z - w + 2, x + w - 2, S + h - 1, z + w - 2, "air")
    a.box(x - w - 1, S + h, z - w - 1, x + w + 1, S + h, z + w + 1, "plaster_white"); a.walls(x - w - 1, S + h + 1, z - w - 1, x + w + 1, S + h + 1, z + w + 1, RB)
    y = S + h + 1
    if kind > 0: k = w - 2; a.box(x - k, y, z - k, x + k, y + 9, z + k, RB); a.windows(x - k, y + 2, z - k, x + k, y + 7, z + k, "dark_concrete", 1, 5, 2, 9); a.box(x - k - 1, y + 10, z - k - 1, x + k + 1, y + 10, z + k + 1, WH); y += 11; w = k
    a.hip(x - w, y, z - w, x + w, z + w, "green_copper", 0, 3); star(x, y + w * 3 + 2, z)
for k, (x, z) in enumerate(FORT): tower(x, z, (5, 4, 6, 4, 6, 5, 4, 5)[k], (18, 22, 24, 16, 26, 20, 22, 17)[k], (k + 1) % 2)
# the gate with the clock, on the square
gx, gz = 150, 130
a.box(gx - 7, S, gz - 8, gx + 6, S + 30, gz + 8, RB); a.box(gx - 7, S + 1, gz - 3, gx + 6, S + 9, gz + 3, "air"); a.box(gx - 5, S + 11, gz - 6, gx + 4, S + 29, gz + 6, "air"); a.box(gx - 5, S + 10, gz - 6, gx + 4, S + 10, gz + 6, "stone_bricks")
for y in (S + 14, S + 22, S + 30): a.walls(gx - 8, y, gz - 9, gx + 7, y, gz + 9, WH)
a.box(gx - 6, S + 31, gz - 6, gx + 5, S + 44, gz + 6, RB); a.box(gx - 4, S + 31, gz - 4, gx + 3, S + 43, gz + 4, "air")
for s, q in ((gx + 6, 1), (gx - 7, -1)):
    for u in range(-5, 6):
        for v in range(-5, 6):
            d = np.hypot(u, v)
            if d < 5.4: a.box(s, S + 38 + v, gz + u, s, S + 38 + v, gz + u, "gold_block" if d > 4.4 else "black_iron")
    a.box(s, S + 38, gz, s, S + 41, gz, "gold_block"); a.box(s, S + 38, gz, s, S + 38, gz + 3, "gold_block")
a.walls(gx - 7, S + 45, gz - 7, gx + 6, S + 45, gz + 7, WH); a.hip(gx - 6, S + 46, gz - 6, gx + 5, gz + 6, "green_copper", 0, 4); star(gx, S + 71, gz)
a.spiral(gx - 2, gz - 5 + 1, S + 10, S + 30, "stone_bricks", 1, RB, floors=(S + 30,)); a.box(gx - 5, S + 11, gz - 8, gx - 3, S + 13, gz - 7, "air")
a.box(gx - 12, S + 10, gz - 18, gx + 1, S + 10, gz - 9, RB) ; a.box(gx - 11, S + 11, gz - 17, gx - 3, S + 14, gz - 9, "air")
a.flight(gx - 7, S + 1, gz - 30, 0, 1, 10, RB, 1, 1, S + 1); a.box(gx - 12, S + 1, gz - 18, gx - 9, S + 9, gz - 10, "air")
# inside: a white church with five gold domes, a bell tower, a yellow palace, gardens
g.lay(inside, "grass_block"); g.lay(inside & ((np.abs(Z - 130) < 3) | (np.abs(X - 92) < 3) | ((np.abs(X - 92) < 26) & (np.abs(Z - 130) < 24))), "path_stones")
x, z = 74, 116
a.room(x - 11, S, z - 13, x + 11, S + 22, z + 13, WH, "polished_granite", WH); a.windows(x - 11, S + 6, z - 13, x + 11, S + 18, z + 13, "glass", 1, 9, 5, 9); a.box(x + 11, S + 1, z - 1, x + 11, S + 5, z + 1, "air"); a.walls(x - 12, S + 23, z - 14, x + 12, S + 23, z + 14, "limestone")
for u, v, R, h in ((0, 0, 5, 12), (-7, -8, 3, 6), (7, -8, 3, 6), (-7, 8, 3, 6), (7, 8, 3, 6)): a.cyl(x + u, S + 23, z + v, R - 0.6, S + 23 + h, WH); [a.box(x + u + q[0] * (R - 1), S + 25, z + v + q[1] * (R - 1), x + u + q[0] * (R - 1), S + 21 + h, z + v + q[1] * (R - 1), "glass") for q in ((1, 0), (-1, 0), (0, 1), (0, -1))]; onion(x + u, S + 24 + h, z + v, R, "gold_block")
a.box(x - 9, S + 1, z - 12, x - 9, S + 12, z + 12, "gold_block"); a.windows(x - 9, S + 2, z - 12, x - 9, S + 12, z + 12, "red_lacquer", 2, 3, 1, 1)
x, z = 100, 104
a.cyl(x, S, z, 7, S + 30, WH); a.cyl(x, S + 1, z, 5, S + 29, "air"); a.cyl(x, S + 31, z, 5.4, S + 44, WH); a.cyl(x, S + 30, z, 3.8, S + 43, "air"); a.cyl(x, S + 30, z, 8, S + 30, "limestone"); a.cyl(x, S + 31, z, 8, S + 31, WH, inner=7); a.cyl(x, S + 45, z, 6, S + 45, "limestone")
for k in range(0, 360, 45): c, s = np.cos(np.radians(k)), np.sin(np.radians(k)); a.box(round(x + c * 5), S + 34, round(z + s * 5), round(x + c * 5), S + 41, round(z + s * 5), "air"); a.box(round(x + c * 6.6), S + 8, round(z + s * 6.6), round(x + c * 6.6), S + 14, round(z + s * 6.6), "glass")
onion(x, S + 46, z, 6, "gold_block"); a.box(x - 1, S + 1, z + 4, x + 1, S + 4, z + 7, "air"); a.spiral(x, z, S, S + 30, "oak_planks", 2, "dark_beam", floors=(S + 30,)); a.box(x - 1, S + 31, z + 3, x + 1, S + 33, z + 6, "air"); a.cyl(x, S + 41, z, 2.4, S + 43, "gold_block")
a.box(44, S, 150, 62, S + 1, 224, "limestone"); a.box(46, S + 1, 152, 60, S + 16, 222, "plaster_ochre"); a.windows(46, S + 3, 152, 60, S + 15, 222, "office_window", 2, 3, 2, 2, "office_window_lit", 0.1, 4); a.walls(45, S + 9, 151, 61, S + 9, 223, WH); a.hip(46, S + 17, 152, 60, 222, "green_copper", 1, 1); [a.box(61, S + 1, v, 61, S + 16, v, WH) for v in range(156, 222, 7)]; a.box(59, S + 1, 184, 63, S + 18, 190, WH); a.box(48, S + 1, 154, 58, S + 7, 220, "air"); a.box(58, S + 1, 186, 63, S + 5, 188, "air"); [a.box(53, S + 6, v, 53, S + 6, v, "lantern") for v in range(158, 220, 8)]; a.box(52, S + 1, 156, 54, S + 1, 218, "red_wool"); a.box(51, S + 1, 156, 55, S + 3, 157, "gold_block"); a.box(53, S + 2, 158, 53, S + 2, 158, "gold_block")
# the great broken bell and the cannon that never fired
a.cyl(112, S + 1, 148, 4, S + 4, "copper_block"); a.cyl(112, S + 5, 148, 3, S + 7, "copper_block"); a.cyl(112, S + 1, 148, 2.6, S + 6, "air"); a.box(115, S + 1, 147, 116, S + 4, 149, "air"); a.box(118, S + 1, 147, 118, S + 3, 149, "copper_block")
a.line((104, S + 3, 160), (113, S + 4, 160), "black_iron", 1.4); [a.cyl(q, S + 1, 160, 1, S + 2, "dark_beam") for q in (105, 109)]

# ---- the cathedral at the end of the square: nine chapels, no two alike
cx, cz, F = 178, 236, S + 4
a.box(cx - 19, S, cz - 19, cx + 19, S + 3, cz + 19, "limestone"); [a.box(cx - 4 - k, S, cz - 19 - 4 + k, cx + 4 + k, S + k, cz - 20, "limestone") for k in range(0, 1)]; a.flight(cx, S + 3, cz - 20, 0, -1, 3, "limestone", 3, -1, S + 1)
a.walls(cx - 18, F, cz - 18, cx + 18, F + 7, cz + 18, RB); a.box(cx - 17, F, cz - 17, cx + 17, F + 6, cz + 17, "air"); a.box(cx - 18, F + 7, cz - 18, cx + 18, F + 7, cz + 18, "green_copper"); a.walls(cx - 19, F + 7, cz - 19, cx + 19, F + 7, cz + 19, WH)
for k in range(-15, 16, 5):
    for q in ((cx + k, cz - 18), (cx + k, cz + 18), (cx - 18, cz + k), (cx + 18, cz + k)): a.box(q[0] - (q[1] in (cz - 18, cz + 18)), F + 1, q[1] - (q[0] in (cx - 18, cx + 18)), q[0] + (q[1] in (cz - 18, cz + 18)), F + 5, q[1] + (q[0] in (cx - 18, cx + 18)), "air")
a.cyl(cx, F, cz, 7, F + 24, RB); a.cyl(cx, F, cz, 5, F + 23, "air"); a.box(cx - 1, F, cz - 7, cx + 1, F + 4, cz - 5, "air"); a.spiral(cx, cz, F - 1, F + 7, "dark_beam", 1, "gold_block", floors=(F + 7,)); a.box(cx - 1, F + 8, cz - 7, cx + 1, F + 11, cz - 5, "air"); a.cyl(cx, F + 25, cz, 7.6, F + 25, WH)
for k in range(8): c, s = np.cos(k * np.pi / 4), np.sin(k * np.pi / 4); a.box(round(cx + 6.6 * c), F + 14, round(cz + 6.6 * s), round(cx + 6.6 * c), F + 20, round(cz + 6.6 * s), "glass")
a.cyl(cx, F + 7, cz, 5, F + 7, "polished_granite"); a.spiral(cx, cz, F - 1, F + 7, "dark_beam", 1, "gold_block", floors=(F + 7,))
a.cone(cx, F + 26, cz, 7, F + 46, RB, 2.4); [a.box(cx + q[0] * 6, F + 27, cz + q[1] * 6, cx + q[0] * 6, F + 29, cz + q[1] * 6, WH) for q in ((1, 0), (-1, 0), (0, 1), (0, -1))]; [a.cyl(cx, y, cz, 7.2 - (y - F - 26) * 0.23, y, "gold_block", inner=6.4 - (y - F - 26) * 0.23) for y in range(F + 30, F + 46, 5)]; a.cyl(cx, F + 47, cz, 2, F + 50, WH); onion(cx, F + 51, cz, 3, "gold_block")
SWEET = [("green_wool", "yellow_wool", 3, 5.0, 16), ("red_lacquer", "green_wool", -4, 4.2, 12), ("blue_wool", "plaster_white", 4, 5.0, 17), ("green_wool", "red_lacquer", 0, 4.2, 11), ("orange_wool", "green_copper", -3, 5.0, 15), ("azure_lamp", "gold_block", 5, 4.2, 13), ("red_wool", "plaster_white", 3, 5.0, 16), ("yellow_wool", "blue_wool", -5, 4.2, 12)]
for k, (one, two, tw, R, h) in enumerate(SWEET):
    big = k % 2 == 0; c, s = np.cos(k * np.pi / 4), np.sin(k * np.pi / 4); x, z = round(cx + (15 if big else 12.6 * 1.05) * c), round(cz + (15 if big else 12.6 * 1.05) * s)
    a.cyl(x, F + 7, z, R - 0.4, F + 8 + h, RB); a.cyl(x, F + 9 + h, z, R + 0.3, F + 9 + h, WH); a.cyl(x, F + 12, z, R, F + 12, WH, inner=R - 1)
    for q in ((1, 0), (-1, 0), (0, 1), (0, -1)): a.box(round(x + q[0] * (R - 0.6)), F + 14, round(z + q[1] * (R - 0.6)), round(x + q[0] * (R - 0.6)), F + 5 + h, round(z + q[1] * (R - 0.6)), "glass")
    onion(x, F + 10 + h, z, R, one, two, tw)
a.cyl(cx, F + 8, cz, 5, F + 23, "air"); a.spiral(cx, cz, F - 1, F + 7, "dark_beam", 1, "gold_block", floors=(F + 7,)); [a.box(cx + q[0] * 4, F + 12, cz + q[1] * 4, cx + q[0] * 4, F + 12, cz + q[1] * 4, "lantern") for q in ((1, 1), (-1, -1))]
for q in ((-11, -11), (11, -11), (-11, 11), (11, 11)): a.box(cx + q[0], F + 5, cz + q[1], cx + q[0], F + 5, cz + q[1], "lantern")

# ---- the shop: three floors of galleries under a glass vault
x0, x1, z0, z1 = 208, 242, 104, 192
a.box(x0, S, z0, x1, S + 19, z1, "limestone_bricks"); a.windows(x0, S + 3, z0, x1, S + 17, z1, "office_window", 2, 4, 2, 2, "office_window_lit", 0.15, 3); a.walls(x0 - 1, S + 19, z0 - 1, x1 + 1, S + 19, z1 + 1, "limestone"); a.box(x0 + 2, S + 1, z0 + 2, x1 - 2, S + 18, z1 - 2, "air"); a.box(x0 + 1, S, z0 + 1, x1 - 1, S, z1 - 1, "polished_marble")
m = (x0 + x1) // 2
for f in (1, 2): a.box(x0 + 2, S + f * 6, z0 + 2, x1 - 2, S + f * 6, z1 - 2, "polished_marble"); a.box(m - 5, S + f * 6, z0 + 6, m + 5, S + f * 6, z1 - 6, "air"); a.walls(m - 6, S + f * 6 + 1, z0 + 5, m + 6, S + f * 6 + 1, z1 - 5, "black_iron")
for f in (1, 2): [a.box(m - 5, S + f * 6, z, m + 5, S + f * 6, z + 2, "polished_marble") for z in (z0 + 22, z0 + 44, z0 + 66)]; [(a.box(q, S + f * 6 + 1, z, q, S + f * 6 + 1, z + 2, "air"), a.box(m - 5, S + f * 6 + 1, z - 1, m + 5, S + f * 6 + 1, z - 1, "black_iron"), a.box(m - 5, S + f * 6 + 1, z + 3, m + 5, S + f * 6 + 1, z + 3, "black_iron")) for z in (z0 + 22, z0 + 44, z0 + 66) for q in (m - 6, m + 6)]
for f in range(3):
    for z in range(z0 + 8, z1 - 4, 8):
        for s in (-1, 1): a.box(m + s * 9, S + f * 6 + 1, z, m + s * 14, S + f * 6 + 5, z, "limestone"); (a.box(m + s * 12, S + f * 6 + 1, z + 3, m + s * 13, S + f * 6 + 1, z + 5, ("red_wool", "blue_wool", "spruce_planks", "gold_awning", "lilac_wool")[(z + f) % 5]) if r.random() < 0.7 else None)
        if f < 2: a.box(m - 11, S + f * 6 + 5, z + 4, m - 11, S + f * 6 + 5, z + 4, "lantern")
for x in range(m - 7, m + 8): h = round(np.sqrt(max(0, 49 - (x - m) ** 2)) * 0.8); a.box(x, S + 18, z0 + 4, x, S + 18, z1 - 4, "air"); a.box(x, S + 19, z0 + 4, x, S + 19 + h, z1 - 4, "glass"); a.box(x, S + 18, z0 + 4, x, S + 18 + h, z1 - 4, "air"); [a.box(x, S + 19 + h, z, x, S + 19 + h, z, "white_steel") for z in range(z0 + 4, z1 - 3, 6)]
for w, z in ((x0, 148), (x1, 148)): a.box(w - 2, S + 1, z - 3, w + 2, S + 5, z + 3, "air")
a.box(x0, S + 1, 144, x0, S + 6, 152, "limestone") ; a.box(x0, S + 1, 146, x0 + 2, S + 5, 150, "air")
for f in (0, 1): a.flight(m - 13, S + 1 + f * 6, z0 + 3 + f * 0, 1, 0, 6, "polished_marble", 0, 1, S + 1 + f * 6) if f == 0 else a.flight(m + 13, S + 7, z0 + 3, -1, 0, 6, "polished_marble", 0, 1, S + 7)
a.box(m - 13, S + 7, z0 + 3, m - 8, S + 10, z0 + 3, "air"); a.box(m - 12, S + 6, z0 + 3, m - 9, S + 6, z0 + 3, "air"); a.box(m + 8, S + 12, z0 + 3, m + 12, S + 12, z0 + 3, "air"); a.box(m + 8, S + 13, z0 + 3, m + 13, S + 16, z0 + 3, "air")
fountain(a, m, S + 1, 148, 4, "polished_granite"); g.take(x0, z0, 36, 90, 3)

# ---- the station below: arches, mosaics, chandeliers, one train
Y = S - 22; sx0, sx1, sz = 216, 312, 92
a.box(sx0 - 2, Y - 2, sz - 14, sx1 + 2, Y + 12, sz + 14, "stone")
for z, w in ((sz, 5), (sz - 9, 3), (sz + 9, 3)):
    for dz in range(-w, w + 1): h = 6 + round(np.sqrt(max(0, w * w - dz * dz)) * 0.8); a.box(sx0, Y + 1, z + dz, sx1, Y + h, z + dz, "air"); a.box(sx0, Y + h + 1, z + dz, sx1, Y + h + 1, z + dz, "plaster_cream")
a.box(sx0, Y, sz - 5, sx1, Y, sz + 5, "polished_granite")
for x in range(sx0, sx1 + 1):
    if x % 4 == 0: a.box(x, Y, sz - 5, x, Y, sz + 5, "polished_marble")
for s in (-1, 1):
    a.box(sx0, Y - 1, sz + s * 9 - 3, sx1, Y, sz + s * 9 + 3, "air"); a.box(sx0, Y - 2, sz + s * 9 - 3, sx1, Y - 2, sz + s * 9 + 3, "gravel"); [a.box(sx0, Y - 1, sz + s * 9 + q, sx1, Y - 1, sz + s * 9 + q, "rusty_steel") for q in (-1, 1)]
    a.box(sx0, Y, sz + s * 6, sx1, Y, sz + s * 7, "polished_granite"); a.box(sx0, Y - 1, sz + s * 6, sx1, Y - 1, sz + s * 7, "stone")
    for x in range(sx0, sx1 + 1): a.box(x, Y + 1, sz + s * 6, x, Y + 7, sz + s * 6, "marble" if x % 8 in (0, 1, 7) else "air"); (a.box(x, Y + 6, sz + s * 6, x, Y + 7, sz + s * 6, "gold_block" if x % 8 in (3, 5) else "polished_marble") if x % 8 not in (0, 1, 7) else None)
    for x in range(sx0, sx1, 1): a.box(x, Y + 4, sz + s * 13, x, Y + 6, sz + s * 13, ("blue_wool", "gold_block", "red_lacquer", "plaster_cream")[(x // 3 + (x // 12)) % 4])
for x in range(sx0 + 8, sx1 - 4, 12): a.box(x, Y + 9, sz, x, Y + 10, sz, "gold_block"); a.box(x - 1, Y + 8, sz - 1, x + 1, Y + 8, sz + 1, "gold_block"); a.box(x - 1, Y + 7, sz, x + 1, Y + 7, sz, "lamp"); a.box(x, Y + 7, sz - 1, x, Y + 7, sz + 1, "lamp")
for k in range(3):                 # the train on the far track
    q = sx0 + 6 + k * 20; z = sz + 9; a.box(q, Y, z - 2, q + 17, Y + 4, z + 2, "plaster_blue"); a.box(q, Y + 2, z - 2, q + 17, Y + 3, z + 2, "glass"); [a.box(u, Y + 2, z - 2, u, Y + 3, z + 2, "plaster_blue") for u in range(q, q + 18, 4)]; a.box(q + 1, Y + 1, z - 1, q + 16, Y + 3, z + 1, "air"); [a.box(u, Y + 1, z - 2, u + 1, Y + 3, z - 2, "air") for u in (q + 5, q + 12)]
ex, ez = 230, 92                     # the entrance: a round temple of a pavilion
a.cyl(ex, S, ez, 9, S, "polished_granite"); a.cyl(ex, S + 1, ez, 8.5, S + 9, "limestone_bricks", inner=6.5); a.cyl(ex, S + 1, ez, 6.5, S + 9, "air"); a.dome(ex, S + 10, ez, 8, "green_copper", 6, 1.6); a.cyl(ex, S + 10, ez, 9, S + 10, "limestone", inner=6.5); a.box(ex - 1, S + 1, ez - 9, ex + 1, S + 5, ez - 6, "air"); a.box(ex, S + 16, ez, ex, S + 18, ez, "girder_red"); a.box(ex - 1, S + 18, ez, ex + 1, S + 18, ez, "girder_red")
a.cyl(ex, Y + 1, ez, 4, S, "limestone_bricks"); a.cyl(ex, Y + 1, ez, 3, S, "air"); a.spiral(ex, ez, Y, S, "polished_granite", 2, "limestone", floors=(S,)); a.box(ex + 3, Y + 1, ez - 1, ex + 5, Y + 4, ez + 1, "air"); a.box(ex - 5, Y + 1, ez - 1, ex - 3, Y + 4, ez + 1, "air"); [a.box(ex + 3, y, ez, ex + 3, y, ez, "lantern") for y in range(Y + 8, S - 2, 6)]
g.take(ex - 10, ez - 12, 21, 24)

# ---- the stone giant
tx, tz = 280, 238
def tier(w, y0, y1, d=None):
    d = d or w; a.box(tx - w, y0, tz - d, tx + w, y1, tz + d, "sandstone_bricks"); a.windows(tx - w, y0 + 2, tz - d, tx + w, y1 - 1, tz + d, "office_window", 1, 3, 1, 1, "office_window_lit", 0.06, y0); a.walls(tx - w - 1, y1, tz - d - 1, tx + w + 1, y1, tz + d + 1, "limestone")
    for q in ((-w, -d), (w, -d), (-w, d), (w, d)): a.box(tx + q[0], y1 + 1, tz + q[1], tx + q[0], y1 + 5, tz + q[1], "limestone"); a.box(tx + q[0], y1 + 6, tz + q[1], tx + q[0], y1 + 7, tz + q[1], "gold_block")
tier(20, S + 1, S + 26, 13); tier(13, S + 1, S + 34, 20); tier(12, S + 26, S + 58); tier(9, S + 58, S + 80); tier(6, S + 80, S + 94); a.cyl(tx, S + 95, tz, 5, S + 102, "limestone"); a.cone(tx, S + 103, tz, 4.5, S + 122, "gold_block", 0.4); star(tx, S + 122, tz)
a.box(tx - 11, S + 1, tz - 18, tx + 11, S + 9, tz + 18, "air"); a.box(tx - 3, S + 1, tz - 21, tx + 3, S + 8, tz - 18, "air"); a.box(tx - 11, S, tz - 18, tx + 11, S, tz + 18, "polished_granite"); [a.cyl(tx + u, S + 1, tz + v, 1.2, S + 9, "marble") for u in (-7, 7) for v in range(-14, 15, 7)]; [a.box(tx + u, S + 9, tz, tx + u, S + 9, tz, "lamp") for u in (-3, 3)]
a.box(tx - 3, S + 1, tz - 3, tx + 3, S + 58, tz + 3, "sandstone_bricks"); a.box(tx - 2, S + 1, tz - 2, tx + 2, S + 61, tz + 2, "air"); a.spiral(tx, tz, S, S + 58, "polished_granite", 1, "limestone", floors=(S + 58,)); a.box(tx - 1, S + 1, tz - 3, tx + 1, S + 3, tz - 3, "air")
a.box(tx - 7, S + 59, tz - 7, tx + 7, S + 63, tz + 7, "air"); a.box(tx - 7, S + 58, tz - 7, tx + 7, S + 58, tz + 7, "polished_granite"); a.spiral(tx, tz, S, S + 58, "polished_granite", 1, "limestone", floors=(S + 58,)); a.box(tx - 1, S + 59, tz - 9, tx + 1, S + 61, tz - 8, "air"); a.walls(tx - 13, S + 59, tz - 13, tx + 13, S + 59, tz + 13, "limestone"); a.box(tx - 5, S + 62, tz, tx - 5, S + 62, tz, "lantern")
g.take(tx - 21, tz - 21, 43, 43, 2)

# ---- the rest of the city
def block(x, z, w, d, f, k):
    s = rng("mb", k); st = ("slab", "stone", "paris", "slab", "stone")[int(s.integers(0, 5))]; b = Building(p, w, d, int(s.integers(3, 6) if st != "slab" else s.integers(4, 11)), st, k, 1, float(s.choice([0.12, 0.25, 0.4])), 0.05); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete")
    q = np.s_[x:x + w, S + 1:S + 60, z:z + d]; q2 = a.v[q]; q2[q2 == V("old_concrete")] = V(("old_concrete", "plaster_cream", "plaster_ochre", "limestone_bricks", "plaster_rose", "red_brick_old")[int(s.integers(0, 6))])
n = g.lots(5000, 44, (14, 30), (12, 24), block)
print("   ", n, "blocks")
for k in range(170):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 9, z - 2:z + 3] > 1).any() or not (a.v[x, S, z] == V("grass_block")): continue
    if k % 3 == 0: a.pine(x, S + 1, z, int(r.integers(11, 20)), "spruce_log", "spruce_leaves")
    else: a.tree(x, S + 1, z, 0.7 + r.random() * 0.6, "birch_log", "birch_leaves", k)
street_things(a, S, g.road, g.walk & (a.v[:, S + 1] < 2), 5, 30, 34, 20)
for z in range(100, 226, 14): a.lamp(157, S + 1, z, 5); a.lamp(199, S + 1, z, 5)
a.swap("cobblestone", "mossy_cobblestone", 0.25, 6, 3); a.swap("asphalt", "grass_block", 0.10, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); a.swap("green_copper", "copper_block", 0.05, 4, 7); up = np.s_[:, S + 1:, :]; a.vines(0.004, 5, 8, (slice(0, W), slice(S + 1, H), slice(0, D))); a.grow(0.015, 6, (slice(0, W), slice(S, H), slice(0, D)))
a.spiral(ex, ez, Y, S, "polished_granite", 2, "limestone", floors=(S,)); a.spiral(tx, tz, S, S + 58, "polished_granite", 1, "limestone", floors=(S + 58,)); a.spiral(100, 104, S, S + 30, "oak_planks", 2, "dark_beam", floors=(S + 30,)); a.spiral(cx, cz, F - 1, F + 7, "dark_beam", 1, "gold_block", floors=(F + 7,)); a.spiral(gx - 2, gz - 4, S + 10, S + 30, "stone_bricks", 1, RB, floors=(S + 30,))

p.chest(a, tx + 6, S + 59, tz + 6, "city", "vault"); p.chest(a, cx + 4, F + 8, cz, "ancient", "chest"); p.chest(a, sx1 - 2, Y + 1, sz, "city", "chest"); p.chest(a, 73, S + 1, 105, "ancient", "chest"); p.chest(a, x1 - 5, S + 13, z1 - 5, "city", "crate"); p.chest(a, 50, S + 1, 217, "ancient", "crate")
p.pad(165, 45, y=110, at=(0, 0))
