"""The Ring: a circle of blue magnets under a green valley, long enough to get lost in although it only goes round. Four rooms hang on it. In the biggest,
the machine is pulled open like an orange, every layer another color. In the smallest, the experiment worked."""
from land import *

p = Place("earth_the_ring", "The Ring", "earth", lat=46.12, lon=6.20, shift=(0, 0), r=116, kind="industrial", loot="science", lights=14,
          text="Run 4,411. Both beams stable. Something went round that we did not put in.")
W, D, H, S = 216, 216, 62, 40
a = p.piece("ring", W, H, D, sit="fixed", y=98 - S, base="stone"); a.either = True
V, r = p.num, rng("ring"); C, R = 108, 88; CO, GS = "light_grey_concrete", "steel_beam"; F = 8        # F: floor of the tunnel
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0; q = np.hypot(X - C, Z - C); ang = np.arctan2(Z - C, X - C)
# the tunnel
for y in range(F - 1, F + 8):
    h = y - F; w = 3.4 if h < 4 else 3.4 - (h - 3) * 0.9; L = a.v[:, y]; L[np.abs(q - R) <= w + 1.3] = V("smooth_stone" if h >= 0 else CO); 
    if h >= 1 and w > 0.5: L[np.abs(q - R) <= w] = 1
a.v[:, F][np.abs(q - R) <= 3.4] = V("concrete_tiles")
seg = (np.degrees(ang) * 2.2) % 11; on = (q - R > 0.9) & (q - R <= 3.2)                # magnets: blue, with a silver joint
for y, n in ((F + 1, "blue_concrete"), (F + 2, "blue_concrete"), (F + 3, "blue_concrete")): m = on if y < F + 3 else (q - R > 1.3) & (q - R <= 2.9); a.v[:, y][m & (seg >= 1.3)] = V(n); a.v[:, y][m & (seg < 1.3)] = V("aluminium_block")
a.v[:, F + 2][(q - R > 0.9) & (q - R < 1.8) & (seg > 5) & (seg < 6)] = V("white_concrete")
lampy = (np.degrees(ang) % 9) < 0.75; a.v[:, F + 5][(np.abs(q - R + 1) < 0.8) & lampy] = V("lamp"); red = (np.degrees(ang) % 45) < 0.8; a.v[:, F + 3][(q - R < -3.4) & (q - R > -4.4) & red] = V("red_glass")
gap = np.abs(np.degrees(ang) + 150) < 5; [a.v[:, y].__setitem__(on & gap, 1) for y in (F + 1, F + 2, F + 3)]                                       # one magnet has been taken out
def pos(t, e): return round(C + e * np.cos(t)), round(C + e * np.sin(t))
# the great hall in the south: the detector in three slices
hx0, hx1, hz0, hz1 = 70, 146, 176, 212; T = F + 27; a.room(hx0, F - 1, hz0, hx1, T, hz1, CO, "polished_slate", CO); [a.box(u, F, v, u, T - 1, v, GS) for u in range(hx0 + 8, hx1, 12) for v in (hz0 + 1, hz1 - 1)]; [a.box(u, T - 1, hz0 + 1, u, T - 1, hz1 - 1, "yellow_concrete") for u in (hx0 + 14, hx1 - 14)]; [a.box(u, T - 1, v, u, T - 1, v, "lamp") for u in range(hx0 + 5, hx1, 10) for v in (hz0 + 8, hz1 - 8)]
cy, cz = F + 12, C + R; layers = ((11.6, "red_concrete"), (10.2, "white_concrete"), (9.2, "red_concrete"), (7.8, "aluminium_block"), (6.8, "yellow_concrete"), (5.6, "lime_concrete"), (4.6, "cyan_concrete"), (3.4, "copper_block"), (2.4, "gold_block"), (1.2, "black_concrete"))
def slice_(x0, x1, hole=0.0):
    for u in range(x0, x1 + 1):
        d = np.hypot(np.arange(H)[:, None] - cy, np.arange(D)[None, :] - cz); an = np.degrees(np.arctan2(np.arange(H)[:, None] - cy, np.arange(D)[None, :] - cz)) % 30
        for e, n in layers: a.v[u][d <= e] = V(n)
        a.v[u][(d <= 11.6) & (d > 7.8) & (an < 2.6)] = V("steel_beam"); a.v[u][(d <= 7.8) & (d > 3.4) & (an > 14) & (an < 16)] = V("aluminium_block")
        if hole: a.v[u][d < hole] = 1
    a.box(x0, F, cz - 8, x1, cy - 9, cz - 4, "yellow_concrete"); a.box(x0, F, cz + 4, x1, cy - 9, cz + 8, "yellow_concrete")
