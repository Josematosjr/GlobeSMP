"""An undersea colony on the shelf of the Bahamas: glass domes joined by tubes, a garden under the sea, a moon pool,
a mast up to the surface, and an old wooden wreck that was here first."""
from kit import *

p = Place("earth_blue_shelf_colony", "Blue Shelf Colony", "earth", lat=23.9, lon=-76.4, shift=(-190, 120), r=112, kind="settlement", loot="undersea", lights=14,
          text="Air: good. Lights: on. Crew: signed out for lunch, a long time ago.")
W, D, H, G = 210, 200, 60, 5     # G: the sea floor. The surface lies 28 above it
SURF = G + 28
a = p.piece("reef", W, H, D, sit="sea", y=-SURF, base="stone")
V = p.num
r = rng("deep")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
c0 = (104, 98)
R = np.sqrt((X - c0[0]) ** 2 + ((Z - c0[1]) * 1.05) ** 2)
n1, n2_ = noise2(W, D, 20, "f"), noise2(W, D, 6, "f2")
g = G + np.round((n1 - 0.5) * 5 + (n2_ - 0.5) * 2 + np.clip((R - 78) / 5, 0, 5)).astype(int)
disc = R < 97 + n2_ * 6
for y in range(0, SURF + 1):
    a.v[:, y][disc & (g >= y)] = V("sand"); a.v[:, y][disc & (g < y)] = V("water")
for y in range(0, 3): a.v[:, y][disc] = V("sandstone")
gy = lambda x, z: int(g[int(x), int(z)])
used = np.zeros((W, D), bool)
FL = G + 4   # floors of the rooms


def dome(x, z, rr, ry=None, skin="glass", rib="white_steel", floor="white_steel", legs=True):
    ry = ry or rr
    a.cyl(x, FL - 2, z, rr + 1, FL - 1, "old_steel"); a.cyl(x, FL - 1, z, rr, FL - 1, floor)
    s, SX, SY, SZ = a.near(x, FL, z, rr + 1, ry + 1)
    q = ((SX - x) / (rr + 0.4)) ** 2 + ((SY - FL + 1) / (ry + 0.4)) ** 2 + ((SZ - z) / (rr + 0.4)) ** 2
    i = ((SX - x) / (rr - 0.7)) ** 2 + ((SY - FL + 1) / (ry - 0.7)) ** 2 + ((SZ - z) / (rr - 0.7)) ** 2
    up = SY >= FL
    v = a.v[s]
    v[(q <= 1) & up] = V(skin)
    ang = np.arctan2(SZ - z + 0.0, SX - x + 0.0)
    st = math.pi / (6 if rr > 14 else 4)
    ribs = (np.abs(((ang / st) + 0.5) % 1 - 0.5) * st * np.sqrt((SX - x) ** 2 + (SZ - z) ** 2) < 0.55) | (SY == FL) | ((SY == FL + int(ry * 0.55)) & (rr > 14))
    v[(q <= 1) & up & ribs] = V(rib)
    v[(i <= 1) & up] = 1
    if legs:
        for k in range(8):
            b = k * math.pi / 4 + 0.3; lx, lz = int(round(x + math.cos(b) * rr)), int(round(z + math.sin(b) * rr))
            a.box(lx, 1, lz, lx, FL - 2, lz, "old_steel")
    used[(np.sqrt((X - x) ** 2 + (Z - z) ** 2) < rr + 3)] = True


def tube(x0, z0, x1, z1):
    """Glass corridor, square on the outside corners cut, with an orange ring every few steps."""
    n = max(abs(x1 - x0), abs(z1 - z0)); al = abs(x1 - x0) >= abs(z1 - z0)
    for k in range(n + 1):
        x, z = round(x0 + (x1 - x0) * k / n), round(z0 + (z1 - z0) * k / n)
        ring = k % 9 == 4
        for u in range(-3, 4):
            for v in range(-1, 6):
                e = abs(u) == 3 or v in (-1, 5)
                if abs(u) == 3 and v in (-1, 5): continue
                q = (x, FL + v - 0, z + u) if al else (x + u, FL + v, z)
                if e:
                    if a.v[q] == 1 and not ring and v != -1: continue   # already inside a room
                    if a.v[q] == 1 and v != -1: continue
                    a.v[q] = V("container_yellow" if ring else ("old_steel" if v == -1 else ("white_steel" if abs(u) == 3 and v == 0 else "glass")))
                elif v < 5: a.v[q] = 1
        if ring:
            if al: a.v[x, FL + 4, z] = V("lamp")
            else: a.v[x, FL + 4, z] = V("lamp")
    used[min(x0, x1) - 5:max(x0, x1) + 6, min(z0, z1) - 5:max(z0, z1) + 6] = True


