"""Desert airport: a terminal, a tower, a hangar, one runway, and behind them the rows of aircraft that were flown here to be forgotten."""
from kit import *
from craft import jet

p = Place("earth_desert_airfield", "The Boneyard", "earth", lat=32.17, lon=-110.85, shift=(-125, -112), r=160, kind="industrial",
          text="They came here for the dry air. It keeps the metal, and it keeps the quiet.")
W, D, H, G = 304, 130, 48, 4
a = p.piece("airfield", W, H, D, sit="ground", y=-G, base="dirt")
a.either = True
V = p.num
r = rng("boneyard")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_, n3 = noise2(W, D, 26, "b1"), noise2(W, D, 8, "b2"), noise2(W, D, 3, "b3")
F = G + 1
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 14 + (n2_ - 0.5) * 6
yard = edge > 3
a.v[:, G][yard] = np.where(n2_ > 0.62, V("sand"), np.where(n1 > 0.6, V("steppe_grass"), V("coarse_dirt")))[yard]
# ---- runway, taxiway and apron
run = (Z > 105) & (Z < 122) & (X > 6) & (X < W - 7); tax = (Z > 84) & (Z < 97) & (X > 30) & (X < 282); link = ((np.abs(X - 52) < 5) | (np.abs(X - 262) < 5)) & (Z > 90) & (Z < 110)
apron = (X > 96) & (X < 258) & (Z > 66) & (Z < 90)
a.v[:, G][run | tax | link] = V("asphalt"); a.v[:, G][apron] = V("old_concrete")
a.v[:, G][run & (np.abs(Z - 113.5) < 0.8) & (X % 14 < 8)] = V("asphalt_line"); a.v[:, G][run & (Z % 2 == 0) & ((np.abs(X - 14) < 5) | (np.abs(X - 290) < 5))] = V("asphalt_line")
a.v[:, G][tax & (Z == 90)] = V("container_yellow")
drift = (n3 * 0.4 + n2_ * 0.6 > 0.66) & (run | tax | link | apron); a.v[:, G][drift] = V("sand")
for x in range(10, W - 9, 16):
    for z in (104, 123): a.box(x, F, z, x, F, z, "lantern" if r.random() < 0.3 else "black_iron")


# ---- aircraft
LIV = [("white_steel", "container_blue"), ("white_steel", "container_red"), ("white_steel", "container_green"), ("white_steel", "orange_wool"), ("old_steel", "container_yellow"), ("plaster_cream", "purple_wool"), ("white_steel", "black_iron")]
def park(size, x, z, turn=0, **k):
    col, st = LIV[int(r.integers(0, len(LIV)))] if "liv" not in k else k.pop("liv")
    q = jet(p, size, col, st, **k); vv = q.v
    a.paste(vv, x, F, z, turn)


# the rows: every one has lost something else
row = [("big", 6, 30, dict(engines=4)), ("mid", 44, 44, dict(wings=(0, 0), engines=0)), ("mid", 70, 40, dict(wings=(1, 0.5), nose=False)),
       ("mid", 100, 8, dict(tail=False, wings=(0.4, 1))), ("mid", 140, 14, dict(tee=True)), ("big", 176, 4, dict(engines=4, wings=(1, 1), liv=("white_steel", "container_red"))),
       ("mid", 228, 10, dict(gear=False, wings=(0.6, 0)))]
for i, (s, x, z, k) in enumerate(row): park(s, x, z, seed=i, **k)
for i in range(6): park("small", 8 + i * 15 - (i % 2) * 2, 4 + (i % 2) * 3, 0 if i % 3 else 2, tail=bool(i % 4), wings=(1, 1 if i != 2 else 0), engines=0, liv=("old_steel", "container_green") if i % 2 else ("old_concrete", "container_red"))
for i in range(4): park("small", 270 + (i % 2) * 6, 30 + i * 13, 1, wings=(1, 0) if i == 1 else (1, 1), engines=0, gear=i != 2, liv=("rusty_steel", "old_steel"))
for k in range(26):                            # loose parts: engines, wing slabs, door frames, tyres
    x, z = int(r.integers(8, 98)), int(r.integers(26, 100))
    if a.v[x - 2:x + 7, F:F + 8, z - 2:z + 6].max() > 1: continue
    t = k % 4
    if t == 0: a.box(x, F, z, x + 1, F + 1, z + 4, "old_steel"); a.box(x, F, z, x + 1, F + 1, z, "black_iron")
    if t == 1: a.box(x, F, z, x + 6, F, z + 2, "white_steel")
    if t == 2: a.box(x, F, z, x + 1, F + 1, z + 1, "black_iron"); a.box(x + 3, F, z + 1, x + 4, F, z + 2, "black_iron")
    if t == 3: a.box(x, F, z, x, F + 4, z + 3, "container_blue"); a.box(x, F + 1, z + 1, x, F + 3, z + 2, "air")
