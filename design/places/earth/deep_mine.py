"""The Long Way Down: a mine on the floor of the Pacific, seventy blocks under the waves. A mining ship lies above it on
its cables. A single pipe with a stair in it leads down to a handful of pressure hulls. Outside, three machines as big
as houses have combed the floor bare in stripes; the last one stopped where a whale lies."""
from kit import *

p = Place("earth_long_way_down", "The Long Way Down", "earth", lat=12.0, lon=-130.0, r=112, kind="industrial", loot="industrial", lights=16,
          text="Dive log, last page: Machine 3 stopped by itself. There are bones, and something is singing.")
W, D, G, DEEP = 208, 200, 8, 73   # G: the sea floor. The surface lies DEEP above it
SURF = G + DEEP; H = SURF + 46
a = p.piece("floor", W, H, D, sit="sea", y=-SURF, base="stone")
V = p.num
r = rng("long way")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
R = np.sqrt((X - W / 2) ** 2 + ((Z - D / 2) * 1.05) ** 2)
n1, n2_ = noise2(W, D, 22, "lw"), noise2(W, D, 6, "lw2")
rise = np.clip((n1 - 0.55) * 14, 0, 5)
# ---- where the machines have been: long bare lanes, one step lower, with the marks of the tracks
lane = np.zeros((W, D), bool); rut = np.zeros((W, D), bool)
def comb(x0, z0, x1, z1, half=5):
    L = math.hypot(x1 - x0, z1 - z0); ux, uz = (x1 - x0) / L, (z1 - z0) / L
    al = (X - x0) * ux + (Z - z0) * uz; ac = (X - x0) * -uz + (Z - z0) * ux
    m = (al > 0) & (al < L) & (np.abs(ac) <= half); lane[m] = True
    rut[m & (np.abs(np.abs(ac) - 3.4) < 0.8) & (al.astype(int) % 3 > 0)] = True
for k in range(5): comb(20 + k * 13, 24 + (k % 2) * 5, 30 + k * 13, 82 + (k * 7) % 11)
comb(118, 150, 184, 128); comb(114, 163, 182, 141); comb(120, 175, 170, 158)
comb(140, 78, 176, 44, 5)
g = G + np.round(np.where(lane, -1 - rut, rise + (n2_ - 0.5) * 1.6)).astype(int)
g = np.where(R > 88, G + np.round((g - G) * np.clip((100 - R) / 12, 0, 1)), g).astype(int)
disc = R < 95 + n2_ * 5
top = np.where(lane, V("silt"), np.where(n2_ > 0.62, V("mud"), np.where(n1 > 0.72, V("black_sand"), V("clay")))).astype(np.uint8)
for y in range(0, SURF):
    a.v[:, y][disc & (g >= y)] = V("silt" if y > 3 else "basalt"); a.v[:, y][disc & (g < y)] = V("water")
ix, iz = np.nonzero(disc); a.v[ix, g[ix, iz], iz] = top[ix, iz]
gy = lambda x, z: int(g[int(x), int(z)])
used = lane.copy()
FL = G + 4


def glow(x, y, z, name="street_lantern"): a.box(x, y, z, x, y, z, name)


