"""Shanghai: on one bank the old stone banks with their clocks and domes, a tea house on a crooked bridge and lanes of stone gates; on the other the towers,
one twisted, one with a hole in it, one like a pagoda of steel, and a string of pearls. The river has risen over the promenade."""
from town import *
from city import Building, Ground, street_things

p = Place("earth_shanghai", "Shanghai", "earth", lat=31.24, lon=121.49, shift=(20, 70), r=225, kind="city", loot="city", lights=40,
          text="The towers were built so the river could see itself. It still looks every evening.")
W, D, H, S = 372, 324, 168, 12
a = p.piece("city", W, H, D, sit="fixed", y=99 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "shanghai", edge=13)
X, Z, r = g.X, g.Z, rng("shanghai")
RX = lambda z: 176 + 30 * np.sin((z - 60) / 74.0)
river = np.abs(X - RX(Z)) < 24; prom = (np.abs(X - RX(Z)) < 33) & ~river; west = X < RX(Z)
pond = (np.hypot((X - 52) / 1.3, Z - 88) < 19 + (noise2(W, D, 12, "po") - 0.5) * 8); garden = (X > 20) & (X < 88) & (Z > 60) & (Z < 122)
circle = np.hypot(X - 268, Z - 128); road = (circle > 21) & (circle < 28)
road |= (np.abs(X - RX(Z) + 39) < 4) & west | (np.abs(X - RX(Z) - 38) < 3.4) & ~west | (np.abs(Z - 128) < 4) & (X > 214) & (circle > 21) | (np.abs(X - 268) < 4) & (circle > 21) | (np.abs(Z - 226) < 3.4) & (X > 206) | (np.abs(X - 326) < 3.4) | (np.abs(Z - 48) < 3.4) | (np.abs(Z - 134) < 3.4) & (X < 150) | (np.abs(Z - 210) < 3.4) & (X < 170) | (np.abs(Z - 276) < 3) | (np.abs(X - 98) < 3.4)
road &= ~river & ~prom & ~garden
g.streets(road, "asphalt", 3, "pavement"); g.lay(road & (np.abs(X - RX(Z) + 39) < 0.6) & (Z.astype(int) % 6 < 3), "asphalt_line")
g.taken |= river | prom | garden | (circle < 21)
for y in range(S - 6, S + 1): a.v[:, y][river & g.town] = V("water" if S - 6 < y <= S - 2 else "air" if y > S - 2 else "sand")
g.lay(prom, "polished_granite"); edge_ = river & ~(np.roll(river, 1, 0) & np.roll(river, -1, 0) & np.roll(river, 1, 1) & np.roll(river, -1, 1)); a.v[:, S - 2][edge_ & g.town] = V("limestone_bricks")
for y in range(S - 5, S - 1): a.v[:, y][edge_ & g.town] = V("limestone_bricks")
for z in range(24, D - 20, 26):                     # steps down into the water
    for s in (-1, 1):
        x = int(round(RX(z) + s * 23.2))
        for k in range(3): a.box(x - s, S - 5, z + k, x + s, S - 2 + k, z + k, "limestone_bricks") if g.town[x, z] else None; a.box(x - s, S - 1 + k, z + k, x, S + 2, z + k, "air") if g.town[x, z] and k < 2 else None
rail = prom & (np.abs(np.abs(X - RX(Z)) - 25) < 0.6) & (Z.astype(int) % 26 > 5); a.v[:, S + 1][rail & g.town] = V("limestone_bricks")
[a.lamp(int(RX(z) + s * 29), S + 1, z, 5, "black_iron") for z in range(20, D - 16, 13) for s in (-1, 1) if g.town[int(RX(z) + s * 29), z]]

