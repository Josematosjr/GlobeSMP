"""Nine Mouths: a town of rice and water where the river gives up and becomes the sea. Paddies drawn by the lie of the land, bridges one bamboo wide,
brick kilns like beehives, a pagoda in its own lotus pond, and a junk with red sails that missed the tide by thirty years."""
from land import *

p = Place("earth_nine_mouths", "Nine Mouths", "earth", lat=9.7, lon=106.3, shift=(20, 0), r=124, kind="settlement", loot="settlement", lights=16,
          text="The river has nine mouths. Eight of them talk. Listen at the ninth.")
W, D, H, S = 200, 176, 64, 14
a = p.piece("town", W, H, D, sit="fixed", y=99 - S, base="stone"); a.either = True
V, r = p.num, rng("mouths"); SEA = S - 3
shore = lambda z: np.interp(z, [0, 30, 62, 88, 139, 176], [132, 136, 146, 157, 178, 197])
c1 = lambda x: 98 + 11 * np.sin(x / 27.0) + 3 * np.sin(x / 9.0); c2 = lambda z: 66 + 8 * np.sin(z / 19.0)
g = Land(p, a, S, "mouths", None, edge=9, rough=26, soft=16, corner=40); X, Z = g.X, g.Z
bay = X > shore(Z) + 2 * noise2(W, D, 9, "bay"); out = X - shore(Z)
main = (np.abs(Z - c1(X)) < 5.6 + 5 * ease((X - 120) / 40)) & (X < shore(Z) + 3); side = (np.abs(X - c2(Z)) < 3.4) & (Z < c1(X) + 2); south = (np.abs(X - (112 + 7 * np.sin(Z / 15.0))) < 3) & (Z > c1(X))
lotus = np.hypot((X - 38) / 1.15, Z - 40) < 21; isle = np.hypot(X - 38, Z - 40) < 12.6
near = np.minimum(np.abs(Z - c1(X)), np.where(Z < c1(X) + 2, np.abs(X - c2(Z)), 99)); near = np.minimum(near, np.where(Z > c1(X), np.abs(X - 112 - 7 * np.sin(Z / 15.0)), 99))
g.taken |= lotus
BR = "brick_block"; N, S_ = 86, 111
g.trail([(8, 84), (30, 88), (54, 88), (62, 86)], 1.8, BR); g.trail([(70, 82), (84, 78), (104, 78), (126, 74), (142, 66)], 2, BR); g.trail([(38, 88), (38, 74), (38, 62)], 1.8, BR); g.trail([(14, 122), (40, 122), (66, 118), (88, 116), (104, 116)], 1.8, BR); g.trail([(120, 122), (140, 126), (160, 128)], 1.8, BR); g.trail([(66, 118), (64, 140), (70, 166)], 1.4, "coarse_dirt"); g.trail([(104, 78), (106, 56), (100, 32), (104, 10)], 1.4, "coarse_dirt"); g.trail([(140, 126), (142, 146), (136, 166)], 1.4, "coarse_dirt")
homes = [(76, 64, 12, 11, "s"), (92, 62, 11, 12, "s"), (112, 60, 12, 12, "s"), (128, 54, 10, 12, "s"), (78, 82, 10, 8, "n"), (12, 72, 11, 11, "s"), (50, 72, 10, 11, "s"), (18, 126, 12, 11, "n"), (36, 126, 11, 11, "n"), (74, 122, 11, 11, "n"), (90, 120, 11, 12, "n"), (124, 128, 11, 11, "n"), (146, 131, 11, 11, "n"), (148, 114, 11, 9, "s")]
Y = [g.plot(x, z, w, d, 2, y=S) for x, z, w, d, f in homes]
g.plot(74, 134, 34, 34, 1, y=S, name="coarse_dirt")
water = main | side | south
g.pond(water & ~bay, -3, 3, "mud", 0.4); g.F = np.where(bay, np.minimum(-3, -4 - np.minimum(8, out / 3.0)), g.F); g.ponds.append((bay & g.town, -3, "sand")); g.taken |= bay; g.F = np.where(bay & (out < 3), -3, g.F)
g.F = np.where(isle, 0, np.where(lotus & g.town, -3, g.F)); g.ponds.append((lotus & ~isle & g.town, -1, "mud")); rim = lotus & ~isle & (np.hypot((X - 38) / 1.15, Z - 40) > 19.6) | (np.hypot(X - 38, Z - 40) < 13.8) & ~isle; g.F = np.where(rim & (noise2(W, D, 6, "lr") > 0.4), -1, g.F)
g.F = np.where((near < 8) & ~water & ~bay & ~g.road & ~g.taken & (noise2(W, D, 8, "bk") > 0.55), -2, g.F)
g.done(grass="grass_block", clear=30)