mx, mz = 104, 96
rooms = {"garden": (mx, mz, 19, 17), "lab": (mx + 48, mz - 8, 12, 10), "home": (mx - 44, mz + 14, 12, 10), "pool": (mx + 6, mz + 50, 11, 9), "watch": (mx - 18, mz - 48, 9, 12), "power": (mx + 34, mz + 36, 8, 7)}
for k, (x, z, rr, ry) in rooms.items(): dome(x, z, rr, ry, "glass" if k != "power" else "white_steel")
def join(p0, p1):
    (x0, z0, r0, _), (x1, z1, r1, _) = rooms[p0], rooms[p1]
    L = math.hypot(x1 - x0, z1 - z0); ux, uz = (x1 - x0) / L, (z1 - z0) / L
    tube(round(x0 + ux * (r0 - 2)), round(z0 + uz * (r0 - 2)), round(x1 - ux * (r1 - 2)), round(z1 - uz * (r1 - 2)))
join("garden", "lab"); join("garden", "home"); join("garden", "pool"); join("garden", "watch"); join("lab", "power")
# ---- the garden: a round lawn, an old tree, a ring path, planters, benches
for x in range(mx - 17, mx + 18):
    for z in range(mz - 17, mz + 18):
        q = math.hypot(x - mx, z - mz)
        if q < 9.5 or 12.5 < q < 16.2 and int(math.degrees(math.atan2(z - mz, x - mx)) + 180) % 60 > 16:
            a.v[x, FL - 1, z] = V("grass_block")
            if a.v[x, FL, z] == 1 and r.random() < 0.3 and q > 2: a.v[x, FL, z] = V(["tall_grass", "wildflower", "fern", "tulip"][int(r.integers(0, 4))])
a.tree(mx, FL, mz, 1.0, seed=3)
for k in range(6):
    b = k * math.pi / 3 + 0.5; x, z = int(round(mx + math.cos(b) * 11)), int(round(mz + math.sin(b) * 11))
    a.box(x, FL, z, x, FL + 2, z, "white_steel"); a.box(x, FL + 3, z, x, FL + 3, z, "lamp")
# ---- laboratory: benches, tanks with coral, screens
x, z, *_ = rooms["lab"]
for k in range(-6, 7, 4):
    a.box(x + k, FL, z - 7, x + k + 1, FL + 2, z - 6, "glass"); a.box(x + k, FL + 1, z - 7, x + k + 1, FL + 1, z - 7, "coral_block"); a.box(x + k, FL, z + 5, x + k + 2, FL, z + 5, "white_steel")
a.box(x + 7, FL, z - 3, x + 7, FL + 2, z + 3, "old_steel"); a.box(x + 7, FL + 1, z - 2, x + 7, FL + 1, z + 2, "energy_block"); a.box(x, FL, z - 1, x + 1, FL, z + 1, "white_steel"); a.box(x, FL + 1, z, x, FL + 1, z, "azure_crystal"); a.box(x, FL + 8, z, x, FL + 8, z, "lamp")
p.chest(a, x + 3, FL, z + 7, "science", "chest")
# ---- living dome: bunks, table, shelves
x, z, *_ = rooms["home"]
for k in range(-6, 7, 3): a.box(x + k, FL, z + 6, x + k, FL, z + 7, "blue_wool"); a.box(x + k, FL, z + 8, x + k, FL + 1, z + 8, "oak_planks")
a.box(x - 2, FL, z - 2, x + 2, FL, z, "birch_planks"); a.box(x - 8, FL, z - 3, x - 8, FL + 2, z + 1, "bookshelf"); a.box(x + 2, FL, z - 7, x + 2, FL, z - 7, "furnace"); a.box(x + 3, FL, z - 7, x + 3, FL, z - 7, "crafting_table"); a.box(x, FL + 8, z, x, FL + 8, z, "lamp")
p.chest(a, x - 5, FL, z - 6, "undersea", "crate")
# ---- moon pool: the only door. A shaft of still water in the floor, open to the sea below
x, z, *_ = rooms["pool"]
for dy in range(1, FL): a.v[x - 3:x + 4, dy, z - 3:z + 4] = V("water")
a.box(x - 4, FL - 1, z - 4, x + 4, FL - 1, z + 4, "hazard_stripe"); a.box(x - 3, FL - 1, z - 3, x + 3, FL - 1, z + 3, "water")
a.box(x - 12, 1, z - 1, x - 4, G + 2, z + 1, "water"); a.box(x - 3, 1, z - 3, x + 3, 1, z + 3, "sandstone")
for q in range(z + 4, z + 24): a.box(x - 2, G - 1, q, x + 2, FL - 1, q, "water") if q < z + 16 else a.box(x - 2, G + 1, q, x + 2, G + 5, q, "water")
a.box(x - 3, FL - 2, z + 3, x + 3, FL - 2, z + 3, "water"); a.box(x - 2, 2, z + 3, x + 2, FL - 2, z + 14, "water"); a.box(x - 2, 1, z + 3, x + 2, 1, z + 14, "sandstone")
for s in (-3, 3):
    for q in range(z + 12, z + 20, 3): a.box(x + s, gy(x + s, q), q, x + s, gy(x + s, q) + 2, q, "old_steel"); a.box(x + s, gy(x + s, q) + 3, q, x + s, gy(x + s, q) + 3, q, "lamp")