# ---- terminal: a long hall with a curved roof, two bridges out to the aircraft
x0, x1, z0, z1 = 112, 206, 46, 66
a.box(x0, G, z0, x1, G, z1, "polished_granite"); a.box(x0, F, z0, x1, F + 12, z1, "old_concrete"); a.box(x0 + 1, F, z0 + 1, x1 - 1, F + 12, z1 - 1, "air")
for z in range(z0 - 2, z1 + 4):
    y = F + 10 + int(round(4.5 * math.sin((z - z0 + 2) / (z1 - z0 + 6) * math.pi))); a.box(x0 - 2, y, z, x1 + 2, y, z, "white_steel"); a.box(x0, F + 8, z, x0, y - 1, z, "old_concrete") if z0 <= z <= z1 else None; a.box(x1, F + 8, z, x1, y - 1, z, "old_concrete") if z0 <= z <= z1 else None
    if z in (z0, z1): a.box(x0, y + 1, z, x1, F + 14, z, "air")
for x in range(x0 + 2, x1 - 2, 4): a.box(x, F + 1, z1, x + 2, F + 8, z1, "tower_glass"); a.box(x, F + 1, z0, x + 2, F + 6, z0, "tower_glass")
for x in (134, 158, 182): a.box(x, F, z0, x + 3, F + 3, z0, "air"); a.box(x - 1, F + 4, z0 - 3, x + 4, F + 4, z0, "container_yellow")
a.box(x0 + 1, F + 5, z1 - 8, x1 - 1, F + 5, z1 - 1, "metal_panel"); a.walls(x0 + 1, F + 6, z1 - 8, x1 - 1, F + 6, z1 - 8, "glass")   # upper gallery with the gates
a.box(x0 + 1, F + 5, z1 - 9, x0 + 12, F + 5, z1 - 9, "air"); a.flight(x0 + 3, F, z1 - 6, 1, 0, 5, "metal_grate", 1); a.box(x0 + 3, F + 5, z1 - 7, x0 + 6, F + 5, z1 - 5, "air"); a.flight(x0 + 2, G, z1 - 6, 1, 0, 6, "metal_grate", 1)
a.box(x0 + 8, F + 5, z1 - 7, x0 + 12, F + 5, z1 - 5, "metal_panel")
for x in range(x0 + 20, x1 - 8, 12):
    a.box(x, F, z0 + 5, x + 5, F, z0 + 5, "container_blue"); a.box(x + 2, F + 1, z0 + 5, x + 2, F + 1, z0 + 5, "station_glow_window" if x % 24 else "black_iron"); a.box(x, F, z0 + 9, x + 6, F, z0 + 9, "black_iron")
    for q in (0, 2, 4): a.box(x + q, F + 6, z1 - 4, x + q, F + 6, z1 - 3, "red_wool")
    a.box(x + 3, F + 9, z0 + 8, x + 3, F + 9, z0 + 8, "lamp") if x % 24 else None
a.box(x0 + 40, F + 6, z0 + 1, x0 + 56, F + 8, z0 + 1, "black_wool")
for k in range(9): a.box(x0 + 41 + k * 2 - (k % 2), F + 6 + k % 3, z0 + 2, x0 + 41 + k * 2, F + 6 + k % 3, z0 + 2, "container_yellow")      # the board with the last departures
for bx in (142, 184):
    a.box(bx, F + 5, z1, bx + 3, F + 9, z1 + 14, "white_steel"); a.box(bx + 1, F + 6, z1, bx + 2, F + 8, z1 + 14, "air"); a.box(bx + 1, F, z1 + 11, bx + 2, F + 4, z1 + 12, "girder_steel")
    for z in range(z1 + 3, z1 + 13, 3): a.box(bx, F + 7, z, bx, F + 7, z + 1, "glass"); a.box(bx + 3, F + 7, z, bx + 3, F + 7, z + 1, "glass")
