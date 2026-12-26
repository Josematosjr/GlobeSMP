"""A great dam across a canyon. The lake behind it is gone; four intake towers stand dry, and the turbines below still have their keys in."""
from kit import *

p = Place("earth_canyon_dam", "Dry Canyon Dam", "earth", lat=36.016, lon=-114.737, shift=(20, 0), r=120, kind="industrial", wild=True,
          text="Somebody opened every gate at once and walked home across the top.")
W, D, H, Y0 = 190, 190, 104, 90
a = p.piece("dam", W, H, D, sit="fixed", y=Y0)
a.either = True
V = p.num
r = rng("dam")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_ = noise2(W, D, 24, "d1"), noise2(W, D, 7, "d2")
C, DC, ST, GR, YE = "old_concrete", "dark_concrete", "old_steel", "metal_grate", "container_yellow"
cx, cz = 97, 95                               # piece middle; the canyon floor is at x 87 to 92
TOP = 150 - Y0
bow = 15 * (1 - ((X[:, 0] - 90) / 64) ** 2)   # the wall leans against the water that was there
def down(x, y): return cz + bow[x] - 4 - (TOP - y) * 0.36
def up(x, y): return cz + bow[x] + 4 + (TOP - y) * 0.08
for x in range(42, 162):
    for y in range(4, TOP + 1):
        a.box(x, y, int(round(down(x, y))), x, y, int(round(up(x, y))), C)
    if x % 9 == 0:                            # ribs down the dry side
        for y in range(10, TOP - 3): z = int(round(down(x, y))) - 1; a.box(x, y, z, x, y, z, DC)
    for y in range(20, TOP - 6, 12): z = int(round(down(x, y))); a.box(x, y, z, x, y, z, DC)
for x in range(20, 176):                      # the road along the top, on into the rock on both sides
    zc = int(round(cz + bow[np.clip(x, 42, 161)])); a.box(x, TOP, zc - 4, x, TOP, zc + 4, "asphalt"); a.box(x, TOP + 1, zc - 4, x, TOP + (7 if 42 <= x else 6), zc + 4, "air")
    for q in (-5, 5): a.box(x, TOP, zc + q, x, TOP + 1 + (x % 6 == 0), zc + q, C)
    for q in (-4, 4): a.box(x, TOP, zc + q, x, TOP, zc + q, "pavement")
    if x % 5 < 3: a.box(x, TOP, zc, x, TOP, zc, "asphalt_line")
    if x % 18 == 6: a.lamp(x, TOP + 1, zc + 4, 4)
zw = int(round(cz + bow[42]))                 # west: a tunnel with a fallen end
a.box(20, TOP + 7, zw - 5, 62, TOP + 8, zw + 5, C); a.box(20, TOP + 1, zw - 5, 58, TOP + 6, zw - 5, C); a.box(20, TOP + 1, zw + 5, 58, TOP + 6, zw + 5, C); a.box(58, TOP + 1, zw - 7, 62, TOP + 10, zw + 7, C); a.box(56, TOP + 1, zw - 4, 64, TOP + 6, zw + 4, "air")
for x in range(26, 58, 8): a.box(x, TOP + 6, zw, x, TOP + 6, zw, "lamp")
a.rubble(["cobblestone", C, "stone"], 0.8, TOP + 1, 3, (20, zw - 4, 27, zw + 4), 6)
# ---- towers on the crest; the second one holds the stair down
for i, x in enumerate((78, 98, 120)):
    zc = int(round(cz + bow[x])); z = zc - 8
    a.box(x - 4, TOP - 26, z - 4, x + 4, TOP + 11, z + 3, C); a.box(x - 3, TOP + 12, z - 3, x + 3, TOP + 13, z + 2, C); a.box(x - 2, TOP + 14, z - 2, x + 2, TOP + 14, z + 1, "verdigris")
    for q in (-3, 0, 3): a.box(x + q, TOP - 24, z - 5, x + q, TOP + 10, z - 5, DC)
    a.box(x - 3, TOP + 1, z - 3, x + 3, TOP + 9, z + 2, "air"); a.box(x - 3, TOP, z - 3, x + 3, TOP, z + 2, "polished_granite"); a.box(x - 1, TOP + 1, z + 3, x + 1, TOP + 4, z + 4, "air"); a.box(x - 1, TOP + 7, z + 2, x - 1, TOP + 7, z + 2, "lamp")
    a.box(x, TOP + 6, z - 4, x, TOP + 8, z - 4, "glass")
