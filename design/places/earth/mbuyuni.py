"""Mbuyuni, the place of the baobab: a market town where three roads cross on the savanna. Round houses with painted walls, granaries on stone feet,
a long market roof, a well that runs on sunlight, a bush plane that is always about to leave, and a tree older than any of it with a room inside."""
from land import *

p = Place("earth_mbuyuni", "Mbuyuni", "earth", lat=-2.40, lon=34.80, shift=(-20, 10), r=122, kind="settlement", loot="settlement", lights=12,
          text="Prices are agreed under the tree. What was said under the tree is not repeated on the road.")
W, D, H, S = 196, 176, 64, 12
a = p.piece("town", W, H, D, sit="fixed", y=109 - S, base="stone"); a.either = True
V, r = p.num, rng("mbuyuni")
def hills(X, Z): return 17 * ease(1.15 - np.hypot((X - 148) / 24, (Z - 42) / 20)) + 4 * noise2(W, D, 30, "mb") * ease((np.hypot(X - 92, Z - 92) - 50) / 30)
g = Land(p, a, S, "mbuyuni", hills, edge=9, rough=30, soft=18); X, Z = g.X, g.Z
RD = "red_sand"
g.trail([(8, 104), (40, 100), (74, 96), (112, 92), (150, 98), (188, 110)], 3.2, RD); g.trail([(74, 96), (66, 70), (70, 44), (62, 14)], 2.8, RD); g.trail([(112, 92), (126, 72), (140, 62)], 1.8, RD); g.trail([(96, 94), (100, 124), (92, 150)], 2, RD); g.trail([(60, 98), (52, 122), (40, 140)], 1.8, RD)
bao = g.plot(82, 76, 24, 15, 0, name=RD); mk = g.plot(80, 101, 15, 34, 1, name=RD); strip = g.plot(112, 128, 74, 20, 0, y=S, name="coarse_dirt"); kr = g.plot(22, 112, 24, 22, 0); sc = g.plot(28, 76, 24, 13, 1, name=RD); wl = g.plot(110, 100, 14, 12, 1, name=RD)
huts = [(57, 82, 5, "e"), (28, 60, 6, "s"), (44, 56, 5, "e"), (32, 44, 5, "e"), (48, 36, 6, "e"), (84, 54, 6, "w"), (84, 34, 5, "w"), (98, 40, 6, "s"), (112, 56, 5, "e"), (106, 74, 6, "s"), (130, 80, 6, "s"), (146, 82, 5, "s"), (164, 88, 6, "s"), (132, 110, 6, "n"), (148, 114, 5, "n"), (54, 114, 6, "e"), (64, 128, 5, "w"), (58, 146, 6, "n"), (76, 148, 5, "e"), (18, 92, 5, "s"), (114, 24, 6, "s"), (82, 18, 5, "w")]
Yh = [g.plot(x - q - 1, z - q - 1, 2 * q + 3, 2 * q + 3, 1, name=RD) for x, z, q, f in huts]
g.done(grass="savanna_grass")
DR = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}
EARTH = ("clay", "red_claystone", "plaster_ochre", "umber_claystone", "cream_claystone"); PAT = ("plaster_white", "black_wool", "red_claystone", "container_blue", "yellow_wool")

