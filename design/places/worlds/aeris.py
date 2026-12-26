"""Built places of Aeris, above the clouds: white stone and gold, long empty, with the pink trees growing in. Parts in _aeris.py."""
from worlds._aeris import *

GLASS, LIGHT, ROOF = "light_blue_glass", "skycrystal", "pale_aerolith_bricks"


# ------------------------------------------------------------------ the cathedral with the ring of light
def halo_cathedral():
    p = Place("aeris_halo_cathedral", "The Halo Cathedral", "aeris", 41384, 42620, r=104, kind="ruin", lights=2,
              text="The ring still shines. From across the clouds you see it long before you see the towers.")
    G = 4
    a = Draw(p, "cathedral", 187, 121, 143, down=G, base="pale_aerolith")
    # the terrace: a long eight-sided platform with two steps round it
    for k in range(3):
        e = 6 - k * 3
        f = lambda X, Y, Z, e=e: (np.abs(X) <= 82 + e) & (np.abs(Z) <= 58 + e) & (np.abs(X) + np.abs(Z) <= 116 + e * 1.4)
        a.fill((-92, -G, -70, 92, -2 + k, 70), f, {ROOF: 5, "pale_aerolith": 1} if k < 2 else {FLOOR: 6, WORN: 2, ROOF: 1})
    a.fill((-90, 1, -70, 90, 119, 70), lambda X, Y, Z: (np.abs(X) <= 82) & (np.abs(Z) <= 58) & (np.abs(X) + np.abs(Z) <= 116), "air")
    a.fill((-82, 0, -58, 82, 0, 58), lambda X, Y, Z: (np.abs(Z) <= 3) & (X > 30), "polished_rose_marble", "solid")
    for r in (15, 11): a.disc(57, 0, 0, r, 0, "polished_rose_marble", inner=r - 1.6)
    a.disc(57, 0, 0, 3, 0, GOLD)
    # beds of grass where stones have gone
    n = noise2(a.q.w, a.q.d, 13, "halo beds")
    s, X, Y, Z = a.win(-88, 0, -64, 88, 0, 64)
    v = a.q.v[:, G]; bed = (n > 0.66) & (v == p.num(FLOOR)) & ((np.abs(a.Z[0, 0][None, :]) > 34) | (a.X[:, 0, 0][:, None] > 30))
    v[bed] = p.num("cloudgrass")
    # ---- the nave: x -62 to 30, 27 wide, with lower aisles beside it
    a.box(-62, 1, -13, 30, 38, 13, WHITE); a.box(-60, 1, -11, 28, 37, 11, "air")
    for s_ in (-1, 1):
        a.box(-56, 1, s_ * 13, 30, 17, s_ * 24, WHITE); a.box(-54, 1, s_ * 14, 28, 15, s_ * 22, "air")
        a.box(-56, 16, s_ * 13, 30, 16, s_ * 24, BRICK)
        for k in range(9): a.box(-56, 17 + k, s_ * 14, 30, 17 + k, s_ * (24 - k), ROOF, "air")
    a.box(-60, 0, -11, 28, 0, 11, FLOOR); a.box(-60, 0, -2, 28, 0, 2, "polished_rose_marble")
    for x in range(-56, 28, 8): a.box(x, 0, -11, x, 0, 11, GOLD)
    # the roof of the nave: steep, white, with a gold ridge
    for k in range(16):
        a.box(-63, 39 + k, -14 + k, 31, 39 + k, 14 - k, ROOF if k % 5 else BRICK)
        if k > 1: a.box(-61, 39 + k - 1, -13 + k, 29, 39 + k - 1, 13 - k, "air")
    a.box(-63, 54, 0, 31, 55, 0, GOLD)
    # bays: arcades between nave and aisles, tall windows above, flying buttresses outside
    for i, x in enumerate(range(-52, 26, 8)):
        for s_ in (-1, 1):
            a.gate("z", *sorted((s_ * 11, s_ * 14)), x, 1, 2, 13)
            a.gate("z", s_ * 13, s_ * 13, x, 20, 2, 15, GLASS)
            a.gate("z", s_ * 24, s_ * 24, x, 3, 1, 10, GLASS)
            a.box(x + 4, 1, s_ * 10, x + 4, 34, s_ * 10, PILLAR); a.box(x + 4, 35, s_ * 9, x + 4, 35, s_ * 10, GOLD)
            a.box(x + 3, 1, s_ * 25, x + 5, 26, s_ * 28, BRICK); a.box(x + 3, 27, s_ * 25, x + 5, 27, s_ * 28, GOLD); a.spire(x + 4, 28, s_ * 26, 1.4, 35, WHITE, 4)
            a.curve(lambda t, x=x, s_=s_: (x + 4, 26 + 9 * math.sin(t * 1.57), s_ * (26 - 12 * t)), WHITE, 30, 0.7)
        for z in range(-9, 10): # ribs under the roof
            h = 37 - int((abs(z) / 10.0) ** 2 * 9); a.box(x + 4, h, z, x + 4, h + 1, z, BRICK)
    # ---- the crossing: an eight-sided tower that carries the ring
    cx = -34
    for s_ in (-1, 1): # the arms
        a.box(cx - 10, 1, s_ * 13, cx + 10, 34, s_ * 38, WHITE); a.box(cx - 8, 1, s_ * 10, cx + 8, 33, s_ * 36, "air"); a.box(cx - 8, 0, s_ * 11, cx + 8, 0, s_ * 36, FLOOR)
        for k in range(12):
            a.box(cx - 11 + k, 35 + k, s_ * 12, cx + 11 - k, 35 + k, s_ * 39, ROOF if k % 4 else BRICK)
            if k > 1: a.box(cx - 10 + k, 34 + k, s_ * 12, cx + 10 - k, 34 + k, s_ * 37, "air")
        a.box(cx, 47, s_ * 12, cx, 47, s_ * 39, GOLD)
        a.gate("z", *sorted((s_ * 36, s_ * 39)), cx, 1, 2, 8)
        a.hoop((cx, 23, s_ * 38), 6, 0.8, GOLD, "z", wide=1); a.fill((cx - 6, 17, s_ * 37 - 1, cx + 6, 29, s_ * 37 + 1), lambda X, Y, Z: ((X - cx) ** 2 + (Y - 23) ** 2 < 28) & (np.abs(Z) >= 37), GLASS)
        for x in (cx - 10, cx + 10): a.box(x - 1, 1, s_ * 37, x + 1, 42, s_ * 39, BRICK); a.spire(x, 43, s_ * 38, 1.6, 52, WHITE, 4); a.box(x, 53, s_ * 38, x, 54, s_ * 38, GOLD)
    a.disc(cx, 34, 0, 13, 70, WHITE, sides=8); a.disc(cx, 30, 0, 10, 68, "air", sides=8)
    for y in (44, 58, 70): a.disc(cx, y, 0, 14, y, GOLD if y == 70 else BRICK, inner=11, sides=8)
    for s_ in (-1, 1):
        a.gate("z", *sorted((s_ * 11, s_ * 14)), cx, 47, 2, 20); a.gate("x", *sorted((cx + s_ * 11, cx + s_ * 14)), 0, 47, 2, 20)
        for q in (-1, 1): a.box(cx + s_ * 9, 60, q * 9, cx + s_ * 10, 80, q * 10, BRICK); a.spire(cx + s_ * 9.5, 81, q * 9.5, 1.6, 90, WHITE, 4)
    a.spire(cx, 71, 0, 12, 112, WHITE, 8, 0.92); a.spire(cx, 71, 0, 9, 104, "air", 8, 0.92)
    for y in range(76, 100, 6): a.disc(cx, y, 0, 12 * (1 - (y - 71) / 41.0) ** 0.92 + 0.6, y, GOLD, inner=max(1, 12 * (1 - (y - 71) / 41.0) ** 0.92 - 1), sides=8)
    a.box(cx, 110, 0, cx, 116, 0, GOLD)
    # the ring of light
    a.hoop((cx, 86, 0), 25, 1.3, "sunstone_block", "x", wide=0.6); a.hoop((cx, 86, 0), 27, 0.8, GOLD, "x", wide=1.2); a.hoop((cx, 86, 0), 22.6, 0.7, GOLD, "x", wide=0.6)
    for k in range(12):
        an = k * math.pi / 6; a.line((cx, 86 + math.sin(an) * 27, math.cos(an) * 27), (cx, 86 + math.sin(an) * (31 if k % 3 else 34), math.cos(an) * (31 if k % 3 else 34)), GOLD)
        if k % 2 == 0: a.line((cx, 86 + math.sin(an) * 6, math.cos(an) * 6), (cx, 86 + math.sin(an) * 23, math.cos(an) * 23), GOLD, 0.5)
    # ---- the apse at the west end, round, with a high altar
    a.disc(-62, 1, 0, 13, 30, WHITE); a.disc(-62, 1, 0, 11, 29, "air"); a.disc(-62, 0, 0, 11, 0, FLOOR); a.spire(-62, 31, 0, 14, 44, ROOF, 0, 0.7); a.spire(-62, 30, 0, 11, 40, "air", 0, 0.7)
    a.box(-61, 1, -11, -46, 34, 11, "air")
    for k in range(-3, 4):
        an = math.pi + k * 0.42; x, z = -62 + math.cos(an) * 12, math.sin(an) * 12
        a.fill((x - 2, 8, z - 2, x + 2, 25, z + 2), lambda X, Y, Z: (X - x) ** 2 + (Z - z) ** 2 < 3.4, GLASS, "solid")
    for k in range(4): a.disc(-62, 1 + k, 0, 9 - k * 2, 1 + k, FLOOR if k % 2 else BRICK)
    a.disc(-62, 5, 0, 1, 5, GOLD); a.box(-62, 6, 0, -62, 8, 0, LIGHT); a.hoop((-65, 13, 0), 4, 0.6, GOLD, "x", wide=0.5)
    # ---- the front: two towers and a great door under a round window
    for s_, top in ((-1, 74), (1, 58)):
        z = s_ * 20
        a.box(28, 1, z - 8, 44, top, z + 8, WHITE); a.box(31, 1, z - 5, 41, top - 1, z + 5, "air"); a.box(31, 0, z - 5, 41, 0, z + 5, FLOOR)
        for x in (28, 44):
            for w in (z - 8, z + 8): a.box(x - 1, 1, w - 1, x + 1, top + 2, w + 1, BRICK)
        for y in (18, 36, 56): 
            if y < top: a.box(27, y, z - 9, 45, y, z + 9, GOLD if y == 36 else BRICK); a.box(31, y, z - 5, 41, y, z + 5, FLOOR)
        for y in (21, 39):
            for u in (-3, 3): a.gate("x", 42, 44, z + u, y, 1, 13, "air"); a.gate("x", 43, 43, z + u, y, 1, 13, GLASS); a.gate("z", z + s_ * 7, z + s_ * 7, 36 + u, y, 1, 13, GLASS); a.gate("z", z + s_ * 8, z + s_ * 8, 36 + u, y, 1, 13, "air"); a.gate("z", z + s_ * 6, z + s_ * 6, 36 + u, y, 1, 13, "air")
        if top > 60: # the belfry is open to three sides
            a.gate("x", 42, 46, z, 59, 3, 13)
            for u in (-1, 1): a.gate("z", *sorted((z + u * 6, z + u * 9)), 36, 59, 3, 13)
        a.gate("x", 28, 31, z, 1, 2, 7)                                   # from the aisle into the tower
        a.stair(36, z, 0, 56 if top > 60 else 36, BRICK, PILLAR)
    a.spire(36, 75, -20, 9, 103, ROOF, 8, 0.95); a.disc(36, 75, -20, 10, 75, GOLD, inner=8, sides=8); a.box(36, 101, -20, 36, 107, -20, GOLD)
    for x in (28, 44):
        for w in (-28, -12): a.spire(x, 77, w, 1.6, 88, WHITE, 4); a.box(x, 88, w, x, 89, w, GOLD)
    a.box(29, 1, -12, 42, 48, 12, WHITE); a.box(24, 1, -9, 39, 37, 9, "air"); a.box(29, 0, -9, 42, 0, 9, FLOOR)
    for k in range(4): a.gate("x", 39 + k, 39 + k, 0, 1, 4 + k, 15 + k * 2)
    for k in (2, 3):
        a.gate("x", 41, 42, 0, 1, 7, 21, GOLD); a.gate("x", 41, 42, 0, 1, 6, 19)
    a.hoop((42, 32, 0), 9, 0.9, GOLD, "x", wide=1); a.fill((40, 22, -9, 42, 42, 9), lambda X, Y, Z: (Z ** 2 + (Y - 32) ** 2 < 64), GLASS); a.fill((25, 22, -9, 40, 42, 9), lambda X, Y, Z: (Z ** 2 + (Y - 32) ** 2 < 50), "air")
    for k in range(8): an = k * math.pi / 4; a.line((42, 32, 0), (42, 32 + math.sin(an) * 8, math.cos(an) * 8), WHITE, 0.5)
    a.hoop((42, 32, 0), 4, 0.6, GOLD, "x", wide=0.6)
    a.gate("x", 28, 31, 0, 1, 6, 30)
    # the gable over the front
    for k in range(13): a.box(29, 49 + k, -12 + k, 42, 49 + k, 12 - k, WHITE)
    for k in range(13): a.box(42, 49 + k, -12 + k, 43, 49 + k, -12 + k, GOLD); a.box(42, 49 + k, 12 - k, 43, 49 + k, 12 - k, GOLD)
    # ---- time: the south tower lost its top, the roof is open in the middle, stones lie about
    q = a.q
    q.crumble(np.where((a.X[:, 0, 0][:, None] > 26) & (a.Z[0, 0][None, :] > 11), G + 54, 200), rough=8, cell=6, seed=1)
    hole = noise2(q.w, q.d, 11, "halo hole")
    a.fill((-20, 26, -26, 22, 60, 26), lambda X, Y, Z: ((X - 4) / 17.0) ** 2 + ((Z - 9) / 12.0) ** 2 < 0.55 + 0.9 * hole[X[:, 0, 0] + a.cx][:, Z[0, 0] + a.cz][:, None, :], "air", "solid")
    q.swap([WHITE, BRICK, ROOF, FLOOR], WORN, 0.2, 9, 1, rough=0.08)
    q.settle()
    q.rubble([WHITE, BRICK, WORN], 0.10, G + 1, 1, (a.cx - 12, a.cz - 9, a.cx + 20, a.cz + 10), 3)
    q.rubble([WHITE, BRICK, WORN], 0.16, G + 1, 2, (a.cx + 28, a.cz + 30, a.cx + 56, a.cz + 48), 4)
    # ---- the terrace towards the clouds: railing, lamps, statues without heads, trees
    for x in range(48, 83, 4):
        for s_ in (-1, 1):
            z = min(58, 116 - x) * s_
            a.box(x, 1, z, x, 2, z, BRICK)
    for z in range(-32, 33, 4):
        if abs(z) > 5: a.box(82, 1, z, 82, 2, z, BRICK); a.box(82, 3, z, 82, 3, z, FLOOR)
    for z in range(-32, 33):
        if abs(z) > 5 and z % 4: a.box(82, 2, z, 82, 2, z, WHITE)
    for i, (x, z) in enumerate(((50, 26), (50, -26), (70, 26), (70, -26), (50, 44), (52, -44))):
        a.box(x - 1, 1, z - 1, x + 1, 2, z + 1, BRICK)
        a.column(x, z, 3, 15 if i not in (2, 4) else 8, 1, broken=i in (2, 4))
        if i not in (2, 4): a.box(x, 16, z, x, 17, z, LIGHT)
    for x, z, h, r in ((60, -38, 14, 8), (66, 40, 12, 7), (-8, 44, 15, 9), (-66, -36, 13, 8), (20, -44, 11, 6), (-70, 34, 12, 7), (6, 6, 12, 7)):
        a.disc(x, 0, z, 3, 0, "cloudgrass"); a.blossom(x, 1, z, h, r)
    a.petals(1, (-86, -62, 86, 62), 0.12)
    q.vines(0.10, 3, 9, (slice(None), slice(0, G + 66), slice(None)))
    a.finish()
    a.chest(-60, 5, 0, "ancient", "vault")
    a.chest(36, 1, -23, "ancient"); a.chest(-34, 1, 30, "ancient", "crate"); a.chest(39, 57, -20, "wild", "crate")
    p.pad(84, 34, flags="keep_plants")
    p.more["spawn"] = [78, 0]


