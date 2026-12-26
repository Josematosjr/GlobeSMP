"""The launch complex on the cape: one rocket still on its pad, one that never got off the ground, the great assembly
hall with a booster inside, the crawler on its gravel road, a control centre, tanks and a dish."""
from city import *
from town import solar

p = Place("earth_cape_launch_complex", "Cape Launch Complex", "earth", lat=28.573, lon=-80.649, shift=(-120, 50), r=228, kind="science", loot="science", lights=30,
          text="T minus nine minutes, and holding.")
W, D, H, G = 430, 270, 150, 12
a = p.piece("cape", W, H, D, sit="sea", y=-G, base="stone")
V = p.num
r = rng("cape")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
S = G + 3            # top layer of the flat ground; the pads of the land lie level with it
n1, n2_ = noise2(W, D, 26, "m"), noise2(W, D, 7, "m2")
for y in range(S + 1, H): a.v[:, y, :] = 0
def ground(m, name, y=S): a.v[:, y][m] = V(name)
def clear(x0, z0, x1, z1, y1=60): a.box(x0, S + 1, z0, x1, S + y1, z1, "air")


# ---- roads: the crawlerway is two bands of river gravel with grass between
def road(pts, half, name="asphalt", line=True):
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        dx, dz = x1 - x0, z1 - z0; L = max(1, math.hypot(dx, dz))
        t = ((X - x0) * dx + (Z - z0) * dz) / L; q = np.abs((X - x0) * dz - (Z - z0) * dx) / L
        m = (t > -half) & (t < L + half) & (q <= half)
        ground(m, name)
        if name == "gravel": ground(m & (q < 3.2), "grass_block"); ground(m & (q > half - 0.8), "coarse_dirt")
        elif line: ground(m & (q < 0.6) & (t % 8 < 4), "asphalt_line")
road([(96, 74), (150, 92), (206, 92), (300, 92)], 9, "gravel"); road([(206, 92), (268, 196), (318, 206)], 9, "gravel")
road([(20, 130), (206, 130), (206, 92)], 4); road([(120, 130), (120, 236), (250, 236)], 4); road([(60, 130), (60, 60)], 4)
# ---- assembly hall
hx, hz, hw, hd, hh = 34, 24, 62, 54, 78
clear(hx - 2, hz - 2, hx + hw + 2, hz + hd + 2, 100)
a.box(hx - 3, S, hz - 3, hx + hw + 3, S, hz + hd + 3, "old_concrete")
a.room(hx, S + 1, hz, hx + hw, S + hh, hz + hd, "white_steel", "old_concrete", "old_steel")
for x in range(hx, hx + hw + 1, 8):
    for z in (hz, hz + hd): a.box(x, S + 1, z, x, S + hh, z, "old_concrete")
for z in range(hz, hz + hd + 1, 9):
    for x in (hx, hx + hw): a.box(x, S + 1, z, x, S + hh, z, "old_concrete")
a.walls(hx, S + 40, hz, hx + hw, S + 42, hz + hd, "old_steel"); a.walls(hx - 1, S + hh, hz - 1, hx + hw + 1, S + hh + 1, hz + hd + 1, "old_steel")
for zz in (hz + 14, hz + 40):  # two doors, one stuck half open, in the east wall
    for y in range(S + 1, S + 66):
        o = 8 if y < S + 34 else 5
        a.box(hx + hw, y, zz - o, hx + hw, y, zz + o, "air" if (zz < hz + 20 or y < S + 22) else "old_steel")
        if y % 7 == 0 and zz > hz + 20 and y > S + 22: a.box(hx + hw, y, zz - o, hx + hw, y, zz + o, "white_steel")
a.box(hx + 8, S + 50, hz + hd + 1, hx + 26, S + 64, hz + hd + 1, "container_blue")  # painted sign: a ringed planet
for u in range(-6, 7):
    for v in range(-6, 7):
        if u * u + v * v < 26: a.box(hx + 17 + u, S + 57 + v, hz + hd + 1, hx + 17 + u, S + 57 + v, hz + hd + 1, "white_steel")