sx, sz = 98, int(round(cz + bow[98])) - 9
GF = 100 - Y0                                 # floor of the lower gallery and the turbine hall
a.cyl(sx, GF - 1, sz, 3.4, TOP - 1, C); a.cyl(sx, GF, sz, 2.5, TOP, "air"); a.spiral(sx, sz, GF, TOP, ST, 1, "girder_steel", floors=(GF + 25,)); a.box(sx - 2, TOP, sz + 2, sx + 2, TOP, sz + 3, "polished_granite")
for y in range(GF + 6, TOP, 9): a.box(sx + 2, y, sz + 2, sx + 2, y, sz + 2, "lantern")
yy = GF + 25; a.box(60, yy + 1, sz, 134, yy + 3, sz + 1, "air"); a.box(60, yy, sz, 134, yy, sz + 1, GR); a.box(sx - 2, yy + 1, sz, sx + 2, yy + 3, sz + 1, "air")
for x in range(64, 134, 10): a.box(x, yy + 3, sz + 1, x, yy + 3, sz + 1, "lantern")
a.spiral(sx, sz, GF, TOP, ST, 1, "girder_steel", floors=(yy,))
# ---- turbine hall at the foot, water basin before it
x0, x1, z0, z1 = 72, 116, 48, 78
a.box(x0, 5, z0, x1, GF, z1, C); a.box(x0, GF, z0, x1, GF + 17, z1, C); a.box(x0 + 2, GF + 1, z0 + 2, x1 - 2, GF + 14, z1 - 2, "air"); a.box(x0 + 1, GF, z0 + 1, x1 - 1, GF, z1 - 1, "polished_granite"); a.box(x0 - 1, GF + 17, z0 - 1, x1 + 1, GF + 17, z1 + 1, DC)
a.box(x0 - 2, GF + 1, z0 - 12, x1 + 2, GF + 30, z0 - 1, "air")
for x in range(x0 + 4, x1 - 2, 5): a.box(x, GF + 4, z0, x + 2, GF + 12, z0 + 1, "glass"); a.box(x + 3, GF + 1, z0 - 1, x + 3, GF + 16, z0 - 1, DC)
a.box(sx - 1, GF + 1, z1 - 2, sx + 1, GF + 4, sz - 2, "air"); a.box(sx - 1, GF, z1 - 2, sx + 1, GF, sz, "polished_granite"); a.box(sx - 2, GF + 5, z1 + 1, sx + 2, GF + 5, sz - 3, C)
for i, x in enumerate((79, 89, 107)):         # generators, a fourth one opened up
    a.cyl(x, GF + 1, 62, 4, GF + 3, "red_lacquer"); a.cyl(x, GF + 4, 62, 3, GF + 5, "container_red"); a.cyl(x, GF + 6, 62, 1.2, GF + 7, ST); a.box(x, GF + 8, 62, x, GF + 8, 62, "lamp" if i != 1 else ST)
a.cyl(98, GF, 62, 4, GF, ST); a.cyl(98, 6, 62, 3, GF, "air"); a.cyl(98, 5, 62, 3.5, 5, ST); a.spiral(98, 62, 5, GF, ST, 1, "girder_steel"); a.box(107, GF + 1, 69, 110, GF + 2, 72, "container_red")
for z in (z0 + 5, z1 - 5): a.box(x0 + 2, GF + 12, z, x1 - 2, GF + 12, z, YE)
a.box(84, GF + 12, z0 + 5, 86, GF + 13, z1 - 5, YE); a.box(85, GF + 7, 62, 85, GF + 11, 62, ST)
a.room(x0 + 2, GF + 7, z1 - 9, x0 + 16, GF + 12, z1 - 2, "white_steel", "oak_planks", "white_steel"); a.box(x0 + 3, GF + 9, z1 - 9, x0 + 15, GF + 10, z1 - 9, "glass"); a.flight(x0 + 23, GF, z1 - 4, -1, 0, 8, ST, 1); a.box(x0 + 16, GF + 8, z1 - 5, x0 + 16, GF + 10, z1 - 3, "air")
for k in range(3, 13, 3): a.box(x0 + k, GF + 8, z1 - 8, x0 + k + 1, GF + 8, z1 - 8, "metal_panel")
a.box(x0 + 9, GF + 11, z1 - 5, x0 + 9, GF + 11, z1 - 5, "lamp")
a.box(x0 + 20, GF + 1, z0, x0 + 24, GF + 5, z0 + 1, "air")
bas = ((X - 96) / 24) ** 2 + ((Z - 26) / 19) ** 2 + (n2_ - 0.5) * 0.3 < 1
for y in range(4, 8): a.v[:, y][bas] = V("water") if y > 4 else V("gravel")
for y in range(8, 40): a.v[:, y][bas] = 1
ring = (((X - 96) / 24) ** 2 + ((Z - 26) / 19) ** 2 + (n2_ - 0.5) * 0.3 < 1.35) & ~bas
a.v[:, 7][ring] = V("gravel")
for y in range(8, 36): a.v[:, y][ring] = 1
a.box(x0 - 1, GF, z0 - 5, x1 + 1, GF, z0 - 1, C); a.box(x0 - 1, 5, z0 - 5, x1 + 1, GF - 1, z0 - 1, C)
a.box(90, 7, z0 - 9, 100, 7, z0 - 6, C); a.box(90, 8, z0 - 8, 100, 8, z0 - 6, C); a.box(90, 9, z0 - 7, 100, 9, z0 - 6, C)
for x in (76, 112): a.box(x - 2, GF + 1, z0 - 4, x + 2, GF + 4, z0 - 3, ST)
# ---- intake towers on the dry side, footbridges to the crest
for i, x in enumerate((76, 106)):
    zc = int(round(cz + bow[x])); z = zc + 22
    a.cyl(x, 4, z, 6, TOP + 2, C, inner=0); a.cyl(x, 12, z, 4.6, TOP + 1, "air"); a.cyl(x, TOP, z, 4.6, TOP, GR)
    for k in range(8):
        an = k * math.pi / 4 + 0.39; u, w = round(x + math.cos(an) * 6.4), round(z + math.sin(an) * 6.4); a.box(u, 6, w, u, TOP + 2, w, DC)
        an += 0.39; u, w = round(x + math.cos(an) * 5.5), round(z + math.sin(an) * 5.5); a.box(u, 16, w, u, TOP - 6, w, "rusty_steel" if k % 2 else "metal_grate")
    a.cyl(x, TOP + 3, z, 6.6, TOP + 3, C); a.cyl(x, TOP + 1, z, 4.6, TOP + 6, "air"); a.cyl(x, TOP + 1, z, 5.6, TOP + 6, C, inner=4.6); a.cyl(x, TOP + 7, z, 6.6, TOP + 7, "verdigris"); a.cyl(x, TOP + 8, z, 4, TOP + 8, "verdigris")
    a.box(x - 1, TOP, zc + 5, x + 1, TOP, z - 4, C); a.box(x - 1, TOP + 1, zc + 5, x + 1, TOP + 3, z - 4, "air"); a.box(x, TOP + 5, z + 3, x, TOP + 5, z + 3, "lamp")
    for q in (-2, 2): a.box(x + q, TOP, zc + 6, x + q, TOP + 1, z - 6, "girder_steel")
