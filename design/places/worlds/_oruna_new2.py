"""Oruna, more of the Namers: a harbor behind a long arm of stone, and the glasshouses that fed three worlds."""
import numpy as np
from worlds._draw import Canvas
from worlds._oruna_new import BRICK, PLASTER, WOOD, BEAM, POST, PATH, flat_house, roof_room, sail, chimney, crates, lamp_post, market_stall, water_tower, tree


def boat(v, L, w, cloth, seed=0, mast=True):
    """A round bellied trader. L half length, along z, bow to +z."""
    t = np.clip(np.abs(v.z) / L, 0, 1)
    half = w * np.sqrt(np.clip(1 - t ** 3, 0, 1)); lift = np.round(3.2 * t ** 3)
    k = v.y - lift
    hull = (np.abs(v.z) <= L) & (np.abs(v.x) <= half - np.clip(1 - k, 0, 3) * .9) & (k >= -2) & (k <= 3)
    v.put(hull, WOOD); v.put(hull & (k == 3), POST); v.put(hull & (k == 1), "orange_wool" if seed % 2 else "lilac_wool")
    v.put((np.abs(v.z) <= L - 1.5) & (np.abs(v.x) <= half - 1.2) & (k >= 1) & (k <= 3), "air"); v.put((np.abs(v.z) <= L - 1.5) & (np.abs(v.x) <= half - 1.2) & (k == 0), POST)
    if mast:
        h = int(L * 1.5) + 4
        v.put((v.x == 0) & (v.z == 1) & (v.y > 0) & (v.y <= h), BEAM)
        s = (v.y - 6) / (h - 7.0); belly = np.round(2.6 * np.sin(np.clip(s, 0, 1) * np.pi))
        v.put((s >= 0) & (s <= 1) & (np.abs(v.x) <= (w + 2) * (1 - s * .45)) & (v.z == 2 + belly), {cloth: 1}); v.put((s >= 0) & (s <= 1) & (np.abs(v.x) <= (w + 2) * (1 - s * .45)) & (v.z == 2 + belly) & (v.x % 4 == 0), "wool")
    v.one(0, int(4 + 3), -L, "lantern"); v.put(v.box(0, 0, 4, 6, -L, -L), BEAM); v.put(v.box(-1, 1, 1, 2, -L + 3, -L + 4), "crate")


