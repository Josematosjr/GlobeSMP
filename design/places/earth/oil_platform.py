"""An oil platform in the North Sea: four legs, two decks, a derrick, cabins, a landing deck for helicopters, and what lies on the bottom under it."""
from kit import *

p = Place("earth_oil_platform", "Platform Nine", "earth", lat=58.37, lon=1.91, r=80, kind="industrial",
          text="The flare went out first. The radio stayed on for eleven more days.")
W, D, H, G = 132, 112, 104, 34
a = p.piece("platform", W, H, D, sit="sea", y=-G)
a.either = True
r = rng("oil")
Y1, Y2 = G + 13, G + 20                       # lower and main deck
C, ST, YE, RE, GR, PL = "old_concrete", "old_steel", "container_yellow", "girder_red", "metal_grate", "metal_panel"
legs = [(32, 28), (92, 28), (32, 82), (92, 82)]
for x, z in legs:
    a.cyl(x, 1, z, 8, 7, C); a.cyl(x, 8, z, 5.2, Y2 - 1, C); a.cyl(x, G - 2, z, 5.4, G + 3, "rusty_steel"); a.cyl(x, G + 6, z, 5.4, G + 7, YE)
for y0, y1 in ((G - 20, G - 4), (G + 2, Y1 - 1)):
    for (x, z), (u, w) in ((legs[0], legs[1]), (legs[2], legs[3]), (legs[0], legs[2]), (legs[1], legs[3])):
        a.line((x, y0, z), (u, y1, w), RE, 0.6, False); a.line((u, y0, w), (x, y1, z), RE, 0.6, False)
        a.line((x, y1, z), (u, y1, w), RE, 0.6, False)
# ---- decks
a.box(24, Y1, 22, 100, Y1, 88, GR); a.walls(24, Y1, 22, 100, Y1, 88, YE)
for x in range(24, 101, 19): a.box(x, Y1 - 1, 22, x, Y1 - 1, 88, RE)
a.box(18, Y2, 16, 106, Y2, 94, PL); a.box(18, Y2 - 1, 16, 106, Y2 - 1, 94, ST); a.walls(18, Y2, 16, 106, Y2, 94, YE)
for x in range(24, 101, 19):
    for z in (22, 44, 66, 88): a.box(x, Y1 + 1, z, x, Y2 - 2, z, RE)
def rail(x0, z0, x1, z1, y):
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1): a.box(x, y, z, x, y + 1 if (x + z) % 3 == 0 else y, z, YE if (x + z) % 3 == 0 else "girder_steel")
for q in ((18, 16, 106, 16), (18, 94, 106, 94), (18, 16, 18, 94), (106, 16, 106, 94)): rail(*q, Y2 + 1)
for q in ((24, 22, 100, 22), (24, 88, 100, 88), (24, 22, 24, 88), (100, 22, 100, 88)): rail(*q, Y1 + 1)
# ---- the way up from the water: a landing stage at one leg, a winding stair to both decks
sx, sz = 92, 94
a.box(86, G - 1, 87, 104, G - 1, 99, GR); a.box(84, G - 1, 90, 85, G - 1, 96, "oak_planks"); a.box(87, G, 87, 88, G + 2, 88, YE); a.box(103, G, 98, 103, G + 2, 98, YE)
for x, z in ((87, 98), (103, 88), (103, 98)): a.box(x, 6, z, x, G - 2, z, ST)
a.box(sx - 2, Y1, sz - 6, sx + 2, Y1, sz + 2, GR); a.box(sx - 3, Y1 + 1, 88, sx + 3, Y1 + 2, 88, "air")
a.box(sx - 3, Y2, sz - 4, sx + 3, Y2, sz + 3, PL); a.spiral(sx, sz, G - 1, Y2, ST, 1, YE, floors=(Y1, Y2)); a.box(sx - 2, Y2 + 1, sz - 4, sx + 2, Y2 + 3, sz + 2, "air"); a.box(sx, Y2 + 1, sz, sx, Y2 + 1, sz, YE)
# ---- derrick with its drill floor
dx, dz = 62, 56
a.box(dx - 9, Y2 + 1, dz - 9, dx + 9, Y2 + 5, dz + 9, ST); a.box(dx - 8, Y2 + 1, dz - 8, dx + 8, Y2 + 4, dz + 8, "air"); a.box(dx - 9, Y2 + 1, dz - 1, dx - 9, Y2 + 3, dz + 1, "air"); a.walls(dx - 9, Y2 + 5, dz - 9, dx + 9, Y2 + 5, dz + 9, "hazard_stripe")
T0, T1 = Y2 + 6, H - 6
def half(y): return 7.0 - 5.0 * (y - T0) / (T1 - T0)
for u in (-1, 1):
    for w in (-1, 1): a.line((dx + u * 7, T0, dz + w * 7), (dx + u * 2, T1, dz + w * 2), RE, 0.5)
