"""San Francisco: streets that climb straight up and down again, rows of painted wooden houses each a step above the next, a street that forgot how to be straight,
a white needle, a pyramid, a round temple by a pond, and out in the cold water an island nobody was allowed to leave."""
from town import *
from city import Building, Ground, street_things

p = Place("earth_san_francisco", "San Francisco", "earth", lat=37.0, lon=-122.05, shift=(-40, 16), r=228, kind="city", loot="city", lights=36,
          text="Forty-three hills, one brake. Hold on to the brass and lean out.")
W, D, H, S = 340, 350, 165, 16
a = p.piece("city", W, H, D, sit="fixed", y=98 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "sanfran", edge=12, rough=30)
X, Z, r = g.X, g.Z, rng("sanfran")
shore = lambda x: 254 + 4 * np.sin(x / 29.0)
g.town &= Z < shore(X); g.taken = ~g.town
a.v[(~g.town)[:, None, :] & np.ones((1, H, 1), bool)] = 0
XS, ZS = np.array([28, 72, 116, 160, 204, 248, 292]), np.array([28, 72, 116, 160, 204, 242])

def snap(q, roads, half=6):
    """Every street is as level across as it is steep along: the slope is taken up between the streets."""
    px, py = [-20.0], [-20.0]
    for c in roads: px += [c - half, c + half]; py += [c, c + 0.01]
    return np.interp(q, px + [400], py + [400])
def hills(x, z):
    h = 0
    for cx, cz, t, q in ((108, 92, 29, 92), (252, 104, 24, 66), (196, 44, 15, 60), (34, 160, 9, 46)): e = np.clip(np.hypot(x - cx, z - cz) / q, 0, 1); h = np.maximum(h, t * (0.5 + 0.5 * np.cos(np.pi * e)))
    return h
rim = np.clip((g.rim - 8) / 26, 0, 1)
HF = np.where(g.town, np.round(hills(snap(X, XS), snap(Z, ZS)) * rim), 0).astype(int) + S
for y in range(S, HF.max() + 1): a.v[:, y][g.town & (HF > y)] = V("stone"); a.v[:, y][g.town & (HF == y)] = V("grass_block")
def lay(m, name, up=0):
    i, k = np.nonzero(m & g.town); a.v[i, HF[i, k] + up, k] = V(name)

road, walk = np.zeros((W, D), bool), np.zeros((W, D), bool)
for c in XS: walk |= np.abs(X - c) <= 5; road |= np.abs(X - c) <= 3
for c in ZS: walk |= np.abs(Z - c) <= 5; road |= np.abs(Z - c) <= 3
palace = (X < 66) & (Z > 166); park = (X > 78) & (X < 110) & (Z > 122) & (Z < 154)
road &= ~palace & g.town; walk &= ~palace & ~road & g.town
twist = (np.abs(Z - 116) <= 6) & (X > 209) & (X < 243) & g.town
lay(road, "asphalt"); lay(walk, "pavement"); g.road, g.walk = road, walk; g.taken |= road | walk | palace | park
lay(road & (np.abs(Z - 72) < 1.1) & (np.abs(np.abs(Z - 72) - 1) < 0.1), "rusty_steel"); lay(road & (np.abs(np.abs(X - 116) - 1) < 0.1), "rusty_steel"); lay(road & (np.abs(X - 116) < 0.1), "black_iron")

# ---- the painted houses. u runs along the front, v into the plot
PAINT = (("plaster_rose", "white_steel"), ("plaster_blue", "plaster_white"), ("plaster_ochre", "plaster_cream"), ("container_green", "plaster_cream"), ("lilac_wool", "plaster_white"), ("plaster_cream", "container_red"), ("yellow_wool", "plaster_white"),
         ("container_blue", "gold_block"), ("pink_wool", "plaster_white"), ("plaster_white", "container_blue"), ("red_lacquer", "plaster_cream"), ("navy_panel", "plaster_white"))
def frame(x, z, w, d, face):
    """Turns front-and-depth coordinates into the world's, whichever way the plot looks."""
    return {"n": lambda u, v: (x + u, z + v), "s": lambda u, v: (x + w - 1 - u, z + d - 1 - v), "w": lambda u, v: (x + v, z + d - 1 - u), "e": lambda u, v: (x + d - 1 - v, z + u)}[face]
