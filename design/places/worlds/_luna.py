"""Luna, the Quiet Works: the Namers' workshop, where Meridian Station was built piece by piece.
White hull panels, eight sided rooms banked with moon dust against the cold, orange seams, long glass tubes.
Everything is bolted, numbered and tidy, and every chair faces Earth."""
import numpy as np
from worlds._draw import Canvas

HULL = {"hull_panel": 9, "white_steel": 1}
DUST = {"regolith": 5, "moonstone": 1}


def oct_r(v):
    ax, az = np.abs(v.x), np.abs(v.z)
    return np.maximum(np.maximum(ax, az), (ax + az) * .7071)


def bank(v, dist, h=4, slope=1.4):
    """Dust pushed up against a wall. dist: blocks from the wall."""
    n = v.noise(6, 7) * 1.6
    v.put((dist > 0) & (v.y >= 0) & (v.y <= h - dist / slope + n - .8) & (dist < h * slope + 2), DUST, only="empty")


def oct_module(v, r, h, floors=1, dark=False, lit=.6, seed=0, roof=True, berm=4):
    q = oct_r(v)
    fh = h // floors
    v.put((q <= r - 1) & (v.y >= 1) & (v.y <= h), "air")
    wall = (q <= r) & (q > r - 1)
    v.put(wall & (v.y >= 0) & (v.y <= h), "old_steel" if dark else "hull_panel")
    ax, az = np.abs(v.x), np.abs(v.z)
    v.put(wall & (np.abs(ax - az * .4142) < .8) | wall & (np.abs(az - ax * .4142) < .8), "old_steel", only="hull_panel")
    v.put((q <= r - 1) & (v.y % fh == 0) & (v.y < h), "metal_panel")
    for f in range(floors):
        y = f * fh
        face = (np.minimum(ax, az) <= r * .28)
        v.put(wall & face & (v.y >= y + 2) & (v.y <= y + 3), "polished_basalt")
        v.put(wall & face & (v.y >= y + 2) & (v.y <= y + 3) & (v.rand2(seed + f) < lit), "office_window_lit")
        v.put((q <= .5) & (v.y == y + fh - 1), "lamp")
    v.put(wall & (v.y == h), "orange_trim")
    if roof:
        v.put((q <= r) & (v.y == h + 1), "hull_panel"); v.put((q <= r - 2) & (v.y == h + 2), "old_steel"); v.put((q <= r - 3) & (v.y == h + 2), "hull_panel")
    if berm:
        bank(v, q - r, berm)


def tube(v, half, lit=True):
    """A glass corridor along x."""
    q = np.sqrt((v.y - 2.0) ** 2 + v.z ** 2.0)
    on = np.abs(v.x) <= half
    rib = v.x % 5 == 0
    v.put(on & (q <= 3.4), "hull_panel", only="empty")
    v.put(on & (q <= 3.4) & (q > 2.4) & ~rib & (v.y >= 2), "glass")
    v.put(on & (q <= 2.4) & (v.y >= 1), "air")
    v.put(on & (q <= 2.6) & (v.y == 0), "metal_panel")
    v.put(on & rib & (q <= 3.9) & (q > 2.4) & (v.y >= 0), "old_steel")
    v.put(on & (v.x % 10 == 0) & (v.z == 0) & (v.y == 4), "lamp")
    bank(v, np.where(on, np.abs(v.z) - 3.2, 99), 2)


def dish(v, r, h, tilt=.5):
    v.put((oct_r(v) <= 3) & (v.y >= 0) & (v.y <= 2), "old_steel")
    v.put((v.r() <= 1.4) & (v.y > 2) & (v.y <= h), "hull_panel")
    v.put((np.abs(v.x) <= 2) & (np.abs(v.z) <= 1) & (np.abs(v.y - h) <= 2), "orange_trim")
    n = np.array([0, np.cos(tilt), np.sin(tilt)])
    cy = h + 3
    u = (v.y - cy) * n[1] + v.z * n[2]
    e = np.sqrt(np.maximum(0, v.x ** 2.0 + (v.y - cy) ** 2.0 + v.z ** 2.0 - u ** 2))
    shape = e ** 2 / (2.3 * r)
    v.put((e <= r) & (np.abs(u - shape) < .75), "hull_panel")
    v.put((e <= r) & (e > r - 1.1) & (np.abs(u - shape) < .8), "old_steel")
    tip = n * (r * .75)
    v.line((0, cy, 0), (tip[0], cy + tip[1], tip[2]), "old_steel", .6)
    v.put((v.x == 0) & (v.y == round(cy + tip[1])) & (v.z == round(tip[2])), "energy_block")