lv = list(range(T0, T1, 7))
for i, y in enumerate(lv):
    h, h2 = half(y), half(min(T1, y + 7)); y2 = min(T1, y + 7)
    for s in (-1, 1):
        a.line((dx - h, y, dz + s * h), (dx + h, y, dz + s * h), "girder_steel", 0.5); a.line((dx + s * h, y, dz - h), (dx + s * h, y, dz + h), "girder_steel", 0.5)
        a.line((dx - s * h, y, dz + s * h), (dx + s * h2, y2, dz + s * h2), "girder_steel", 0.5, False); a.line((dx + s * h, y, dz - s * h), (dx + s * h2, y2, dz + s * h2), "girder_steel", 0.5, False)
a.box(dx - 3, T1, dz - 3, dx + 3, T1, dz + 3, YE); a.box(dx, T1 + 1, dz, dx, T1 + 4, dz, RE); a.box(dx, T1 + 5, dz, dx, T1 + 5, dz, "lamp")
a.box(dx, 2, dz, dx, T1 - 8, dz, ST); a.box(dx - 1, T1 - 12, dz - 1, dx + 1, T1 - 9, dz + 1, YE); a.box(dx - 1, 1, dz - 1, dx + 1, 9, dz + 1, "rusty_steel"); a.box(dx - 1, Y2 + 1, dz - 1, dx + 1, Y2 + 2, dz + 1, "hazard_stripe")
# ---- cabins, four floors, stairs inside, the control room on top
x0, x1, z0, z1 = 22, 44, 20, 46
for f in range(4):
    y = Y2 + f * 5; a.room(x0, y, z0, x1, y + 5, z1, "white_steel", PL if f == 0 else "oak_planks", "white_steel")
    for z in range(z0 + 2, z1 - 2, 4): a.box(x0, y + 2, z, x0, y + 3, z + 1, "glass"); a.box(x1, y + 2, z, x1, y + 3, z + 1, "glass") if z > z0 + 8 else None
    for x in range(x0 + 3, x1 - 2, 4): a.box(x, y + 2, z0, x + 1, y + 3, z0, "glass"); a.box(x, y + 2, z1, x + 1, y + 3, z1, "glass")
    a.walls(x0, y + 5, z0, x1, y + 5, z1, "container_blue"); a.box(x0 + 11, y + 4, z0 + 12, x0 + 11, y + 4, z0 + 12, "lamp") if f != 2 else None
    if f in (1, 2):
        a.box(x0 + 1, y + 1, z0 + 14, x1 - 6, y + 4, z0 + 14, "white_steel"); a.box(x0 + 8, y + 1, z0 + 14, x0 + 8, y + 2, z0 + 14, "air")
        for x in range(x0 + 2, x1 - 7, 4): a.box(x, y + 1, z1 - 3, x, y + 1, z1 - 2, "bed"); a.box(x + 1, y + 1, z1 - 1, x + 1, y + 1, z1 - 1, "crate")
for f in range(3):                             # stairs along the east wall
    y = Y2 + f * 5; d = 1 if f % 2 == 0 else -1; zz = z0 + 2 if d > 0 else z0 + 8
    for k in range(5): a.box(x1 - 3, y + 1 + k, zz + d * k, x1 - 1, y + 1 + k, zz + d * k, ST); a.box(x1 - 3, y + 2 + k, zz + d * k, x1 - 1, y + 4 + k, zz + d * k, "air")
    a.box(x1 - 3, y + 5, zz + d * 5, x1 - 1, y + 5, zz + d * 5, "oak_planks")