# ------------------------------------------------------------------ a bridge over the gap where the clouds come in
def long_span():
    p = Place("aeris_long_span", "The Long Span", "aeris", 42400, 43712, r=100, kind="monument", lights=1,
              text="Its feet stand in the dark, eighty blocks down. Nobody has ever seen the whole of it at once.")
    G = 92
    a = Draw(p, "bridge", 199, 152, 45, down=G, y=3, anchor=(20, 22), base="pale_aerolith")
    L = 74 # half the way across
    # the deck rises a little towards its middle
    deck = lambda X: np.round(5 * np.cos(np.clip(X / float(L + 22), -1, 1) * 1.57)).astype(int)
    # three great arches between four piers; two of the piers stand in the gap
    P = (-78, -27, 27, 78)
    def body(X, Y, Z):
        d = deck(X)
        m = (np.abs(Z) <= 7) & (Y <= d) & (Y >= d - 42) & (np.abs(X) <= 86)
        for q0, q1 in zip(P, P[1:]):
            c, w = (q0 + q1) / 2.0, (q1 - q0) / 2.0 - 6
            u = np.clip(np.abs(X - c) / w, 0, 1)
            m = m & ~((np.abs(X - c) <= w) & (Y < d - 5 - 34 * u ** 2.4))
        return m & ~((np.abs(np.mod(Y - d, 7)) == 5) & (np.abs(Z) == 7) & (Y < d - 6))
    a.fill((-90, -50, -8, 90, 8, 8), body, {ROOF: 5, WHITE: 2, BRICK: 3})
    for q0, q1 in zip(P, P[1:]): # a gold line that follows each arch, and round openings that let the wind through
        c, w = (q0 + q1) / 2.0, (q1 - q0) / 2.0 - 6
        for x in range(int(c - w), int(c + w) + 1):
            y = int(round(5 * math.cos(x / float(L + 22) * 1.57) - 5 - 34 * (abs(x - c) / w) ** 2.4))
            if y > -34: a.box(x, y, -8, x, y + 1, -8, GOLD if (x // 2) % 5 else WHITE); a.box(x, y, 8, x, y + 1, 8, GOLD if (x // 2) % 5 else WHITE)
    for x in (-27, 27):
        a.fill((x - 9, -G, -13, x + 9, 0, 13), lambda X, Y, Z: (np.abs(X - x) <= 5 + np.clip((-Y - 40) / 14.0, 0, 4)) & (np.abs(Z) <= 8 + np.clip((-Y - 40) / 10.0, 0, 5)), {ROOF: 5, WHITE: 2, "pale_aerolith": 2})
        for z in (-9, 9): a.box(x - 2, -60, z, x + 2, 2, z, BRICK); a.box(x - 3, 3, z, x + 3, 3, z, GOLD)
        for y in (-18, -44, -70): a.fill((x - 11, y, -15, x + 11, y + 1, 15), lambda X, Y, Z: (np.abs(X - x) <= 7 + np.clip((-Y - 40) / 14.0, 0, 4)) & (np.abs(Z) <= 10 + np.clip((-Y - 40) / 10.0, 0, 5)), BRICK)
        a.fill((x - 7, -30, -4, x + 7, -14, 4), lambda X, Y, Z: (Y + 22) ** 2 + Z ** 2 <= 9, "air"); a.hoop((x - 6, -22, 0), 4, 0.5, GOLD, "x", wide=0.5); a.hoop((x + 6, -22, 0), 4, 0.5, GOLD, "x", wide=0.5)
    # the road on top
    a.fill((-98, -8, -7, 98, 7, 7), lambda X, Y, Z: (Y == deck(X)) & (np.abs(Z) <= 6), {FLOOR: 6, WORN: 2, BRICK: 2})
    a.fill((-98, -8, -7, 98, 7, 7), lambda X, Y, Z: (Y == deck(X)) & (np.abs(Z) <= 1), "polished_rose_marble")
    a.fill((-98, 1, -6, 98, 14, 6), lambda X, Y, Z: (Y > deck(X)) & (np.abs(Z) <= 6), "air")
    a.fill((-86, -8, -8, 86, 10, 8), lambda X, Y, Z: (np.abs(Z) == 7) & ((Y == deck(X) + 1) | ((Y == deck(X) + 2) & (np.mod(X, 3) == 0)) | (Y == deck(X) + 3)), WHITE)
    a.fill((-98, -12, -9, 98, 0, 9), lambda X, Y, Z: (np.abs(X) > 80) & (np.abs(Z) <= 9) & (Y < deck(X)), ROOF) # it holds on to the cliffs
    # gates at both ends and over the two piers, each one different in what is left of it
    for i, (x, high, w) in enumerate(((-80, 34, 9), (-27, 22, 7), (27, 22, 7), (80, 34, 9))):
        d = int(round(5 * math.cos(min(1, abs(x) / float(L + 22)) * 1.57)))
        t = 4 if abs(x) > 60 else 2
        for s_ in (-1, 1): a.box(x - t, d - 4, s_ * 7, x + t, d + high, s_ * (7 + w - 3), WHITE); a.box(x - t - 1, d + 1, s_ * 7, x + t + 1, d + 2, s_ * (8 + w - 3), BRICK); a.box(x - t - 1, d + high - 8, s_ * 7, x + t + 1, d + high - 8, s_ * (8 + w - 3), GOLD)
        a.box(x - t, d + 17, -7, x + t, d + high - 4, 7, WHITE); a.gate("x", x - t - 1, x + t + 1, 0, d + 1, 6, 20 if abs(x) > 60 else 17)
        for k in (-1, 1): a.gate("x", x + k * t if k > 0 else x - t, x + k * t if k > 0 else x - t, 0, d + 1, 6, 21 if abs(x) > 60 else 18, GOLD, "solid")
        a.gate("x", x - t - 1, x + t + 1, 0, d + 1, 6, 20 if abs(x) > 60 else 17)
        for s_ in (-1, 1): a.spire(x, d + high + 1, s_ * (7 + (w - 3) / 2.0), 3.4 if t == 4 else 2.4, d + high + (17 if t == 4 else 9), ROOF, 8); a.box(x, d + high + (17 if t == 4 else 9), int(s_ * (7 + (w - 3) / 2.0)), x, d + high + (20 if t == 4 else 11), int(s_ * (7 + (w - 3) / 2.0)), GOLD)
        if t == 4: a.hoop((x, d + high + 9, 0), 6, 0.7, "sunstone_block", "x", wide=0.5); a.box(x, d + high - 3, 0, x, d + high + 2, 0, GOLD)
        if t == 4: a.gate("x", x - 5, x + 5, 0, d + 24, 2, 6)
    # lamps, and banners long bleached
    for x in range(-68, 69, 17):
        d = int(round(5 * math.cos(abs(x) / float(L + 22) * 1.57)))
        if abs(abs(x) - 27) < 5: continue
        for s_ in (-1, 1): a.box(x, d + 4, s_ * 7, x, d + 8, s_ * 7, PILLAR); a.box(x, d + 9, s_ * 7, x, d + 9, s_ * 7, LIGHT)
    # time: one gate has lost its arch, the parapet has gaps, and stones are missing from the edge of the road
    q = a.q
    q.crumble(np.where((np.abs(a.X[:, 0, 0] - 27) < 9)[:, None] & np.ones((1, q.d), bool), G + 18, 300), rough=6, cell=5, seed=2)
    n = noise2(q.w, q.d, 9, "span gaps")
    a.fill((-70, -3, -9, 70, 12, 9), lambda X, Y, Z: (np.abs(Z) >= 7) & (Y > deck(X)) & (n[X[:, 0, 0] + a.cx][:, Z[0, 0] + a.cz][:, None, :] > 0.62), "air", "solid")
    a.fill((-16, -12, 2, 4, 14, 9), lambda X, Y, Z: ((X + 6) / 8.0) ** 2 + ((Z - 8) / 5.0) ** 2 < 1, "air", "solid")
    q.swap([WHITE, BRICK, ROOF, FLOOR], WORN, 0.16, 8, 1, rough=0.08)
    q.settle((slice(None), slice(G - 6, None), slice(None)))
    q.vines(0.16, 5, 14, (slice(None), slice(G - 46, G + 30), slice(None)))
    a.chest(-80, d_at(-80, L) + 1, 5, "ancient"); a.chest(80, d_at(80, L) + 1, -5, "ancient", "crate")
    p.pad(17, 14, at=(-92, 0), flags="keep_plants"); p.pad(17, 14, at=(92, 0), flags="keep_plants")
    p.more["spawn"] = [-94, 0]


def d_at(x, L): return int(round(5 * math.cos(min(1, abs(x) / float(L + 22)) * 1.57)))


# ------------------------------------------------------------------ rings of gold that once followed the worlds
def golden_orrery():
    p = Place("aeris_golden_orrery", "The Golden Orrery", "aeris", 43150, 44640, r=66, kind="monument", lights=1,
              text="Six golden rings, stopped in the middle of a turn. Every evening the sun goes down right through them.")
    G = 6
    a = Draw(p, "rings", 111, 84, 111, down=G, base="pale_aerolith")
    # a round bowl of steps
    for k in range(5): a.disc(0, -G, 0, 52 - k * 4, k, {ROOF: 4, WHITE: 2} if k % 2 else {FLOOR: 5, WORN: 1})
    a.fill((-54, 1, -54, 54, 77, 54), lambda X, Y, Z: (np.sqrt(X * X + Z * Z) <= 30) & (Y >= 2), "air")
    for r, y in ((34, 3), (30, 2), (26, 1)): a.disc(0, y, 0, r, 4, "air")
    a.disc(0, 0, 0, 26, 0, FLOOR)
    for r in (24, 17, 10): a.disc(0, 0, 0, r, 0, GOLD, inner=r - 0.8)
    for k in range(24): an = k * math.pi / 12; a.line((math.cos(an) * 11, 0, math.sin(an) * 11), (math.cos(an) * (23 if k % 2 == 0 else 16), 0, math.sin(an) * (23 if k % 2 == 0 else 16)), "polished_rose_marble", 0.4)
    for s_ in (-1, 1): # ways in
        for ax in (0, 1):
            for k in range(6):
                b = (s_ * (27 + k * 4), k, -4, s_ * (30 + k * 4), 9, 4)
                b = b if ax == 0 else (b[2], b[1], b[0], b[5], b[4], b[3])
                a.box(b[0], k + 1, b[2], b[3], 9, b[5], "air"); a.box(b[0], k if k < 5 else 0, b[2], b[3], k if k < 5 else 0, b[5], BRICK)
    # the rings, each on its own axis, round a ball of light
    a.disc(0, 1, 0, 6, 1, BRICK); a.disc(0, 2, 0, 4, 3, FLOOR); a.disc(0, 4, 0, 2, 16, PILLAR); a.disc(0, 17, 0, 4, 17, GOLD)
    C = (0, 40, 0)
    a.disc(0, 18, 0, 1, 34, GOLD)
    a.fill((-7, 33, -7, 7, 47, 7), lambda X, Y, Z: X * X + (Y - 40) ** 2 + Z * Z <= 30, "sunstone_block")
    for i, (r, t, face, tilt) in enumerate(((10, 0.7, "x", 0.5), (14, 0.7, "z", -0.6), (18, 0.8, "x", -0.95), (23, 0.9, "z", 0.8), (28, 1.0, "x", 0.25), (33, 1.2, "z", -0.25))):
        gone = None if i < 4 else (lambda th, i=i: (th > (0.5 if i == 5 else 1.9)) & (th < (1.0 if i == 5 else 2.5)))
        a.hoop(C, r, t, GOLD if i % 2 == 0 else WHITE, face, tilt, gone, wide=t + 0.4)
        an = 1.1 + i * 1.9; u, v = math.cos(an) * r, math.sin(an) * r # the world that rode on it
        x, y, z = (0, v, u) if face == "x" else (u, v, 0)
        y, w = (y * math.cos(tilt), y * math.sin(tilt))
        b = (x + w, 40 + y, z) if face == "x" else (x, 40 + y, z + w)
        R = 1.8 + (i * 7 % 3) * 0.8
        a.fill((b[0] - 4, b[1] - 4, b[2] - 4, b[0] + 4, b[1] + 4, b[2] + 4), lambda X, Y, Z: (X - b[0]) ** 2 + (Y - b[1]) ** 2 + (Z - b[2]) ** 2 <= R * R, ("azurite", "jadestone", "rose_marble", "amethyst_crystal", "quartz_block", "azure_crystal")[i])
    for k in range(4): # four arms hold the outer ring up
        an = math.pi / 4 + k * math.pi / 2; x, z = math.cos(an), math.sin(an)
        a.curve(lambda t: (x * (22 + 14 * math.sin(t * 2.6)), 1 + t * 38, z * (22 + 14 * math.sin(t * 2.6))), WHITE, 60, 1.4)
        a.box(round(x * 28) - 2, 1, round(z * 28) - 2, round(x * 28) + 2, 4, round(z * 28) + 2, BRICK)
    # columns on the rim, most of them broken
    for k in range(16):
        an = (k + 0.5) * math.pi / 8; h = (17, 6, 12, 17, 3, 17, 9, 14)[k * 5 % 8]
        x, z = round(math.cos(an) * 46), round(math.sin(an) * 46)
        a.column(x, z, 2, 2 + h, 1, broken=h < 17)
        if h == 17: a.box(x, 20, z, x, 20, z, LIGHT)
    q = a.q
    q.swap([WHITE, BRICK, ROOF, FLOOR], WORN, 0.2, 8, 1, rough=0.08)
    q.rubble([WHITE, BRICK, WORN], 0.05, G + 1, 1, (a.cx - 24, a.cz - 24, a.cx + 24, a.cz + 24), 2)
    a.petals(1, (-26, -26, 26, 26), 0.15, "windgrass")
    a.chest(5, 2, 0, "ancient"); a.chest(-24, 1, 6, "wild", "crate")
    p.pad(54, 24, flags="keep_plants")
    p.more["spawn"] = [0, 58]


# ------------------------------------------------------------------ steps and arches that the trees have taken over
def blossom_stair():
    p = Place("aeris_blossom_stair", "The Blossom Stair", "aeris", 41680, 41760, r=70, kind="ruin", lights=1,
              text="A hundred white steps to a gate with nothing behind it but petals and sky.")
    G = 4
    a = Draw(p, "stair", 61, 74, 121, down=G, base="pale_aerolith")
    # it climbs towards -z in five flights with a landing after each, up to a gate that stands free
    levels = [(54, 44, 0, 26), (40, 26, 7, 24), (22, 8, 14, 21), (4, -10, 21, 18), (-14, -50, 28, 22)]
    for i, (z1, z0, y, w) in enumerate(levels):
        a.box(-w, -G, z0, w, y, z1, {WHITE: 3, ROOF: 4, BRICK: 2}); a.box(-w, y, z0, w, y, z1, {FLOOR: 6, WORN: 2}); a.box(-w - 1, y - 1, z0, -w - 1, y - 1, z1, GOLD); a.box(w + 1, y - 1, z0, w + 1, y - 1, z1, GOLD)
        a.box(-w, y + 1, z0, w, y + 24, z1, "air")
        if i:
            for k in range(7): a.box(-9, -G, z1 + 7 - k, 9, y - 6 + k - 1, z1 + 7 - k, {FLOOR: 3, WORN: 1}); a.box(-9, y - 6 + k, z1 + 7 - k, 9, y + 12, z1 + 7 - k, "air")
            for s_ in (-1, 1):
                a.box(s_ * 10, -G, z1, s_ * 12, y + 1, z1 + 8, BRICK); a.box(s_ * 10, y + 2, z1, s_ * 12, y + 2, z1 + 8, WHITE); a.column(s_ * 11, z1 + 6, y + 2, y + 11, 1); a.box(s_ * 11, y + 12, z1 + 6, s_ * 11, y + 12, z1 + 6, LIGHT)
            for x in range(-w, w + 1):  # railing on the edge of every terrace
                if abs(x) > 12: a.box(x, y + 1, z1, x, y + (2 if x % 3 == 0 else 1), z1, WHITE)
    # arches over the landings, thinner and higher towards the top
    for i, (z, y, half, high, thick) in enumerate(((51, 0, 9, 24, 3), (14, 14, 8, 25, 2), (-3, 21, 7, 24, 2))):
        a.box(-half - 5, y + 1, z - thick, half + 5, y + high + 4, z + thick, WHITE); a.gate("z", z - thick, z + thick, 0, y + 1, half + 1, high, GOLD); a.gate("z", z - thick, z + thick, 0, y + 1, half, high - 1)
        a.fill((-half - 6, y + 10, z - thick, half + 6, y + high + 5, z + thick), lambda X, Y, Z: (np.abs(X) + (Y - y - high) * 1.1 > half + 4) & (Y > y + high - 8), "air")
        for s_ in (-1, 1): a.box(s_ * (half + 1), y + 1, z - thick - 1, s_ * (half + 5), y + 3, z + thick + 1, BRICK); a.box(s_ * (half + 1), y + 12, z - thick - 1, s_ * (half + 5), y + 12, z + thick + 1, GOLD)
    # the gate at the top: a round one, with light in it
    a.box(-16, 29, -46, 16, 31, -36, BRICK); a.box(-15, 31, -45, 15, 31, -37, FLOOR)
    for k in range(3): a.box(-6, 29 + k, -33 - k, 6, 29 + k, -36, FLOOR); a.box(-6, 30 + k, -33 - k, 6, 45, -33 - k, "air")
    a.hoop((0, 48, -41), 15, 2.0, WHITE, "z", wide=2); a.hoop((0, 48, -41), 13, 0.7, GOLD, "z", wide=2.4); a.hoop((0, 48, -41), 17.6, 0.6, "sunstone_block", "z", wide=0.6)
    a.fill((-13, 32, -44, 13, 40, -38), lambda X, Y, Z: X * X + (Y - 48) ** 2 < 150, "air")
    for s_ in (-1, 1): a.box(s_ * 11, 32, -44, s_ * 16, 40, -38, WHITE); a.spire(s_ * 18, 29, -41, 2.6, 50, WHITE, 8); a.box(s_ * 18, 50, -41, s_ * 18, 52, -41, GOLD)
    q = a.q
    q.crumble(np.where((a.X[:, 0, 0][:, None] > 2) & (np.abs(a.Z[0, 0][None, :] - 14) < 6), G + 29, 300), rough=5, cell=5, seed=3)
    q.settle()
    q.swap([WHITE, BRICK, ROOF, FLOOR], WORN, 0.2, 8, 1, rough=0.08)
    for x, z, y, h, r in ((-20, 48, 0, 13, 7), (20, 34, 7, 14, 8), (-18, 32, 7, 10, 5), (-15, 14, 14, 13, 7), (14, -4, 21, 11, 6), (-17, -24, 28, 14, 8), (18, -28, 28, 12, 6)):
        a.disc(x, y, z, 3, y, "cloudgrass"); a.blossom(x, y + 1, z, h, r)
    for _, (z1, z0, y, w) in enumerate(levels): a.petals(y + 1, (-w, z0, w, z1), 0.34)
    q.vines(0.12, 6, 8)
    a.chest(0, 32, -38, "ancient"); a.chest(-22, 8, 28, "wild", "crate")
    p.pad(64, 26, flags="keep_plants")
    p.more["spawn"] = [0, 62]


for f in (halo_cathedral, long_span, golden_orrery, blossom_stair): f()