def hull(x, z, L, rr, along="x", skin="white_concrete", rib="container_yellow", floor="metal_panel"):
    """A pressure hull: a lying tank with round ends on short legs. L: half length without the ends."""
    cy = FL + rr - 3
    s, SX, SY, SZ = a.near(x, cy, z, L + rr + 2, rr + 2)
    u, w = (SX - x, SZ - z) if along == "x" else (SZ - z, SX - x)
    e = np.clip(np.abs(u) - L, 0, None) * 1.25
    q = np.sqrt(e ** 2 + (SY - cy) ** 2 + w ** 2)
    v = a.v[s]
    v[q <= rr + 0.4] = V(skin); v[(q <= rr + 0.4) & ((u + 60) % 6 == 0) & (np.abs(u) <= L)] = V(rib)
    v[(q <= rr + 1.2) & (q > rr - 0.6) & ((u + 60) % 12 == 0) & (np.abs(u) <= L)] = V("old_steel")
    v[q <= rr - 0.7] = V("air")
    v[(q <= rr - 0.7) & (SY < FL)] = V(floor)
    for k in range(-L, L + 1, 5):
        for t in (-1, 1):
            lx, lz = (x + k, z + t * (rr - 2)) if along == "x" else (x + t * (rr - 2), z + k)
            for y in range(1, cy - 2):
                if a.v[lx, y, lz] == V("water") or y <= gy(lx, lz): a.v[lx, y, lz] = V("old_steel")
    used[max(0, x - (L + rr + 3 if along == "x" else rr + 3)):x + (L + rr + 4 if along == "x" else rr + 4), max(0, z - (rr + 3 if along == "x" else L + rr + 3)):z + (rr + 4 if along == "x" else L + rr + 4)] = True


def window(x, y, z, rr=2.2, axis="x"):
    s, SX, SY, SZ = a.near(x, y, z, 4)
    w = SZ - z if axis == "x" else SX - x
    d = np.sqrt((SY - y) ** 2 + w ** 2); v = a.v[s]; wall = v > 1
    wall &= v != V("water")
    v[wall & (d <= rr + 1) & (d > rr)] = V("bronze_block"); v[wall & (d <= rr)] = V("tower_glass")


def tube(x0, z0, x1, z1):
    """A round passage of steel hoops with a grate floor, straight along one axis."""
    al = x0 != x1
    for k in range(min(x0, x1) if al else min(z0, z1), (max(x0, x1) if al else max(z0, z1)) + 1):
        for u in range(-3, 4):
            for y in range(-2, 5):
                d = math.hypot(u, y - 1.2); q = (k, FL + y, z0 + u) if al else (x0 + u, FL + y, k)
                if d > 3.3: continue
                if d > 2.4:
                    if a.v[q] == 1 or a.v[q] == V("metal_panel"): continue
                    a.v[q] = V("container_yellow" if k % 7 == 0 else ("tower_glass" if y >= 2 and k % 7 not in (1, 6) else "old_steel"))
                else: a.v[q] = V("metal_grate") if y < 0 else 1
        if k % 7 == 0: a.v[(k, FL + 3, z0) if al else (x0, FL + 3, k)] = V("street_lantern")
        for u in range(-4, 5): used[(k, z0 + u) if al else (x0 + u, k)] = True


