"""Gate Everywhere: the last terminal anybody built, a hall under one long folded roof of glass on white steel trees. A magnetic train stands where it stopped,
half in and half out of the hall; little pods wait on their loop; a passenger shuttle still points at the sky. Below, the baggage never found its owners."""
from land import *

p = Place("earth_gate_everywhere", "Gate Everywhere", "earth", lat=50.0, lon=8.6, shift=(0, -34), r=122, kind="industrial", loot="city", lights=16,
          text="Departures: delayed, delayed, delayed, delayed, boarding.")
W, D, H, S = 212, 178, 86, 20
a = p.piece("base", W, H, D, sit="fixed", y=98 - S, base="stone"); a.either = True
V, r = p.num, rng("gate"); WC, LG, GS, CO = "white_concrete", "light_grey_concrete", "steel_beam", "grey_concrete"
g = Land(p, a, S, "gate", lambda X, Z: 5 * noise2(W, D, 40, "gt"), edge=9, rough=20, soft=20, corner=54); X, Z = g.X, g.Z
g.trail([(106, 176), (106, 160), (106, 150)], 4, "asphalt", blend=8); g.plot(34, 52, 144, 62, 3, y=S, name="smooth_stone"); g.plot(70, 116, 72, 40, 3, y=S, name="pavement")
g.plot(30, 10, 44, 38, 3, y=S, name="concrete_tiles"); g.plot(118, 8, 46, 40, 3, y=S, name="concrete_tiles"); g.plot(174, 124, 18, 18, 2, y=S); g.trail([(74, 32), (96, 36), (118, 32)], 4, CO, blend=6); g.trail([(142, 134), (160, 134), (176, 133)], 2, "concrete_tiles", blend=6); g.trail([(96, 36), (96, 54)], 3, CO, blend=5)
g.done(grass="autumn_grass", clear=60)
x0, x1, z0, z1, F = 38, 174, 56, 110, S
def top(x, z):  # the folded roof: long waves, lifted in the middle, running out low at both ends
    u, w = (x - 106) / 68.0, (z - 83) / 27.0
    return S + 15 + 11 * (1 - u * u) * (1 - 0.35 * w * w) + 3.2 * math.sin(x / 7.5 + w * 1.1) * (1 - 0.4 * abs(u)) - 2.2 * w
hole = noise2(W, D, 15, "hole")
# floor, glass fronts, then the roof with its ribs
for x in range(x0, x1 + 1):
    for z in range(z0, z1 + 1): a.v[x, F, z] = V("polished_granite" if (x + z) % 18 == 0 or (x - z) % 18 == 0 else ("mosaic_blue" if math.hypot(x - 106, z - 88) < 7 else "white_marble"))