# ---- boats that the lake left behind, a white line where the water stood
for bx, bz, k in ((88, 150, 0), (74, 168, 1), (97, 137, 2)):
    y = 9; a.box(bx - 3, y, bz - 6, bx + 3, y + 5, bz + 7, "air")
    for q in range(13): w = min(2, q // 2 + (k == 0)) if q < 10 else 2; a.box(bx - w, y + (k == 1 and q > 6), bz - 6 + q, bx + w, y + 1, bz - 6 + q, ("white_steel", "oak_planks", "container_blue")[k]); a.box(bx - w + 1, y + 1, bz - 6 + q, bx + w - 1, y + 1, bz - 6 + q, "air") if w > 1 else None
    if k != 1: a.box(bx - 1, y + 1, bz, bx + 1, y + 3, bz + 3, "white_steel"); a.box(bx - 1, y + 2, bz, bx + 1, y + 2, bz, "glass")
# ---- power lines on the rim, a kiosk at the eastern end
for x, z in ((152, 78), (160, 58)):
    for u in (-2, 2):
        for w in (-2, 2): a.line((x + u, TOP - 2, z + w), (x, TOP + 24, z), "girder_steel", 0.5)
    for y, s in ((TOP + 14, 6), (TOP + 19, 5), (TOP + 24, 3)): a.box(x - s, y, z, x + s, y, z, "girder_steel"); a.box(x - s, y - 1, z, x - s, y - 1, z, "glass"); a.box(x + s, y - 1, z, x + s, y - 1, z, "glass")
ze = int(round(cz + bow[161])); a.box(158, TOP, ze - 5, 180, TOP, ze + 18, "pavement"); a.box(158, TOP + 1, ze - 4, 182, TOP + 9, ze + 18, "air"); a.box(158, 40, ze - 5, 180, TOP - 1, ze + 18, "orange_claystone")
a.room(164, TOP, ze + 8, 176, TOP + 5, ze + 16, "plaster_cream", "oak_planks", "roof_tile_red"); a.box(168, TOP + 1, ze + 8, 169, TOP + 3, ze + 8, "air"); a.box(171, TOP + 2, ze + 8, 174, TOP + 3, ze + 8, "glass"); a.box(165, TOP + 1, ze + 13, 172, TOP + 1, ze + 13, "oak_planks"); a.car(160, TOP + 1, ze + 1, "x", "container_red", 1)
a.swap(C, "mossy_concrete", 0.06, 8, 1, rough=0.08); a.swap(C, DC, 0.08, 9, 2, rough=0.05); a.swap(ST, "rusty_steel", 0.3, 5, 3, rough=0.1)
p.chest(a, x0 + 4, GF + 8, z1 - 4, "industrial", "vault"); p.chest(a, x1 - 4, GF + 1, z1 - 4, "industrial", "chest"); p.chest(a, 106, TOP + 1, int(round(cz + bow[106])) + 25, "ruin_common", "crate"); p.chest(a, 174, TOP + 1, ze + 15, "settlement", "crate")