def solar(v, w, seed=0):
    v.put((v.x == 0) & (v.z == 0) & (v.y <= 3) & (v.y >= 0), "old_steel")
    p = np.abs(v.y - 3 - np.round(v.z * .6)) < .6
    v.put(p & (np.abs(v.x) <= w) & (np.abs(v.z) <= 2), "solar_glass")
    v.put(p & (np.abs(v.x) == w + 1) & (np.abs(v.z) <= 2), "hull_panel")


def pad(v, r=13):
    q = oct_r(v)
    v.put((q <= r) & (v.y == 0), "metal_panel"); v.put((q <= r) & (q > r - 1) & (v.y == 0), "orange_trim")
    v.put((q <= r * .55) & (q > r * .55 - 1) & (v.y == 0), "hull_panel")
    v.put((q <= r) & (q > r - 1) & (v.y == 0) & ((v.x + v.z) % 6 == 0), "lamp")
    v.put((np.abs(v.x) <= 1) & (np.abs(v.z) <= 4) & (v.y == 0) | (np.abs(v.z) <= 0) & (np.abs(v.x) <= 3) & (v.y == 0), "orange_trim")


def rover(v, body="hull_panel"):
    v.put(v.box(-4, 4, 2, 3, -2, 2), body); v.put(v.box(1, 4, 4, 4, -2, 2), body); v.put(v.box(2, 4, 4, 4, -1, 1), "glass"); v.put(v.box(4, 4, 3, 3, -1, 1), "lamp")
    for x in (-3, 0, 3):
        for z in (-3, 3):
            v.put(v.box(x - 0, x + 1, 0 + 1, 2, z, z), "black_iron")
    v.put(v.box(-4, -1, 4, 4, -1, 1), "orange_trim"); v.put(v.box(-3, -3, 5, 7, 0, 0), "old_steel")