for x in range(x0 - 5, x1 + 6):
    for z in range(z0 - 5, z1 + 6):
        t = top(x, z); y = int(round(t)); inside = x0 <= x <= x1 and z0 <= z <= z1
        rib = x % 9 == 2 or (x + z * 2) % 18 == 0 or z in (z0 - 5, z1 + 5) or x in (x0 - 5, x1 + 5)
        if inside: a.v[x, F + 1:y, z] = 1
        broken = hole[x, z] > 0.80 or math.hypot(x - 131, z - 74) < 8 + 3 * hole[x, z]
        if rib and not (broken and (x * 5 + z * 3) % 7 < 3): a.v[x, y, z] = V(WC); a.v[x, y + 1, z] = V(WC) if x % 9 == 2 else a.v[x, y + 1, z]
        elif not broken: a.v[x, y, z] = V("light_blue_glass" if (x // 9 * 3 + z // 9) % 11 else "white_glass")
        if inside and (x in (x0, x1) or z in (z0, z1)):
            q = (z if x in (x0, x1) else x) % 9 == 2
            for h in range(F + 1, y): a.v[x, h, z] = V(WC if q else (GS if (h - F) % 7 == 0 else "light_blue_glass")) if q or (h - F) % 7 == 0 or hole[x, z] < 0.72 or h > F + 8 else 1
for x in (62, 104, 146):                                # south doors, wide open; north doors to the pads
    a.box(x, F + 1, z1, x + 5, F + 5, z1, "air"); a.box(x - 1, F + 6, z1, x + 6, F + 6, z1, "orange_concrete"); a.box(x - 1, F + 1, z1, x - 1, F + 5, z1, "orange_concrete"); a.box(x + 6, F + 1, z1, x + 6, F + 5, z1, "orange_concrete")
a.box(94, F + 1, z0, 98, F + 5, z0, "air"); a.box(93, F + 1, z0, 93, F + 6, z0, "orange_concrete"); a.box(99, F + 1, z0, 99, F + 6, z0, "orange_concrete"); a.box(93, F + 6, z0, 99, F + 6, z0, "orange_concrete")
# steel trees that carry it
for x in (56, 81, 131, 156):
    for z in (70, 97):
        a.cyl(x, F + 1, z, 1.5, F + 9, WC)
        for i, j in ((9, 7), (-9, 7), (9, -7), (-9, -7), (0, 9), (0, -9), (10, 0), (-10, 0)): a.line((x, F + 8, z), (x + i, top(x + i, z + j) - 0.6, z + j), WC, 0.62)
        a.box(x - 2, F + 1, z - 2, x + 2, F + 1, z + 2, LG); [a.put(x + i, F + 1, z + j, "bench", b) for i, j, b in ((0, 3, "n"), (1, 3, "n"), (0, -3, "s"), (-1, -3, "s"))]
        a.box(x + 1, F + 6, z + 2, x + 1, F + 6, z + 2, "lamp"); a.box(x - 1, F + 6, z - 2, x - 1, F + 6, z - 2, "lamp")
# the middle: a real wood that came in through the roof, and a globe of rings above the blue floor
a.cyl(131, F + 1, 74, 6.5, F + 1, "limestone_block"); a.cyl(131, F + 1, 74, 5.5, F + 1, "autumn_grass"); a.tree(131, F + 2, 74, 1.7, "maple_log", "maple_leaves", 5)
for u, v in ((127, 77), (134, 71), (128, 71), (135, 76)): a.box(u, F + 2, v, u, F + 2, v, "fern")
for ax in range(3):
    for t in np.linspace(0, 6.283, 150):
        q = [6 * math.cos(t), 6 * math.sin(t), 0]; c = (106 + q[ax % 3] , F + 15 + q[(ax + 1) % 3], 88 + q[(ax + 2) % 3]); c = tuple(int(round(k)) for k in c)
        a.v[c] = V(("bronze_block", "gold_block", "light_blue_concrete")[ax])
a.dome(106, F + 15, 88, 2.4, "azure_lamp"); a.dome(106, F + 15, 88, 2.4, "azure_lamp", up=False); a.box(106, F + 22, 88, 106, int(top(106, 88)), 88, "black_iron")
# board of departures: every line amber, one line green
a.box(84, F + 9, 100, 128, F + 17, 101, "black_concrete"); a.box(83, F + 8, 100, 83, F + 18, 101, GS); a.box(129, F + 8, 100, 129, F + 18, 101, GS); [a.box(k, F + 18, 100, k, int(top(k, 100)), 100, "black_iron") for k in (90, 122)]
for i in range(4):
    for k in range(86, 127):
        if (k * 7 + i * 5 + k // 4) % 9 > 1 and k not in (99, 100, 113, 114): a.v[k, F + 16 - i * 2, 99] = V("lime_concrete" if i == 3 else "amber_lamp"); a.v[k, F + 16 - i * 2, 102] = V("lime_concrete" if i == 3 else "amber_lamp")
# check-in islands: counters, scales, screens, a queue of ropes; cafés and shops along the south wall
for x in (66, 72, 90, 118, 142):
    for z in range(78, 93, 3): a.put(x, F + 1, z, "kitchen_counter", "e"); a.box(x, F + 1, z + 1, x, F + 1, z + 1, "navy_panel"); a.box(x, F + 2, z + 1, x, F + 2, z + 1, "exchange_terminal"); a.box(x, F + 1, z + 2, x, F + 1, z + 2, "metal_grate")
    a.box(x, F + 6, 78, x, F + 7, 92, "blue_concrete"); a.box(x, F + 1, 77, x, F + 7, 77, GS); a.box(x, F + 1, 93, x, F + 7, 93, GS); [a.box(x, F + 5, z, x, F + 5, z, "lamp") for z in (81, 89)]
for k, (x, c) in enumerate(((40, "red_concrete"), (76, "yellow_concrete"), (118, "cyan_concrete"), (156, "purple_concrete"))):
    a.room(x, F, 102, x + 14, F + 6, 109, LG, "parquet", WC); a.box(x + 1, F + 1, 102, x + 13, F + 4, 102, "tower_glass"); a.box(x + 6, F + 1, 102, x + 8, F + 4, 102, "air"); a.box(x, F + 5, 101, x + 14, F + 6, 101, c); a.put(x + 4, F + 5, 106, "ceiling_light", on=True); a.put(x + 11, F + 5, 106, "ceiling_light", on=True)
    if k == 0: [a.put(u, F + 1, 107, "bookcase", "s") for u in range(x + 2, x + 13) if u % 4]; a.put(x + 3, F + 1, 104, "coffee_table"); a.put(x + 2, F + 1, 104, "green_armchair", "w")
    if k == 1: a.box(x + 2, F + 1, 106, x + 12, F + 1, 106, "oak_planks"); [a.put(u, F + 1, 105, "bar_stool") for u in range(x + 3, x + 13, 2) if not x + 5 < u < x + 9]; a.put(x + 12, F + 1, 108, "fridge", "s"); a.put(x + 11, F + 1, 108, "stove", "s"); a.put(x + 4, F + 2, 106, "tea_set")
    if k == 2: [a.put(u, F + 1, 107, "arcade", "s") for u in range(x + 2, x + 13, 2)]
    if k == 3: [a.put(u, F + 1, 107, n, "s") for u, n in ((x + 2, "desk_globe"), (x + 4, "telescope"), (x + 10, "trophy"), (x + 12, "holo_globe"))]; a.box(x + 2, F + 1, 104, x + 3, F + 1, 104, "crate")
for k in range(46): 
    u, v = int(r.integers(x0 + 3, x1 - 3)), int(r.integers(z0 + 14, z1 - 10))
    if a.v[u, F + 1, v] == 1 and a.v[u, F, v] > 1: a.v[u, F + 1, v] = V(("red_wool", "blue_wool", "leaf_litter", "black_concrete", "brown_concrete", "leaf_litter")[k % 6]) if a.v[u + 1, F + 1, v] == 1 and a.v[u - 1, F + 1, v] == 1 else 1
# the train: a white beam eleven above the floor from end to end of the land, the train on it half out of the hall
TY, TZ = F + 11, 63
for x in range(6, 206):
    if 186 < x < 194: continue
    drop = max(0, x - 193) // 3
    a.box(x, TY - 1 - drop, TZ - 1, x, TY - drop, TZ + 1, LG); a.box(x, TY - drop, TZ, x, TY - drop, TZ, "azure_lamp" if x % 6 == 0 else GS)
for x in list(range(12, 34, 10)) + list(range(46, 172, 18)) + [181, 200]:
    y = g.y(x, TZ) if not x0 <= x <= x1 else F
    a.box(x, y, TZ - 1, x + 1, TY - 2 - (2 if x > 193 else 0), TZ + 1, LG)
a.box(x0, TY - 1, TZ - 4, x0, TY + 7, TZ + 4, "air"); a.box(x1, TY - 1, TZ - 4, x1, TY + 7, TZ + 4, "air"); a.box(x0, TY - 1, TZ - 1, x0, TY, TZ + 1, LG); a.box(x1, TY - 1, TZ - 1, x1, TY, TZ + 1, LG)
def train(x0, x1, y, z):
    n = x1 - x0
    for x in range(x0, x1 + 1):
        t = min(x - x0, x1 - x); full = min(1, (t + 1) / 12) ** 0.5; hh = 1.5 + 4.5 * full; ww = 1.4 + 1.8 * full
        car = (x - x0) % 21 == 20 and 10 < x - x0 < n - 10
        for u in range(-3, 4):
            for h in range(0, 7):
                d = (abs(u) / ww) ** 3 + (max(0, h - 1) / (hh - 1)) ** 3
                if d > 1: continue
                inner = abs(u) < 2.5 and 1 <= h < hh - 1.4 and t > 7 and not car
                a.v[x, y + 1 + h, z + u] = 1 if inner and h >= 1 else V("black_glass" if h in (3, 4) and not car and (t > 6 and (x - x0) % 7 not in (0,)) or h >= 2 and 3 < t <= 7 and h > 2 else ("orange_concrete" if h == 2 else WC))
        if t > 7 and not car: a.box(x, y + 1, z - 2, x, y + 1, z + 2, "blue_wool"); a.put(x, y + 2, z - 2, "office_chair", "w") if x % 3 == 0 else None; a.put(x, y + 2, z + 2, "office_chair", "w") if x % 3 == 0 else None
        if car: a.box(x, y + 1, z - 1, x, y + 1, z + 1, GS); a.box(x, y + 2, z - 1, x, y + 4, z + 1, "air")
        if x % 9 == 4 and t > 7: a.box(x, y + 6, z, x, y + 6, z, "lamp")
train(20, 103, TY, TZ)
a.box(x0 + 6, TY + 1, TZ + 4, 118, TY + 1, TZ + 7, "checker_tiles"); a.box(x0 + 6, TY + 1, TZ + 4, 118, TY + 1, TZ + 4, "yellow_concrete")     # platform on the beam's south side
for x in range(x0 + 6, 119): a.v[x, TY + 2, TZ + 7] = V("light_blue_glass") if not 100 <= x <= 104 else 1
for x in range(x0 + 10, 118, 14): a.box(x, F + 1, TZ + 6, x, TY, TZ + 6, GS)
for x in (56, 77, 92): a.box(x, TY + 2, TZ + 2, x + 1, TY + 4, TZ + 4, "air"); a.box(x, TY + 1, TZ + 3, x + 1, TY + 1, TZ + 3, WC)
for j in range(11): a.box(101, F + 1 + 10 - j, TZ + 8 + j, 103, F + 1 + 10 - j, TZ + 8 + j, "metal_grate"); a.box(101, F + 12 - j, TZ + 8 + j, 103, F + 15 - j, TZ + 8 + j, "air"); a.box(100, F + 12 - j, TZ + 8 + j, 100, F + 12 - j, TZ + 8 + j, WC); a.box(104, F + 12 - j, TZ + 8 + j, 104, F + 12 - j, TZ + 8 + j, WC)
a.box(101, TY + 1, TZ + 7, 103, TY + 1, TZ + 7, "checker_tiles"); a.box(101, TY + 2, TZ + 7, 103, TY + 4, TZ + 7, "air")
# below: the baggage hall. Belts at three heights, thousands of cases, one lit cage at the end
b0, bx0, bx1, bz0, bz1 = 4, 60, 150, 70, 100
a.box(bx0 - 1, b0 - 1, bz0 - 1, bx1 + 1, F - 1, bz1 + 1, CO); a.box(bx0, b0 + 1, bz0, bx1, F - 2, bz1, "air"); a.box(bx0, b0, bz0, bx1, b0, bz1, "concrete_tiles"); [a.box(bx0 - 1, y, z, bx1 + 1, y, z, "yellow_concrete") for y in (b0 + 3, b0 + 4) for z in (bz0 - 1, bz1 + 1)]; [a.box(bx0 - 1, y, z, bx1 + 1, y, z, LG) for y in range(b0 + 5, F - 1) for z in (bz0 - 1, bz1 + 1)]
for x in range(bx0 + 10, bx1, 16):
    for z in (76, 94): a.box(x, b0 + 1, z, x + 1, F - 2, z + 1, "reinforced_concrete"); a.box(x, b0 + 6, z - 1, x + 1, b0 + 6, z - 1, "lamp")
    a.box(x + 5, F - 2, 85, x + 9, F - 2, 86, "lamp"); [a.box(x + 7, b0 + 6, z, x + 9, b0 + 6, z, "lamp") for z in (bz0, bz1)]
for x in range(bx0, bx1 - 8): 
    y = b0 + 3 + int(round(2 * math.sin(x / 9)));  a.box(x, y, 79, x, y, 81, "black_concrete"); a.box(x, y, 78, x, y, 78, "yellow_concrete"); a.box(x, y, 82, x, y, 82, "yellow_concrete")
    if (x * 7) % 5 < 2: a.box(x, y + 1, 79 + x % 3, x, y + 1, 79 + x % 3, ("red_wool", "brown_concrete", "blue_wool", "green_wool", "purple_concrete")[x % 5])
    if x % 12 == 0: a.box(x, b0 + 1, 80, x, y - 1, 80, GS)
for t in np.linspace(0, 6.283, 260):   # a carousel
    u, v = 128 + 14 * math.cos(t), 91 + 5.5 * math.sin(t); a.box(int(round(u)), b0 + 1, int(round(v)), int(round(u)), b0 + 1, int(round(v)), "black_concrete")
for k, t in enumerate(np.linspace(0, 6.283, 34)):
    if k % 3: u, v = int(round(128 + 14 * math.cos(t))), int(round(91 + 5.5 * math.sin(t))); a.box(u, b0 + 2, v, u, b0 + 2, v, ("orange_wool", "black_concrete", "cyan_wool", "red_wool", "brown_concrete")[k % 5])
for k in range(30):       # heaps
    u, v = int(r.integers(bx0 + 2, 106)), int(r.integers(86, bz1 - 1)); n = int(r.integers(1, 4))
    if a.v[u, b0 + 1, v] == 1 and not (100 <= u <= 108): [a.box(u + q % 2, b0 + 1 + q // 2, v, u + q % 2, b0 + 1 + q // 2, v, ("red_wool", "brown_concrete", "blue_wool", "green_wool", "magenta_wool", "crate")[(k + q) % 6]) for q in range(n)]
a.box(144, b0 + 1, 72, 144, F - 2, 80, "metal_grate"); a.box(144, b0 + 1, 80, 150, F - 2, 80, "metal_grate"); a.box(144, b0 + 1, 74, 144, b0 + 3, 75, "air"); a.box(147, F - 2, 76, 148, F - 2, 76, "lamp")
for j in range(F - b0):    # stair down behind the check-in desks
    y = F - j; a.box(112 - j, y + 1, 96, 112 - j, min(F + 3, y + 4), 98, "air"); a.box(112 - j, y, 96, 112 - j, y, 98, "smooth_stone")
a.box(94, F + 1, 95, 113, F + 1, 95, "light_blue_glass"); a.box(94, F + 1, 99, 113, F + 1, 99, "light_blue_glass"); a.box(94, F + 1, 95, 94, F + 1, 99, "light_blue_glass")
# outside: the pod loop, round a pond with one big stone sail
cx, cz = 106, 135
for x in range(cx - 30, cx + 31):
    for z in range(cz - 16, cz + 17):
        d = math.hypot((x - cx) / 27, (z - cz) / 14)
        if d < 0.62: a.v[x, F, z] = V("water") if d < 0.56 else V("white_marble"); a.v[x, F - 1, z] = V("mosaic_blue")
        elif 0.86 < d < 1.05: a.v[x, F, z] = V("light_blue_concrete" if 0.93 < d < 0.98 else "smooth_stone")
a.box(cx + 13, F, cz, cx + 14, F, cz + 1, "white_marble")
for k, (t, c) in enumerate(((0.35, "red_concrete"), (0.95, "yellow_concrete"), (2.0, "lime_concrete"), (2.7, "light_blue_concrete"), (3.9, "orange_concrete"), (5.3, "pink_concrete"))):
    u, v = int(round(cx + 26 * math.cos(t))), int(round(cz + 13.3 * math.sin(t))); a.dome(u, F + 1, v, 2.6, c, 3.8); a.dome(u, F + 1, v, 1.8, "air", 2.8)
    s, X3, Y3, Z3 = a.near(u, F + 2, v, 3, 1); m = (a.v[s] == V(c)) & (Y3 >= F + 2) & (Y3 <= F + 3); a.v[s][m] = V("tower_glass"); a.box(u - 1, F + 1, v + 1, u, F + 2, v + 3, "air"); a.put(u, F + 1, v - 1, "office_chair", "n")
for h in range(24): w = 7 * (1 - h / 24) ** 0.8; a.box(int(cx - w), F + h, cz - 1, int(cx + w * 0.3), F + h, cz, "white_marble")
# shuttle pad: the ship standing on its tail between two arms; the other pad, burnt black, is empty
px, pz = 141, 27; a.cyl(px, S, pz, 17, S, "smooth_stone"); a.cyl(px, S, pz, 13, S, "hazard_stripe", inner=12); a.cyl(px, S - 3, pz, 4, S, "black_concrete"); a.cyl(px, S - 2, pz, 3, S, "air")
for y in range(0, 40):
    q = 4.2 if y < 26 else 4.2 * math.sqrt(max(0, 1 - ((y - 26) / 14.5) ** 2)); a.cyl(px, S + 5 + y, pz, max(0.4, q), S + 5 + y, WC if y % 13 else "orange_concrete")
    if y < 24: w = int(13 * (1 - y / 24) ** 0.7) + 2; a.box(px - w, S + 5 + y, pz, px + w, S + 5 + y, pz, WC); a.box(px - w, S + 5 + y, pz, px - w + 1, S + 5 + y, pz, "orange_concrete"); a.box(px + w - 1, S + 5 + y, pz, px + w, S + 5 + y, pz, "orange_concrete")
    if y < 17: a.box(px, S + 5 + y, pz - 5 - int((17 - y) * 0.4), px, S + 5 + y, pz - 4, WC)
a.box(px - 2, S + 35, pz + 2, px + 2, S + 37, pz + 4, "black_glass"); a.cyl(px, S + 11, pz, 3, S + 29, "air"); a.cyl(px, S + 10, pz, 3, S + 10, LG); a.cyl(px, S + 20, pz, 3, S + 20, LG); [a.box(px + s * 4, y, pz - 1, px + s * 4, y + 1, pz + 1, "tower_glass") for s in (-1, 1) for y in (S + 13, S + 23, S + 27)]
for y in (S + 11, S + 21): [a.put(px + i, y, pz + j, "red_armchair", "n") for i, j in ((-2, -1), (0, -2), (2, -1))]; a.box(px, y + 7, pz, px, y + 7, pz, "lamp")
a.box(px, S + 12, pz + 4, px, S + 13, pz + 4, "air")
for i, j in ((-2, 0), (2, 0), (0, 2)): a.cone(px + i, S + 2, pz + j, 1.6, S + 4, "copper_block", 1)
for i, j in ((-9, 0), (9, 0), (0, 4), (0, -9)): a.box(px + i, S + 1, pz + j, px + i, S + 4 + (1 if abs(i) == 9 else 0), pz + j, "old_steel")
gx, gz = px, pz + 12   # gantry south of it, with a stair and a bridge to the door
[a.box(gx + i, S + 1, gz + j, gx + i, S + 34, gz + j, "bridge_red") for i in (-3, 3) for j in (-3, 3)]; [a.walls(gx - 3, S + k, gz - 3, gx + 3, S + k, gz + 3, "bridge_red") for k in (6, 17, 27, 34)]
a.spiral(gx, gz, S, S + 10, "metal_grate", 2, GS); a.box(gx - 1, S + 10, pz + 4, gx + 1, S + 10, gz - 3, "metal_grate"); a.box(gx - 1, S + 11, pz + 4, gx + 1, S + 13, gz - 3, "air"); a.box(px, S + 11, pz + 3, px, S + 13, pz + 4, "air")
a.box(gx - 3, S + 10, gz - 3, gx + 3, S + 10, gz - 3, "metal_grate"); a.box(gx - 2, S + 10, gz - 2, gx - 2, S + 10, gz, "metal_grate"); a.box(gx - 3, S + 1, gz - 1, gx - 3, S + 3, gz + 1, "air")
a.box(gx, S + 35, gz, gx, S + 40, gz, "bridge_red"); a.box(gx, S + 41, gz, gx, S + 41, gz, "amber_lamp")
a.spiral(px + 1, pz + 1, S + 10, S + 20, "metal_grate", 1, None)
qx, qz = 52, 29; a.cyl(qx, S, qz, 16, S, "smooth_stone"); a.cyl(qx, S, qz, 12, S, "hazard_stripe", inner=11); a.cyl(qx, S, qz, 8, S, "black_concrete"); [a.v.__setitem__((u, S, v), V("ash_rock")) for u in range(qx - 14, qx + 15) for v in range(qz - 14, qz + 15) if math.hypot(u - qx, v - qz) < 6 + 9 * hole[u, v] and r.random() < 0.6]
for k in range(4): u, v = int(qx + 13 * math.cos(k * 1.57 + 0.8)), int(qz + 13 * math.sin(k * 1.57 + 0.8)); a.box(u, S + 1, v, u, S + 5, v, "bridge_red"); a.box(u, S + 6, v, u, S + 6, v, "amber_lamp")
# the tower: a thin stem with a saucer of glass
tx, tz = 183, 133; a.cyl(tx, S, tz, 4.4, S + 44, WC, inner=3.3); a.cyl(tx, S, tz, 6, S, "smooth_stone"); a.cone(tx, S + 38, tz, 4, S + 44, LG, 9); a.cyl(tx, S + 44, tz, 9.5, S + 44, "parquet"); a.cyl(tx, S + 45, tz, 9.5, S + 49, "tower_glass"); a.cyl(tx, S + 45, tz, 8.6, S + 49, "air"); a.cone(tx, S + 50, tz, 11, S + 53, WC, 3); a.cyl(tx, S + 38, tz, 3.2, S + 45, "air")
a.spiral(tx, tz, S, S + 44, "metal_grate", 2, GS); a.box(tx - 6, S + 1, tz - 1, tx - 3, S + 4, tz + 1, "air"); a.box(tx, S + 54, tz, tx, S + 62, tz, GS); a.box(tx, S + 63, tz, tx, S + 63, tz, "amber_lamp"); [a.box(tx + int(8 * math.cos(t)), S + 45, tz + int(8 * math.sin(t)), tx + int(8 * math.cos(t)), S + 45, tz + int(8 * math.sin(t)), "navy_panel" if k % 3 else "exchange_terminal") for k, t in enumerate(np.linspace(0.5, 5.7, 26))]; [a.box(tx + i, S + 49, tz + j, tx + i, S + 49, tz + j, "lamp") for i, j in ((5, 0), (-5, 0), (0, 5), (0, -5))]
for y in range(S + 8, S + 40, 8): a.box(tx + 4, y, tz, tx + 4, y + 1, tz, "tower_glass"); a.box(tx, y + 3, tz - 4, tx, y + 3, tz - 4, "lamp")
def wood(x, y, z, k): a.tree(x, y, z, 1.0 + (k % 3) * 0.2, "maple_log" if k % 3 else "birch_log", "maple_leaves" if k % 3 else "birch_leaves", k) if k % 5 else a.box(x, y, z, x, y, z, "berry_bush")
g.scatter(70, wood, gap=3); g.plants(0.16, ("tall_grass", "fern", "dry_grass", "brown_mushroom", "tall_grass"))
[a.lamp(u, g.y(u, v) + 1, v, 5, GS, "street_lantern") for u, v in ((100, 166), (112, 158), (80, 120), (132, 120), (160, 130), (86, 42), (106, 42)) if a.v[u, g.y(u, v) + 1, v] < 2]
p.chest(a, 148, b0 + 1, 74, "city", "vault"); p.chest(a, 66, TY + 2, TZ - 1, "city", "chest"); p.chest(a, tx + 5, S + 45, tz + 4, "industrial", "chest"); p.chest(a, px - 1, S + 21, pz + 1, "science", "chest"); p.chest(a, 160, F + 1, 107, "city", "crate"); p.chest(a, 66, b0 + 1, 73, "city", "crate")
p.pad(88, 30, y=98, at=(0, 0))
