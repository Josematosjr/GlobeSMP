"""Boca do Sol: a river town on legs. Painted boards, walkways instead of streets, a market that floats, a steamer that did not,
and behind the first trees the small opera house a rubber baron built for one singer who never came."""
from land import *

p = Place("earth_boca_do_sol", "Boca do Sol", "earth", lat=-4.0, lon=-62.0, shift=(-34, 0), r=122, kind="settlement", loot="settlement", lights=16,
          text="High water is marked on every door. The marks go up the stairs.")
W, D, H, S = 200, 170, 66, 14
a = p.piece("town", W, H, D, sit="fixed", y=98 - S, base="stone"); a.either = True
V, r = p.num, rng("boca"); SEA = S - 2; CX, CZ = W // 2, D // 2
mid = lambda z: CX - 24 + 0.42 * (z - CZ) + 6 * np.sin(z / 21.0); half = lambda z: 21 + 12 * np.exp(-((z - CZ) / 40.0) ** 2)
def hills(X, Z): return 5 * noise2(W, D, 30, "bo") * ease((np.abs(X - mid(Z)) - half(Z) - 14) / 30)
g = Land(p, a, S, "boca", hills, edge=9, rough=26, soft=18); X, Z = g.X, g.Z
off = np.abs(X - mid(Z)) - half(Z) + 3 * (noise2(W, D, 9, "bank") - 0.5); river = off < 0; g.F[river] = -3 - np.minimum(7, -off[river] / 2.2); shore = (off >= 0) & (off < 5); g.F[shore] = np.round(-2 + off[shore] / 2.5); g.taken |= off < 5
op = g.plot(150, 58, 34, 46, 1, y=S + 1, wall="limestone_bricks", name="worn_limestone"); g.trail([(int(mid(78)) + 36, 80), (128, 80), (150, 80)], 2.6, "worn_limestone"); g.trail([(int(mid(120)) + 34, 122), (140, 126), (160, 130)], 1.8, "coarse_dirt"); g.trail([(int(mid(36)) + 30, 38), (112, 34), (140, 30)], 1.8, "coarse_dirt")
g.done(grass="jungle_grass")
for u, v in zip(*np.nonzero((off < 5) & g.town)): h = g.H[u, v]; a.v[u, h - 1:h + 1, v] = V("mud"); a.v[u, h + 1:SEA + 1, v] = V("water") if h < SEA else 1
DK = SEA + 4; WD = "driftwood"
def walk(x0, z0, x1, z1, w=1):
    """A walkway on posts, one step wide on either side of its middle."""
    n = max(abs(x1 - x0), abs(z1 - z0)); al = abs(x1 - x0) >= abs(z1 - z0)
    for q in range(n + 1):
        u, v = round(x0 + (x1 - x0) * q / n), round(z0 + (z1 - z0) * q / n); s = (0, w) if al else (w, 0); a.box(u - s[0], DK, v - s[1], u + s[0], DK, v + s[1], WD); a.box(u - s[0], DK + 1, v - s[1], u + s[0], DK + 4, v + s[1], "air")
        if q % 6 == 0: [a.box(u + e * s[0], g.y(u, v), v + e * s[1], u + e * s[0], DK - 1, v + e * s[1], "dark_beam") for e in (-1, 1)]; a.box(u + s[0], DK + 1, v + s[1], u + s[0], DK + 1, v + s[1], "spruce_log"); (a.box(u + s[0], DK + 2, v + s[1], u + s[0], DK + 2, v + s[1], "lantern") if q % 12 == 0 else None)
def stair(x, z, dx, dz, w=1):
    """Down from the deck to land or water."""
    for j in range(8):
        y = DK - j; u, v = x + dx * j, z + dz * j
        if a.v[u, y, v] > 2 and y <= g.y(u, v): break
        if y < SEA: break
        a.box(u - abs(dz) * w, y, v - abs(dx) * w, u + abs(dz) * w, y, v + abs(dx) * w, WD); a.box(u - abs(dz) * w, y + 1, v - abs(dx) * w, u + abs(dz) * w, y + 4, v + abs(dx) * w, "air")