a.box(x1, Y2 + 1, z0 + 18, x1, Y2 + 3, z0 + 19, "air")
for x in range(x0 + 3, x0 + 12, 4): a.box(x, Y2 + 1, z0 + 18, x + 1, Y2 + 1, z0 + 22, "oak_planks")
y = Y2 + 15
for x in range(x0 + 2, x1 - 7, 3): a.box(x, y + 1, z0 + 2, x + 1, y + 1, z0 + 3, PL); a.box(x, y + 2, z0 + 2, x, y + 2, z0 + 2, "station_glow_window" if x % 2 else "energy_block")
R1 = Y2 + 20
a.box(x0 + 6, R1 + 1, z0 + 18, x0 + 6, R1 + 9, z0 + 18, "girder_steel"); a.dome(x0 + 14, R1 + 1, z0 + 8, 3, "white_steel", 3)
hx, hz = 27, 60                               # helicopter deck west of the cabins' roof level
a.cyl(20, Y2 + 9, 64, 13, Y2 + 9, "dark_concrete"); a.cyl(20, Y2 + 9, 64, 13, Y2 + 9, YE, inner=11.8); a.cyl(20, Y2 + 9, 64, 8, Y2 + 9, "container_yellow", inner=7)
for k in (-3, 3): a.box(20 + k, Y2 + 9, 60, 20 + k, Y2 + 9, 68, "white_steel")
a.box(17, Y2 + 9, 64, 23, Y2 + 9, 64, "white_steel")
for x, z in ((24, 57), (24, 71), (30, 64)): a.box(x, Y2 + 1, z, x, Y2 + 8, z, RE)
a.line((18, Y2, 62), (10, Y2 + 8, 62), RE); a.line((18, Y2, 68), (10, Y2 + 8, 68), RE)
for k in range(9): a.box(33 + 8 - k, Y2 + 1 + k, 70, 33 + 8 - k, Y2 + 1 + k, 72, ST); a.box(33 + 8 - k, Y2 + 2 + k, 70, 33 + 8 - k, Y2 + 4 + k, 72, "air")
a.box(30, Y2 + 9, 70, 32, Y2 + 9, 72, PL)
# ---- crane, flare boom, tanks, containers, pipes, boats
a.cyl(92, Y2 + 1, 28, 3, Y2 + 12, YE); a.room(88, Y2 + 13, 24, 96, Y2 + 18, 32, YE, PL, YE); a.box(88, Y2 + 15, 26, 88, Y2 + 16, 30, "glass")
for s in (-1, 1): a.line((92 + s, Y2 + 18, 24), (84 + s, Y2 + 36, 0), YE, 0.6)
for k in range(0, 9): t = k / 8; a.line((91 - 8 * t, Y2 + 18 + 18 * t, 24 - 24 * t), (93 - 8 * t, Y2 + 18 + 18 * t, 24 - 24 * t), YE)
a.box(84, Y2 + 14, 1, 84, Y2 + 35, 1, ST); a.box(83, Y2 + 12, 0, 85, Y2 + 13, 2, "container_red")
for s, t in ((-1, 0), (1, 0), (0, 2)): a.line((106, Y2 + 1 + t, 66 + s), (129, Y2 + 17 + t, 66 + s * 0.4), "girder_steel", 0.6)
a.box(129, Y2 + 17, 65, 130, Y2 + 20, 67, "cinder"); a.box(130, Y2 + 21, 66, 130, Y2 + 21, 66, "torch")
for z in (62, 71): a.cyl(96, Y2 + 1, z, 4, Y2 + 10, "white_steel"); a.dome(96, Y2 + 11, z, 4, "white_steel", 2); a.cyl(96, Y2 + 7, z, 4.3, Y2 + 7, "container_red")
def box_(x, y, z, col, along="x", op=False):
    x1_, z1_ = (x + 9, z + 3) if along == "x" else (x + 3, z + 9)
    a.box(x, y, z, x1_, y + 3, z1_, col)
    if op: a.box(x + 1, y, z + 1, x1_ - (along != "x"), y + 2, z1_ - (along == "x"), "air")