def amber_harbor():
    """Everything that ever left Oruna by sea left from here. The light still burns; nobody remembers who feeds it."""
    c = Canvas(76, 62, 66, down=18)   # +z is the open sea
    n = c.noise(7, 1)
    # the basin, and a long arm of stone that holds the waves off
    basin = ((c.x + 4) / 56.0) ** 2 + ((c.z - 22) / 30.0) ** 2 + (n - .5) * .05
    c.put((basin < 1) & (c.y <= 1) & (c.y > -2), "air"); c.put((basin < 1) & (c.y <= -2) & (c.y > -10 - (1 - basin) * 5), "water"); c.put((basin < 1.02) & (c.y <= -10 - (1 - basin) * 5) & (c.y > -17), {"sand": 3, "gravel": 1})
    mouth = (np.abs(c.x - 34 - (c.z - 40) * .3) < 11) & (c.z > 30); c.put(mouth & (c.y <= 1) & (c.y > -2), "air"); c.put(mouth & (c.y <= -2) & (c.y > -14), "water")
    out = (c.z > 44) & (np.abs(c.x) < 72); c.put(out & (c.y <= 1) & (c.y > -2) & (c.z > 50 + (n - .5) * 8), "air"); c.put(out & (c.y <= -2) & (c.y > -12) & (c.z > 50 + (n - .5) * 8), "water")
    c.put((basin >= 1) & (basin < 1.13) & (c.y <= 0) & (c.y > -12) & ~mouth & (c.z < 46), {"ochre_bricks": 4, "red_rock": 2}); c.put((basin >= 1) & (basin < 1.13) & (c.y == 0) & ~mouth & (c.z < 46), "red_rock")
    e = np.abs(np.sqrt(((c.x + 4) / 60.0) ** 2 + ((c.z - 22) / 34.0) ** 2) - 1) * 34; arm = (e < 4.4) & (c.z > 26) & ~mouth
    deck = np.clip(np.round((c.z - 24) / 3.0), 0, 2); c.put(arm & (c.y > deck) & (c.y < 6), "air"); c.put(arm & (c.y <= deck) & (c.y > -14), {"red_rock": 4, "ochre_rock": 3, "cobblestone": 1}); c.put(arm & (e < 2.6) & (c.y == deck), "ochre_bricks"); c.put(arm & (e > 3) & (c.z > 34) & (c.y == 3) & (n > .45), "red_rock")
    # quay paving and the row of houses with their backs to the wind
    c.put((c.z < -4) & (c.z > -46) & (np.abs(c.x) < 68 + n * 6) & (c.y == 0) & (basin > 1.13) & (n > .3), PATH)
    for i, (x, z, w, d, h, f, t, wall, cl) in enumerate([(-52, -16, 7, 6, 5, 2, 0, BRICK, "orange_wool"), (-34, -20, 8, 7, 5, 3, 0, PLASTER, None), (-15, -22, 7, 5, 5, 2, 0, BRICK, "lilac_wool"), (25, -20, 9, 6, 5, 2, 0, PLASTER, "orange_wool"), (46, -14, 6, 6, 5, 3, 0, BRICK, None), (-44, -40, 7, 5, 5, 1, 0, PLASTER, None), (36, -40, 8, 5, 5, 1, 0, BRICK, None)]):
        v = c.at(x, 0, z, 14, 26, 13, turn=t); top = flat_house(v, w, d, h, wall, .75, cl, f, seed=i * 3 + 1)
        if i % 2 == 0: roof_room(v, -w + 4, -1, 3, 3, top, seed=i)
        else: sail(v, -w + 2, w - 2, -d + 2, d - 2, top, "lilac_wool" if i % 4 == 1 else "orange_wool")
    # the fish hall: a long roof on arches at the water
    v = c.at(5, 0, -20, 14, 24, 14)
    for x in (-9, -3, 3, 9):
        for z in (-8, 0, 8):
            v.put(v.box(x - (x < 0), x + (x > 0), 0, 7, z, z), BRICK)
        v.put((np.abs(v.x - x) <= 1) & (np.abs(np.sqrt(((np.abs(v.z) - 4) / 4.0) ** 2 + ((v.y - 6) / 4.0) ** 2) - 1) < .25) & (v.y >= 6) & (np.abs(v.z) <= 8), BRICK)
    ro = np.round(14 - np.abs(v.z) * .5); v.put((np.abs(v.x) <= 12) & (np.abs(v.z) <= 11) & (v.y <= ro) & (v.y > ro - 1.5), "roof_tile_red"); v.put((np.abs(v.x) == 11) & (np.abs(v.z) <= 9) & (v.y > 10) & (v.y < ro), PLASTER)
    for i, x in enumerate((-6, 0, 6)):
        v.put(v.box(x - 1, x + 1, 1, 1, -4, 4), WOOD); v.put(v.box(x - 1, x + 1, 2, 2, -4, 4) & (v.rand2(i) > .55), {"salt_block": 3, "sponge": 1}); v.one(x, 9, 0, "lantern"); v.put(v.box(x, x, 10, 13, 0, 0), BEAM)
    # jetties on duskwood piles
    for x, z1, w in ((-38, 18, 2), (-16, 24, 2), (12, 20, 3)):
        z0 = -10
        c.put((np.abs(c.x - x) <= w) & (c.z >= z0) & (c.z <= z1) & (c.y == 0), WOOD); c.put((np.abs(c.x - x) == w) & (c.z % 6 == 0) & (c.z >= z0) & (c.z <= z1) & (c.y <= 1) & (c.y > -14), BEAM); c.put((c.x == x + w) & (c.z == z1) & (c.y > 1) & (c.y < 4), BEAM); c.one(x + w, 4, z1, "lantern"); crates(c.at(x, 0, z1 - 4, 4, 4, 4), [(-1, 0, 2), (-1, 1, 1)])
    boat(c.at(-27, -2, 14, 8, 26, 14), 11, 4, "orange_wool", 1); boat(c.at(-4, -2, 12, 7, 22, 11, turn=0), 8, 3, "lilac_wool", 2); boat(c.at(23, -2, 14, 5, 12, 8), 6, 2, "wool", 3, False); boat(c.at(-50, -2, 22, 5, 14, 9), 6, 2, "wool", 4, False)
    # a crane for the big crates
    v = c.at(-60, 0, 0, 12, 24, 20); v.put(v.box(-2, 2, 0, 5, -2, 2), BRICK); v.line((0, 5, 0), (0, 15, 0), BEAM, 1.2); v.line((0, 14, -5), (6, 17, 13), POST, .8); v.line((0, 6, 0), (4, 16, 7), POST, .6); v.put(v.box(-1, 1, 12, 15, -7, -4), "copper_block"); v.put((v.x == 6) & (v.z == 13) & (v.y < 17) & (v.y > 6), "black_iron"); v.put(v.box(5, 7, 4, 6, 12, 14), "crate")
    # the light at the end of the arm
    v = c.at(14, 2, 56, 11, 56, 9, down=16); q = v.r(); R = 6.4 - v.y * .045
    v.put((q < 8.5) & (v.y <= 1) & (v.y > -16), {"red_rock": 3, "ochre_bricks": 3}); v.put((q < R) & (v.y > 1) & (v.y <= 36), BRICK); v.put((q < R) & (v.y > 1) & (v.y <= 36) & ((v.y // 6) % 2 == 1), PLASTER); v.put((q < R - 1.6) & (v.y > 1) & (v.y < 36), "air")
    a = (np.arctan2(v.z, v.x) / (2 * np.pi)) % 1.0
    for k in range(-1, 6):
        y = np.floor(1 + (a + k) * 8); v.put((q < R - 1) & (q > .6) & (v.y <= y) & (v.y > y - 1) & (v.y > 0) & (v.y <= 35), POST)
    v.put((q < 1) & (v.y > 0) & (v.y < 36), BEAM); v.put((np.abs(v.z) < 1) & (v.x < 0) & (v.y % 8 >= 5) & (v.y % 8 <= 6) & (q > R - 1.7) & (q < R) & (v.y < 34), "cottage_window_lit")
    v.put((q < 7.4) & (q > .8) & (v.y == 36), WOOD); v.put((np.abs(q - 7) < .6) & (v.y == 37) & (np.round(np.arctan2(v.z, v.x) * 7) % 2 == 0), BEAM); v.put((q < 5) & (v.y > 36) & (v.y < 43), "glass"); v.put((q < 4) & (v.y > 36) & (v.y < 43), "air"); v.put((q < 1.5) & (v.y > 38) & (v.y < 42), "amber_lamp"); v.put((q < 6 - (v.y - 43) * .9) & (v.y >= 43) & (v.y < 49), "copper_block"); v.put((q < 1) & (v.y >= 36) & (v.y < 39), "copper_block")
    v.put((np.abs(v.z) <= 1) & (v.x < -2) & (v.x > -9) & (v.y > 1) & (v.y < 5), "air"); v.put((np.abs(v.z) <= 1) & (v.x < -3) & (v.x > -6) & (v.y > 36) & (v.y < 40), "air")
    y = np.floor(1 + (a + 3) * 8); y2 = np.floor(1 + (a + 4) * 8); v.put((q > .8) & (q < R - 1.2) & (v.y == 36) & (((y >= 31) & (y < 36) & (a > .7)) | ((y2 < 36) & (a < .4))), "air")
    for x, z in [(-62, -8), (-24, -11), (34, -9), (60, -4), (-58, -28), (14, -36), (-10, -38)]:
        lamp_post(c, x, z)
    for i, (x, z, h, r) in enumerate([(-68, -34, 8, 5), (58, -34, 9, 6), (4, -48, 7, 5)]):
        tree(c.at(x, 0, z, r + 2, h + r + 3, r + 2), h, r, i + 4)
    market_stall(c.at(-32, 0, -6, 4, 6, 4), "orange_wool", 1); market_stall(c.at(34, 0, -7, 4, 6, 4), "lilac_wool", 2)
    return c


def glasshouses():
    """Bread for three worlds grew here. When the ships stopped coming the harvest went on without anybody."""
    c = Canvas(72, 40, 56, down=6)
    n = c.noise(6, 4)
    crops = ["wheat_crop", "sungrain_crop", "sunflower", "berry_bush", "star_bloom", "lavender"]
    def barrel(x, z, half, r, crop, seed, broken=0.0):
        """A long round glasshouse along z."""
        v = c.at(x, 0, z, r + 2, r + 6, half + 3); m = v.noise(4, seed)
        q = np.sqrt(v.x ** 2.0 + (np.maximum(v.y - 2, 0)) ** 2.0); on = np.abs(v.z) <= half
        v.put(on & (np.abs(v.x) <= r) & (v.y == 0), "oruna_soil"); v.put(on & (np.abs(v.x) <= r) & (np.abs(v.x) > r - 1) & (v.y >= 0) & (v.y <= 2), BRICK)
        v.put(on & (q <= r) & (v.y > 0) & (np.abs(v.x) < r), "air"); sh = on & (q <= r + .3) & (q > r - .9) & (v.y > 2); v.put(sh, "glass"); v.put(sh & (m > 1 - broken), "air"); v.put(sh & ((v.z + 60) % 6 == 0), WOOD); v.put(sh & (v.x == 0), BEAM)
        end = (np.abs(v.z) == half) & (q <= r) & (v.y > 0); v.put(end, "glass"); v.put(end & ((np.abs(v.x) % 4 == 2) | (v.y == 3)), WOOD); v.put(end & (np.abs(v.x) <= 1) & (v.y <= 2), "air"); v.put(end & (np.abs(v.x) <= 2) & (v.y == 3), POST)
        bed = on & (np.abs(v.z) < half - 1) & (np.abs(v.x) >= 2) & (np.abs(v.x) <= r - 2); v.put(bed & (np.abs(v.x) == 4) & (v.y == 0), "water"); v.put(bed & (np.abs(v.x) != 4) & (v.y == 1) & (m < .8), crop)
        v.put(on & (np.abs(v.x) <= 1) & (v.y == 0), "path_stones"); v.put((v.x == 0) & (v.z % 9 == 0) & on & (v.y == r), "lantern", only=["air"])
    for i, (x, z, h, r, b) in enumerate([(-54, 14, 24, 8, .0), (-34, 20, 26, 9, .16), (34, 20, 26, 9, .0), (54, 12, 22, 8, .3), (-48, -34, 15, 7, .2), (48, -34, 16, 7, .0)]):
        barrel(x, z, h, r, crops[i], i + 1, b)
    # the palm house in the middle: a dome on a drum with a lantern on top
    v = c.at(0, 0, -8, 24, 38, 24); q = v.r(); a = np.arctan2(v.z, v.x); d = np.sqrt(q ** 2 + (np.maximum(0, v.y - 7) * 1.0) ** 2)
    v.put((q < 23) & (v.y == 0), "path_stones"); v.put((d < 20) & (v.y > 0), "air"); v.put((q < 20) & (q > 18.4) & (v.y > 0) & (v.y <= 2), BRICK)
    sh = (d < 20) & (d > 18.7) & (v.y > 2); v.put(sh, "glass"); v.put(sh & ((np.abs(((a * 8 / np.pi) % 2) - 1) * np.maximum(q, 2) < 1.2) | (v.y == 7) | (v.y == 16)), WOOD); v.put(sh & (v.y == 3), POST)
    v.put((q < 4.5) & (v.y > 25) & (v.y < 31), "air"); v.put((np.abs(q - 4) < .8) & (v.y > 25) & (v.y < 31) & (np.round(a * 5) % 2 == 0), WOOD); v.put((q < 5.4 - (v.y - 31)) & (v.y >= 31), "copper_block"); v.one(0, 30, 0, "lantern")
    v.put((q < 18) & (q > 12.5) & (v.y == 0), "goldleaf_turf"); v.put((q < 8) & (v.y == 0), "bloom_turf"); v.put((np.abs(q - 8) < .8) & (v.y >= 0) & (v.y <= 1), "red_rock")
    v.put((q < 18) & (q > 12.5) & (v.y == 1) & (v.rand2(3) > .62), {"big_fern": 2, "orchid": 2, "bulb_flower": 1, "tulip": 1}); v.put((q < 7) & (v.y == 1) & (v.rand2(5) > .7), "lantern_flower")
    for x, z in ((0, 20), (0, -20), (20, 0), (-20, 0)):
        v.put((np.abs(v.x - x * .95) <= (1 if x == 0 else 2)) & (np.abs(v.z - z * .95) <= (1 if z == 0 else 2)) & (v.y >= 1) & (v.y <= 3), "air"); v.put((np.abs(v.x) <= 1 if x == 0 else np.abs(v.z) <= 1) & (q > 8) & (q < 23) & ((v.z * z > 0) if x == 0 else (v.x * x > 0)) & (v.y == 0), "path_stones"); v.put((np.abs(v.x) <= 1 if x == 0 else np.abs(v.z) <= 1) & (q > 8) & (q < 18.4) & ((v.z * z > 0) if x == 0 else (v.x * x > 0)) & (v.y == 1), "air")
    v.put((q < 1.6) & (v.y > 0) & (v.y < 15), "goldleaf_log")
    for i in range(7):
        t = i * .9; x, z = 5.5 * np.cos(t), 5.5 * np.sin(t); y = 13 + (i % 3) * 2
        v.put(((v.x - x) / 4.2) ** 2 + ((v.y - y) / 2.6) ** 2 + ((v.z - z) / 4.2) ** 2 < 1, "goldleaf_leaves", only=["air"])
    # paths, a pump tower, the packing shed and the keeper's house
    c.put((np.abs(c.x) <= 2) & (c.z > 14) & (c.z < 52) & (c.y == 0), PATH); c.put((np.abs(c.z + 8) <= 2) & (np.abs(c.x) > 22) & (np.abs(c.x) < 66) & (c.y == 0), PATH)
    water_tower(c.at(17, 0, -38, 8, 30, 8), 14, 4); c.line((17, 3, -38), (6, 1, -28), "copper_block", .6)
    v = c.at(-16, 0, -42, 12, 20, 11); flat_house(v, 8, 6, 5, BRICK, .6, "orange_wool", 1, seed=5); chimney(v, -6, -4, 6, 10)
    v = c.at(11, 0, 38, 13, 20, 12, turn=1); flat_house(v, 7, 5, 5, PLASTER, .9, "lilac_wool", 2, seed=8); roof_room(v, 2, 0, 3, 3, 10)
    v = c.at(-13, 0, 40, 9, 12, 9)
    for x in (-6, 6):
        for z in (-5, 5): v.put(v.box(x, x, 0, 6, z, z), BEAM)
    v.put(v.box(-8, 8, 7, 7, -7, 7) & ((v.x + v.z) % 6 != 0), WOOD); crates(v, [(-4, -3, 2), (-3, -3, 1), (-4, -2, 1), (3, 2, 3), (4, 2, 2), (3, 3, 1)]); v.put(v.box(-2, 1, 1, 1, 1, 3), "hay_bale")
    for x, z in [(-4, 24), (4, 34), (-28, -11), (28, -5), (-60, -11), (62, -5), (-3, 50)]:
        lamp_post(c, x, z)
    return c