EB = lambda z: int(mid(z) + half(z))
walk(EB(26) - 8, 26, EB(80) - 9, 78); walk(EB(80) - 9, 78, EB(140) - 8, 142); walk(EB(78) - 30, 80, EB(78) + 6, 80, 2); walk(EB(50) - 26, 52, EB(50) + 5, 52); walk(EB(112) - 26, 112, EB(112) + 6, 112)
for z in (80, 52, 112): stair(EB(z) + 6, z, 1, 0, 1)
stair(EB(78) - 30, 82, 0, 1); stair(EB(112) - 24, 113, 0, 1); stair(EB(50) - 24, 51, 0, -1)
PAL = (("plaster_blue", "yellow_wool"), ("yellow_wool", "container_green"), ("container_red", "plaster_white"), ("container_green", "plaster_cream"), ("plaster_white", "container_blue"), ("orange_wool", "plaster_blue"), ("plaster_rose", "container_green"), ("lilac_wool", "yellow_wool"))
def palafita(x, z, w, d, f, k):
    """A house on legs: boards standing up, one long window, a terrace over the water with a hammock, tin or palm above."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); c, t = PAL[k % 8]; y = DK; rf = ("thatch", "container_red", "white_steel", "thatch", "verdigris")[k % 5]; m = w // 2
    b(0, y, 0, w - 1, y, d - 1, WD); b(0, y + 1, 3, w - 1, y + 4, d - 1, c); b(1, y + 1, 4, w - 2, y + 4, d - 2, "air"); [b(u, y + 1, v, u, y + 4, v, t) for u in (0, w - 1) for v in (3, d - 1)]; b(0, y + 4, 3, w - 1, y + 4, 3, t); b(m, y + 1, 3, m, y + 3, 3, "air"); b(2, y + 2, 3, m - 2, y + 3, 3, "air"); b(2, y + 1, 3, m - 2, y + 1, 3, t); b(m + 2, y + 2, 3, w - 3, y + 3, 3, "cottage_window_lit"); [b(e, y + 2, d // 2 + 1, e, y + 3, d // 2 + 2, "cottage_window") for e in (0, w - 1)]
    for u in range(-1, w + 1): q = min(u + 1, w - u); b(u, y + 4 + (q + 1) // 2, -1, u, y + 4 + (q + 1) // 2, d, rf); (b(u, y + 5, 3, u, y + 3 + (q + 1) // 2, 3, c), b(u, y + 5, d - 1, u, y + 3 + (q + 1) // 2, d - 1, c)) if 0 <= u < w and (q + 1) // 2 > 1 else None
    [b(u, y + 1, 0, u, y + 4, 0, "spruce_log") for u in (0, w - 1)]; [b(u, y + 1, 0, u, y + 1, 0, "bamboo_log") for u in range(1, w - 1) if abs(u - m) > 1]; b(1, y + 2, 1, 3, y + 2, 1, ("red_wool", "blue_wool", "orange_wool", "green_wool")[k % 4]); b(w - 2, y + 1, d - 2, w - 2, y + 1, d - 2, "furnace"); b(1, y + 1, d - 2, 2, y + 1, d - 2, ("yellow_wool", "red_wool", "blue_wool")[k % 3]); b(w - 2, y + 1, 5, w - 2, y + 1, 5, ("crate", "barrel")[k % 2]); b(m, y + 4, d // 2 + 1, m, y + 4, d // 2 + 1, "lamp")
    for u, v in ((0, 0), (w - 1, 0), (0, d - 1), (w - 1, d - 1), (m, d - 1), (m, 0)): q = T(u, v); a.box(q[0], max(1, g.y(*q)), q[1], q[0], y - 1, q[1], "dark_beam")
    b(m - 1, y, -2, m + 1, y, -1, WD); b(m - 1, y + 1, -2, m + 1, y + 3, -1, "air"); return T(1, 5)
hs = []
for k, (z, side, w, d) in enumerate(((22, -1, 11, 11), (22, 1, 10, 10), (36, 1, 11, 11), (40, -1, 10, 10), (60, -1, 11, 11), (62, 1, 10, 11), (92, 1, 10, 11), (94, -1, 11, 11), (124, -1, 11, 11), (124, 1, 11, 10), (138, -1, 10, 10))):
    zz = z + w // 2; line = EB(80) - 9; l0 = (EB(26) - 8) + (line - EB(26) + 8) * (zz - 26) / 52 if zz < 78 else line + (EB(140) - 8 - line) * (zz - 78) / 64; x = round(l0) + (3 if side > 0 else -2 - d); hs.append(palafita(x, z, d, w, "w" if side > 0 else "e", k))
# the floating market: rafts and canoes with fruit, cloth and one with a stove
for k, (u, v) in enumerate(((-34, 66), (-40, 74), (-36, 88), (-44, 96), (-30, 98), (-46, 62), (-42, 84))):
    x = EB(80) + u; c = ("container_red", "container_green", "plaster_blue", "yellow_wool", "orange_wool", "plaster_white", "container_blue")[k]; boat(a, x, SEA, v, 9, "z" if k % 2 else "x", c); q = (x, v + 4) if k % 2 else (x + 4, v); a.box(q[0], SEA + 1, q[1], q[0], SEA + 1, q[1], ("orange_wool", "green_wool", "crate", "yellow_wool", "pink_wool", "barrel", "red_wool")[k])
x = EB(80) - 37; a.box(x - 3, SEA + 1, 77, x + 5, SEA + 1, 83, WD); [a.box(u, SEA + 2, v, u, SEA + 5, v, "bamboo_log") for u in (x - 3, x + 5) for v in (77, 83)]; a.box(x - 4, SEA + 6, 76, x + 6, SEA + 6, 84, "gold_awning"); [a.box(x - 2 + q * 2, SEA + 2, 78, x - 2 + q * 2, SEA + 2, 78, ("orange_wool", "yellow_wool", "green_wool", "crate")[q]) for q in range(4)]; a.box(x + 6, SEA + 2, 79, x + 6, SEA + 3, 81, WD); a.box(x + 6, SEA + 2, 79, x + 6, SEA + 2, 81, WD)
# the chapel, on its own raft, painted like the sky
x, z = EB(46) - 40, 46; a.box(x - 2, SEA + 1, z - 2, x + 9, SEA + 1, z + 15, WD); a.box(x - 2, SEA, z - 2, x + 9, SEA, z + 15, "barrel"); a.room(x, SEA + 1, z, x + 7, SEA + 7, z + 12, "plaster_blue", WD); a.box(x + 1, SEA + 7, z + 1, x + 6, SEA + 7, z + 11, "air"); a.gable(x, SEA + 8, z, x + 7, z + 12, "plaster_white", "plaster_blue", "z", 1, 1); a.box(x + 3, SEA + 2, z + 12, x + 4, SEA + 4, z + 12, "air"); a.box(x + 2, SEA + 11, z + 10, x + 5, SEA + 15, z + 13, "plaster_white"); a.box(x + 3, SEA + 12, z + 10, x + 4, SEA + 14, z + 13, "air"); a.hip(x + 2, SEA + 16, z + 10, x + 5, z + 13, "container_blue", 0, 1); a.box(x + 3, SEA + 14, z + 11, x + 3, SEA + 14, z + 11, "gold_block"); [a.box(x + 1, SEA + 2, v, x + 2, SEA + 2, v, "oak_planks") or a.box(x + 5, SEA + 2, v, x + 6, SEA + 2, v, "oak_planks") for v in (z + 5, z + 8)]; a.box(x + 3, SEA + 2, z + 1, x + 4, SEA + 2, z + 1, "polished_marble"); [a.box(e, SEA + 4, v, e, SEA + 5, v, ("yellow_glass", "red_glass")[v % 2]) for e in (x, x + 7) for v in (z + 3, z + 6, z + 9)]; a.box(x + 3, SEA + 7, z + 6, x + 3, SEA + 7, z + 6, "lantern"); walk(x + 9, 52, EB(50) - 26, 52); a.box(x + 8, SEA + 2, 50, x + 11, DK - 1, 54, "air"); [a.box(x + 8 + j, SEA + 1 + j, 51, x + 8 + j, SEA + 1 + j, 53, WD) for j in range(4)]; [a.box(x + 8 + j, SEA + 2 + j, 51, x + 8 + j, SEA + 6 + j, 53, "air") for j in range(4)]
# the steamer, three decks high, on her side of the river with her back broken
x, z = EB(122) - 52, 116; L = 34
def deck(y0, x0, x1, w, c): a.box(x0, y0, z - w, x1, y0, z + w, c)
for q in range(L): w = 4 if 3 < q < L - 3 else 2 + min(q, L - 1 - q) // 2; sag = -2 if q > 20 else 0; a.box(x + q, SEA - 3 + sag, z - w, x + q, SEA + 1 + sag, z + w, "plaster_white"); a.box(x + q, SEA - 2 + sag, z - w + 1, x + q, SEA + 1 + sag, z + w - 1, "air"); a.box(x + q, SEA + 2 + sag, z - w, x + q, SEA + 2 + sag, z + w, WD)
for q in range(4, 30):
    sag = -2 if q > 20 else 0; y = SEA + 2 + sag; [a.box(x + q, y + 1, z + e * 3, x + q, y + 3, z + e * 3, "plaster_white" if q % 3 else "cottage_window") for e in (-1, 1)]; a.box(x + q, y + 1, z - 2, x + q, y + 3, z + 2, "air"); a.box(x + q, y + 4, z - 4, x + q, y + 4, z + 4, WD); (a.box(x + q, y + 5, z - 4, x + q, y + 5, z - 4, "container_red"), a.box(x + q, y + 5, z + 4, x + q, y + 5, z + 4, "container_red")) if q % 2 else None
    if 8 < q < 26: [a.box(x + q, y + 5, z + e * 2, x + q, y + 7, z + e * 2, "plaster_cream" if q % 3 else "cottage_window") for e in (-1, 1)]; a.box(x + q, y + 8, z - 3, x + q, y + 8, z + 3, "plaster_white")
[a.box(x + q, SEA + 3 + s, z - 2, x + q, SEA + 5 + s, z + 2, "plaster_white") for q, s in ((4, 0), (29, -2))]; a.box(x + 4, SEA + 3, z - 1, x + 4, SEA + 5, z, "air"); a.box(x + 9, SEA + 7, z - 2, x + 9, SEA + 9, z + 2, "plaster_cream"); a.box(x + 9, SEA + 7, z, x + 9, SEA + 9, z, "air"); [a.box(x + 6 + j, SEA + 3 + j, z + 1, x + 6 + j, SEA + 3 + j, z + 2, WD) for j in range(4)]; [a.box(x + 6 + j, SEA + 4 + j, z + 1, x + 6 + j, SEA + 7 + j, z + 2, "air") for j in range(4)]; a.box(x + 9, SEA + 6, z + 1, x + 10, SEA + 6, z + 2, WD); a.box(x + 9, SEA + 7, z + 1, x + 9, SEA + 9, z + 1, "air"); [a.cyl(x + 14, SEA + 9, z + e, 1.2, SEA + 17, "black_iron") for e in (-2, 2)]; a.box(x + 13, SEA + 15, z - 3, x + 15, SEA + 15, z + 3, "container_red")
for q in range(40): t = q * np.pi / 20; [a.box(round(x + L + 2 + 5 * np.cos(t)), round(SEA + 5 * np.sin(t)), z - 3, round(x + L + 2 + 5 * np.cos(t)), round(SEA + 5 * np.sin(t)), z + 3, "container_red")] if q % 5 == 0 else [a.box(round(x + L + 2 + 5 * np.cos(t)), round(SEA + 5 * np.sin(t)), z + e, round(x + L + 2 + 5 * np.cos(t)), round(SEA + 5 * np.sin(t)), z + e, "container_red") for e in (-3, 3)]
a.box(x + 1, SEA + 2, z - 1, x + 3, SEA + 2, z + 1, WD); a.box(x - 2, SEA + 1, z - 1, x, SEA + 1, z + 1, WD); a.box(x + 10, SEA + 3, z - 2, x + 12, SEA + 3, z - 2, "crate"); steam = (x + 22, SEA + 5, z + 1); a.box(x + 20, SEA + 6, z - 1, x + 21, SEA + 6, z + 1, WD); a.box(x + 21, SEA + 5, z - 1, x + 25, SEA + 7, z + 1, "air"); a.box(x + 18, SEA + 8, z, x + 18, SEA + 8, z, "lantern"); a.box(x + 25, SEA + 3, z, x + 25, SEA + 3, z, "lantern")
# the opera house: pink, white and a dome of gold and green, with the forest in the front row
x, z, y = 152, 60, op; a.room(x + 8, y, z + 2, x + 31, y + 14, z + 40, "plaster_rose", "polished_marble"); a.box(x + 9, y + 14, z + 3, x + 30, y + 14, z + 39, "air"); a.hip(x + 8, y + 15, z + 2, x + 31, z + 40, "roof_tile_red", 1, 1, top=y + 18); a.box(x + 8, y + 1, z + 2, x + 8, y + 14, z + 40, "plaster_rose"); a.walls(x + 7, y + 14, z + 1, x + 32, y + 15, z + 41, "plaster_white")
[a.cyl(x + 3, y, v, 1.3, y + 12, "plaster_white") for v in range(z + 11, z + 33, 5)]; a.box(x + 1, y, z + 9, x + 8, y, z + 33, "polished_marble"); a.box(x + 1, y + 13, z + 9, x + 8, y + 14, z + 33, "plaster_white"); [a.box(x + 1, y + 15 + q, z + 9 + q * 2, x + 8, y + 15 + q, z + 33 - q * 2, "plaster_white" if q % 5 else "plaster_rose") for q in range(6)]; a.box(x, y + 17, z + 20, x, y + 18, z + 22, "gold_block"); [a.box(x - j, y - j if y - j > 0 else 1, z + 11, x - j, y - j, z + 31, "polished_marble") for j in range(0, 2)]
a.box(x + 8, y + 1, z + 19, x + 8, y + 6, z + 23, "air"); [a.box(x + 8, y + 4, v, x + 8, y + 9, v + 1, "yellow_glass") for v in (z + 5, z + 13, z + 28, z + 36)]; [a.box(u, y + 5, e, u + 1, y + 10, e, "cottage_window") for u in range(x + 12, x + 30, 5) for e in (z + 2, z + 40)]
cx, cz, R = x + 19, z + 21, 9; a.cyl(cx, y + 15, cz, R, y + 21, "plaster_white"); a.cyl(cx, y + 14, cz, R - 1, y + 21, "air"); [a.box(round(cx + R * np.cos(t)), y + 18, round(cz + R * np.sin(t)), round(cx + R * np.cos(t)), y + 20, round(cz + R * np.sin(t)), "yellow_glass") for t in np.arange(12) * np.pi / 6]
for q in range(10): R2 = np.sqrt(max(0, 1 - (q / 10) ** 2)) * R; [a.box(i, y + 22 + q, j, i, y + 22 + q, j, ("gold_block", "container_green", "container_green", "yellow_wool", "container_blue", "container_green")[(int((np.arctan2(j - cz, i - cx) + np.pi) * 9) + q) % 6]) for i in range(cx - 10, cx + 11) for j in range(cz - 10, cz + 11) if R2 - 1.5 < np.hypot(i - cx, j - cz) <= R2]
a.cyl(cx, y + 31, cz, 1.4, y + 33, "gold_block"); a.box(cx, y + 34, cz, cx, y + 36, cz, "gold_block")
[a.box(u, y + 1, v, u, y + 1, v, "red_wool") for u in range(x + 11, x + 22, 2) for v in range(z + 9, z + 34) if v not in (z + 20, z + 21, z + 22)]; a.box(x + 24, y + 1, z + 5, x + 30, y + 1, z + 37, "spruce_planks"); a.box(x + 25, y + 2, z + 4, x + 25, y + 12, z + 9, "red_wool"); a.box(x + 25, y + 2, z + 33, x + 25, y + 12, z + 38, "red_wool"); a.box(x + 25, y + 11, z + 4, x + 25, y + 13, z + 38, "red_wool"); a.box(x + 30, y + 2, z + 10, x + 30, y + 9, z + 32, "plaster_blue"); [a.box(x + 30, y + 2, v, x + 30, y + 4 + v % 3, v, "container_green") for v in range(z + 10, z + 33)]; a.box(x + 30, y + 7, z + 15, x + 30, y + 8, z + 16, "yellow_wool")
for e, s in ((z + 3, 1), (z + 39, -1)):                              # boxes for people who came to be seen
    a.box(x + 9, y + 6, e, x + 22, y + 6, e + s * 3, "plaster_white"); a.box(x + 9, y + 7, e + s * 3, x + 22, y + 7, e + s * 3, "gold_block"); [a.box(u, y + 1, e + s * 3, u, y + 5, e + s * 3, "plaster_white") for u in (x + 12, x + 17, x + 22)]; [a.box(u, y + 7, e + s, u, y + 7, e + s, "red_wool") for u in range(x + 11, x + 22, 2)]
[a.box(x + 9, y + 1 + j, z + 12 - j, x + 10, y + 1 + j, z + 12 - j, "polished_marble") for j in range(6)]; [a.box(x + 9, y + 2 + j, z + 12 - j, x + 10, y + 6 + j, z + 12 - j, "air") for j in range(6)]; a.box(x + 9, y + 7, z + 6, x + 10, y + 7, z + 6, "air"); a.tree(x + 14, y + 1, z + 21, 1.4, "mangrove_log", "mangrove_leaves", 3); a.box(x + 13, y, z + 20, x + 15, y, z + 22, "moss_block"); [a.box(u, y + 13, v, u, y + 13, v, "lantern") for u, v in ((x + 11, z + 12), (x + 11, z + 30), (x + 27, z + 14), (x + 27, z + 28))]; a.box(x + 26, y + 1, z + 34, x + 30, y + 1, z + 37, "spruce_planks")
a.vines(0.035, 4, 9, (slice(150, 186), slice(op + 3, op + 34), slice(56, 106)))
# lilies, a tree platform with a rope bridge, the forest
lil = (off < -3) & g.town & (noise2(W, D, 8, "lil") > 0.72); 
for u, v in zip(*np.nonzero(lil)):
    if (u // 2 + v // 2) % 3 == 0 and a.v[u, SEA + 1, v] == 1: a.v[u, SEA + 1, v] = V("lily_pad")
def big(x, y, z, k):
    if k % 9 == 0: h = 16 + k % 5; a.cyl(x, y, z, 1.4, y + h, "mangrove_log"); [a.line((x, y + h - 3, z), (x + 5 * np.cos(t), y + h + 2, z + 5 * np.sin(t)), "mangrove_log", 0.4) for t in (0.4, 1.9, 3.4, 5.0)]; a.cyl(x, y + h + 1, z, 7, y + h + 2, "mangrove_leaves"); a.cyl(x, y + h + 3, z, 5, y + h + 4, "mangrove_leaves"); [a.box(x + s, y, z + e, x + s, y + 2, z + e, "mangrove_log") for s, e in ((2, 0), (-2, 0), (0, 2), (0, -2))]
    elif k % 3 == 0: a.palm(x, y, z, 9 + k % 6, k)
    elif k % 3 == 1: a.tree(x, y, z, 0.9 + k % 5 / 7, "mangrove_log", "mangrove_leaves", k)
    else: a.box(x, y, z, x, y, z, "big_fern")
g.scatter(120, big, gap=2); g.plants(0.2, ("fern", "big_fern", "tall_grass", "orchid", "fern"), where=~g.road)
i, k = np.nonzero(g.town & ~g.road & ~g.taken & (r.random((W, D)) < 0.16))
for u, v in zip(i, k): a.v[u, g.H[u, v] + 1, v] = V(("fern", "big_fern", "tall_grass", "orchid")[(u + v) % 4]) if a.v[u, g.H[u, v] + 1, v] == 1 else a.v[u, g.H[u, v] + 1, v]
x, z = 132, 118; y = g.y(x, z); a.cyl(x, y, z, 2, y + 22, "mangrove_log"); a.cyl(x, y + 12, z, 5, y + 12, WD); a.cyl(x, y + 13, z, 5, y + 16, "air"); a.cyl(x, y + 12, z, 5.4, y + 13, "bamboo_log", inner=4.4); a.cyl(x, y + 13, z, 1.8, y + 22, "mangrove_log"); a.cone(x, y + 17, z, 6, y + 20, "thatch", 1); a.cyl(x, y + 21, z, 7, y + 23, "mangrove_leaves"); a.cyl(x, y + 24, z, 5, y + 25, "mangrove_leaves")
a.box(x + 4, y + 12, z - 1, x + 6, y + 12, z + 1, WD); a.box(x + 4, y + 13, z - 1, x + 6, y + 15, z + 1, "air"); a.cyl(x + 8, y + 1, z, 2, y + 16, "air"); a.cyl(x + 8, y + 12, z, 2.5, y + 12, WD); a.spiral(x + 8, z, y, y + 12, WD, 1, "bamboo_log", floors=(y + 12,))
a.box(x + 3, y + 15, z + 2, x + 3, y + 15, z + 2, "lantern")

p.chest(a, 152 + 29, op + 2, 60 + 35, "ancient", "vault"); p.chest(a, *steam, "shipwreck", "chest"); p.chest(a, hs[4][0], DK + 1, hs[4][1], "settlement", "crate"); p.chest(a, x - 3, y + 13, z - 2, "wild", "chest"); p.chest(a, EB(46) - 40 + 6, SEA + 2, 46 + 1, "settlement", "chest")
p.pad(40, 20, y=98, at=(58, 0)); p.pad(30, 18, y=98, at=(56, 44)); p.pad(30, 18, y=98, at=(44, -46)); p.pad(26, 14, y=98, at=(-72, 34))
a.homely("mangrove")