# ---- the pressure hulls: hub under the pipe, control, bunks, ore hall
hx, hz = 104, 96
hull(hx, hz, 7, 9, "x", "white_concrete", "orange_concrete")
hull(hx + 42, hz, 6, 6, "z", "white_concrete", "container_yellow")             # control room
hull(hx - 40, hz + 2, 6, 6, "z", "light_blue_concrete", "white_steel")          # bunks
hull(hx, hz + 40, 12, 8, "x", "container_yellow", "old_steel", "metal_grate")   # ore hall
tube(hx + 13, hz, hx + 38, hz); tube(hx - 36, hz, hx - 13, hz); tube(hx, hz + 7, hx, hz + 34)
for t in (-1, 1): window(hx + 6 * t, FL + 5, hz - 8, 2.4, "z")
window(hx + 48, FL + 2, hz - 4); window(hx + 48, FL + 2, hz + 4); window(hx + 48, FL + 3, hz, 1.6); window(hx - 46, FL + 2, hz + 5); window(hx - 46, FL + 2, hz - 2)
# hub: pump, table with the map, lockers
for u in (-9, 9): glow(hx + u, FL + 9, hz)
for w in (-5, 5): glow(hx, FL + 9, hz + w)
a.box(hx + 6, FL, hz - 4, hx + 8, FL, hz - 3, "checker_tiles"); a.put(hx + 7, FL + 1, hz - 4, "holo_globe")
for k in range(3): a.put(hx + 5 + k, FL, hz + 6, "locker", "s")
for k, c in enumerate(("container_yellow", "red_concrete", "container_yellow")): a.box(hx - 10 + k * 2, FL, hz + 5, hx - 10 + k * 2, FL + 1, hz + 5, c); glow(hx - 10 + k * 2, FL + 2, hz + 5, "tower_glass_lit")   # diving suits on their stands
p.chest(a, hx - 11, FL, hz - 4, "industrial", "crate")
# control room: a desk along the big windows, screens, one chair turned over
cx, cz = hx + 42, hz
a.box(cx + 3, FL, cz - 6, cx + 3, FL, cz + 6, "navy_panel")
for k in range(-6, 7, 2): a.box(cx + 3, FL + 1, cz + k, cx + 3, FL + 1, cz + k, "energy_block" if k % 4 else "station_glow_window")
for k in (-4, 0, 4): a.put(cx + 1, FL, cz + k, "office_chair", "w")
for k in (-7, 7): glow(cx, FL + 5, cz + k); a.box(cx - 1, FL, cz + k, cx, FL + 1, cz + k, "steel_block")
p.chest(a, cx - 2, FL, cz + 8, "science", "chest")
# bunks: two rows of beds, a table, lamps
bx, bz = hx - 40, hz + 2
for k in (-7, -4, 4, 7):
    a.put(bx - 2, FL, bz + k, "blue_bed", "w")
for k in (6, 9): a.put(bx + 2, FL, bz + k, "bookcase" if k == 6 else "wardrobe", "e")
a.box(bx + 2, FL, bz - 6, bx + 2, FL, bz - 5, "oak_table"); a.put(bx + 1, FL, bz - 6, "oak_chair", "w")
for k in (-8, 0, 8): glow(bx, FL + 5, bz + k)
p.chest(a, bx + 3, FL, bz + 3, "undersea", "crate")
# ore hall: hopper, belt, heaps of nodules, the vault with the good stuff
ox, oz = hx, hz + 40
a.box(ox - 14, FL, oz + 3, ox + 14, FL, oz + 4, "black_concrete"); a.box(ox - 14, FL + 1, oz + 3, ox + 14, FL + 1, oz + 4, "air")
for k in range(-13, 14, 2): 
    if r.random() < 0.7: a.box(ox + k, FL + 1, oz + 3 + int(r.integers(0, 2)), ox + k, FL + 1, oz + 4, ["banded_iron", "iron_crust", "copper_rock"][int(r.integers(0, 3))])
a.cyl(ox - 9, FL + 3, oz + 3, 3.4, FL + 7, "old_steel", inner=2.4); a.cyl(ox - 9, FL + 6, oz + 3, 2.4, FL + 6, "iron_crust")
for x, w in ((ox + 7, 2.6), (ox - 6, 2.1), (ox + 13, 1.8)): a.cone(x, FL, oz - 4, w, FL + 2, "iron_crust"); a.box(x, FL, oz - 4, x, FL, oz - 3, "copper_rock")
for k in (-12, -4, 4, 12):
    glow(ox + k, FL + 8, oz)
    for w in (-5, 6): a.box(ox + k + 1, FL + 4, oz + w, ox + k + 2, FL + 4, oz + w, "lamp")
