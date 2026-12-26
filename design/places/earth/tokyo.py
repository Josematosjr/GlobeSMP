"""Tokyo: the crossing under the screens, an elevated railway with a train still at the platform, signs up every wall, a lattice tower,
a tower of capsules, an alley of tiny bars and a shrine among cedars. The rain got in, and then the trees."""
from town import *
from city import Building, street_things

p = Place("earth_tokyo", "Tokyo", "earth", lat=35.68, lon=139.76, shift=(-30, -10), r=205, kind="city", loot="city", lights=40,
          text="The green man still walks every ninety seconds. Everybody waited for him, right up to the end.")
W, D, H, S = 340, 320, 132, 14
a = p.piece("city", W, H, D, sit="fixed", y=99 - S, base="stone")
a.either = True
V = p.num
r = rng("tokyo")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
CX, CZ = 160, 150                       # the crossing
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (noise2(W, D, 40, "ta") - 0.5) * 50 + (noise2(W, D, 8, "tb") - 0.5) * 10
town = (edge > 16) & (np.minimum(X, W - 1 - X) + np.minimum(Z, D - 1 - Z) > 26)      # no crumbs in the corners
RAIL = lambda x: 98 + 14 * np.sin((x - 40) / 58.0)
park = np.hypot((X - 62) / 1.1, Z - 246) < 48 + (noise2(W, D, 20, "tp") - 0.5) * 10
sq = np.hypot(X - 276, Z - 246) < 30     # where the tower stands
main = (np.abs(Z - CZ - 6 * np.sin(X / 70)) < 5.5) | (np.abs(X - CX) < 5.5) | ((np.abs((X - CX) - (Z - CZ) * 0.8) < 5) & (Z < CZ) & (Z > 20))
main |= (np.abs(X - CX) < 17) & (np.abs(Z - CZ) < 15)
lane = np.zeros((W, D), bool)
for z in (52, 196, 240, 284): lane |= np.abs(Z - z - 3 * np.sin(X / 40 + z)) < 2.6
for x in (50, 104, 214, 262, 308): lane |= np.abs(X - x - 3 * np.sin(Z / 44 + x)) < 2.6
road = (main | lane) & town & ~park & ~sq
walk = np.zeros((W, D), bool)
for u in range(-3, 4):
    for v in range(-3, 4): walk |= np.roll(np.roll(road, u, 0), v, 1)
walk &= town & ~road & ~park
for y in range(0, S + 1): a.v[:, y][town] = V("stone" if y < S - 1 else "dirt")
for y in range(S + 1, S + 14): a.v[:, y][town] = 1
def lay(m, name, y=S): a.v[:, y][m] = V(name)
lay(town, "grass_block"); lay(town & ~park & (noise2(W, D, 6, "tg") > 0.42), "pavement"); lay(walk, "pavement"); lay(road, "asphalt"); lay(sq & town, "pavement")
zebra = (np.abs(X - CX) < 17) & (np.abs(Z - CZ) < 15)
lay(zebra & (((np.abs(X - CX) > 11) & (Z.astype(int) % 4 < 2)) | ((np.abs(Z - CZ) > 9) & (X.astype(int) % 4 < 2)) | ((np.abs(np.abs(X - CX) - np.abs(Z - CZ)) < 2.5) & ((X + Z).astype(int) % 4 < 2))) & road, "white_steel")
lay(road & ~zebra & (np.abs(Z - CZ - 6 * np.sin(X / 70)) < 0.6) & (X.astype(int) % 6 < 3), "asphalt_line"); lay(road & ~zebra & (np.abs(X - CX) < 0.6) & (Z.astype(int) % 6 < 3), "asphalt_line")
rail = np.abs(Z - RAIL(X)) < 7
taken = ~town | road | walk | park | sq | rail


def take(x, z, w, d, m=1): taken[max(0, x - m):x + w + m, max(0, z - m):z + d + m] = True


NEON = (("container_red", "lamp"), ("black_iron", "station_violet"), ("container_blue", "azure_lamp"), ("black_iron", "amber_lamp"), ("white_steel", "container_red"), ("container_yellow", "black_iron"), ("container_green", "lamp"), ("black_iron", "azure_lamp"), ("purple_wool", "lamp"))