box_(50, Y2 + 1, 82, "container_blue"); box_(50, Y2 + 5, 82, "container_red"); box_(62, Y2 + 1, 84, "container_green"); box_(76, Y2 + 1, 18, "container_yellow", "z"); box_(70, Y2 + 1, 18, "container_blue", "z"); box_(70, Y2 + 5, 19, "container_green", "z"); box_(50, Y2 + 1, 88, "container_red", "x", True)
for z in range(26, 86, 9): a.box(56, Y1 + 1, z, 56, Y1 + 2, z, ST); a.box(80, Y1 + 1, z, 80, Y1 + 2, z, ST)
a.box(56, Y1 + 3, 25, 57, Y1 + 4, 85, "dark_green_copper"); a.box(80, Y1 + 3, 25, 80, Y1 + 3, 85, YE); a.box(56, Y1 + 3, 55, dx, Y1 + 3, 55, "dark_green_copper"); a.cyl(40, Y1 + 1, 60, 4, Y2 - 2, "rusty_steel"); a.cyl(40, Y1 + 1, 72, 4, Y2 - 2, "rusty_steel"); a.room(68, Y1, 62, 78, Y2 - 1, 80, "white_steel", GR, ST); a.box(68, Y1 + 1, 70, 68, Y1 + 3, 71, "air"); a.box(72, Y1 + 1, 66, 74, Y1 + 3, 76, "rusty_steel"); a.box(70, Y1 + 5, 71, 70, Y1 + 5, 71, "lamp")
for z in (30, 40):                             # lifeboats, one davit is empty
    a.box(12, Y2 + 4, z, 18, Y2 + 4, z, YE); a.box(12, Y2 + 4, z + 6, 18, Y2 + 4, z + 6, YE)
    if z == 30: a.box(11, Y2, z - 1, 14, Y2 + 2, z + 7, "orange_wool"); a.box(12, Y2 + 3, z, 13, Y2 + 3, z + 6, "orange_wool")
# ---- a burnt corner, rust, weed on the legs, things on the bottom
burn = (slice(80, 108), slice(Y1, Y2 + 14), slice(40, 62))
a.holes(0.16, 6, 1, burn, (PL, ST, GR, YE)); a.swap([PL, ST], "cinder", 0.5, 8, 2, burn, rough=0.1)
a.swap([PL, ST, "girder_steel", GR], "rusty_steel", 0.3, 7, 3, rough=0.12); a.swap("white_steel", "rusty_steel", 0.1, 5, 4, rough=0.12); a.swap(RE, "rusty_steel", 0.2, 5, 5, rough=0.1)
a.swap([C, "rusty_steel"], "mossy_concrete", 0.4, 5, 6, (slice(None), slice(0, G - 1), slice(None)), rough=0.1); a.swap([C, "mossy_concrete"], "coral_block", 0.08, 4, 7, (slice(None), slice(0, G - 8), slice(None)), rough=0.05)
for k in range(16):
    x, z = int(r.integers(30, 100)), int(r.integers(26, 84)); a.box(x, 5 + k % 3, z, x + int(r.integers(1, 7)), 6 + k % 3, z + int(r.integers(1, 4)), r.choice(["rusty_steel", "container_red", ST]))
a.box(44, 6, 88, 47, 9, 97, "container_blue"); a.box(45, 6, 89, 46, 8, 97, "water")
p.chest(a, x0 + 2, y + 1, z1 - 2, "industrial", "vault"); p.chest(a, 76, Y1 + 1, 78, "industrial", "chest"); p.chest(a, 45, 6, 90, "undersea", "crate"); p.chest(a, 27, Y2 + 10, 66, "industrial", "crate")
for x, z in ((20, 18), (104, 18), (20, 92), (74, 92)): a.box(x, Y2 + 1, z, x, Y2 + 4, z, YE); a.box(x, Y2 + 5, z, x, Y2 + 5, z, "street_lantern")
p.pad(62, 30, y=68, flags="seabed")