def tranquility_base():
    c = Canvas(84, 44, 66, down=5)
    # the garden dome
    v = c.at(0, 0, 0, 34, 40, 34)
    q, R = oct_r(v), v.r()
    v.put((q <= 20) & (v.y >= 0) & (v.y <= 5), "hull_panel")
    v.put((q <= 20) & (q > 19) & (v.y == 5), "orange_trim")
    v.put((q <= 20) & (q > 19) & (v.y == 3) & (np.minimum(np.abs(v.x), np.abs(v.z)) < 6) & (v.x % 3 != 0), "office_window_lit")
    v.put((R <= 17) & (v.y >= 1) & (v.y <= 5), "air")
    d = np.sqrt(R ** 2 + ((v.y - 4) * 1.12) ** 2)
    shell = (d <= 18.6) & (d > 17.5) & (v.y >= 5)
    a = np.arctan2(v.z, v.x)
    v.put(shell, "glass")
    v.put(shell & ((np.abs(((a * 8 / np.pi) % 2) - 1) * np.maximum(R, 1) < 1.1) | (np.abs(v.y - 11) < .6) | (np.abs(v.y - 17) < .6) | (R < 2.6)), "hull_panel")
    v.put((d <= 17.5) & (v.y >= 5), "air")
    # inside: soil, a pond, trees that were small once
    v.put((R <= 17) & (v.y <= 0) & (v.y > -4), "dirt"); v.put((R <= 17) & (v.y == 0), "grass_block")
    path = (np.abs(R - 10) < 1.2) | ((np.minimum(np.abs(v.x), np.abs(v.z)) < 1.6) & (R > 10))
    v.put(path & (R <= 17) & (v.y == 0), "moonstone_bricks")
    v.put((R <= 4.4) & (v.y == 0), "moonstone_bricks"); v.put((R <= 3.3) & (v.y <= 0) & (v.y > -2), "water"); v.put((R <= .6) & (v.y <= 2) & (v.y >= 0), "moonstone_bricks"); v.put((R <= .6) & (v.y == 3), "lamp")
    v.put((R <= 16) & ~path & (R > 5) & (v.y == 1) & (v.rand(3) < .22), "tall_grass"); v.put((R <= 16) & ~path & (R > 5) & (v.y == 1) & (v.rand(4) < .07), "wildflower")
    for i, (x, z, h, r) in enumerate([(-7, -10, 7, 4), (10, 9, 6, 4), (-11, 8, 5, 3), (11, -9, 4, 3)]):
        t = v.at(x, 0, z, r + 1, h + r + 2, r + 1)
        t.put((t.x == 0) & (t.z == 0) & (t.y >= 1) & (t.y <= h), "oak_log")
        t.put((t.r() / r) ** 2 + ((t.y - h) / (r * .7)) ** 2 + (t.noise(3, i) - .5) * .8 <= 1, "oak_leaves", only="empty")
    bank(v, q - 20, 4)
    # long house for sleeping, to the west
    v = c.at(-52, 0, 0, 24, 20, 16)
    y0 = 1.0
    q = np.sqrt((v.y - y0) ** 2.0 + v.z ** 2.0)
    on = np.abs(v.x) <= 18
    v.put(on & (q <= 8.5) & (v.y >= 0), "hull_panel"); v.put(on & (np.abs(v.x) < 18) & (q <= 7.4) & (v.y >= 1), "air"); v.put(on & (q <= 8.5) & (v.y == 0), "metal_panel")
    v.put(on & (q <= 9.1) & (q > 7.4) & (v.y >= 0) & (np.abs(v.x) % 9 == 0), "old_steel")
    v.put(on & (q <= 8.5) & (q > 7.4) & (v.y >= 4) & (v.y <= 5) & (np.abs(v.x) % 9 > 2) & (np.abs(v.x) % 9 < 7), "office_window_lit")
    v.put((np.abs(v.x) == 18) & (q < 5) & (v.y > 1) & (v.y < 5), "office_window_lit"); v.put((np.abs(v.z) <= 1) & (np.abs(v.x) >= 18) & (np.abs(v.x) < 20) & (v.y >= 1) & (v.y <= 3), "air")
    for x in range(-15, 17, 5):
        v.put(v.box(x, x + 1, 1, 1, -6, -6) | v.box(x, x + 1, 1, 1, 6, 6), "bed"); v.one(x, 7, 0, "lamp")
        v.put(v.box(x + 3, x + 3, 1, 4, -7, -3) | v.box(x + 3, x + 3, 1, 4, 3, 7), "old_steel", only=["air"])
    bank(v, np.where(on, np.abs(v.z) - 8.0, np.maximum(np.abs(v.x) - 18, np.abs(v.z) - 6)), 5)
    # the laboratory tower, north east
    v = c.at(36, 0, -34, 20, 44, 20)
    oct_module(v, 9, 18, 3, seed=1, lit=.7)
    w = v.at(0, 20, 0, 9, 20, 9); oct_module(w, 5, 5, 1, dark=True, lit=1, seed=2, berm=0)
    v.put((v.r() < .6) & (v.y >= 27) & (v.y <= 40), "old_steel"); v.put((np.abs(v.x) <= 2) & (v.z == 0) & (v.y == 33), "old_steel"); v.one(0, 41, 0, "energy_block")
    v.put(v.box(9, 12, 7, 7, -3, 3), "metal_grate"); v.put((v.box(12, 12, 8, 8, -3, 3)), "orange_trim")
    # workshop with a big door, east
    v = c.at(50, 0, 8, 22, 18, 20)
    v.shell(-13, 13, 1, 9, -9, 9, "hull_panel", floor="metal_panel", roof="old_steel")
    v.put(v.box(-13, 13, 9, 9, -9, 9) & ((np.abs(v.x) == 13) | (np.abs(v.z) == 9)), "orange_trim")
    v.put(v.box(-7, 7, 1, 6, 9, 9), "air"); v.put(v.box(-8, 8, 7, 7, 9, 9) | v.box(-8, -8, 1, 6, 9, 9) | v.box(8, 8, 1, 6, 9, 9), "orange_trim"); v.put(v.box(-7, 7, 6, 6, 9, 9), "old_steel")
    v.put(v.box(-11, 11, 6, 7, -9, -9) & (v.x % 4 != 0), "office_window_lit"); v.put(v.box(-10, 10, 8, 8, 0, 0) & (v.x % 5 == 0), "lamp")
    v.put(v.box(-10, 10, 10, 11, -5, -2) & (np.abs(v.x) % 5 < 3), "old_steel"); rover(v.at(1, 0, 2, 6, 9, 5, turn=1))
    v.put(v.box(-12, -9, 1, 2, -8, -6) | v.box(9, 11, 1, 3, -8, -7), "crate"); v.one(-11, 1, 3, "crafting_table"); v.one(-11, 1, 4, "furnace")
    bank(v, np.where(v.z <= 9, np.maximum(np.abs(v.x) - 13, -v.z - 9), 99), 4)
    # the watch room: one round room, one chair, one window at Earth
    v = c.at(-34, 0, 38, 14, 16, 14); oct_module(v, 7, 6, 1, seed=5, lit=.4)
    v.put((oct_r(v) <= 7) & (oct_r(v) > 6) & (v.z > 3) & (v.y >= 2) & (v.y <= 5), "glass"); v.one(0, 1, 2, "orange_trim")
    # corridors
    tube(c.at(-27, 0, 0, 9, 8, 8), 8); tube(c.at(29, 0, 4, 9, 8, 8), 8)
    tube(c.at(0, 0, -27, 9, 8, 8, turn=1), 7); oct_module(c.at(0, 0, -39, 12, 14, 12), 6, 6, 1, seed=8, lit=.8); tube(c.at(16, 0, -38, 12, 8, 8), 11)
    tube(c.at(-34, 0, 20, 12, 8, 8, turn=1), 11)
    for x, z in ((-20, 0), (20, 4), (0, -20), (0, 20)):
        c.put(c.box(x - 2 * (z in (0, 4) and x != 0), x + 2 * (z in (0, 4) and x != 0), 1, 3, z - 1 - (x == 0), z + 1 + (x == 0)), "air")
    c.put(c.box(-3, 3, 0, 4, 20, 22) & ~c.box(-2, 2, 1, 3, 19, 23), "orange_trim")
    c.put(c.box(-35, -33, 1, 3, 5, 34), "air"); c.put(c.box(-1, 1, 1, 3, -36, -16), "air")
    dish(c.at(-62, 0, -40, 14, 34, 14), 11, 8, .6)
    pad(c.at(24, 0, 46, 15, 2, 15), 14)
    for i in range(3):
        for j in range(4 - (i == 2)):
            solar(c.at(-38 + j * 11, 0, -40 - i * 8, 6, 8, 4), 4)
    c.put((np.abs(c.x - 10 - (c.z - 24) * .3) < 2) & (c.z > 22) & (c.z < 36) & (c.y == 0), "moonstone_bricks")
    c.put((np.abs(c.z - 36) < 2) & (c.x > 30) & (c.x < 52) & (c.y == 0), "moonstone_bricks"); c.put((np.abs(c.x - 50) < 2) & (c.z > 17) & (c.z < 38) & (c.y == 0), "moonstone_bricks")
    return c


