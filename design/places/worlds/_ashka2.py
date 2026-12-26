"""Ashka, more of the Black Works: a town on stone columns, sulfur pans in every yellow, a house that breathes steam,
and one thing that was here before the smiths and is still walking."""
import numpy as np
from worlds._draw import Canvas
from worlds._ashka import WALL, IRON, leaning, chimney, gable, cottage, chain_post
from worlds._oruna_old2 import ball, limb


def pillar_town():
    """The ground here is too hot to sleep on, so they built on the tops of the columns and tied them together."""
    c = Canvas(66, 60, 60, down=12)
    n = c.noise(7, 1); S = 5.0
    # every column of the field is a hexagon with its own height
    qx, qz = (2 / 3.0 * c.x) / S, (-1 / 3.0 * c.x + np.sqrt(3) / 3 * c.z) / S; qy = -qx - qz
    rx, ry, rz = np.round(qx), np.round(qy), np.round(qz); dx, dy, dz = np.abs(rx - qx), np.abs(ry - qy), np.abs(rz - qz)
    rx = np.where((dx > dy) & (dx > dz), -ry - rz, rx); rz = np.where(~((dx > dy) & (dx > dz)) & (dz >= dy), -rx - ry, rz)
    cx, cz = S * 1.5 * rx, S * (np.sqrt(3) / 2 * rx + np.sqrt(3) * rz)
    h01 = np.abs(np.sin(rx * 12.9898 + rz * 78.233) * 43758.5453) % 1.0; R = np.sqrt(cx ** 2 + cz ** 2); edge = np.maximum(np.maximum(np.abs(qx - rx), np.abs(-qx - qz + rx + rz)), np.abs(qz - rz))
    top = np.round(26 * np.exp(-(R / 34.0) ** 2) + h01 * 5 - 2)
    lava = (R < 56) & (R > 24) & (h01 < .34); top = np.where(lava, -3, top); on = R < 55 + h01 * 5
    c.put(on & (c.y > top) & (c.y <= 0), "air"); c.put(on & (c.y <= top) & (c.y > -9), {"basalt": 6, "moon_basalt": 1}); c.put(on & (c.y == top) & ~lava, "polished_basalt"); c.put(on & (c.y <= top) & (c.y > -9) & (edge > .56), "basalt"); c.put(on & lava & (c.y == -3), "magma_rock"); c.put(on & lava & (c.y == -2) & (edge > .52), "lava_crust")
    def col(i, j):
        x, z = S * 1.5 * i, S * (np.sqrt(3) / 2 * i + np.sqrt(3) * j); hh = np.abs(np.sin(i * 12.9898 + j * 78.233) * 43758.5453) % 1.0; r = np.hypot(x, z); t = round(26 * np.exp(-(r / 34.0) ** 2) + hh * 5 - 2)
        return int(round(x)), int(-3 if 24 < r < 56 and hh < .34 else t), int(round(z))
    # platforms of iron for the houses, each on a ring of columns, at five heights
    homes = [(0, 0, 0, 8, 7, 30), (3, -2, 1, 7, 6, 24), (-3, 1, 3, 7, 6, 23), (2, 2, 0, 6, 6, 20), (-2, -2, 2, 6, 6, 21), (5, -4, 1, 6, 5, 15), (-5, 4, 3, 6, 5, 14), (0, 4, 2, 6, 5, 13), (-1, -4, 0, 6, 5, 18)]
    spots = []
    for k, (i, j, turn, w, d, y) in enumerate(homes):
        x, _, z = col(i, j); spots.append((x, y, z)); v = c.at(x, y, z, w + 5, 26, w + 5, turn=turn, down=34)
        q = v.r(); v.put((q <= w + 2.5) & (v.y == 0), "polished_basalt"); v.put((q <= w + 2.5) & (v.y < 0) & (v.y > -4 - q * .0) & (q <= w + 2.5 + v.y * 1.5), "black_iron"); v.put((q <= 4.6) & (v.y < 0) & (v.y + y > -8), {"basalt": 5, "polished_basalt": 1}); v.put((q <= w + 2.5) & (v.y > 0), "air"); v.put((q <= w + 2.6) & (q > w + 1.5) & (v.y == 1), "black_iron")
        if k == 0:
            leaning(v, 7, 6, 12, .16, WALL, 1); v.put(v.box(-6, 6, 6, 6, -5, 5) & ((np.abs(v.x) < 5) & (np.abs(v.z) < 4)), "polished_basalt"); v.put(v.box(-9, 9, 13, 13, -7, 7) & (np.abs(v.x) + np.abs(v.z) < 9), "green_copper"); v.put((q < 6.5 - (v.y - 13) * .7) & (v.y >= 13) & (v.y < 23), "green_copper"); v.put((q < 5 - (v.y - 13) * .7) & (v.y >= 14) & (v.y < 20), "air"); v.put(v.box(-1, 1, 1, 3, 4, 8), "air"); v.put((np.abs(v.x) % 3 == 1) & (v.y >= 8) & (v.y <= 10) & (np.abs(v.z) > 3) & (np.abs(v.x) < 5), "office_window_lit", only="built"); v.put((v.r() < 1.8) & (v.y >= 9) & (v.y <= 11), "copper_block"); v.put((v.r() < .8) & (v.y > 11) & (v.y < 14), "black_iron"); v.one(0, 5, 0, "lantern")
            for i in range(6): v.put(v.box(-4 + i, -4 + i, 1, 1 + i, -4, -4), "ash_rock_bricks"); v.put(v.box(-4 + i, -4 + i, 2 + i, 5 + i, -4, -4), "air")
        else:
            cottage(v, w - 1, d - 1, 5 + k % 3, seed=k * 2 + 1, lit=.8)
    # bridges between them: iron grate with chains
    def bridge(a, b):
        p, q = np.array(a, float), np.array(b, float); d = q - p; L = np.hypot(d[0], d[2]); u = ((c.x - p[0]) * d[0] + (c.z - p[2]) * d[2]) / L; w = (-(c.x - p[0]) * d[2] + (c.z - p[2]) * d[0]) / L; ra, rb = 6.5, 6.5
        t = np.clip((u - ra) / max(1, L - ra - rb), 0, 1); y = np.round(p[1] + d[1] * t); on = (u > ra - 1.5) & (u < L - rb + 1.5)
        c.put(on & (np.abs(w) < 1.7) & (c.y > y) & (c.y < y + 4), "air", only=["black_iron", "basalt", "polished_basalt"]); c.put(on & (np.abs(w) < 1.7) & (c.y == y), "metal_grate"); c.put(on & (np.abs(w) < 1.7) & (c.y == y - 1), "black_iron", only="empty"); c.put(on & (np.abs(np.abs(w) - 2.2) < .55) & (c.y >= y) & (c.y <= y + 1), "black_iron", only="empty"); c.put(on & (np.abs(np.abs(w) - 2.2) < .55) & (c.y == y + 2) & (np.round(u) % 7 == 0), "lantern", only="empty")
    for a, b in [(0, 1), (0, 2), (0, 3), (0, 4), (1, 5), (2, 6), (3, 7), (4, 8)]:
        bridge(spots[a], spots[b])
    # one long stair down to the ground
    x, y, z = spots[7]; d = np.array([x, z], float); d /= np.hypot(*d); u = (c.x - x) * d[0] + (c.z - z) * d[1]; w = -(c.x - x) * d[1] + (c.z - z) * d[0]; h = np.round(y - (u - 7)); on = (u > 6) & (u < 7 + y + 3) & (np.abs(w) < 2.3); h = np.maximum(h, 0)
    c.put(on & (c.y > h) & (c.y < h + 5), "air"); c.put(on & (c.y <= h) & (c.y > -6), {"ash_rock_bricks": 4, "basalt": 2}); c.put((u > 6) & (u < 7 + y + 3) & (np.abs(np.abs(w) - 2.8) < .6) & (c.y <= h + 1) & (c.y > -6), "black_iron")
    chimney(c.at(-30, 8, -28, 5, 34, 5, down=16), 3, 26, 2); c.put(((c.x + 30) ** 2 + (c.z + 28) ** 2 < 14) & (c.y < 9) & (c.y > -8), WALL)
    return c


