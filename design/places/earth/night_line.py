"""The Night Line: an underground railway. From a green iron pavilion on a small square the long stairs go down to a hall of gold and blue pictures; a train stands
stuck in the tunnel with its lights on; at the far end lies a station that was never opened, where people held a market by lantern light. Below it all is
older water, and the first car of the first line."""
from land import *

p = Place("earth_night_line", "The Night Line", "earth", lat=47.5, lon=19.05, r=118, kind="industrial", loot="city", lights=10,
          text="Next train: 2 min. It has said so for a very long time.")
W, D, H, S = 204, 112, 92, 62
a = p.piece("line", W, H, D, sit="fixed", y=109 - S, base="stone"); a.either = True
V, r = p.num, rng("night line"); WC, LG, GS, CO = "white_concrete", "light_grey_concrete", "steel_beam", "grey_concrete"
g = Land(p, a, S, "night", lambda X, Z: 4 * noise2(W, D, 36, "nl"), edge=9, rough=16, soft=18, corner=40); X, Z = g.X, g.Z
g.plot(8, 34, 44, 38, 2, y=S, name="path_stones"); g.plot(164, 40, 26, 26, 2, y=S, name="path_stones")
g.trail([(52, 53), (84, 62), (120, 60), (164, 53)], 2.4, "gravel", blend=6)
g.done(grass="autumn_grass", clear=30)
F, ZC = S - 27, 53                                     # floor of the platforms

def vault(x0, x1, zc, half, y, rise, wall, rib, floor, every=6, low=4):
    """A long hall with a round roof: low upright walls, then an arch. Open at both ends only where something else opens it."""
    for z in range(zc - half - 2, zc + half + 3):
        u = abs(z - zc) / half; top = y + low + int(round(rise * math.sqrt(max(0, 1 - u * u)))) if u <= 1 else y + low
        a.box(x0 - 2, y - 2, z, x1 + 2, top + 2, z, "stone")
        if u > 1:
            if abs(z - zc) == half + 1: a.box(x0, y + 1, z, x1, y + low + 1, z, wall)
            continue
        a.box(x0, y, z, x1, y, z, floor); a.box(x0, y + 1, z, x1, top, z, "air"); a.box(x0, top + 1, z, x1, top + 1, z, wall)
        nxt = y + low + int(round(rise * math.sqrt(max(0, 1 - min(1, (abs(z - zc) + 1) / half) ** 2)))); a.box(x0, min(nxt, top) + 1, z, x1, top + 1, z, wall) if nxt < top else None
        a.box(x0 - 1, y + 1, z, x0 - 1, top + 1, z, wall); a.box(x1 + 1, y + 1, z, x1 + 1, top + 1, z, wall)
    for x in range(x0 + 2, x1, every):
        for z in range(zc - half, zc + half + 1):
            u = abs(z - zc) / half; top = y + low + int(round(rise * math.sqrt(max(0, 1 - u * u)))); a.box(x, top, z, x, top, z, rib)
        for s in (-1, 1): a.box(x, y + 1, zc + s * half, x, y + low, zc + s * half, rib)

