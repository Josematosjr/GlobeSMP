"""The Golden Well: a tank as tall as a church, a thousand steps inside a mountain, lined with golden eyes that wait for things nobody can feel.
The water is half gone. The raft is still tied up. On the little island in the middle something is keeping the eyes busy."""
from land import *

p = Place("earth_golden_well", "The Golden Well", "earth", lat=36.4, lon=137.3, shift=(40, -8), r=92, kind="industrial", loot="science", lights=12,
          text="Please don't raise your voice. The water is listening for stars.")
W, D, H, S = 150, 84, 76, 24
a = p.piece("well", W, H, D, sit="fixed", y=112 - S, base="stone"); a.either = True
V, r = p.num, rng("well"); CX, CZ, R = 109, 42, 19; CO, GS, WS = "grey_concrete", "girder_steel", "white_concrete"; B, TOP = S - 12, S + 18; WL = B + 9
# the yard in front of the mountain
def yard(x0, z0, x1, z1):
    for u in range(x0, x1 + 1):
        for v in range(z0, z1 + 1): a.box(u, S - 6, v, u, S - 1, v, "stone"); a.box(u, S, v, u, S, v, "path_stones" if 36 <= v <= 48 or (u * 3 + v * 5) % 7 < 2 else "gravel"); a.box(u, S + 1, v, u, S + 9, v, "air")