def hut(x, z, R, f, y, k):
    """Round earth walls, each with its own painted pattern, and a thatch roof that nearly touches the ground."""
    c, u, w, e = EARTH[k % 5], PAT[k % 5], PAT[(k + 2) % 5], PAT[(k * 3 + 1) % 5]; h = 4 + k % 2
    a.cyl(x, y, z, R + 0.4, y, "clay"); a.cyl(x, y + 1, z, R, y + h, c); a.cyl(x, y + 1, z, R - 1, y + h, "air")
    for q in range(x - R - 1, x + R + 2):
        for v in range(z - R - 1, z + R + 2):
            if a.v[q, y + 1, v] != V(c): continue
            t = int(round((np.arctan2(v - z, q - x) + np.pi) * R))
            for j in range(1, h + 1):
                m = {0: (t + j) % 4 == 0, 1: j == 2 or (j == 3 and t % 2), 2: abs(t % 6 - 3) == j - 1, 3: (t // 2 + j) % 2 == 0 and j > 1, 4: j in (1, h) or t % 5 == 0}[k % 5]
                if m: a.v[q, y + j, v] = V((u if (t + j) % 3 else w) if k % 2 else (w if j % 2 else e))
    dx, dz = DR[f]; a.box(x + dx * (R - 1), y + 1, z + dz * (R - 1), x + dx * (R + 1), y + 3, z + dz * (R + 1), "air"); a.cone(x, y + h + 1, z, R + 2.2, y + h + R + 3, "thatch", 0.4); a.cone(x, y + h, z, R - 0.8, y + h + R, "air", 0.2); a.box(x, y + h + R + 3, z, x, y + h + R + 4, z, "spruce_log"); a.box(x, y + 1, z, x, y + h + R, z, "acacia_log") if R > 5 else None
    a.box(x - dz * (R - 2) - dx, y + 1, z - dx * (R - 2) - dz, x - dz * (R - 2) - dx * 2, y + 1, z - dx * (R - 2) - dz * 2, ("red_wool", "blue_wool", "orange_wool", "yellow_wool")[k % 4]); a.box(x + dz * (R - 2), y + 1, z + dx * (R - 2), x + dz * (R - 2), y + 1, z + dx * (R - 2), ("crate", "barrel", "furnace", "crafting_table")[k % 4]); a.box(x - dx * (R - 2), y + h, z - dz * (R - 2), x - dx * (R - 2), y + h, z - dz * (R - 2), "lantern")
    a.box(x - dz * R, y + 2, z - dx * R, x - dz * R, y + 2, z - dx * R, "air") if k % 3 == 0 else None
for k, ((x, z, q, f), y) in enumerate(zip(huts, Yh)): hut(x, z, q, f, y, k)
for x, z in ((36, 66), (54, 66), (92, 26), (118, 64), (140, 92), (154, 94), (48, 128), (68, 140), (106, 30)):               # granaries on feet, with a hat you can lift
    y = g.y(x, z); [a.box(x + s, y + 1, z + e, x + s, y + 2, z + e, "stone") for s in (-1, 1) for e in (-1, 1)]; a.cyl(x, y + 3, z, 2.2, y + 7, "clay"); a.cyl(x, y + 5, z, 2.3, y + 5, PAT[(x + z) % 5]); a.cone(x, y + 8, z, 3.4, y + 11, "thatch", 0.3)
# the baobab: a trunk eleven across, a door in it, a floor halfway, a crown of small rounds
x, z, y = 94, 82, bao; hb = 24
for q in range(hb): R = 5.6 + 1.5 * np.exp(-q / 2.5) - 0.7 * np.sin(q / hb * np.pi) + (0.8 if q > hb - 4 else 0); a.cyl(x, y + q, z, R, y + q, "worn_limestone" if q % 7 == 3 else "driftwood")
a.cyl(x, y + 1, z, 3.9, y + hb - 3, "air"); a.cyl(x, y, z, 4, y, "clay"); a.box(x - 1, y + 1, z + 3, x + 1, y + 4, z + 8, "air"); a.cyl(x, y + 11, z, 3.9, y + 11, "acacia_planks"); a.box(x + 3, y + 13, z - 1, x + 7, y + 15, z + 1, "air"); a.box(x + 5, y + 12, z - 2, x + 9, y + 12, z + 2, "acacia_planks"); [a.box(x + 9, y + 13, z + v, x + 9, y + 13, z + v, "acacia_log") for v in range(-2, 3)]; a.box(x + 5, y + 12, z - 1, x + 5, y + 12, z + 1, "acacia_planks"); a.spiral(x, z, y, y + 11, "acacia_planks", 1, "acacia_log", floors=(y + 11,))
for q in range(9):
    t = q * 0.698 + 0.2; L = 9 + q % 3 * 3; u, v, w = round(x + L * np.cos(t)), y + hb + 3 + q % 4, round(z + L * np.sin(t)); a.line((x + 3 * np.cos(t), y + hb - 2, z + 3 * np.sin(t)), (u, v, w), "driftwood", 1.1)
    for e in (-0.45, 0.4): u2, v2, w2 = round(u + 4 * np.cos(t + e)), v + 2 + q % 2, round(w + 4 * np.sin(t + e)); a.line((u, v, w), (u2, v2, w2), "driftwood", 0.4); a.cyl(u2, v2 + 1, w2, 2.6, v2 + 1, "acacia_leaves"); a.cyl(u2, v2 + 2, w2, 1.5, v2 + 2, "acacia_leaves")
[a.box(u, y + 1, v, u, y + 1, v, "polished_granite") for u, v in ((84, 78), (84, 82), (84, 86), (88, 89), (100, 89), (104, 86), (104, 82))]; [a.box(round(x + 7 * np.cos(t)), y + 8 + int(3 * np.sin(t * 3)), round(z + 7 * np.sin(t)), round(x + 7 * np.cos(t)), y + 8 + int(3 * np.sin(t * 3)), round(z + 7 * np.sin(t)), "paper_lantern") for t in np.arange(7) * 0.9 if a.v[round(x + 7 * np.cos(t)), y + 8 + int(3 * np.sin(t * 3)), round(z + 7 * np.sin(t))] == 1]
# the long market: posts, a painted beam, cloth and baskets, everyone gone for lunch
x, z, y = 80, 101, mk; [a.box(u, y + 1, v, u, y + 5, v, "acacia_log") for u in (x, x + 14) for v in range(z, z + 34, 6)]; [a.box(u, y + 6, z, u, y + 6, z + 33, PAT[k]) for k, u in enumerate((x, x + 14))]; [a.box(x - 2 + q, y + 7 + q // 2, z - 1, x + 16 - q, y + 7 + q // 2, z + 34, "thatch") for q in range(0, 9, 1)]; a.box(x + 1, y + 6, z + 1, x + 13, y + 6, z + 32, "air")
for q in range(10): u = x + 2 + (q % 2) * 8; v = z + 1 + (q // 2) * 6; a.box(u, y + 1, v, u + 3, y + 1, v + 2, ("red_wool", "acacia_planks", "blue_wool", "acacia_planks", "yellow_wool", "orange_wool", "acacia_planks", "pink_wool", "green_wool", "lilac_wool")[q]); a.box(u, y + 2, v + 1, u + q % 3, y + 2, v + 1, ("crate", "orange_wool", "barrel", "hay_bale", "green_wool")[q % 5])
[a.box(x + 7, y + 6, v, x + 7, y + 6, v, "lantern") for v in range(z + 4, z + 32, 8)]
# the school with a painted front, a map of the world on the wall
x, z, y = 28, 76, sc; a.room(x, y, z, x + 23, y + 5, z + 9, "plaster_blue", "old_concrete", "old_steel"); a.walls(x, y + 1, z, x + 23, y + 1, z + 9, "plaster_white"); [a.box(u, y + 1, z + 9, u, y + 3, z + 9, "air") for u in (x + 5, x + 17)]; a.windows(x + 2, y + 3, z, x + 21, y + 4, z + 9, "cottage_window", 1, 2, 3, 9); [a.box(u, y + 6, z - 1, u, y + 6, z + 10, "old_steel") for u in range(x - 1, x + 25)]; [a.box(x + 1 + u, y + 1, z + 3 + v, x + 2 + u, y + 1, z + 3 + v, "acacia_planks") for u in range(0, 18, 4) for v in (0, 3)]; a.box(x + 22, y + 2, z + 2, x + 22, y + 4, z + 6, "slate"); a.box(x + 9, y + 2, z + 10, x + 14, y + 4, z + 10, "container_blue"); [a.box(x + 9 + u, y + 2 + v, z + 10, x + 9 + u, y + 2 + v, z + 10, "green_wool") for u, v in ((0, 2), (1, 2), (1, 1), (3, 2), (3, 1), (4, 2), (5, 1), (3, 0))]; a.box(x + 12, y + 5, z + 4, x + 12, y + 5, z + 4, "lamp")
# the well: panels, a tank on legs, a trough
x, z, y = 110, 100, wl; a.cyl(x + 3, y + 1, z + 5, 2, y + 1, "brick_block"); a.box(x + 3, y + 1, z + 5, x + 3, y + 1, z + 5, "water"); solar(a, x + 7, y + 2, z + 1, 6, 6); [a.box(u, y + 1, v, u, y + 1, v, "old_steel") for u in (x + 7, x + 12) for v in (z + 1, z + 6)]; [a.box(x + s, y + 1, z + 8 + e, x + s, y + 6, z + 8 + e, "old_steel") for s in (1, 4) for e in (0, 3)]; a.box(x, y + 7, z + 7, x + 5, y + 7, z + 12, "old_steel"); a.cyl(x + 2.5, y + 8, z + 9.5, 2.6, y + 11, "container_blue"); a.box(x + 7, y + 1, z + 9, x + 12, y + 1, z + 11, "stone"); a.box(x + 8, y + 1, z + 10, x + 11, y + 1, z + 10, "water")
# thorn fence, cattle that left, the airstrip and its plane
for t in np.arange(0, 2 * np.pi, 0.05):
    u, v = round(34 + 11 * np.cos(t)), round(123 + 10 * np.sin(t))
    if not (abs(t - 0.0) < 0.22 or t > 6.1): y = g.y(u, v); a.box(u, y + 1, v, u, y + 1 + int(t * 9) % 2, v, "dead_bush" if int(t * 20) % 5 == 0 else "acacia_log")
[a.box(u, kr + 1, v, u + 1, kr + 1, v + 1, "hay_bale") for u, v in ((28, 118), (38, 128))]; a.box(32, kr + 1, 120, 35, kr + 1, 120, "stone")
y = S; [a.box(u, y + 1, v, u, y + 1, v, "plaster_white") for u in range(114, 186, 9) for v in (129, 146) if g.town[u, v]]
x, z = 134, 137; [a.box(x + s, y + 1, z + e, x + s, y + 2, z + e, "black_iron") for s, e in ((1, -2), (1, 2), (14, 0))]; a.box(x - 1, y + 3, z - 1, x + 7, y + 5, z + 1, "container_yellow"); a.box(x + 8, y + 4, z - 1, x + 12, y + 5, z + 1, "container_yellow"); a.box(x + 13, y + 5, z, x + 16, y + 5, z, "container_yellow"); a.box(x + 15, y + 5, z, x + 16, y + 9, z, "container_red"); a.box(x + 14, y + 6, z - 3, x + 16, y + 6, z + 3, "container_yellow"); a.box(x + 1, y + 6, z - 12, x + 4, y + 6, z + 12, "container_yellow"); a.box(x + 1, y + 6, z - 12, x + 4, y + 6, z - 11, "container_red"); a.box(x + 1, y + 6, z + 11, x + 4, y + 6, z + 12, "container_red"); a.box(x, y + 5, z - 1, x, y + 5, z + 1, "glass"); a.box(x + 1, y + 4, z - 1, x + 5, y + 5, z + 1, "air"); a.box(x + 1, y + 5, z - 1, x + 2, y + 5, z - 1, "glass"); a.box(x + 3, y + 3, z + 2, x + 4, y + 3, z + 2, "metal_grate"); a.box(x + 3, y + 1, z + 3, x + 4, y + 2, z + 3, "crate"); a.box(x + 5, y + 1, z + 3, x + 5, y + 1, z + 3, "crate"); a.box(x - 2, y + 4, z, x - 2, y + 4, z, "black_iron"); a.box(x - 3, y + 2, z, x - 3, y + 6, z, "driftwood"); plane = (x + 5, y + 4, z)
x, z = 174, 130; a.box(x, y + 1, z, x, y + 8, z, "white_steel"); a.box(x + 1, y + 7, z, x + 4, y + 8, z, "orange_wool")
# the rocks: a pile of giants, a cave between them, a chair with the best view there is
def rock(x, y, z, R, q): xx, yy, zz = np.arange(W)[:, None, None] - x, np.arange(H)[None, :, None] - y, np.arange(D)[None, None, :] - z; a.v[(xx / R) ** 2 + (yy / (R * q)) ** 2 + (zz / R) ** 2 < 1 + 0 * xx * yy * zz] = V("granite")
yk = g.y(148, 42); [rock(x, yk + e, z, R, q) for x, z, e, R, q in ((142, 38, 2, 6, 1.0), (154, 40, 1, 7, 0.8), (148, 48, 0, 6, 0.8), (148, 38, 9, 6, 0.6), (158, 50, -2, 5, 0.9), (138, 49, -3, 4, 0.9))]
a.box(146, yk + 1, 41, 150, yk + 4, 54, "air"); a.box(146, yk, 41, 150, yk, 54, "red_sand"); [(a.box(146, min(yk, g.y(148, 54 + j)), 54 + j, 150, yk - j, 54 + j, "red_sand"), a.box(146, yk - j + 1, 54 + j, 150, yk - j + 4, 54 + j, "air")) if g.y(148, 54 + j) <= yk - j else None for j in range(20)]; a.box(146, yk + 1, 34, 150, yk + 4, 44, "air"); a.box(146, yk, 34, 150, yk, 44, "red_sand"); a.box(146, yk + 2, 36, 146, yk + 2, 36, "torch"); [a.box(150, yk + 2 + q, 36 + q * 2, 150, yk + 2 + q, 36 + q * 2, ("red_claystone", "black_wool", "red_claystone")[q]) for q in range(3)]
def bush(x, y, z, k):
    if k % 3 == 0:                                                  # flat-topped acacias
        h = 5 + k % 4; s = 1 if k % 2 else -1; a.line((x, y, z), (x + s * 2, y + h, z), "acacia_log", 0.4); a.cyl(x + s * 2, y + h + 1, z, 3.2 + k % 3, y + h + 1, "acacia_leaves"); a.cyl(x + s * 2, y + h + 2, z, 2, y + h + 2, "acacia_leaves"); (a.line((x + s, y + h - 2, z), (x - s * 3, y + h, z + 2), "acacia_log", 0.3), a.cyl(x - s * 3, y + h + 1, z + 2, 2.2, y + h + 1, "acacia_leaves")) if k % 2 else None
    elif k % 3 == 1: a.box(x, y, z, x, y, z, "dead_bush")
    else: a.cone(x, y, z, 1.5, y + 2 + k % 3, "red_claystone", 0.4)            # termite towers
g.scatter(95, bush, gap=2); i, k = np.nonzero(g.town & ~g.taken & (r.random((W, D)) < 0.22))
for u, v in zip(i, k): a.v[u, g.H[u, v] + 1, v] = V(("dry_grass", "tall_grass", "dry_grass", "amber_grass")[(u * 3 + v) % 4]) if a.v[u, g.H[u, v] + 1, v] == 1 else a.v[u, g.H[u, v] + 1, v]
for u, v in ((70, 90), (108, 88), (78, 98), (62, 50), (142, 92), (96, 118)): a.lamp(u, g.y(u, v) + 1, v, 4, "acacia_log")

p.chest(a, 96, bao + 12, 80, "wild", "vault"); p.chest(a, *plane, "settlement", "chest"); p.chest(a, 28 + 21, sc + 1, 76 + 8, "ruin_common", "crate"); p.chest(a, 148, yk + 1, 35, "wild", "chest"); p.chest(a, huts[8][0] + 2, Yh[8] + 1, huts[8][1] - 2, "settlement", "chest")
p.pad(72, 28, y=109, at=(0, 2)); p.pad(46, 24, y=109, at=(-44, 4)); p.pad(46, 24, y=109, at=(46, 10)); p.pad(40, 22, y=109, at=(0, -48))
a.homely("acacia")