def first_steps():
    """Somebody was here long before the Namers, and they came from Earth."""
    c = Canvas(34, 26, 34, down=4)
    R = c.r()
    # what they left: the lower half of a small gold ship on four legs
    v = c.at(0, 0, 0, 10, 14, 10)
    q = oct_r(v)
    v.put((q <= 4) & (v.y >= 4) & (v.y <= 6), "gold_block"); v.put((q <= 4) & (v.y == 7), "black_iron"); v.put((q <= 2) & (v.y == 3), "black_iron"); v.put((q <= 1.5) & (v.y == 2), "old_steel")
    v.put((q <= 4) & (q > 3) & (v.y == 5) & ((v.x + v.z) % 3 == 0), "copper_block")
    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        v.line((a * 4, 6, b * 4), (a * 8, 1, b * 8), "gold_block", .55); v.line((a * 4, 4, b * 4), (a * 7, 2, b * 7), "old_steel", .5)
        v.put((np.abs(v.x - a * 8) + np.abs(v.z - b * 8) <= 1) & (v.y == 0), "old_steel")
    for i in range(1, 6):
        v.one(0, i, 5 + (i < 3), "iron_block")
    # flag, bleached white
    c.put(c.box(12, 12, 1, 7, 9, 9), "iron_block"); c.put(c.box(13, 17, 5, 7, 9, 9), "wool"); c.put(c.box(13, 13, 7, 7, 9, 9), "lilac_wool")
    # footprints: a few dark steps, out and back
    for i, (x, z) in enumerate([(0, 7), (1, 9), (3, 10), (4, 12), (6, 11), (8, 12), (9, 10), (11, 11), (7, 15), (5, 17), (6, 20), (8, 21), (3, 14), (-2, 12), (-4, 13), (-6, 11), (-9, 12), (-10, 10)]):
        c.one(x, 0, z, "moonstone")
    # instruments
    c.put(c.box(-11, -9, 1, 1, 10, 11), "gold_block"); c.one(-10, 2, 10, "solar_glass"); c.put(c.box(8, 8, 1, 2, 21, 21), "hull_panel"); c.one(8, 3, 21, "glass")
    # the Namers fenced it, lit it, and touched nothing
    n = 24
    ring = (np.abs(R - n) < 1.6)
    c.put(ring & (c.y == 0), "moonstone_bricks"); c.put(ring & (c.y == 1) & (np.abs(R - n + 1) < .6), "moonstone_bricks")
    a = np.arctan2(c.z, c.x)
    post = (np.abs(((a * 8 / np.pi) % 2) - 1) * n < .75) & (np.abs(R - n + 1) < .6)
    c.put(post & (c.y >= 1) & (c.y <= 2), "hull_panel"); c.put(post & (c.y == 3), "lamp")
    c.put((np.abs(c.x) < 4) & (c.z > 20) & (c.y >= 1), "air")
    c.put((np.abs(c.x) < 3) & (c.z > 22) & (c.y == 0), "moonstone_bricks")
    v = c.at(0, 0, 29, 5, 9, 4)
    v.put(v.box(-3, 3, 0, 0, -1, 2), "moonstone_bricks"); v.put(v.box(-2, 2, 1, 3, 1, 1), "polished_basalt"); v.put(v.box(-1, 1, 2, 2, 1, 1), "gold_block"); v.put(v.box(-3, -3, 1, 4, 1, 1) | v.box(3, 3, 1, 4, 1, 1), "hull_panel"); v.one(-3, 5, 1, "lamp"); v.one(3, 5, 1, "lamp")
    return c