a.box(x + 2, FL, z + 6, x + 5, FL + 1, z + 7, "container_yellow"); a.box(x - 6, FL, z - 6, x - 5, FL + 2, z - 5, "old_steel"); a.box(x, FL + 7, z, x, FL + 7, z, "lamp")
a.box(x - 1, FL - 1, z - 3, x + 1, FL - 1, z - 3, "metal_grate")
# ---- lookout with a mast that breaks the surface
x, z, *_ = rooms["watch"]
a.cyl(x, FL + 8, z, 3.4, SURF + 3, "white_steel", inner=2.2); a.cyl(x, FL + 6, z, 2.2, SURF + 6, "air")
for y in range(FL, SURF + 4):
    q = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)][y % 8]; a.box(x + q[0], y, z + q[1], x + q[0], y, z + q[1], "old_steel")
    a.box(x, y, z, x, y, z, "girder_steel")
a.cyl(x, SURF + 3, z, 6.4, SURF + 3, "old_steel", inner=2.2); a.cyl(x, SURF + 4, z, 6.4, SURF + 4, "container_yellow", inner=5.4)
a.box(x + 6, SURF + 4, z, x + 6, SURF + 4, z, "air"); a.box(x, SURF + 4, z, x, SURF + 14, z, "girder_steel"); a.box(x, SURF + 15, z, x, SURF + 15, z, "lamp"); a.box(x - 2, SURF + 11, z, x + 2, SURF + 11, z, "white_steel")
for y in range(SURF - 1, SURF + 4): a.box(x + 7, y, z, x + 7, y, z, "metal_grate") if y < SURF + 1 else a.box(x + 7 + (SURF + 3 - y), y, z - 1, x + 7 + (SURF + 3 - y), y, z + 1, "old_steel")
for k in range(3): a.box(x + 7 + k, SURF + 3 - k, z - 1, x + 7 + k, SURF + 3 - k, z + 1, "old_steel")
# ---- power dome
x, z, *_ = rooms["power"]
a.cyl(x, FL, z, 2.4, FL + 4, "old_steel"); a.box(x - 1, FL + 1, z - 2, x + 1, FL + 3, z + 2, "energy_block"); a.box(x - 2, FL + 1, z - 1, x + 2, FL + 3, z + 1, "energy_block"); a.box(x, FL + 5, z, x, FL + 5, z, "lamp")
p.chest(a, x, FL, z + 4, "undersea", "chest")
# ---- a little yellow submarine, parked
sx, sz, sy = 60, 150, G + 5
s, SX, SY, SZ = a.near(sx, sy, sz, 10, 5); m = ((SX - sx) / 9.0) ** 2 + ((SY - sy) / 3.4) ** 2 + ((SZ - sz) / 3.4) ** 2 <= 1
a.v[s][m] = V("container_yellow"); m = ((SX - sx) / 7.6) ** 2 + ((SY - sy) / 2.3) ** 2 + ((SZ - sz) / 2.3) ** 2 <= 1; a.v[s][m] = 1
a.box(sx + 7, sy - 1, sz - 1, sx + 8, sy + 1, sz + 1, "tower_glass"); a.box(sx - 2, sy + 3, sz - 1, sx + 1, sy + 5, sz + 1, "container_yellow"); a.box(sx - 10, sy, sz - 3, sx - 9, sy, sz + 3, "old_steel"); a.box(sx - 10, sy - 3, sz, sx - 9, sy + 3, sz, "old_steel")
for q in (-4, 0, 4): a.box(sx + q, sy, sz - 4, sx + q, sy, sz - 3, "glass"); a.box(sx + q, sy, sz + 3, sx + q, sy, sz + 4, "glass")
used[45:75, 140:160] = True
# ---- the wreck: a galleon on its keel, broken amidships
wx, wz, wy = 26, 78, G
for k in range(56):
    if 27 < k < 33: continue
    drop = 0 if k < 30 else 2
    t = k / 55
    hw = int(round(6.4 * min(1, (t + 0.12) * 3.2) * min(1, (1.02 - t) * 4) ** 0.6))
    z, x = wz - 20 + k, wx + 14 - (0 if k < 30 else 4)
    if x + hw >= W: continue
    for y in range(0, 10):
        w = hw - max(0, 3 - y)
        if w < 0: continue
        rot = (k * 7 + y * 13) % 17 < (3 if y < 7 else 6)
        for s_ in (-1, 1):
            if not rot: a.v[x + s_ * w, wy + y - drop + 1, z] = V("driftwood" if (k + y) % 5 else "dark_beam")
        if y == 0: a.box(x - max(0, w), wy + 1 - drop, z, x + max(0, w), wy + 1 - drop, z, "dark_beam")
        if y == 6 and (k * 5) % 7 > 1:
            for u in range(-w + 1, w): 
                if (u * 3 + k * 5) % 11 > 2: a.v[x + u, wy + 7 - drop, z] = V("driftwood")
    if k % 5 == 0:
        for y in range(1, 11): a.v[x - max(0, hw - max(0, 3 - y)), wy + y - drop, z] = V("dark_beam"); a.v[x + max(0, hw - max(0, 3 - y)), wy + y - drop, z] = V("dark_beam")