# ---- the pearls
px, pz = 268, 128
g.lay(circle < 21, "grass_block"); a.cyl(px, S, pz, 17, S, "polished_granite")
for k in range(3): t = np.radians(90 + 120 * k); x, z = round(px + 7 * np.cos(t)), round(pz + 7 * np.sin(t)); a.cyl(x, S + 1, z, 2.6, S + 92, "limestone_bricks"); a.line((round(px + 18 * np.cos(t + 1.05)), S + 1, round(pz + 18 * np.sin(t + 1.05))), (round(px + 6 * np.cos(t + 1.05)), S + 26, round(pz + 6 * np.sin(t + 1.05))), "limestone_bricks", 1.8)
def pearl(y, R, glow):
    xx, yy, zz = np.arange(W)[:, None, None] - px, np.arange(H)[None, :, None] - y, np.arange(D)[None, None, :] - pz
    q = np.s_[px - R - 1:px + R + 2, max(0, y - R - 1):min(H, y + R + 2), pz - R - 1:pz + R + 2]; d = np.sqrt(xx[q[0]] ** 2 + yy[:, q[1]] ** 2 + zz[:, :, q[2]] ** 2); b = a.v[q]; tile = (np.floor(np.arctan2(zz[:, :, q[2]], xx[q[0]]) * 9 / np.pi).astype(int) + (yy[:, q[1]] // 3)) % 3
    shell = (d <= R + 0.3) & (d > R - 1); b[d <= R - 1] = 1; b[shell & (tile == 0)] = V("plaster_rose"); b[shell & (tile == 1)] = V("purple_glass"); b[shell & (tile == 2)] = V("crimson_polished"); f = np.broadcast_to(np.abs(yy[:, q[1]]) < 1, d.shape); b[(d <= R + 1) & (d > R - 1) & f] = V(glow); fl = np.broadcast_to(yy[:, q[1]] == -2, d.shape); b[(d <= R - 1) & fl] = V("polished_granite")
pearl(S + 34, 15, "station_violet"); pearl(S + 97, 11, "azure_lamp"); a.cyl(px, S + 108, pz, 2, S + 124, "limestone_bricks"); pearl(S + 124, 5, "lumite_lamp"); a.cone(px, S + 129, pz, 1.6, S + 154, "white_steel", 0.4); a.box(px, S + 154, pz, px, S + 154, pz, "lamp")
for y in (52, 62, 72): [a.dome(px, S + y, pz, 3.4, "plaster_rose", 3), a.dome(px, S + y - 1, pz, 3.4, "plaster_rose", 3, up=False)]
a.cyl(px, S + 1, pz, 4.4, S + 95, "tower_glass", inner=3); a.cyl(px, S + 1, pz, 3.2, S + 98, "air"); a.cyl(px, S + 32, pz, 4, S + 32, "polished_granite"); a.cyl(px, S + 95, pz, 4, S + 95, "polished_granite"); a.spiral(px, pz, S, S + 95, "metal_grate", 1, "white_steel", floors=(S + 32, S + 95)); a.box(px - 1, S + 1, pz + 3, px + 1, S + 4, pz + 6, "air")
for y in (33, 96):
    for w in (-1, 1): a.box(px - 1, S + y, min(pz + w * 3, pz + w * 5), px + 1, S + y + 3, max(pz + w * 3, pz + w * 5), "air"); a.box(min(px + w * 3, px + w * 5), S + y, pz - 1, max(px + w * 3, px + w * 5), S + y + 3, pz + 1, "air")
[a.box(px + q, S + 42, pz, px + q, S + 42, pz, "lamp") for q in (-8, 8)]; a.box(px + 7, S + 101, pz, px + 7, S + 101, pz, "lamp")

# ---- three giants
def twist(cx, cz, h):
    """A tower that turns a third of the way round as it climbs, with a notch running up it."""
    for y in range(h):
        t = y / h; R = 15 - 7 * t; q = np.s_[cx - 18:cx + 19, S + 1 + y, cz - 18:cz + 19]; xx, zz = np.arange(-18, 19)[:, None], np.arange(-18, 19)[None, :]; an = np.arctan2(zz, xx) - t * 2.3; rr = R * (1 + 0.10 * np.cos(3 * an)) - 2.6 * np.exp(-((np.mod(an + np.pi, 2 * np.pi) - np.pi) / 0.22) ** 2); d = np.hypot(xx, zz); b = a.v[q]; b[d <= rr] = V("dark_concrete" if y % 24 == 0 else "tower_glass"); edge = (d <= rr) & (d > rr - 1.2); b[edge & (np.floor(an * 6).astype(int) % 3 == 0)] = V("blue_glass" if y % 24 else "white_steel"); b[edge & (y % 12 == 0)] = V("white_steel")
        if y < 9 or y > h - 8: b[d <= rr - 1.4] = 1
    a.cyl(cx, S, cz, 14, S, "polished_granite"); a.cyl(cx, S + 1, cz, 3.6, S + h - 7, "dark_concrete"); a.cyl(cx, S + 1, cz, 2.6, S + h - 2, "air"); a.cyl(cx, S + h - 8, cz, 7, S + h - 8, "polished_granite", inner=2.6); a.spiral(cx, cz, S, S + h - 8, "metal_grate", 1, "white_steel", floors=(S + h - 8,)); a.box(cx - 1, S + 1, cz + 2, cx + 1, S + 3, cz + 4, "air"); a.box(cx - 2, S + 1, cz + 9, cx + 2, S + 5, cz + 17, "air"); a.cyl(cx, S + h + 1, cz, 4, S + h + 1, "white_steel", inner=2); [a.box(cx - 2, S + y, cz - 2, cx - 2, S + y, cz - 2, "lantern") for y in range(12, h - 9, 14)]
def opener(cx, cz, h):
    """A blade with a window cut through its top."""
    for y in range(h): t = y / h; u, v = 13 - round(3 * t), 13 - round(9 * t); a.box(cx - u, S + 1 + y, cz - v, cx + u, S + 1 + y, cz + v, "white_steel" if y % 14 == 0 else "tower_glass"); [a.box(cx + s * u, S + 1 + y, cz + e * v, cx + s * u, S + 1 + y, cz + e * v, "white_steel") for s in (-1, 1) for e in (-1, 1)]
    for k in range(17): w = 5 + k // 6; a.box(cx - w, S + h - 22 + k, cz - 13, cx + w, S + h - 22 + k, cz + 13, "air")
def steps(cx, cz, h):
    """A steel pagoda: every storey leans out a little, then steps back in."""
    y, w, n = 0, 12, 0
    while y < h - 14 and w > 3:
        k = max(6, 18 - n * 2)
        for j in range(k): o = 1 if j > k - 3 else 0; a.box(cx - w - o, S + 1 + y + j, cz - w + 2 - o, cx + w + o, S + 1 + y + j, cz + w - 2 + o, "metal_panel" if j == k - 1 else "tower_glass"); a.box(cx - w + 2 - o, S + 1 + y + j, cz - w - o, cx + w - 2 + o, S + 1 + y + j, cz + w + o, "metal_panel" if j == k - 1 else "tower_glass"); [a.box(cx + q, S + 1 + y + j, cz + e * (w + o), cx + q, S + 1 + y + j, cz + e * (w + o), "iron_block") or a.box(cx + e * (w + o), S + 1 + y + j, cz + q, cx + e * (w + o), S + 1 + y + j, cz + q, "iron_block") for q in range(-w + 3, w - 2, 3) for e in (-1, 1)]
        y += k; n += 1; w -= 1 if n % 2 else 0
    a.cone(cx, S + 1 + y, cz, w, S + h, "white_steel", 0.4)
TW, OP, ST = (300, 184), (346, 168), (300, 252)
twist(*TW, 150); opener(*OP, 122); steps(*ST, 108); [g.take(c[0] - 17, c[1] - 17, 35, 35, 0) for c in (TW, OP, ST)]

# ---- the old banks along the water
z = 26; bank = 0; doors = []
while z < D - 40:
    w = int(r.integers(17, 27)); xw = int(min(RX(z), RX(z + w)) - 47); d = int(r.integers(16, 21)); x0, x1 = xw - d, xw
    if g.town[x0, z] and g.town[x0, z + w] and not g.road[x0:x1, z:z + w].any() and not garden[x0:x1, z:z + w].any():
        h = int(r.integers(16, 27)); wall = ("limestone_bricks", "gothic_stone", "polished_granite", "worn_limestone", "sandstone_bricks")[bank % 5]; a.box(x0, S, z, x1, S + h, z + w - 1, wall); a.windows(x0, S + 7, z, x1, S + h - 3, z + w - 1, "office_window", 1 + bank % 2, 3, 2, 1, "office_window_lit", 0.08, bank); a.walls(x0 - 1, S + h, z - 1, x1 + 1, S + h, z + w, "limestone"); a.walls(x0 - 1, S + 6, z - 1, x1 + 1, S + 6, z + w, "limestone"); m = z + w // 2
        a.box(x0 + 1, S + 1, z + 1, x1 - 1, S + 5, z + w - 2, "air"); a.box(x0 + 1, S, z + 1, x1 - 1, S, z + w - 2, "polished_marble"); a.box(x1, S + 1, m - 1, x1, S + 4, m + 1, "air"); [a.box(x1 + 1, S + 1, m + q, x1 + 1, S + h - 4, m + q, "marble_pillar") for q in (-6, -3, 3, 6)] if bank % 3 != 1 else None; a.box(x0 + 5, S + 1, z + 3, x0 + 5, S + 2, z + w - 4, "dark_beam"); a.box(x1 - 6, S + 5, m, x1 - 6, S + 5, m, "lamp")
        if bank % 4 == 0: a.cyl(x1 - 8, S + h + 1, m, 6, S + h + 5, wall); a.dome(x1 - 8, S + h + 6, m, 6.4, "green_copper", 7, 1.4); a.box(x1 - 8, S + h + 12, m, x1 - 8, S + h + 15, m, "gold_block")
        elif bank % 4 == 1: a.box(x1 - 8, S + h + 1, m - 4, x1, S + h + 17, m + 4, wall); [a.box(x1 + 1, S + h + 11 + v, m + u, x1 + 1, S + h + 11 + v, m + u, "gold_block" if np.hypot(u, v) > 2.4 else "black_iron") for u in range(-3, 4) for v in range(-3, 4) if np.hypot(u, v) < 3.5]; a.hip(x1 - 8, S + h + 18, m - 4, x1, m + 4, "green_copper", 0, 2)
        elif bank % 4 == 2: a.hip(x1 - 13, S + h + 1, m - 6, x1 - 1, m + 6, "green_copper", 0, 2)
        else: a.gable(x0, S + h + 1, z, x1, z + w - 1, "roof_slate", wall, "z", 0, 1)
        doors.append((x0 + 2, S + 1, m)); g.take(x0, z, d + 1, w, 0); bank += 1
    z += w + 1

# ---- the tea house, the pond, the bridge with nine corners
g.lay(garden, "grass_block"); a.walls(20, S + 1, 60, 88, S + 4, 122, "plaster_white"); a.walls(20, S + 5, 60, 88, S + 5, 122, "roof_slate"); a.box(88, S + 1, 89, 88, S + 5, 93, "air"); a.box(52, S + 1, 122, 56, S + 5, 122, "air"); [a.box(89, S + y, q, 89, S + y, q, "red_lacquer") for y in (1, 2, 3) for q in (88, 94)]; pond &= garden & (X > 24) & (X < 82) & (Z > 64) & (Z < 118)
for y in range(S - 2, S + 1): a.v[:, y][pond] = V("water" if y < S else "air")
lip = pond & ~(np.roll(pond, 1, 0) & np.roll(pond, -1, 0) & np.roll(pond, 1, 1) & np.roll(pond, -1, 1)); a.v[:, S - 1][lip] = V("mossy_cobblestone")
pts = [(86, 91), (76, 91), (76, 84), (70, 84), (70, 93), (63, 93), (63, 88), (50, 88)]
for (x0, z0), (x1, z1) in zip(pts, pts[1:]): a.box(min(x0, x1) - 1, S, min(z0, z1) - 1, max(x0, x1) + 1, S, max(z0, z1) + 1, "red_lacquer")
lx = [(x, z) for (x0, z0), (x1, z1) in zip(pts, pts[1:]) for x in range(min(x0, x1) - 1, max(x0, x1) + 2) for z in range(min(z0, z1) - 1, max(z0, z1) + 2)]; deck = set(lx)
for x, z in deck: (a.box(x, S + 1, z, x, S + 1, z, "red_lacquer") if (x + z) % 2 == 0 and pond[x, z] and sum((x + u, z + v) in deck for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 4 and x > 56 else None)
a.box(38, S - 3, 80, 56, S, 97, "stone_bricks"); a.box(40, S + 1, 82, 54, S + 5, 95, "dark_beam"); a.box(41, S + 1, 83, 53, S + 5, 94, "air"); a.windows(40, S + 2, 82, 54, S + 4, 95, "timber_frame", 2, 3, 1, 9); a.box(54, S + 1, 87, 54, S + 3, 89, "air")
def eaves(x0, z0, x1, z1, y):
    a.hip(x0, y, z0, x1, z1, "roof_slate", 3, 1, 3); [a.box(q[0], y + 1 + k, q[1], q[0], y + 1 + k, q[1], "roof_slate") for q in ((x0 - 3, z0 - 3), (x1 + 3, z0 - 3), (x0 - 3, z1 + 3), (x1 + 3, z1 + 3)) for k in (0, 1)]; [a.box(q[0], y - 1, q[1], q[0], y - 1, q[1], "paper_lantern") for q in ((x0 - 3, z0 - 3), (x1 + 3, z0 - 3), (x0 - 3, z1 + 3), (x1 + 3, z1 + 3))]
eaves(40, 82, 54, 95, S + 6); a.box(43, S + 7, 85, 51, S + 12, 92, "dark_beam"); a.box(44, S + 7, 86, 50, S + 12, 91, "air"); a.windows(43, S + 9, 85, 51, S + 11, 92, "timber_frame", 2, 3, 1, 9); a.box(44, S + 6, 86, 50, S + 6, 91, "spruce_planks"); eaves(43, 85, 51, 92, S + 13); a.flight(42, S + 1, 84, 1, 0, 6, "spruce_planks", 0, 1, S + 1); a.box(43, S + 6, 84, 48, S + 11, 84, "air"); a.box(47, S + 7, 84, 49, S + 9, 86, "air"); a.box(47, S + 6, 85, 49, S + 6, 86, "spruce_planks"); a.box(47, S + 12, 89, 47, S + 12, 89, "paper_lantern")
[a.box(q, S + 1, z, q, S + 1, z, "dark_beam") for q in (45, 49) for z in (90, 92)]
for k in range(26):
    x, z = int(r.integers(23, 86)), int(r.integers(63, 120))
    if pond[x, z] or (x, z) in deck or a.v[x, S + 1, z] > 1: continue
    if k % 4 == 0: a.cone(x, S + 1, z, 2.6, S + int(r.integers(4, 9)), "limestone", 0.6)
    elif k % 4 < 3: a.tree(x, S + 1, z, 0.7, ("oak_log", "cherry_log")[k % 2], ("oak_leaves", "cherry_leaves")[k % 2], k)
    else: [a.box(x + u, S + 1, z + v, x + u, S + int(r.integers(6, 12)), z + v, "bamboo_log") for u in (0, 1, 2) for v in (0, 2) if a.v[min(W - 1, x + u), S, z + v] == V("grass_block")]

# ---- lanes of stone gates, and the rest
def lane(x, z, w, d, f, k):
    s = rng("li", k); n = max(1, w // 7)
    for i in range(n): house(a, x + i * 7, S + 1, z, 7, d, 2 + (k % 3 == 0), ("brick_block", "slate_bricks", "red_brick_old")[k % 3], "roof_slate", k * 9 + i, "s" if f != "n" else "n", 0.12, None, "limestone", "gable", trim="limestone", chimney=False)
    [(a.box(x + i * 7 + 3 + e, S + 1, z + d - 1 if f != "n" else z, x + i * 7 + 3 + e, S + 3, z + d - 1 if f != "n" else z, "limestone"), a.box(x + i * 7 + 2, S + 4, z + d - 1 if f != "n" else z, x + i * 7 + 4, S + 4, z + d - 1 if f != "n" else z, "limestone")) for i in range(n) for e in (-1, 1)]
    if n > 1 and s.random() < 0.7: q = z + d if f != "n" else z - 1; [a.box(x + u, S + 6, q + 2 * (1 if f != "n" else -1), x + u, S + 6, q + 2 * (1 if f != "n" else -1), str(s.choice(["wool", "red_wool", "blue_wool", "pink_wool"]))) for u in range(1, n * 7 - 1, 2)]
def block(x, z, w, d, f, k):
    s = rng("sb", k); e = x > 200; st = ("glass", "slab", "glass", "deco")[int(s.integers(0, 4))] if e else ("deco", "stone", "slab", "brickdeco")[int(s.integers(0, 4))]; fl = int(s.integers(8, 26)) if e else int(s.integers(3, 9)); b = Building(p, w, d, fl, st, k, 1, float(s.choice([0.12, 0.25, 0.35])), 0.05); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete"); q2 = a.v[x:x + w, S + 1:S + 130, z:z + d]; q2[q2 == V("old_concrete")] = V(("old_concrete", "plaster_cream", "plaster_blue", "white_steel", "plaster_rose", "old_concrete")[int(s.integers(0, 6))])
print("   ", bank, "banks", g.lots(5000, 30, (15, 24), (14, 22), block), "blocks", g.lots(7000, 40, (14, 29), (8, 10), lane), "lanes")
for x, z in ((int(RX(180)), 180), (int(RX(90)) + 6, 90)):          # river boats with bat-wing sails
    a.box(x - 2, S - 2, z - 9, x + 2, S - 1, z + 9, "dark_beam"); a.box(x - 1, S - 1, z - 8, x + 1, S - 1, z + 8, "air"); a.box(x - 1, S - 2, z + 6, x + 1, S + 1, z + 9, "dark_beam"); [(a.box(x, S - 1, q, x, S + h, q, "dark_beam"), [a.box(x, S + 2 + j, q + 1, x, S + 2 + j, q + 1 + (5 if j % 4 else 6) - j // 5, "red_wool" if j % 4 else "dark_beam") for j in range(h - 3)]) for q, h in ((-5 + z, 13), (z + 1, 16))]
for k in range(80):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 30, z - 2:z + 3] > 1).any() or a.v[x, S, z] != V("grass_block"): continue
    a.tree(x, S + 1, z, 0.7 + r.random() * 0.5, "oak_log", "oak_leaves", k)
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1); street_things(a, S, g.road & sky, g.walk & sky, 5, 36, 36, 26)
a.swap("asphalt", "grass_block", 0.10, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); a.vines(0.004, 5, 8, (slice(0, W), slice(S + 1, H), slice(0, D))); a.grow(0.015, 6, (slice(0, W), slice(S, H), slice(0, D)))
a.cyl(px, S + 32, pz, 4, S + 32, "polished_granite"); a.cyl(px, S + 95, pz, 4, S + 95, "polished_granite"); a.spiral(px, pz, S, S + 95, "metal_grate", 1, "white_steel", floors=(S + 32, S + 95)); a.spiral(*TW, S, S + 142, "metal_grate", 1, "white_steel", floors=(S + 142,))

p.chest(a, TW[0] + 4, S + 143, TW[1] + 2, "city", "vault"); p.chest(a, px + 8, S + 33, pz + 3, "city", "chest"); p.chest(a, px - 6, S + 96, pz, "city", "chest"); p.chest(a, 50, S + 7, 91, "ancient", "chest"); p.chest(a, *doors[1], "city", "crate"); p.chest(a, *doors[-2], "city", "crate")
p.pad(150, 45, y=99, at=(-40, 0)); p.pad(150, 45, y=99, at=(40, 0))
