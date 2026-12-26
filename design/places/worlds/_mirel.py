"""Mirel, the Listeners: the last of the Namers, who came to the ice because it sings.
Steep houses of pale planks and slate that shed the snow, warm windows, ice brick underneath, tall horns turned to the
ground instead of the sky. Nothing here is loud. Doors have felt on them."""
import numpy as np
from worlds._draw import Canvas

ICE = {"ice_bricks": 6, "blue_ice": 2}
PLANK, SLATE, BEAM = "birch_planks", "roof_slate", "spruce_log"


def a_house(v, w, d, h, y0=1, lit=.8, seed=0, snow=.5, glass=False, loft=True):
    """A steep tent of a house, ridge along z, front at +z. w: half width at the floor, h: height of the ridge."""
    v.put(v.box(-w, w, 0, y0 - 1, -d, d), ICE)
    if y0 > 1:
        v.put(v.box(-w, w, 0, y0 - 1, -d, d) & ~v.box(-w + 1, w - 1, 0, y0 - 1, -d + 1, d - 1) & (np.abs(v.x) + np.abs(v.z) > w + d - 2), "blue_ice")
    y = v.y - y0
    k = w + .5 - y * (w + .5) / h
    skin = (np.abs(v.x) <= k) & (y >= 0) & (np.abs(v.z) <= d + 1)
    ins = (np.abs(v.x) <= k - 1.5) & (y >= 0) & (np.abs(v.z) <= d - 1)
    v.put(skin & (np.abs(v.z) <= d + 1), "frost_glass" if glass else SLATE); v.put(skin & (np.abs(v.x) <= k - 1.5) & (np.abs(v.z) == d + 1), "air")
    v.put(ins, "air")
    gab = (np.abs(v.x) <= k - 1.5) & (y >= 0) & (np.abs(v.z) == d)
    v.put(gab, "frost_glass" if glass else PLANK)
    v.put((np.abs(v.x) <= k) & (np.abs(v.x) > k - 1.6) & (y >= 0) & (np.abs(v.z) == d + 1), BEAM)
    if glass:
        v.put(skin & ~ins & (v.z % 4 == 0) & (np.abs(v.x) > k - 1.6), PLANK)
    v.put(v.box(-w + 1, w - 1, y0 - 1, y0 - 1, -d + 1, d - 1), PLANK)
    # windows: one tall light in each gable, small lights above
    for s in (-1, 1):
        hi = int(h * .62)
        m = gab & (v.z == s * d) & (np.abs(v.x) <= np.maximum(1, (hi - y) * w / h * .55)) & (y >= (4 if s > 0 else 2)) & (y <= hi)
        if not glass:
            v.put(m, "cottage_window_lit" if ((seed + s) % 10) < lit * 10 else "frost_glass"); v.put(m & ((v.x == 0) & (w > 4) | (y == 6)), PLANK)
    if loft and h > 11 and not glass:
        v.put(ins & (y == 6) & (v.z < d * .2), PLANK)
    v.put((np.abs(v.x) <= (1 if w > 5 else 0)) & (y >= 0) & (y <= 2) & (v.z >= d) & (v.z <= d + 1), "air"); v.put((np.abs(v.x) <= 2) & (y == 3) & (v.z == d + 1), BEAM)
    for i in range(y0):
        v.put(v.box(-1 - (w > 5), 1 + (w > 5), 0, y0 - 1 - i, d + 1 + i, d + 1 + i), ICE)
    v.put((v.x == 0) & (y == min(5, h // 2)) & (v.z == 0), "lantern")
    # snow on the lee side and along the ridge
    n = v.noise(4, seed)
    top = (np.abs(np.abs(v.x) - k) < .9) & (y >= 0) & (np.abs(v.z) <= d + 1)
    side = 1 if seed % 2 else -1
    v.put(top & (v.x * side > 0) & (n > 1 - snow) & ~ins, "snow_block", only=[SLATE]); v.put((v.x == 0) & (np.abs(v.z) <= d + 1) & (y == h) & (n > .3), "snow_block")
    if not glass:
        # crossed ridge poles, each cut its own way
        for s in (-1, 1):
            e = 2 + (seed + s) % 3
            for i in range(e):
                v.put((np.abs(v.x) == i) & (y == h + i - 0) & (v.z == s * (d + 1)), BEAM)


def lamp(v, x, z, h=3):
    v.put(v.box(x, x, 1, h, z, z), BEAM); v.one(x, h + 1, z, "lantern"); v.one(x, h + 2, z, "snow_block")


def ice_tree(v, h, r, seed=0):
    n = v.noise(3, seed)
    v.put((v.r() < .7) & (v.y >= 0) & (v.y <= h), BEAM)
    for i in range(3, h + 3):
        rad = (h + 3 - i) * r / h * (1.25 if i % 3 == 0 else .7)
        v.put((v.y == i) & (v.r() + (n - .5) * 1.5 <= rad), "spruce_leaves", only="empty"); v.put((v.y == i + 1) & (v.r() + (n - .5) * 1.5 <= rad) & (n > .45), "snow_block", only="empty")


def horn(v, h, r, bend=0.0, turn=0.0, seed=0, cracked=False):
    """A horn that grows from a thin foot to a wide mouth, bending as it goes."""
    t = np.clip(v.y / h, 0, 1)
    cx, cz = bend * t * t * np.cos(turn), bend * t * t * np.sin(turn)
    R = np.sqrt((v.x - cx) ** 2 + (v.z - cz) ** 2)
    rad = 1.6 + (r - 1.6) * t ** 2.6
    on = (v.y >= 0) & (v.y <= h)
    if cracked:
        on = on & (v.y < h * .62 + v.noise(5, seed) * 9)
    v.put(on & (R <= rad), ICE); v.put(on & (R <= rad - 1.4) & (v.y > 3), "air")
    v.put(on & (R <= rad + .5) & (R > rad - 1.4) & ((v.y + seed) % 8 == 0), "copper_block", only="built")
    if not cracked:
        v.put((v.y == h) & (R <= rad + 1) & (R > rad - 1.2), "frost_glass")
    v.put((v.y <= 2) & (v.y >= 0) & (v.r() <= 3.6 - v.y * .6), "roof_slate"); v.put(on & (np.abs(v.y - 3) < 1) & (R <= rad - .6), "energy_block")


def bluehaven():
    c = Canvas(74, 44, 62, down=6)
    n = c.noise(6, 1); R = c.r()
    # trodden snow between the houses, a frozen pond in the middle
    c.put((np.sqrt((c.x / 21.0) ** 2 + (c.z / 17.0) ** 2) + (n - .5) * .3 < 1) & (c.y == 0), {"packed_snow": 5, "gravel": 1})
    pond = np.sqrt(((c.x + 2) / 11.0) ** 2 + ((c.z + 1) / 8.0) ** 2) + (n - .5) * .25
    c.put((pond < 1) & (c.y == 0), "ice"); c.put((pond < 1) & (c.y < 0) & (c.y > -3), "water"); c.put((pond >= 1) & (pond < 1.16) & (c.y == 0), ICE)
    for (x0, z0, x1, z1) in [(0, 14, 4, 58), (-16, 6, -60, 20), (16, -4, 62, -14), (-8, -14, -28, -46), (12, -12, 26, -40), (14, 10, 44, 30)]:
        d = np.array([x1 - x0, z1 - z0], float); L = np.hypot(*d); u = ((c.x - x0) * d[0] + (c.z - z0) * d[1]) / L; w = np.abs((c.x - x0) * d[1] - (c.z - z0) * d[0]) / L + np.sin(u / 7.0) * .9
        c.put((u >= 0) & (u <= L) & (np.abs(w) < 2.2 + (n - .5)) & (c.y == 0), {"packed_snow": 5, "gravel": 1}, only="empty")
    # the long hall, where they ate together and nobody spoke
    a_house(c.at(-6, 0, -34, 13, 34, 20), 10, 14, 23, 3, seed=4, snow=.45)
    v = c.at(-6, 2, -34, 12, 20, 16)
    v.put(v.box(-1, 1, 1, 1, -9, 8), PLANK); v.put((v.box(-4, -4, 1, 1, -9, 8) | v.box(4, 4, 1, 1, -9, 8)) & (v.z % 3 != 0), BEAM); v.put(v.box(-2, 2, 1, 2, -12, -11), "stone_bricks"); v.put(v.box(-1, 1, 1, 1, -11, -11), "magma_rock")
    for z in (-7, 0, 7):
        v.one(0, 9, z, "lantern"); v.put(v.box(0, 0, 10, 18, z, z), "black_iron", only=["air"])
    # homes
    H = [(-34, -10, 5, 6, 12, 1, 1, .8), (-49, 12, 6, 7, 15, 2, 1, .5), (-30, 24, 5, 5, 11, 1, 2, .9), (-14, 36, 6, 6, 13, 1, 2, .7), (15, 40, 5, 7, 12, 2, 2, .4), (34, 14, 6, 6, 14, 1, 3, .8), (52, 0, 5, 6, 11, 1, 3, .9), (28, -22, 5, 7, 13, 2, 0, .6), (47, -30, 4, 5, 10, 1, 3, .3), (-36, -36, 5, 6, 12, 1, 0, .6)]
    for i, (x, z, w, d, h, y0, t, lit) in enumerate(H):
        a_house(c.at(x, 0, z, 10, h + 10, 12, turn=t), w, d, h, y0, lit, i, .3 + (i * 37 % 40) / 100)
        q = c.at(x, y0 - 1, z, 6, 6, 8, turn=t); q.one(-w + 2, 1, -d + 2, "bed"); q.one(w - 2, 1, -d + 2, ["crafting_table", "furnace", "crate"][i % 3])
    # the glass house: the only green on the moon
    v = c.at(44, 0, 38, 11, 22, 15, turn=1); a_house(v, 8, 11, 13, 1, glass=True, snow=0, seed=2)
    v.put(v.box(-6, 6, 0, 0, -9, 9) & (np.abs(v.x) > 1), "dirt"); v.put(v.box(-5, 5, 1, 1, -9, 9) & (np.abs(v.x) > 1) & (v.z % 5 != 0), "wheat_crop"); v.put(v.box(-5, 5, 1, 1, 4, 9) & (np.abs(v.x) > 1) & (v.rand(3) < .7), "fern"); v.one(0, 7, -6, "lamp"); v.one(0, 7, 6, "lamp")
    # the bell post: a horn that points down
    v = c.at(20, 0, -8, 9, 40, 9)
    for sx in (-1, 1):
        for sz in (-1, 1):
            v.line((sx * 5, 0, sz * 5), (0, 27, 0), BEAM, .8)
    v.put((np.maximum(np.abs(v.x), np.abs(v.z)) <= 3) & (v.y == 12), PLANK); q = v.r(); v.put((q <= 3.2 - (v.y - 4) * .28) & (q > 2.0 - (v.y - 4) * .28) & (v.y >= 4) & (v.y <= 13), "copper_block"); v.one(0, 5, 0, "energy_block")
    v.put(v.box(0, 0, 28, 33, 0, 0), BEAM); v.put(v.box(0, 3, 32, 32, 0, 0), BEAM); v.one(3, 31, 0, "lantern")
    # sleds, wood, and a skiff on runners
    v = c.at(-22, 0, 2, 6, 14, 10, turn=1); v.put((np.abs(v.x) <= 2 - np.maximum(0, np.abs(v.z) - 4) * .6) & (np.abs(v.z) <= 7) & (v.y >= 2) & (v.y <= 3), BEAM); v.put((np.abs(v.x) <= 1 - np.maximum(0, np.abs(v.z) - 4) * .6) & (np.abs(v.z) <= 6) & (v.y == 3), "air"); v.put(v.box(-3, -3, 1, 1, -5, 5) | v.box(3, 3, 1, 1, -5, 5), "iron_block"); v.put(v.box(0, 0, 3, 12, 1, 1), BEAM); v.put((v.x == 0) & (v.y >= 5) & (v.y <= 11) & (v.z < 1) & (v.z > -6 + (v.y - 5) * .8), "wool")
    for x, z, k in [(-40, -2, 5), (24, 28, 4), (-20, -18, 6)]:
        c.put(c.box(x, x + k, 1, 3, z, z + 1) & (c.y <= 3 - np.abs(c.x - x - k / 2.0) * .5), BEAM)
    for x, z in [(-16, 12), (12, 14), (17, -14), (-14, -15), (-32, 12), (-46, 24), (3, 28), (5, 48), (34, -4), (30, 24), (-24, -28), (60, -12)]:
        lamp(c, x, z)
    for i, (x, z, h, r) in enumerate([(-62, -4, 12, 5), (-56, -26, 15, 6), (-24, 50, 11, 5), (60, 20, 13, 5), (12, -52, 16, 6), (38, -46, 10, 4), (-44, 40, 14, 6), (64, -36, 12, 5), (-64, 30, 9, 4), (28, 54, 12, 5)]):
        ice_tree(c.at(x, 0, z, 8, h + 6, 8), h, r, i)
    # snow blown against walls
    wall = c.a_[:, c.down + 1] > 1; w = wall.copy()
    for _ in range(3):
        w[1:] |= w[:-1]; w[:, :-1] |= w[:, 1:]
    c.put((w & ~wall)[:, None, :] & (c.y == 1) & (n > .62), "snow_block", only="empty")
    return c


def listening_horns():
    """Eleven horns in the ice, and one seat. If you wait for the wind, the ground answers."""
    c = Canvas(66, 62, 54, down=8)
    R, n = c.r(), c.noise(6, 2); a = np.arctan2(c.z, c.x)
    c.put((R < 25) & (c.y == 0), {"ice_bricks": 5, "blue_ice": 3}); c.put((np.abs(R - 24) < 1.1) & (c.y == 0), "roof_slate"); c.put((np.abs(R - 12) < .8) & (c.y == 0), "copper_block")
    c.put((np.abs(((a * 11 / np.pi) % 2) - 1) * R < .8) & (R > 12) & (R < 24) & (c.y == 0), "frost_glass")
    for i in range(4):   # benches, cut like steps, open to the south
        c.put((R < 9 - i * 1.9 + 1) & (R >= 9 - i * 1.9 - .9) & (c.y >= -3 + (3 - i)) & (c.y <= 0), "air")
    c.put((R < 8.4) & (c.y > -2) & (c.y <= 0), "air"); c.put((R < 5.4) & (c.y > -4) & (c.y <= 0), "air"); c.put((R < 5.4) & (c.y == -4), "frost_glass"); c.put((R < 4.4) & (c.y == -5), "energy_block"); c.put((R < 8.4) & (R >= 5.4) & (c.y == -2), "roof_slate"); c.put((R < 5.4) & (R > 4.2) & (c.y == -3), "roof_slate"); c.put((R < 8.4) & (R > 7.2) & (c.y == -1), "roof_slate")
    c.put(c.box(0, 0, -3, -2, 1, 1), PLANK); c.put(c.box(0, 0, -3, -3, 0, 0), PLANK)
    H = [(-52, 6, 34, 9, 6, .3), (-44, -14, 46, 11, 8, .8), (-31, -31, 38, 9, 7, 1.0), (-13, -40, 54, 13, 9, 1.4), (9, -41, 42, 10, 6, 1.7), (28, -33, 50, 12, 8, 2.2), (43, -16, 33, 8, 7, 2.7), (51, 5, 40, 10, 8, 3.1), (-36, 26, 22, 6, 4, -.6), (38, 27, 26, 7, 5, -2.5)]
    for i, (x, z, h, r, b, t) in enumerate(H):
        horn(c.at(x, 0, z, r + b + 3, h + 1, r + b + 3), h, r, b, t, i, cracked=(i == 4))
    # the broken one lies where it fell
    v = c.at(20, 3, -44, 13, 9, 9); L = (v.x + 11) / 22.0; q = np.sqrt((v.y - 1) ** 2.0 + v.z ** 2.0); rad = 3.5 + 4.5 * np.clip(L, 0, 1) ** 2
    v.put((L >= 0) & (L <= 1) & (q <= rad) & (q > rad - 1.5) & (v.y > -4) & (v.noise(4, 1) < .68), ICE)
    a_house(c.at(-4, 0, 36, 7, 18, 8, turn=2), 4, 5, 10, 1, seed=3); lamp(c, 4, 28); lamp(c, -12, 30)
    c.put(c.box(-1, 1, 0, 0, 23, 29), "roof_slate")
    return c


def quiet_dome():
    """Under the ice there is water, and under the water something keeps time. They built a room to count it."""
    c = Canvas(58, 30, 52, down=64)
    n, a = c.noise(7, 3), np.arctan2(c.z, c.x)
    # the hollow and its black water
    e = np.sqrt((c.x / 54.0) ** 2 + (c.z / 48.0) ** 2)
    hall = e ** 2 + ((c.y + 46) / 30.0) ** 2 + (n - .5) * .16
    c.put((hall < 1) & (c.y > -46), "air"); floor = -58 + 12 * e ** 4 + (n - .5) * 5
    c.put((e < .97) & (c.y <= -46) & (c.y > floor), "water"); c.put((e < 1.0) & (c.y <= floor) & (c.y > -63), {"blue_ice": 4, "gravel": 2, "ice_bricks": .5})
    # icicles and spires
    h2 = c.rand2(4); cell = c.noise(3, 8)
    c.put((hall < 1.02) & (c.y > -46) & (hall > .80 - (h2 > .93) * .22 - (h2 > .985) * .15) & (h2 > .86) & (c.y > -34), "blue_ice", only=["air"])
    for i, (x, z, h, r) in enumerate([(-40, 8, 16, 4), (-34, -22, 21, 5), (38, -20, 18, 4.5), (42, 10, 12, 4), (24, 34, 15, 4), (-22, 34, 11, 3.5)]):
        v = c.at(x, -60, z, 7, h + 14, 7); k = v.y / (h + 14.0); q = np.sqrt((v.x - k * 2) ** 2 + v.z ** 2.0); v.put(np.maximum(q, np.abs(v.x - k * 2) + np.abs(v.z) * .6) <= r * (1 - k) + .5, {"frost_glass": 3, "blue_ice": 3}); v.put((q < 1) & (k < .8), "frostglass_ore")
    # the dome: glass on a round drum, on legs, half in and half out of the water
    v = c.at(0, -46, 0, 24, 26, 24, down=14); q = v.r(); d = np.sqrt(q ** 2 + ((v.y - 4) * 1.1) ** 2); b = np.arctan2(v.z, v.x)
    for i in range(8):
        t = (i + .5) * np.pi / 4; v.put((np.sqrt((v.x - 13 * np.cos(t)) ** 2 + (v.z - 13 * np.sin(t)) ** 2) < 1.6) & (v.y < 1) & (v.y > -14), "roof_slate")
    v.put((q <= 17) & (v.y >= 0) & (v.y <= 3), ICE); v.put((q <= 17.6) & (q > 15.6) & (v.y == 3), "copper_block"); v.put((q <= 17) & (q > 16) & (v.y >= 1) & (v.y <= 2) & (np.abs(((b * 8 / np.pi) % 2) - 1) < .5), "cottage_window_lit")
    v.put((q <= 14.6) & (v.y > 0) & (v.y <= 4), "air"); v.put((q <= 14.6) & (v.y == 0), PLANK)
    sh = (d <= 15.6) & (d > 14.5) & (v.y >= 4); v.put((d <= 14.5) & (v.y >= 4), "air"); v.put(sh, "frost_glass"); v.put(sh & ((np.abs(((b * 6 / np.pi) % 2) - 1) * np.maximum(q, 1) < 1.0) | (np.abs(v.y - 9) < .6) | (np.abs(v.y - 14) < .6)), PLANK)
    # inside: a pool open to the deep, instruments around it, a loft
    v.put((q <= 4) & (v.y <= 1) & (v.y > -13), "air"); v.put((q <= 4) & (v.y < 1) & (v.y > -13), "water"); v.put((q <= 5) & (q > 4) & (v.y == 1), "roof_slate")
    v.put((np.abs(q - 11) < 1) & (v.y == 1) & (np.abs(((b * 5 / np.pi) % 2) - 1) < .45), PLANK); v.put((np.abs(q - 11) < 1) & (v.y == 2) & (np.abs(((b * 5 / np.pi) % 2) - 1) < .25), "energy_block")
    for i in range(6):
        t = i * np.pi / 3 + .3; x, z = int(round(12.5 * np.cos(t))), int(round(12.5 * np.sin(t))); v.put(v.box(x, x, 1, 4, z, z), BEAM); v.one(x, 5, z, "lantern")
    v.put((q < 1) & (v.y > 1) & (v.y < 17), "black_iron"); v.put((q < 2.2) & (v.y > 5) & (v.y < 9), "copper_block")
    # walkway to the shaft in the wall, and the stair up to the world
    v.put((v.x > 14) & (np.abs(v.z) <= 2) & (v.y == 0), PLANK); v.put((v.x >= 13) & (v.x <= 18) & (np.abs(v.z) <= 1) & (v.y >= 1) & (v.y <= 3), "air"); v.put((v.x > 18) & (np.abs(v.z) == 2) & (v.y == 1) & (v.x % 2 == 0), BEAM)
    c.put((c.x > 18) & (c.x < 56) & (np.abs(c.z) <= 2) & (c.y > -46) & (c.y < -41), "air"); c.put((c.x > 18) & (c.x < 56) & (np.abs(c.z) <= 2) & (c.y == -46), PLANK); c.put((c.x > 18) & (c.x < 53) & (np.abs(c.z) == 2) & (c.y == -45) & (c.x % 3 == 0), BEAM)
    for x in (24, 32, 40, 47):
        c.put(c.box(x, x, -45, -43, -2, -2), BEAM); c.one(x, -42, -2, "lantern")
    s = c.at(48, 0, 0, 7, 30, 7, down=48); sq = np.maximum(np.abs(s.x), np.abs(s.z))
    s.put((sq <= 6) & (s.y >= -46) & (s.y <= 3), "air"); s.put((sq == 6) & (s.y >= -46) & (s.y <= 1), ICE); s.put((sq <= 5) & (s.y > -46) & (s.y <= 3), "air"); s.put((sq <= 5) & (s.y == -46), PLANK); s.put((np.abs(s.z) <= 2) & (s.x < -4) & (s.y > -46) & (s.y < -41), "air")
    y, i = -46, 0
    ring = [(x, -4) for x in range(-4, 4)] + [(4, z) for z in range(-4, 4)] + [(x, 4) for x in range(4, -4, -1)] + [(-4, z) for z in range(4, -4, -1)]
    while y < 0:
        x, z = ring[i % len(ring)]
        s.put((np.abs(s.x - x) <= 1) & (np.abs(s.z - z) <= 1) & (sq <= 5) & (sq >= 3) & (s.y == y), PLANK)
        s.put((np.abs(s.x - x) <= 1) & (np.abs(s.z - z) <= 1) & (sq <= 5) & (sq >= 3) & (s.y > y) & (s.y < y + 4), "air", only=[PLANK])
        i += 1; y += i % 2
        if i % 13 == 0:
            s.one(-5 if x < 0 else 5, y + 3, z, "lantern")
    s.put((sq <= 1) & (s.y < 6) & (s.y > -46), ICE) ; s.put((sq <= 1) & (s.y % 6 == 0) & (s.y < 6) & (s.y > -46), "energy_block")
    # the hut on top is all a traveller sees
    v = c.at(48, 0, 0, 10, 26, 12); y1 = v.y - 1
    k = 8.5 - y1 * 8.5 / 17
    v.put((np.abs(v.x) <= k) & (np.abs(v.z) <= 8) & (v.y >= 1), SLATE); v.put((np.abs(v.x) <= k - 1.5) & (np.abs(v.z) <= 7) & (v.y >= 1), "air"); v.put((np.abs(v.x) <= k - 1.5) & (np.abs(v.z) == 8) & (v.y >= 1), PLANK); v.put((np.abs(v.x) <= k - 5) & (np.abs(v.z) == 8) & (v.y >= 5), "cottage_window_lit")
    v.put((np.abs(v.x) <= 8) & (np.abs(v.z) <= 8) & (np.maximum(np.abs(v.x), np.abs(v.z)) > 5) & (v.y == 0), PLANK); v.put((np.abs(v.x) <= 1) & (v.z >= 7) & (v.y >= 1) & (v.y <= 3), "air"); v.one(0, 10, 0, "lantern"); v.put((v.x == 0) & (v.y >= 18) & (v.y < 25) & (v.z == 0), BEAM); v.one(0, 25, 0, "energy_block")
    v.put((np.abs(np.abs(v.x) - k) < .9) & (v.x > 0) & (np.abs(v.z) <= 8) & (v.y >= 1) & (v.noise(4, 2) > .5), "snow_block", only=[SLATE])
    lamp(c, 44, 13); lamp(c, 52, 13)
    return c


def frozen_ship():
    """The letters on the hull are Ilvani. No ship left Ilvane before yours."""
    c = Canvas(78, 40, 40, down=16)
    n = c.noise(6, 5)
    # a long hull, nose up, broken in two; everything is worked out along its own tilted axis
    for part, (ox, oy, oz, tilt, yaw, x0, x1) in enumerate([(-20, 4, -2, .20, .10, -40, 26), (38, -3, 6, -.13, -.22, 2, 34)]):
        cy, sy, ct, st = np.cos(yaw), np.sin(yaw), np.cos(tilt), np.sin(tilt)
        px, pz = (c.x - ox) * cy + (c.z - oz) * sy, -(c.x - ox) * sy + (c.z - oz) * cy
        w = pz
        u = px * ct - (c.y - oy) * st; h = px * st + (c.y - oy) * ct
        s = u
        rad = 9.5 * np.sqrt(np.clip(1 - np.clip((-s - 8) / 33.0, 0, 1) ** 2.2, 0, 1)) - np.clip(s - 18, 0, 20) * .12
        q = np.sqrt((h * 1.25) ** 2 + w ** 2.0)
        jag = (n - .5) * 9
        on = (s > x0) & (s < x1) & ((s < x1 - 5 + jag) if part == 0 else (s > x0 + 5 + jag))
        hull = on & (q <= rad); ins = on & (q <= rad - 1.6)
        c.put(hull, "old_steel"); c.put(hull & ~ins & (np.abs(h) < 1.2), "violet_polished"); c.put(hull & ~ins & (np.floor(s) % 9 == 0), "polished_basalt"); c.put(ins, "air"); c.put(ins & (h < -2) & (h > -3.4), "polished_basalt")
        c.put(on & (q <= rad) & (np.floor(s) % 9 == 0) & (q > rad - 2.6), "polished_basalt")
        c.put(hull & ~ins & (h > 1.5) & (h < 3.4) & (np.floor(s) % 9 > 3) & (np.floor(s) % 9 < 7), "frost_glass"); c.put(hull & ~ins & (h > 5) & (np.floor(s * .5) % 7 == 3) & (np.abs(w) < 4), "lumite_lamp")
        c.put(hull & ~ins & (n > .69) & (h > 0), "air")
        if part == 0:
            c.put((np.abs(w) < .9) & (s > 0) & (s < 22) & (h > 6) & (h < 7 + (s - 0) * .55), "old_steel"); c.put((np.abs(w) < .9) & (s > 0) & (s < 22) & (np.abs(h - 7 - s * .55) < 1), "violet_polished", only="built")
            c.put(ins & (s < -26) & (h > -2) & (h < -1) & (np.abs(w) < 3), "violet_polished"); c.put(ins & (s < -30) & (s > -33) & (h > -1) & (h < 0) & (np.abs(w) < 2), "energy_block")
        else:
            for z in (-6, 6):
                e = np.sqrt((h) ** 2 + (w - z) ** 2.0); c.put((e < 4) & (s > 26) & (s < 40), "polished_basalt"); c.put((e < 2.6) & (s > 34) & (s < 40), "air"); c.put((e < 2.6) & (s > 34) & (s < 40) & (c.y <= 0), "snow_block"); c.put((e < 2.6) & (s > 32) & (s <= 34), "lumite_crystal")
    # the moon closing over it: drifts against the hull and needles through the holes
    built = (c.a_ > 1); g = built.any(axis=1); w2 = g.copy(); dist = np.where(g, 0, 99)
    for i in range(1, 9):
        m = w2.copy(); m[1:] |= w2[:-1]; m[:-1] |= w2[1:]; m[:, 1:] |= w2[:, :-1]; m[:, :-1] |= w2[:, 1:]; dist = np.where(m & ~w2, i, dist); w2 = m
    top = 7 - dist[:, None, :] * .8 + (n - .5) * 9 - np.abs(c.x) * .03
    c.put((c.y >= 0) & (c.y <= top) & (dist[:, None, :] < 9) & (c.a_ == 0), {"snow_block": 5, "blue_ice": 2})
    for i, (x, z, h, r, lx, lz) in enumerate([(-34, 10, 24, 4, .2, -.1), (-14, -14, 30, 5, .1, .2), (8, 9, 19, 4, -.3, .1), (14, -8, 26, 4.5, .25, .15), (34, -7, 21, 4, -.1, .2), (50, 17, 16, 3.5, .1, -.2), (-52, -8, 14, 3.5, -.2, .1), (24, 4, 12, 3, .2, 0), (-26, -16, 17, 3, -.25, .1)]):
        v = c.at(x, 0, z, 12, h, 12, down=3); q = np.maximum(np.abs(v.x - lx * v.y), np.abs(v.z - lz * v.y)) * .6 + .4 * np.sqrt((v.x - lx * v.y) ** 2 + (v.z - lz * v.y) ** 2); v.put(q <= r * (1 - np.clip(v.y, 0, 99) / h), {"blue_ice": 4, "frost_glass": 2}); v.put((q < .7) & (v.y < h * .6), "frostglass_ore")
    # the way in that the camp dug
    c.put(c.box(-25, -22, 1, 5, 5, 20) | c.box(-25, -22, 2, 5, 1, 4), "air")
    # a small camp that found it first
    a_house(c.at(-12, 0, 27, 6, 16, 7, turn=2), 3, 4, 8, 1, seed=1); lamp(c, -4, 20); lamp(c, -20, 22); c.put(c.box(-6, -4, 1, 1, 24, 25), "crate"); c.one(-6, 2, 24, "crate")
    return c
