"""Oruna, the Namers: the first settlers, who named the worlds, built Meridian and left.
Frontier towns of sun baked brick and goldleaf timber: thick walls, flat roofs you can sleep on, beams that stick out,
lilac awnings against the long afternoon, water kept high in towers."""
import numpy as np
from worlds._draw import Canvas

BRICK = {"ochre_bricks": 6, "ochre_rock": 3, "mud_plaster": 2}
PLASTER = {"mud_plaster": 6, "ochre_rock": 2}
WOOD, BEAM, POST = "goldleaf_planks", "duskwood_log", "duskwood_planks"
PATH = {"coarse_dirt": 5, "path_stones": 2, "oruna_soil": 2}


def window(v, x, y, z, w=1, h=2, lit=True, sill=True):
    v.put(v.box(x, x + w - 1, y, y + h - 1, z, z), "cottage_window_lit" if lit else "air")
    if sill:
        v.put(v.box(x - 1, x + w, y - 1, y - 1, z, z), POST, only="built")
        v.put(v.box(x - 1, x + w, y + h, y + h, z, z), POST, only="built")


def flat_house(v, w, d, h, wall=BRICK, lit=1.0, awning=None, floors=1, porch=False, seed=0, door=0):
    """w, d half sizes. Front looks to +z."""
    top = h * floors
    v.put(v.box(-w, w, 0, 0, -d, d), "red_rock")
    v.shell(-w, w, 1, top, -d, d, wall)
    v.put(v.box(-w + 1, w - 1, 0, 0, -d + 1, d - 1), WOOD)
    v.put(v.box(-w, w, 1, 1, -d, d) & ~v.box(-w + 1, w - 1, 1, 1, -d + 1, d - 1), "red_rock")
    for sx in (-1, 1):
        for sz in (-1, 1):
            v.put((v.x == sx * w) & (v.z == sz * d) & (v.y >= 1) & (v.y <= top), BEAM)
    for f in range(1, floors + 1):
        y = f * h
        v.put(v.box(-w + 1, w - 1, y, y, -d + 1, d - 1), WOOD)
        v.put(((np.abs(v.z) == d + 1) & (np.abs(v.x) < w) & ((v.x + seed) % 3 == 0)) & (v.y == y), BEAM)
        for x in range(-w + 2, w - 1, 4):
            if abs(x - door) > 1 or f > 1:
                window(v, x, y - h + 2, d, 2 if (x + seed) % 3 else 1, 2, lit=(x * 7 + f * 3 + seed) % 10 < lit * 10)
            window(v, x, y - h + 2, -d, 1, 2, lit=(x * 5 + f + seed) % 10 < lit * 10)
        for s in (-w, w):
            z = (seed * 3 + f * 5 + s) % max(1, 2 * d - 5) - d + 3
            v.put(v.box(s, s, y - h + 2, y - h + 3, z, z), "cottage_window_lit" if (z + s + seed) % 10 < lit * 10 else "air")
            v.put(v.box(s + np.sign(s), s + np.sign(s), y - h + 1, y - h + 1, z - 1, z + 1), POST)
        v.one(0, y - 1, 0, "lantern")
    # parapet with a stepped middle
    p = v.box(-w, w, top + 1, top + 1, -d, d) & ~v.box(-w + 1, w - 1, top + 1, top + 1, -d + 1, d - 1)
    v.put(p & ((v.x + v.z + seed) % 5 != 0), wall)
    v.put(v.box(-w // 2, w // 2, top + 1, top + 2, d, d), wall)
    # door
    v.put(v.box(door, door, 1, 2, d, d), "air")
    v.put(v.box(door - 1, door + 1, 3, 3, d, d), POST)
    v.put(v.box(door - 1, door - 1, 1, 2, d, d) | v.box(door + 1, door + 1, 1, 2, d, d), BEAM)
    v.put(v.box(door - 1, door + 1, 0, 0, d + 1, d + 2), "red_rock")
    if awning:
        n = min(w - 1, 5)
        for i in range(3):
            v.put(v.box(door - n, door + n, 4 - (i == 2), 4 - (i == 2), d + 1 + i, d + 1 + i) & ((v.x + 40) % 4 < 2), awning, only="empty")
            v.put(v.box(door - n, door + n, 4 - (i == 2), 4 - (i == 2), d + 1 + i, d + 1 + i) & ((v.x + 40) % 4 >= 2), "wool", only="empty")
        for s in (-n, n):
            v.put(v.box(door + s, door + s, 1, 3 - 1, d + 3, d + 3), BEAM)
    if porch:
        v.put(v.box(-w, w, 0, 0, d + 1, d + 4), WOOD)
        v.put(v.box(-w, w, h, h, d + 1, d + 4), WOOD)
        v.put(v.box(-w, w, 1, h - 1, d + 4, d + 4) & ((v.x + w) % 4 == 0), BEAM)
        v.put(v.box(-w, w, 1, 1, d + 4, d + 4) & (np.abs(v.x - door) > 1) & ((v.x + w) % 4 != 0), POST)
    return top


def roof_room(v, x, z, w, d, y, wall=PLASTER, seed=0, cloth="lilac_wool"):
    """What people put on a flat roof: a small room, a sun sail, jars, washing, a chimney."""
    v.shell(x - w, x + w, y + 1, y + 4, z - d, z + d, wall)
    v.put(v.box(x - w, x + w, y + 5, y + 5, z - d, z + d), WOOD)
    v.put(v.box(x - w - 1, x + w + 1, y + 4, y + 4, z - d, z + d) & ((v.z + seed) % 2 == 0), BEAM, only="empty")
    v.put(v.box(x, x, y + 1, y + 2, z + d, z + d), "air")
    v.put(v.box(x - w, x - w, y + 2, y + 3, z, z), "cottage_window_lit")


def sail(v, x0, x1, z0, z1, y, cloth):
    for x in (x0, x1):
        for z in (z0, z1):
            v.put(v.box(x, x, y + 1, y + 3, z, z), BEAM)
    dip = (np.abs(v.x - (x0 + x1) / 2) < (x1 - x0) / 4) & (np.abs(v.z - (z0 + z1) / 2) < (z1 - z0) / 4)
    b = v.box(x0, x1, y + 3, y + 4, z0, z1)
    v.put(b & (((v.y == y + 3) & dip) | ((v.y == y + 4) & ~dip)), cloth)


def chimney(v, x, z, y0, y1):
    v.put(v.box(x, x + 1, y0, y1, z, z + 1), "brick_block")
    v.put(v.box(x, x + 1, y1 + 1, y1 + 1, z, z), "red_rock")


def ladder_stairs(v, x, z, y0, n, dx):
    """Open stairs along a wall, up to the roof."""
    for i in range(n):
        v.put(v.box(x + i * dx, x + i * dx, y0, y0 + i, z, z + 1), BRICK)


def yard(v, x0, x1, z0, z1, m=PLASTER, seed=0, gate=None):
    e = v.box(x0, x1, 1, 2, z0, z1) & ~v.box(x0 + 1, x1 - 1, 1, 2, z0 + 1, z1 - 1)
    v.put(e & ((v.y == 1) | (v.rand2(seed) > .3)), m, only="empty")
    if gate:
        v.put(v.box(gate[0] - 1, gate[0] + 1, 1, 2, gate[1], gate[1]), "air")


def crates(v, spots):
    for x, z, h in spots:
        v.put(v.box(x, x, 1, h, z, z), POST if (x + z) % 2 else WOOD)


def water_tower(v, h=13, r=4):
    for sx in (-1, 1):
        for sz in (-1, 1):
            v.line((sx * (r + 1), 0, sz * (r + 1)), (sx * (r - 1), h, sz * (r - 1)), BEAM, .7)
            v.line((sx * r, 4, -sz * r), (sx * (r - 1), h - 2, sz * (r - 1)), POST, .55)
    R = v.r()
    v.put((R <= r + 1.4) & (v.y == h), WOOD)
    v.put((R <= r + .4) & (v.y > h) & (v.y <= h + 7), WOOD)
    v.put((R <= r + .4) & ((v.y == h + 2) | (v.y == h + 6)) & (R > r - .8), "copper_block")
    v.put((R <= r - .6) & (v.y > h) & (v.y <= h + 6), "water")
    for i in range(5):
        v.put((R <= r + 1.4 - i * 1.25) & (v.y == h + 8 + i), POST)
    v.put(v.box(r + 1, r + 1, 1, h, 0, 0), WOOD)


def windmill(v, h=17, seed=0):
    R = v.r()
    v.put((R <= 5.2 - v.y * .12) & (R > 4.0 - v.y * .12) & (v.y >= 1) & (v.y <= h), BRICK)
    v.put((R <= 4.0 - v.y * .12) & (v.y >= 1) & (v.y < h), "air")
    v.put((R <= 5.2) & (v.y == 0), "red_rock")
    v.put((R <= 5.0 - v.y * .12) & ((v.y == 6) | (v.y == 12)), POST, only="built")
    v.put((R < 4) & ((v.y == 6) | (v.y == 12)), WOOD)
    for y in (3, 9, 14):
        v.put((np.abs(v.x) < 1) & (v.y >= y) & (v.y <= y + 1) & (R > 2.5), "cottage_window_lit", only="built")
    for i in range(5):
        v.put((R <= 4.6 - i) & (v.y == h + 1 + i), "roof_tile_red")
    v.put(v.box(0, 0, 1, 2, 3, 6), "air")
    # sails, tilted a little so no two mills look the same
    cy = h
    v.put((np.abs(v.x) < 1) & (v.y == cy) & (v.z >= 3) & (v.z <= 7), BEAM)
    for k in range(4):
        t = seed * .35 + .4 + k * np.pi / 2
        c, s = np.cos(t), np.sin(t)
        u, w = v.x * c + (v.y - cy) * s, -v.x * s + (v.y - cy) * c
        v.put((v.z == 7) & (u > 0) & (u < 11.5) & (np.abs(w) < .6), BEAM)
        v.put((v.z == 7) & (u > 2.5) & (u < 11.5) & (w >= .6) & (w < 3.4) & ~((np.floor(u) == 7)), "wool", only="empty")


def lander(v):
    """The ship they came in. It never left, so it became the town hall."""
    H = 15
    body = (np.abs(v.z) <= 8 - np.maximum(0, np.abs(v.x) - 9) * .7 - np.maximum(0, v.y - 9) * .8) & (np.abs(v.x) <= 17 - np.maximum(0, v.y - 7) * 1.1) & (v.y >= 2) & (v.y <= H)
    v.put(body, "hull_panel")
    inner = (np.abs(v.z) <= 6 - np.maximum(0, np.abs(v.x) - 9) * .7 - np.maximum(0, v.y - 8) * .8) & (np.abs(v.x) <= 15 - np.maximum(0, v.y - 6) * 1.1) & (v.y >= 3) & (v.y <= H - 2)
    v.put(inner, "air")
    v.put(inner & (v.y == 3), WOOD)
    v.put(inner & (v.y == 9), WOOD)
    v.put(body & ~inner & (v.y == 8), "orange_trim")
    v.put(body & ~inner & (v.y <= 3), "old_steel")
    v.put(body & ~inner & (np.abs(v.x) % 6 == 5) & (v.y > 3), "old_steel")
    v.put(body & ~inner & (v.y >= 5) & (v.y <= 6) & (np.abs(v.x) % 6 < 3) & (np.abs(v.x) < 14), "cottage_window_lit")
    v.put(body & ~inner & (v.y >= 11) & (v.y <= 12) & (np.abs(v.x) % 4 < 2), "cottage_window_lit")
    # nose cockpit
    v.put(body & (v.x > 11) & (v.y >= 9) & (v.y <= 11), "glass")
    # engines at the back, cold and full of flowers
    for z in (-4, 4):
        rr = np.sqrt((v.y - 6.0) ** 2 + (v.z - z) ** 2.0)
        v.put((rr <= 3.3) & (v.x < -14) & (v.x >= -20), "old_steel")
        v.put((rr <= 3.4) & (v.x == -19), "orange_trim", only="built")
        v.put((rr <= 2.0) & (v.x < -17), "air")
        v.put((rr <= 2.0) & (v.x == -17), "goldleaf_leaves")
    # legs
    for sx in (-10, 10):
        for sz in (-1, 1):
            v.line((sx, 4, sz * 6), (sx + (2 if sx > 0 else -2), 0, sz * 11), "old_steel", .8)
            v.put(v.box(sx - 1 + (2 if sx > 0 else -2), sx + 1 + (2 if sx > 0 else -2), 0, 0, sz * 11 - 1, sz * 11 + 1), "orange_trim")
    # grand stairs and a doorway cut into the side, with banners
    v.put(v.box(-2, 2, 4, 7, 5, 9), "air")
    for i in range(4):
        v.put(v.box(-3, 3, 0, 3 - i, 9 + i, 9 + i), "red_rock")
    v.put(v.box(-3, 3, 0, 3, 7, 8), "red_rock")
    for s in (-4, 4):
        v.put(v.box(s, s, 4, 8, 9, 9), "navy_panel")
        v.one(s, 9, 9, "gold_block"); v.one(s, 6, 9, "gold_block")
    # mast with a beacon
    v.put(v.box(-6, -6, H, H + 14, 0, 0), "iron_block")
    v.put(v.box(-8, -4, H + 9, H + 9, 0, 0) | v.box(-6, -6, H + 6, H + 6, -2, 2), "iron_block")
    v.one(-6, H + 15, 0, "energy_block")
    # a dish on the roof
    R = np.sqrt((v.x - 3.0) ** 2 + (v.z * 1.0) ** 2)
    v.put(v.box(3, 3, H, H + 3, 0, 0), "old_steel")
    for i in range(3):
        v.put((R <= 1.6 + i * 1.3) & (R > .2 + i * 1.3) & (v.y == H + 4 + i), "hull_panel")
    v.one(3, H + 7, 0, "orange_trim")


def market_stall(v, cloth, seed=0):
    for sx in (-2, 2):
        for sz in (-1, 1):
            v.put(v.box(sx, sx, 1, 3 - (sz > 0), sz * 1, sz), BEAM)
    v.put(v.box(-3, 3, 4, 4, -1, 0) & (v.x % 2 == 0), cloth); v.put(v.box(-3, 3, 4, 4, -1, 0) & (v.x % 2 != 0), "wool")
    v.put(v.box(-3, 3, 3, 3, 1, 2) & (v.x % 2 == 0), cloth); v.put(v.box(-3, 3, 3, 3, 1, 2) & (v.x % 2 != 0), "wool")
    v.put(v.box(-2, 2, 1, 1, 0, 0), WOOD)
    goods = ["goldleaf_leaves", "copper_block", "lilac_wool", "red_rock", "salt_block"]
    v.one(-1 + seed % 3, 2, 0, goods[seed % 5])


def lamp_post(v, x, z, h=4):
    v.put(v.box(x, x, 1, h, z, z), BEAM)
    v.one(x, h + 1, z, "lantern")
    v.one(x, h + 2, z, POST)


def field(v, w, d, crop, seed=0):
    v.put(v.box(-w, w, 0, 0, -d, d), "oruna_soil")
    v.put(v.box(-w, w, 1, 1, -d, d) & (v.rand(seed) < .92), crop)
    ditch = v.box(-w, w, 0, 0, 0, 0)
    v.put(v.box(-w, w, 1, 1, 0, 0), "air"); v.put(ditch, "water")
    e = v.box(-w - 1, w + 1, 1, 1, -d - 1, d + 1) & ~v.box(-w, w, 1, 1, -d, d)
    v.put(v.box(-w - 1, w + 1, 0, 0, -d - 1, d + 1) & ~v.box(-w, w, 0, 0, -d, d), "red_rock")
    v.put(e & ((v.x + v.z) % 3 == 0), BEAM)
    v.put(e & ((v.x + v.z) % 3 != 0) & ~((np.abs(v.x) < 2) & (v.z > 0)), POST)


def tree(v, h=8, r=5, seed=0):
    v.put(v.box(0, 0, 0, h, 0, 0) | v.box(1, 1, 0, 2, 0, 0) | v.box(0, 0, 0, 1, 1, 1), "goldleaf_log")
    n = v.noise(3, seed)
    q = (v.x ** 2.0 + v.z ** 2.0) / r ** 2 + ((v.y - h - 1) / (r * .62)) ** 2
    v.put(q + (n - .5) * .7 <= 1, "goldleaf_leaves", only="empty")


def first_landing():
    c = Canvas(78, 46, 70, down=6)
    R = c.r()
    # streets: a round square around the lander, one long street, two lanes
    n = c.noise(5, 1)
    c.put((np.sqrt((c.x / 27.0) ** 2 + (c.z / 23.0) ** 2) < 1 + (n - .5) * .1) & (c.y == 0), PATH)
    bend = 6 * np.sin(c.x / 26.0)
    c.put((np.abs(c.z - 24 - bend) < 3.4 + (n - .5)) & (np.abs(c.x) < 74) & (c.y == 0), PATH)
    c.put((np.abs(c.x + 30 + c.z * .12) < 2.4) & (c.z < 26) & (c.z > -56) & (c.y == 0), PATH)
    c.put((np.abs(c.z + 24 - c.x * .1) < 2.0) & (c.x > -32) & (c.x < 60) & (c.y == 0), PATH)
    lander(c.at(0, 0, -2, 24, 40, 16))
    # west side: the store with its roof garden, the inn, two homes that share a yard
    v = c.at(-44, 0, 10, 16, 26, 14)
    flat_house(v, 9, 6, 6, awning="lilac_wool", floors=2, lit=.6, seed=1, door=2)
    roof_room(v, -5, -2, 3, 3, 12); sail(v, 1, 8, -4, 3, 12, "lilac_wool"); chimney(v, 7, -6, 13, 17)
    v = c.at(-64, 0, 14, 12, 20, 12, turn=3)
    flat_house(v, 6, 5, 5, wall=PLASTER, lit=.5, seed=4, porch=True); chimney(v, -5, -4, 6, 10)
    yard(v, 7, 12, -6, 5, gate=(9, 5)); crates(v, [(9, -3, 2), (10, -3, 1), (9, -2, 1)])
    v = c.at(-61, 0, 40, 14, 24, 12, turn=2)
    flat_house(v, 6, 5, 5, lit=.7, seed=11, door=-1); ladder_stairs(v, 7, -4, 1, 1, 1)
    for i in range(5):
        v.put(v.box(7, 8, 1, 1 + i, 4 - i * 2, 5 - i * 2), BRICK)
    sail(v, -4, 3, -3, 3, 5, "orange_wool")
    v = c.at(-36, 0, 42, 16, 26, 12, turn=2)
    flat_house(v, 8, 6, 5, awning="orange_wool", lit=.8, seed=3, door=-2, floors=1)
    roof_room(v, 4, -1, 3, 4, 5, BRICK); sail(v, -7, -1, -4, 2, 5, "orange_wool")
    # east side: the tall inn, the seed store, the school
    v = c.at(36, 0, 6, 14, 30, 12)
    flat_house(v, 7, 5, 5, wall=PLASTER, awning="lilac_wool", floors=2, lit=.8, seed=2, door=-3)
    roof_room(v, 3, -1, 3, 3, 10, BRICK, 1); chimney(v, -6, -4, 11, 15)
    v = c.at(56, 0, 10, 13, 20, 12)
    flat_house(v, 6, 6, 5, lit=.5, seed=7, porch=True); sail(v, -5, 2, -5, 1, 5, "lilac_wool")
    yard(v, -11, -7, -6, 6, BRICK, 3, gate=(-9, 6)); crates(v, [(-9, -4, 2), (-10, -4, 1)])
    v = c.at(45, 0, 42, 16, 24, 14, turn=2)
    flat_house(v, 10, 6, 6, awning="orange_wool", lit=.8, seed=5, door=4)
    v.shell(-9, -4, 7, 15, -5, 0, PLASTER, roof=WOOD); v.put(v.box(-10, -3, 16, 16, -6, 1), "roof_tile_red"); v.put(v.box(-9, -4, 17, 17, -5, 0), "roof_tile_red"); v.put(v.box(-7, -6, 18, 18, -3, -2), "roof_tile_red")
    v.put((v.box(-7, -6, 11, 14, -5, 0) | v.box(-9, -4, 11, 14, -3, -2)), "air"); v.put(v.box(-7, -6, 13, 14, -3, -2), "copper_block"); v.put(v.box(-9, -4, 10, 10, -5, 0), WOOD)
    v = c.at(14, 0, 44, 13, 26, 12, turn=2)
    flat_house(v, 6, 5, 5, wall=PLASTER, floors=2, lit=.6, seed=6)
    v.put(v.box(-6, 6, 6, 6, 6, 8), WOOD); v.put(v.box(-6, 6, 7, 7, 8, 8), POST); v.put(v.box(-6, 6, 1, 5, 8, 8) & (np.abs(v.x) % 6 == 0), BEAM); v.put(v.box(0, 0, 7, 8, 5, 5), "air")
    chimney(v, 4, -5, 11, 14)
    # north: farm houses along the lane
    v = c.at(-46, 0, -16, 13, 20, 12, turn=3)
    flat_house(v, 6, 5, 5, wall=PLASTER, lit=.4, seed=9, awning="lilac_wool"); yard(v, -12, -7, -5, 5, gate=(-9, 5)); chimney(v, 4, -5, 6, 10)
    v = c.at(-14, 0, -40, 14, 20, 12)
    flat_house(v, 7, 5, 5, lit=.6, seed=8, porch=True); roof_room(v, -3, -1, 3, 3, 5, PLASTER, 1); chimney(v, 5, -5, 6, 11)
    v = c.at(16, 0, -38, 14, 24, 12)
    flat_house(v, 8, 5, 6, wall=BRICK, lit=.4, seed=10, door=1)
    v.put(v.box(-9, 9, 7, 7, -6, 6), "roof_tile_red"); [v.put(v.box(-9, 9, 7 + i, 7 + i, -6 + i, 6 - i), "roof_tile_red") for i in range(1, 6)]
    # smithy: open sided, with a chimney
    v = c.at(66, 0, 41, 9, 22, 9, turn=2)
    v.put(v.box(-6, 6, 0, 0, -5, 5), "red_rock")
    v.put(v.box(-6, 6, 1, 5, -5, -5) | v.box(-6, -6, 1, 5, -5, 2), BRICK)
    v.put(v.box(-7, 7, 6, 6, -6, 6), POST); v.put(v.box(-5, 5, 7, 7, -4, 4), POST)
    for x in (-6, 0, 6):
        v.put(v.box(x, x, 1, 5, 5, 5), BEAM)
    v.put(v.box(3, 6, 1, 15, -5, -2), "brick_block"); v.put(v.box(4, 5, 1, 15, -4, -3), "air"); v.put(v.box(4, 5, 1, 1, -4, -3), "magma_rock")
    v.put(v.box(4, 5, 2, 3, -2, -2), "air"); v.one(1, 1, -3, "furnace"); v.one(0, 1, 0, "iron_block"); v.one(-3, 1, -4, "crafting_table"); v.one(-2, 5, 0, "lantern")
    water_tower(c.at(-68, 0, 8, 8, 30, 8), 13, 4)
    water_tower(c.at(34, 0, -46, 8, 26, 8), 9, 3)
    windmill(c.at(60, 0, -38, 13, 34, 9), 18, seed=1)
    field(c.at(38, 0, -14, 12, 4, 7), 9, 5, "sungrain_crop", 1)
    field(c.at(-66, 0, -34, 9, 4, 14), 6, 11, "wheat_crop", 2)
    field(c.at(-44, 0, -46, 12, 4, 9), 8, 6, "sungrain_crop", 3)
    for i, (x, z, t) in enumerate([(-15, 27, 2), (-5, 28, 2), (8, 21, 0), (-22, 18, 1)]):
        market_stall(c.at(x, 0, z + 5 * (t == 2) - 3 * (t == 0), 4, 6, 4, turn=t), ["lilac_wool", "orange_wool", "orange_wool", "lilac_wool"][i], i)
    # well
    v = c.at(20, 0, 17, 4, 8, 4)
    v.put((v.r() < 2.6) & (v.y >= 0) & (v.y <= 1), "red_rock"); v.put((v.r() < 1.5) & (v.y <= 1) & (v.y > -5), "water"); v.put((v.r() < 1.5) & (v.y == 1), "air")
    v.put(v.box(-2, -2, 2, 4, 0, 0) | v.box(2, 2, 2, 4, 0, 0) | v.box(-2, 2, 5, 5, 0, 0), BEAM)
    for x, z in [(-26, 20), (-26, -12), (24, -20), (28, 20), (-52, 26), (-70, 28), (52, 28), (72, 25), (6, 31), (-34, -36), (8, -28)]:
        lamp_post(c, x, z)
    for i, (x, z, h, r) in enumerate([(-24, -26, 8, 5), (25, -4, 7, 4), (-58, 22, 9, 6), (4, -56, 8, 5), (72, 10, 7, 5), (-26, 56, 8, 5), (30, 60, 9, 6), (48, -58, 7, 4)]):
        tree(c.at(x, 0, z, r + 2, h + r + 3, r + 2), h, r, i)
    return c


def terrace_mine():
    """Violet Deep. They followed the lumite down in steps, and the pit is shaped like greed: wide, then narrow."""
    c = Canvas(84, 46, 70, down=44)
    n = c.noise(7, 5)
    sq = (np.abs(c.x / 1.22) ** 3 + np.abs(c.z * 1.0) ** 3) ** (1 / 3.0) + (n - .5) * 5
    # the pit: six benches
    bench = np.floor(-c.y / 6.0)
    c.put((sq < 48 - bench * 6.6) & (c.y <= 0) & (c.y > -36), "air")
    face = (sq >= 48 - bench * 6.6) & (sq < 50.5 - bench * 6.6) & (c.y <= 0) & (c.y > -37)
    c.put(face, {"violet_stone": 7, "violet_cobble": 3, "titanium_ore": .5, "violet_iron_ore": .8, "lumite_ore": .5}, seed=2)
    c.put((sq < 48 - (bench + 0) * 6.6) & (c.y == -36), {"violet_cobble": 3, "gravel": 2})
    # the vein they wanted, at the very bottom
    for x, z, h, r in [(-3, 2, 13, 2.6), (3, -4, 9, 2.0), (-8, -3, 7, 1.8), (6, 4, 6, 1.6), (1, 7, 8, 1.7)]:
        v = c.at(x, -36, z, 6, h, 6); lean = v.y * (x * .03); v.put(np.abs(v.x - lean) + np.abs(v.z) <= r * (1 - v.y / (h + 1.0)) + .6, "lumite_crystal")
    # haul road spiralling down the benches, held by timber
    for i in range(6):
        y = -6 * i; s = 1 if i % 2 else -1; r = 46 - i * 6.6
        c.put(c.box(min(-s * 14, -s * 9), max(-s * 14, -s * 9), y - 1, y, min(s * (r - 5), s * (r + 6)), max(s * (r - 5), s * (r + 6))), "violet_cobble"); c.put(c.box(min(-s * 14, -s * 9), max(-s * 14, -s * 9), y + 1, min(0, y + 4), min(s * (r - 5), s * (r + 6)), max(s * (r - 5), s * (r + 6))), "air")
        for k in range(7):
            x = s * (-10 + k * 3)
            c.put((c.x >= x) & (c.x <= x + 2) & (np.abs(c.z - s * (r - 2)) <= 2.5) & (c.y <= y - k) & (c.y > y - k - 2), "violet_cobble"); c.put((c.x >= x) & (c.x <= x + 2) & (np.abs(c.z - s * (r - 2)) <= 2.5) & (c.y > y - k) & (c.y < y - k + 5), "air", only=["violet_stone", "violet_cobble"])
        c.put((c.y > y - 5) & (c.y <= y) & (np.abs(c.z - s * (r + 1)) < 1) & (c.x % 6 == 0) & (np.abs(c.x) < 24), BEAM)
        for x in (-18, 6, 22):
            c.one(x, y - 4, s * int(r - 5), "lantern") if i else None
    # tunnels leaving the lower benches
    for (x, y, z, dx, dz, L) in [(33, -17, 0, 1, 0, 26), (-28, -23, 4, -1, 0, 30), (4, -29, -17, 0, -1, 24), (-6, -11, 34, 0, 1, 20)]:
        for i in range(L):
            X, Z = x + dx * i, z + dz * i; b = c.box(X - 2 * abs(dz), X + 2 * abs(dz), y, y + 3, Z - 2 * abs(dx), Z + 2 * abs(dx)); c.put(b, "air"); c.put(c.box(X - 2 * abs(dz), X + 2 * abs(dz), y - 1, y - 1, Z - 2 * abs(dx), Z + 2 * abs(dx)), "gravel"); c.put(c.box(X, X, y - 1, y - 1, Z, Z), "rusty_steel")
            if i % 5 == 1:
                c.put(c.box(X - 2 * abs(dz), X + 2 * abs(dz), y, y + 3, Z - 2 * abs(dx), Z + 2 * abs(dx)) & ((c.y == y + 3) | (np.abs(c.x - X) + np.abs(c.z - Z) == 2)), BEAM); c.one(X, y + 2, Z, "lantern") if i % 10 == 1 else None
            if i > L - 3:
                c.put(c.box(X - 2, X + 2, y, y + 3, Z - 2, Z + 2) & (c.rand(4) > .4), {"titanium_ore": 1, "lumite_ore": 1, "violet_cobble": 2})
    # the great crane that leans over the hole
    v = c.at(-60, 0, -8, 80, 46, 14)
    v.shell(-8, 8, 1, 8, -8, 8, BRICK, roof=WOOD); v.put(v.box(-8, 8, 0, 0, -8, 8), "red_rock"); v.put(v.box(-9, 9, 9, 9, -9, 9), POST)
    for x in (-8, 8):
        for z in (-8, 8):
            v.put((v.x == x) & (v.z == z) & (v.y >= 1) & (v.y <= 9), BEAM)
    v.put(v.box(-5, 6, 4, 5, -8, 8) & (np.abs(v.z) == 8) & (v.x % 4 < 2), "cottage_window_lit"); v.put(v.box(-1, 0, 1, 3, 8, 8), "air"); v.one(0, 7, 0, "lantern")
    for z in (-4, 4):
        v.line((-3, 9, z), (0, 36, 0), BEAM, 1.0); v.line((6, 9, z), (0, 36, 0), BEAM, .9); v.line((4, 12, z), (58, 27, z * .3), POST, .9); v.line((3, 17, z), (56, 29, z * .3), POST, .6)
        for i in range(10):
            v.line((8 + i * 5, 13 + i * 1.4, z * (1 - i * .07)), (10.5 + i * 5, 18.6 + i * 1.18, z * (1 - i * .07)), BEAM, .5)
    v.line((0, 36, 0), (56, 29, 0), "black_iron", .5); v.line((0, 36, 0), (-20, 1, 0), "black_iron", .5); v.put(v.box(-23, -18, 0, 4, -3, 3), {"violet_cobble": 3, "violet_stone": 1})
    v.put(v.box(-1, 1, 36, 37, -1, 1), "copper_block"); v.put((v.x == 57) & (v.z == 0) & (v.y < 28) & (v.y > -20), "black_iron")
    w = c.at(-3, -24, -8, 4, 5, 4); w.put((np.maximum(np.abs(w.x), np.abs(w.z)) <= 2) & (w.y >= 0) & (w.y <= 3), WOOD); w.put((np.maximum(np.abs(w.x), np.abs(w.z)) <= 1) & (w.y >= 1) & (w.y <= 3), {"lumite_ore": 1, "violet_cobble": 2}); w.put((np.maximum(np.abs(w.x), np.abs(w.z)) == 2) & (w.y == 2), "copper_block")
    # sheds, sorting house and a row of bunks along the rim
    v = c.at(66, 0, -30, 14, 24, 12); flat_house(v, 9, 6, 6, wall=PLASTER, floors=1, lit=.6, seed=3, porch=True); chimney(v, -7, -5, 7, 12)
    v = c.at(70, 0, 14, 12, 24, 14, turn=1); flat_house(v, 10, 5, 5, lit=.5, seed=12, awning="orange_wool"); roof_room(v, 5, 0, 3, 3, 5)
    v = c.at(52, 0, 54, 16, 26, 12, turn=2)
    for x in (-10, -3, 4, 11):
        for z in (-6, 6):
            v.put(v.box(x, x, 0, 8 + (z < 0) * 4, z, z), BEAM)
    for i in range(14):
        v.put(v.box(-12, 13, 13 - i // 3, 13 - i // 3, -7 + i, -7 + i), POST if i % 4 else WOOD)
    v.put(v.box(-9, -4, 1, 2, -4, 3), "violet_cobble"); v.put(v.box(-1, 3, 1, 3, -4, 0), "copper_block"); v.put(v.box(-1, 3, 1, 3, -4, 0) & (v.y == 2), "black_iron"); v.put(v.box(7, 9, 1, 1, -3, 4), WOOD); v.one(6, 1, -3, "furnace"); v.one(6, 1, -2, "furnace"); v.one(0, 8, -5, "lantern")
    water_tower(c.at(-66, 0, 34, 8, 28, 8), 11, 3)
    # heaps of what they did not want
    for x, z, r, h in [(-40, 58, 13, 10), (-22, -60, 10, 7), (24, -62, 14, 9)]:
        q = np.sqrt((c.x - x) ** 2.0 + (c.z - z) ** 2.0) + (n - .5) * 6
        c.put((c.y <= h * (1 - q / r)) & (c.y >= 0) & (q < r), {"violet_cobble": 5, "gravel": 2, "oruna_soil": 2}, only="empty")
    for x, z in [(-44, 46), (40, 48), (58, -12), (-50, -36), (56, 28), (0, -56)]:
        lamp_post(c, x, z)
    for i, x in enumerate((60, 63, 60, 64)):
        c.put(c.box(x, x + 1, 1 + (i > 1) * 0, 2, 34 + i * 2, 35 + i * 2), "crate" if i % 2 else "barrel")
    return c
