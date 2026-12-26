"""Built places of Aeris under the clouds: black stone, violet light and fire, from people nobody remembers. Parts in _aeris.py."""
from worlds._aeris import *

VIOLET, FIRE, PANE, LIT, ROCK, STORM = "amethyst_crystal", "magma_rock", "purple_glass", "station_violet", "storm_rock", "stormglass_charged"
WALL = {BLACK: 5, DARK: 3, OLD: 1, ROCK: 1}


def shard(a, x, y, z, h, r=1.2, lean=0.25, name=VIOLET):
    """A crystal that grew out of the ground."""
    an = a.r.random() * 6.28
    for k in range(int(h) + 1):
        t = k / float(h)
        a.disc(round(x + math.cos(an) * lean * k), y + k, round(z + math.sin(an) * lean * k), r * (1 - t) ** 0.7, y + k, name)


def dead_tree(a, x, y, z, h):
    """What is left of a tree: black, forked, without a leaf."""
    a.curve(lambda t: (x + 1.5 * math.sin(t * 3), y + h * t, z + math.sin(t * 2.2)), "skyroot", 40, 0.7)
    for k in range(5):
        an = k * 1.4 + a.r.random(); b = y + h * (0.45 + 0.11 * k)
        a.line((x, b, z), (x + math.cos(an) * h * 0.4, b + h * 0.25, z + math.sin(an) * h * 0.4), "skyroot", 0.4)