def helion_field():
    """The harvester stopped in the middle of a row. Its log ends with one word: enough."""
    c = Canvas(88, 46, 50, down=6)
    # harvested ground: long shallow strips
    n = c.noise(9, 2)
    strip = (c.z > -40) & (c.z < 20) & (c.x > -80) & (c.x < 26 + n * 6 - np.where(c.z % 20 < 10, 0, 30))
    c.put(strip & (np.abs(c.z % 10 - 5) < 3) & (c.y == 0), "air"); c.put(strip & (np.abs(c.z % 10 - 5) < 3) & (c.y == -1), {"moonstone": 4, "regolith": 2})
    c.put(strip & (np.abs(c.z % 10 - 5) < 4) & (np.abs(c.z % 10 - 5) >= 3) & (c.y == 1) & (n > .4) & (c.x % 23 > 2), "regolith")
    # the harvester: a crawler house, a long arm, a bucket wheel, a counterweight
    v = c.at(20, 0, -6, 66, 44, 26)
    for s in (-1, 1):
        for x0 in (-12, 4):
            t = v.box(x0, x0 + 11, 0, 4, s * 9 - 2, s * 9 + 2) & ~((np.abs(v.x - x0 - 5.5) > 4.6) & ((v.y == 0) | (v.y == 4)))
            v.put(t, "black_iron"); v.put(t & (v.x % 2 == 0) & ((v.y == 4) | (v.y == 0)), "old_steel"); v.put(t & (v.y == 2) & ((v.x - x0) % 4 == 2), "orange_trim")
    v.put(v.box(-13, 16, 5, 7, -9, 9), "old_steel"); v.put(v.box(-13, 16, 7, 7, -9, 9) & ((np.abs(v.z) == 9) | (v.x == -13) | (v.x == 16)), "orange_trim")
    v.put((v.r() <= 7) & (v.y >= 8) & (v.y <= 9), "black_iron")
    v.shell(-8, 9, 10, 17, -6, 6, "hull_panel", roof="old_steel"); v.put(v.box(-7, 8, 10, 10, -5, 5), "metal_panel")
    v.put((v.box(-8, 9, 13, 14, -6, 6) & (np.abs(v.z) == 6) & (v.x % 5 != 0)), "office_window_lit"); v.put(v.box(-8, 9, 17, 17, -6, 6) & (np.abs(v.z) == 6), "orange_trim")
    v.put(v.box(-1, 1, 11, 13, 6, 6), "air"); v.one(0, 16, 0, "lamp"); v.put(v.box(-4, 4, 8, 10, 7, 9), "old_steel"); v.put(v.box(-4, 4, 11, 11, 9, 9) , "orange_trim")
    for i in range(8):
        v.put(v.box(5 + i, 5 + i, 0, 7 - i, 10, 11), "metal_grate")
    tip, y1 = -56, 9
    for z in (-2, 2):
        v.line((-8, 15, z), (tip, y1, z), "hull_panel", .8); v.line((-8, 20, z), (tip + 4, y1 + 4, z), "hull_panel", .7)
        for i in range(9):
            x = -8 - i * 5.2
            y = 15 - i * .7
            v.line((x, y, z), (x - 2.6, y + 4.6, z), "old_steel", .5); v.line((x - 2.6, y + 4.6, z), (x - 5.2, y - .7, z), "old_steel", .5)
    v.put((np.abs(v.z) <= 1) & (v.x < -8) & (v.x > tip) & (np.abs(v.y - (15 + (v.x + 8) * .125)) < .6), "black_iron"); v.put((v.z == 0) & (v.x < -8) & (v.x > tip) & (np.abs(v.y - (16 + (v.x + 8) * .125)) < .6) & (v.x % 4 != 0), "helion_ore")
    # mast and cables
    for z in (-3, 3):
        v.line((-2, 17, z), (2, 36, z), "orange_trim", .8); v.line((8, 17, z), (2, 36, z), "old_steel", .6)
        v.line((2, 36, z), (tip + 10, y1 + 5, z * .7), "black_iron", .5); v.line((2, 36, z), (30, 16, z), "black_iron", .5)
        v.line((9, 14, z), (32, 15, z), "hull_panel", .8)
    v.put(v.box(1, 3, 36, 36, -3, 3), "orange_trim"); v.one(2, 37, 0, "energy_block"); v.put(v.box(28, 35, 11, 18, -4, 4), "old_steel"); v.put(v.box(28, 35, 14, 14, -4, 4), "orange_trim")
    # the wheel
    w = v.at(tip, y1, 0, 12, 12, 4, down=12)
    q = np.sqrt(w.x ** 2.0 + w.y ** 2.0); a = np.arctan2(w.y, w.x)
    w.put((q <= 9.4) & (q > 7) & (np.abs(w.z) <= 1), "old_steel"); w.put((q <= 7) & (np.abs(((a * 4 / np.pi) % 2) - 1) * np.maximum(q, 1) < .8) & (w.z == 0), "hull_panel"); w.put((q <= 2.2) & (np.abs(w.z) <= 2), "orange_trim")
    w.put((q > 9) & (q <= 11.2) & (np.abs(((a * 6 / np.pi) % 2) - 1) * 10 < 1.8) & (np.abs(w.z) <= 2), "black_iron")
    c.put((np.abs(c.x + 38) < 11) & (np.abs(c.z + 6) < 5) & (c.y <= -1) & (c.y > -4) & (c.y > -4 + np.abs(c.x + 38) * .3), "air")
    # silos and a shed at the end of the field
    for i, (x, z, r, h) in enumerate([(62, -28, 7, 20), (62, -11, 6, 15), (76, -21, 5, 17)]):
        t = c.at(x, 0, z, r + 4, h + 9, r + 4); R = t.r()
        t.put((R <= r) & (t.y >= 0) & (t.y <= h), "hull_panel"); t.put((R <= r - 1) & (t.y >= 1) & (t.y < h), "helion_ore" if i == 1 else "air"); t.put((R <= r) & (R > r - 1) & (t.y % 6 == 5), "old_steel")
        t.put((R <= r) & (R > r - 1) & (t.y == h - 2), "orange_trim"); t.put((R ** 2 + (t.y - h) ** 2 * 2.2 <= r * r) & (t.y > h), "hull_panel"); t.put((np.abs(t.x) < 1) & (t.z == r + 0) & (t.y > 0) & (t.y <= h) & (t.y % 2 == 0), "energy_block" if i == 0 else "old_steel")
        t.put((t.x == r + 1) & (t.z == 0) & (t.y > 0) & (t.y <= h), "metal_grate")
    c.line((62, 19, -21), (62, 13, -17), "old_steel", 1.2); c.line((66, 17, -24), (73, 15, -22), "old_steel", 1.2)
    v = c.at(66, 0, 20, 18, 14, 14); oct_module(v, 8, 6, 1, seed=3, lit=.5); v.put(v.box(-1, 1, 1, 3, 7, 14), "air")
    rover(c.at(44, 0, 30, 6, 9, 5, turn=1)); solar(c.at(82, 0, 10, 6, 8, 4), 3); solar(c.at(82, 0, 2, 6, 8, 4), 3)
    for x, z in [(50, 6), (30, 34), (74, 36), (48, -34)]:
        c.put(c.box(x, x, 1, 6, z, z), "old_steel"); c.one(x, 7, z, "lamp")
    return c