def sulfur_pans():
    """They boiled the lake down in steps and shipped the yellow dust away. The smell kept everybody honest, they said."""
    c = Canvas(76, 44, 54, down=10)
    n = c.noise(9, 3)
    # pans stepping down the slope toward +z, each a different stage of drying
    kinds = [("ochre_rock", "sulfur_block"), ("yellow_wool", "sulfur_block"), ("water", "sulfur_block"), ("orange_claystone", "sulfur_block"), ("sulfur_block", "ochre_rock"), ("salt_block", "sulfur_block")]
    k = 0
    for row in range(4):
        y = 6 - row * 2; z = -8 + row * 14
        for i in range(-3, 3):
            x = 9 + i * 19 + (row % 2) * 8 - 6 + (k * 7) % 5 - 2
            if abs(x) > 62: continue
            rx, rz = 8.2 + (k * 7 % 3) * .5, 5.6 + (k * 5 % 3) * .3; q = (np.abs((c.x - x) / rx) ** 3 + np.abs((c.z - z) / rz) ** 3) ** (1 / 3.0) + (n - .5) * .08; m, rim = kinds[(k * 5 + row) % 6]
            c.put((q < 1.24) & (c.y <= y) & (c.y > -6), {"ash_rock": 4, "sulfur_block": 1}); c.put((q < 1.15) & (q >= 1) & (c.y == y + 1), rim if k % 2 else "ash_rock_bricks"); c.put((q < 1) & (c.y == y), m); c.put((q < 1) & (c.y == y - 1) & (c.y > -6), "sulfur_block"); c.put((q < .95) & (c.y == y) & (n > .62) & (m != "water"), "water" if k % 2 else "sulfur_block")
            if k % 4 == 1:
                for a in range(3): c.put((((c.x - x + 4 - a * 4) ** 2 + (c.z - z + (a % 2)) ** 2) < (2.6 - (c.y - y) * .9) ** 2) & (c.y > y) & (c.y < y + 3), "sulfur_block")
            k += 1
        # a walk of planks between the rows, one step at a time
        c.put((np.abs(c.x) < 66) & (np.abs(c.z - z - 7) < 1.2) & (c.y > y - 1) & (c.y < y + 4), "air"); c.put((np.abs(c.x) < 66) & (np.abs(c.z - z - 7) < 1.2) & (c.y == y - 1), "duskwood_planks"); c.put((np.abs(c.x) < 66) & (np.abs(c.z - z - 7) < 1.2) & (c.y < y - 1) & (c.y > -4) & (c.x % 8 == 0), "duskwood_log", only="empty")
    # a stair down the west end past every row
    for s in range(66):
        z = -18 + s; y = int(np.clip(np.round(7 - (z + 6) / 7.0), 0, 7)); y = max(0, y); c.put(c.box(-70, -66, y + 1, y + 5, z, z), "air"); c.put(c.box(-70, -66, -3, y, z, z), "ash_rock_bricks" if z % 5 else "polished_basalt")
    # boiling house at the top: long, low, three fat copper kettles through the roof
    v = c.at(4, 0, -34, 40, 42, 16); v.put(v.box(-34, 34, 0, 6, -11, 14) , {"ash_rock": 3, "ash_rock_bricks": 3}); h = v.at(0, 6, 0, 34, 36, 13); leaning(h, 28, 9, 9, .14); h.put(h.box(-27, 27, 0, 0, -8, 8), "polished_basalt"); gable(h, 26, 7, 10, "green_copper", 1, .7)
    for i, x in enumerate((-17, 0, 17)):
        t = h.at(x, 0, 0, 8, 34, 8); q = t.r(); t.put((q < 5.5) & (t.y > 0) & (t.y < 12), "copper_block"); t.put((q < 4.4) & (t.y > 1) & (t.y < 13), "air"); t.put((q < 4.4) & (t.y == 9), "yellow_wool" if i != 1 else "sulfur_block"); k2 = np.sqrt(t.x ** 2 + (t.y - 12) ** 2.0 + t.z ** 2.0); t.put((k2 < 5.8) & (t.y >= 12), "copper_block" if i % 2 else "green_copper"); t.put((q < 1.8) & (t.y > 16) & (t.y < 24 + i * 3), "black_iron"); t.put((q < 2.6) & (t.y == 24 + i * 3), "green_copper"); t.put((np.abs(q - 6.2) < .8) & (t.y == 1), "magma_rock"); t.put((np.abs(q - 5.8) < .8) & ((t.y == 4) | (t.y == 10)), "black_iron")
    h.put(h.box(-27, 27, 3, 5, -10, 10) & (np.abs(h.z) > 6) & (h.x % 6 == 3), "office_window_lit", only="built"); h.put(h.box(8, 10, 1, 3, 5, 11), "air"); h.put(h.box(-10, -8, 1, 3, 5, 11), "air")
    for x in (-25, -9, 9, 25): h.one(x, 5, 5, "lantern")
    # aerial buckets to the loading tower
    v = c.at(58, 0, -30, 10, 40, 10, down=2); leaning(v, 6, 6, 22, .1, IRON, 1); v.put(v.box(-7, 7, 23, 23, -7, 7), "black_iron"); gable(v.at(0, 24, 0, 9, 10, 9), 6, 5, 3, "green_copper", 1, 1); v.put(v.box(-5, 5, 24, 26, -5, 5) & (np.abs(v.x) + np.abs(v.z) == 9), "black_iron"); v.put(v.box(-1, 1, 1, 3, 4, 8), "air")
    v.put(v.box(-3, 3, 1, 3, -3, -1), "sulfur_block")
    c.line((52, 25, -30), (30, 18, -34), "black_iron", .5); c.line((58, 25, -24), (62, 4, 44), "black_iron", .5)
    for t in (.2, .45, .7, .92): x, y, z = 58 + 4 * t, 25 - 21 * t, -24 + 68 * t; c.put(c.box(int(x) - 1, int(x) + 1, int(y) - 4, int(y) - 2, int(z) - 1, int(z) + 1), "rusty_steel"); c.put(c.box(int(x) - 1, int(x) + 1, int(y) - 1, int(y) - 1, int(z) - 1, int(z) + 1), "sulfur_block"); c.one(int(x), int(y) - 1, int(z), "black_iron")
    cottage(c.at(-46, 0, -34, 9, 20, 9), 6, 5, 5, 3); cottage(c.at(-60, 0, -40, 9, 20, 9, turn=3), 5, 5, 6, 8)
    for x, z in ((-52, -22), (-36, -16), (40, -16), (62, -12)): chain_post(c, x, z)
    # way up to the house from the ground on the west
    for s in range(12): c.put(c.box(-31 - s, -31 - s, 1, max(1, 6 - s // 2) + 5, -34, -30), "air"); c.put(c.box(-31 - s, -31 - s, 0, max(0, 6 - (s + 1) // 2), -34, -30), "ash_rock_bricks")
    v = c.at(4, 6, -34, 40, 20, 16); v.put(v.box(-34, -28, 0, 0, 0, 4), "polished_basalt"); v.put(v.box(-30, -26, 1, 3, 1, 3), "air")
    return c


def breathing_house():
    """Water goes down cold and comes back as breath. The two towers still breathe, a little out of step."""
    c = Canvas(70, 74, 52, down=14)
    n = c.noise(7, 6)
    c.put((np.abs(c.x) < 62 + n * 6) & (np.abs(c.z) < 42 + n * 6) & (c.y == 0) & (n > .35), {"ash_rock": 3, "polished_basalt": 2})
    # two waisted towers, one taller and cracked
    for i, (x, z, r, h) in enumerate([(-36, -14, 17, 52), (-8, 16, 14, 40)]):
        v = c.at(x, 0, z, r + 4, h + 6, r + 4, down=6); R = v.r(); s = (v.y / float(h) - .72); k = r * (.58 + .62 * s ** 2 + .1 * 0); k = np.where(v.y < 0, r, r * np.sqrt(.36 + 1.24 * s ** 2)); m = v.noise(6, i)
        sh = (R <= k) & (R > k - 1.7) & (v.y > 5) & (v.y <= h - (m * 11 if i == 0 else 0)); v.put((R <= k - 1.7) & (v.y > 0) & (v.y <= h), "air"); v.put(sh, WALL); v.put(sh & (v.y % 10 == 6), "black_iron"); 
        a = np.arctan2(v.z, v.x) * 14 / np.pi; leg = (np.abs(((a + v.y * .32) % 2) - 1) < .18) | (np.abs(((a - v.y * .32) % 2) - 1) < .18); v.put((R <= k + .4) & (R > k - 1.6) & (v.y > 0) & (v.y <= 6), "air"); v.put((R <= k + .4) & (R > k - 1.6) & (v.y >= 0) & (v.y <= 6) & leg, "ash_rock_bricks")
        v.put((R < k - 1.6) & (v.y == 0), "azure_lamp" if i else "magma_rock"); v.put((R < r + 1) & (v.y <= 0) & (v.y > -4) & (R > r - 3), "polished_basalt"); v.put((R < r - 3) & (v.y == 0), "water"); v.put((R < r - 3) & (v.y == -1), "energy_block"); v.put((R < r - 3) & (R > 4) & (v.y == 0) & (np.abs(v.x % 6 - 3) < .6), "polished_basalt"); v.put((R <= 4) & (v.y == 0), "black_iron")
        if i == 0: v.put(sh & (np.abs(v.x - 3 - np.sin(v.y / 3.0) * 1.5) < 1 + (v.y - 24) * .06) & (v.y > 24) & (v.z > 0), "air")
        for y in range(8, h - 14, 7): v.put((R < 2.6 + (y * 7 % 5) * .5) & (np.abs(v.y - y - i * 2) < 1.4) & (m > .42), "wool" if y % 2 else "frost_glass")
    # turbine hall with a round glass gable
    v = c.at(32, 0, 0, 24, 36, 34); q = np.sqrt(v.x ** 2.0 + np.maximum(0, v.y - 6) ** 2.0); on = np.abs(v.z) <= 28
    v.put(on & (q <= 15) & (v.y > 0), "air"); v.put(on & (q <= 15) & (q > 13.4) & (v.y >= 0), WALL); v.put(on & (q <= 15.4) & (q > 13.4) & (v.z % 8 == 0) & (v.y >= 0), "black_iron"); v.put(on & (q <= 15.5) & (q > 13.6) & (v.y > 17), "green_copper"); v.put((np.abs(v.z) == 28) & (q <= 14) & (v.y >= 0), WALL); fan = np.abs(((np.arctan2(v.y - 6, v.x) * 10 / np.pi) % 2) - 1); v.put((np.abs(v.z) == 28) & (q <= 11) & (v.y > 6), "office_window_lit"); v.put((np.abs(v.z) == 28) & (q <= 12) & (v.y > 6) & ((fan < .2) | (np.abs(q - 6) < .7) | (q > 11)), "black_iron")
    v.put((np.abs(v.z) == 28) & (np.abs(v.x) <= 2) & (v.y > 0) & (v.y < 5), "air"); v.put(on & (q <= 13.4) & (v.y == 0), "polished_basalt")
    for i, z in enumerate((-18, -4, 10)):
        t = v.at(0, 0, z, 8, 14, 6); q = np.sqrt(t.x ** 2 + (t.y - 4) ** 2.0); L = 5; t.put((q < 5 - np.abs(t.z) * .3) & (np.abs(t.z) <= L) & (t.y > 0), ["copper_block", "titanium_block", "copper_block"][i]); t.put((q < 5.4 - np.abs(t.z) * .3) & (np.abs(t.z) % 3 == 0) & (np.abs(t.z) <= L) & (t.y > 0), "black_iron"); t.put((q < 1.6) & (np.abs(t.z) <= L + 2), "old_steel"); t.one(0, 10, 0, "lantern"); t.put((np.abs(t.x) == 5) & (np.abs(t.z) < 3) & (t.y == 2), "energy_block") if i != 1 else None
    # fat pipes that loop over the yard, on legs
    def pipe(pts, m, r=1.5):
        for a, b in zip(pts, pts[1:]):
            c.line(a, b, m, r)
        for x, y, z in pts: c.put(((c.x - x) ** 2 + (c.y - y) ** 2 + (c.z - z) ** 2) < (r + .8) ** 2, "black_iron")
    pipe([(17, 5, -10), (4, 5, -10), (4, 11, -10), (-8, 11, -10), (-8, 5, -10), (-18, 5, -12)], "copper_block"); pipe([(17, 5, 14), (6, 5, 15)], "green_copper"); pipe([(-52, 4, -14), (-60, 4, -14), (-60, 4, 22), (-44, 4, 30)], "rusty_steel")
    # well heads: round caps with steam in the cracks
    for i, (x, z, r) in enumerate([(-44, 30, 5), (-30, 36, 4), (-60, 24, 3), (8, -34, 5), (-8, -38, 4)]):
        v = c.at(x, 0, z, r + 3, 14, r + 3, down=6); d = np.sqrt(v.x ** 2.0 + v.z ** 2.0 + (v.y * 1.3) ** 2); v.put((d < r + 1) & (v.y >= 0), "ash_rock_bricks"); v.put((v.r() < 1.7) & (v.y > 0) & (v.y < r + 5), "copper_block"); v.put((v.r() < 2.6) & (v.y == r + 4), "black_iron"); v.put((d > r) & (d < r + 2.4) & (v.y <= 1) & (v.y >= 0) & (v.rand2(i) > .8), "magma_rock")
    cottage(c.at(50, 0, 38, 9, 22, 9), 6, 5, 6, 4); cottage(c.at(34, 0, 42, 8, 22, 8, turn=1), 5, 5, 5, 7)
    for x, z in ((14, 30), (20, -34), (-20, 34), (56, -20), (12, -20)): chain_post(c, x, z)
    return c


def procession():
    """Nine of them, walking toward the fire. The last is whole. The first is only feet, and a warm place in the rock."""
    c = Canvas(96, 40, 30, down=6)
    n = c.noise(5, 4)
    way = 5 * np.sin(c.x / 30.0); c.put((np.abs(c.x) < 88) & (np.abs(c.z - way) < 9 + (n - .5) * 5) & (c.y == 0), {"obsidian_tiles": 3, "basalt": 3, "ash_rock": 2}); c.put((np.abs(c.x) < 88) & (np.abs(np.abs(c.z - way) - 9) < .8) & (c.y == 0) & (n > .4), "crimson_polished")
    heights = [60, 60, 33.5, 29, 24, 18, 13, 8, 3.5]
    for i in range(9):
        x = 80 - i * 20; z = int(round(5 * np.sin(x / 30.0))); melt = i / 8.0; v = c.at(x, 0, z, 14, 38, 13); m = v.noise(5, i); lean = [.12, .2, .06, .16, .1, .2, .1, .1, .1][i]
        X = v.x + lean * v.y; r = np.sqrt((X * .92) ** 2 + v.z ** 2.0); a = np.arctan2(v.z, X); cut = heights[i] + (m - .5) * (1 + melt * 5)
        # a robe in deep folds, one knee pushing through it
        robe = 6.6 - 3.0 * np.clip(v.y / 18.0, 0, 1) ** .8 + .55 * np.sin(a * 9 + v.y * .06) * np.clip(1.2 - v.y / 20.0, 0, 1) + (m - .5) * melt * 3
        side = 2.4 if i % 2 else -2.4
        body = ((r < robe) & (v.y <= 20)) | (limb(v, (0, 13, side * .6), (-7.5, 1, side), 2.6, 2.4) < 1) | (ball(v, -lean * 21, 21, 0, 4.4, 4.6, 6.4) < 1) | (limb(v, (-lean * 23, 23, 0), (-lean * 28, 28, 0), 2.2, 1.9) < 1)
        sh = -lean * 23
        arms = [[((sh, 23, -5.5), (sh - 7, 18, -2.5)), ((sh, 23, 5.5), (sh - 7, 18, 2.5))], [((sh, 23, -5.5), (sh - 5, 32, -5)), ((sh, 23, 5.5), (sh + 3, 13, 7.5))], [((sh, 23, -5.5), (sh + 2, 13, -7.5)), ((sh, 23, 5.5), (sh - 8, 24, 5.5))]][i % 3]
        for p, q in arms: body = body | (limb(v, p, q, 2.2, 1.6) < 1)
        on = (v.y >= 0) & (v.y < cut)
        v.put(body & on, "obsidian"); v.put(body & on & (np.sin(a * 9 + v.y * .06) > .35), "polished_basalt"); v.put(body & on & (v.y > 19) & (v.y < 23), "obsidian_tiles"); v.put((r < robe) & on & (np.abs(v.y - 2) < 1) & (melt < .7), "obsidian_tiles", only="built")
        hx = -lean * 31.5 - .6; head = ball(v, hx, 31.5, 0, 4.7, 5, 4.7) < 1; v.put(head & on, "obsidian_tiles")
        q = np.sqrt((v.y - 31.5) ** 2.0 + v.z ** 2.0); v.put(head & on & (v.x < hx - 1.5) & (q > 1.6) & (q < 3.0), "amber_lamp"); v.put(head & on & (v.x < hx - 1.5) & (q >= 3.0) & (q < 3.9), "crimson_polished")
        if i % 3 == 0: v.put((ball(v, sh - 8, 19.5, 0, 3.2) < 1) & on, "crimson_polished"); v.put((ball(v, sh - 8.6, 21, 0, 1.9) < 1) & on, "lumite_lamp")
        if i % 3 == 1: v.put((ball(v, sh - 5, 34.5, -5, 2.3) < 1) & on, "lumite_lamp")
        # what ran down
        R = v.r(); v.put((R < 4 + melt * 9 + (m - .5) * 4) & (v.y >= 0) & (v.y < melt * 6 * (1 - R / (5 + melt * 10)) + .8), {"obsidian": 5, "basalt": 2}, only="empty"); v.put(body & on & (v.y > cut - 1.6) & (melt > .2) & (m > .45), "magma_rock"); v.put((R < 4 + melt * 8) & (v.y >= 0) & (v.y < 2 + melt * 4) & (v.noise(3, 20 + i) > 1.0 - melt * .34), "magma_rock", only=["obsidian", "polished_basalt", "basalt", "obsidian_tiles", "ash_rock"])
    # small lamps left along the way by the smiths, who walked beside them for a while
    for x in range(-60, 84, 24):
        for s in (-1, 1):
            z = int(round(5 * np.sin(x / 30.0))) + s * 11; c.put(c.box(x, x, 1, 2, z, z), "black_iron"); c.one(x, 3, z, "lantern" if (x // 24) % 3 else "black_iron")
    return c