for u in range(-8, 9): a.box(hx + 17 + u, S + 57 + u // 3, hz + hd + 1, hx + 17 + u, S + 57 + u // 3, hz + hd + 1, "container_red")
for y in (S + 18, S + 36, S + 54):  # galleries
    a.box(hx + 1, y, hz + 1, hx + 9, y, hz + hd - 1, "metal_grate"); a.box(hx + 9, y + 1, hz + 1, hx + 9, y + 1, hz + hd - 1, "container_yellow")
    a.box(hx + 1, y, hz + 26, hx + hw - 12, y, hz + 28, "metal_grate")
for y in range(S + 1, S + 55):  # stair in the corner
    q = [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (4, 1), (4, 2), (4, 3), (4, 4), (3, 4), (2, 4), (1, 4), (0, 4), (0, 3), (0, 2), (0, 1)]
    if y in (S + 18, S + 36, S + 54): a.box(hx + 2, y, hz + 4, hx + 6, y, hz + 8, "air")
    for j in range(2): e = q[(y + j) % 16]; a.box(hx + 2 + e[0], y, hz + 4 + e[1], hx + 2 + e[0], y, hz + 4 + e[1], "old_steel")
    a.box(hx + 4, y, hz + 6, hx + 4, y, hz + 6, "girder_steel")
a.box(hx + 4, S + 70, hz + 2, hx + 8, S + 72, hz + hd - 2, "container_yellow"); a.box(hx + 1, S + 73, hz + 12, hx + hw - 1, S + 74, hz + 15, "container_yellow")


def rocket(x, y, z, core=5, tall=70, col="painted_white", boosters=True, nose=True, orange=True):
    white, tank = "white_steel", "orange_claystone" if orange else "white_steel"
    a.cyl(x, y, z, core, y + tall, tank); 
    for k in (int(tall * 0.62), int(tall * 0.3)): a.cyl(x, y + k, z, core + 0.3, y + k + 1, "old_steel")
    a.cyl(x, y + int(tall * 0.7), z, core, y + tall, white); a.cyl(x, y + int(tall * 0.8), z, core + 0.2, y + int(tall * 0.8) + 2, "container_red")
    if nose:
        a.cone(x, y + tall + 1, z, core, y + tall + 12, white, 1.6); a.cyl(x, y + tall + 13, z, 1, y + tall + 18, "old_steel"); a.box(x, y + tall + 19, z, x, y + tall + 22, z, "girder_steel")
        a.box(x - 1, y + tall + 5, z + 3, x + 1, y + tall + 6, z + 5, "tower_glass")
    if boosters:
        for s in (-1, 1):
            bz = z + s * (core + 3); a.cyl(x, y - 1, bz, 2.6, y + int(tall * 0.66), white); a.cone(x, y + int(tall * 0.66) + 1, bz, 2.6, y + int(tall * 0.66) + 6, "container_red", 0.3)
            for k in (12, 30): a.cyl(x, y + k, bz, 2.8, y + k, "old_steel")
            a.cone(x, y - 4, bz, 3.0, y - 2, "black_iron", 2)
    for q in ((2, 2), (-2, 2), (2, -2), (-2, -2)): a.cone(x + q[0], y - 4, z + q[1], 1.8, y - 1, "black_iron", 1.0)


def launch_pad(x, z, whole):
    clear(x - 34, z - 34, x + 34, z + 34, 130)
    d = np.maximum(np.abs(X - x), np.abs(Z - z))
    for k in range(9): ground(d <= 32 - k * 1.5, "old_concrete", S + k)          # sloped mound
    top = S + 8
    a.box(x - 5, S - 6, z - 34, x + 5, top, z + 34, "air"); a.box(x - 6, S - 7, z - 34, x + 6, S - 7, z + 34, "hexstone" if "hexstone" in colors() else "stone")  # flame trench
    for e in (-6, 6): a.box(x + e, S - 6, z - 34, x + e, top, z + 34, "brick_block")
    for k in range(12): a.box(x - 5, S - 6 + k, z - 1 - (11 - k) // 2, x + 5, S - 6 + k, z + 1 + (11 - k) // 2, "black_iron")
    for k in range(1, 8): 
        for e in (-1, 1): a.box(x - 5, S - 7 + k, min(z + e * (27 + k), z + e * 34), x + 5, S - 7 + k, max(z + e * (27 + k), z + e * 34), "old_concrete")
    P = top + 1
    a.box(x - 13, P, z - 12, x + 13, P + 3, z + 12, "old_steel"); a.walls(x - 13, P + 3, z - 12, x + 13, P + 3, z + 12, "hazard_stripe"); a.box(x - 4, P, z - 11, x + 4, P + 3, z + 11, "air")
    for q in ((-4, 0), (4, 0)): a.box(x + q[0] - 1, P + 3, z - 11, x + q[0] + 1, P + 3, z + 11, "old_steel")
    for k in range(4): a.box(x + 14 + k, P + 3 - k, z - 2, x + 14 + k, P + 3 - k, z + 2, "metal_grate")
    for k in range(9): a.box(x + 17 + k, top - k, z - 4, x + 17 + k * 2, top - k, z + 4, "old_concrete")
    # service tower on the west side
    tx = x - 17
    th = 92 if whole else 46
    a.box(tx - 5, top, z - 5, tx + 5, P, z + 5, "old_concrete")
    for y in range(P, P + th):
        for e in ((-4, -4), (4, -4), (-4, 4), (4, 4)): a.box(tx + e[0], y, z + e[1], tx + e[0], y, z + e[1], "container_red")
        if (y - P) % 8 == 7: a.box(tx - 4, y, z - 4, tx + 4, y, z + 4, "metal_grate"); a.walls(tx - 4, y, z - 4, tx + 4, y, z + 4, "container_red")
        else: a.walls(tx - 4, y, z - 4, tx + 4, y, z + 4, "girder_red"); a.box(tx - 3, y, z - 3, tx + 3, y, z + 3, "air")
        for e in ((-4, -4), (4, -4), (-4, 4), (4, 4)): a.box(tx + e[0], y, z + e[1], tx + e[0], y, z + e[1], "container_red")
    a.box(tx - 4, P, z - 1, tx - 4, P + 3, z + 1, "air"); a.box(tx + 4, P, z - 1, tx + 4, P + 3, z + 1, "air"); a.box(tx - 6, top, z - 1, tx - 5, P - 1, z + 1, "old_concrete")
    ring = [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (4, 1), (4, 2), (4, 3), (4, 4), (3, 4), (2, 4), (1, 4), (0, 4), (0, 3), (0, 2), (0, 1)]
    for y in range(P, P + th - 1):
        if (y - P) % 8 == 7: a.box(tx - 2, y, z - 2, tx + 2, y, z + 2, "air")
        for j in range(2): e = ring[(y + j) % 16]; a.box(tx - 2 + e[0], y, z - 2 + e[1], tx - 2 + e[0], y, z - 2 + e[1], "old_steel")
    return P + 4, tx, top, th


# ---- pad A: ready since for ever
y, tx, top, th = launch_pad(330, 92, True)
rocket(330, y + 4, 92, 5, 66)
a.box(326, y - 1, 82, 334, y + 3, 102, "air"); rocket(330, y + 4, 92, 5, 66)
for q in ((-4, -4), (4, -4), (-4, 4), (4, 4)): a.box(330 + q[0], y - 1, 92 + q[1], 330 + q[0], y + 5, 92 + q[1], "old_steel")
lv = [top + 1 + 8 * k + 7 for k in range(11)]
arm = min(lv, key=lambda v: abs(v - (y + 4 + 66 + 3)))
for q, l in ((arm, 330 - 5 - tx - 4), (lv[4], 330 - 5 - tx - 4), (lv[2], 330 - 6 - tx - 5)):  # swing arms, the top one leads to the capsule
    a.box(tx + 4, q, 91, tx + 4 + l, q, 93, "metal_grate"); a.box(tx + 4, q + 1, 90, tx + 4 + l, q + 1, 90, "girder_red"); a.box(tx + 4, q + 1, 94, tx + 4 + l, q + 1, 94, "girder_red"); a.box(tx + 4, q, 90, tx + 4 + l, q, 90, "container_red"); a.box(tx + 4, q, 94, tx + 4 + l, q, 94, "container_red"); a.box(tx + 4, q + 1, 91, tx + 4, q + 3, 93, "air")
cy = arm
a.cyl(330, cy, 92, 3, cy, "old_steel"); a.cyl(330, cy + 1, 92, 2.6, cy + 3, "air"); a.box(324, cy + 1, 91, 328, cy + 3, 93, "air"); a.box(324, cy, 91, 327, cy, 93, "metal_grate"); a.box(332, cy + 1, 92, 332, cy + 2, 92, "energy_block")
p.chest(a, 330, cy + 1, 94, "science", "vault")
a.box(tx, top + 1 + th, 92, tx, top + 1 + th + 12, 92, "girder_steel"); a.box(tx, top + th + 14, 92, tx, top + th + 14, 92, "lamp"); a.box(tx - 1, top + th, 92, tx + 9, top + th + 1, 92, "container_yellow")
for q in ((-29, -29), (29, -29), (29, 29)):  # lightning masts
    a.box(330 + q[0] - 1, S + 1, 92 + q[1] - 1, 330 + q[0] + 1, S + 70, 92 + q[1] + 1, "girder_steel"); a.box(330 + q[0], S + 71, 92 + q[1], 330 + q[0], S + 100, 92 + q[1], "white_steel"); a.box(330 + q[0], S + 101, 92 + q[1], 330 + q[0], S + 101, 92 + q[1], "lamp")
# ---- pad B: it fell over
y, tx2, top2, _ = launch_pad(340, 212, False)
for k in range(86):  # the rocket on its side, snapped in two
    t = k / 86
    if 36 < k < 41: continue
    x = 352 + (k - 30) * 0.42 if k < 38 else 356 + (k - 40) * 0.72
    z = 196 - (k - 10) * 0.9 if k < 38 else 170 - (k - 40) * 0.62
    rr = 5 if k < 74 else max(0.8, 5 - (k - 74) * 0.4)
    yy = S + 5 + (3 if k < 38 else 0) - (0 if k > 40 else max(0, k - 20) * 0.12)
    s, SX, SY, SZ = a.near(x, yy, z, rr + 1)
    q = (SX - x) ** 2 + (SY - yy) ** 2 + (SZ - z) ** 2
    torn = (SX * 7 + SY * 3 + SZ * 5) % 9 == 0
    a.v[s][(q <= rr * rr) & (SY > S)] = V("orange_claystone" if k < 52 else ("container_red" if 60 < k < 64 else "white_steel"))
    if k < 74:
        s, SX, SY, SZ = a.near(x, yy, z, rr); q = (SX - x) ** 2 + (SY - yy) ** 2 + (SZ - z) ** 2; a.v[s][(q <= (rr - 1.4) ** 2) & (SY > S)] = 1
scorch = (np.sqrt((X - 356) ** 2 + (Z - 176) ** 2) + n2_ * 14) < 34
m = scorch & np.isin(a.v[:, S], [0, V("grass_block"), V("old_concrete")]) & (n2_ > 0.4)
ground(m, "black_iron"); a.rubble(["old_steel", "white_steel", "rusty_steel", "old_concrete"], 0.16, S + 1, 9, (328, 150, 392, 190), 3)
a.box(356, S + 1, 171, 359, S + 3, 173, "air"); a.box(356, S, 171, 359, S, 173, "black_iron")
p.chest(a, 357, S + 1, 172, "science", "crate")
# ---- the crawler, half way to the pad
mx, mz = 232, 92
for q in ((-13, -8), (9, -8), (-13, 5), (9, 5)): a.box(mx + q[0], S + 1, mz + q[1], mx + q[0] + 7, S + 3, mz + q[1] + 3, "black_iron"); a.box(mx + q[0] + 1, S + 4, mz + q[1], mx + q[0] + 6, S + 4, mz + q[1] + 3, "old_steel")
a.box(mx - 13, S + 5, mz - 10, mx + 16, S + 7, mz + 10, "old_steel"); a.walls(mx - 13, S + 8, mz - 10, mx + 16, S + 8, mz + 10, "hazard_stripe")
a.room(mx + 12, S + 5, mz - 14, mx + 16, S + 8, mz - 11, "container_yellow", "old_steel", "container_yellow"); a.box(mx + 16, S + 6, mz - 13, mx + 16, S + 7, mz - 12, "office_window")
for k in range(7): a.box(mx - 14 - k, S + 7 - k - 0, mz - 1, mx - 14 - k, S + 7 - k, mz + 1, "metal_grate")
for k in range(3): a.box(mx - 4 + k * 5, S + 8, mz - 4, mx - 2 + k * 5, S + 9, mz + 4, "container_blue")
p.chest(a, mx, S + 8, mz + 7, "industrial", "crate")
# ---- launch control: long and low, with a wall of tilted glass facing the pads
cx0, cz0 = 118, 40
clear(cx0 - 2, cz0 - 2, cx0 + 48, cz0 + 26, 40)
a.room(cx0, S + 1, cz0, cx0 + 44, S + 6, cz0 + 20, "old_concrete", "pavement", "old_concrete")
a.room(cx0 + 2, S + 7, cz0 + 2, cx0 + 42, S + 14, cz0 + 18, "white_steel", "old_steel", "old_concrete")
for k in range(8): a.box(cx0 + 42 + k // 3, S + 7 + k, cz0 + 3, cx0 + 42 + k // 3, S + 7 + k, cz0 + 17, "tower_glass" if k not in (0, 7) else "white_steel")
a.box(cx0 + 42, S + 8, cz0 + 4, cx0 + 42, S + 13, cz0 + 16, "tower_glass")
for row in range(4):  # rows of desks with screens, stepping up
    x = cx0 + 34 - row * 6; a.box(x, S + 7, cz0 + 4, x + 5, S + 7, cz0 + 16, "old_steel") if row else None
    for z in range(cz0 + 4, cz0 + 17, 2): a.box(x + 1, S + 8, z, x + 1, S + 8, z, "white_steel"); a.box(x + 2, S + 8, z, x + 2, S + 9, z, "energy_block" if r.random() < 0.55 else "tower_glass")
for z in range(cz0 + 3, cz0 + 18, 3): a.box(cx0 + 2, S + 9, z, cx0 + 2, S + 11, z + 1, "energy_block")
a.windows(cx0, S + 2, cz0, cx0 + 44, S + 4, cz0 + 20, "office_window", 3, 2, 2, 3); a.box(cx0 + 20, S + 2, cz0 + 20, cx0 + 23, S + 4, cz0 + 20, "air"); a.box(cx0 + 19, S + 1, cz0 + 21, cx0 + 24, S + 1, cz0 + 21, "old_concrete"); a.box(cx0 + 19, S, cz0 + 22, cx0 + 24, S, cz0 + 23, "old_concrete")
for k in range(7): a.box(cx0 + 4 + k, S + 1 + k, cz0 + 16, cx0 + 4 + k, S + 1 + k, cz0 + 18, "old_concrete"); a.box(cx0 + 4 + k, S + 2 + k, cz0 + 16, cx0 + 4 + k, S + 4 + k, cz0 + 17, "air")
a.box(cx0 + 5, S + 6, cz0 + 16, cx0 + 10, S + 7, cz0 + 17, "air"); 
for k in range(7): a.box(cx0 + 4 + k, S + 1 + k, cz0 + 16, cx0 + 4 + k, S + 1 + k, cz0 + 17, "old_concrete")
for k in range(5): a.box(cx0 + 8 + k * 7, S + 15, cz0 + 10, cx0 + 8 + k * 7, S + 15 + (k * 5) % 7 + 2, cz0 + 10, "white_steel")
p.chest(a, cx0 + 6, S + 8, cz0 + 5, "science", "chest")
# ---- tanks, dish, water tower, hangar
for k, (x, z) in enumerate(((286, 40), (306, 34), (326, 36))):
    clear(x - 9, z - 9, x + 9, z + 9, 30); s, SX, SY, SZ = a.near(x, S + 10, z, 9); q = np.sqrt((SX - x) ** 2 + (SY - S - 10) ** 2 + (SZ - z) ** 2)
    a.v[s][(q <= 7.6)] = V("white_steel"); a.v[s][(q <= 7.8) & (SY == S + 10)] = V(["container_blue", "container_red", "container_blue"][k])
    for b in range(6): a.box(int(round(x + math.cos(b * 1.047) * 6)), S + 1, int(round(z + math.sin(b * 1.047) * 6)), int(round(x + math.cos(b * 1.047) * 6)), S + 8, int(round(z + math.sin(b * 1.047) * 6)), "old_steel")
    a.box(x, S + 1, z + 9, x, S + 1, 58, "rusty_steel")
a.box(280, S + 1, 58, 330, S + 1, 58, "rusty_steel")
wx, wz = 266, 60
clear(wx - 8, wz - 8, wx + 8, wz + 8, 60); a.cyl(wx, S + 1, wz, 2, S + 32, "white_steel"); s, SX, SY, SZ = a.near(wx, S + 38, wz, 9); a.v[s][((SX - wx) / 8.2) ** 2 + ((SY - S - 38) / 6.5) ** 2 + ((SZ - wz) / 8.2) ** 2 <= 1] = V("white_steel"); a.cyl(wx, S + 37, wz, 8.4, S + 39, "container_blue")
dx, dz = 172, 196  # dish
clear(dx - 18, dz - 18, dx + 18, dz + 18, 50); a.cyl(dx, S, dz, 15, S, "old_concrete"); a.cyl(dx, S + 1, dz, 5, S + 10, "white_steel", inner=4); a.box(dx - 1, S + 1, dz + 3, dx + 1, S + 3, dz + 6, "air"); a.cyl(dx, S + 11, dz, 5, S + 12, "old_steel")
s, SX, SY, SZ = a.near(dx, S + 24, dz, 19)
nx, ny, nz = 0.55, 0.75, -0.37
u = (SX - dx) * nx + (SY - S - 16) * ny + (SZ - dz) * nz; rad2 = (SX - dx) ** 2 + (SY - S - 16) ** 2 + (SZ - dz) ** 2 - u ** 2
bowl = u - rad2 / 34.0
a.v[s][(rad2 < 14.5 ** 2) & (bowl > -0.2) & (bowl < 1.1)] = V("white_steel")
for k in range(16): a.box(int(round(dx + nx * k)), int(round(S + 16 + ny * k)), int(round(dz + nz * k)), int(round(dx + nx * k)), int(round(S + 16 + ny * k)), int(round(dz + nz * k)), "old_steel")
a.box(dx - 2, S + 12, dz - 2, dx + 2, S + 16, dz + 2, "old_steel")
gx, gz = 64, 170  # hangar with an arched roof and a training capsule
clear(gx - 2, gz - 2, gx + 46, gz + 34, 40)
for x in range(gx, gx + 44):
    for k in range(33):
        h = int(round(math.sqrt(max(0, 16.5 ** 2 - (k - 16) ** 2)) * 0.95))
        a.box(x, S + h, gz + k, x, S + h + (1 if h > 2 else 0), gz + k, "white_steel" if x % 8 else "rusty_steel")
        a.box(x, S, gz + k, x, S, gz + k, "old_concrete")
        if x in (gx, gx + 43) and h: a.box(x, S + 1, gz + k, x, S + h, gz + k, "white_steel" if x == gx else ("air" if 5 < k < 27 else "white_steel"))
a.cone(gx + 14, S + 1, gz + 16, 5, S + 8, "old_steel", 1.5); a.cone(gx + 14, S + 1, gz + 16, 4, S + 6, "air", 1); a.box(gx + 17, S + 1, gz + 15, gx + 20, S + 3, gz + 17, "air")
for k in range(3): a.box(gx + 26 + k * 5, S + 1, gz + 6, gx + 28 + k * 5, S + 2 + k % 2, gz + 9, ["container_blue", "crate", "container_green"][k])
p.chest(a, gx + 5, S + 1, gz + 22, "industrial", "crate")
for x in range(200, 252, 9):  # solar field
    for z in range(150, 180, 7): a.box(x, S + 1, z + 1, x, S + 1, z + 1, "old_steel"); solar(a, x - 3, S + 2, z, 7, 3)
for k in range(16): a.car(76 + (k % 8) * 5, S + 1, 138 + (k // 8) * 9, "z", ["white_steel", "container_blue", "rusty_steel", "container_red", "white_steel"][k * 7 % 5], k) if k % 3 else None
ground((X > 72) & (X < 118) & (Z > 134) & (Z < 154) & (a.v[:, S + 1] < 2), "asphalt")
# ---- time: weeds, rust, palms
use = a.v[:, S] > 1
for q in (("asphalt", "moss_block", 0.2, 6), ("old_concrete", "mossy_concrete", 0.22, 7)): a.swap(*q, 4, (slice(None), slice(S - 1, S + 12), slice(None)))
a.swap("white_steel", "rusty_steel", 0.06, 6, 5, (slice(0, 280), slice(S, S + 90), slice(None))); a.swap("container_red", "rusty_steel", 0.10, 7, 6, (slice(280, W), slice(S + 8, H), slice(None)))
a.vines(0.02, 3, 9, (slice(0, 280), slice(S + 1, S + 60), slice(None)))
a.grow(0.05, 5, (slice(0, W), slice(S + 1, S + 30), slice(None)))
for k in range(150):
    x, z = int(r.integers(6, W - 6)), int(r.integers(6, D - 6))
    if a.v[x - 3:x + 4, S:S + 12, z - 3:z + 4].max() > 1: continue
    if k % 3 == 0: a.palm(x, S + 1, z, int(r.integers(7, 12)), k)
    else: a.box(x, S + 1, z, x, S + 1, z, ["berry_bush", "tall_grass", "fern"][k % 3])
for x, z in ((110, 126), (150, 126), (190, 126), (56, 100), (116, 180), (150, 232), (220, 232)): a.lamp(x, S + 1, z, 6, "old_steel")
lawn = (a.v[:, S] == 0) & (np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + n1 * 40 + n2_ * 8 > 34)
a.v[:, S][lawn] = np.where(n2_ > 0.7, V("sand"), np.where(n1 > 0.62, V("coarse_dirt"), V("grass_block")))[lawn]
m = lawn & (a.v[:, S + 1] == 0) & (r.random((W, D)) < 0.13); a.v[:, S + 1][m] = np.where(r.random((W, D)) < 0.9, V("tall_grass"), V("wildflower"))[m]
for x in range(-150, 151, 100): p.pad(105, 45, y=99, at=(x, -10)); p.pad(95, 45, y=99, at=(x, 55))