# ------------------------------------------------------------------ a whole city, buried by its own sky
def sunless_city():
    p = Place("aeris_sunless_city", "The Sunless City", "aeris", 42290, 42640, r=128, kind="ruin", lights=2,
              text="Streets, steps and towers, all of it built after the light had gone. The fire in the canal still finds its way.")
    G = 6
    a = Draw(p, "city", 225, 72, 225, down=G, sit="below", base=ROCK)
    q, V = a.q, p.num
    n1, n2 = noise2(q.w, q.d, 40, "city edge"), noise2(q.w, q.d, 9, "city floor")
    R = np.sqrt(a.X[:, 0, 0][:, None] ** 2 + a.Z[0, 0][None, :] ** 2)
    inside = R < 104 + (n1 - 0.5) * 22
    paved = np.where(n2 > 0.72, V("storm_soil"), np.where(n2 > 0.5, V("polished_basalt"), np.where(n2 > 0.22, V("basalt_bricks"), V("storm_rock"))))
    q.v[:, G][inside] = paved[inside]
    for y in range(1, 46): q.v[:, G + y][inside & (q.v[:, G + y] == 0)] = 1
    # the great street from west to east, and the one that crosses it
    a.fill((-100, 0, -8, 100, 0, 8), lambda X, Y, Z: (np.abs(Z) <= 7), {SLAB: 4, BLACK: 3, DARK: 2}); a.fill((-7, 0, -100, 7, 0, 100), lambda X, Y, Z: np.abs(X) <= 6, {SLAB: 4, BLACK: 3, DARK: 2})
    # the canal of fire: it winds from north to south, west of the middle, with three bridges
    run = lambda Z: -46 + 9 * np.sin(Z / 23.0) + 4 * np.sin(Z / 9.0)
    a.fill((-70, -5, -108, -20, 0, 108), lambda X, Y, Z: (np.abs(X - run(Z)) <= 7) & (Y > -5) & (np.sqrt(X * X + Z * Z) < 104), BLACK)
    a.fill((-70, -5, -108, -20, 6, 108), lambda X, Y, Z: (np.abs(X - run(Z)) <= 5) & (Y > -3) & (np.sqrt(X * X + Z * Z) < 106), "air")
    a.fill((-70, -5, -108, -20, 0, 108), lambda X, Y, Z: (np.abs(X - run(Z)) <= 5) & (Y == -3) & (np.sqrt(X * X + Z * Z) < 106), {FIRE: 4, "lava_crust": 2})
    a.fill((-70, 1, -100, -20, 1, 100), lambda X, Y, Z: (np.abs(np.abs(X - run(Z)) - 7) < 0.7) & (np.mod(Z, 9) > 2) & (np.sqrt(X * X + Z * Z) < 100), SLAB)
    for z, w in ((0, 7), (-58, 3), (52, 3)):
        c = int(round(float(run(z))))
        a.fill((c - 13, -3, z - w - 1, c + 13, 6, z + w + 1), lambda X, Y, Z: (np.abs(Z - z) <= w + 1) & (Y <= np.round(3 * np.cos((X - c) / 13.0 * 1.5))) & (Y >= np.round(3 * np.cos((X - c) / 13.0 * 1.5)) - 1 - (np.abs(X - c) > 6) * 4), SLAB)
        a.fill((c - 13, 0, z - w - 1, c + 13, 12, z + w + 1), lambda X, Y, Z: (np.abs(Z - z) <= w) & (Y > np.round(3 * np.cos((X - c) / 13.0 * 1.5))), "air")
        a.fill((c - 11, 0, z - w - 1, c + 11, 6, z + w + 1), lambda X, Y, Z: (np.abs(Z - z) == w + 1) & (Y == np.round(3 * np.cos((X - c) / 13.0 * 1.5)) + 1), BLACK)
    # houses, block by block; every one gets its own size, height, damage and way in
    r = rng("sunless")
    taken = []
    def house(x, z, w, d, floors, face):
        h = floors * 6 + 1
        mat = [BLACK, DARK, "ash_rock_bricks", "slate_bricks", "polished_slate"][int(r.integers(0, 5))]
        a.box(x - w, 1, z - d, x + w, h, z + d, mat); a.box(x - w + 1, 1, z - d + 1, x + w - 1, h, z + d - 1, "air"); a.box(x - w + 1, 0, z - d + 1, x + w - 1, 0, z + d - 1, SLAB)
        for x_ in (x - w, x + w):
            for z_ in (z - d, z + d): a.box(x_, 1, z_, x_, h + 2, z_, OLD)
        for f in range(1, floors): a.box(x - w, f * 6, z - d, x + w, f * 6, z + d, OLD); a.box(x - w + 2, f * 6, z - d + 2, x + w - 2, f * 6, z + d - 2, "air")
        lit = r.random() < 0.55
        for f in range(floors):
            for k in range(-w + 2, w - 1, 4):
                for z_ in (z - d, z + d):
                    if r.random() < 0.85: a.box(x + k, f * 6 + 2, z_, x + k, f * 6 + 4, z_, (LIT if lit else PANE) if r.random() < 0.6 else "air")
            for k in range(-d + 2, d - 1, 4):
                for x_ in (x - w, x + w):
                    if r.random() < 0.85: a.box(x_, f * 6 + 2, z + k, x_, f * 6 + 4, z + k, (LIT if lit else PANE) if r.random() < 0.6 else "air")
        if lit: a.box(x, 1, z, x, 1, z, STORM if r.random() < 0.5 else VIOLET)
        if face in "ns": a.gate("z", z + (d if face == "s" else -d) - 1, z + (d if face == "s" else -d) + 1, x, 1, 1, 4)
        else: a.gate("x", x + (w if face == "e" else -w) - 1, x + (w if face == "e" else -w) + 1, z, 1, 1, 4)
        if r.random() < 0.35: a.spire(x, h + 1, z, min(w, d) + 0.5, h + 9, "slate_roof", 4); a.spire(x, h + 1, z, min(w, d) - 1, h + 7, "air", 4)
        elif r.random() < 0.5: a.fill((x - w, h, z - d, x + w, h + 2, z + d), lambda X, Y, Z: ((np.abs(X - x) == w) | (np.abs(Z - z) == d)) & ((Y < h + 2) | (np.mod(X + Z, 2) == 0)), mat)
        taken.append((x, z, w, d))
    for gx in range(-5, 6):
        for gz in range(-5, 6):
            x, z = gx * 19 + int(r.integers(-2, 3)), gz * 19 + int(r.integers(-2, 3))
            if math.hypot(x, z) > 88 or abs(z) < 15 or abs(x) < 14 or abs(x - float(run(z))) < 17 or (abs(x - 38) < 32 and abs(z) < 32) or r.random() < 0.13: continue
            if math.hypot(x - 62, z + 52) < 20 or math.hypot(x + 8, z - 62) < 6: continue
            house(x, z, int(r.integers(5, 8)), int(r.integers(5, 8)), int(r.integers(1, 4)) + (math.hypot(x, z) < 50), "ns"[int(z < 0) ^ 1] if abs(gz) % 2 else "ew"[int(x > 0)])
    # ---- the stepped temple in the middle of the east side, with a broken ring over a crystal
    tx = 38
    for k in range(6): a.box(tx - 25 + k * 4, 0, -25 + k * 4, tx + 25 - k * 4, k * 3 + 2, 25 - k * 4, WALL); a.box(tx - 25 + k * 4, k * 3 + 2, -25 + k * 4, tx + 25 - k * 4, k * 3 + 2, 25 - k * 4, SLAB)
    for k in range(17):
        x = tx - 28 + int(k * 1.36); a.box(x, 0, -4, x + 2, k + 1, 4, SLAB); a.box(x, k + 2, -4, x + 1, k + 9, 4, "air")
    for k in range(5): a.box(tx - 27 + k * 5, 1, -6, tx - 24 + k * 5, k * 3 + 4, -5, BLACK); a.box(tx - 27 + k * 5, 1, 5, tx - 24 + k * 5, k * 3 + 4, 6, BLACK); a.box(tx - 26 + k * 5, k * 3 + 5, -5, tx - 26 + k * 5, k * 3 + 5, -5, FIRE); a.box(tx - 26 + k * 5, k * 3 + 5, 5, tx - 26 + k * 5, k * 3 + 5, 5, FIRE)
    a.box(tx - 5, 18, -5, tx + 5, 30, 5, "air")
    a.hoop((tx, 32, 0), 13, 1.6, BLACK, "x", 0.12, lambda th: ((th > 0.9) & (th < 1.5)) | ((th > 2.6) & (th < 2.8)), wide=1.6); a.hoop((tx, 32, 0), 11, 0.6, VIOLET, "x", 0.12, lambda th: (th > 0.7) & (th < 1.7), wide=0.6)
    a.fill((tx - 4, 22, -4, tx + 4, 42, 4), lambda X, Y, Z: (np.abs(X - tx) + np.abs(Z)) + np.abs(Y - 32) * 0.45 <= 3.6, STORM)
    for x, z in ((tx - 18, -18), (tx + 18, 18), (tx + 18, -18), (tx - 18, 18)): a.box(x - 1, 9, z - 1, x + 1, 9 + 13, z + 1, OLD); a.spire(x, 23, z, 1.5, 30, BLACK, 4); a.box(x, 21, z, x, 21, z, VIOLET)
    a.box(tx - 3, 3, 12, tx + 3, 8, 26, "air"); a.box(tx - 6, 3, -8, tx + 6, 9, 12, "air"); a.box(tx - 6, 2, -8, tx + 6, 2, 12, SLAB); a.box(tx - 3, 2, 12, tx + 3, 2, 22, SLAB)  # the room inside, from the south
    for k in range(3): a.box(tx - 3, 0, 25 + k, tx + 3, 2 - k, 25 + k, SLAB); a.box(tx - 3, 3 - k, 25 + k, tx + 3, 8, 25 + k, "air")
    for x in (tx - 5, tx + 5):
        for z in (-6, 0, 6): a.box(x, 3, z, x, 9, z, OLD); a.box(x, 7, z, x, 7, z, VIOLET)
    # ---- three towers that nearly reach the clouds
    for (x, z, rad, h) in ((62, -52, 9, 46), (-78, 40, 8, 38), (-14, -84, 7, 33)):
        a.fill((x - rad - 4, 0, z - rad - 4, x + rad + 4, h, z + rad + 4), lambda X, Y, Z: np.maximum(np.maximum(np.abs(X - x), np.abs(Z - z)), (np.abs(X - x) + np.abs(Z - z)) * 0.7071) <= rad + 3 * np.clip(1 - Y / 14.0, 0, 1) ** 2 - 2.0 * (Y > h * 0.6), WALL)
        a.disc(x, 1, z, rad - 3, h - 1, "air", sides=8)
        for y in range(8, h - 4, 8): a.disc(x, y, z, rad + 1 - 2 * (y > h * 0.6), y, IRON if y % 16 else OLD, inner=rad - 1.5 - 2 * (y > h * 0.6), sides=8)
        for y in range(4, h - 6, 8):
            for axis in "xz": a.gate(axis, (x if axis == "x" else z) - rad - 3, (x if axis == "x" else z) + rad + 3, z if axis == "x" else x, y, 1, 5, LIT, "solid")
        a.disc(x, 1, z, rad - 3, h - 1, "air", sides=8)
        a.gate("z", z - rad - 5, z + 1, x, 1, 2, 6)
        a.stair(x, z, 0, (h // 8 - 1) * 8, OLD, IRON)
        a.disc(x, (h // 8 - 1) * 8, z, rad - 3, (h // 8 - 1) * 8, SLAB, inner=1.5, sides=8)
        for k in range(8):
            an = k * math.pi / 4; a.spire(round(x + math.cos(an) * (rad - 1)), h, round(z + math.sin(an) * (rad - 1)), 1.4, h + (12 if k % 2 else 7), BLACK, 4)
    # ---- the wall round it, broken in many places, with a gate at each end of the streets
    gap = noise2(q.w, q.d, 14, "city wall")
    wr = 97
    m = (np.abs(R - wr) <= 1.8)
    top = np.clip(4 + gap * 14, 0, 13).astype(int)
    for y in range(1, 14): q.v[:, G + y][m & (top >= y) & (gap > 0.3)] = V(BLACK if y % 5 else OLD)
    for x, z, axis in ((wr, 0, "x"), (-wr, 0, "x"), (0, wr, "z"), (0, -wr, "z")):
        for s_ in (-1, 1):
            u, w = (x, z + s_ * 11) if axis == "x" else (x + s_ * 11, z)
            a.box(u - 4, 0, w - 4, u + 4, 20 if (x + z + s_) % 3 else 13, w + 4, WALL); a.box(u - 5, 12, w - 5, u + 5, 12, w + 5, OLD)
            for c in range(4): a.spire(u - 4 + 8 * (c & 1), 13, w - 4 + 8 * (c >> 1), 1.3, 28, BLACK, 4) if (x + z + s_) % 3 else None
        b = (x - 2, 1, z - 8, x + 2, 18, z + 8) if axis == "x" else (x - 8, 1, z - 2, x + 8, 18, z + 2)
        a.box(*b, "air"); a.box(b[0], 14, b[2], b[3], 17, b[5], BLACK, "air"); a.gate(axis, (x if axis == "x" else z) - 3, (x if axis == "x" else z) + 3, 0, 1, 7, 16)
        a.box(*((x - 1, 18, 0, x + 1, 18, 0) if axis == "x" else (0, 18, z - 1, 0, 18, z + 1)), STORM)
    # lamps of violet stone along the streets, and black figures without a face in front of the temple
    for k in range(-84, 85, 14):
        for s_ in (-1, 1):
            for x, z in ((k, s_ * 9), (s_ * 8, k)):
                if abs(x - float(run(z))) < 10 or math.hypot(x - tx, z) < 30 or max(abs(x), abs(z)) < 12: continue
                h = 5 if r.random() < 0.7 else 2
                a.box(x, 1, z, x, h, z, OLD); a.box(x, h + 1, z, x, h + 1, z, VIOLET) if h == 5 else None
    for s_ in (-1, 1):
        x, z = 6, s_ * 14
        a.box(x - 3, 1, z - 3, x + 3, 4, z + 3, SLAB); a.box(x - 2, 5, z - 2, x + 1, 13, z + 2, BLACK); a.box(x - 2, 14, z - 3, x + 1, 17, z + 3, BLACK); a.box(x - 1, 18, z - 1, x + 1, 21, z + 1, OLD); a.box(x - 2, 19, z, x - 2, 19, z, VIOLET)
        a.box(x - 4, 5, z - s_ * 3, x - 4, 20, z - s_ * 3, IRON); a.box(x - 3, 13, z - s_ * 3, x - 2, 14, z - s_ * 3, BLACK)
    # ---- time
    ruin = noise2(q.w, q.d, 26, "city ruin")
    lim = np.where(R < 50, 60, 6 + ruin * 34)
    for x, z, rad in ((62, -52, 15), (-78, 40, 14), (-14, -84, 13)): lim = np.where(np.hypot(a.X[:, 0, 0][:, None] - x, a.Z[0, 0][None, :] - z) < rad, 90 if rad != 14 else 34, lim)
    q.crumble(G + lim, rough=5, cell=7, seed=1)
    q.settle((slice(None), slice(G, None), slice(None))); a.finish()
    out = q.v[:, G + 1:].copy()
    q.rubble([BLACK, DARK, ROCK], 0.09, G + 1, 1, None, 3)
    m = np.broadcast_to((R > 101)[:, None, :], out.shape); q.v[:, G + 1:][m] = out[m]
    for x, z, h, rad in ((-20, 30, 9, 2.2), (-24, 34, 6, 1.6), (72, 34, 11, 2.6), (68, 38, 7, 1.8), (18, -70, 8, 2.0), (-70, -30, 10, 2.4), (84, -14, 7, 1.8), (-88, 8, 6, 1.6), (22, 84, 8, 2)): shard(a, x, 1, z, h, rad)
    for x, z, h in ((-18, -22, 12), (14, 38, 14), (-62, 66, 13), (80, 20, 11), (-84, -24, 12), (30, -84, 13)): dead_tree(a, x, 1, z, h)
    for x, y, z, t, g in ((tx, 3, -6, "ancient", "vault"), (62, 32, -48, "ancient", "chest"), (-78, 24, 36, "wild", "crate")):
        a.box(x, y, z, x, y + 1, z, "air"); a.chest(x, y, z, t, g)
    p.pad(100, 34, flags="below")
    p.more["spawn"] = [-90, 0]; p.more["look_ground"] = "storm_soil"


# ------------------------------------------------------------------ the keep whose tower comes out of the clouds
def thorn_keep():
    p = Place("aeris_thorn_keep", "The Thorn Keep", "aeris", 42600, 42990, r=96, kind="ruin", lights=2,
              text="Above the clouds only a black point is to be seen. Below them hangs the rest of it.")
    G = 6
    a = Draw(p, "keep", 151, 108, 151, down=G, sit="below", base=ROCK)
    q, V = a.q, p.num
    n = noise2(q.w, q.d, 18, "keep rock")
    R = np.sqrt(a.X[:, 0, 0][:, None] ** 2 + a.Z[0, 0][None, :] ** 2)
    # a rock in a ring of fire
    for y in range(-G, 11):
        k = R < 47 - y * 1.5 + (n - 0.5) * 12
        q.v[:, G + y][k] = V(ROCK if y % 4 else "basalt")
    moat = (R > 50 + (n - 0.5) * 12) & (R < 62 + (n - 0.5) * 8)
    for y in range(-3, 1): q.v[:, G + y][moat] = V(BLACK) if y == -3 else 1
    q.v[:, G - 3][moat] = V(FIRE)
    for y in range(-6, -3): q.v[:, G + y][moat] = V(DARK)
    a.disc(0, 11, 0, 31, 11, {SLAB: 3, BLACK: 3, DARK: 2})
    a.disc(0, 12, 0, 31, 60, "air")
    # the outer wall, eight-sided, with thorns pointing outward
    a.disc(0, 6, 0, 32, 24, WALL, inner=28, sides=8); a.disc(0, 25, 0, 33, 25, OLD, inner=27, sides=8)
    a.fill((-34, 26, -34, 34, 27, 34), lambda X, Y, Z: (np.abs(np.maximum(np.maximum(np.abs(X), np.abs(Z)), (np.abs(X) + np.abs(Z)) * 0.7071) - 32) < 1) & (np.mod(X + Z, 4) < 2), BLACK)
    for k in range(8):
        an = (k + 0.5) * math.pi / 4; x, z = round(math.cos(an) * 34), round(math.sin(an) * 34)
        a.disc(x, 0, z, 5, 32, WALL, sides=8); a.disc(x, 12, z, 3, 31, "air", sides=8); a.disc(x, 28, z, 6, 28, OLD, inner=4, sides=8)
        a.spire(x, 33, z, 5.5, 33 + (22 if k % 2 else 16), BLACK if k % 3 else "slate_roof", 8)
        a.line((x, 26, z), (x + math.cos(an) * 9, 36, z + math.sin(an) * 9), IRON, 0.9); a.line((x + math.cos(an) * 9, 36, z + math.sin(an) * 9), (x + math.cos(an) * 10, 41, z + math.sin(an) * 10), IRON, 0.4)
        a.box(x, 20, z, x, 20, z, VIOLET)
        ax, az = math.cos(an), math.sin(an)
        a.fill((x - 6, 18, z - 6, x + 6, 23, z + 6), lambda X, Y, Z: (np.abs((X - x) * az - (Z - z) * ax) < 0.8) & ((X - x) * ax + (Z - z) * az > 2), LIT, "solid")
    # the gate to the west, and the broken bridge over the fire
    a.box(-36, 11, -8, -25, 27, 8, WALL); a.gate("x", -38, -24, 0, 12, 4, 11); a.box(-36, 11, -4, -25, 11, 4, SLAB)
    for z in (-8, 8): a.box(-38, 6, z - 2, -30, 34, z + 2, WALL); a.spire(-34, 35, z, 4, 50, BLACK, 4)
    a.box(-36, 24, -1, -36, 26, 1, STORM)
    for k in range(-74, -36):
        y = int(round(np.interp(k, (-74, -64, -48, -37), (0, 4, 9, 11))))
        a.box(k, y - 1 - (abs(k + 56) > 8) * 3, -4, k, y, 4, SLAB if abs(k) % 6 else OLD); a.box(k, y + 1, -4, k, y + 9, 4, "air")
        if abs(k) % 6 < 4: a.box(k, y + 1, -4, k, y + 1, -4, BLACK); a.box(k, y + 1, 4, k, y + 1, 4, BLACK)
    a.fill((-60, 0, -5, -52, 14, 5), lambda X, Y, Z: ((X + 56) / 4.0) ** 2 + ((Z - 3) / 4.5) ** 2 < 1, "air")
    for x in (-65, -47): a.box(x - 2, -4, -4, x + 2, 2 if x < -50 else 7, 4, WALL, "air")
    # the hall and its great tower
    def tower(X, Y, Z, off=0.0):
        k = np.interp(Y, (11, 24, 44, 62, 78, 100), (17, 13, 9.5, 7.5, 5.6, 0.5))
        u, w = np.abs(X - 4), np.abs(Z)
        return np.maximum(np.maximum(u, w), (u + w) * 0.7071) <= k - off
    a.fill((-18, 11, -20, 26, 101, 20), lambda X, Y, Z: tower(X, Y, Z), WALL)
    a.fill((-18, 12, -20, 26, 78, 20), lambda X, Y, Z: tower(X, Y, Z, 2.6), "air")
    for y in (24, 36, 48, 60, 74): a.fill((-18, y, -20, 26, y, 20), lambda X, Y, Z: tower(X, Y, Z, -1.2), OLD); a.fill((-18, y, -20, 26, y, 20), lambda X, Y, Z: tower(X, Y, Z, 2.6), SLAB)
    for k in range(8): # ribs like claws, all the way up
        an = k * math.pi / 4
        f = lambda t: (lambda y: (4 + math.cos(an) * (float(np.interp(y, (0, 24, 44, 62, 78, 100), (24, 14.5, 11, 9, 6.5, 1.0))) + 2.0 * math.sin(t * 18)), y, math.sin(an) * (float(np.interp(y, (0, 24, 44, 62, 78, 100), (24, 14.5, 11, 9, 6.5, 1.0))) + 2.0 * math.sin(t * 18))))(11 + 86 * t)
        a.curve(f, IRON, 90, 0.9)
        for y in (30, 42, 54, 66):
            u = float(np.interp(y, (24, 44, 62, 74), (13, 9.5, 7.5, 6.4))); an2 = an + math.pi / 8
            a.fill((4 + math.cos(an2) * u - 3, y - 3, math.sin(an2) * u - 3, 4 + math.cos(an2) * u + 3, y + 4, math.sin(an2) * u + 3), lambda X, Y, Z: ((X - 4 - math.cos(an2) * u) ** 2 + (Z - math.sin(an2) * u) ** 2 < 4) & (np.abs(Y - y) < 3.5), LIT, "solid")
    a.box(4, 99, 0, 4, 101, 0, STORM)
    a.fill((-6, 60, -10, 14, 74, 10), lambda X, Y, Z: (np.abs(X - 4) + np.abs(Z)) * 1.2 + np.abs(Y - 67) * 0.7 <= 3.5, STORM)
    a.stair(4, 0, 11, 60, OLD, IRON)
    a.gate("x", -18, -4, 0, 12, 3, 10); a.box(-18, 11, -3, -4, 11, 3, SLAB)
    # broken arches in the yard, and one that leads nowhere
    a.hoop((0, 12, 24), 9, 1.2, BLACK, "z", 0, lambda th: (th > 1.7) & (th < 2.5), wide=1); a.hoop((0, 12, -24), 9, 1.2, OLD, "z", 0, lambda th: (th > 0.3) & (th < 1.1), wide=1)
    for x, z, h, rad in ((-20, 14, 7, 1.8), (-16, 18, 4, 1.2), (20, -16, 6, 1.6), (44, 20, 12, 2.6), (38, 28, 8, 2), (-20, 46, 11, 2.4), (10, -46, 9, 2.2)): shard(a, x, 11 if math.hypot(x, z) < 30 else 1, z, h, rad)
    lim = np.where((a.X[:, 0, 0][:, None] > 16) & (np.abs(a.Z[0, 0][None, :] - 22) < 22), G + 20, 300)
    q.crumble(lim, rough=8, cell=7, seed=4)
    q.settle((slice(None), slice(G + 11, None), slice(None))); a.finish()
    q.rubble([BLACK, DARK, ROCK], 0.10, G + 12, 1, (a.cx - 24, a.cz - 24, a.cx + 24, a.cz + 24), 3)
    a.box(0, 61, 5, 0, 62, 5, "air"); a.chest(0, 61, 5, "ancient", "vault"); a.box(-10, 12, 9, -10, 13, 9, "air"); a.chest(-10, 12, 9, "ancient")
    p.pad(68, 26, flags="below")
    p.more["spawn"] = [-72, 0]; p.more["look_ground"] = "storm_soil"


# ------------------------------------------------------------------ a gate that broke while it was open
def broken_ring():
    p = Place("aeris_broken_ring", "The Broken Ring", "aeris", 42200, 40884, r=60, kind="monument", lights=1,
              text="Whatever it opened, it opened too far. The pieces have not come down yet.")
    G = 5
    a = Draw(p, "ring", 97, 48, 97, down=G, sit="below", base=ROCK)
    n = noise2(97, 97, 10, "ring floor")
    R = np.sqrt(a.X[:, 0, 0][:, None] ** 2 + a.Z[0, 0][None, :] ** 2)
    for k in range(3): a.fill((-44, -G, -44, 44, k, 44), lambda X, Y, Z, k=k: (np.sqrt(X * X + Z * Z) <= 42 - k * 5 + (n[:, None, :][X[:, 0, 0] + a.cx][:, :, Z[0, 0] + a.cz] - 0.5) * 5), {BLACK: 3, DARK: 3, ROCK: 2} if k < 2 else {SLAB: 4, BLACK: 2, DARK: 2})
    a.fill((-44, 3, -44, 44, 42, 44), lambda X, Y, Z: X * X + Z * Z < 36 ** 2, "air")
    for r0 in (28, 20): a.disc(0, 2, 0, r0, 2, VIOLET if r0 == 20 else OLD, inner=r0 - 0.9)
    for k in range(12): an = k * math.pi / 6; a.line((math.cos(an) * 20, 2, math.sin(an) * 20), (math.cos(an) * 28, 2, math.sin(an) * 28), VIOLET if k % 3 == 0 else OLD, 0.4)
    gone = lambda th: ((th > 0.75) & (th < 1.35)) | ((th > 2.35) & (th < 2.65)) | ((th > -0.35) & (th < -0.15))
    a.hoop((0, 20, 0), 18, 2.4, BLACK, "x", 0.0, gone, wide=2.6); a.hoop((0, 20, 0), 15.4, 0.6, VIOLET, "x", 0.0, gone, wide=1); a.hoop((0, 20, 0), 20.6, 0.7, IRON, "x", 0.0, gone, wide=3)
    for k in range(20):
        th = k * math.pi / 10 - math.pi
        if not gone(np.array(th)) and k % 2 == 0: a.line((0, 20 + math.sin(th) * 20, math.cos(th) * 20), (0, 20 + math.sin(th) * 24.5, math.cos(th) * 24.5), IRON, 0.8)
    for th, d, up, s_ in ((1.05, 25, 2, 2.4), (0.85, 30, 0, 1.7), (1.3, 31, 4, 1.5), (2.5, 27, 2, 2.0), (2.4, 33, 1, 1.4), (-0.25, 26, 1, 1.6)): # pieces that hang where they flew
        y, z = min(39, 20 + math.sin(th) * d + up), math.cos(th) * d; x = 5 * math.sin(d)
        a.fill((x - 4, y - 4, z - 4, x + 4, y + 4, z + 4), lambda X, Y, Z: np.abs(X - x) * 1.1 + np.abs(Y - y) * 0.9 + np.abs(Z - z) <= s_ * 1.7, BLACK); a.box(round(x), round(y), round(z - s_ * 1.7), round(x), round(y), round(z - s_ * 1.7) + 1, VIOLET)
    for s_ in (-1, 1): a.box(-4, 3, s_ * 13, 4, 6, s_ * 20, WALL); a.box(-5, 3, s_ * 12, 5, 3, s_ * 21, OLD)
    for k in range(10):
        an = (k + 0.5) * math.pi / 5; x, z = round(math.cos(an) * 33), round(math.sin(an) * 33); h = (18, 8, 14, 5, 20, 11, 16, 4, 13, 19)[k]
        a.spire(x, 2, z, 3.2, 2 + h, BLACK if k % 2 else OLD, 8, 0.6); a.box(x, 2 + h, z, x, 3 + h, z, VIOLET) if h > 12 else None
    for x, z, h, rad in ((12, 22, 8, 2), (15, 25, 5, 1.4), (-18, -20, 7, 1.8), (22, -14, 6, 1.6)): shard(a, x, 3, z, h, rad)
    a.q.rubble([BLACK, DARK, ROCK], 0.08, G + 3, 1, (a.cx - 26, a.cz - 26, a.cx + 26, a.cz + 26), 2)
    a.box(3, 3, 9, 3, 4, 9, "air"); a.chest(3, 3, 9, "ancient")
    p.pad(43, 22, flags="below")
    p.more["spawn"] = [-40, 0]; p.more["look_ground"] = "storm_soil"


# ------------------------------------------------------------------ a harbour on the black sea
def black_harbour():
    p = Place("aeris_black_harbour", "Lanternless Quay", "aeris", 41200, 44420, r=88, kind="ruin", lights=1,
              text="A lighthouse for ships that had to find their way without a sky.")
    G = 14
    a = Draw(p, "quay", 141, 74, 111, down=G, sit="fixed", y=27, base=ROCK)
    q = a.q
    W = -3 # the water, counted from the quay
    # the quay runs from the shore (east) out into the sea (west)
    a.box(-10, -G, -9, 66, 0, 9, WALL); a.box(-10, 0, -9, 66, 0, 9, {SLAB: 4, DARK: 3}); a.box(-10, 1, -9, 66, 30, 9, "air")
    a.box(-10, 1, -9, 44, 1, -9, BLACK); a.box(-10, 1, 9, 44, 1, 9, BLACK)
    for x in range(-8, 46, 6): a.box(x, 1, -9, x, 2, -9, OLD); a.box(x, 1, 9, x, 2, 9, OLD)
    # the lighthouse at its end
    L = -30
    a.fill((L - 22, -G, -22, L + 22, 0, 22), lambda X, Y, Z: np.sqrt((X - L) ** 2 + Z ** 2) <= 19 - Y * 0.25, WALL); a.disc(L, 0, 0, 19, 0, {SLAB: 4, DARK: 3}); a.disc(L, 1, 0, 19, 50, "air")
    wide = lambda Y: np.interp(Y, (0, 6, 40, 44), (11, 8.5, 5.2, 7.0))
    a.fill((L - 12, 1, -12, L + 12, 44, 12), lambda X, Y, Z: np.sqrt((X - L) ** 2 + Z ** 2) <= wide(Y), {BLACK: 6, DARK: 2}); a.fill((L - 12, 1, -12, L + 12, 43, 12), lambda X, Y, Z: np.sqrt((X - L) ** 2 + Z ** 2) <= 3.5, "air")
    for y in (12, 24, 36): a.fill((L - 12, y, -12, L + 12, y + 1, 12), lambda X, Y, Z: np.abs(np.sqrt((X - L) ** 2 + Z ** 2) - wide(Y)) <= 0.9, OLD)
    for y in (7, 18, 30):
        for axis in "xz": a.gate(axis, (L if axis == "x" else 0) - 12, (L if axis == "x" else 0) + 12, 0 if axis == "x" else L, y, 1, 4, PANE, "solid")
    a.fill((L - 12, 1, -12, L + 12, 43, 12), lambda X, Y, Z: np.sqrt((X - L) ** 2 + Z ** 2) <= 3.5, "air")
    a.gate("x", L, L + 13, 0, 1, 1, 5)
    q.spiral(L + a.cx, a.cz, G, G + 44, OLD, 1, IRON); a.disc(L, 44, 0, 7, 44, SLAB, inner=2.6)
    a.disc(L, 45, 0, 7, 45, IRON, inner=6)
    for k in range(6): an = k * math.pi / 3; a.box(round(L + math.cos(an) * 4.6), 45, round(math.sin(an) * 4.6), round(L + math.cos(an) * 4.6), 51, round(math.sin(an) * 4.6), IRON)
    a.disc(L, 48, 0, 1.6, 50, STORM); a.disc(L, 52, 0, 6, 52, OLD); a.spire(L, 53, 0, 5, 59, BLACK, 0)
    # piers of black wood to both sides, half of them gone
    for s_ in (-1, 1):
        for i, x in enumerate((-4, 14, 32)):
            far = (44, 30, 38)[i] if s_ > 0 else (26, 42, 32)[i]
            for z in range(9, far):
                if noise2(1, 60, 5, ("pier", s_, i))[0, z] < 0.3 and z > 16: continue
                a.box(x - 2, -1, s_ * z, x + 2, -1, s_ * z, "duskwood_planks"); a.box(x - 2, 0, s_ * z, x + 2, 5, s_ * z, "air")
                if z % 6 == 0:
                    for u in (-2, 2): a.box(x + u, -G, s_ * z, x + u, 0, s_ * z, "duskwood_log")
    # a ship that never left: its hull on its side against the pier
    for z in range(16, 42):
        t = (z - 29) / 13.0; w = 5.5 * math.sqrt(max(0, 1 - t * t * 0.9))
        a.fill((18, W - 5, z, 32, W + 7, z), lambda X, Y, Z: (np.abs(np.sqrt(((X - 23.5) / 1.0) ** 2 + ((Y - W - 3.5) / 1.1) ** 2) - w) < 0.9) & (Y <= W + 4) & ((z % 3 == 0) | (Y < W + 2)), "duskwood_planks")
    a.line((23, W, 27), (29, W + 16, 24), "duskwood_log", 0.6)
    # storehouses on the shore, their roofs fallen in
    for x, z, w, d, h in ((56, -26, 8, 11, 10), (54, 28, 7, 12, 8), (36, -24, 6, 8, 7)):
        a.box(x - w - 1, -G, z - d - 1, x + w + 1, 0, z + d + 1, WALL); a.box(x - w, 1, z - d, x + w, h, z + d, BLACK); a.box(x - w + 1, 1, z - d + 1, x + w - 1, h + 8, z + d - 1, "air")
        s_ = 1 if z < 0 else -1
        a.gate("z", *sorted((z + s_ * d - 1, z + s_ * d + 1)), x, 1, 2, 6)
        for k in range(z - d + 3, z + d - 2, 5):
            for x_ in (x - w, x + w): a.box(x_, 3, k, x_, 5, k + 1, PANE)
        for k in range(z - d, z + d + 1, 4): a.line((x - w, h, k), (x, h + 5, k), "duskwood_log", 0.4); a.line((x + w, h, k), (x, h + 5, k), "duskwood_log", 0.4)
        a.box(x - 2, -2, s_ * -9, x + 2, 0, z + s_ * d, SLAB, "air")
    cap = noise2(q.w, q.d, 9, "quay ruin")
    q.crumble(np.where(a.X[:, 0, 0][:, None] > 26, G + 4 + cap * 14, 300), rough=3, cell=6, seed=1)
    q.swap([BLACK], DARK, 0.2, 8, 1, rough=0.1)
    for x, z, h, rad in ((64, 6, 7, 1.8), (48, -8, 5, 1.4), (-42, 12, 8, 2)): shard(a, x, 1, z, h, rad)
    a.box(L + 4, 45, 3, L + 4, 46, 3, "air"); a.chest(L + 4, 45, 3, "ancient"); a.box(56, 1, -32, 56, 2, -32, "air"); a.chest(56, 1, -32, "shipwreck"); a.box(52, 1, 34, 52, 2, 34, "air"); a.chest(52, 1, 34, "wild", "crate")
    p.pad(30, 24, y=27, at=(58, 0), flags="below")
    p.more["spawn"] = [60, 0]; p.more["look_ground"] = "storm_soil"


for f in (sunless_city, thorn_keep, broken_ring, black_harbour): f()