def painted(x, z, face, k, w=8, d=12):
    s = rng("vic", k, x, z); T = frame(x, z, w, d, face); c, t = PAINT[int(s.integers(0, len(PAINT)))]; n = int(s.integers(2, 5)); lit = s.random() < 0.3
    def b(u0, y0, v0, u1, y1, v1, m): q0, q1 = T(u0, v0), T(u1, v1); a.box(q0[0], y0, q0[1], q1[0], y1, q1[1], m)
    dx, dz = T(6, -1); F = int(HF[min(W - 1, dx), min(D - 1, dz)]); top = F + 1 + n * 4
    b(0, S - 1, 0, w - 1, F, d - 1, "old_concrete"); b(0, F + 1, 0, w - 1, top, d - 1, c); b(0, top + 1, 0, w - 1, top + 9, d - 1, "air")
    for f in range(n):
        y = F + 1 + f * 4; b(1, y, 1, w - 2, y + 2, d - 2, "air"); b(1, y - 1, 1, w - 2, y - 1, d - 2, "oak_planks"); g1 = "cottage_window_lit" if lit and s.random() < 0.5 else "cottage_window"
        for u, v in ((0, 5), (0, 9), (w - 1, 2), (w - 1, 9)): b(u, y + 1, v, u, y + 2, v, "cottage_window") if f else None
        for u in (2, 5): b(u, y + 1, d - 1, u, y + 2, d - 1, "cottage_window")
        if f: b(6, y + 1, 0, 6, y + 2, 0, g1); b(5, y + 3, 0, 7, y + 3, 0, t)
        b(1, y - (f == 0), -1, 4, y + 3, -1, c); b(1, y + 3, -1, 4, y + 3, -1, t); b(2, y + 1, -1, 3, y + 2, -1, g1); b(2, y, 0, 3, y + 2, 0, "air")
        b(1, y + 1, -1, 1, y + 2, -1, g1 if s.random() < 0.5 else t)
    for f in range(n - 1):                                     # a stair along the party wall, back and forth
        y = F + 1 + f * 4
        for j in range(4): v = 4 + j if f % 2 == 0 else 8 - j; b(w - 2, y, v, w - 2, y + j, v, "spruce_planks"); b(w - 2, y + j + 1, v, w - 2, y + j + 3, v, "air")
        v = 8 if f % 2 == 0 else 4; b(w - 2, y + 4, v, w - 2, y + 6, v, "air")
    b(6, F + 1, 0, 6, F + 3, 0, "air"); b(5, F + 4, 0, 7, F + 4, 0, t); b(6, F, -1, 6, F, -1, "pavement"); b(0, top, -1, w - 1, top, -1, t); b(0, top, 0, w - 1, top, d - 1, t)
    kind = int(s.integers(0, 3))
    if kind == 0:
        for j in range(5): b(j if j < 4 else 3, top + 1 + j, -1 if j == 0 else 0, w - 1 - (j if j < 4 else 3), top + 1 + j, d - 1, c if j < 4 else "roof_slate"); 
        for j in range(4): b(j, top + 1 + j, 0, j, top + 1 + j, d - 1, "roof_slate"); b(w - 1 - j, top + 1 + j, 0, w - 1 - j, top + 1 + j, d - 1, "roof_slate"); b(j, top + 1 + j, -1, j, top + 1 + j, -1, t); b(w - 1 - j, top + 1 + j, -1, w - 1 - j, top + 1 + j, -1, t)
        b(3, top + 2, 0, 4, top + 3, 0, "cottage_window")
    elif kind == 1: b(0, top + 1, 0, w - 1, top + 1, 0, t); b(1, top + 2, 0, 4, top + 2, 0, t); b(2, top + 3, 0, 3, top + 3, 0, t)
    else: b(1, top + 1, -1, 4, top + 3, 2, c); b(2, top + 2, -1, 3, top + 2, -1, "cottage_window"); [b(1 + (j + 1) // 2, top + 4 + j, -1 + (j + 1) // 2, 4 - (j + 1) // 2, top + 4 + j, 2 - (j + 1) // 2, "roof_slate") for j in range(3)]
    if s.random() < 0.6: b(5, top + 1, d - 3, 5, top + 3, d - 3, "red_brick_old")
    g.take(x, z, w if face in "ns" else d, d if face in "ns" else w, 0); return T(2, d - 3), F + 1
rows, k = [], 0
def busy(i, j): return i >= 3 and j >= 3 or (i, j) in ((1, 2), (4, 1), (5, 1), (4, 2), (5, 2), (2, 3), (2, 4))
for i in range(len(XS) - 1):
    for j in range(len(ZS) - 1):
        if busy(i, j): continue
        for m in range(4):
            for face, z in (("n", ZS[j] + 6), ("s", ZS[j + 1] - 6 - 11)):
                x = XS[i] + 6 + m * 8
                if g.free(x - 1, z - 1, 10, 14) or not g.taken[x:x + 8, z:z + 12].any(): rows.append(painted(x, z, face, k)); k += 1
for z in range(ZS[2] + 6, ZS[3] - 14, 8):                         # one row looks over the park and the whole bay
    for face, x in (("e", XS[1] - 6 - 11), ("w", XS[2] + 6)):
        if not g.taken[x:x + 12, z:z + 8].any(): rows.append(painted(x, z, face, k)); k += 1
print("   ", k, "painted houses")
lay(park & (np.abs(X - Z + 44) < 1.6), "path_stones"); [a.tree(x, HF[x, z] + 1, z, 0.9, "cypress_log", "cypress_leaves", x) for x, z in ((82, 128), (104, 148), (86, 150), (106, 126))]; [a.box(x, HF[x, z] + 1, z, x + 2, HF[x, z] + 1, z, "spruce_planks") for x, z in ((92, 132), (98, 140))]

# ---- the crooked street, going down between hedges
lay(twist, "moss_block"); bend = 116 + 3.6 * np.sin((X - 209) / 34 * np.pi * 7); way = twist & (np.abs(Z - bend) < 1.9); lay(way, "red_brick_old")
for x in range(210, 243):
    for z in range(110, 123):
        if twist[x, z] and not way[x, z]: y = HF[x, z] + 1; f = rng("lomb", x, z).random(); a.box(x, y, z, x, y, z, "moss_block" if (abs(z - bend[x, 0]) < 2.9) else ("pink_wool" if f < 0.05 else "poppy" if f < 0.2 else "bluebell" if f < 0.4 else "tulip" if f < 0.6 else "lavender" if f < 0.75 else "wildflower"))
# ---- cable cars
def cable(x, z, along, c):
    y = HF[x, z] + 1; T = (lambda u, v: (x + u, z + v)) if along == "x" else (lambda u, v: (x + v, z + u))
    def b(u0, y0, v0, u1, y1, v1, m): q0, q1 = T(u0, v0), T(u1, v1); a.box(q0[0], y + y0, q0[1], q1[0], y + y1, q1[1], m)
    b(-5, 0, -1, 5, 0, 1, "dark_beam"); b(-5, 1, -1, 5, 1, 1, c); b(-5, 2, -1, 5, 3, 1, "glass"); [b(u, 1, v, u, 4, v, "gold_block" if u in (-5, 5) else "oak_planks") for u in (-5, -1, 1, 5) for v in (-1, 1)]; b(-4, 1, 0, 4, 3, 0, "air"); b(1, 1, -1, 5, 1, 1, "oak_planks"); b(2, 1, 0, 5, 3, 0, "air"); b(-5, 4, -1, 5, 4, 1, "plaster_cream"); b(-3, 5, 0, 3, 5, 0, c); b(5, 1, 0, 5, 3, 0, "air"); b(-5, 2, 0, -5, 2, 0, "lamp")
cable(116, 72, "x", "container_red"); cable(116, 204, "z", "container_blue"); cable(248, 72, "x", "container_red")

# ---- the white needle on its hill
tx, tz = 226, 94; F = int(HF[tx - 9:tx + 10, tz - 9:tz + 10].max()); q = np.hypot(X - tx, Z - tz) < 13
for y in range(S, F + 1): a.v[:, y][q] = V("stone" if y < F else "path_stones")
for j in range(30):                                                 # steps up from the street
    z = tz + 13 + j; y = F - j
    if z > 110 or y < HF[tx, min(z, 109)]: break
    a.box(tx - 2, S, z, tx + 2, y, z, "limestone"); a.box(tx - 2, y + 1, z, tx + 2, y + 6, z, "air")
a.walls(tx - 8, F, tz - 8, tx + 8, F + 7, tz + 8, "plaster_white"); a.box(tx - 7, F + 1, tz - 7, tx + 7, F + 6, tz + 7, "air"); a.box(tx - 8, F + 7, tz - 8, tx + 8, F + 7, tz + 8, "plaster_white"); a.windows(tx - 8, F + 3, tz - 8, tx + 8, F + 5, tz + 8, "office_window", 1, 3, 3, 9)
for v in range(tz - 6, tz + 7):                                     # what the workers painted inside
    for y in range(F + 2, F + 6): n = rng("wpa", v // 2, y // 2).integers(0, 6); a.box(tx - 7, y, v, tx - 7, y, v, ("plaster_ochre", "orange_wool", "container_blue", "container_green", "plaster_rose", "roof_tile_brown")[n])
for y in range(F + 8, F + 48): a.cyl(tx, y, tz, 5.2, y, "plaster_white"); (a.box(tx - 5, y, tz, tx + 5, y, tz, "plaster_cream"), a.box(tx, y, tz - 5, tx, y, tz + 5, "plaster_cream"), a.box(tx - 4, y, tz - 4, tx + 4, y, tz + 4, "plaster_white")) if y < F + 42 else None
a.cyl(tx, F + 1, tz, 3, F + 52, "air"); [a.box(tx - 5 * (e == 0), F + 43, tz - 5 * (e == 1), tx + 5 * (e == 0), F + 46, tz + 5 * (e == 1), "air") for e in (0, 1)]; [a.box(tx + u, F + 43, tz + v, tx + u, F + 43, tz + v, "plaster_white") for u, v in ((5, 0), (-5, 0), (0, 5), (0, -5))]
a.cyl(tx, F + 42, tz, 4.4, F + 42, "limestone"); a.cyl(tx, F + 1, tz, 2.6, F + 41, "air"); a.spiral(tx, tz, F, F + 42, "limestone", 1, "old_steel", floors=(F + 42,)); a.box(tx - 1, F + 1, tz + 8, tx + 1, F + 4, tz + 8, "air"); needle = (tx + 3, F + 43, tz + 2); g.take(tx - 13, tz - 13, 27, 27, 1); NF = F

# ---- the pyramid
bx, bz = 226, 182; a.box(bx - 16, S, bz - 16, bx + 16, S, bz + 16, "polished_granite")
for y in range(1, 104):
    q = 14.5 * (1 - y / 116); i = int(round(q)); a.box(bx - i, S + y, bz - i, bx + i, S + y, bz + i, "limestone" if y % 4 in (1, 0) or y > 88 else "tower_glass" if (y // 4 * 7) % 5 else "office_window_lit")
    if y % 4 in (2, 3) and y <= 88: [a.box(bx + u, S + y, bz + v, bx + u, S + y, bz + v, "limestone") for u in range(-i, i + 1) for v in (-i, i) if u % 3 == 0]; [a.box(bx + v, S + y, bz + u, bx + v, S + y, bz + u, "limestone") for u in range(-i, i + 1) for v in (-i, i) if u % 3 == 0]
for s in (-1, 1): a.box(bx - 2, S + 58, bz + s * 7, bx + 2, S + 92, bz + s * 7, "limestone")
a.box(bx - 12, S + 1, bz - 12, bx + 12, S + 5, bz + 12, "air"); a.box(bx - 12, S + 6, bz - 12, bx + 12, S + 6, bz + 12, "limestone"); [a.line((bx + u, S + 1, bz + 14), (bx + u + 3, S + 7, bz + 14), "limestone", 0.6) for u in range(-13, 11, 4)]
for q in ((0, 13), (0, -13), (13, 0), (-13, 0)): a.box(bx + q[0] - 2, S + 1, bz + q[1] - 2, bx + q[0] + 2, S + 4, bz + q[1] + 2, "air")
a.box(bx - 3, S + 1, bz - 3, bx + 3, S + 70, bz + 3, "old_concrete"); a.cyl(bx, S + 1, bz, 2.4, S + 72, "air"); a.box(bx - 5, S + 70, bz - 5, bx + 5, S + 70, bz + 5, "polished_granite"); a.box(bx - 4, S + 71, bz - 4, bx + 4, S + 75, bz + 4, "air"); a.box(bx - 1, S + 1, bz + 3, bx + 1, S + 4, bz + 3, "air")
a.spiral(bx, bz, S, S + 70, "metal_grate", 1, "old_steel", floors=(S + 70,)); a.box(bx + 4, S + 74, bz, bx + 4, S + 74, bz, "lamp"); a.box(bx, S + 104, bz, bx, S + 116, bz, "white_steel"); a.box(bx, S + 117, bz, bx, S + 117, bz, "lamp"); g.take(bx - 16, bz - 16, 33, 33, 0)
def tower(x, z, w, d, seed): s = rng("sft", seed); b = Building(p, w, d, int(s.integers(6, 19)), ("glass", "stone", "slab", "brickdeco", "glass", "deco")[seed % 6], seed, 1, float(s.choice([0.12, 0.25, 0.4])), 0.06); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete"); b.set(a, x, S + 1, z)
n = 0
for i in range(3, 6):
    for j in range(3, 5):
        if (i, j) == (4, 3): continue
        x0, z0, z1 = XS[i] + 6, ZS[j] + 6, ZS[j + 1] - 6
        for u in (0, 17):
            dd = [15, 15] if j == 3 else [min(16, z1 - z0 + 1)]
            z = z0
            for q in dd:
                w = 14 + (n * 5) % 3
                if g.free(x0 + u, z, w, q) : tower(x0 + u, z, w, q, n); g.take(x0 + u, z, w, q, 0); n += 1
                z += q + 2
print("   ", n, "towers")

# ---- the quarter behind the dragon gate
cx = XS[2]; q = ZS[3]; pal = ("red_lacquer", "roof_tile_red", "green_copper", "gold_block")
def lantern_house(x, z, w, d, face, k): F = int(HF[x + w // 2, z - 1 if face == "n" else z + d]); a.box(x, S - 1, z, x + w - 1, F, z + d - 1, "old_concrete"); a.box(x, F + 1, z, x + w - 1, F + 30, z + d - 1, "air"); t = house(a, x, F + 1, z, w, d, 2 + k % 2, ("red_brick_old", "plaster_cream", "red_lacquer", "plaster_ochre")[k % 4], ("roof_tile_red", "green_copper", "roof_slate")[k % 3], k, face, 0.35, "red_lacquer", "stone_bricks", "hip"); zz = z - 1 if face == "n" else z + d; a.box(x, F + 5, zz, x + w - 1, F + 5, zz, ("green_copper", "roof_tile_red", "gold_awning")[k % 3]); a.box(x + 1, F + 4, zz, x + 1, F + 4, zz, "paper_lantern"); a.box(x + w - 2, F + 4, zz, x + w - 2, F + 4, zz, "paper_lantern"); g.take(x, z, w, d, 0)
k = 0
for j in (3, 4):
    for x in (cx + 6, cx + 17, cx + 28):
        for face, z in (("n", ZS[j] + 6), ("s", ZS[j + 1] - 6 - (10 if j == 3 else 8))):
            lantern_house(x, z, 10 if x < cx + 28 else 9, 11 if j == 3 else 9, face, k); k += 1
for x in range(cx + 9, cx + 40, 6): F = HF[x, 204]; rope_lights(a, (x, F + 8, 198), (x, F + 8, 210), 2, 3)
gx = XS[3] - 6; F = int(HF[gx, 204]); [a.box(gx - 1, F + 1, 204 + v, gx + 1, F + 9, 204 + v, "red_lacquer") for v in (-6, -3, 3, 6)]; [a.box(gx - 2 - o, F + y, 204 - l, gx + 2 + o, F + y, 204 + l, m) for y, l, o, m in ((8, 8, 0, "green_copper"), (9, 7, -1, "gold_block"), (10, 4, 0, "red_lacquer"), (11, 5, 1, "green_copper"), (12, 4, -1, "green_copper"), (13, 1, -1, "gold_block"))]

# ---- the round temple by its pond
ox, oz = 40, 210; lay(palace, "grass_block"); lag = (np.hypot((X - 41) / 1.25, Z - 236) < 13) & g.town & (Z < 246); a.v[:, S][lag] = V("water"); a.v[:, S - 1][lag] = V("water"); a.v[:, S - 2][lag] = V("mud"); C = "ochre_bricks"
a.cyl(ox, S, oz, 15, S, "polished_granite")
for t in np.arange(8) * np.pi / 4 + np.pi / 8:
    for e in (-0.14, 0.14): a.cyl(round(ox + 12 * np.cos(t + e)), S + 1, round(oz + 12 * np.sin(t + e)), 1, S + 15, "worn_travertine")
a.cyl(ox, S + 16, oz, 14.4, S + 20, C, inner=9); a.cyl(ox, S + 21, oz, 15, S + 21, "worn_travertine", inner=9); a.cyl(ox, S + 22, oz, 11.4, S + 25, C, inner=9); a.dome(ox, S + 26, oz, 11, "roof_tile_brown", 9, 1.4); a.box(ox, S + 23, oz, ox, S + 33, oz, "old_steel"); a.box(ox, S + 22, oz, ox, S + 22, oz, "lamp")
for s in (-1, 1):                                                  # the colonnade bends round the water
    for t in np.arange(0.25, 0.95, 0.09): x, z = round(41 + s * 24 * np.sin(t * 1.7)), round(236 - 24 * np.cos(t * 1.7) + 2); (a.cyl(x, S + 1, z, 1, S + 10, "worn_travertine"), a.box(x - 2, S + 11, z - 2, x + 2, S + 13, z + 2, C)) if 3 < x < 66 and g.town[x, min(D - 1, z)] else None
for x, z in ((18, 190), (60, 188), (14, 215), (62, 244)): a.tree(x, S + 1, z, 1.0, "cypress_log", "cypress_leaves", x) if g.town[x, z] else None

# ---- the waterfront: a clock tower, a pier with a carousel, sea lions who took it over
wall = g.town & ~np.roll(g.town, -1, 1) & (Z > 230); i, k_ = np.nonzero(wall)
for x, z in zip(i, k_): a.box(x, 0, z, x, S, z, "stone_bricks"); a.box(x, 0, z - 1, x, S, z - 1, "stone_bricks")
fx = 270; a.room(fx - 20, S, 246, fx + 14, S + 10, 256, "plaster_white", "polished_granite", "roof_tile_brown"); a.box(fx - 20, 0, 246, fx + 14, S - 1, 256, "old_concrete"); a.windows(fx - 20, S + 2, 246, fx + 14, S + 8, 256, "office_window", 2, 5, 2, 9); a.box(fx - 4, S + 1, 246, fx - 2, S + 4, 246, "air"); a.box(fx - 6, S, 243, fx, S, 246, "pavement"); a.room(fx - 7, S + 10, 247, fx + 1, S + 34, 255, "plaster_white", "limestone"); a.box(fx - 6, S + 1, 248, fx, S + 30, 254, "air")
[a.box(fx - 3 + u, S + 28 + v, z, fx - 3 + u, S + 28 + v, z, "lamp" if np.hypot(u, v) < 2.4 else "black_iron") for z in (247, 255) for u in range(-3, 4) for v in range(-3, 4) if np.hypot(u, v) < 3.4]; a.room(fx - 6, S + 35, 248, fx, S + 40, 254, "plaster_white"); a.box(fx - 5, S + 36, 248, fx - 1, S + 39, 254, "air"); a.box(fx - 6, S + 36, 249, fx, S + 39, 253, "air"); a.hip(fx - 6, S + 41, 248, fx, 254, "green_copper", 0, 1); a.box(fx - 6, S + 35, 248, fx, S + 35, 254, "limestone"); a.spiral(fx - 3, 251, S, S + 35, "oak_planks", 1, "dark_beam", floors=(S + 35,)); clock = (fx - 1, S + 36, 249)
px = 180; pz0, pz1 = 250, 318
for z in range(pz0, pz1, 8): [a.box(q, 0, z, q + 1, S - 1, z + 1, "driftwood") for q in (px, px + 12, px + 24)]
a.box(px - 1, S, pz0 - 3, px + 26, S, pz1, "driftwood"); a.box(px - 1, S + 1, pz0 + 6, px - 1, S + 1, pz1, "dark_beam"); a.box(px + 26, S + 1, pz0 + 6, px + 26, S + 1, pz1, "dark_beam"); a.box(px - 1, S + 1, pz1, px + 26, S + 1, pz1, "dark_beam"); a.box(px, S + 1, pz0 - 3, px + 25, S + 8, pz1 - 1, "air")
for m, z in enumerate(range(pz0 + 4, pz1 - 24, 11)):
    house(a, px + 1, S + 1, z, 8, 8, 1 + m % 2, ("container_blue", "container_red", "plaster_ochre", "container_green")[m % 4], "driftwood", m, "e", 0.6, "dark_beam", "driftwood"); house(a, px + 17, S + 1, z, 8, 8, 1 + (m + 1) % 2, ("plaster_cream", "yellow_wool", "plaster_blue", "red_lacquer")[m % 4], "driftwood", m + 9, "w", 0.6, "dark_beam", "driftwood")
qx, qz = px + 12, pz1 - 11; a.cyl(qx, S, qz, 8, S, "gold_block"); a.cyl(qx, S + 1, qz, 1.4, S + 6, "red_lacquer"); a.cone(qx, S + 7, qz, 9, S + 11, "red_wool", 1); a.cyl(qx, S + 7, qz, 9, S + 7, "plaster_white")
for t in np.arange(10) * np.pi / 5: x, z = round(qx + 6 * np.cos(t)), round(qz + 6 * np.sin(t)); a.box(x, S + 1, z, x, S + 6, z, "gold_block"); a.box(x, S + 2 + int(t * 3) % 2, z, x, S + 2 + int(t * 3) % 2, z, ("plaster_white", "wool", "dark_beam")[int(t * 5) % 3]); a.box(x, S + 6, z, x, S + 6, z, "lamp")
for m in range(9):                                                 # rafts, brown shapes, noise
    x, z = px + 30 + (m % 3) * 7, 272 + (m // 3) * 8; a.box(x, S - 2, z, x + 5, S - 2, z + 5, "driftwood"); a.box(x, S - 3, z, x + 5, S - 3, z + 5, "driftwood")
    for e in range(1 + m % 3): u = x + 1 + e * 2; a.box(u, S - 1, z + 1, u, S - 1, z + 3, "roof_tile_brown"); a.box(u, S, z + 1, u, S, z + 1, "roof_tile_brown")
for x in (px - 2, px + 27): 
    for j in range(3): a.box(x, 0, 262 + j, x, S - 2 + j, 262 + j, "driftwood"); a.box(x, S - 1 + j, 262 + j, x, S + 3, 262 + j, "air")
    a.box(px - 1 if x < px else px + 26, S + 1, 264, px - 1 if x < px else px + 26, S + 1, 264, "air")
for x in (20, 100, 150, 316):                                      # ways out of the water
    z = int(np.nonzero(g.town[x])[0].max()) if g.town[x].any() else 0
    if z > 236:
        for j in range(3): a.box(x + j, 0, z + 1, x + j, S - 2 + j, z + 2, "stone_bricks"); a.box(x + j, S - 1 + j, z + 1, x + j, S + 4, z + 2, "air")
        a.box(x + 3, 0, z + 1, x + 4, S, z + 2, "stone_bricks"); a.box(x + 3, S + 1, z - 1, x + 4, S + 4, z + 2, "air")

# ---- the island
ix, iz = 96, 312; e = np.hypot((X - ix) / 1.75, Z - iz) + (noise2(W, D, 9, "alc") - 0.5) * 7; IH = np.where(e < 25, np.clip(np.round((25 - e) * 1.05), 0, 10), -1).astype(int); IS = S - 3
for y in range(0, IS + 11): a.v[:, y][(IH >= 0) & (y <= IS + IH)] = V("stone")
top = IH >= 9; a.v[:, IS + 10][top] = V("grass_block"); a.v[:, IS + 9][top] = V("dirt")
for y in range(IS + 11, IS + 40): a.v[:, y][IH >= 0] = 1
T0 = IS + 10; a.box(ix - 27, T0, iz - 8, ix + 27, T0, iz + 9, "old_concrete"); a.room(ix - 24, T0, iz - 7, ix + 20, T0 + 13, iz + 7, "plaster_cream", "polished_slate", "old_concrete"); a.windows(ix - 24, T0 + 3, iz - 7, ix + 20, T0 + 11, iz + 7, "office_window", 1, 7, 3, 9)
for s in (-1, 1):                                                  # two tiers of cells, each a bed, a shelf, a barred front
    for t in (0, 1):
        y = T0 + 1 + t * 5; a.box(ix - 18, y + 4, iz + s * 3, ix + 14, y + 4, iz + s * 6, "old_concrete"); a.box(ix - 18, y, iz + s * 3, ix + 14, y + 3, iz + s * 3, "metal_grate")
        for x in range(ix - 18, ix + 15, 4): a.box(x, y, iz + s * 3, x, y + 3, iz + s * 6, "plaster_blue"); (a.box(x + 2, y, iz + s * 3, x + 2, y + 2, iz + s * 3, "air") if x % 3 or t == 0 else None); a.box(x + 1, y, iz + s * 6, x + 2, y, iz + s * 6, "wool") if x < ix + 14 else None
        a.box(ix + 14, y, iz + s * 3, ix + 14, y + 3, iz + s * 6, "plaster_blue")
    a.box(ix - 19, T0 + 5, iz + s * 2, ix + 14, T0 + 5, iz + s * 2, "metal_grate")
[a.box(ix + 15 + j, T0 + 1, iz - 2, ix + 15 + j, T0 + 5 - j, iz - 2, "metal_grate") for j in range(5)]; [a.box(ix + 15 + j, T0 + 6 - j, iz - 2, ix + 15 + j, T0 + 9, iz - 2, "air") for j in range(5)]; a.box(ix + 14, T0 + 5, iz - 1, ix + 14, T0 + 5, iz + 2, "metal_grate"); a.box(ix + 15, T0 + 5, iz - 1, ix + 15, T0 + 5, iz + 2, "metal_grate")
a.box(ix + 20, T0 + 1, iz - 1, ix + 20, T0 + 4, iz + 1, "air"); [a.box(x, T0 + 12, iz, x, T0 + 12, iz, "lamp") for x in range(ix - 16, ix + 16, 8)]
lx = ix - 30; a.cone(lx, T0 - 4, iz + 2, 3.6, T0 + 18, "plaster_white", 2.4); a.cyl(lx, T0 + 19, iz + 2, 3, T0 + 19, "black_iron"); a.cyl(lx, T0 + 20, iz + 2, 1.6, T0 + 22, "lamp"); a.cone(lx, T0 + 23, iz + 2, 2.4, T0 + 25, "container_red", 0.5)
wx = ix + 25; [a.box(wx + u, T0, iz - 6 + v, wx + u, T0 + 10, iz - 6 + v, "rusty_steel") for u in (0, 5) for v in (0, 5)]; a.cyl(wx + 2.5, T0 + 11, iz - 3.5, 4, T0 + 16, "old_steel"); a.cone(wx + 2.5, T0 + 17, iz - 3.5, 4, T0 + 19, "rusty_steel", 0.5)
z0 = iz - 9; sx = ix + 30                                          # a road from the boat landing up to the door
for j in range(26):
    x = sx - j; y = S - 2 + j // 2
    if y > T0: y = T0
    a.box(x, 0, z0 - 6, x, y, z0 - 3, "old_concrete"); a.box(x, y + 1, z0 - 6, x, y + 9, z0 - 3, "air")
a.box(sx - 27, 0, z0 - 6, sx - 25, T0, z0 + 3, "old_concrete"); a.box(sx - 27, T0 + 1, z0 - 6, sx - 25, T0 + 6, z0, "air"); a.box(sx, 0, z0 - 10, sx + 8, S - 2, z0 - 2, "old_concrete"); a.box(sx, S - 1, z0 - 10, sx + 8, S + 5, z0 - 2, "air"); a.box(ix + 4, T0, z0, ix + 24, T0, z0 + 1, "old_concrete"); a.box(ix + 4, T0 + 1, z0, ix + 24, T0 + 6, z0 + 1, "air"); a.box(ix + 21, T0, z0, ix + 24, T0, iz + 3, "old_concrete"); a.box(ix + 21, T0 + 1, z0, ix + 24, T0 + 6, iz + 3, "air")

# ---- time
sky = (a.v[:, S + 1:S + 100] < 2)
for k in range(120):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, 250))
    if not g.town[x, z] or walk[x, z] or road[x, z] or twist[x - 2:x + 3, z - 2:z + 3].any(): continue
    y = HF[x, z]
    if a.v[x, y, z] != V("grass_block") or (a.v[x - 2:x + 3, y + 3:y + 30, z - 2:z + 3] > 1).any(): continue
    (a.tree(x, y + 1, z, 0.6 + r.random() * 0.5, "oak_log", "oak_leaves", k) if k % 3 else a.cypress(x, y + 1, z, int(r.integers(7, 12))))
for k in range(90):
    x, z = int(r.integers(12, W - 12)), int(r.integers(12, 250)); y = HF[x, z]
    if road[x, z] and k % 3 == 0 and np.ptp(HF[x - 4:x + 6, z - 4:z + 6]) == 0 and (a.v[x - 1:x + 6, y + 1, z - 1:z + 6] < 2).all(): a.car(x, y + 1, z, "x" if min(abs(ZS - z)) < 4 else "z", ("container_yellow", "container_blue", "white_steel", "rusty_steel")[k % 4], k)
    elif walk[x, z] and k % 3 and a.v[x, y + 1, z] < 2 and (a.v[x, y + 1:y + 8, z] < 2).all(): a.lamp(x, y + 1, z, 4, "black_iron")
a.swap("asphalt", "grass_block", 0.07, 7, 3); a.swap("pavement", "mossy_pavement", 0.25, 6, 4); a.vines(0.004, 5, 8, (slice(0, W), slice(S + 1, H), slice(0, 256)))
a.spiral(tx, tz, NF, NF + 42, "limestone", 1, "old_steel", floors=(NF + 42,)); a.spiral(bx, bz, S, S + 70, "metal_grate", 1, "old_steel", floors=(S + 70,)); a.spiral(fx - 3, 251, S, S + 35, "oak_planks", 1, "dark_beam", floors=(S + 35,))

p.chest(a, ix - 21, T0 + 1, iz + 4, "military", "vault"); p.chest(a, bx + 3, S + 71, bz + 3, "city", "chest"); p.chest(a, *needle, "city", "chest"); p.chest(a, *clock, "city", "chest")
(q, y) = rows[7]; p.chest(a, q[0], y, q[1], "city", "crate"); p.chest(a, px + 12, S + 1, pz1 - 21, "shipwreck", "crate")
for q in ((-90, 88, -26), (-10, 96, -28), (75, 90, -24), (-50, 110, -60), (50, 110, -60)): p.pad(q[1], 26, y=98, at=(q[0], q[2]))