def unlit_door():
    """The dig that ended everything. They found a door under the dust, older than the dust."""
    c = Canvas(44, 34, 44, down=58)
    n = c.noise(6, 1)
    sq = np.maximum(np.abs(c.x), np.abs(c.z))
    # terraced pit, then a shaft, then a round hall
    c.put((c.r() < 30 + n * 4 + np.floor(c.y / 4.0) * 3.2) & (c.y <= 0) & (c.y > -18), "air")
    c.put((sq <= 9) & (c.y <= -18) & (c.y > -36), "air")
    c.put((sq <= 10) & (sq > 9) & (c.y <= -17) & (c.y > -36) & ((c.y % 6 == 0) | (np.abs(np.abs(c.x) - np.abs(c.z)) < 1)), "orange_trim")
    hall = (c.r() / 26.0) ** 2 + ((c.y + 54) / 22.0) ** 2
    c.put((hall <= 1 + (n - .5) * .06) & (c.y > -54) & (c.y <= -34), "air")
    c.put((c.r() <= 27) & (c.y <= -54) & (c.y > -57), {"moonstone": 4, "violet_bricks": 1})
    # stairs that wind down the shaft and carry on to the hall floor
    k = 0
    p = [(-8, -8), (8, -8), (8, 8), (-8, 8)]
    y = -18
    while y > -53:
        a, b = p[k % 4], p[(k + 1) % 4]
        for i in range(16):
            x, z = a[0] + (b[0] > a[0]) * i - (b[0] < a[0]) * i, a[1] + (b[1] > a[1]) * i - (b[1] < a[1]) * i
            if i > 1 and i % 2 == 0:
                y -= 1
            if y <= -54:
                break
            c.put(c.box(x - 1, x + 1, y, y, z - 1, z + 1) & (np.maximum(np.abs(c.x), np.abs(c.z)) <= 9) & (np.maximum(np.abs(c.x), np.abs(c.z)) >= 7), "metal_grate")
        c.put(c.box(b[0] - 1, b[0] + 1, y, y, b[1] - 1, b[1] + 1), "old_steel"); c.one(b[0], y + 4, b[1], "lamp") if y > -34 else None
        if y < -34:
            c.put((c.x == b[0]) & (c.z == b[1]) & (c.y < y) & (c.y > -54), "old_steel")
        k += 1
    # the door: a black disc set in the floor of the world, ringed in violet stone, leaning a little open
    R = c.r()
    c.put((R <= 19) & (R > 15) & (c.y == -54), "violet_polished"); c.put((R <= 15) & (c.y <= -54), "obsidian"); c.put((np.abs(R - 17) < .6) & (c.y == -54), "crimson_polished")
    c.put((R <= 13) & (c.y == -53) & (c.x > -4), "obsidian"); c.put((R <= 13) & (c.y == -52) & (c.x > 5), "obsidian"); c.put((R <= 13) & (np.abs(c.x + 5) < 1.5) & (c.y <= -54) & (c.y > -57), "energy_block")
    a = np.arctan2(c.z, c.x)
    for i in range(8):
        t = (i + .5) * np.pi / 4; x, z = 21 * np.cos(t), 21 * np.sin(t); h = [10, 12, 4, 11, 12, 7, 11, 12][i]
        lean = (c.y + 54) ** 2 * .035
        q = np.sqrt((c.x - x + lean * np.cos(t)) ** 2 + (c.z - z + lean * np.sin(t)) ** 2)
        c.put((q < 2.1 - (c.y + 54) * .07) & (c.y >= -54) & (c.y < -54 + h), {"violet_bricks": 3, "violet_stone": 1})
        c.put((q < 1.6) & (c.y == -54 + h), "crimson_polished")
    # expedition gear, dropped where it stood
    for x, z in [(-20, 4), (6, 20), (18, -10), (-10, -19), (17, 13), (-15, 14), (-21, -10), (4, -20)]:
        c.put(c.box(x, x, -53, -50, z, z), "old_steel"); c.one(x, -49, z, "lamp")
    c.put(c.box(-19, -17, -53, -52, -4, -3), "crate"); c.put(c.box(-17, -16, -53, -53, 6, 7), "crate")
    # head works over the pit
    v = c.at(0, 0, 0, 44, 34, 44)
    for sx in (-1, 1):
        for sz in (-1, 1):
            v.line((sx * 36, 0, sz * 12), (sx * 4, 22, sz * 3), "hull_panel", 1.0); v.put(v.box(sx * 36 - 2, sx * 36 + 2, 0, 1, sz * 12 - 2, sz * 12 + 2), "old_steel")
            v.line((sx * 20, 11, sz * 7.5), (sx * 20, 11, -sz * 7.5), "old_steel", .7)
        v.line((sx * 36, 1, 12), (sx * 20, 11, -7.5), "old_steel", .5); v.line((sx * 36, 1, -12), (sx * 20, 11, 7.5), "old_steel", .5)
    v.put(v.box(-5, 5, 22, 24, -4, 4), "orange_trim"); v.put(v.box(-4, 4, 23, 23, -5, 5), "old_steel"); v.one(0, 26, 0, "energy_block"); v.put(v.box(0, 0, 25, 25, 0, 0), "old_steel")
    v.put((v.x == 0) & (v.z == 0) & (v.y < 22) & (v.y > -30), "black_iron"); v.put(v.box(-2, 2, -33, -30, -2, 2), "old_steel"); v.put(v.box(-1, 1, -32, -31, -2, 2), "office_window_lit")
    # ramp into the pit, following its wall round and down
    turn = ((np.arctan2(c.z, c.x) - 2.2) % (2 * np.pi)) / (np.pi * 1.25) * 19
    for i in range(1, 20):
        wide = 30 + np.floor((1 - i) / 4.0) * 3.2
        on = (turn >= i - 1) & (turn < i) & (c.r() >= wide - 4) & (c.r() < wide + 2)
        c.put(on & (c.y > -i + 1) & (c.y < -i + 7) & (c.y <= 0), "air"); c.put(on & (c.y == -i + 1), "moonstone_bricks")
    v = c.at(-34, 0, -30, 9, 12, 9); oct_module(v, 6, 5, 1, seed=4, lit=.3, berm=3); v.put(v.box(-1, 1, 1, 3, 5, 9), "air")
    rover(c.at(32, 0, 30, 6, 9, 5, turn=3), "rusty_steel")
    return c