yard(4, 26, 34, 60); [a.box(u, S + 1, v, u, S + 1, v, "smooth_stone") for u in range(4, 34) for v in (26, 60) if u % 4]
x, z = 33, CZ                                                       # the portal: a concrete collar with a snow roof
a.box(x, S, z - 7, x + 5, S + 9, z + 7, CO); [a.box(x - 5, S + 7 + abs(v) // 9, z + v, x + 6, S + 8 - abs(v) // 5, z + v, "copper_roof") for v in range(-8, 9)]; [a.box(x - 4, S + 1, z + s * 7, x - 4, S + 7, z + s * 7, CO) for s in (-1, 1)]; a.box(x, S + 9, z - 3, x, S + 9, z + 3, "gold_block")
def tunnel(x0, x1, zc, h=5, w=2, y=S, rail=False):
    a.box(x0, y, zc - w - 1, x1, y + h + 1, zc + w + 1, "stone"); a.box(x0, y, zc - w, x1, y, zc + w, CO); a.box(x0, y + 1, zc - w, x1, y + h - 1, zc + w, "air"); a.box(x0, y + h, zc - w + 1, x1, y + h, zc + w - 1, "air")
    for u in range(x0 + 3, x1 - 1, 7): a.box(u, y + 1, zc - w, u, y + h - 1, zc - w, "steel_beam"); a.box(u, y + 1, zc + w, u, y + h - 1, zc + w, "steel_beam"); a.box(u, y + h, zc - w, u, y + h, zc + w, "steel_beam"); a.box(u + 3, y + h, zc, u + 3, y + h, zc, "lamp")
    if rail: [a.box(u, y, zc + s, u, y, zc + s, "rusty_steel") for u in range(x0, x1 + 1) for s in (-1, 1)]
tunnel(33, 90, CZ, rail=True)
a.box(52, S + 1, CZ - 1, 55, S + 2, CZ + 1, "container_yellow"); a.box(53, S + 2, CZ, 54, S + 2, CZ, "air"); a.box(52, S + 1, CZ - 2, 55, S + 3, CZ - 2, "air")     # the little train
# rooms off the tunnel: lockers and boots; the old mine; the control room
a.room(44, S, 31, 58, S + 5, 39, "white_concrete", "checker_tiles", CO); a.box(50, S + 1, 39, 51, S + 3, 39, "air"); [a.box(u, S + 1, 32, u, S + 3, 32, ("light_blue_concrete", "white_concrete")[(u // 2) % 2]) for u in range(45, 58)]; [a.box(u, S + 1, 36, u, S + 1, 36, "yellow_wool") for u in (46, 48, 54)]; a.box(51, S + 5, 35, 51, S + 5, 35, "lamp"); a.box(57, S + 1, 37, 57, S + 1, 37, "crate")
a.room(66, S, 45, 82, S + 6, 58, "white_concrete", "parquet", CO); a.box(71, S + 1, 45, 72, S + 3, 45, "air"); [(a.box(u, S + 1, 50, u + 1, S + 1, 50, "smooth_stone"), a.box(u, S + 2, 50, u, S + 2, 50, "exchange_terminal"), a.box(u, S + 1, 48, u, S + 1, 48, "blue_wool")) for u in (69, 73, 77)]; a.box(67, S + 1, 57, 81, S + 5, 57, "black_concrete")
for i in range(13):                                                 # what the eyes saw last: a ring
    for j in range(5): q = np.hypot((i - 6) / 1.6, (j - 2) * 1.0); (a.box(68 + i, S + 1 + j, 57, 68 + i, S + 1 + j, 57, "amber_lamp" if (i * 5 + j * 3) % 4 else "azure_lamp") if 1.6 < q < 2.7 else None)
a.box(74, S + 6, 52, 74, S + 6, 52, "lamp"); a.box(80, S + 1, 47, 81, S + 3, 47, "bookshelf")
pts = [(62, 40), (62, 30), (68, 22), (78, 18), (88, 12)]              # the old mine: rough, dark, timbered, with something still in the walls
for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
    for k in np.arange(0, 1.01, 0.04): u, v = x0 + (x1 - x0) * k, z0 + (z1 - z0) * k; q = 2.3 + 0.8 * np.sin(u * 1.3 + v); s, X, Y, Z = a.near(u, S + 2, v, 4, 4); d = np.sqrt((X - u) ** 2 + ((Y - S - 2) * 0.9) ** 2 + (Z - v) ** 2); a.v[s][(d < q + 1.2) & (a.v[s] == 0)] = V("stone"); a.v[s][(d < q) & (Y > S)] = 1
for (u, v) in pts[1:-1]: a.box(u - 2, S + 1, v, u - 2, S + 3, v, "spruce_log"); a.box(u + 2, S + 1, v, u + 2, S + 3, v, "spruce_log"); a.box(u - 2, S + 4, v, u + 2, S + 4, v, "spruce_log"); a.box(u - 1, S + 3, v, u - 1, S + 3, v, "lantern")
s, X, Y, Z = a.near(90, S + 2, 11, 7, 5); d = np.sqrt(((X - 90) / 6) ** 2 + ((Y - S - 2) / 4) ** 2 + ((Z - 11) / 5) ** 2); a.v[s][(d < 1.35) & (a.v[s] == 0)] = V("stone"); a.v[s][(d >= 1) & (d < 1.35) & (noise3(W, H, D, 3, "ore")[s] > 0.62)] = V("silver_ore"); a.v[s][(d >= 1) & (d < 1.35) & (noise3(W, H, D, 3, "or2")[s] > 0.72)] = V("quartz_ore"); a.v[s][(d < 1) & (Y > S)] = 1; [a.box(90 + i, S + 1, 11 + j, 90 + i, S + 1 + h, 11 + j, "crystal_cluster" if h == 0 else "rose_quartz") for i, j, h in ((3, 2, 1), (-3, -2, 0), (1, -3, 2), (4, -1, 0))]
# the tank
RR = np.hypot(a.X[:, 0, :] - CX, a.Z[:, 0, :] - CZ)
for y in range(B - 2, TOP + 12):
    e = R if y <= TOP else R * np.sqrt(max(0, 1 - ((y - TOP) / 10.5) ** 2)); L = a.v[:, y]; L[(RR <= e + 2.4)] = V(CO) if y < TOP + 11 else V("stone"); L[RR <= e] = 1 if B <= y < TOP + 10 else V(CO)
for t in np.arange(0, 2 * np.pi, 1 / (R * 1.6)):                      # golden eyes, one every other block, all the way round
    u, v = round(CX + (R + 0.7) * np.cos(t)), round(CZ + (R + 0.7) * np.sin(t))
    for y in range(B, TOP + 1): a.v[u, y, v] = V("gold_block" if (y + int(t * R)) % 2 == 0 else "steel_beam" if (y - B) % 10 == 9 else "bronze_block")
    if int(t * R * 1.6) % 5 == 0: [a.v.__setitem__((u, y, v), V("amber_lamp")) for y in range(B + 3 + int(t * R) % 3, TOP, 7)]
for y in range(TOP + 1, TOP + 11):
    e = R * np.sqrt(max(0, 1 - ((y - TOP) / 10.5) ** 2)); L = a.v[:, y]; m = (RR > e) & (RR <= e + 2) & (a.v[:, y] > 2); i = (a.X[:, 0, :] + a.Z[:, 0, :] + y).astype(int) % 2 == 0; L[m & i] = V("gold_block"); L[m & ~i] = V("bronze_block")
fl = RR <= R; gi = (a.X[:, 0, :] + a.Z[:, 0, :]).astype(int) % 2 == 0; a.v[:, B - 1][fl & gi] = V("gold_block"); a.v[:, B - 1][fl & ~gi] = V("bronze_block"); a.v[:, B - 1][fl & (a.X[:, 0, :].astype(int) % 6 == 0) & (a.Z[:, 0, :].astype(int) % 6 == 0)] = V("amber_lamp")
for y in range(B, WL + 1): a.v[:, y][fl] = V("water")
# the walk round the inside, level with the tunnel, and a stair down to the water
g0 = (RR <= R) & (RR > R - 3.2); a.v[:, S][g0] = V("metal_grate"); q = (RR <= R - 3.2) & (RR > R - 4.1); a.v[:, S + 1][q] = V("steel_beam"); tunnel(84, 91, CZ); a.box(86, S + 1, CZ - 2, 93, S + 4, CZ + 2, "air"); a.box(88, S, CZ - 2, 93, S, CZ + 2, "metal_grate")
for k in range(S - WL + 1):                                          # down, following the wall
    t = np.pi * 0.5 + k * 0.085; y = S - k
    for e in np.arange(R - 6.6, R - 3.9, 0.4):
        for dt in (0, 0.04): u, v = round(CX + e * np.cos(t + dt)), round(CZ + e * np.sin(t + dt)); a.box(u, y, v, u, y, v, "metal_grate"); a.box(u, y + 1, v, u, y + 4, v, "air")
t = np.pi * 0.5; [a.box(round(CX + e * np.cos(t)) + s, S, round(CZ + e * np.sin(t)), round(CX + e * np.cos(t)) + s, S, round(CZ + e * np.sin(t)), "metal_grate") or a.box(round(CX + e * np.cos(t)) + s, S + 1, round(CZ + e * np.sin(t)), round(CX + e * np.cos(t)) + s, S + 3, round(CZ + e * np.sin(t)), "air") for e in np.arange(R - 6.6, R - 2, 0.5) for s in (-1, 0)]
t = np.pi * 0.5 + (S - WL) * 0.085; [a.box(round(CX + e * np.cos(t + dt)), WL, round(CZ + e * np.sin(t + dt)), round(CX + e * np.cos(t + dt)), WL, round(CZ + e * np.sin(t + dt)), "metal_grate") for e in np.arange(R - 7, R, 0.4) for dt in np.arange(0, 0.3, 0.05)]
u, v = round(CX + 8 * np.cos(t + 0.3)), round(CZ + 8 * np.sin(t + 0.3)); a.box(u - 2, WL, v - 1, u + 2, WL, v + 1, "yellow_wool"); a.box(u - 2, WL + 1, v - 1, u + 2, WL + 1, v + 1, "yellow_wool"); a.box(u - 1, WL + 1, v, u + 1, WL + 1, v, "air")          # the raft
# the island, and what keeps the eyes busy
a.cyl(CX, B, CZ, 1.6, WL - 1, "steel_beam"); a.cyl(CX, WL, CZ, 4.4, WL, "white_concrete"); a.cyl(CX, WL + 1, CZ, 1.2, WL + 2, "steel_beam"); a.dome(CX, WL + 6, CZ, 2.7, "light_blue_glass", up=False); a.dome(CX, WL + 6, CZ, 1.6, "azure_lamp", up=False); [a.line((CX + 3.6 * np.cos(t), WL + 1, CZ + 3.6 * np.sin(t)), (CX + 1.5 * np.cos(t), WL + 9, CZ + 1.5 * np.sin(t)), "steel_beam", 0.3) for t in (0.8, 2.9, 5.0)]
# outside: gate, bus that brought the shifts, hut, a few cedars
x, z = 8, CZ; [a.box(x, S + 1, z + s * 5, x, S + 7, z + s * 5, "red_concrete") for s in (-1, 1)]; a.box(x, S + 6, z - 5, x, S + 6, z + 5, "red_concrete"); a.box(x, S + 8, z - 7, x, S + 8, z + 7, "black_concrete"); a.box(x, S + 9, z - 7, x, S + 9, z - 7, "black_concrete"); a.box(x, S + 9, z + 7, x, S + 9, z + 7, "black_concrete")
a.box(16, S + 1, 52, 27, S + 4, 55, "light_blue_concrete"); a.box(16, S + 3, 52, 27, S + 3, 55, "grey_glass"); a.box(17, S + 2, 53, 26, S + 3, 54, "air"); [a.box(u, S + 1, v, u, S + 1, v, "black_concrete") for u in (18, 25) for v in (52, 55)]; a.box(20, S + 1, 52, 21, S + 3, 52, "air"); a.box(16, S + 4, 52, 27, S + 4, 55, WS); a.box(20, S + 1, 53, 21, S + 1, 54, "grey_concrete")
a.room(14, S, 28, 24, S + 4, 35, "spruce_planks", "parquet"); a.gable(14, S + 5, 28, 24, 35, "slate_roof", "spruce_planks", "x", 1, 1); a.box(18, S + 1, 35, 19, S + 3, 35, "air"); a.box(21, S + 2, 35, 22, S + 3, 35, "cottage_window_lit"); a.box(15, S + 1, 29, 16, S + 1, 29, "red_wool"); a.box(23, S + 1, 29, 23, S + 1, 29, "furnace"); a.box(18, S + 4, 31, 18, S + 4, 31, "lantern")
[a.pine(u, S + 1, v, 9 + (u + v) % 5) for u, v in ((7, 29), (30, 29), (6, 57), (31, 57), (12, 58))]; [a.lamp(u, S + 1, v, 4, GS, "street_lantern") for u, v in ((14, 37), (26, 47))]
for j in range(8): a.box(4 - j, S - j - 6, CZ - 3, 4 - j, S - j, CZ + 3, "path_stones") if 4 - j >= 0 else None

p.chest(a, CX + 3, WL + 1, CZ, "ancient", "vault"); p.chest(a, 80, S + 1, 56 - 1, "science", "chest"); p.chest(a, 91, S + 1, 9, "industrial", "chest"); p.chest(a, 46, S + 1, 33, "settlement", "crate")
p.pad(18, 14, y=112, at=(-57, 1))
