"""Chichen Itza: the stepped pyramid with a temple on top and an older one hidden inside, the ball court, a hall of a thousand columns, a sacred well."""
from kit import *

p = Place("earth_chichen_itza", "Chichen Itza", "earth", lat=20.6829, lon=-88.5686, shift=(-88, 26), r=120, kind="ruin",
          text="Ninety-one steps on each side and one on top. Clap at the bottom and something answers.")
W, D, H, G = 210, 206, 56, 22
a = p.piece("site", W, H, D, sit="ground", y=-G, base="limestone")
a.either = True
V = p.num
r = rng("chi")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_ = noise2(W, D, 26, "c1"), noise2(W, D, 7, "c2")
L, N, C, S = "limestone_bricks", "worn_limestone", "temple_carving", "polished_limestone"
edge = np.minimum(np.minimum(X, W - 1 - X), np.minimum(Z, D - 1 - Z)) + (n1 - 0.5) * 24 + (n2_ - 0.5) * 8
mine = edge > 5
a.v[:, G][mine] = np.where((n1 > 0.66) & (edge > 22), V("coarse_dirt"), np.where(n2_ > 0.7, V("jungle_grass"), V("grass_block")))[mine]
F = G + 1
used = ~mine
cx, cz = 104, 96


def note(x0, z0, x1, z1): used[max(0, x0 - 3):x1 + 4, max(0, z0 - 3):z1 + 4] = True


# ---- the pyramid: nine terraces, a stair on every side, serpents down the northern one
B, ST = 29, 3
for k in range(9):
    q = B - k * 2.6
    a.box(int(cx - q), F + k * ST, int(cz - q), int(cx + q), F + k * ST + ST - 1, int(cz + q), N if k % 2 else L)
    a.walls(int(cx - q), F + k * ST + 1, int(cz - q), int(cx + q), F + k * ST + 1, int(cz + q), C)
    for u in range(-int(q) + 3, int(q) - 2, 5):   # sunken panels
        for s in (-1, 1): a.box(cx + u, F + k * ST + 1, int(cz + s * q), cx + u + 1, F + k * ST + 1, int(cz + s * q), N); a.box(int(cx + s * q), F + k * ST + 1, cz + u, int(cx + s * q), F + k * ST + 1, cz + u + 1, N)
top = F + 27                                 # first free layer above the pyramid
note(cx - B, cz - B, cx + B, cz + B)
for dx, dz in ((0, -1), (0, 1), (1, 0), (-1, 0)):
    q0 = 8
    a.flight(cx + dx * q0, top - 1, cz + dz * q0, dx, dz, 27, S, 3, -1, G)
    for k in range(-1, 26):
        for s in (-4, 4):
            x, z = cx + dx * (q0 + k) + (s if dz else 0), cz + dz * (q0 + k) + (s if dx else 0); y = min(top - 1, top - k)
            a.box(x, G, z, x, y, z, C if dz == -1 and k % 2 else N)
for s in (-4, 4):                            # the serpents' heads
    z = cz - 35; a.box(cx + s - 1, F, z - 3, cx + s + 1, F + 1, z + 1, C); a.box(cx + s, F + 2, z - 2, cx + s, F + 2, z, C); a.box(cx + s, F, z - 5, cx + s, F, z - 4, "red_sandstone"); a.box(cx + s - 1, F + 2, z - 1, cx + s - 1, F + 2, z - 1, "obsidian"); a.box(cx + s + 1, F + 2, z - 1, cx + s + 1, F + 2, z - 1, "obsidian")
