"""Last Chance, Nevada: a silver town that boomed for nine years. False fronts on one wide street, a headframe over the shaft, a mill stepping down the hill,
and a hundred years later a second company that dug a hole beside it, parked the truck and left as well."""
from land import *

p = Place("earth_last_chance", "Last Chance", "earth", lat=38.1, lon=-118.0, shift=(0, 0), r=125, kind="settlement", loot="industrial", lights=10,
          text="Population 4,200. Population 900. Population Walt. Then the pods came down, and Walt had to share.")
W, D, H, S = 210, 180, 96, 36
a = p.piece("camp", W, H, D, sit="fixed", y=114 - S, base="stone"); a.either = True
V, r = p.num, rng("chance"); PX, PZ = 158, 128
def hills(X, Z): return 26 * ease((58 - Z) / 44) * (0.75 + 0.25 * np.cos((X - 70) / 24.0)) + 6 * noise2(W, D, 22, "lc") * ease((np.abs(Z - 92) - 16) / 26) + 7 * ease((32 - X) / 26)
g = Land(p, a, S, "chance", hills, edge=9, rough=28, soft=20); X, Z = g.X, g.Z
g.trail([(8, 94), (40, 92), (80, 92), (116, 92), (142, 88), (170, 80), (198, 78)], 5, "coarse_dirt", calm=14); g.trail([(66, 92), (62, 70), (52, 54), (64, 40), (84, 34)], 2.2, "coarse_dirt"); g.trail([(104, 92), (110, 72), (124, 58), (142, 50)], 2.2, "coarse_dirt"); g.trail([(60, 92), (56, 116), (42, 134), (30, 146)], 2, "coarse_dirt"); g.trail([(118, 92), (118, 108)], 3, "coarse_dirt")
# the pit: terraces with a ramp winding down
pr = np.hypot((X - PX) / 1.12, Z - PZ); pa = (np.arctan2(Z - PZ, X - PX) + np.pi) / (2 * np.pi); pit = pr < 39
lev = np.clip(np.floor((39 - pr) / 6.0), 0, 5) * 4.0; g.F[pit] = -lev[pit]; g.taken |= pr < 41
turn = 2.0
for t in np.arange(0, 1, 0.0008):
    R = 37.5 - 6.0 * 5 * t; ang = 2 * np.pi * (t * turn + 0.40); x, z = PX + 1.12 * R * np.cos(ang), PZ + R * np.sin(ang); s = (slice(int(x) - 4, int(x) + 5), slice(int(z) - 4, int(z) + 5)); m = np.hypot(X[s[0]] - x, Z[:, s[1]] - z) < 3.2; g.F[s] = np.where(m & g.town[s], np.round(-20 * t), g.F[s])