a.box(ox + 15, FL, oz - 1, ox + 15, FL, oz - 1, "barrel"); a.box(ox - 15, FL, oz - 2, ox - 15, FL + 1, oz - 2, "barrel")
p.chest(a, ox + 16, FL, oz + 1, "industrial", "chest")
# ---- the way down: a pipe with a stair, a pump line beside it, a lookout ring halfway
a.cyl(hx, FL + 10, hz, 5.2, SURF + 3, "white_steel", inner=4.2); a.cyl(hx, FL + 6, hz, 4.2, SURF + 4, "air")
for y in range(FL + 14, SURF):
    if y % 12 == 0: a.cyl(hx, y, hz, 6.4, y, "container_yellow", inner=4.2)
    if y % 12 in (4, 5, 6, 7):
        for u, w in ((5, 0), (-5, 0), (0, 5), (0, -5)):
            for t in (-1, 0, 1): a.box(hx + u + (t if u == 0 else 0), y, hz + w + (t if w == 0 else 0), hx + u + (t if u == 0 else 0), y, hz + w + (t if w == 0 else 0), "tower_glass")
a.spiral(hx, hz, FL - 1, SURF + 3, "metal_grate", 2, "girder_steel")
for y in range(FL + 12, SURF, 12):
    for u, w in ((4, 0), (-4, 0), (0, 4), (0, -4)): glow(hx + u, y, hz + w, "street_lantern" if u else "azure_lamp")
for u, w, m in ((9, 3, "bridge_red"), (9, -3, "steel_block")):   # pump lines up the outside
    for y in range(FL + 3, SURF + 2): a.box(hx + u, y, hz + w, hx + u, y, hz + w, m if y % 9 else "old_steel")
# ---- the ship above: long flat hull, bridge at one end, derrick over the pipe, helideck at the other
sy = SURF; dk = SURF + 5
def shiphalf(x):   # half width of the ship along its length
    u = (x - hx) / 40.0
    return 0 if abs(u) > 1 else 11.4 * min(1, (1 - u) * 3.4) ** 0.6 * min(1, (1 + u) * 9) ** 0.5
for x in range(hx - 40, hx + 41):
    for y in range(sy - 5, dk + 1):
        hw = shiphalf(x) * (1 - 0.05 * max(0, sy - y)) - (0.8 if y < sy - 3 else 0)
        if hw < 1: continue
        for z in range(int(math.ceil(hz - hw)), int(hz + hw) + 1):
            if math.hypot(x - hx, z - hz) < 5.4: continue
            edge = abs(z - hz) > hw - 1.1 or shiphalf(x - 1) < abs(z - hz) + 1 or shiphalf(x + 1) < abs(z - hz) + 1
            if y == dk: m = "dark_green_copper" 
            elif edge or y == sy - 5: m = "red_concrete" if y < sy else ("white_concrete" if y == sy + 2 else "navy_panel")
            else: m = "air" if y > sy - 4 else "old_steel"
            a.v[x, y, z] = V(m)
        if y == dk:
            for s in (-1, 1):
                z = int(math.ceil(hz - hw)) if s < 0 else int(hz + hw)
                a.v[x, y + 1, z] = V("white_steel")
a.cyl(hx, sy - 5, hz, 5.2, dk, "white_steel", inner=4.2); a.cyl(hx, dk, hz, 6.4, dk, "hazard_stripe", inner=4.2)
a.cyl(hx, sy + 3, hz, 4.2, dk + 5, "air"); a.spiral(hx, hz, sy - 4, dk, "metal_grate", 2, "girder_steel")
for u in range(-4, 5):
    for w in range(-4, 5):
        if max(abs(u), abs(w)) > 2 and math.hypot(u, w) < 4.6: a.box(hx + u, dk, hz + w, hx + u, dk, hz + w, "metal_grate")
