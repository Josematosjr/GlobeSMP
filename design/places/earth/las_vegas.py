"""Las Vegas: one street of palaces that each wanted to be somewhere else. A black pyramid, a ball of light, a lake that used to dance, a castle, a volcano,
a wheel, a needle with a ride on top, a wedding chapel and the yard where the signs went to die. The sand is taking the street back."""
from town import *
from city import Building, Ground, street_things

p = Place("earth_las_vegas", "Las Vegas", "earth", lat=36.11, lon=-115.17, shift=(0, 40), r=215, kind="city", loot="city", lights=60,
          text="The house always wins. Look around: the house is all that's left.")
W, D, H, S = 300, 372, 142, 12
a = p.piece("city", W, H, D, sit="fixed", y=108 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "vegas", edge=13)
X, Z, r = g.X, g.Z, rng("vegas")
BX = lambda z: 150 + 8 * np.sin((z - 30) / 60.0)
road = (np.abs(X - BX(Z)) < 8.5) | (np.abs(Z - 122) < 4) | (np.abs(Z - 236) < 4) | (np.abs(X - 40) < 3) & (Z > 60) & (Z < 320) | (np.abs(X - 262) < 3) & (Z > 40) & (Z < 330)
g.lay(g.town, "sand"); g.lay(noise2(W, D, 9, "vs") > 0.6, "coarse_dirt"); g.streets(road, "asphalt", 4, "pavement")
g.lay(np.abs(X - BX(Z)) < 1.3, "grass_block"); strip = np.abs(X - BX(Z)) < 8.5
g.lay(strip & (np.abs(np.abs(X - BX(Z)) - 5) < 0.5) & (Z.astype(int) % 6 < 3), "asphalt_line")
GLOW = ("lamp", "amber_lamp", "azure_lamp", "station_violet", "lumite_lamp")


def bulbs(x0, y0, z0, x1, y1, z1, block, share=0.7, seed=0):
    """A line or frame of light bulbs, some of them gone."""
    n = max(abs(x1 - x0), abs(y1 - y0), abs(z1 - z0), 1); s = rng("bulb", seed, x0, y0, z0)
    for k in range(n + 1):
        if k % 2 == 0: q = [round(u + (v - u) * k / n) for u, v in ((x0, x1), (y0, y1), (z0, z1))]; a.box(*q, *q, block if s.random() < share else "black_iron")


def face(axis, at, c, half, y0, y1, back, glow, seed):
    """A lit board: a frame of bulbs and a sunburst of coloured glass in it."""
    s = rng("face", seed)
    for u in range(-half, half + 1):
        for y in range(y0, y1 + 1):
            t = np.arctan2(y - (y0 + y1) / 2, u) * 6 / np.pi; e = abs(u) == half or y in (y0, y1); b = (glow if (u + y) % 2 and s.random() < 0.8 else "black_iron") if e else (back if int(np.floor(t)) % 2 else glow if np.hypot(u, y - (y0 + y1) / 2) < min(half, y1 - y0) * 0.32 else "black_iron")
            a.box(*((at, y, c + u, at, y, c + u) if axis == "x" else (c + u, y, at, c + u, y, at)), b)