a.box(cx - 7, top, cz - 7, cx + 7, top, cz + 7, S)
a.room(cx - 6, top + 1, cz - 6, cx + 6, top + 8, cz + 6, L, S, N); a.walls(cx - 6, top + 6, cz - 6, cx + 6, top + 6, cz + 6, C); a.walls(cx - 6, top + 9, cz - 6, cx + 6, top + 9, cz + 6, N)
a.box(cx - 3, top + 1, cz - 6, cx + 3, top + 4, cz - 6, "air")
for x in (-1, 1): a.box(cx + x, top + 1, cz - 6, cx + x, top + 4, cz - 6, C)
for s in (-6, 6): a.box(cx + s, top + 1, cz - 1, cx + s, top + 3, cz + 1, "air")
a.box(cx - 1, top + 1, cz + 6, cx + 1, top + 3, cz + 6, "air"); a.walls(cx - 3, top + 1, cz - 2, cx + 3, top + 7, cz + 3, L); a.box(cx - 1, top + 1, cz - 2, cx + 1, top + 3, cz - 2, "air")
a.box(cx + 4, top + 7, cz + 2, cx + 4, top + 7, cz + 2, "lantern")
# the older temple inside: a low door under the northern stair, a narrow stair up in the dark, the red jaguar
a.box(cx - 1, F, cz - 36, cx + 1, F + 2, cz - 22, "air"); a.walls(cx - 2, F, cz - 35, cx + 2, F + 3, cz - 33, N); a.box(cx - 1, F, cz - 36, cx + 1, F + 2, cz - 22, "air"); a.box(cx - 3, F + 3, cz - 35, cx + 3, F + 3, cz - 34, S)
for k in range(12): a.box(cx - 1, F - 1 + k, cz - 22 + k, cx + 1, F - 1 + k, cz - 22 + k, N); a.box(cx - 1, F + k, cz - 22 + k, cx + 1, F + 3 + k, cz - 22 + k, "air")
a.room(cx - 6, F + 11, cz - 10, cx + 6, F + 17, cz + 5, "red_sandstone_bricks", S, C); a.box(cx - 1, F + 11, cz - 11, cx + 1, F + 14, cz - 10, "air")
a.box(cx - 1, F + 11, cz - 1, cx + 1, F + 12, cz + 1, "red_lacquer"); a.box(cx, F + 13, cz - 2, cx, F + 13, cz - 1, "red_lacquer"); a.box(cx - 1, F + 12, cz + 2, cx - 1, F + 12, cz + 2, "red_lacquer")
for x in (-1, 1): a.box(cx + x, F + 12, cz - 1, cx + x, F + 12, cz - 1, "verdigris")
for x in (-5, 5): a.box(cx + x, F + 11, cz - 8, cx + x, F + 11, cz - 8, "torch"); a.box(cx + x, F + 11, cz + 4, cx + x, F + 11, cz + 4, "torch")
p.chest(a, cx, F + 11, cz + 3, "ancient", "vault")
# ---- the ball court: two long walls with stone rings
bx, bz = 30, 74
note(bx - 14, bz - 40, bx + 16, bz + 40)
a.v[bx - 5:bx + 8, G, bz - 38:bz + 39] = V("grass_block"); a.v[bx - 5:bx + 8, G, bz - 38:bz + 39][:, ::1][::13] = V(N)
for x0, x1, ledge in ((bx - 13, bx - 7, 1), (bx + 9, bx + 15, -1)):
    a.box(x0, F, bz - 30, x1, F + 11, bz + 30, L); f = x1 if ledge > 0 else x0
    a.box(f, F, bz - 30, f + ledge, F + 1, bz + 30, C); a.walls(x0, F + 12, bz - 30, x1, F + 12, bz + 30, N)
    for u, v in ((2, 0), (1, 1), (1, -1), (3, 1), (3, -1), (4, 0)): a.box(f + ledge * 1, F + 5 + u, bz + v, f + ledge * 1, F + 5 + u, bz + v, S)
    b = x0 - 1 if ledge > 0 else x1 + 1
    for k in range(12): a.box(b, G, bz + 10 - k, b - ledge * 2, F + k, bz + 10 - k, N)
    a.box(b, G, bz - 5, b - ledge * 2, F + 11, bz - 2, N); a.box(x0 if ledge > 0 else x1, F + 12, bz - 5, x0 if ledge > 0 else x1, F + 12, bz - 2, "air")
for z in (bz - 38, bz + 36):
    a.box(bx - 9, F, z - 1, bx + 11, F + 2, z + 4, N); a.room(bx - 5, F + 3, z - 1, bx + 7, F + 8, z + 4, L, N, N)
    f = z + 4 if z < bz else z - 1
    a.box(bx - 3, F + 3, f, bx + 5, F + 6, f, "air")
    for x in (bx - 1, bx + 3): a.box(x, F + 3, f, x, F + 6, f, C)
    d = 1 if z < bz else -1; a.flight(bx + 1, F + 1, f + d, 0, d, 2, S, 2, -1, G)