for k in range(0, 24):   # derrick
    w = 7 - k * 0.22; q = int(round(w))
    for su in (-1, 1):
        for sw in (-1, 1): a.box(hx + su * q, dk + 1 + k, hz + sw * q, hx + su * q, dk + 1 + k, hz + sw * q, "bridge_red" if (k // 6) % 2 == 0 else "white_steel")
    if k % 6 == 5: a.walls(hx - q, dk + 1 + k, hz - q, hx + q, dk + 1 + k, hz + q, "old_steel")
a.box(hx - 2, dk + 25, hz - 2, hx + 2, dk + 25, hz + 2, "old_steel"); glow(hx, dk + 26, hz, "amber_lamp"); a.box(hx, dk + 7, hz, hx, dk + 24, hz, "black_iron")
# bridge house at the stern, three floors with doors, stairs and a wheelhouse
x0, x1 = hx - 35, hx - 19
for f in range(3):
    y = dk + 1 + f * 5; i = f * 1
    a.room(x0 + i, y - 1, hz - 8 + i, x1 - i, y + 4, hz + 8 - i, "white_concrete", "parquet" if f else "dark_green_copper", "white_steel")
    for s in (-1, 1): a.box(x0 + i + 2, y + 1, hz + s * (8 - i), x1 - i - 2, y + 2, hz + s * (8 - i), "tower_glass_lit" if f == 2 else "tower_glass")
    for q in range(x0 + i + 4, x1 - i - 1, 4): a.box(q, y + 1, hz - 8 + i, q, y + 2, hz - 8 + i, "white_concrete"); a.box(q, y + 1, hz + 8 - i, q, y + 2, hz + 8 - i, "white_concrete")
    a.box(x1 - i, y + 1, hz - 5 + i, x1 - i, y + 2, hz + 5 - i, "tower_glass"); a.put(x0 + 8, y + 3, hz + 3, "ceiling_light", on=True); a.put(x0 + 8, y + 3, hz - 3, "ceiling_light", on=True)
a.box(x1, dk + 1, hz - 1, x1, dk + 3, hz + 1, "air")
for f in range(2): a.flight(x0 + 5 + (f * 5), dk + 1 + f * 5, hz + (5 if f == 0 else -4), 1 if f == 0 else -1, 0, 5, "white_steel", 1)
a.box(x0 + 5, dk + 1, hz - 6, x0 + 5, dk + 1, hz - 6, "oak_table"); a.put(x0 + 6, dk + 1, hz - 6, "oak_chair", "e"); a.put(x0 + 9, dk + 1, hz - 7, "kitchen_counter"); a.put(x0 + 10, dk + 1, hz - 7, "stove"); a.put(x0 + 11, dk + 1, hz - 7, "fridge")
a.box(x1 - 4, dk + 11, hz - 3, x1 - 4, dk + 11, hz + 3, "navy_panel"); a.box(x1 - 4, dk + 12, hz - 2, x1 - 4, dk + 12, hz - 2, "energy_block"); a.box(x1 - 4, dk + 12, hz + 1, x1 - 4, dk + 12, hz + 2, "energy_block")
p.chest(a, x0 + 4, dk + 6, hz + 3, "industrial", "chest")
a.box(x0 + 6, dk + 16, hz, x0 + 6, dk + 24, hz, "white_steel"); a.box(x0 + 6, dk + 21, hz - 3, x0 + 6, dk + 21, hz + 3, "white_steel"); glow(x0 + 6, dk + 25, hz, "amber_lamp"); a.dome(x0 + 10, dk + 15, hz + 3, 2, "white_concrete")
a.cyl(x0 + 3, dk + 15, hz - 4, 2, dk + 20, "red_concrete"); a.cyl(x0 + 3, dk + 19, hz - 4, 2, dk + 19, "white_concrete")
# helideck and a crane, ore boxes on deck
for x in range(hx + 20, hx + 41):
    for z in range(hz - 10, hz + 11):
        d = math.hypot(x - hx - 30, z - hz)
        if d <= 9.6: a.v[x, dk + 5, z] = V("white_concrete" if 7 < d < 8.2 else "dark_concrete"); a.v[x, dk + 6:dk + 10, z] = 1
for u in range(-3, 4): a.box(hx + 30 + u, dk + 5, hz - 3, hx + 30 + u, dk + 5, hz - 3, "white_concrete"); a.box(hx + 30 + u, dk + 5, hz + 3, hx + 30 + u, dk + 5, hz + 3, "white_concrete")
a.box(hx + 30, dk + 5, hz - 3, hx + 30, dk + 5, hz + 3, "white_concrete")
for u, w in ((24, -4), (24, 4), (34, -3), (34, 3)): a.box(hx + u, dk + 1, hz + w, hx + u, dk + 4, hz + w, "old_steel")
a.flight(hx + 15, dk + 1, hz, 1, 0, 5, "metal_grate", 1)
for x, z, c in ((hx + 11, hz - 8, "container_blue"), (hx + 11, hz + 6, "container_red"), (hx - 14, hz + 6, "container_yellow")): a.box(x, dk + 1, z, x + 6, dk + 3, z + 2, c)
a.box(hx - 12, dk + 1, hz - 8, hx - 11, dk + 11, hz - 7, "container_yellow"); a.line((hx - 11, dk + 11, hz - 7), (hx + 8, dk + 17, hz - 20), "container_yellow", 0.8); a.box(hx + 8, dk + 9, hz - 20, hx + 8, dk + 16, hz - 20, "black_iron")
# a landing stage at the water, with a stair up the side
for x in range(hx + 2, hx + 8): a.box(x, sy - 1, hz + 11, x, sy - 1, hz + 13, "metal_grate")
for k in range(6): a.box(hx + 2 - k, sy + k, hz + 11, hx + 2 - k, sy + k, hz + 13, "metal_grate"); a.box(hx + 2 - k, sy + k + 1, hz + 11, hx + 2 - k, sy + k + 4, hz + 13, "air")
a.box(hx - 6, dk, hz + 11, hx - 3, dk, hz + 13, "metal_grate"); a.box(hx - 6, dk + 1, hz + 10, hx - 3, dk + 4, hz + 11, "air")


# ---- the machines
def crawler(x, z, turn, tilt=0, body="container_yellow"):
    """A collector as big as a house, drawn along +x and laid in its lane: tracks, cabin, a wide drum of teeth in front, a hose at the back."""
    L, HH, B = 27, 18, 17
    m = Piece(p, "m", L, HH, B, None, "ground", 0, None, None)
    c = B // 2
    for s in (2, B - 5):
        for u in range(3, 23):
            for y in range(0, 6):
                e = max(0, 7 - u, u - 18); 
                if (y - 2.5) ** 2 + e ** 2 < 9.5: m.box(u, y, s, u, y, s + 2, "black_iron" if (y in (0, 5) or e > 1.5 or (u + y) % 3 == 0) else "old_steel")
    m.box(4, 4, 5, 21, 8, B - 6, body); m.box(5, 7, 2, 20, 9, B - 3, body); m.box(5, 9, 2, 20, 9, B - 3, "old_steel"); m.box(4, 6, 5, 4, 7, B - 6, "hazard_stripe")
    m.box(14, 10, 5, 19, 14, B - 6, body); m.box(15, 11, 6, 18, 13, B - 7, "air"); m.box(19, 11, 6, 19, 13, B - 7, "tower_glass"); m.box(15, 11, 5, 18, 12, 5, "tower_glass"); m.box(15, 11, B - 6, 18, 12, B - 6, "tower_glass"); m.box(14, 11, c, 14, 12, c, "air")
    m.box(15, 15, 6, 15, 15, 6, "street_lantern"); m.box(20, 10, 3, 20, 11, 3, "street_lantern"); m.box(20, 10, B - 4, 20, 11, B - 4, "street_lantern")
    m.cyl(8, 10, c, 3.2, 13, "white_concrete"); m.box(8, 14, c, 8, 14, c, "old_steel")
    for u in range(0, B):
        for y in range(0, 6):
            for q in range(21, 27):
                d = math.hypot(q - 24, y - 2.6)
                if d < 2.2: m.v[q, y, u] = V("old_steel")
                elif d < 3.2 and (u + int(math.degrees(math.atan2(y - 2.6, q - 24)) + 180) // 45) % 3 == 0: m.v[q, y, u] = V("tungsten_block")
    m.box(19, 5, 1, 24, 6, 1, body); m.box(19, 5, B - 2, 24, 6, B - 2, body)
    w, d = (L, B) if turn % 2 == 0 else (B, L)
    bx, bz = x - w // 2, z - d // 2; by = gy(x, z) + 1
    if tilt:   # slid nose down into a hollow
        t = Piece(p, "t", L, HH + 8, B, None, "ground", 0, None, None)
        for u in range(L): o = int(round((L - u) * 0.28)); t.v[u, o:o + HH] = m.v[u]
        m = t; by -= 3
    a.paste(m, bx, by, bz, turn)
    used[max(0, bx - 2):bx + w + 2, max(0, bz - 2):bz + d + 2] = True
    return by
crawler(76, 77, 3); crawler(176, 134, 0); yb = crawler(168, 50, 1, 1, "orange_concrete")
def hose(pts):
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(z1 - z0)))
        for k in range(n + 1):
            x, z = x0 + (x1 - x0) * k / n, z0 + (z1 - z0) * k / n; x, z = int(round(x)), int(round(z)); y = gy(x, z) + 1
            for u in (0, 1):
                for v in (0, 1):
                    if a.v[x + u, y + v, z] in (V("water"),): a.v[x + u, y + v, z] = V("orange_concrete" if (k // 5) % 6 else "white_concrete")
            used[x - 1:x + 3, z - 1:z + 2] = True
hose([(76, 64), (74, 54), (84, 52), (92, 64), (95, 85)]); hose([(162, 138), (150, 146), (134, 140), (120, 137)]); hose([(159, 60), (146, 66), (132, 74), (116, 84)])
# ---- the whale: a skeleton forty long, overgrown, in front of the last machine
wx, wz = 176, 92
spine = lambda k: (wx + 3 * math.sin(k / 11), G + 2 + 6 * math.exp(-((k - 17) / 13) ** 2), wz - 22 + k)
for k in range(46):
    x, y, z = (int(round(q)) for q in spine(k)); a.box(x, y, z, x + 1, y + 1, z, "bone_block" if k % 3 else "chalk")
    if 8 <= k <= 32 and k % 3 == 0:
        w = 8.5 * math.sin((k - 4) / 34 * math.pi) + 1
        for t in np.linspace(0.05, 1.02 if (k // 3) % 4 else 0.6, 40):
            an = t * math.pi * 0.62
            for s in (-1, 1):
                if k == 21 and s < 0: continue
                qx, qy = int(round(x + 0.5 + s * w * math.sin(an))), int(round(y - (w * 0.95) * (1 - math.cos(an)) * 0.75))
                if qy >= gy(qx, z): a.v[qx, qy, z] = V("bone_block")
for k in range(15):    # skull: two long jaw bones that meet
    w = 5.2 * math.sin(min(1, (15 - k) / 9) * math.pi / 2) - 0.5; z = wz - 23 - k; y = gy(wx, z) + 1
    if z < 6: break
    for s in (-1, 1): a.box(int(wx + s * w), y, z, int(wx + s * w), y + (3 if k < 5 else 1), z, "bone_block")
    if k < 6: a.box(int(wx - w), y + 4 - k // 3, z, int(wx + w), y + 4 - k // 3, z, "bone_block")
    elif k % 2 == 0: a.box(wx, y + 2, z, wx, y + 2, z, "bone_block")
used[wx - 12:wx + 12, wz - 40:wz + 26] = True
for k in range(70):
    x, z = int(wx + r.normal(0, 7)), int(wz + r.normal(-4, 13))
    if not (0 < x < W and 0 < z < D and disc[x, z]): continue
    y = gy(x, z) + 1
    if a.v[x, y, z] == V("water"): a.v[x, y, z] = V(["anemone", "pink_fan", "sea_lantern_weed", "glow_kelp_tip", "gold_fan", "sea_grass"][int(r.integers(0, 6))])
p.chest(a, wx - 5, gy(wx - 5, wz - 27) + 1, wz - 27, "undersea", "chest"); a.v[wx - 5, gy(wx - 5, wz - 27) + 2, wz - 27] = V("water")
# ---- black smokers: chimneys of ore in the south west, with glowing mouths
for k in range(15):
    x, z = int(46 + r.normal(0, 11)), int(152 + r.normal(0, 10)); h = int(r.integers(5, 19)); 
    if used[x, z] or not disc[x, z]: continue
    b0 = gy(x, z)
    for y in range(h):
        q = (1 - y / h) * (1.2 + h * 0.17) + 0.7 + 0.5 * math.sin(y * 1.3 + k)
        a.cyl(x + int(round(math.sin(y / 5 + k) * 1.2)), b0 + y, z + int(round(math.cos(y / 4 + k))), q, b0 + y, ["vent_rock", "basalt", "vent_rock", "brimstone", "sulfur_block"][(y * 3 + k) % 5])
    tx, tz = x + int(round(math.sin(h / 5 + k) * 1.2)), z + int(round(math.cos(h / 4 + k))); a.box(tx, b0 + h, tz, tx, b0 + h, tz, "magma_rock")
for k in range(500):
    x, z = int(46 + r.normal(0, 15)), int(152 + r.normal(0, 14))
    if not (1 < x < W - 1 and 1 < z < D - 1 and disc[x, z]) or used[x, z]: continue
    y = gy(x, z)
    if a.v[x, y + 1, z] == V("water"):
        if r.random() < 0.5: a.v[x, y, z] = V(["black_sand", "vent_rock", "sulfur_block", "magma_rock"][int(r.integers(0, 4))])
        else: a.v[x, y + 1, z] = V(["anemone", "coil_fern", "pink_fan", "sea_lantern_weed"][int(r.integers(0, 4))]) if a.v[x, y, z] > 1 else V("water")
# ---- the nodules: black potatoes everywhere the machines have not been
for k in range(5200):
    x, z = int(r.integers(3, W - 3)), int(r.integers(3, D - 3))
    if used[x, z] or not disc[x, z] or n2_[x, z] < 0.3: continue
    y = gy(x, z) + 1
    if a.v[x, y, z] != V("water") or a.v[x, y - 1, z] < 2: continue
    q = r.random(); a.v[x, y, z] = V("pebbles" if q < 0.62 else ("iron_crust" if q < 0.86 else ("banded_iron" if q < 0.95 else "copper_rock")))
# ---- floodlights on posts along the lanes, sacks of nodules, a small wreck of a robot
for x, z in ((18, 52), (52, 20), (88, 34), (60, 100), (128, 62), (146, 36), (150, 118), (112, 172), (150, 172), (190, 116), (30, 100), (160, 98), (186, 70), (126, 120), (78, 120), (62, 138), (40, 134)):
    if not disc[x, z] or a.v[x, gy(x, z) + 1, z] != V("water"): continue
    y = gy(x, z); a.box(x, y + 1, z, x, y + 6, z, "old_steel"); a.box(x - 1, y + 7, z, x + 1, y + 7, z, "street_lantern")
for x, z in ((134, 152), (128, 146), (138, 166), (30, 70), (62, 60)):
    y = gy(x, z); a.box(x, y + 1, z, x + 2, y + 2, z + 2, "white_steel"); a.box(x + 1, y + 1, z + 1, x + 1, y + 2, z + 1, "iron_crust"); a.box(x, y + 2, z, x + 2, y + 2, z + 2, "iron_crust")
p.pad(94, 34, y=97 - DEEP, flags="seabed")
