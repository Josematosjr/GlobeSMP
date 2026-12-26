"""Oruna, third set: a shell people walk up on the outside, and the glassworks."""
import numpy as np
from worlds._draw import Canvas
from worlds._oruna_old import STONE, SKIN
from worlds._oruna_new import BRICK, WOOD, BEAM, POST, PATH, flat_house, roof_room, sail, crates, lamp_post, water_tower, tree


def long_spiral():
    """A shell as tall as a hill. The path winds up between its ribs, and the builders never said what for."""
    c = Canvas(42, 84, 42, down=6)
    R, n = c.r(), c.noise(6, 3)
    PITCH, TOP = 13.0, 65.0
    g = (np.arctan2(c.z, c.x) / (2 * np.pi) - .25) % 1.0           # the path starts at the front, +z
    core = 23.0 - c.y * .25                                        # radius of the groove the path runs in
    # a worn round floor
    c.put((R < 40 - (n > .6) * 2) & (c.y == 0), {"violet_cobble": 3, "violet_bricks": 2}); c.put((np.abs(R - 37) < .7) & (c.y == 0) & (n < .62), "crimson_polished")
    # the body: every turn swells out over the one below
    turn = c.y / PITCH - g; f = turn - np.floor(turn)
    swell = 5.5 * np.sqrt(np.clip(np.sin(np.pi * np.clip((f - .3) / .7, 0, 1)), 0, 1))
    on = (c.y >= 1) & (c.y < TOP + 1)
    c.put(on & (R < core + swell) & (turn > -.4), STONE)
    c.put(on & (R < core + swell) & (R > core + swell - 1.6) & (f > .42) & (f < .86) & (n > .3), SKIN, only="built")
    ridge = np.abs(((g * 18 + f * 1.5) % 1.0) - .5) < .1
    c.put(on & (R < core + swell + .8) & (R > core) & (f > .4) & (f < .9) & ridge & (turn > 0), "violet_polished")
    # the path itself, with a low lip, and light in the wall beside it
    for k in range(0, 5):
        y = np.floor((g + k) * PITCH) + 1; ok = (y <= TOP) & (y >= 1)
        c.put(ok & (R < core + 5.6) & (R > core - 1) & (c.y > y) & (c.y <= y + 4), "air")
        c.put(ok & (R < core + 5.6) & (R > core - 1) & (c.y <= y) & (c.y > y - 2 - (R < core + 3)), {"violet_cobble": 3, "violet_bricks": 3})
        c.put(ok & (np.abs(R - core - 5) < .7) & (c.y == y + 1) & (n > .34) & ((g > .06) | (k > 0)), "crimson_polished")
        c.put(ok & (R > core - 2) & (R < core - .9) & (c.y == y + 3) & (np.floor(g * 40) % 5 == 0), "lumite_lamp")
    # the last turn opens into a bowl with a crystal in it
    y = c.y - TOP; tr = 23.0 - TOP * .25 + 5.6
    c.put((R < tr) & (y > 1) & (y < 14), "air"); c.put((R < tr) & (y <= 1) & (y > -2), STONE); c.put((np.abs(R - 5.4) < .7) & (y == 1), "crimson_polished")
    lip = (R < tr) & (R > tr - 1.6 - (y > 5)) & (y > 1) & (y < 3 + 9 * ((g + .5) % 1.0)) & (g > .1) & (g < .88); c.put(lip, SKIN)
    c.put((R < 2.8 - np.abs(y - 6) * .42) & (y > 1) & (y < 13), "lumite_crystal"); c.put((R < 3.4) & (y == 2), "violet_polished", only="empty")
    c.put((R > 4) & (R < 7.5) & (y == 2) & (c.rand2(3) > .9), "crystal_cluster", only=["air"])
    # the path comes up through the floor of the bowl
    y = np.floor((g + 4) * PITCH) + 1; c.put((y >= 59) & (y <= TOP) & (R > 5.6) & (R < 10.6) & (c.y > y) & (c.y <= y + 5), "air")
    # a round hall inside the foot, dark, with a pool in the middle that mirrors one lamp
    d = np.sqrt(R ** 2 + (np.maximum(0, c.y - 4) * 1.5) ** 2)
    c.put((d < 13) & (c.y > 0) & (c.y < 13), "air"); c.put((R < 13) & (c.y == 0), "violet_polished"); c.put((np.abs(R - 9) < .6) & (c.y == 0), "crimson_polished"); c.put((R < 5) & (c.y == 0), "water"); c.put((R < 5) & (c.y == -1), "violet_polished"); c.put((R < 6.4) & (R >= 5) & (c.y == 1) & (n > .35), "violet_bricks")
    for i in range(7):
        a = .6 + i * 2 * np.pi / 7; x, z = 11 * np.cos(a), 11 * np.sin(a); q = np.sqrt((c.x - x) ** 2 + (c.z - z) ** 2)
        c.put((q < 1.5) & (c.y > 0) & (c.y < 9), "violet_polished"); c.put((q < 1.6) & (c.y == 5), "lumite_lamp")
    c.put((R < 1.5) & (c.y > 10) & (c.y < 14), "lumite_lamp")
    door = (np.abs(c.x) < 2.6 - np.maximum(0, c.y - 4) * .9) & (c.y > 0) & (c.y < 7) & (c.z < 0) & (R > 11); c.put(door & (R < 34), "air"); c.put((np.abs(c.x) < 3) & (c.z < 0) & (R > 11) & (R < 34) & (c.y == 0), "violet_polished")
    # pieces of the shell on the ground around it
    for x, z, r in ((-31, 18, 4), (30, -14, 5), (-22, -30, 3), (33, 16, 3)):
        q = np.sqrt((c.x - x) ** 2 + (c.z - z) ** 2 + ((c.y - 0) * 1.3) ** 2) + (n - .5) * 2; c.put((q < r) & (q > r - 2.2) & (c.y > 0), SKIN, only="empty"); c.put((q < r - 1.2) & (c.y > 0) & (c.y < 2), "violet_cobble")
    return c