def sign(x, y, z, axis, h, seed, wide=2):
    """An upright sign on a wall: a coloured board, strokes of light on it."""
    s = rng("neon", seed); back, glow = NEON[int(s.integers(0, len(NEON)))]; dead = s.random() < 0.35
    x1, z1 = (x + wide, z) if axis == "x" else (x, z + wide)
    if x < 1 or z < 1 or x1 >= W - 1 or z1 >= D - 1: return
    a.box(x, y, z, x1, y + h, z1, back)
    for yy in range(y + 1, y + h):
        if (yy - y) % 4 == 0: continue
        for k in range(wide + 1):
            if s.random() < 0.5: u, w = (x + k, z) if axis == "x" else (x, z + k); a.box(u, yy, w, u, yy, w, "white_steel" if dead else glow)


def screen(x, y, z, axis, w, h, seed, on=True):
    """A wall of video. Some still play."""
    n = noise2(w, h, 5, ("scr", seed)); col = ["station_violet", "azure_lamp", "purple_glass", "blue_glass", "amber_lamp"] if on else ["black_iron", "tower_glass", "office_window", "black_iron", "dark_concrete"]
    for i in range(w):
        for j in range(h):
            u, v = (x + i, z) if axis == "x" else (x, z + i); a.box(u, y + j, v, u, y + j, v, col[int(np.clip(n[i, j] * 5, 0, 4))])
    if axis == "x": a.box(x - 1, y - 1, z, x + w, y - 1, z, "black_iron"); a.box(x - 1, y + h, z, x + w, y + h, z, "black_iron")
    else: a.box(x, y - 1, z - 1, x, y - 1, z + w, "black_iron"); a.box(x, y + h, z - 1, x, y + h, z + w, "black_iron")


def put(x, z, w, d, fl, style, seed, open_=1, ruin=0.35, lit=0.05):
    b = Building(p, w, d, fl, style, seed, open_, ruin, lit); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete"); take(x, z, w, d, 2); return b.top


# ---- the four corners of the crossing
t = put(181, 168, 24, 24, 13, "glass", 1, 2, 0.2); screen(183, S + 9, 167, "x", 20, 14, 1); sign(180, S + 26, 170, "z", 22, 1)
t = put(114, 168, 26, 22, 9, "slab", 2, 2, 0.3); screen(141, S + 9, 170, "z", 17, 11, 2, False); sign(118, S + 10, 167, "x", 20, 2, 3)
t = put(181, 114, 22, 18, 16, "deco", 3, 1, 0.25); screen(183, S + 10, 133, "x", 16, 12, 3); sign(180, S + 8, 116, "z", 26, 3)
a.cyl(130, S + 1, 122, 9, S + 34, "white_steel"); a.cyl(130, S + 1, 122, 7.6, S + 33, "air"); a.cyl(130, S + 34, 122, 9.6, S + 35, "container_red"); take(120, 112, 21, 21)   # a round shop tower
for y in range(S + 7, S + 34, 5): a.cyl(130, y, 122, 7.6, y, "polished_granite"); a.cyl(130, y + 1, 122, 9.2, y + 3, "tower_glass", inner=8); a.cyl(130, y + 1, 122, 9.2, y + 1, "white_steel", inner=8)
a.spiral(130, 122, S, S + 32, "polished_granite", 1, "white_steel", floors=range(S + 7, S + 33, 5)); a.box(130, S + 1, 129, 131, S + 3, 132, "air"); screen(126, S + 14, 132, "x", 9, 14, 4)