slice_(80, 88); slice_(101, 115, 2.5); slice_(128, 136)
for u in list(range(hx0, 80)) + list(range(89, 101)) + list(range(116, 128)) + list(range(137, hx1 + 1)): a.box(u, cy - 1, cz, u, cy, cz + 1, "blue_concrete" if not 89 <= u <= 127 else "aluminium_block") if u < 80 or u > 136 or u % 2 == 0 else None
for e in (hx0, hx1): a.box(e - 1, F + 1, cz - 4, e + 1, F + 4, cz + 1, "air")
[a.box(u, F + 1, cz - 3, u, F + 3, cz + 1, "air") for u in list(range(hx0 - 2, hx0 + 1)) + list(range(hx1, hx1 + 3))]
k0 = F + 12; a.box(hx0 + 1, k0, hz0 + 1, hx1 - 1, k0, hz0 + 4, "metal_grate"); a.box(hx0 + 1, k0 + 1, hz0 + 5, hx1 - 1, k0 + 1, hz0 + 5, "yellow_concrete"); a.box(hx0 + 1, k0, hz0 + 5, hx1 - 1, k0, hz0 + 5, GS)           # a gallery to look at it from
a.spiral(hx0 + 4, hz0 + 8, F - 1, k0, "metal_grate", 1, GS, floors=(k0,)); a.box(hx0 + 3, k0 + 1, hz0 + 4, hx0 + 5, k0 + 3, hz0 + 6, "air"); a.box(hx0 + 3, k0, hz0 + 4, hx0 + 5, k0, hz0 + 6, "metal_grate")
a.box(104, k0, hz0 + 5, 112, k0, cz - 12 + 1, "metal_grate"); a.box(106, k0 + 1, hz0 + 5, 110, k0 + 3, hz0 + 5, "air"); [a.box(u, k0 + 1, hz0 + 6, u, k0 + 1, cz - 12, "yellow_concrete") for u in (104, 112)]
for u, v in ((74, 206), (75, 206), (140, 205), (96, 207), (122, 208)): a.box(u, F, v, u + 1, F + 1, v + 1, ("crate", "barrel", "aluminium_block")[(u + v) % 3])
[(a.box(u, F, hz1 - 2, u, F + 4, hz1 - 2, "black_concrete"), a.box(u, F + 2, hz1 - 2, u, F + 2, hz1 - 2, ("lime_concrete", "amber_lamp", "azure_lamp")[u % 3])) for u in range(92, 126)]
[a.box(u, F + h, e, u, F + h, e, "lamp") for u in range(hx0 + 5, hx1, 8) for h in (4, 16) for e in (hz0 + 1, hz1 - 1)]; [a.box(u, F, v, u, F, v, "azure_lamp") for u in (78, 90, 99, 117, 126, 138) for v in (hz0 + 7, hz0 + 11, hz1 - 7, hz1 - 11)]
for u in (89, 100, 116, 127): [a.v.__setitem__((u, round(cy + 12.6 * np.cos(t)), round(cz + 12.6 * np.sin(t))), V("lamp")) for t in np.arange(12) * np.pi / 6 if round(cy + 12.6 * np.cos(t)) > F]
# lift shaft (with stairs round it) from the gallery to the surface; another at the north
def shaft(x, z, y0, door):
    a.box(x - 4, y0, z - 4, x + 4, S, z + 4, CO); a.box(x - 3, y0 + 1, z - 3, x + 3, S + 4, z + 3, "air"); a.spiral(x, z, y0, S, "metal_grate", 2, GS); dx, dz = door; a.box(x + (dx * 4 if dx else -1), y0 + 1, z + (dz * 4 if dz else -1), x + (dx * 4 if dx else 1), y0 + 3, z + (dz * 4 if dz else 1), "air"); [a.box(x + 3, y, z + 3, x + 3, y, z + 3, "lamp") for y in range(y0 + 4, S, 8)]