p.chest(a, bx + 5, F + 3, bz - 38, "ancient", "chest")
# ---- the hall of columns and the temple of warriors
hx, hz = 172, 76
note(hx - 16, hz - 26, hx + 24, hz + 52)
for k in range(4): a.box(hx - 12 + k * 2, F + k * 3, hz - 20 + k * 2, hx + 20 - k * 2, F + k * 3 + 2, hz + 12 - k * 2, L if k % 2 else N); a.walls(hx - 12 + k * 2, F + k * 3 + 1, hz - 20 + k * 2, hx + 20 - k * 2, F + k * 3 + 1, hz + 12 - k * 2, C)
a.flight(hx - 7, F + 11, hz - 4, -1, 0, 12, S, 4, -1, G)
a.walls(hx - 4, F + 12, hz - 12, hx + 12, F + 16, hz + 4, L); a.box(hx - 4, F + 12, hz - 6, hx - 4, F + 16, hz - 2, "air"); a.crumble(F + 15, 2.4, 5, 3, (slice(hx - 5, hx + 14), slice(F + 13, F + 20), slice(hz - 13, hz + 6)))
for s in (-3, 3): a.box(hx - 5, F + 12, hz - 4 + s, hx - 5, F + 16, hz - 4 + s, C); a.box(hx - 6, F + 12, hz - 4 + s, hx - 6, F + 12, hz - 4 + s, C)
a.box(hx - 1, F + 12, hz - 5, hx + 1, F + 12, hz - 3, S); a.box(hx - 1, F + 13, hz - 4, hx - 1, F + 13, hz - 4, C); a.box(hx + 1, F + 13, hz - 4, hx + 1, F + 13, hz - 4, C)
for x in range(hx - 24, hx + 22, 4):
    for z in list(range(hz + 16, hz + 50, 4)) + ([] if x > hx - 14 else list(range(hz - 18, hz + 15, 4))):
        h = int(r.choice([5, 5, 5, 4, 3, 1, 0]))
        if h and mine[x, z]: a.box(x, F, z, x, F + h - 1, z, S); a.box(x, F, z, x, F, z, C)
        if h < 4 and r.random() < 0.3: a.box(x + 1, F, z, x + 3, F, z, S)
        used[x, z] = True
for x in range(hx - 4, hx + 18, 4): a.box(x, F + 5, hz + 40, x + 4, F + 5, hz + 48, N)
p.chest(a, hx + 10, F + 12, hz + 2, "ruin_common", "crate")
# ---- the sacred well: sheer walls, dark water, a stair cut into the side
wx, wz = 60, 168
d = np.hypot(X - wx, Z - wz) + (n2_ - 0.5) * 6
hole = d < 17
for y in range(0, G + 8):
    a.v[:, y][hole] = V("limestone" if y == 0 else "water") if y < 8 else 1
ringw = (d >= 17) & (d < 20)
for y in range(0, G + 1): a.v[:, y][ringw] = V("limestone" if y % 5 else N) if y < G else V("mossy_stone")
for k in range(46):          # a path winding down inside
    t = math.pi * 0.9 + k * 0.075; y = G - k // 3
    if y < 7: break
    for q in (13.5, 14.5, 15.5, 16.5, 17.5): a.box(round(wx + math.cos(t) * q), max(1, y - 2), round(wz + math.sin(t) * q), round(wx + math.cos(t) * q), y, round(wz + math.sin(t) * q), "mossy_stone" if k % 4 else N); a.box(round(wx + math.cos(t) * q), y + 1, round(wz + math.sin(t) * q), round(wx + math.cos(t) * q), y + 4, round(wz + math.sin(t) * q), "air")
a.box(wx - 3, F, wz - 24, wx + 3, F + 1, wz - 20, N); a.vines(0.12, 4, 10, (slice(wx - 20, wx + 21), slice(6, G + 1), slice(wz - 20, wz + 21)))
used |= d < 22
# ---- the white road between them, jungle at the rim
path = (np.abs(X - (60 + (cx - 60) * np.clip((168 - Z) / 40, 0, 1))) < 3) & (Z > 128) & (Z < 150) & mine
path |= (np.abs(Z - 94) < 2.6) & (X > 48) & (X < 74); path |= (np.abs(Z - 72 - (X - 135) * 0) < 2.6) & (X > 134) & (X < 160)
a.v[:, G][path] = V("sandstone"); used |= path
a.swap(L, "mossy_travertine", 0.12, 6, 1, rough=0.1); a.swap(N, "mossy_ashlar", 0.12, 6, 2, rough=0.1)
a.grow(0.05, 5, (slice(None), slice(F + 1, H), slice(None)), fill=1.0); a.vines(0.03, 6, 6, (slice(None), slice(F, H), slice(None)))
for k in range(260):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    far = np.hypot(x - cx, z - cz)
    if used[x - 2:x + 3, z - 2:z + 3].any() or (far < 66 and r.random() < 0.85) or a.v[x - 3:x + 4, F:F + 7, z - 3:z + 4].max() > 1: continue
    a.tree(x, F, z, 0.9 + r.random() * 0.9, "mangrove_log", "oak_leaves", k) if k % 4 else a.palm(x, F, z, 8 + k % 5, k)
q = r.random((W, D)); f = mine & (a.v[:, F] < 2) & np.isin(a.v[:, G], [V("grass_block"), V("jungle_grass")])
a.v[:, F][f & (q < 0.2)] = V("tall_grass"); a.v[:, F][f & (q < 0.05)] = V("big_fern"); a.v[:, F][f & (q < 0.012)] = V("orchid")
p.pad(116, 46, flags="keep_plants")