def _kiln(v, r, h, seed=0, cold=False):
    """A bottle of brick: fat below, a long neck above, a fire door on the front."""
    R, n = v.r(), v.noise(4, seed); y = v.y / h
    rad = np.where(y < .45, r - 1.2 * (y / .45) ** 2, np.where(y < .7, r - 1.2 - (r - 4.2) * np.sin((y - .45) / .25 * np.pi / 2), 3.0 + np.maximum(0, y - .93) * 14))
    v.put((R <= rad) & (v.y >= 0) & (v.y <= h), BRICK); v.put((R <= rad - 1.5) & (v.y >= 1) & (v.y <= h), "air"); v.put((R <= r - 1) & (v.y == 0), "brick_block")
    v.put((R <= rad + .5) & (R > rad - 1) & ((v.y == int(h * .18)) | (v.y == int(h * .42)) | (v.y == h - 2)), "black_iron"); v.put((R <= rad) & (R > rad - 1.4) & (v.y > h * .62) & (n > .45), "brick_block", only="built")
    door = (np.abs(v.x) <= 1) & (v.y >= 1) & (v.y <= 3) & (v.z > 0) & (R > r - 3); v.put(door & (R < r + 2), "air"); v.put((np.abs(v.x) <= 2) & (v.y >= 1) & (v.y <= 4) & (v.z > 0) & (R <= r + .6) & (R > r - 1.4) & ~door, "red_rock")
    if cold: v.put((R < 2.4) & (v.y == 1), "coarse_dirt")
    else: v.put((R < 3.2) & (v.y == 0), "magma_rock"); v.put((R < 1.6) & (v.y == 1), "magma_rock")
    for i in range(5):  # pots left on the shelf inside
        a = 2.4 + i * .9; x, z = int(round((r - 3) * np.cos(a))), int(round((r - 3) * np.sin(a)))
        if z < r - 4: v.one(x, 1, z, ["blue_glass", "green_glass", "yellow_glass", "red_glass", "purple_glass"][(i + seed) % 5])