sx, sz = 108, hz0 - 5; shaft(sx, sz, k0, (0, 1)); a.box(sx - 1, k0 + 1, hz0 - 1, sx + 1, k0 + 3, hz0, "air"); a.box(sx - 1, k0, hz0 - 1, sx + 1, k0, hz0, "metal_grate")
nx, nz = 108, C - R + 9; shaft(nx, nz, F, (0, -1)); a.box(nx - 1, F + 1, nz - 6, nx + 1, F + 3, nz - 4, "air"); a.box(nx - 1, F, nz - 6, nx + 1, F, nz - 4, "concrete_tiles")
# the east room: control, all screens; the west room: tapes and a bicycle store
def room(t, w, wall, fl):
    x, z = pos(t, R - 11); a.box(x - 7, F - 1, z - w, x + 6, F + 6, z + w, wall); a.box(x - 6, F, z - w + 1, x + 5, F + 5, z + w - 1, "air"); a.box(x - 6, F - 1 + 1, z - w + 1, x + 5, F, z + w - 1, fl); [a.box(x - 3 + i, F + 6, z + j, x - 3 + i, F + 6, z + j, "lamp") for i in (0, 6) for j in (-w // 2, w // 2)]; return x, z
ex, ez = room(0.0, 12, "white_concrete", "parquet"); a.box(ex + 6, F + 1, ez - 1, ex + 9, F + 3, ez + 1, "air"); a.box(ex + 6, F, ez - 1, ex + 9, F, ez + 1, "concrete_tiles")
for k in range(3): a.box(ex - 4 + k * 3, F + 1, ez - 8, ex - 4 + k * 3, F + 1, ez + 8, "smooth_stone"); a.box(ex - 4 + k * 3, F + 1, ez - 1, ex - 4 + k * 3, F + 1, ez + 1, "air"); [a.box(ex - 4 + k * 3, F + 2, v, ex - 4 + k * 3, F + 2, v, "exchange_terminal") for v in range(ez - 7, ez + 9, 3) if abs(v - ez) > 1]
a.box(ex - 7, F + 1, ez - 10, ex - 7, F + 5, ez + 10, "black_concrete"); [a.box(ex - 7, F + 3 + int(round(1.6 * np.sin(v / 1.7))), v, ex - 7, F + 3 + int(round(1.6 * np.sin(v / 1.7))), v, "lime_concrete" if v % 4 else "lumite_lamp") for v in range(ez - 10, ez + 11)]
wx, wz = room(np.pi, 11, "light_blue_concrete", "concrete_tiles"); a.box(wx - 9, F + 1, wz - 1, wx - 7, F + 3, wz + 1, "air"); a.box(wx - 9, F, wz - 1, wx - 7, F, wz + 1, "concrete_tiles"); [a.box(u, F + 1, v, u, F + 4, v + 1, "grey_concrete" if (u + v) % 5 else "cyan_concrete") for u in range(wx - 4, wx + 5, 3) for v in list(range(wz - 9, wz - 3, 2)) + list(range(wz + 3, wz + 9, 2))]
# the smallest room, behind the missing magnet: it worked
t = np.radians(-150); hx, hz = pos(t, R + 12); s, X3, Y3, Z3 = a.near(hx, F + 6, hz, 10, 10); d = np.sqrt((X3 - hx) ** 2 + (Y3 - F - 6) ** 2 + (Z3 - hz) ** 2); a.v[s][d <= 9.4] = V("black_concrete"); a.v[s][d <= 8] = 1; sp = noise3(W, H, D, 2, "sky")[s] > 0.86; a.v[s][(d > 8) & (d <= 9.4) & sp] = V("lumite_lamp")
a.cyl(hx, F, hz, 5.4, F, "obsidian"); a.cyl(hx, F, hz, 2.6, F, "black_glass")
for k, (i, h, j) in enumerate(((4, 5, 2), (-3, 7, 4), (-4, 4, -3), (2, 9, -4), (5, 8, -1), (0, 11, 3))): a.box(hx + i, F + h, hz + j, hx + i, F + h, hz + j, ("grass_block", "oak_planks", "gold_block", "blue_concrete", "brick_block", "ice")[k])
a.dome(hx, F + 6, hz, 2.3, "obsidian", up=False); [a.box(round(hx + 3.6 * np.cos(g)), F + 6 + round(1.1 * np.sin(g * 2)), round(hz + 3.6 * np.sin(g)), round(hx + 3.6 * np.cos(g)), F + 6 + round(1.1 * np.sin(g * 2)), round(hz + 3.6 * np.sin(g)), "amber_lamp") for g in np.arange(0, 6.28, 0.42)]
for e in np.arange(R - 1, R + 9, 0.4): u, v = pos(t, e); a.box(u - 1, F + 1, v - 1, u + 1, F + 3, v + 1, "air"); [a.box(u + i, F, v + j, u + i, F, v + j, "concrete_tiles" if e < R + 4 else "obsidian") for i in (-1, 0, 1) for j in (-1, 0, 1) if e < R + 7]
a.box(hx, F + 1, hz, hx, F + 3, hz, "air")
# above ground: the wooden ball, the lift houses, desks under a tree
def flat(x0, z0, x1, z1, n="path_stones"): a.box(x0, S - 4, z0, x1, S - 1, z1, "stone"); a.box(x0, S, z0, x1, S, z1, n); a.box(x0, S + 1, z0, x1, S + 14, z1, "air")
flat(84, 94, 132, 142); a.cyl(C, S, 118, 15, S, "smooth_stone"); gx, gz, gy, G = C, 118, S + 7, 12.4; s, X3, Y3, Z3 = a.near(gx, gy, gz, 13, 13); d = np.sqrt((X3 - gx) ** 2 + (Y3 - gy) ** 2 + (Z3 - gz) ** 2); m = (d <= G) & (Y3 > S); a.v[s][m] = 1; la = np.degrees(np.arctan2(Z3 - gz, X3 - gx)) + Y3 * 7; lb = np.degrees(np.arctan2(Z3 - gz, X3 - gx)) - Y3 * 7; sh = m & (d > G - 1.3); a.v[s][sh] = V("parquet"); a.v[s][sh & (((la % 24) < 5) | ((lb % 24) < 5))] = V("spruce_planks"); a.v[s][sh & ((la % 24) > 12) & ((lb % 24) > 12) & (Y3 > S + 3)] = V("glass")
a.cyl(gx, S, gz, 9, S, "parquet"); [a.box(gx - 1, S + 1, v, gx + 1, S + 3, v, "air") for v in range(gz + 5, gz + 13)]; a.cyl(gx, S + 7, gz, 11, S + 7, "parquet", inner=7); a.cyl(gx, S + 8, gz, 7.6, S + 8, GS, inner=6.8); a.spiral(gx - 8, gz - 1, S, S + 7, "spruce_planks", 1, GS); a.cyl(gx, S + 1, gz, 3, S + 1, "smooth_stone"); a.dome(gx, S + 4, gz, 2, "azure_lamp", up=False); a.box(gx, S + 2, gz, gx, S + 2, gz, GS); [a.box(gx + i, S + 8, gz + j, gx + i, S + 8, gz + j, "bookshelf") for i, j in ((9, 1), (9, 2), (2, -9), (3, -9))]
def house(x, z, c, dz):
    flat(x - 8, z - 8, x + 8, z + 8); a.room(x - 6, S, z - 6, x + 6, S + 7, z + 6, c, "concrete_tiles", "white_concrete"); a.box(x - 3, S - 6, z - 3, x + 3, S, z + 3, "air"); a.spiral(x, z, S - 9, S, "metal_grate", 2, GS); a.box(x - 3, S, z - 3, x - 3, S, z + 3, "metal_grate"); a.box(x - 3, S, z - 3, x + 3, S, z - 3, "metal_grate"); a.box(x - 1, S + 1, z + dz * 6, x + 1, S + 3, z + dz * 6, "air"); a.box(x - 5, S + 4, z + dz * 6, x + 5, S + 6, z + dz * 6, "light_blue_glass"); a.box(x - 5, S + 1, z - dz * 5, x - 4, S + 2, z - dz * 5, "crate"); a.box(x + 5, S + 7, z + 5, x + 5, S + 7, z + 5, "lamp"); a.box(x - 6, S + 8, z - 6, x + 6, S + 8, z + 6, "white_concrete"); a.box(x - 5, S + 8, z - 5, x + 5, S + 8, z + 5, "copper_roof")
house(sx, sz, "blue_concrete", -1); house(nx, nz, "red_concrete", 1)
for (x0, z0, x1, z1) in ((106, 143, 110, sz - 7), (106, nz + 7, 110, 93)): flat(x0, z0, x1, z1)
flat(134, 100, 166, 114); a.room(136, S, 102, 164, S + 9, 112, "white_concrete", "parquet", "white_concrete"); [a.box(u, y, e, u + 2, y + 1, e, "light_blue_glass") for u in range(138, 162, 4) for y in (S + 2, S + 7) for e in (102, 112)]; a.box(136, S + 5, 102, 164, S + 5, 112, "white_concrete"); a.box(136, S + 1, 106, 136, S + 3, 108, "air"); a.spiral(160, 107, S, S + 5, "metal_grate", 1, GS); [(a.box(u, S + 1, 104, u + 1, S + 1, 104, "parquet"), a.box(u, S + 2, 104, u, S + 2, 104, "exchange_terminal"), a.box(u, S + 6, 110, u + 1, S + 6, 110, "parquet"), a.box(u, S + 7, 110, u, S + 7, 110, "bookshelf")) for u in range(140, 157, 5)]; [a.box(u, S + 5, 107, u, S + 5, 107, "lamp") for u in (144, 154)]; a.box(133, S, 105, 135, S, 109, "path_stones")
for u, v in ((88, 98), (128, 98), (88, 138), (128, 138)): a.box(u, S, v, u, S, v, "grass_block"); a.tree(u, S + 1, v, 0.9, "cherry_log", "cherry_leaves", u); a.lamp(u + (4 if u < C else -4), S + 1, v, 3, GS, "street_lantern")

p.chest(a, hx + 2, F + 1, hz + 3, "ancient", "vault"); p.chest(a, 108, k0 + 1, cz - 12, "science", "chest"); p.chest(a, wx + 5, F + 1, wz + 9, "industrial", "chest"); p.chest(a, ex + 4, F + 1, ez + 10, "science", "crate"); p.chest(a, gx + 9, S + 8, gz - 2, "science", "chest")
p.pad(34, 20, y=98, at=(6, 6)); p.pad(12, 12, y=98, at=(0, sz - C)); p.pad(12, 12, y=98, at=(0, nz - C))