# ---- the tower: four curved legs, red and white, two decks
tx, tz, th = 276, 246, 104
half = lambda y: 2.2 + 14.5 * max(0.0, 1 - y / 84) ** 1.7
for y in range(0, th):
    q = half(y); band = "girder_red" if (y // 14) % 2 == 0 else "white_steel"
    for sx in (-1, 1):
        for sz in (-1, 1):
            u, v = round(tx + sx * q), round(tz + sz * q); t = 1 if y < 40 else 0; a.box(min(u, u - sx * t), S + 1 + y, min(v, v - sz * t), max(u, u - sx * t), S + 1 + y, max(v, v - sz * t), band)
    if y % 7 == 6: k = round(q); a.walls(tx - k, S + 1 + y, tz - k, tx + k, S + 1 + y, tz + k, band)
    if y < 84:       # crossed bars between the legs
        f = abs((y % 14) - 7) / 7 * 2 - 1
        for s in (-1, 1):
            for e in (-1, 1): u = round(q * f * e); a.box(tx + u, S + 1 + y, tz + s * round(q), tx + u, S + 1 + y, tz + s * round(q), band); a.box(tx + s * round(q), S + 1 + y, tz + u, tx + s * round(q), S + 1 + y, tz + u, band)
a.box(tx, S + th, tz, tx, min(H - 2, S + th + 9), tz, "white_steel"); a.box(tx, S + 100, tz, tx, S + 100, tz, "lamp")
for y0, R in ((44, 9), (72, 5)):
    a.box(tx - R, S + y0, tz - R, tx + R, S + y0, tz + R, "metal_panel"); a.walls(tx - R, S + y0 + 1, tz - R, tx + R, S + y0 + 5, tz + R, "tower_glass"); a.box(tx - R + 1, S + y0 + 1, tz - R + 1, tx + R - 1, S + y0 + 5, tz + R - 1, "air"); a.box(tx - R, S + y0 + 6, tz - R, tx + R, S + y0 + 6, tz + R, "white_steel"); a.walls(tx - R, S + y0 + 1, tz - R, tx + R, S + y0 + 1, tz + R, "white_steel"); a.box(tx + R - 1, S + y0 + 5, tz + R - 1, tx + R - 1, S + y0 + 5, tz + R - 1, "lamp")
a.box(tx - 2, S + 1, tz - 2, tx + 2, S + 72, tz + 2, "air"); a.spiral(tx, tz, S, S + 72, "white_steel", 1, "girder_red", floors=(S + 16, S + 30, S + 44, S + 58, S + 72))
a.room(tx - 8, S, tz + 5, tx + 8, S + 5, tz + 13, "red_brick_old", "polished_granite", "dark_concrete"); a.box(tx - 1, S + 1, tz + 13, tx + 1, S + 3, tz + 13, "air"); a.box(tx - 1, S + 1, tz + 3, tx + 1, S + 3, tz + 5, "air"); a.box(tx - 6, S + 2, tz + 13, tx - 3, S + 4, tz + 13, "tower_glass"); a.box(tx + 3, S + 2, tz + 13, tx + 6, S + 4, tz + 13, "tower_glass")

# ---- the railway on its arches, the station and the train that stopped there
L = S + 9
for x in range(0, W):
    z = int(round(RAIL(x)))
    if not town[x, min(D - 1, z)] or edge[x, z] < 18: continue
    gap = 226 < x < 238                    # a piece that came down
    if not gap: a.box(x, L, z - 4, x, L, z + 4, "old_concrete"); a.box(x, L + 1, z - 4, x, L + 1, z - 4, "white_steel"); a.box(x, L + 1, z + 4, x, L + 1, z + 4, "white_steel"); [a.box(x, L + 1, z + k, x, L + 1, z + k, "rusty_steel") for k in (-3, -1, 1, 3)]
    else: y = S + 1 + abs(x - 232) // 2 + (x % 3 == 0); a.box(x, S + 1, z - 4, x, y, z + 4, "old_concrete"); a.holes(0.4, 3, x, (slice(x, x + 1), slice(S + 2, L), slice(z - 4, z + 5)))
    if x % 12 == 0 and not gap and not road[x, z]: a.box(x - 1, S + 1, z - 3, x + 1, L - 1, z + 3, "old_concrete"); a.box(x - 1, S + 1, z - 1, x + 1, S + 5, z + 1, "air")
sx0, sx1 = 172, 216
for x in range(sx0, sx1 + 1):
    z = int(round(RAIL(x))); a.box(x, L + 1, z - 10, x, L + 2, z - 5, "old_concrete"); a.box(x, L, z - 10, x, L, z - 5, "old_concrete"); a.box(x, L + 2, z - 5, x, L + 2, z - 5, "container_yellow"); a.box(x, L + 8, z - 11, x, L + 8, z + 5, "white_steel"); a.box(x, L + 3, z - 11, x, L + 4, z - 11, "tower_glass" if x % 5 else "white_steel")
    a.box(x, L + 3, z - 10, x, L + 7, z - 5, "air")
    if x % 11 == 0: a.box(x, S + 1, z - 9, x, L - 1, z - 9, "old_concrete"); a.box(x, L + 3, z - 8, x, L + 7, z - 8, "white_steel"); a.box(x, L + 7, z - 7, x, L + 7, z - 7, "lamp")
for k in range(3):                         # carriages
    x0 = 170 + k * 17
    for x in range(x0, x0 + 16):
        z = int(round(RAIL(x))) - 2; end = x in (x0, x0 + 15)
        a.box(x, L + 2, z - 2, x, L + 6, z + 1, "white_steel" if end else "air"); a.box(x, L + 2, z - 2, x, L + 2, z + 1, "metal_panel"); a.box(x, L + 6, z - 2, x, L + 6, z + 1, "white_steel")
        for e in (z - 2, z + 1): a.box(x, L + 3, e, x, L + 5, e, "white_steel"); a.box(x, L + 3, e, x, L + 3, e, "container_green"); (a.box(x, L + 4, e, x, L + 5, e, "glass") if (x - x0) % 4 else None)
        if (x - x0) in (4, 5, 11, 12): a.box(x, L + 3, z - 2, x, L + 5, z - 2, "air")
sz = int(round(RAIL(168)))
n = L + 2 - S; x0 = 171 - n
a.flight(x0, S + 1, sz - 7, 1, 0, n, "old_concrete", 2, 1, S + 1); a.box(171, L + 3, sz - 9, 173, L + 6, sz - 5, "air"); take(x0 - 2, sz - 12, 60, 16)
zz = int(round(RAIL(171)));  a.box(171, L + 2, min(sz, zz) - 9, 172, L + 2, max(sz, zz) - 5, "old_concrete")

# ---- capsules: little rooms bolted to two shafts, each with one round eye
def capsules(x, z, h, seed):
    s = rng("cap", seed); a.box(x, S + 1, z, x + 6, S + h + 6, z + 6, "dark_concrete"); a.box(x + 1, S + 1, z + 1, x + 5, S + h + 1, z + 5, "air"); a.spiral(x + 3, z + 3, S, S + h, "old_steel", 1, "girder_steel", floors=(S + h,)); a.box(x + 3, S + 1, z, x + 3, S + 3, z, "air")
    for y in range(S + 5, S + h, 5):
        for dx, dz, ox, oz in ((-5, 0, 0, 1), (7, 1, 0, -1), (0, 7, 1, 0), (1, -5, -1, 0)):
            if s.random() < 0.16: continue
            u, v = x + dx + ox * ((y // 5) % 3), z + dz + oz * ((y // 5) % 3); a.box(u, y, v, u + 4, y + 3, v + 4, "white_steel" if s.random() < 0.85 else "rusty_steel"); a.box(u + 1, y + 1, v + 1, u + 3, y + 2, v + 3, "air")
            ex, ez = (u if dx < 0 else u + 4 if dx > 6 else u + 2), (v if dz < 0 else v + 4 if dz > 6 else v + 2); a.box(ex, y + 1, ez, ex, y + 2, ez, "cottage_window_lit" if s.random() < 0.12 else "tower_glass")
    y = S + 5 * (h // 5 - 1); return x + 3, S + h + 1, z + 1
cap = capsules(70, 62, 46, 1); capsules(84, 66, 36, 2); take(62, 54, 36, 28)

# ---- an alley of bars, each big enough for five people
for k in range(9):
    for side in (0, 1):
        x, z = 66 + k * 6, 170 if side == 0 else 181
        if taken[x:x + 6, z:z + 7].mean() > 0.4: continue
        s = rng("bar", k, side); wall = s.choice(["dark_beam", "spruce_planks", "driftwood", "red_brick_old"]); h = int(s.integers(4, 9))
        a.box(x, S, z, x + 5, S + 1 + h, z + 6, str(wall)); a.box(x + 1, S + 1, z + 1, x + 4, S + 3, z + 5, "air"); f = z + 6 if side == 0 else z; a.box(x + 2, S + 1, f, x + 2, S + 2, f, "air"); a.box(x + 4, S + 2, f, x + 4, S + 2, f, "cottage_window_lit" if s.random() < 0.5 else "cottage_window")
        a.box(x + 4, S + 1, z + 2, x + 4, S + 1, z + 4, "spruce_planks"); o = 1 if side == 0 else -1; a.box(x, S + 4, f + o, x + 5, S + 4, f + o, ("awning_red", "awning_blue", "dark_beam")[k % 3]); a.box(x + 4, S + 3, f + o, x + 4, S + 3, f + o, "paper_lantern"); a.box(x, S + 2 + h, z, x + 5, S + 2 + h, z + 6, "roof_slate" if k % 2 else "rusty_steel")
a.box(64, S, 177, 122, S, 180, "path_stones"); a.box(64, S + 1, 178, 122, S + 3, 179, "air"); take(64, 168, 58, 22); rope_lights(a, (66, S + 7, 179), (118, S + 7, 179), 1, 4)

# ---- the shrine in the cedars
def torii(z, w, h, t):
    x = 62; a.box(x - w, S + 1, z - t, x - w + t, S + h, z, "red_lacquer"); a.box(x + w - t, S + 1, z - t, x + w, S + h, z, "red_lacquer"); a.box(x - w, S + h - 2 - t, z - t, x + w, S + h - 2 - t, z, "red_lacquer"); a.box(x - w - 3, S + h, z - t, x + w + 3, S + h, z, "red_lacquer"); a.box(x - w - 4, S + h + 1, z - t - 1, x + w + 4, S + h + 1, z + 1, "dark_beam")
a.box(60, S, 198, 64, S, 262, "path_stones"); torii(204, 8, 15, 2); [torii(z, 4, 7, 0) for z in (214, 220, 226)]
for z in range(208, 246, 6): [(a.box(u, S + 1, z, u, S + 2, z, "stone"), a.box(u, S + 3, z, u, S + 3, z, "paper_lantern" if z % 4 else "stone")) for u in (57, 67)]
a.box(48, S, 248, 76, S + 2, 270, "grey_ashlar"); a.flight(62, S + 2, 247, 0, -1, 2, "grey_ashlar", 3, -1, S + 1); a.room(53, S + 2, 252, 71, S + 8, 266, "red_lacquer", "spruce_planks"); a.windows(53, S + 4, 252, 71, S + 6, 266, "cottage_window", 1, 2, 2); a.box(60, S + 3, 252, 64, S + 6, 252, "air"); a.hip(53, S + 9, 252, 71, 266, "green_copper", 4, 1, 4); a.hip(57, S + 15, 256, 67, 262, "green_copper", 1); a.box(62, S + 3, 263, 62, S + 5, 263, "gold_block"); a.box(56, S + 7, 260, 56, S + 7, 260, "paper_lantern"); a.box(68, S + 7, 260, 68, S + 7, 260, "paper_lantern")
y = S + 1; gx, gz = 94, 256            # five roofs
a.box(gx - 8, S, gz - 8, gx + 8, S, gz + 8, "grey_ashlar")
for k in range(5): w = 6 - k // 2 - (k > 3); a.room(gx - w, y, gz - w, gx + w, y + 5, gz + w, "red_lacquer", "spruce_planks"); a.windows(gx - w, y + 2, gz - w, gx + w, y + 3, gz + w, "plaster_white", 2, 2, 2); a.hip(gx - w, y + 5, gz - w, gx + w, gz + w, "roof_slate", 3, 1, 2); y += 7
a.box(gx, y, gz, gx, y + 9, gz, "gold_block"); a.box(gx - 2, S + 2, gz - 2, gx + 2, y - 2, gz + 2, "air"); a.spiral(gx, gz, S + 1, S + 29, "spruce_planks", 1, "dark_beam", floors=[S + 8, S + 15, S + 22, S + 29]); a.box(gx, S + 2, gz - 6, gx, S + 4, gz - 6, "air"); a.flight(gx, S + 1, gz - 7, 0, -1, 1, "grey_ashlar", 1)
for k in range(46):
    u, v = int(r.integers(16, 110)), int(r.integers(202, 292))
    if park[u, v] and (a.v[max(0, u - 2):u + 3, S + 1:S + 9, v - 2:v + 3] < 2).all() and abs(u - 62) > 6: (a.pine(u, S + 1, v, int(r.integers(12, 24))) if k % 4 else a.tree(u, S + 1, v, 0.9, "cherry_log", "cherry_leaves", k))
take(80, 240, 30, 30)

# ---- everything else: narrow, tall, shoulder to shoulder
lots = []
for k in range(5200):
    w, d = int(r.integers(11, 21)), int(r.integers(11, 20)); x, z = int(r.integers(8, W - w - 8)), int(r.integers(8, D - d - 8))
    if taken[x:x + w, z:z + d].any(): continue
    near = np.hypot(x + w / 2 - CX, z + d / 2 - CZ); fl = int(np.clip(17 - near / 13 + r.normal(0, 3), 2, 22)); st = str(r.choice(["glass", "slab", "slab", "deco"])) if fl > 5 else str(r.choice(["brick", "slab"]))
    top = put(x, z, w, d, fl, st, 100 + k, 1 if r.random() < 0.6 else 0, float(r.choice([0.15, 0.3, 0.5])), 0.06); lots.append((x, z, w, d, top))
    if near < 125:
        for q in range(1 + (near < 80) * 2):
            h = int(min(top - 8, r.integers(8, 26)))
            if h < 6: continue
            y = S + 7 + int(r.integers(0, max(1, top - h - 7))); side = int(r.integers(0, 4)); o = int(r.integers(0, max(1, (w if side < 2 else d) - 4)))
            if side == 0: sign(x + o, y, z - 1, "x", h, k * 7 + q)
            if side == 1: sign(x + o, y, z + d, "x", h, k * 7 + q)
            if side == 2: sign(x - 1, y, z + o, "z", h, k * 7 + q)
            if side == 3: sign(x + w, y, z + o, "z", h, k * 7 + q)
    a.v[x:x + w, S + 1:top + 1, z:z + d][a.v[x:x + w, S + 1:top + 1, z:z + d] == V("old_concrete")] = V(("old_concrete", "plaster_white", "sandstone", "polished_granite", "plaster_cream", "ochre_bricks", "white_steel")[k % 7])
    if len(lots) > 64: break
print("   ", len(lots), "lots")
TILE = ("plaster_white", "sandstone", "red_brick_old", "white_steel", "polished_granite", "container_blue", "container_green", "plaster_rose", "plaster_blue", "plaster_cream", "ochre_bricks", "dark_concrete")
def pencil(x, z, w, d, fl, seed, face):
    """A building as narrow as its plot: one shop below, one window band a floor, stairs nobody could have carried a piano up."""
    s = rng("pencil", seed); wall = TILE[int(s.integers(0, len(TILE)))]; h = fl * 4; a.box(x, S, z, x + w - 1, S + h + 1, z + d - 1, wall); lit = int(s.integers(0, fl * 3))
    for f in range(fl):
        y = S + 2 + f * 4
        for k in range(1, (w if face in "ns" else d) - 1):
            if f == 0 or (s.integers(0, 5) == 0): continue
            u, v = {"n": (x + k, z), "s": (x + k, z + d - 1), "w": (x, z + k), "e": (x + w - 1, z + k)}[face]; a.box(u, y, v, u, y + 1, v, "cottage_window_lit" if f == lit else "office_window")
            u, v = {"s": (x + k, z), "n": (x + k, z + d - 1), "e": (x, z + k), "w": (x + w - 1, z + k)}[face]
            if k % 3 == 1: a.box(u, y, v, u, y + 1, v, "office_window")
    a.box(x + 1, S + 1, z + 1, x + w - 2, S + 4, z + d - 2, "air"); m = (w if face in "ns" else d) // 2
    o = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}[face]; q = {"n": (x + 1, z, x + w - 2, z), "s": (x + 1, z + d - 1, x + w - 2, z + d - 1), "w": (x, z + 1, x, z + d - 2), "e": (x + w - 1, z + 1, x + w - 1, z + d - 2)}[face]
    a.box(q[0], S + 1, q[1], q[2], S + 3, q[3], "air" if s.random() < 0.7 else "metal_panel"); a.box(q[0] + o[0], S + 4, q[1] + o[1], q[2] + o[0], S + 4, q[3] + o[1], str(s.choice(["awning_red", "awning_blue", "container_yellow", "white_steel"])))
    a.box(x + 1, S + 1, z + 2, x + 1, S + 1, z + d - 3, "spruce_planks")
    a.walls(x, S + h + 2, z, x + w - 1, S + h + 2, z + d - 1, wall); a.box(x + 2, S + h + 2, z + 2, x + 3, S + h + 3, z + 3, "metal_panel")
    if s.random() < 0.55: a.cyl(x + w - 3, S + h + 2, z + d - 3, 1.5, S + h + 5, "rusty_steel")
    u, v = q[0] - (o[1] != 0) + o[0], q[1] - (o[0] != 0) + o[1]
    if h > 12: sign(u + o[0], S + 6, v + o[1], "x" if o[0] else "z", min(h - 6, 18), seed + 900, 1) if s.random() < 0.8 else None
n2 = 0
for k in range(9000):
    w, d = int(r.integers(7, 11)), int(r.integers(8, 13)); x, z = int(r.integers(10, W - w - 10)), int(r.integers(10, D - d - 10))
    if taken[x:x + w, z:z + d].any(): continue
    near_ = {"n": road[x:x + w, max(0, z - 7):z].any(), "s": road[x:x + w, z + d:z + d + 7].any(), "w": road[max(0, x - 7):x, z:z + d].any(), "e": road[x + w:x + w + 7, z:z + d].any()}
    f = [q for q in "nswe" if near_[q]]
    if not f: continue
    a.v[x:x + w, S + 1:, z:z + d] = 1; pencil(x, z, w, d, int(r.integers(3, 9)), k, f[0]); take(x, z, w, d, 0); n2 += 1
    if n2 > 90: break
print("   ", n2, "narrow ones")
for k in range(40):      # drink machines, still humming
    xs, zs = np.nonzero(walk); i = int(r.integers(0, len(xs))); u, v = xs[i], zs[i]
    if a.v[u, S + 1, v] < 2 and 2 < u < W - 3 and 2 < v < D - 3 and (a.v[u - 1:u + 2, S + 2, v - 1:v + 2] > 1).any(): a.box(u, S + 1, v, u, S + 2, v, ("container_red", "container_blue", "white_steel")[k % 3]); a.box(u, S + 2, v, u, S + 2, v, "lamp") if k % 2 else None
street_things(a, S, road & ~zebra, walk & (a.v[:, S + 1] < 2), 5, 46, 40, 34)
a.swap("asphalt", "grass_block", 0.10, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); a.vines(0.006, 5, 9); a.grow(0.02, 5)

z = int(round(RAIL(210)))
p.chest(a, 214, L + 3, int(round(RAIL(214))) - 7, "city", "chest"); p.chest(a, tx + 7, S + 45, tz - 7, "city", "vault"); p.chest(a, gx + 2, S + 30, gz + 2, "ancient", "crate"); p.chest(a, 69, S + 3, 265, "ancient", "chest"); p.chest(a, *cap, "city", "crate"); p.chest(a, 134, S + 28, 125, "city", "crate")
p.pad(150, 56, y=99, at=(-10, 0)); p.pad(130, 50, y=99, at=(30, 20))