street = [(22, 76, 14, 11, "s", "barber"), (38, 74, 16, 13, "s", "saloon"), (70, 74, 12, 13, "s", "bank"), (84, 75, 14, 12, "s", "store"), (118, 74, 13, 13, "s", "hotel"), (134, 68, 12, 12, "s", "news"), (20, 100, 13, 12, "n", "smith"), (35, 100, 12, 11, "n", "assay"), (68, 100, 13, 12, "n", "jail"), (84, 100, 12, 11, "n", "tailor"), (99, 100, 13, 13, "n", "hall")]
Y = [g.plot(x, z, w, d, 1, (x + w // 2, z + (d + 6 if f == "s" else -7)), name="coarse_dirt") for x, z, w, d, f, n in street]
sh = [(30, 118, 9, 8, "e"), (66, 122, 8, 9, "w"), (44, 142, 9, 8, "n"), (20, 134, 8, 8, "e"), (74, 58, 9, 8, "w"), (40, 58, 9, 8, "e"), (128, 44, 9, 8, "s"), (70, 142, 9, 8, "n"), (92, 128, 9, 9, "n")]; DR = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}
Ys = [g.plot(x, z, w, d, 1) for x, z, w, d, f in sh]
hy = g.plot(84, 24, 22, 18, 1, wall="spruce_log"); gy = g.plot(144, 36, 22, 16, 0); chy = g.plot(30, 146, 12, 16, 1)
my = [g.plot(112, 20 + i * 8, 22, 8, 0, y=S + 24 - i * 6 if i < 4 else S) for i in range(4)]
g.done(grass="coarse_dirt", clear=22)
nz = noise2(W, D, 11, "dust"); base = g.town & (np.take_along_axis(a.v, g.H[:, None, :], 1)[:, 0] == V("coarse_dirt")) & ~g.road
g.top(base & (nz > 0.52), "sand"); g.top(base & (nz < 0.36), "gravel"); g.top(base & (g.H > S + 8) & (nz > 0.45), "stone"); g.top(pr < 9, "copper_rock")
band = noise2(W, D, 7, "band"); i, k = np.nonzero(pit & g.town)
for u, v in zip(i, k):
    h = g.H[u, v]
    c = ("red_claystone", "cream_claystone", "orange_claystone", "umber_claystone", "ochre_rock", "copper_rock")[min(5, (S - h) // 4)]; a.v[u, h, v] = V(c if r.random() < 0.13 or band[u, v] > 0.68 else "gravel")
    for e, w in ((1, 0), (-1, 0), (0, 1), (0, -1)):                  # the bands of color in the walls
        if 0 < u + e < W - 1 and 0 < v + w < D - 1 and g.H[u + e, v + w] > h: 
            for y in range(h + 1, g.H[u + e, v + w]): a.v[u + e, y, v + w] = V(("ochre_rock", "red_claystone", "cream_claystone", "orange_claystone", "umber_claystone", "sandstone")[y // 3 % 6])

def shop(x, z, w, d, f, n, y, k):
    """A plain shed behind, a proud face in front, a boardwalk under a tin roof."""
    b, T = front(a, x, z, w, d, f); c = ("driftwood", "plaster_ochre", "spruce_planks", "container_red", "plaster_white", "redwood_planks", "verdigris")[k % 7]; two = n in ("saloon", "hotel", "hall"); h = 9 if two else 5; m = w // 2
    b(0, y, 0, w - 1, y, d - 1, "spruce_planks"); b(0, y + 1, 1, w - 1, y + h, d - 1, "driftwood"); b(1, y + 1, 2, w - 2, y + h, d - 2, "air"); b(0, y + 1, 0, w - 1, y + h + 3, 0, c); b(2, y + h + 4, 0, w - 3, y + h + 4 + k % 2, 0, c); b(0, y + h + 3, -0, 0, y + h + 4, 0, "spruce_log"); b(w - 1, y + h + 3, 0, w - 1, y + h + 4, 0, "spruce_log"); b(2, y + h + 1, -1, w - 3, y + h + 2, -1, "plaster_cream"); [b(u, y + h + 1 + (u * 3 + k) % 2, -2, u, y + h + 1 + (u * 3 + k) % 2, -2, "dark_beam") for u in range(3, w - 3, 2)]
    [b(0, y + h + 1 + (d - v) // 5, v, w - 1, y + h + 1 + (d - v) // 5, v, "old_steel" if (v + k) % 4 else "roof_slate") for v in range(1, d)]; [b(e, y + h + 1, v, e, y + h + (d - v) // 5, v, "driftwood") for e in (0, w - 1) for v in range(1, d) if (d - v) // 5 > 0]
    b(m - (n == "saloon"), y + 1, 0, m, y + 3, 1, "air"); [(b(u, y + 2, 0, u + 1, y + 3, 0, "glass" if (u + k) % 5 else "driftwood"), b(u, y + 2, 1, u + 1, y + 3, 1, "air")) for u in (2, w - 4) if abs(u - m) > 1]
    b(0, y, -3, w - 1, y, -1, "driftwood"); b(0, y + 5, -3, w - 1, y + 5, -1, "spruce_planks"); [b(u, y + 1, -3, u, y + 4, -3, "spruce_log") for u in (0, w // 3, w - 1 - w // 3, w - 1)]
    [b(e, y + 2, v, e, y + 3, v, "cottage_window") for e in (0, w - 1) for v in (d // 2, d - 3)]; b(m, y + h if not two else y + 4, d // 2, m, y + h if not two else y + 4, d // 2, "lantern")
    if two: b(1, y + 5, 2, w - 2, y + 5, d - 2, "spruce_planks"); [b(1 + j, y + 1, d - 2, 1 + j, y + 1 + j, d - 2, "spruce_planks") for j in range(5)]; [b(1 + j, y + 2 + j, d - 2, 1 + j, y + 5 + j if j < 4 else y + 9, d - 2, "air") for j in range(5)]; [b(u, y + 7, 0, u, y + 8, 0, "cottage_window_lit" if u % 2 else "cottage_window") for u in range(2, w - 1, 3)]; [b(u, y + 7, 1, u, y + 8, 1, "air") for u in range(2, w - 1, 3)]; b(m, y + 6, 0, m, y + 7, 1, "air"); b(0, y + 6, -3, w - 1, y + 6, -3, "spruce_planks")
    P = lambda u, e, v: (T(u, v)[0], y + e, T(u, v)[1])
    if n == "saloon": b(w - 4, y + 1, 4, w - 4, y + 1, d - 3, "redwood_planks"); [b(w - 2, y + 1 + e, v, w - 2, y + 1 + e, v, ("green_glass", "yellow_glass", "bookshelf")[(v + e) % 3]) for v in range(4, d - 2) for e in (0, 1, 2)]; [b(u, y + 1, v, u, y + 1, v, "green_wool") for u, v in ((3, 4), (3, 8), (6, 6))]; b(1, y + 1, 5, 1, y + 2, 7, "dark_beam"); [b(u, y + 6, v, u, y + 6, v + 1, "red_wool") for u in (6, 9, 12) for v in (d - 4,)]; return P(w - 2, 6, 3)
    if n == "bank": b(1, y + 1, 5, w - 2, y + 1, 5, "dark_beam"); b(1, y + 3, 5, w - 2, y + 4, 5, "black_iron"); b(m, y + 1, 5, m, y + 3, 5, "air"); b(w - 5, y + 1, d - 5, w - 2, y + 4, d - 2, "metal_panel"); b(w - 4, y + 1, d - 4, w - 3, y + 3, d - 3, "air"); b(w - 5, y + 1, d - 4, w - 5, y + 3, d - 3, "air"); b(w - 6, y + 1, d - 5, w - 6, y + 3, d - 5, "iron_block"); return P(w - 3, 1, d - 4)
    if n == "store": [b(1, y + 1 + e, v, 1, y + 1 + e, v, ("crate", "barrel", "yellow_wool", "bookshelf")[(v + e) % 4]) for v in range(3, d - 1) for e in (0, 1, 2)]; b(5, y + 1, 8, w - 2, y + 1, 8, "dark_beam")
    if n == "jail": [b(u, y + 1, 7, u, y + 4, 7, "black_iron") for u in range(1, w - 1) if u not in (3, 9)]; b(w // 2, y + 1, 7, w // 2, y + 4, d - 2, "black_iron"); b(1, y + 1, d - 2, 2, y + 1, d - 2, "driftwood"); b(w - 3, y + 1, d - 2, w - 2, y + 1, d - 2, "driftwood"); b(2, y + 1, 3, 3, y + 1, 3, "dark_beam"); return P(10, 1, d - 3)
    if n == "smith": b(1, y + 1, d - 4, 3, y + 1, d - 2, "brick_block"); b(2, y + 1, d - 3, 2, y + 1, d - 3, "magma_rock"); b(1, y + 2, d - 2, 3, y + 9, d - 2, "brick_block"); b(6, y + 1, 5, 7, y + 1, 5, "black_iron"); b(9, y + 1, d - 2, 11, y + 1, d - 2, "barrel")
    if n == "assay": [b(1 + q * 2, y + 1, d - 2, 1 + q * 2, y + 1, d - 2, ("silver_ore", "gold_ore", "copper_ore", "quartz_ore", "iron_ore")[q]) for q in range(5)]; b(3, y + 1, 5, 7, y + 1, 5, "dark_beam")
    if n == "hotel": [b(u, y + 6, d - 3, u, y + 6, d - 3, ("red_wool", "blue_wool", "green_wool")[u // 3 % 3]) for u in (7, 10)]; b(1, y + 1, 4, 1, y + 3, 6, "bookshelf"); b(3, y + 1, 4, 3, y + 1, 6, "dark_beam")
    if n == "news": b(4, y + 1, 5, 7, y + 2, 7, "black_iron"); b(5, y + 3, 6, 6, y + 3, 6, "old_steel"); [b(u, y + 1, d - 2, u, y + 2, d - 2, "bookshelf") for u in range(1, w - 1, 2)]
    if n == "barber": [b(0, y + 1 + e, -4, 0, y + 1 + e, -4, ("container_red", "plaster_white", "container_blue")[e % 3]) for e in range(4)]; b(3, y + 1, 5, 3, y + 1, 5, "red_wool"); b(8, y + 1, 5, 8, y + 1, 5, "red_wool")
    if n == "hall": [b(u, y + 1, v, u + 3, y + 1, v, "spruce_planks") for u in (1, 7) for v in (4, 6, 8)]
    if n == "tailor": [b(2 + q * 2, y + 1, d - 2, 2 + q * 2, y + 2, d - 2, ("red_wool", "blue_wool", "lilac_wool", "yellow_wool")[q]) for q in range(4)]
got = {q[5]: shop(*q, y, k) for k, (q, y) in enumerate(zip(street, Y))}
for k, ((x, z, w, d, f), y) in enumerate(zip(sh, Ys)):              # miners' shacks, each leaning its own way
    b, T = front(a, x, z, w, d, f); ww, dd = (w, d) if f in "ns" else (d, w)
    for e in range(5): o = (e // 2) * (1 if k % 2 else -1) if k % 3 == 0 else 0; [b(u + o, y + 1 + e, v, u + o, y + 1 + e, v, "driftwood" if (u + v + e + k) % 13 else "air") for u in range(ww) for v in range(dd) if u in (0, ww - 1) or v in (0, dd - 1)]
    b(0, y, 0, ww - 1, y, dd - 1, "spruce_planks"); b(ww // 2, y + 1, 0, ww // 2, y + 3, 0, "air"); o = (4 // 2) * (1 if k % 2 else -1) if k % 3 == 0 else 0; [b(u + o, y + 6 + (v if v < dd / 2 else dd - v) // 2, v, u + o, y + 6 + (v if v < dd / 2 else dd - v) // 2, v, "old_steel" if (u * v + k) % 9 else "air") for u in range(-1, ww + 1) for v in range(-1, dd + 1)]; b(1, y + 1, dd - 2, 2, y + 1, dd - 2, "hay_bale"); b(ww - 2, y + 1, dd - 2, ww - 2, y + 1, dd - 2, ("furnace", "crate", "barrel")[k % 3]); b(ww - 1, y + 1, dd - 1, ww - 1, y + 9, dd - 1, "old_steel")

# the headframe, its engine house, the shaft and what it goes down to
x, z, y = 92, 32, hy
a.box(x - 3, y, z - 3, x + 3, y, z + 3, "spruce_planks"); [a.line((x + s * 6, y + 1, z + e * 4), (x + s * 2, y + 24, z + e * 2), "spruce_log", 0.7) for s in (-1, 1) for e in (-1, 1)]; [a.walls(x - 6 + q // 6, y + q, z - 4 + q // 10, x + 6 - q // 6, y + q, z + 4 - q // 10, "spruce_log") for q in (8, 16)]; a.box(x - 3, y + 24, z - 3, x + 3, y + 24, z + 3, "spruce_planks")
for q in range(40): t = q * np.pi / 20; a.box(round(x + 3 * np.cos(t)), round(y + 28 + 3 * np.sin(t)), z, round(x + 3 * np.cos(t)), round(y + 28 + 3 * np.sin(t)), z, "black_iron")
a.line((x + 3, y + 28, z), (x + 13, y + 4, z), "black_iron", 0.4); a.box(x, y + 25, z, x, y + 28, z, "black_iron")
a.room(x + 7, y, z - 6, x + 13, y + 6, z + 4, "old_steel", "old_concrete"); a.box(x + 7, y + 1, z - 1, x + 7, y + 3, z + 1, "air"); a.gable(x + 7, y + 7, z - 6, x + 13, z + 4, "roof_slate", "old_steel", "z", 1, 1); a.cyl(x + 11, y + 1, z, 1.4, y + 3, "container_red"); a.box(x + 9, y + 1, z - 5, x + 12, y + 2, z - 4, "black_iron"); a.box(x + 10, y + 6, z - 1, x + 10, y + 6, z - 1, "lantern")
B = S - 26; T1 = S - 6
a.cyl(x, B, z, 4, y, "spruce_log"); a.cyl(x, B + 1, z, 3, y + 3, "air")
def tunnel(pts, y, seed, wide=2, high=4):
    """Timbered drift with rails."""
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(z1 - z0)); al = abs(x1 - x0) >= abs(z1 - z0)
        for q in range(n + 1):
            u, v = round(x0 + (x1 - x0) * q / n), round(z0 + (z1 - z0) * q / n); a.box(u - wide, y, v - wide, u + wide, y + high - (q % 5 == 2), v + wide, "air"); a.box(u - wide, y - 1, v - wide, u + wide, y - 1, v + wide, "gravel")
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(z1 - z0)); al = abs(x1 - x0) >= abs(z1 - z0)
        for q in range(n + 1):
            u, v = round(x0 + (x1 - x0) * q / n), round(z0 + (z1 - z0) * q / n)
            if q % 7 == 3: [a.box(u + (0 if al else s * wide), y, v + (s * wide if al else 0), u + (0 if al else s * wide), y + high, v + (s * wide if al else 0), "spruce_log") for s in (-1, 1)]; a.box(u - (0 if al else wide), y + high, v - (wide if al else 0), u + (0 if al else wide), y + high, v + (wide if al else 0), "spruce_log"); a.box(u, y + high - 1, v, u, y + high - 1, v, "lantern") if q % 14 == 3 else None
            a.box(u, y - 1, v, u, y - 1, v, "old_steel")
tunnel([(x, z + 3), (x, 60), (74, 72), (50, 76)], T1, 1); tunnel([(x + 3, z), (120, 34), (134, 52), (132, 70)], B + 1, 2); tunnel([(x, z + 3), (96, 58), (84, 80), (92, 104)], B + 1, 3)
xx, yy, zz = np.arange(W)[:, None, None] - 134, np.arange(H)[None, :, None] - (B + 5), np.arange(D)[None, None, :] - 78; cav = (xx / 11.0) ** 2 + (yy / 7.0) ** 2 + (zz / 10.0) ** 2 + 0.35 * (noise3(W, H, D, 5, "cv") - 0.5) < 1; cav &= np.broadcast_to(np.arange(H)[None, :, None] > B, cav.shape); sh_ = cav.copy()
for ax in (0, 1, 2):
    for s in (-1, 1): sh_ |= np.roll(cav, s, ax)
ring = sh_ & ~cav; n3 = noise3(W, H, D, 3, "or"); a.v[ring] = np.where(n3[ring] > 0.66, V("silver_ore"), np.where(n3[ring] < 0.3, V("moonstone"), V("slate"))); a.v[cav] = 1
for q in range(16): t = q * 2.4; R = 4 + q % 5; u, v = round(134 + R * np.cos(t)), round(78 + R * np.sin(t)); a.box(u, B + 1, v, u, B + 1, v, "crystal_cluster" if q % 3 else "clear_ice") if a.v[u, B, v] > 1 else None
a.box(130, B + 1, 62, 134, B + 4, 74, "air"); a.box(130, B, 62, 134, B, 74, "gravel"); a.box(134, B + 1, 82, 134, B + 1, 82, "lumite_lamp"); [a.box(u, B + 1, v, u, B + 1, v, "lantern") for u, v in ((129, 74), (140, 77), (127, 82))]
a.spiral(x, z, B, y, "spruce_planks", 2, "spruce_log", floors=(T1 - 1, y))
a.box(x + 1, y + 1, z - 4, x + 3, y + 3, z - 3, "air"); a.box(50, T1, 72, 50, T1 + 1, 72, "crate"); a.box(92, B + 1, 106, 94, B + 1, 107, "crate"); a.box(90, B + 1, 100, 91, B + 2, 102, "old_steel")
# the mill, four sheds down the slope, a chute, hoppers, the tailings
for i in range(4):
    yy_ = my[i]; z0 = 20 + i * 8; h = 9; a.room(112, yy_, z0, 133, yy_ + h, z0 + 7, "old_steel" if i % 2 else "driftwood", "spruce_planks"); [a.box(111, yy_ + h + 1 + 3 - v // 2, z0 + v, 134, yy_ + h + 1 + 3 - v // 2, z0 + v, "container_red" if (i + v) % 3 else "old_steel") for v in range(8)]; [a.box(u, yy_ + h + 1, z0 + v, u, yy_ + h + 3 - v // 2, z0 + v, "driftwood") for u in (112, 133) for v in range(6)]; a.windows(112, yy_ + 3, z0, 133, yy_ + 6, z0 + 7, "cottage_window", 2, 2, 2, 9, seed=i)
    if i: a.box(116, yy_ + 1, z0 - 1, 119, yy_ + 9, z0, "air"); [a.box(116, yy_, z0 + q, 119, yy_ + 6 - q, z0 + q, "spruce_planks") for q in range(0, 7)]; [a.box(116, yy_ + 7 - q, z0 + q, 119, yy_ + 10 - q, z0 + q, "air") for q in range(0, 7)]
    [a.box(u, yy_ + 1, z0 + 3, u, yy_ + 5, z0 + 4, "black_iron") for u in range(122, 132, 3)] if i in (1, 2) else None; [a.cyl(u, yy_ + 1, z0 + 4, 2, yy_ + 2, "barrel") for u in (124, 129)] if i == 3 else None; a.box(121, yy_ + 7, z0 + 4, 121, yy_ + 7, z0 + 4, "lantern")
a.box(112, my[1] + 1, 29, 112, my[1] + 3, 31, "air"); yy_ = my[3]; a.box(122, yy_ + 1, 51, 125, yy_ + 4, 51, "air"); yt = my[0]; a.box(133, yt + 1, 22, 133, yt + 3, 24, "air"); a.box(112, yt + 1, 23, 112, yt + 3, 25, "air"); a.box(104, hy, 27, 111, hy, 29, "spruce_planks") if abs(hy - yt) < 3 else None
[a.box(122 + q, max(1, g.y(122 + q, 53)), 52, 122 + q, g.y(122 + q, 53), 55, "gravel") for q in range(4)]
# the truck nobody could sell, the shovel, the pump
def truck(x, z):
    y = int(g.H[x + 4, z + 4]); a.box(x, y + 4, z, x + 14, y + 5, z + 8, "container_yellow"); a.box(x + 6, y + 6, z, x + 16, y + 10, z + 8, "container_yellow"); a.box(x + 7, y + 7, z + 1, x + 15, y + 10, z + 7, "copper_rock"); a.box(x + 1, y + 6, z + 1, x + 4, y + 9, z + 5, "container_yellow"); a.box(x + 1, y + 7, z + 1, x + 1, y + 8, z + 4, "glass"); a.box(x + 2, y + 6, z + 2, x + 4, y + 8, z + 4, "air"); a.box(x + 3, y + 10, z, x + 8, y + 10, z + 8, "container_yellow")
    for u in (2, 11):
        for v in (0, 7): a.box(x + u - 1, y + 1, z + v, x + u + 2, y + 4, z + v + 1, "black_wool"); a.box(x + u, y + 2, z + v, x + u + 1, y + 3, z + v + 1, "old_steel")
    [a.box(x - 5 + q, y + 1, z + 5, x - 5 + q, y + 1 + q, z + 7, "metal_grate") for q in range(5)]; a.box(x, y + 6, z + 5, x + 4, y + 6, z + 7, "air"); a.box(x + 2, y + 6, z + 5, x + 3, y + 8, z + 5, "air"); return (x + 4, y + 6, z + 2)
tk = truck(PX - 7, PZ - 4)
x, z = PX + 22, PZ - 8; y = g.y(x, z); a.box(x - 3, y + 1, z - 4, x - 2, y + 2, z + 4, "black_iron"); a.box(x + 2, y + 1, z - 4, x + 3, y + 2, z + 4, "black_iron"); a.box(x - 3, y + 3, z - 3, x + 3, y + 7, z + 3, "container_yellow"); a.box(x - 3, y + 5, z - 2, x - 3, y + 6, z + 1, "glass"); a.line((x, y + 7, z - 3), (x - 4, y + 13, z - 8), "container_yellow", 0.9); a.line((x - 4, y + 13, z - 8), (x - 8, y + 5, z - 10), "container_yellow", 0.8); a.box(x - 10, y + 3, z - 11, x - 7, y + 5, z - 9, "old_steel")
# graves, the chapel with half a roof, water tower, wagon, cactus
[a.box(146 + i * 3, gy + 1, 38 + j * 4, 146 + i * 3, gy + 1 + (i + j) % 2, 38 + j * 4, "driftwood" if (i + j) % 3 else "polished_slate") for i in range(7) for j in range(4) if (i * 5 + j) % 6]
x, z, y = 30, 146, chy; a.room(x, y, z, x + 11, y + 6, z + 15, "plaster_white", "spruce_planks"); a.box(x + 1, y + 7, z + 1, x + 10, y + 7, z + 14, "air"); a.box(x + 5, y + 1, z, x + 6, y + 3, z, "air"); a.gable(x, y + 7, z, x + 11, z + 9, "roof_slate", "plaster_white", "z", 1, 1); a.box(x + 1, y + 6, z + 10, x + 10, y + 12, z + 14, "air"); a.box(x + 3, y + 7, z - 1, x + 8, y + 13, z + 3, "plaster_white"); a.box(x + 4, y + 9, z - 1, x + 7, y + 11, z + 3, "air"); a.hip(x + 3, y + 14, z - 1, x + 8, z + 3, "roof_slate", 0, 2); [a.box(u, y + 1, v, u + 2, y + 1, v, "spruce_planks") for u in (x + 2, x + 7) for v in range(z + 5, z + 12, 3)]; a.box(x + 5, y + 1, z + 13, x + 6, y + 1, z + 13, "polished_marble")
x, z = 112, 116; y = g.y(x, z); [a.box(x + s * 3, y + 1, z + e * 3, x + s * 3, y + 10, z + e * 3, "spruce_log") for s in (-1, 1) for e in (-1, 1)]; a.box(x - 4, y + 11, z - 4, x + 4, y + 11, z + 4, "spruce_planks"); a.cyl(x, y + 12, z, 4, y + 18, "redwood_planks"); a.cyl(x, y + 15, z, 4.2, y + 15, "black_iron"); a.cone(x, y + 19, z, 4.6, y + 22, "roof_slate", 0.4)
x, z = 96, 90; y = g.y(x, z); a.box(x, y + 2, z, x + 6, y + 2, z + 3, "spruce_planks"); a.walls(x, y + 3, z, x + 6, y + 3, z + 3, "driftwood"); [a.box(x + u, y + 1, z + v, x + u + 1, y + 2, z + v, "dark_beam") for u in (0, 5) for v in (-1, 4)]; a.box(x + 2, y + 3, z + 1, x + 4, y + 3, z + 2, "crate"); a.box(x - 3, y + 1, z + 1, x - 1, y + 1, z + 2, "dark_beam")
def dry(x, y, z, k):
    if k % 3 == 0: a.box(x, y, z, x, y + 2 + k % 3, z, "cactus"); (a.box(x + 1, y + 2, z, x + 2, y + 2, z, "cactus"), a.box(x + 2, y + 3, z, x + 2, y + 3 + k % 2, z, "cactus")) if k % 2 else None
    elif k % 7 == 1: a.tree(x, y, z, 0.8, "driftwood", "oak_leaves", k, bare=True)
    elif k % 3 == 1: a.cyl(x, y, z, 1.2 + k % 2, y + k % 2, "sandstone"); a.box(x, y + 1 + k % 2, z, x, y + 1 + k % 2, z, "stone")
    else: a.box(x, y, z, x, y, z, "dead_bush")
g.scatter(110, dry, gap=2); i, k = np.nonzero(g.town & ~g.road & (np.random.default_rng(5).random((W, D)) < 0.05))
for u, v in zip(i, k): a.v[u, g.H[u, v] + 1, v] = V(("dead_bush", "dry_grass", "agave", "pebbles")[(u + v) % 4]) if a.v[u, g.H[u, v] + 1, v] == 1 else a.v[u, g.H[u, v] + 1, v]
for u, v in ((30, 86), (64, 86), (98, 86), (116, 98), (50, 98), (82, 98)): a.lamp(u, g.y(u, v) + 1, v, 4, "spruce_log")

p.chest(a, 134, B + 1, 84, "industrial", "vault"); p.chest(a, *got["bank"], "ruin_common", "chest"); p.chest(a, *got["saloon"], "ruin_common", "crate"); p.chest(a, *tk, "industrial", "chest"); p.chest(a, 50, T1, 78, "industrial", "chest"); p.chest(a, 131, my[1] + 1, 33, "industrial", "crate")
p.pad(70, 28, y=114, at=(0, 6)); p.pad(48, 26, y=114, at=(-48, 6)); p.pad(48, 26, y=114, at=(48, 14)); p.pad(40, 24, y=114, at=(0, -50))
a.homely("redwood")