a.box(wx + 14, wy + 1, wz - 8, wx + 14, wy + 20, wz - 8, "dark_beam"); a.line((wx + 14, wy + 15, wz - 8), (wx + 24, wy + 17, wz - 8), "dark_beam", 0.5); a.line((wx + 14, wy + 15, wz - 8), (wx + 5, wy + 14, wz - 8), "dark_beam", 0.5)
a.line((wx + 10, wy + 3, wz + 22), (wx + 30, wy + 6, wz + 34), "dark_beam", 1)
for u in range(-7, 8):
    for y in range(3):
        if (u * 5 + y * 3) % 4 and abs(u) > 1: a.v[wx + 15 + u, wy + 13 - y, wz - 8] = V("wool")
p.chest(a, wx + 14, wy + 2, wz - 14, "shipwreck", "chest"); a.v[wx + 14, wy + 3, wz - 14] = V("water")
used[wx - 2:wx + 28, wz - 24:wz + 40] = True
# ---- reef: coral heads, fans, kelp
for k in range(150):
    x, z = int(r.integers(6, W - 6)), int(r.integers(6, D - 6))
    if used[x, z] or not disc[x, z]: continue
    q = 1.2 + r.random() * 2.6; m = ["coral_block", "red_coral", "yellow_coral", "purple_coral", "orange_coral", "blue_coral", "pale_coral"][int(r.integers(0, 7))]
    kinds = {i for i in colors()}; m = m if m in kinds else "coral_block"
    s, SX, SY, SZ = a.near(x, gy(x, z), z, q + 1); f = ((SX - x) / q) ** 2 + ((SY - gy(x, z)) / (q * (0.6 + r.random() * 0.8))) ** 2 + ((SZ - z) / q) ** 2 + (((SX * 5 + SY * 3 + SZ * 7) % 4) - 1.5) * 0.12 <= 1
    a.v[s][f & (a.v[s] == V("water"))] = V(m)
for k in range(1500):
    x, z = int(r.integers(3, W - 3)), int(r.integers(3, D - 3))
    if not disc[x, z]: continue
    col = a.v[x, :SURF, z]; y = gy(x, z) + 1
    if col[y] != V("water") or col[y - 1] < 2: continue
    big = n1[x, z] > 0.6 and not used[x, z]
    if big:
        for j in range(int(r.integers(5, 17))):
            if y + j < SURF - 2 and col[y + j] == V("water"): a.v[x, y + j, z] = V("kelp")
            else: break
        a.v[x, min(SURF - 2, y + j), z] = V("kelp_tip")
    elif r.random() < 0.6: a.v[x, y, z] = V(["seaweed", "sea_grass", "pink_fan", "anemone"][int(r.integers(0, 4))])
for k in range(26):  # small lamps on the sea floor along the tubes
    b = k * 2.4; x, z = int(mx + math.cos(b) * (26 + k)), int(mz + math.sin(b) * (26 + k))
    if 0 < x < W and 0 < z < D and a.v[x, gy(x, z) + 1, z] == V("water"): a.box(x, gy(x, z) + 1, z, x, gy(x, z) + 1, z, "sea_lantern_weed")
p.pad(100, 40, y=96 - 28, flags="seabed")