def bottle_kilns():
    """The windows of every town on Oruna were blown here, from the red sand of the hills."""
    c = Canvas(54, 38, 46, down=4)
    n = c.noise(6, 1); R = c.r()
    c.put((R < 40 + n * 8) & (c.y == 0) & (n > .38), PATH); c.put(c.box(-4, 4, 0, 0, -8, 46) & (n > .25), PATH)
    _kiln(c.at(-20, 0, -14, 12, 34, 12), 9, 30, 1); _kiln(c.at(2, 0, -24, 11, 38, 11), 8, 35, 2); _kiln(c.at(23, 0, -13, 12, 28, 12, turn=0), 9, 24, 3, cold=True)
    # the blowing shed: open sides, a long red roof, benches with pipes and unfinished pieces
    v = c.at(0, 0, 4, 22, 16, 9)
    v.put(v.box(-20, 20, 0, 0, -7, 7), "red_rock"); v.put((np.abs(v.z) == 7) & (v.x % 8 == 4) & (np.abs(v.x) <= 20) & (v.y > 0) & (v.y <= 7), BEAM); v.put(v.box(-20, 20, 7, 7, -7, 7) & (v.x % 8 == 4), BEAM)
    ro = np.round(12 - np.abs(v.z) * .5); v.put((np.abs(v.x) <= 22) & (np.abs(v.z) <= 9) & (v.y <= ro) & (v.y > ro - 1.5), "roof_tile_red"); v.put((np.abs(v.x) == 20) & (np.abs(v.z) <= 7) & (v.y > 7) & (v.y < ro), WOOD)
    glass = ["blue_glass", "green_glass", "yellow_glass", "red_glass", "purple_glass"]
    for i, x in enumerate((-16, -8, 0, 8, 16)):
        v.put(v.box(x - 2, x + 2, 1, 1, -3, -2), WOOD); v.one(x - 1, 2, -3, glass[i]); v.one(x + 1, 2, -2, glass[(i + 2) % 5]); v.one(x, 8, 0, "lantern"); v.put(v.box(x, x, 1, 2, 3, 3), "furnace" if i % 2 else BRICK); v.one(x + 2, 1, 3, "barrel")
    # racks of sheets drying in the wind, leaning in two rows
    for j, z in enumerate((20, 27)):
        for i in range(6):
            x = -34 + i * 5 + j * 2; v = c.at(x, 0, z, 2, 8, 3); h = 4 + (i * 3 + j) % 3
            v.put(v.box(0, 0, 1, h, -2, 2), glass[(i * 2 + j) % 5]); v.put(v.box(0, 0, 1, h + 1, -2, 2) & ((np.abs(v.z) == 2) | (v.y == h + 1)), POST)
    # what went wrong: a heap of slag glass, and shapes nobody ordered stuck in the ground
    for i, (x, z, h, r) in enumerate([(30, 14, 9, 2.6), (37, 20, 6, 2.2), (33, 26, 12, 2.0), (41, 11, 5, 3.0), (26, 22, 7, 1.8), (42, 28, 8, 2.4)]):
        v = c.at(x, 0, z, 5, 14, 5); w = r * (.55 + .45 * np.sin(v.y * (1.1 if i % 2 else .8) + i)); q = np.sqrt((v.x - np.sin(v.y * .4 + i) * 1.2) ** 2 + v.z ** 2.0)
        v.put((q < np.maximum(w, .75)) & (v.y >= 0) & (v.y <= h), glass[i % 5])
    q = np.sqrt((c.x - 44.0) ** 2 + (c.z + 2) ** 2.0); c.put((c.y >= 0) & (c.y < 5 - q * .75 + n * 2) & (q < 8), {"green_glass": 2, "blue_glass": 1, "gravel": 3, "fused_sand": 3})
    q = np.sqrt((c.x + 44.0) ** 2 + (c.z + 6) ** 2.0); c.put((c.y >= 0) & (c.y < 8 - q * .8 + n * 2) & (q < 10), {"red_sand": 4, "sand": 1})
    # two houses, the office with the sample window, a tower for the cooling water
    v = c.at(-40, 0, 12, 12, 24, 11, turn=3); top = flat_house(v, 7, 6, 5, BRICK, .8, "orange_wool", 2, seed=4); roof_room(v, 2, -1, 3, 3, top, seed=2)
    v = c.at(17, 0, 32, 12, 20, 11, turn=2); top = flat_house(v, 8, 6, 6, BRICK, .9, None, 1, seed=7); sail(v, -5, 5, -4, 4, top, "lilac_wool")
    for i in range(5): v.put(v.box(-6 + i * 3 - (i > 2) * 0, -6 + i * 3 + 1, 2, 4, -6, -6), glass[i])
    water_tower(c.at(-8, 0, 36, 7, 22, 7), 11, 4)
    crates(c, [(-14, 18, 1), (-13, 18, 2), (-13, 19, 1), (8, 16, 2), (9, 16, 1), (28, 3, 1)])
    for x, z in ((-6, 16), (6, 24), (-26, 6), (27, 5), (-6, 44)): lamp_post(c, x, z)
    for i, (x, z, h, r) in enumerate([(-46, 30, 8, 5), (44, -26, 9, 5), (-38, -30, 7, 5)]): tree(c.at(x, 0, z, r + 2, h + r + 3, r + 2), h, r, i + 9)
    return c