def tube(x0, x1, zc, y, broken=None):
    """A running tunnel, ring by ring, with the rail bed two below the platform."""
    for x in range(x0, x1 + 1):
        for z in range(zc - 6, zc + 7):
            for h in range(-5, 8):
                d = math.hypot(z - zc, h - 1)
                if d <= 6.2 and d > 4.6: a.v[x, y + h, z] = V("cinder_block" if x % 5 else GS) if a.v[x, y + h, z] != 1 else 1
                elif d <= 4.6: a.v[x, y + h, z] = V("river_stones") if h <= -3 else (V(CO) if h == -2 else 1)
        for s in (-1, 1): a.v[x, y - 2, zc + s * 2] = V("rusty_steel")
        if x % 2 == 0: a.box(x, y - 2, zc - 1, x, y - 2, zc + 1, "dark_beam")
        if x % 12 == 5: a.v[x, y + 3, zc + 4] = V("lamp") if (x // 12) % 3 else V("glow_moss_block")

# ---- the first station: one wide platform, a track on either side, gold ribs, pictures of the night sky on the walls
AX0, AX1 = 58, 108
vault(AX0, AX1, ZC, 15, F, 11, "mosaic_blue", "mosaic_gold", "white_marble")
for x in range(AX0, AX1 + 1):
    for s in (-1, 1):
        a.box(x, F - 3, ZC + s * 11 - 3, x, F - 3, ZC + s * 11 + 3, "river_stones"); a.box(x, F - 2, ZC + s * 11 - 3, x, F, ZC + s * 11 + 3, "air"); a.box(x, F - 2, ZC + s * 11 - 3, x, F - 2, ZC + s * 11 + 3, CO)
        [a.v.__setitem__((x, F - 2, ZC + s * 11 + q), V("rusty_steel")) for q in (-2, 2)]; a.box(x, F, ZC + s * 7, x, F, ZC + s * 7, "yellow_concrete"); a.box(x, F - 1, ZC + s * 7, x, F - 1, ZC + s * 7, CO)
        a.box(x, F - 3, ZC + s * 15, x, F, ZC + s * 15, "black_marble")
    for z in range(ZC - 6, ZC + 7): a.v[x, F, z] = V("black_marble" if (x % 12 in (4, 5)) and abs(z - ZC) < 5 else ("red_sandstone" if abs(z - ZC) == 5 else "white_marble"))
for x in range(AX0 + 8, AX1 - 2, 12):   # chandeliers of gold, big enough to stand under
    a.box(x, F + 12, ZC, x, F + 15, ZC, "black_iron"); [a.v.__setitem__((x + int(round(3 * math.cos(t))), F + 11, ZC + int(round(3 * math.sin(t)))), V("gold_block" if k % 2 else "lamp")) for k, t in enumerate(np.arange(0, 6.2, 0.3926))]; a.box(x - 2, F + 11, ZC, x + 2, F + 11, ZC, "gold_block"); a.box(x, F + 11, ZC - 2, x, F + 11, ZC + 2, "gold_block"); a.box(x, F + 10, ZC, x, F + 10, ZC, "lamp")
for x in range(AX0 + 2, AX1, 12):
    for s in (-1, 1): a.cyl(x + 6, F + 1, ZC + s * 4, 0.9, F + 1, "black_marble"); a.put(x + 1, F + 1, ZC + s * 1, "bench", "n" if s > 0 else "s"); a.put(x + 2, F + 1, ZC + s * 1, "bench", "n" if s > 0 else "s")
for x in range(AX0 + 8, AX1 - 2, 12):   # lamp posts between the benches, and light under the pictures
    for s in (-1, 1): a.box(x, F + 1, ZC + s * 5, x, F + 3, ZC + s * 5, "bronze_block"); a.box(x, F + 4, ZC + s * 5, x, F + 5, ZC + s * 5, "lamp"); a.box(x + 5, F + 1, ZC + s * 15, x + 6, F + 1, ZC + s * 15, "lamp")
for x in (AX0 + 1, AX1 - 1):            # a step at each end of the platforms, up from the tracks
    for s in (-1, 1): a.box(x, F - 1, ZC + s * 8, x + 1, F - 1, ZC + s * 8, "hazard_stripe")
def night(x, s, k):   # a round picture on the wall over the track: moon, sun, ship, tree
    for i in range(-3, 4):
        for h in range(-3, 4):
            q = math.hypot(i, h)
            if q < 3.5: a.v[x + i, F + 3 + h if h > -3 else F + 1, ZC + s * 16] = V("gold_block" if q > 2.7 else ("white_marble" if (k == 0 and math.hypot(i - 1, h - 0.6) > 1.6 and q < 2.4) or (k == 1 and (i * h == 0 or abs(i) == abs(h))) or (k == 2 and (h == -1 or i == 0 or h > 0 and 0 < i < 3 - h)) or (k == 3 and (h > 0 and q < 2.6 or i == 0)) else "black_marble"))
for k, x in enumerate((66, 78, 90, 102)): night(x, -1, k); night(x, 1, 3 - k)
# ---- pavilion and the long stairs
PX, PZ = 14, ZC
a.box(PX, S, PZ - 9, PX + 17, S, PZ + 9, "checker_tiles")
for x in range(PX, PX + 18):
    for z in range(PZ - 10, PZ + 11):
        h = 7 + int(round(4.5 * math.sqrt(max(0, 1 - ((z - PZ) / 10.4) ** 2)))); a.v[x, S + h, z] = V("green_copper" if x % 4 == 1 or abs(z - PZ) > 8 else "yellow_glass")
        if x in (PX, PX + 17):
            for y in range(S + 6, S + h): a.v[x, y, z] = V("green_copper" if (z + y) % 3 == 0 or y == S + 6 else "yellow_glass")
for x in range(PX, PX + 18):
    for s in (-1, 1): a.box(x, S + 1, PZ + s * 9, x, S + 6, PZ + s * 9, "green_copper" if x % 4 == 1 else "light_blue_glass"); a.v[x, S + 1, PZ + s * 9] = V("polished_granite")
for z in (PZ - 9, PZ - 5, PZ + 5, PZ + 9): a.box(PX, S + 1, z, PX, S + 6, z, "green_copper")
for z in range(PZ - 8, PZ + 9): a.box(PX + 17, S + 1, z, PX + 17, S + 5, z, "light_blue_glass" if z % 4 else "green_copper")
a.box(PX - 2, S + 9, PZ - 4, PX - 1, S + 11, PZ + 4, "blue_concrete"); a.box(PX - 2, S + 10, PZ - 3, PX - 2, S + 10, PZ + 3, "amber_lamp")
for z, h in ((-6, 0), (6, 0)): a.box(PX - 5, S + 1, PZ + z, PX - 5, S + 6, PZ + z, "green_copper"); a.box(PX - 5, S + 7, PZ + z, PX - 5, S + 7, PZ + z, "red_glass"); a.box(PX - 5, S + 8, PZ + z, PX - 5, S + 8, PZ + z, "lamp")
for z in (-6, 6): a.put(PX + 4, S + 1, PZ + z, "bench", "n" if z < 0 else "s"); a.box(PX + 8, S + 1, PZ + z + (1 if z > 0 else -1), PX + 9, S + 3, PZ + z + (1 if z > 0 else -1), "exchange_terminal"); a.box(PX + 6, S + 10, PZ + z // 2, PX + 6, S + 10, PZ + z // 2, "lamp")
SX = PX + 8                                            # first step; one down for every step forward
n = S - F
for j in range(-2, AX0 - SX + 1):
    x = SX + j; y = S - max(0, min(n, j))
    if j < 0: continue
    a.box(x, y - 2, PZ - 6, x, y + 9, PZ + 6, "stone") if y + 9 < S - 1 else a.box(x, y - 2, PZ - 6, x, S - 1, PZ + 6, "stone")
    a.box(x, y, PZ - 5, x, y, PZ + 5, "smooth_stone")
    for z in range(PZ - 5, PZ + 6):
        q = abs(z - PZ); top = y + (7 if q < 3 else 6 if q < 5 else 5)
        a.box(x, y + 1, z, x, min(top, S + 5) if x < PX + 17 else top, z, "air")
        if y + 9 < S: a.v[x, top + 1, z] = V("mosaic_blue" if x % 6 else "mosaic_gold")
    for z in (PZ - 6, PZ + 6): a.box(x, y + 1, z, x, min(y + 6, S), z, "white_marble" if x % 6 else "mosaic_gold")
    for z in (PZ - 2, PZ + 2): a.box(x, y + 1, z, x, y + 1, z, "bronze_block"); a.box(x, y + 2, z, x, y + 3, z, "lamp" if x % 7 == 3 else "air")
    for z in (PZ - 1, PZ, PZ + 1): a.v[x, y, z] = V("metal_grate") if y < S else a.v[x, y, z]
a.box(PX + 6, S + 1, PZ - 6, SX + 10, S + 1, PZ - 6, "green_copper"); a.box(PX + 6, S + 1, PZ + 6, SX + 9, S + 1, PZ + 6, "green_copper")
a.box(AX0 - 2, F + 1, PZ - 5, AX0, F + 5, PZ + 5, "air"); a.box(AX0 - 2, F, PZ - 5, AX0, F, PZ + 5, "white_marble")
for z in (PZ - 2, PZ + 2): a.v[AX0 - 1, F + 1:F + 4, z] = 1; a.v[AX0, F + 1:F + 4, z] = 1; a.v[AX0 - 2, F + 1:F + 4, z] = 1
# ---- the tunnels, and the train that never came
N, T = ZC - 11, ZC + 11
tube(AX1 + 1, 150, T, F); tube(AX1 + 1, 140, N, F); tube(38, AX0 - 1, T, F); tube(38, AX0 - 1, N, F)
for x, z in ((38, T), (38, N)):          # west ends: buffer stops and a grown-over fall of earth
    a.box(x - 1, F - 3, z - 5, x, F + 6, z + 5, "stone"); a.box(x + 2, F - 1, z - 3, x + 2, F, z + 3, "hazard_stripe"); [a.box(x + 1, F - 1, z + q, x + 1, F + (q * 7) % 4, z + q, "coarse_dirt") for q in range(-4, 5)]
def car(x, zc, L=17, col="orange_concrete", front=0):
    a.box(x, F - 1, zc - 3, x + L, F + 5, zc + 3, col); a.box(x, F + 5, zc - 2, x + L, F + 5, zc + 2, LG); a.box(x + 1, F, zc - 2, x + L - 1, F, zc + 2, "checker_tiles"); a.box(x + 1, F + 1, zc - 2, x + L - 1, F + 4, zc + 2, "air")
    a.box(x + 1, F - 1, zc - 3, x + L - 1, F - 1, zc + 3, "black_iron"); a.box(x + 2, F + 2, zc - 3, x + L - 2, F + 3, zc - 3, "tower_glass"); a.box(x + 2, F + 2, zc + 3, x + L - 2, F + 3, zc + 3, "tower_glass"); a.box(x, F + 4, zc - 3, x + L, F + 4, zc - 3, WC); a.box(x, F + 4, zc + 3, x + L, F + 4, zc + 3, WC)
    for q in (x, x + L): a.box(q, F + 1, zc, q, F + 3, zc, "air")
    for q in range(x + 2, x + L - 1):
        if (q - x) % 6 not in (3, 4): a.put(q, F + 1, zc - 2, "red_sofa", "n"); a.put(q, F + 1, zc + 2, "red_sofa", "s")
    for q in (x + 4, x + L - 4): a.v[q, F + 4, zc] = V("lamp")
    a.box(x + L + 1, F, zc - 1, x + L + 1, F, zc + 1, "metal_grate"); a.box(x + L + 1, F + 1, zc - 1, x + L + 1, F + 3, zc + 1, "air")
for k in range(3): car(100 + k * 19 - 2, T)
a.box(98, F, T, 98, F + 3, T, "air"); a.box(97, F, T - 1, 97, F, T + 1, "metal_grate"); a.box(155, F + 1, T, 155, F + 3, T, "air")
a.box(101, F, T - 4, 103, F, T - 4, "metal_grate"); a.box(101, F + 1, T - 3, 102, F + 3, T - 3, "air")       # a door pushed open at the platform
p.chest(a, 125, F + 1, T + 1, "city", "crate")
# ---- the station that never opened: brick and bare rock, lanterns on strings, stalls, a stair of daylight at the end
BX0, BX1, BZ = 152, 194, ZC
vault(BX0, BX1, BZ, 16, F, 9, "brick_block", "dark_beam", "concrete_tiles", every=7, low=5)
a.box(BX0 - 3, F - 3, T - 3, BX0 + 14, F, T + 3, "air"); a.box(BX0 - 3, F - 3, T - 3, BX0 + 14, F - 3, T + 3, "river_stones"); a.box(BX0 - 3, F - 2, T - 3, BX0 + 14, F - 2, T + 3, CO); [a.box(BX0 - 3, F - 2, T + q, BX0 + 13, F - 2, T + q, "rusty_steel") for q in (-2, 2)]
a.box(BX0 - 2, F - 1, T - 3, BX0, F + 4, T + 3, "air")
car(138, T); a.box(156, F - 1, T - 2, 157, F - 1, T + 2, CO); a.box(156, F, T - 1, 157, F, T + 1, "metal_grate"); a.box(158, F - 1, T - 1, 158, F - 1, T + 1, CO); a.box(156, F, T - 4, 157, F, T - 2, "metal_grate")
a.box(155, F + 1, T - 1, 157, F + 4, T + 1, "air")
stalls = [(160, BZ - 11, "red_awning", "red_wool"), (168, BZ - 12, "blue_awning", "blue_wool"), (163, BZ - 5, "gold_awning", "yellow_wool"), (162, BZ + 2, "blue_awning", "green_wool"), (171, BZ + 3, "red_awning", "magenta_wool"), (178, BZ + 9, "gold_awning", "cyan_wool")]
for k, (x, z, aw, wl) in enumerate(stalls):
    for u in (0, 5):
        for w in (0, 3): a.box(x + u, F + 1, z + w, x + u, F + 3, z + w, "dark_beam")
    a.box(x - 1, F + 4, z - 1, x + 6, F + 4, z + 4, aw); a.box(x + 1, F + 1, z + 3, x + 4, F + 1, z + 3, "driftwood"); a.v[x + 2, F + 2, z + 3] = V(("pebbles", "poppy", "red_mushroom", "azure_crystal", "sunflower", "coil_fern")[k]) if k != 3 else V("lantern")
    a.v[x + 3, F + 3, z + 1] = V("paper_lantern"); [a.v.__setitem__((x + u, F + 1, z), V(("barrel", "crate", wl, "hay_bale")[(k + u) % 4])) for u in (1, 2, 4)]
for i in range(4):   # strings of lanterns from wall to wall
    x = 157 + i * 9
    for z in range(BZ - 14, BZ + 15): 
        h = F + 9 - int(round(2.4 * (1 - (abs(z - BZ) / 14) ** 2))); 
        if a.v[x, h, z] == 1 and z % 4 == 0: a.v[x, h, z] = V(("paper_lantern", "lantern", "paper_lantern", "amber_lamp")[(z // 4 + i) % 4])
for u, v, n, b in ((184, BZ + 1, "blue_bed", "e"), (184, BZ + 4, "red_bed", "e"), (188, BZ - 4, "bookcase", "e")): a.put(u, F + 1, v, n, b)
a.put(181, F + 1, BZ + 2, "fire_pit"); a.put(180, F + 1, BZ + 4, "oak_chair", "w"); a.put(182, F + 1, BZ + 5, "oak_chair", "s"); a.put(173, F + 1, BZ - 2, "piano", "n")
for k in range(26):
    u, v = int(r.integers(BX0 + 2, BX1 - 1)), int(r.integers(BZ - 14, BZ + 6))
    if a.v[u, F + 1, v] == 1 and a.v[u, F, v] == V("concrete_tiles"): a.v[u, F, v] = V("moss_block"); a.v[u, F + 1, v] = V(("glow_shroom", "glow_moss", "fern", "brown_mushroom")[k % 4])
p.chest(a, 171, F + 1, BZ - 11, "city", "chest")
# shaft of daylight: a round well with a stair up to the second pavilion
wx, wz = 181, 53
a.cyl(wx, F + 8, wz - 8, 6.5, S, "brick_block"); a.cyl(wx, F + 1, wz - 8, 5.4, S, "brick_block", inner=4.3); a.cyl(wx, F + 1, wz - 8, 4.3, S + 1, "air"); a.cyl(wx, F, wz - 8, 4.3, F, "concrete_tiles"); a.box(wx - 2, F + 1, wz - 4, wx + 2, F + 4, wz - 2, "air"); a.box(wx - 6, F + 1, wz - 9, wx - 4, F + 4, wz - 7, "air")
WZ = wz - 8
a.spiral(wx, WZ, F, S, "metal_grate", 2, GS)
for y in range(F + 6, S - 1, 7): a.box(wx, y, WZ - 5, wx, y, WZ - 5, "lamp"); a.box(wx, y + 3, WZ + 5, wx, y + 3, WZ + 5, "lamp")
for u in range(-4, 5):
    for w in range(-4, 5):
        if max(abs(u), abs(w)) > 2 and math.hypot(u, w) < 4.6: a.v[wx + u, S, WZ + w] = V("metal_grate")

a.cyl(wx, S + 1, WZ, 7.4, S + 1, "green_copper", inner=6.6); a.box(wx - 2, S + 1, WZ + 6, wx + 2, S + 1, WZ + 8, "air")
for k in range(8): t = k * math.pi / 4 + 0.39; u, v = int(round(wx + 6.8 * math.cos(t))), int(round(WZ + 6.8 * math.sin(t))); a.box(u, S + 1, v, u, S + 6, v, "green_copper")
a.dome(wx, S + 7, WZ, 7.4, "yellow_glass", 5, shell=1.1); a.cyl(wx, S + 7, WZ, 7.4, S + 7, "green_copper", inner=6.2); a.box(wx, S + 12, WZ, wx, S + 14, WZ, "green_copper"); a.box(wx, S + 11, WZ, wx, S + 11, WZ, "lamp")
# ---- under the north track: a door, steps, and the old water. Brick columns stand in it; on an island the first car of the first line
B = F - 21; CX0, CX1, CZ0, CZ1 = 96, 146, 20, 62
a.box(CX0 - 2, B - 5, CZ0 - 2, CX1 + 2, B + 13, CZ1 + 2, "stone"); a.box(CX0, B - 3, CZ0, CX1, B, CZ1, "water"); a.box(CX0, B - 4, CZ0, CX1, B - 4, CZ1, "mosaic_blue"); a.box(CX0, B + 1, CZ0, CX1, B + 11, CZ1, "air"); a.walls(CX0 - 1, B - 4, CZ0 - 1, CX1 + 1, B + 11, CZ1 + 1, "brick_block")
for x in range(CX0 + 1, CX1 + 1):
    for z in range(CZ0, CZ1 + 1):
        d = min(math.hypot((x - CX0) % 10 - 5, 0), 9); e = abs((z - CZ0) % 10 - 5); h = B + 6 + int(round(5 * math.sqrt(max(0, 1 - (max(d, e) / 5.4) ** 2)))); a.box(x, h + 1, z, x, B + 11, z, "brick_block")
for x in range(CX0, CX1 + 1, 10):
    for z in range(CZ0, CZ1 + 1, 10): a.box(x - 1, B - 4, z - 1, x + 1, B + 6, z + 1, "limestone_block"); a.box(x - 1, B + 6, z - 1, x + 1, B + 7, z + 1, "travertine"); a.box(x, B + 4, z + 2, x, B + 4, z + 2, "lantern") if (x + z) % 20 else None
a.box(112, B - 3, 34, 134, B, 47, "limestone_block"); a.box(112, B, 34, 134, B, 47, "worn_marble"); a.box(112, B + 1, 34, 134, B + 5, 47, "air"); a.box(110, B - 3, 38, 111, B, 43, "limestone_block")
a.box(115, B + 1, 38, 131, B + 1, 43, "black_iron"); a.box(115, B + 2, 38, 131, B + 5, 43, "container_yellow"); a.box(116, B + 2, 39, 130, B + 5, 42, "air"); a.box(116, B + 1, 39, 130, B + 1, 42, "parquet"); a.box(114, B + 6, 37, 132, B + 6, 44, "oak_planks"); [a.box(q, B + 3, s, q + 1, B + 4, s, "tower_glass") for q in range(117, 130, 3) for s in (38, 43)]; a.box(122, B + 1, 43, 124, B + 4, 43, "air"); a.box(122, B + 1, 43, 124, B + 1, 43, "parquet"); a.box(122, B + 1, 44, 124, B + 1, 44, "worn_marble"); a.v[123, B + 5, 40] = V("lamp"); a.v[118, B + 5, 40] = V("lamp"); a.v[128, B + 5, 40] = V("lamp")
[a.put(q, B + 2, 39, "bench", "n") for q in (117, 118, 126, 127)]; [a.box(q, B + 1, w, q, B + 3, w, "bronze_block") or a.box(q, B + 4, w, q, B + 4, w, "lamp") for q, w in ((113, 35), (113, 46), (133, 35), (133, 46))]
p.chest(a, 129, B + 2, 41, "city", "vault"); p.chest(a, 142, B + 1, 58, "ancient", "chest"); a.box(139, B - 3, 55, 146, B, 62, "limestone_block"); a.box(138, B - 2, 57, 138, B, 59, "limestone_block")
# the way down: a small door on the platform of the first hall, a stair along the north side, a jetty

a.box(98, F - 3, N - 5, 104, F - 3, N - 4, "stone")
a.box(108, F - 1, N + 5, 116, F + 4, N + 11, "stone"); a.box(108, F, N + 6, 114, F, N + 9, "concrete_tiles"); a.box(108, F + 1, N + 6, 114, F + 4, N + 9, "air"); a.v[113, F + 5, N + 7] = V("lamp")
sx, sz = 113, N + 8                                 # a square stair well straight down to the island
a.cyl(sx + 5, B - 2, sz, 5.6, F + 6, "brick_block"); a.cyl(sx + 5, B + 1, sz, 4.3, F + 5, "brick_block"); a.box(sx + 2, B + 1, sz - 3, sx + 8, F + 4, sz + 3, "air")
a.box(sx, F + 1, sz - 1, sx + 2, F + 3, sz + 1, "air"); a.box(sx, F, sz - 1, sx + 2, F, sz + 1, "concrete_tiles")
a.box(sx + 2, B, sz - 3, sx + 8, B, sz + 3, "worn_marble"); a.spiral(sx + 5, sz, B, F, "metal_grate", 2, GS)
a.box(sx + 2, F, sz - 3, sx + 2, F, sz + 3, "metal_grate"); a.box(sx + 8, F, sz - 3, sx + 8, F, sz + 3, "metal_grate"); a.box(sx + 2, F, sz - 3, sx + 8, F, sz - 3, "metal_grate"); a.box(sx + 2, F, sz + 3, sx + 8, F, sz + 3, "metal_grate")
[a.box(sx + 5, y, sz - 4, sx + 5, y, sz - 4, "lamp") for y in range(B + 13, F + 4, 6)]
a.box(sx + 2, B + 1, sz - 9, sx + 8, B + 4, sz - 3, "air"); a.box(sx + 1, B + 1, sz - 4, sx + 9, B + 4, sz - 4, "air")
a.box(sx + 1, B - 3, sz - 6, sx + 9, B, sz + 4, "limestone_block"); a.box(sx + 2, B, sz - 6, sx + 8, B, sz + 3, "worn_marble")
# ---- the square: benches, plane trees, a clock that stands, a newspaper kiosk, a tram car turned into a flower bed
a.box(40, S + 1, 40, 40, S + 7, 40, "green_copper"); a.box(39, S + 8, 39, 41, S + 10, 41, WC); a.box(39, S + 11, 39, 41, S + 11, 41, "green_copper"); a.box(40, S + 9, 41, 40, S + 10, 41, "black_concrete")
a.cyl(46, S + 1, 64, 2.6, S + 4, "green_concrete"); a.cyl(46, S + 1, 64, 1.6, S + 4, "air"); a.box(44, S + 2, 61, 48, S + 3, 61, "air"); a.box(46, S + 1, 61, 46, S + 3, 62, "air"); a.cone(46, S + 5, 64, 3.6, S + 7, "red_roof", 0.5)
a.cyl(40, S, 53, 4.6, S + 1, "white_marble"); a.cyl(40, S + 1, 53, 3.6, S + 1, "water"); a.cyl(40, S + 1, 53, 1, S + 4, "white_marble"); a.dome(40, S + 5, 53, 1.6, "gold_block"); a.box(44, S, 53, 45, S, 53, "white_marble")
for k, (x, z) in enumerate(((12, 38), (22, 38), (32, 40), (12, 68), (24, 69), (34, 68), (170, 60), (184, 60))): a.tree(x, S + 1, z, 1.0, "birch_log" if k % 2 else "oak_log", "maple_leaves", k)
for x, z, b in ((30, 45, "n"), (36, 61, "s"), (30, 61, "s")): a.put(x, S + 1, z, "bench", b); a.put(x + 1, S + 1, z, "bench", b)
[a.lamp(x, S + 1, z, 5, "green_copper", "street_lantern") for x, z in ((28, 40), (28, 66), (48, 48), (168, 44), (188, 62))]
def wood(x, y, z, k): a.tree(x, y, z, 1.0 + (k % 3) * 0.2, "oak_log" if k % 3 else "birch_log", "maple_leaves" if k % 3 else "birch_leaves", k) if k % 5 else a.box(x, y, z, x, y, z, "berry_bush")
g.scatter(46, wood, gap=3); g.plants(0.16, ("tall_grass", "fern", "brown_mushroom", "tall_grass"))
p.chest(a, 94, F + 1, ZC - 3, "city", "chest")
p.pad(84, 28, y=109, at=(0, 0))