park("mid", 147, 68, 0, liv=("white_steel", "container_blue"))
for k in range(8): a.box(210 + (k % 3) * 5, F, 76 + k // 3 * 5, 212 + (k % 3) * 5, F + k % 2, 77 + k // 3 * 5, ["container_red", "container_yellow", "old_steel"][k % 3])
# ---- control tower
tx, tz = 100, 60
a.cyl(tx, G, tz, 4.2, F + 27, "old_concrete"); a.cyl(tx, F, tz, 2.7, F + 27, "air"); a.cone(tx, F + 23, tz, 4.2, F + 27, "white_steel", 7.4); a.cyl(tx, F + 28, tz, 8, F + 28, "white_steel"); a.cyl(tx, F + 24, tz, 2.7, F + 27, "air")
a.cyl(tx, F + 29, tz, 7.4, F + 33, "tower_glass", inner=6.4); a.cyl(tx, F + 29, tz, 6.4, F + 33, "air"); a.cyl(tx, F + 34, tz, 8, F + 34, "white_steel"); a.cyl(tx, F + 35, tz, 5, F + 35, "container_red"); a.box(tx, F + 36, tz, tx, F + 41, tz, "girder_steel"); a.box(tx, F + 42, tz, tx, F + 42, tz, "lamp")
a.spiral(tx, tz, G, F + 28, "old_steel", 1, "girder_steel", floors=(F + 28,)); a.box(tx - 5, F, tz, tx - 3, F + 2, tz, "air"); a.box(tx - 5, F, tz + 1, tx - 3, F + 2, tz + 1, "air")
for k in range(5): an = -0.2 + k * 0.45; a.box(round(tx + math.cos(an) * 5), F + 29, round(tz + math.sin(an) * 5), round(tx + math.cos(an) * 5), F + 29, round(tz + math.sin(an) * 5), "metal_panel")
a.box(tx, F + 33, tz + 4, tx, F + 33, tz + 4, "lamp")
# ---- hangar, open at the south, one last repair going on
hx0, hx1, hz0, hz1 = 222, 262, 42, 76
for x in range(hx0, hx1 + 1):
    y = F + 9 + int(round(9 * math.sin((x - hx0) / (hx1 - hx0) * math.pi))); a.box(x, y, hz0, x, y, hz1, "container_green" if (x // 5) % 2 else "white_steel"); a.box(x, F, hz0, x, y - 1, hz0, "white_steel")
for x in (hx0, hx1): a.box(x, F, hz0, x, F + 9, hz1, "white_steel")
a.box(hx0, G, hz0, hx1, G, hz1, "old_concrete"); a.box(hx0 + 1, F, hz0 + 1, hx1 - 1, F + 8, hz1, "air")
for z in range(hz0 + 4, hz1, 8): a.box(hx0, F + 9, z, hx1, F + 9, z, "girder_steel"); a.box((hx0 + hx1) // 2, F + 8, z, (hx0 + hx1) // 2, F + 8, z, "lamp")
park("mid", 223, 40, 0, wings=(0.75, 0.75), engines=2, liv=("old_steel", "container_red"))
a.box(hx0, F, hz0 - 6, hx1, F + 14, hz0 - 1, "air"); a.box(hx0 + 1, F, hz1 - 4, hx0 + 4, F, hz1 - 2, "container_red"); a.box(hx1 - 3, F, hz0 + 2, hx1 - 1, F + 1, hz0 + 5, "crate"); a.box(hx0 + 2, F, hz0 + 2, hx0 + 6, F, hz0 + 3, "oak_planks")
for k in range(5): a.box(232, F, 60 + k, 233, F + k, 60 + k, "container_yellow")
# ---- a radar, cars, tumbleweed, dust
a.cyl(284, G, 96, 2.5, F + 9, "white_steel"); a.dome(284, F + 9, 96, 4.4, "white_steel", 4.4, up=False)
for k in range(12): x = 118 + k * 7; a.car(x, F, 38 + (k % 3) // 2, "z" if k % 5 else "x", str(r.choice(["container_blue", "container_red", "container_green", "container_yellow", "rusty_steel"])), k) if r.random() < 0.6 else None
a.v[:, G][(X > 112) & (X < 210) & (Z > 34) & (Z < 46) & (n3 < 0.7)] = V("asphalt")
a.holes(0.06, 5, 1, (slice(None), slice(F + 2, F + 15), slice(40, 70)), ("tower_glass", "white_steel", "glass")); a.swap("white_steel", "rusty_steel", 0.07, 6, 2, rough=0.1); a.swap("old_steel", "rusty_steel", 0.3, 6, 3, rough=0.1); a.swap("old_concrete", "sand", 0.1, 6, 4, (slice(None), slice(G, F), slice(None)), rough=0.1)
q = r.random((W, D)); f = yard & (a.v[:, F] < 2) & np.isin(a.v[:, G], [V("coarse_dirt"), V("sand"), V("steppe_grass")])
a.v[:, F][f & (q < 0.05)] = V("dry_grass"); a.v[:, F][f & (q < 0.014)] = V("dead_bush"); a.v[:, F][f & (q > 0.997)] = V("cactus")
p.chest(a, tx + 1, F + 29, tz - 5, "city", "chest"); p.chest(a, hx1 - 3, F, hz0 + 7, "industrial", "vault"); p.chest(a, x1 - 4, F + 6, z1 - 3, "city", "crate"); p.chest(a, 20, F, 58, "military", "crate")
p.pad(92, 40, at=(-70, 0)); p.pad(92, 40, at=(70, 0))