# the paddies: fields that follow the ground, each a little further along than its neighbour
f1 = noise2(W, D, 44, "f1") * 9 + X / 40; f2 = (Z * 0.8 + X * 0.35) / 15 + noise2(W, D, 30, "f2") * 1.6; cell = np.floor(f1).astype(int) * 100 + np.floor(f2).astype(int); same = np.ones((W, D), bool)
for k in (0, 1): same &= (cell == np.roll(cell, 1, k)) & (cell == np.roll(cell, -1, k))
free = g.town & ~g.taken & ~g.road & (g.H == S) & (near > 9) & (g.edge > 5) & (np.hypot((X - 38) / 1.15, Z - 40) > 24); ok = free.copy()
for k in (0, 1): ok &= np.roll(free, 1, k) & np.roll(free, -1, k)
paddy = ok & same; g.taken |= free
for u, v in zip(*np.nonzero(paddy)):
    k = cell[u, v]; st = (k * 7 + k // 100 * 3) % 7; row = (u + 2 * (k % 2) * v // 2) % 3 if k % 2 else v % 3; a.v[u, S - 1, v] = V("mud")
    if st == 0: a.v[u, S, v] = V("water")                             # flooded, just the sky in it
    elif st == 1: a.v[u, S, v] = V("mud"); a.v[u, S + 1, v] = V("wild_wheat") if r.random() < 0.8 else 1        # ripe
    elif st == 2 and r.random() < 0.04: a.v[u, S, v] = V("mud"); a.v[u, S + 1, v] = V("hay_bale")
    elif st == 2: a.v[u, S, v] = V("mud")
    elif row == 0: a.v[u, S, v] = V("water")
    else: a.v[u, S, v] = V("mud"); a.v[u, S + 1, v] = V(("reeds", "tall_grass", "tall_grass", "wild_wheat")[st % 4]) if r.random() < 0.85 else 1
for u, v in zip(*np.nonzero((free & ~paddy))): a.v[u, S, v] = V("grass_block" if (u * 7 + v) % 5 else "coarse_dirt")
for u, v in ((22, 150), (120, 26), (172, 40), (50, 156), (160, 160), (20, 16)):                                  # a scarecrow in a cone hat
    if g.town[u, v] and paddy[u, v]: a.box(u, S + 1, v, u, S + 3, v, "bamboo_log"); a.box(u - 1, S + 2, v, u + 1, S + 2, v, ("red_wool", "blue_wool", "purple_wool")[u % 3]); a.box(u - 1, S + 4, v - 1, u + 1, S + 4, v + 1, "thatch"); a.box(u, S + 5, v, u, S + 5, v, "thatch")

def shophouse(x, z, w, d, f, y, k):
    """Long low roof coming down over a deep porch, wooden front that folds away, an altar inside and jars for rain at the corner."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); c = ("yellow_wool", "plaster_blue", "plaster_cream", "mangrove_planks", "plaster_rose", "bamboo_planks")[k % 6]; rf = ("roof_tile_red", "roof_tile_red", "thatch", "roof_tile_red", "thatch")[k % 5]; m = w // 2
    b(0, y, 0, w - 1, y, d - 1, BR if k % 3 else "polished_granite"); b(0, y + 1, 3, w - 1, y + 4, d - 1, c); b(1, y + 1, 4, w - 2, y + 4, d - 2, "air"); b(m - 1, y + 1, 3, m + 1, y + 3, 3, "air"); [b(u, y + 1, 3, u, y + 4, 3, "dark_beam") for u in (0, m - 2, m + 2, w - 1)]; b(m - 1, y + 4, 3, m + 1, y + 4, 3, "dark_beam")
    [b(u, y + 2, 3, u, y + 3, 3, "cottage_window_lit" if (u + k) % 3 else "cottage_window") for u in range(1, w - 1) if abs(u - m) > 2]; [b(e, y + 2, d // 2 + 1, e, y + 3, d // 2 + 2, "cottage_window") for e in (0, w - 1)]; [b(u, y + 1, 0, u, y + 3, 0, "dark_beam") for u in (0, w - 1)]
    n = d + 2; top = n // 2
    for v in range(-1, d + 1):
        q = min(v + 1, d - v); yy = y + 4 + (q * 2) // 3; b(-1, yy, v, w, yy, v, rf); b(0, y + 5, v, 0, yy - 1, v, c) if 3 <= v < d and yy > y + 5 else None; b(w - 1, y + 5, v, w - 1, yy - 1, v, c) if 3 <= v < d and yy > y + 5 else None; b(1, y + 5, v, w - 2, yy - 1, v, "air") if 3 < v < d - 1 and yy > y + 5 else None
    yy = y + 4 + ((d + 1) // 2 * 2) // 3; [b(e, yy + 1, d // 2 - 1, e, yy + 1, d // 2, "dark_beam") for e in (-1, w)]; b(1, y + 1, d - 2, 3, y + 1, d - 2, ("red_wool", "blue_wool", "green_wool")[k % 3]); b(m, y + 1, d - 2, m, y + 1, d - 2, "red_wool"); b(m, y + 2, d - 2, m, y + 2, d - 2, "gold_block"); b(m - 1, y + 1, d - 2, m - 1, y + 1, d - 2, "crafting_table"); b(w - 2, y + 1, d - 2, w - 2, y + 1, d - 2, "furnace"); b(m, y + 4, d // 2, m, y + 4, d // 2, "lantern"); b(w - 2, y + 1, 5, w - 2, y + 1, 5, "crate")
    b(w - 1, y + 1, 1, w - 1, y + 1, 1, "barrel"); b(1, y + 1, 1, 2, y + 1, 1, "bamboo_planks"); [b(m + e, y + 3, 0, m + e, y + 3, 0, "red_wool") for e in (-2, 2)]; b(m - 1, y, -2, m + 1, y, -1, BR); return T(1, 5)
ins = [shophouse(*q, y, k) for k, (q, y) in enumerate(zip(homes, Y))]

def monkey(x0, z0, x1, z1, rise=3, w=0):
    """A bridge one bamboo wide (or more), with a pole to hold on to."""
    n = max(abs(x1 - x0), abs(z1 - z0)); al = abs(x1 - x0) > abs(z1 - z0); up = 0
    for q in range(n + 1):
        u, v = round(x0 + (x1 - x0) * q / n), round(z0 + (z1 - z0) * q / n); y = S + min(q, n - q, rise); s = (0, 1) if al else (1, 0); a.box(u - s[0] * w, y, v - s[1] * w, u + s[0] * w, y, v + s[1] * w, "bamboo_planks"); a.box(u - s[0] * w, y + 1, v - s[1] * w, u + s[0] * w, y + 4, v + s[1] * w, "air"); e = (u + s[0] * (w + 1), v + s[1] * (w + 1)); a.box(e[0], y + 1, e[1], e[0], y + 1, e[1], "bamboo_log")
        if q % 5 == 2: a.box(e[0], max(1, g.y(*e)), e[1], e[0], y, e[1], "bamboo_log")
def across(x, w=0, rise=3): c = int(round(c1(x))); h = 7 + int(5 * ease((x - 120) / 40)); monkey(x, c - h - 2, x, c + h + 2, rise, w)
across(24); across(48); across(90, 1, 3); across(136, 0, 4)
for z in (24, 58, 80): c = int(round(c2(z))); monkey(c - 6, z, c + 6, z, 2, 1 if z == 80 else 0)
for z in (122, 150): c = int(round(112 + 7 * np.sin(z / 15.0))); monkey(c - 6, z, c + 6, z, 2, 1 if z == 122 else 0)

# the pagoda, seven roofs high, on its island; a causeway of stone and lotus on both sides
x, z = 38, 40; y = S; a.cyl(x, y, z, 12.4, y, "polished_granite"); a.box(x - 1, S - 2, z + 11, x + 1, S, z + 24, "polished_granite"); a.box(x - 1, S + 1, z + 11, x + 1, S + 4, z + 24, "air"); [a.box(x + e, S - 2, v, x + e, S + 1, v, "worn_limestone") for e in (-2, 2) for v in range(z + 13, z + 23, 3)]
for t in range(7):
    R = 6 - (t + 1) // 2; y0 = S + 1 + t * 5 if t else S + 1; b = (x - R, y0, z - R, x + R, y0 + 4, z + R); a.room(*b, "red_wool" if t % 2 else "container_red", "mangrove_planks", None); [a.box(x + i * R, y0, z + j * R, x + i * R, y0 + 4, z + j * R, "gold_block") for i in (-1, 1) for j in (-1, 1)]
    for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)): u, v = x + i * R, z + j * R; a.box(u - (1 if j else 0), y0 + 1, v - (1 if i else 0), u + (1 if j else 0), y0 + 3, v + (1 if i else 0), "yellow_glass")
    for q in range(3): e = R + 3 - q; a.walls(x - e, y0 + 4 + (q + 1) // 2, z - e, x + e, y0 + 4 + (q + 1) // 2, z + e, "container_green" if t % 2 == 0 else "roof_tile_red")
    e = R + 3; [(a.box(x + i * e, y0 + 5, z + j * e, x + i * e, y0 + 5, z + j * e, "gold_block"), a.box(x + i * e, y0 + 3, z + j * e, x + i * e, y0 + 3, z + j * e, "lantern")) for i in (-1, 1) for j in (-1, 1)]
yt = S + 36; a.box(x - 3, yt, z - 3, x + 3, yt, z + 3, "container_green"); a.box(x - 2, yt + 1, z - 2, x + 2, yt + 1, z + 2, "container_green"); a.box(x - 1, yt + 2, z - 1, x + 1, yt + 2, z + 1, "gold_block"); a.box(x, yt + 3, z, x, yt + 8, z, "gold_block"); [a.box(x - 1, yt + q, z, x + 1, yt + q, z, "gold_block") for q in (4, 6)]
a.box(x - 1, S + 1, z + 6, x + 1, S + 3, z + 6, "air"); a.box(x - 1, S + 1, z - 6, x + 1, S + 1, z - 6, "red_wool"); a.spiral(x, z, S + 1, S + 31, "mangrove_planks", 1, "gold_block")
a.box(x - 3, S + 1, z - 3, x + 3, S + 1, z + 5, "polished_granite"); a.box(x - 3, S + 2, z + 2, x + 3, S + 4, z + 5, "air"); a.box(x - 1, S + 1, z + 5, x + 1, S + 1, z + 5, "polished_granite"); a.spiral(x, z, S + 1, S + 31, "mangrove_planks", 1, "gold_block"); [a.box(x + e, S + 2, z + 4, x + e, S + 3, z + 4, "gold_block") for e in (-3, 3)]
for u, v in zip(*np.nonzero(lotus & ~isle & (noise2(W, D, 6, "lot") > 0.45))):
    if a.v[u, S - 1, v] == V("water") and a.v[u, S, v] == 1 and (u * 3 + v) % 3: a.v[u, S, v] = V("lily_pad")
for t in range(9): u, v = round(x + 16 * np.cos(t * 0.7 + 2)), round(z + 14 * np.sin(t * 0.7 + 2)); (a.box(u, S, v, u, S, v, "pink_wool"), a.box(u - 1, S, v, u - 1, S, v, "lily_pad")) if a.v[u, S - 1, v] == V("water") else None

# the kilns: three domes of brick, one still stacked, one fallen in
def kiln(x, z, R, h, k):
    y = S; a.cyl(x, y, z, R + 1, y, BR); a.dome(x, y + 1, z, R, BR, h); a.dome(x, y + 1, z, R - 1.6, "air", h - 1.6); a.cyl(x, y + h - 3, z, 1.6, y + h + 2, "air"); a.cyl(x, y + h, z, 2.8, y + h + 1, BR, inner=1.6)
    for q in range(3, h - 2, 4):
        for t in np.arange(8) * np.pi / 4 + q * 0.2: c = R * np.sqrt(max(0, 1 - (q / h) ** 2)); a.box(round(x + c * np.cos(t)), y + 1 + q, round(z + c * np.sin(t)), round(x + c * np.cos(t)), y + 1 + q, round(z + c * np.sin(t)), "red_claystone")
    a.arch("z", z - R - 1, 4, x, y + 1, 1, "air", 2)
    if k == 1: c, s = x + 5, z + 3; a.dome(c, y + 9, s, 5.5, "air", 6, up=False); [a.box(c + i, y + 1, s + j, c + i, y + 1 + (i * i + j) % 2, s + j, BR) for i in range(-2, 4) for j in range(-2, 3) if (i + j * 2) % 3]
    else: [a.box(x + i, y + 1, z + j, x + i, y + 1 + (i + j + k) % 4, z + j, ("red_claystone", BR)[(i + j) % 2]) for i in range(-3, 4) for j in range(1, R - 3) if i * i + j * j < (R - 3) ** 2]; a.box(x, y + 1, z - 1, x, y + 1, z - 1, "lantern")
kiln(84, 150, 8, 12, 0); kiln(101, 144, 6, 9, 1); kiln(99, 160, 7, 11, 2)
for u, v, h in ((92, 138, 3), (76, 138, 2), (92, 160, 3), (78, 162, 2)): a.box(u, S + 1, v, u + 2, S + h, v + 1, BR); a.box(u, S + h, v, u, S + h, v, "air")
# the brick boat, loaded, below the town; sampans
x = 100; z = int(c1(104)) + 1; boat(a, 96, SEA, z, 13, "x", "mangrove_planks"); a.box(99, SEA + 1, z, 104, SEA + 2, z, BR)
for k, u in enumerate((14, 36, 60, 78, 120, 132)): boat(a, u, SEA, int(c1(u + 3)) + (2 if k % 2 else -2), 7, "x", ("container_blue", "container_red", "driftwood", "container_green", "driftwood", "container_blue")[k]); q = (u + 4, int(c1(u + 3)) + (2 if k % 2 else -2)); a.box(q[0], SEA + 1, q[1], q[0], SEA + 1, q[1], ("orange_wool", "green_wool", "hay_bale", "yellow_wool", "crate", "red_wool")[k])
# steps from the bank to the water by the houses
for u, s in ((30, -1), (84, -1), (124, -1), (30, 1), (80, 1), (144, 1)):
    c = int(round(c1(u))) + s * (6 + int(5 * ease((u - 120) / 40)))
    for j in range(4): v = c + s * j; a.box(u - 1, SEA - 2, v, u + 1, SEA + j, v, "polished_granite"); a.box(u - 1, SEA + j + 1, v, u + 1, SEA + j + 4, v, "air")
# the pier, the junk and the fish farm out in the bay
x0 = int(shore(66)) - 4; a.box(x0, S, 64, x0 + 26, S, 67, "driftwood"); a.box(x0, S + 1, 64, x0 + 26, S + 4, 67, "air"); [a.box(u, 1 if u > x0 + 40 else max(1, g.y(u, v)), v, u, S + (1 if v == 64 else 0), v, "dark_beam") for u in range(x0 + 2, x0 + 27, 6) for v in (64, 67)]; [a.box(x0 + 26 + j, S - j, 65, x0 + 26 + j, S - j, 66, "driftwood") for j in range(4)]; [a.lamp(u, S + 1, 64, 3, "bamboo_log", "lantern") for u in (x0 + 8, x0 + 20)]
jx, jz = x0 + 15, 80; 
for q in range(-15, 16):                                             # the junk: high stern, low waist, three masts of battened red
    w = int(round(5.2 * np.sqrt(max(0, 1 - (abs(q + 1) / 17) ** 2.6)))); u = jz + q; dk = SEA + 3 + (3 if q > 8 else 1 if q < -11 else 0); a.box(jx - w, SEA - 2, u, jx + w, dk, u, "mangrove_planks"); a.box(jx - w, dk + 1, u, jx - w, dk + 1, u, "container_red"); a.box(jx + w, dk + 1, u, jx + w, dk + 1, u, "container_red"); a.box(jx - w + 1, dk, u, jx + w - 1, dk, u, "driftwood")
    if -9 <= q <= 7: a.box(jx - w + 1, SEA - 1, u, jx + w - 1, SEA + 2, u, "air")
a.box(jx - 2, SEA + 4, jz + 4, jx - 1, SEA + 4, jz + 4, "air"); a.box(jx - 4, SEA + 3, jz - 2, jx - 3, SEA + 3, jz + 1, "air"); [(a.box(jx - 4, SEA - 1 + j, jz + 1 - j, jx - 3, SEA - 1 + j, jz + 1 - j, "driftwood")) for j in range(4)]
a.room(jx - 3, SEA + 6, jz + 9, jx + 3, SEA + 10, jz + 14, "mangrove_planks", "driftwood"); a.box(jx - 4, SEA + 10, jz + 8, jx + 4, SEA + 10, jz + 15, "roof_tile_red"); a.box(jx, SEA + 7, jz + 9, jx, SEA + 9, jz + 9, "air"); [a.box(jx + 2, SEA + 4 + j, jz + 6 + j, jx + 3, SEA + 4 + j, jz + 6 + j, "driftwood") for j in range(3)]; a.box(jx + 2, SEA + 7, jz + 8, jx + 3, SEA + 9, jz + 9, "air"); a.box(jx - 1, SEA + 6, jz + 8, jx + 3, SEA + 6, jz + 8, "driftwood")
for q, h, wd in ((-9, 17, 5), (0, 24, 8), (7, 15, 4)):
    a.box(jx, SEA + 4, jz + q, jx, SEA + 4 + h, jz + q, "dark_beam")
    for j in range(5, h): t = (j - 5) / (h - 5); w = round(wd * (0.75 + 0.5 * np.sin(t * 2.6)) * (1 - 0.35 * t)); torn = r.random(2 * w + 1) < 0.07; [a.box(jx - w // 2 + e, SEA + 4 + j, jz + q - 1, jx - w // 2 + e, SEA + 4 + j, jz + q - 1, "dark_beam" if (j - 5) % 4 == 0 else "container_red" if e % 5 else "red_wool") for e in range(0, 2 * w + 1) if not torn[e] or (j - 5) % 4 == 0]
a.box(jx - 1, S, 67, jx + 1, S, jz - 10, "driftwood"); a.box(jx - 1, S + 1, 65, jx + 1, S + 4, jz - 9, "air"); a.box(jx, SEA + 5, jz - 2, jx, SEA + 5, jz - 2, "lantern"); a.box(jx, SEA + 2, jz - 4, jx, SEA + 2, jz - 4, "lantern")
fx, fz = 172, 40
for i in range(3):
    for j in range(2): u, v = fx + i * 7 - 7, fz + j * 7 - 8; a.walls(u, SEA, v, u + 7, SEA, v + 7, "driftwood"); a.box(u + 1, SEA - 3, v + 1, u + 6, SEA - 3, v + 6, "metal_grate"); a.box(u, SEA - 1, v, u, SEA - 1, v, "container_blue")
a.box(fx + 7, SEA, fz - 1, fx + 15, SEA, fz + 8, "driftwood"); a.room(fx + 8, SEA, fz + 1, fx + 14, SEA + 4, fz + 6, "container_blue", "driftwood"); a.gable(fx + 8, SEA + 5, fz + 1, fx + 14, fz + 6, "thatch", "container_blue", "x", 1, 1); a.box(fx + 8, SEA + 1, fz + 3, fx + 8, SEA + 3, fz + 4, "air"); a.box(fx + 11, SEA + 2, fz + 6, fx + 12, SEA + 3, fz + 6, "cottage_window_lit"); a.box(fx + 11, SEA + 4, fz + 3, fx + 11, SEA + 4, fz + 3, "lantern")
for u, v in ((178, 74), (184, 96), (168, 24), (186, 60)):               # round basket boats
    a.cyl(u, SEA, v, 2.2, SEA + 1, "bamboo_planks"); a.cyl(u, SEA + 1, v, 1.3, SEA + 1, "air")

def green(x, y, z, k):
    n = near[x, z]
    if k % 5 == 0: a.tree(x, y, z, 0.8 + k % 3 / 5, "mangrove_log", "mangrove_leaves", k)
    elif k % 5 < 3: a.palm(x, y, z, 6 + k % 5, k)
    elif k % 5 == 3: [a.box(x + i, y, z + j, x + i, y + 6 + (i * 3 + j * 5 + k) % 5, z + j, "bamboo_log") for i, j in ((0, 0), (1, 1), (-1, 1), (1, -1))]; a.dome(x, y + 8, z, 2.6, "bamboo_leaves", up=False)
    else: a.box(x, y, z, x, y, z, "big_fern")
g.taken &= ~(free & ~paddy); g.scatter(90, green, gap=1, where=(near < 16) | (np.hypot((X - 38) / 1.15, Z - 40) < 27)); g.plants(0.16, ("tall_grass", "fern", "orchid", "reeds", "tall_grass"), where=~g.road & ~paddy)
for u, v in ((30, 85), (58, 85), (88, 75), (108, 75), (124, 71), (30, 119), (60, 116), (96, 113), (134, 122)): (a.lamp(u, g.y(u, v) + 1, v, 3, "bamboo_log", "lantern") if a.v[u, g.y(u, v) + 1, v] < 2 and g.y(u, v) == S else None)

p.chest(a, 38 + 2, S + 32, 40 - 2, "ancient", "vault"); p.chest(a, 101 - 3, S + 1, 144 + 1, "industrial", "chest"); p.chest(a, jx + 2, SEA - 1, jz + 4, "shipwreck", "chest"); p.chest(a, fx + 13, SEA + 1, fz + 2, "undersea", "chest"); p.chest(a, ins[9][0], S + 1, ins[9][1], "farm", "crate")
p.pad(56, 24, y=99, at=(-50, -30)); p.pad(56, 24, y=99, at=(-50, 34)); p.pad(40, 20, y=99, at=(20, 44)); p.pad(26, 14, y=99, at=(6, -50))
a.homely("bamboo")
