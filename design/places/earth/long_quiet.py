"""The Long Quiet: white dishes in three lines on an empty plain, on rails so the ear can be made larger. All of them look at the same patch of sky.
One lies on its back, one is in the barn with its bones out, and one has turned to look at the control room."""
from land import *

p = Place("earth_long_quiet", "The Long Quiet", "earth", lat=34.078, lon=-107.70, shift=(0, -14), r=140, kind="industrial", loot="science", lights=12,
          text="Number seven moved again last night. Nobody is left to move it.")
W, D, H, S = 236, 212, 48, 12
a = p.piece("array", W, H, D, sit="fixed", y=132 - S, base="stone"); a.either = True
V, r = p.num, rng("vla"); CX, CZ = 118, 100; WS, GS, CO = "white_steel", "girder_steel", "old_concrete"
g = Land(p, a, S, "vla", lambda X, Z: 3 * noise2(W, D, 50, "vl"), edge=9, rough=24, soft=20, corner=60); X, Z = g.X, g.Z
arms = [np.radians(t) for t in (-90, 30, 150)]; at = lambda k, d: (CX + d * np.cos(arms[k]), CZ + d * np.sin(arms[k]))
for k in range(3): e = (84, 98, 98)[k]; g.trail([at(k, 8), at(k, 40), at(k, e)], 3, "gravel", most=0.2, blend=8, calm=20)
g.trail([(CX - 8, 206), (CX - 6, 176), (CX - 4, 150), (CX, 124), (CX, CZ + 4)], 2, "path_stones", blend=6); g.trail([(CX - 5, 160), (CX + 24, 158)], 2, "path_stones"); g.trail([(CX - 5, 152), (CX - 26, 150)], 1.8, "path_stones")
hub = np.hypot(X - CX, Z - CZ) < 11; g.F[hub] = np.round(np.median(g.F[hub])); g.paint.append((hub, "gravel")); g.taken |= hub
cy = g.plot(CX + 24, 146, 30, 20, 1, (CX + 20, 158)); by = g.plot(CX - 60, 134, 34, 32, 1, (CX - 24, 150))
spots = [(0, 26), (0, 52), (0, 78), (1, 28), (1, 58), (1, 90), (2, 30), (2, 62), (2, 92)]; ps = []
for k, d in spots: x, z = (int(round(q)) for q in at(k, d)); s = np.hypot(X - x, Z - z) < 6.5; g.F[s] = np.round(np.median(g.F[s])); g.taken |= np.hypot(X - x, Z - z) < 9; ps.append((x, z))
g.done(grass="steppe_grass", clear=36)
# rails out along the arms
for k in range(3):
    e = (84, 98, 98)[k]; nx, nz = -np.sin(arms[k]), np.cos(arms[k])
    for d in np.arange(4, e, 0.5):
        x, z = at(k, d)
        for s in (-2, 2): u, v = round(x + nx * s), round(z + nz * s); a.v[u, g.y(u, v), v] = V("rusty_steel")
        if int(d * 2) % 6 == 0: [a.v.__setitem__((round(x + nx * s), g.y(round(x + nx * s), round(z + nz * s)), round(z + nz * s)), V("spruce_planks")) for s in np.arange(-1, 1.1, 0.5)]
def ant(x, y, z, aim, R=9, k=0, climb=False):
    """Pedestal, yoke, dish."""
    a.cyl(x, y, z, 5, y, CO); [a.box(x + i * 4, y + 1, z + j * 4, x + i * 4, y + 1, z + j * 4, "hazard_stripe") for i in (-1, 1) for j in (-1, 1)]; a.cone(x, y + 1, z, 3.6, y + 8, WS, 2.4)
    n = np.array(aim, float); n /= np.linalg.norm(n); a.box(x - 2, y + 9, z - 2, x + 2, y + 10, z + 2, "old_steel"); c = np.array((x, y + 12.5, z)) + n * 2.2; a.dome(x, y + 12, z, 2.6, WS, up=False); reflector(a, c, n, R)
sky = (-0.55, 0.75, 0.5)
for k, (x, z) in enumerate(ps):
    y = g.y(x, z); aim = sky
    if k == 6: aim = (CX + 38 - x, -6, 156 - z)                       # number seven
    if k == 8:                                                       # the one on its back
        a.cyl(x, y, z, 5, y, CO); a.cone(x, y + 1, z, 3.6, y + 7, WS, 2.6); a.box(x - 2, y + 7, z - 2, x + 1, y + 8, z + 1, "old_steel"); u, v = x + 11, z - 10; hy = max(g.y(u + i, v + j) for i in (-5, 0, 5) for j in (-5, 0, 5)); n5 = noise3(W, H, D, 4, "fall") > 0.72; reflector(a, (u, hy + 1.6, v), (0.12, 1, 0.1), 9, holes=n5); [a.box(u + i, g.y(u + i, v + j) + 1, v + j, u + i, g.y(u + i, v + j) + 1, v + j, "old_steel") for i, j in ((-11, 2), (9, 7), (3, -11), (-7, 8))]; continue
    ant(x, y, z, aim, k=k)
    if k == 3: a.box(x + 5, y, z - 1, x + 7, y, z + 1, "metal_grate")