def machines(x0, z0, x1, z1, y, seed):
    """Rows of slot machines, still asking for a coin."""
    s = rng("slot", seed)
    for x in range(x0, x1 + 1, 4):
        for z in range(z0, z1 + 1):
            if (z - z0) % 9 > 5 or s.random() < 0.25 or a.v[x, y, z] != 1: continue
            a.box(x, y, z, x, y, z, ("container_red", "container_blue", "gold_block", "purple_wool")[(x + z // 9) % 4]); a.box(x, y + 1, z, x, y + 1, z, GLOW[int(s.integers(0, 5))] if s.random() < 0.3 else "black_iron")


# ---- the pyramid of black glass, light still going up from its tip
px, pz, R = 82, 318, 34
for k in range(R + 1): w = R - k; a.walls(px - w, S + 1 + k, pz - w, px + w, S + 1 + k, pz + w, "tower_glass" if k % 6 else "black_iron", 2) if w > 1 else a.box(px - w, S + 1 + k, pz - w, px + w, S + 1 + k, pz + w, "lumite_lamp")
a.box(px - R + 2, S, pz - R + 2, px + R - 2, S, pz + R - 2, "polished_granite")
for f in range(1, 6): w = R - f * 5 - 1; a.box(px - w, S + f * 5, pz - w, px + w, S + f * 5, pz + w, "ochre_bricks") if w > 4 else None; q = w - 5; a.box(px - q, S + f * 5, pz - q, px + q, S + f * 5, pz + q, "air") if q > 2 else None; a.walls(px - q - 1, S + f * 5 + 1, pz - q - 1, px + q + 1, S + f * 5 + 1, pz + q + 1, "gold_block") if 2 < q else None
a.box(px + 26, S + 1, pz - 3, px + R + 2, S + 7, pz + 3, "ochre_bricks"); a.box(px + 24, S + 1, pz - 2, px + R + 2, S + 5, pz + 2, "air"); a.spiral(px - 20, pz - 20, S, S + 10, "ochre_bricks", 1, "gold_block", floors=(S + 5, S + 10)); a.box(px - 23, S + 1, pz - 18, px - 18, S + 4, pz - 18, "air")
a.box(px - 3, S + 1, pz - 3, px + 3, S + 2, pz + 3, "sandstone_bricks"); a.box(px, S + 3, pz, px, S + 16, pz, "gold_block"); a.box(px, S + 17, pz, px, S + 17, pz, "lamp"); machines(px - 24, pz + 8, px + 22, pz + 28, S + 1, 1); [a.box(px + u, S + 9, pz + v, px + u, S + 9, pz + v, "lamp") for u in (-18, 18) for v in (-18, 18)]
# the lion with a man's face, facing the street
sx = px + 46; a.box(sx - 10, S + 1, pz + 8, sx + 6, S + 6, pz + 16, "sandstone_bricks"); a.box(sx + 6, S + 1, pz + 8, sx + 14, S + 2, pz + 10, "sandstone_bricks"); a.box(sx + 6, S + 1, pz + 14, sx + 14, S + 2, pz + 16, "sandstone_bricks"); a.box(sx + 1, S + 7, pz + 9, sx + 6, S + 13, pz + 15, "sandstone_bricks"); a.box(sx, S + 9, pz + 8, sx + 4, S + 14, pz + 16, "gold_block"); [a.box(sx, S + 9, z, sx + 4, S + 14, z, "blue_wool") for z in (pz + 8, pz + 16)]; a.box(sx + 7, S + 10, pz + 10, sx + 7, S + 10, pz + 10, "black_iron"); a.box(sx + 7, S + 10, pz + 14, sx + 7, S + 10, pz + 14, "black_iron"); a.box(sx + 7, S + 7, pz + 12, sx + 7, S + 8, pz + 12, "gold_block")
g.take(px - R, pz - R, 2 * R + 26, 2 * R + 1, 2)

# ---- the ball
qx, qz, R = 222, 188, 27
xx, yy, zz = np.arange(W)[:, None, None] - qx, np.arange(H)[None, :, None] - (S + 19), np.arange(D)[None, None, :] - qz
d = np.sqrt(xx ** 2 + yy ** 2 + zz ** 2); up = yy > -18
lon_, lat_ = np.floor(np.arctan2(zz, xx) * 14 / np.pi), np.floor(yy / 4.0); ball = up & (d <= R) & (d > R - 1.5)
face_ = np.sin(lon_ * 0.8 + 0.4 * lat_) + np.sin(lat_ * 1.1 - lon_ * 0.35)
for lo, hi, b in ((-3, -1.0, "black_iron"), (-1.0, -0.2, "purple_glass"), (-0.2, 0.7, "station_violet"), (0.7, 1.4, "azure_lamp"), (1.4, 3, "orange_coral" if False else "amber_lamp")): a.v[ball & (face_ >= lo) & (face_ < hi)] = V(b)
a.v[up & (d <= R - 1.5)] = 1; dark = rng("dead").random(4096)[((lon_ * 31 + lat_ * 57).astype(int)) % 4096] < 0.3; a.v[ball & dark] = V("black_iron")
a.cyl(qx, S, qz, 24, S, "polished_slate"); a.box(qx - R - 1, S + 1, qz - 3, qx - 16, S + 6, qz + 3, "black_iron"); a.box(qx - R - 1, S + 1, qz - 2, qx - 15, S + 4, qz + 2, "air")
for k in range(9):
    for t in range(-70, 71, 2): u, v = round(qx + (8 + k * 1.6) * np.cos(np.radians(t))), round(qz + (8 + k * 1.6) * np.sin(np.radians(t))); a.box(u, S + 1, v, u, S + 1 + k, v, "red_wool" if t % 12 else "polished_slate")
a.box(qx - 11, S + 1, qz - 9, qx - 6, S + 2, qz + 9, "dark_beam"); a.box(qx - 11, S + 3, qz - 7, qx - 11, S + 3, qz - 7, "black_iron"); a.box(qx, S + 41, qz, qx, S + 42, qz, "lamp"); [a.box(qx - 9, S + 3, qz + k, qx - 9, S + 3, qz + k, "lamp") for k in (-8, 8)]
g.take(qx - R, qz - R, 2 * R + 1, 2 * R + 1, 2); g.take(162, 170, 34, 38); g.lay((X > 162) & (X < 197) & (np.abs(Z - qz) < 19) & ~g.road & ~g.walk, "polished_granite"); [a.box(x, S + 1, qz + s * 14, x, S + 1, qz + s * 14, "azure_lamp") for x in range(168, 192, 6) for s in (-1, 1)]

# ---- the lake that danced, and its curved hotel
lx, lz = 98, 182
lake = (np.hypot((X - lx) / 30.0, (Z - lz) / 34.0) < 1 + (noise2(W, D, 18, "lk") - 0.5) * 0.1) & (X < 134)
for y in range(S - 3, S + 1): a.v[:, y][lake] = V("water" if y < S else "air")
rim = lake & ~(np.roll(lake, 1, 0) & np.roll(lake, -1, 0) & np.roll(lake, 1, 1) & np.roll(lake, -1, 1)); a.v[:, S - 1][rim] = V("limestone_bricks"); g.lay((np.hypot((X - lx) / 34.0, (Z - lz) / 38.0) < 1) & ~lake & (X < 136), "polished_limestone")
for t in range(0, 360, 12): x, z = round(lx - 2 + 20 * np.cos(np.radians(t))), round(lz + 23 * np.sin(np.radians(t))); h = 0 if r.random() < 0.6 else int(r.integers(4, 15)); a.box(x, S - 1, z, x, S - 1, z, "azure_lamp" if h else "old_steel"); (a.box(x, S, z, x, S + h, z, "water") if h else None)
for t in range(100, 261, 1):               # the hotel stands round the back of the lake in a bow
    c, s = np.cos(np.radians(t)), np.sin(np.radians(t))
    for d0 in np.arange(44, 57, 0.7):
        x, z = round(lx + 12 + d0 * c), round(lz + d0 * 1.1 * s)
        if x < 4 or not g.town[x, z]: continue
        h = 54 if abs(t - 180) < 22 else 44; edge = d0 < 44.6 or d0 > 56
        a.v[x, S + 1:S + h, z] = V("plaster_cream"); a.box(x, S + h, z, x, S + h, z, "limestone")
        if edge and t % 4 < 2:
            for y in range(S + 4, S + h - 2, 4): a.box(x, y, z, x, y + 1, z, "office_window_lit" if rng("bw", t // 4, y).random() < 0.12 else "tower_glass")
        if edge and t % 4 >= 2 and t % 20 < 2: a.box(x, S + 1, z, x, S + h, z, "limestone")
hx = lx + 12 - 50; a.box(hx - 3, S + 1, lz - 16, hx + 3, S + 8, lz + 16, "air"); a.box(hx - 3, S, lz - 16, hx + 3, S, lz + 16, "polished_marble"); a.box(hx + 3, S + 1, lz - 3, hx + 9, S + 6, lz + 3, "air"); a.box(hx - 9, S + 1, lz - 1, hx - 3, S + 4, lz + 1, "air"); [a.box(hx + u, S + 8, z, hx + u, S + 8, z, ("purple_glass", "blue_glass", "yellow_glass", "red_glass", "lamp")[(z * 3 + u) % 5]) for u in range(-3, 4) for z in range(lz - 15, lz + 16)]; machines(hx - 2, lz - 15, hx + 2, lz - 5, S + 1, 4)
a.spiral(hx, lz + 12, S, S + 54, "polished_marble", 1, "gold_block", floors=(S + 54,)); a.box(hx - 2, S + 55, lz + 10, hx + 2, S + 58, lz + 14, "air"); a.walls(hx - 5, S + 55, lz - 16, hx + 5, S + 55, lz + 16, "limestone")
g.take(4, lz - 66, 132, 132, 0); g.taken[lx + 40:140, lz - 60:lz + 60] |= False

# ---- the castle hotel: too many towers, all the wrong colours
kx, kz = 214, 300
a.box(kx - 24, S + 1, kz - 18, kx + 24, S + 26, kz + 18, "plaster_white"); a.windows(kx - 24, S + 5, kz - 18, kx + 24, S + 24, kz + 18, "office_window", 1, 2, 2, 2, "office_window_lit", 0.08, 9); a.box(kx - 23, S + 1, kz - 17, kx + 23, S + 7, kz + 17, "air"); a.box(kx - 23, S, kz - 17, kx + 23, S, kz + 17, "red_wool")
for x in range(kx - 24, kx + 25, 3): [a.box(x, S + 27, z, x, S + 28, z, "plaster_white") for z in (kz - 18, kz + 18)]
for u, v, R_, h, col in ((-24, -18, 5, 40, "red_lacquer"), (-24, 18, 5, 36, "container_blue"), (24, -18, 5, 34, "container_yellow"), (24, 18, 5, 42, "red_lacquer"), (-24, 0, 4, 48, "container_blue"), (-10, -18, 4, 34, "container_yellow"), (10, -18, 4, 38, "container_blue"), (0, 10, 6, 52, "red_lacquer")): a.cyl(kx + u, S + 1, kz + v, R_, S + h, "plaster_white"); a.cyl(kx + u, S + h - 1, kz + v, R_ + 1, S + h, "limestone"); a.cone(kx + u, S + h + 1, kz + v, R_ + 0.8, S + h + 3 + R_ * 2, col); a.box(kx + u, S + h + 3 + R_ * 2, kz + v, kx + u, S + h + 6 + R_ * 2, kz + v, "gold_block"); [a.box(round(kx + u + q[0] * R_), S + y, round(kz + v + q[1] * R_), round(kx + u + q[0] * R_), S + y + 2, round(kz + v + q[1] * R_), "office_window") for q in ((1, 0), (-1, 0), (0, 1), (0, -1)) for y in range(8, h - 4, 7)]
a.box(kx - 23, S + 1, kz - 17, kx + 23, S + 7, kz + 17, "air"); [a.cyl(kx + u, S + 1, kz + v, 1.2, S + 7, "polished_granite") for u in (-14, 0, 14) for v in (-9, 9)]; a.box(kx - 30, S + 1, kz + 6 - 13, kx - 20, S + 6, kz + 8 - 12, "air"); a.box(kx - 32, S, kz - 9, kx - 24, S, kz - 3, "red_wool"); machines(kx - 18, kz - 15, kx + 18, kz + 14, S + 1, 6); [a.box(kx + u, S + 7, kz + v, kx + u, S + 7, kz + v, "lamp") for u in (-18, -7, 7, 18) for v in (-13, 0, 13)]
a.spiral(kx, kz + 10, S, S + 52, "polished_granite", 1, "gold_block", floors=(S + 52,)) if False else None
g.take(kx - 32, kz - 24, 64, 50, 2)

# ---- the mountain that went off every hour, in front of a gold slab
vx, vz = 116, 90
hot = np.clip(1 - np.hypot(X - vx, Z - vz) / 15.0, 0, 1) ** 0.8 * 17 + (noise2(W, D, 6, "vo") - 0.5) * 4; hot[np.hypot(X - vx, Z - vz) > 14.5] = 0
for x in range(vx - 15, vx + 16):
    for z in range(vz - 15, vz + 16):
        if hot[x, z] > 0.6 and g.town[x, z]: a.box(x, S + 1, z, x, S + int(hot[x, z]), z, "basalt" if (x + z) % 5 else "cinder")
a.cyl(vx, S + 11, vz, 3, S + 19, "air"); a.cyl(vx, S + 11, vz, 2.6, S + 11, "magma_rock"); a.box(vx, S + 1, vz, vx, S + 10, vz, "magma_rock")
for s in (-0.6, 0.5, 2.2): [a.box(round(vx + k * np.cos(s)), S + max(1, int(hot[round(vx + k * np.cos(s)), round(vz + k * np.sin(s))])), round(vz + k * np.sin(s)), round(vx + k * np.cos(s)), S + max(1, int(hot[round(vx + k * np.cos(s)), round(vz + k * np.sin(s))])), round(vz + k * np.sin(s)), "lava_crust") for k in range(3, 14)]
g.take(vx - 15, vz - 15, 30, 30)
for k in range(3):                 # three gold wings
    t = np.radians(150 + k * 60 + 30 * 0); 
    for q in np.arange(4, 34, 0.5):
        for o in np.arange(-5, 5.1, 0.7): x, z = round(74 + q * np.cos(t) - o * np.sin(t)), round(88 + q * np.sin(t) + o * np.cos(t)); (a.box(x, S + 1, z, x, S + 60, z, "gold_block" if (abs(o) < 4.6 and q < 33) else "tower_glass") if 3 < x < W - 3 and 3 < z < D - 3 and g.town[x, z] else None)
w = np.zeros((W, D), bool); w[30:112, 46:126] = True; gold = w & (a.v[:, S + 20] == V("gold_block")) | w & (a.v[:, S + 20] == V("tower_glass"))
for y in range(S + 1, S + 61): a.v[:, y][gold & ((y - S) % 4 == 0)] = V("gold_block"); a.v[:, y][gold & ((y - S) % 4 != 0) & ((X + Z).astype(int) % 7 < 5)] = V("tower_glass"); a.v[:, y][gold & ((y - S) % 4 != 0) & ((X + Z).astype(int) % 7 >= 5)] = V("yellow_wool")
a.v[:, S + 61][gold] = V("polished_limestone"); g.taken |= np.roll(gold, 2, 0) | np.roll(gold, -2, 0) | np.roll(gold, 2, 1) | np.roll(gold, -2, 1)

# ---- the needle: a stair, a round house in the sky, a ride that hangs over the edge
nx, nz, NH = 206, 64, 92
for k in range(3): t = np.radians(90 + k * 120); [a.line((round(nx + 13 * np.cos(t)), S + 1, round(nz + 13 * np.sin(t))), (round(nx + 4 * np.cos(t)), S + 54, round(nz + 4 * np.sin(t))), "white_steel", 1.5)]
a.cyl(nx, S + 1, nz, 5, S + NH, "white_steel", inner=3); a.cyl(nx, S + 1, nz, 3.4, S + NH + 1, "air"); a.cone(nx, S + NH - 8, nz, 6, S + NH - 1, "white_steel", 13)
a.cyl(nx, S + NH, nz, 14, S + NH, "metal_panel"); a.cyl(nx, S + NH + 1, nz, 14, S + NH + 5, "tower_glass", inner=13); a.cyl(nx, S + NH + 6, nz, 14.6, S + NH + 6, "container_red"); a.cyl(nx, S + NH + 7, nz, 11, S + NH + 7, "metal_panel"); a.cyl(nx, S + NH + 1, nz, 14.4, S + NH + 1, "white_steel", inner=13)
a.box(nx, S + NH + 8, nz, nx, S + NH + 28, nz, "girder_red"); a.box(nx - 1, S + NH + 8, nz - 1, nx + 1, S + NH + 16, nz + 1, "girder_red"); a.box(nx, S + NH + 29, nz, nx, S + NH + 29, nz, "lamp"); [a.box(nx + s * 9, S + NH + 5, nz, nx + s * 9, S + NH + 5, nz, "lamp") for s in (-1, 1)]
a.box(nx - 24, S + NH + 6, nz - 1, nx - 12, S + NH + 6, nz + 1, "girder_red"); a.box(nx - 24, S + NH + 7, nz - 1, nx - 20, S + NH + 8, nz + 1, "container_blue"); a.box(nx - 23, S + NH + 8, nz, nx - 21, S + NH + 8, nz, "air")
a.spiral(nx, nz, S, S + NH, "metal_grate", 2, "girder_steel", floors=(S + NH,)); a.box(nx - 1, S + 1, nz + 3, nx + 1, S + 4, nz + 6, "air")
a.room(nx - 16, S, nz + 14, nx + 16, S + 9, nz + 30, "container_red", "polished_granite", "dark_concrete"); a.box(nx - 2, S + 1, nz + 14, nx + 2, S + 4, nz + 14, "air"); a.box(nx - 16, S + 1, nz + 20, nx - 16, S + 5, nz + 24, "air"); machines(nx - 12, nz + 17, nx + 12, nz + 28, S + 1, 8); a.box(nx, S + 8, nz + 22, nx, S + 8, nz + 22, "lamp"); face("x", nx - 17, nz + 22, 7, S + 7, S + 17, "red_glass", "amber_lamp", 3)
g.take(nx - 18, nz - 16, 36, 48, 2)

# ---- the wheel
ux, uz, UR = 224, 242 + 6, 20
g.take(ux - 6, uz - 6, 13, 13)
def wheel(cx, cz, R):
    cy = S + R + 5
    for t in np.arange(0, 360, 1.2): c, s = np.cos(np.radians(t)), np.sin(np.radians(t)); a.box(round(cx + R * c), round(cy + R * s), cz - 1, round(cx + R * c), round(cy + R * s), cz + 1, "white_steel")
    for t in range(0, 360, 30):
        c, s = np.cos(np.radians(t)), np.sin(np.radians(t)); a.line((cx, cy, cz), (round(cx + R * c), round(cy + R * s), cz), "white_steel"); gx, gy = round(cx + (R + 2) * c), round(cy + (R + 2) * s); (a.box(gx - 1, gy - 1, cz - 1, gx + 1, gy + 1, cz + 1, GLOW[(t // 30) % 4] if t % 90 else "tower_glass") if t != 60 else None)
    a.box(cx - 1, cy - 1, cz - 3, cx + 1, cy + 1, cz + 3, "azure_lamp"); [a.line((cx + s * 11, S + 1, cz + e * 4), (cx, cy, cz + e * 3), "old_steel", 0.8) for s in (-1, 1) for e in (-1, 1)]
def room_for(x, z, w, d): return not g.taken[x:x + w, z:z + d].any()
wx_, wz_ = 192, 252
wheel(wx_, wz_, 19); g.take(wx_ - 22, wz_ - 5, 45, 11)

# ---- the yard where the signs were put
yx, yz = 236, 104
a.walls(yx - 24, S + 1, yz - 12, yx + 20, S + 3, yz + 12, "rusty_steel"); a.box(yx - 24, S + 1, yz - 2, yx - 24, S + 3, yz + 2, "air"); g.lay((np.abs(X - yx + 2) < 22) & (np.abs(Z - yz) < 12), "gravel")
for k, (u, v, ax) in enumerate(((-15, -7, "z"), (-4, -8, "z"), (9, -6, "z"), (-12, 8, "z"), (1, 8, "z"), (13, 5, "x"))): face(ax, yz + v if ax == "z" else yx + u, yx + u if ax == "z" else yz + v, 4 + k % 2, S + 1, S + 7 + k % 3 * 2, ("red_glass", "blue_glass", "yellow_glass", "green_glass", "purple_glass", "red_glass")[k], GLOW[k % 4], k)
for k in range(6): a.box(yx - 1 + k, S + 1 + abs(k - 2), yz, yx - 1 + k, S + 1 + abs(k - 2), yz, "container_red")
g.take(yx - 26, yz - 14, 50, 29)

# ---- the chapel, open all night
hx2, hz2 = 176, 352
def chapel(x, z): a.room(x, S, z, x + 9, S + 6, z + 13, "plaster_white", "spruce_planks", "roof_slate"); a.gable(x, S + 7, z, x + 9, z + 13, "plaster_rose", "plaster_white", "z", 1, 1); a.box(x + 4, S + 1, z, x + 5, S + 3, z, "air"); a.box(x + 3, S + 5, z, x + 6, S + 6, z, "red_glass"); [a.box(x + q, S + 1, zz, x + q + 1, S + 1, zz, "plaster_white") for q in (2, 6) for zz in range(z + 3, z + 10, 2)]; a.box(x + 4, S + 1, z + 12, x + 5, S + 1, z + 12, "pink_wool"); a.box(x + 1, S + 4, z + 12, x + 1, S + 4, z + 12, "lantern"); a.box(x + 3, S + 12, z + 1, x + 6, S + 16, z + 4, "plaster_white"); a.hip(x + 3, S + 17, z + 1, x + 6, z + 4, "plaster_rose", 0, 3); a.box(x - 3, S + 1, z - 3, x - 3, S + 10, z - 3, "white_steel"); [a.box(x - 5 + u, S + 11 + v, z - 3, x - 5 + u, S + 11 + v, z - 3, "red_glass" if (u + v) % 2 else "lamp") for u, v in ((0, 2), (1, 1), (2, 0), (3, 1), (4, 2), (3, 3), (1, 3), (2, 2), (1, 2), (3, 2), (2, 1))]
cells = [(x, z) for x in range(166, 250) for z in range(20, 340) if room_for(x - 6, z - 5, 18, 22) and road[x - 6:x + 12, max(0, z - 12):z].any()]
ch = cells[len(cells) // 2] if cells else (176, 40)
chapel(*ch); g.take(ch[0] - 6, ch[1] - 5, 18, 21)

# ---- the big sign at the end of the street
bz = 346; bx = round(float(BX(bz)))
for s in (-6, 6): a.box(bx + s, S + 1, bz, bx + s, S + 9, bz, "white_steel")
for u in range(-10, 11):
    for y in range(10, 23): d2 = abs(u) / 10 + abs(y - 16) / 7; (a.box(bx + u, S + y, bz, bx + u, S + y, bz, ("amber_lamp" if (u + y) % 2 and r.random() < 0.75 else "gold_block") if d2 > 1.02 else ("container_red" if y == 19 and abs(u) < 5 else "container_blue" if y in (14, 16) and abs(u) < 6 and u % 3 else "plaster_white")) if d2 < 1.22 else None)
a.line((bx, S + 24, bz), (bx, S + 29, bz), "container_red"); [a.line((bx, S + 27, bz), (bx + u, S + 27 + v, bz), "lamp") for u, v in ((3, 2), (-3, 2), (3, -2), (-3, -2))]

# ---- smaller hotels, motels, and what the wind brought
def hotel(x, z, w, d, f, k):
    s = rng("vh", k); st = ("slab", "glass", "slab", "deco")[int(s.integers(0, 4))]; b = Building(p, w, d, int(s.integers(4, 13)), st, k, 1, float(s.choice([0.1, 0.25, 0.4])), 0.05); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "polished_granite"); q2 = a.v[max(0, x - 3):x + w + 3, S + 1:S + 90, max(0, z - 3):z + d + 3]; q2[np.isin(q2, [V(n) for n in ("oak_leaves", "oak_log", "hanging_vines", "vines", "tall_grass", "fern", "moss_block")])] = 1; q2[np.isin(q2, [V(n) for n in ("ivy_block", "mossy_concrete", "mossy_stone")])] = V("old_concrete"); q2[q2 == V("old_concrete")] = V(("plaster_rose", "plaster_cream", "plaster_blue", "plaster_ochre", "plaster_white", "old_concrete")[int(s.integers(0, 6))])
    h = int(s.integers(9, 22)); near = {"w": (x - 1, z + d // 2, "x"), "e": (x + w, z + d // 2, "x"), "n": (x + w // 2, z - 1, "z"), "s": (x + w // 2, z + d, "z")}[f]
    if s.random() < 0.8: face(near[2], near[0] if near[2] == "x" else near[1], near[1] if near[2] == "x" else near[0], 4, S + 7, S + 7 + min(h, b.top - 10 if b.top > 17 else 7), ("red_glass", "blue_glass", "yellow_glass", "purple_glass")[k % 4], GLOW[int(s.integers(0, 4))], 50 + k)
print("   ", g.lots(5000, 26, (15, 28), (14, 24), hotel), "hotels")
def motel(x, z, w, d, f, k): col = ("plaster_rose", "plaster_blue", "plaster_cream", "container_yellow")[k % 4]; a.room(x, S, z, x + w - 1, S + 4, z + d - 1, col, "oak_planks", "container_red"); [a.box(x + u, S + 1, z + d - 1, x + u, S + 2, z + d - 1, "air") for u in range(2, w - 1, 5)]; [a.box(x + u + 2, S + 2, z + d - 1, x + u + 2, S + 2, z + d - 1, "cottage_window") for u in range(2, w - 3, 5)]; a.box(x - 1, S + 5, z - 1, x + w, S + 5, z + d, "plaster_white"); [a.box(x + u, S + 1, z + 1, x + u + 1, S + 1, z + 2, "wool") for u in range(1, w - 2, 5)]
print("   ", g.lots(3000, 14, (12, 24), (7, 9), motel), "motels")
for k in range(130):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 40, z - 2:z + 3] > 1).any() or a.v[x, S, z] not in (V("sand"), V("coarse_dirt"), V("pavement"), V("grass_block")): continue
    if k % 3 == 2 and a.v[x, S, z] == V("sand"): a.box(x, S + 1, z, x, S + int(r.integers(2, 5)), z, "cactus")
    else: a.palm(x, S + 1, z, int(r.integers(8, 14)), k)
for z in range(24, D - 24, 13): x = round(float(BX(z))); a.palm(x, S + 1, z, 10 + z % 4, z) if g.town[x, z] and a.v[x, S + 1, z] < 2 and abs(z - 122) > 6 and abs(z - 236) > 6 else None
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1)
street_things(a, S, g.road & sky, g.walk & sky, 5, 46, 40, 0)
dunes = (noise2(W, D, 22, "du") > 0.62) & sky & g.town & ~lake & ~g.taken | (noise2(W, D, 12, "dv") > 0.68) & sky & (g.road | g.walk)
g.lay(dunes, "sand"); a.v[:, S + 1][dunes & (noise2(W, D, 12, "dv") > 0.76) & (a.v[:, S + 1] < 2)] = V("sand")
a.swap("pavement", "sand", 0.12, 6, 4)
a.spiral(nx, nz, S, S + NH, "metal_grate", 2, "girder_steel", floors=(S + NH,)); a.spiral(hx, lz + 12, S, S + 54, "polished_marble", 1, "gold_block", floors=(S + 54,)); a.spiral(px - 20, pz - 20, S, S + 10, "ochre_bricks", 1, "gold_block", floors=(S + 5, S + 10))

p.chest(a, nx + 9, S + NH + 1, nz + 4, "city", "vault"); p.chest(a, px - 22, S + 11, pz - 9, "ancient", "chest"); p.chest(a, qx - 7, S + 3, qz + 5, "city", "chest"); p.chest(a, hx, S + 55, lz + 4, "city", "chest"); p.chest(a, kx + 20, S + 1, kz + 15, "city", "crate"); p.chest(a, yx + 17, S + 1, yz + 10, "industrial", "crate")
p.pad(145, 45, y=108, at=(0, -45)); p.pad(145, 45, y=108, at=(0, 45))