# up onto dish four: a stair round a post, into the bowl
x, z = ps[0]; y = g.y(x, z); a.spiral(x + 6, z + 5, y, y + 9, "metal_grate", 1, GS, floors=(y + 9,)); a.box(x + 2, y + 9, z + 2, x + 5, y + 9, z + 4, "metal_grate"); a.box(x + 2, y + 10, z + 2, x + 5, y + 12, z + 4, "air"); a.box(x + 2, y + 9, z - 1, x + 4, y + 9, z + 4, "metal_grate"); a.box(x + 3, y + 10, z - 1, x + 4, y + 11, z + 1, "air"); a.box(x + 3, y + 10, z - 1, x + 3, y + 10, z - 1, "crate")
# the carrier, stopped half way along the second arm with nothing on it
x, z = (int(round(q)) for q in at(1, 43)); y = g.y(x, z) + 1; a.box(x - 4, y + 1, z - 4, x + 4, y + 2, z + 4, "container_red"); [a.box(x + i, y, z + j, x + i, y, z + j, "polished_slate") for i in (-3, 0, 3) for j in (-3, 3)]; a.box(x + 2, y + 3, z - 4, x + 4, y + 5, z - 2, "yellow_wool"); a.box(x + 2, y + 4, z - 4, x + 4, y + 4, z - 4, "glass"); a.walls(x - 4, y + 3, z - 4, x + 4, y + 3, z + 4, "hazard_stripe"); a.box(x - 4, y + 3, z, x - 4, y + 3, z, "air"); [a.box(x - 5 - j, g.y(x - 5 - j, z), z - 1, x - 5 - j, y + 1 - j, z + 1, "container_red") for j in range(3) if y + 1 - j >= g.y(x - 5 - j, z)]
# the barn: one dish hanging in it
x, z, y = CX - 60, 134, by; a.room(x, y, z, x + 33, y + 17, z + 31, WS, CO); a.box(x + 1, y + 17, z + 1, x + 32, y + 17, z + 30, "air")
for u in range(x, x + 34): h = int(round(6 * np.sqrt(max(0, 1 - ((u - x - 16.5) / 17.2) ** 2)))); a.box(u, y + 18, z, u, y + 17 + h, z + 31, WS); a.box(u, y + 18, z + 1, u, y + 16 + h, z + 30, "air") if x < u < x + 33 and h > 1 else None
[a.box(x + 2, y + 1, v, x + 2, y + 15, v, GS) or a.box(x + 31, y + 1, v, x + 31, y + 15, v, GS) for v in range(z + 3, z + 30, 6)]; [a.box(x + 2, y + 16, v, x + 31, y + 16, v, GS) for v in range(z + 3, z + 30, 6)]
a.box(x + 33, y + 1, z + 7, x + 33, y + 14, z + 24, "air"); [a.box(x, y + 6, v, x, y + 10, v + 2, "cottage_window") for v in range(z + 3, z + 28, 6)]; a.box(x + 34, y, z + 7, x + 35, y, z + 24, CO)
reflector(a, (x + 16, y + 7, z + 15), (0.35, 1, 0), 9, skin="metal_grate", back="girder_red"); a.cyl(x + 16, y + 1, z + 15, 1.5, y + 5, "container_yellow"); [a.box(u, y + 1, v, u, y + h, v, n) for u, v, h, n in ((x + 4, z + 4, 2, "crate"), (x + 5, z + 4, 1, "crate"), (x + 28, z + 28, 2, "barrel"), (x + 27, z + 28, 1, "barrel"), (x + 4, z + 27, 1, "crafting_table"), (x + 5, z + 27, 1, "iron_block"))]; [a.box(x + u, y + 15, z + 15, x + u, y + 15, z + 15, "lamp") for u in (6, 27)]
# the control building; under it the room where all nine become one ear
x, z, y = CX + 24, 146, cy; a.room(x, y, z, x + 29, y + 5, z + 19, "clay", "polished_slate", CO); a.box(x - 1, y + 5, z - 1, x + 30, y + 5, z + 20, "plaster_white"); a.box(x + 10, y + 6, z + 5, x + 22, y + 10, z + 15, "glass"); a.walls(x + 10, y + 10, z + 5, x + 22, y + 10, z + 15, WS); a.box(x + 11, y + 5, z + 6, x + 21, y + 9, z + 14, "air"); a.box(x + 10, y + 10, z + 5, x + 22, y + 10, z + 15, CO)
a.box(x, y + 1, z + 11, x, y + 3, z + 13, "air"); [a.box(u, y + 2, e, u + 2, y + 3, e, "cottage_window_lit" if (u // 5) % 2 else "cottage_window") for u in range(x + 3, x + 27, 5) for e in (z, z + 19)]
for v in (z + 7, z + 13): a.box(x + 12, y + 1, v, x + 20, y + 1, v, "polished_marble"); [a.box(u, y + 2, v, u, y + 2, v, "exchange_terminal") for u in (x + 13, x + 16, x + 19)]
a.box(x + 24, y + 1, z + 1, x + 24, y + 4, z + 18, "plaster_cream"); a.box(x + 24, y + 1, z + 9, x + 24, y + 3, z + 10, "air"); a.box(x + 27, y + 1, z + 2, x + 28, y + 2, z + 4, "bookshelf"); [a.box(u, y + 4, z + 3, u, y + 4, z + 3, "lamp") for u in (x + 5, x + 17, x + 27)]; a.box(x + 5, y + 1, z + 3, x + 8, y + 1, z + 4, "red_wool"); a.box(x + 2, y + 1, z + 17, x + 2, y + 2, z + 17, "crate")
B = y - 8; a.room(x + 2, B, z + 3, x + 28, y - 2, z + 17, "metal_panel", "metal_grate", CO); [(a.box(u, B + 1, v, u, B + 4, v + 3, "polished_slate"), a.box(u, B + 2, v, u, B + 2, v + 3, ("lumite_lamp", "azure_lamp")[(u + v) % 2]), a.box(u, B + 4, v + 1, u, B + 4, v + 1, "amber_lamp")) for u in range(x + 5, x + 22, 3) for v in (z + 5, z + 12)]
a.spiral(x + 27, z + 14, B, y, "metal_grate", 1, GS); a.box(x + 25, B + 1, z + 4, x + 27, B + 5, z + 12, "air"); a.box(x + 23, B + 1, z + 4, x + 27, B + 1, z + 4, "polished_marble")
a.lamp(x - 4, g.y(x - 4, z + 8) + 1, z + 8, 4, GS, "street_lantern"); a.car(x + 2, g.y(x + 2, z - 4) + 1, z - 5, "x", "container_blue", 2) if g.H[x:x + 6, z - 7:z - 3].max() == g.H[x:x + 6, z - 7:z - 3].min() else None
for t in range(3): u, v = at(t, 0); a.lamp(round(CX + 8 * np.cos(arms[t] + 1)), g.y(CX, CZ) + 1, round(CZ + 8 * np.sin(arms[t] + 1)), 3, GS, "azure_lamp")
a.box(CX - 1, g.y(CX, CZ) + 1, CZ - 1, CX + 1, g.y(CX, CZ) + 1, CZ + 1, "polished_granite"); a.box(CX, g.y(CX, CZ) + 2, CZ, CX, g.y(CX, CZ) + 3, CZ, "copper_block")
def plain(x, y, z, k):
    if k % 6 == 0: a.box(x, y, z, x, y, z, "agave")
    elif k % 6 == 1: a.cyl(x, y, z, 1.2, y, "sandstone")
    elif k % 6 == 2: a.tree(x, y, z, 0.7, "acacia_log", "acacia_leaves", k)
    else: a.box(x, y, z, x, y, z, "dead_bush")
g.scatter(46, plain, gap=2)
for u, v in zip(*np.nonzero(g.town & ~g.taken & ~g.road & (r.random((W, D)) < 0.13))): y = g.H[u, v]; a.v[u, y + 1, v] = V(("dry_grass", "dry_grass", "amber_grass", "tall_grass")[(u + v * 3) % 4]) if a.v[u, y + 1, v] == 1 else a.v[u, y + 1, v]

x, z, y = CX + 24, 146, cy
p.chest(a, x + 24, B + 2, z + 4, "science", "vault"); p.chest(a, CX - 60 + 4, by + 1, 134 + 25, "industrial", "chest"); x1, z1 = ps[0]; p.chest(a, x1 + 3, g.y(x1, z1) + 10, z1 + 2, "science", "chest"); p.chest(a, x + 28, cy + 1, z + 17, "settlement", "crate")
p.pad(100, 34, y=132, at=(0, 0))
