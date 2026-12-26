"""Luna, third set: the track that threw cargo into the sky, and a garden for the ones who stayed."""
import numpy as np
from worlds._draw import Canvas
from worlds._luna import HULL, DUST, oct_r, bank, oct_module, tube, solar, rover


def long_throw():
    """No engine, no fuel: a sled on magnets, and at the end of the track nothing but sky."""
    c = Canvas(92, 74, 28, down=6)
    n = c.noise(7, 1); X = c.x
    h = np.floor(np.where(X < -34, 3, 3 + (np.maximum(0, X + 34) / 118.0) ** 2 * 52)); on = (X >= -80) & (X <= 84)
    c.put((np.abs(c.z) < 13 + n * 4) & (np.abs(X) < 86) & (c.y == 0) & (n > .55), "silver_dust")
    # the bed: a floor to walk on, two rails, a bright line that is still charged
    c.put(on & (np.abs(c.z) <= 3) & (c.y <= h) & (c.y > h - 2), "old_steel"); c.put(on & (np.abs(c.z) <= 3) & (c.y == h), "metal_panel"); c.put(on & (np.abs(c.z) == 3) & (c.y == h + 1), "hull_panel"); c.put(on & (c.z == 0) & (c.y == h) & (X % 4 < 2), "energy_block")
    c.put((X < -34) & on & (np.abs(c.z) <= 4) & (c.y < 3) & (c.y >= 0), {"old_concrete": 4, "moonstone": 1})
    # rings, closer together where the sled was fastest
    x, step = -74.0, 13.0
    while x < 84:
        xi = int(round(x)); hh = 3 if xi < -34 else int(np.floor(3 + ((xi + 34) / 118.0) ** 2 * 52)); v = c.at(xi, hh + 4, 0, 1, 9, 9, down=9)
        q = np.maximum(np.maximum(np.abs(v.y), np.abs(v.z)), (np.abs(v.y) + np.abs(v.z)) * .72); w = 1 if xi % 2 else 0
        v.put((q <= 7.4) & (q > 5.4) & (np.abs(v.x) <= w), "hull_panel"); v.put((q <= 7.4) & (q > 6.4) & (v.x == 0), "orange_trim"); v.put((q <= 5.4) & (q > 4.6) & (v.x == 0) & (np.minimum(np.abs(v.y), np.abs(v.z)) < 1), "energy_block"); v.put((q <= 4.6) & (v.y > -4), "air", only="built")
        x += step; step = max(7.0, step - .6)
    c.put(on & (np.abs(c.z) <= 3) & (c.y == h), "metal_panel"); c.put(on & (c.z == 0) & (c.y == h) & (X % 4 < 2), "energy_block"); c.put(on & (np.abs(c.z) == 3) & (c.y == h + 1), "hull_panel")
    # legs that grow with the track
    for x in range(-22, 84, 15):
        hh = int(np.floor(3 + ((x + 34) / 118.0) ** 2 * 52)); s = 4 + hh * .22
        for a in (-1, 1):
            c.line((x, 0, a * s), (x, hh - 1, a * 3), "old_steel", 1.0); c.put((np.abs(X - x) <= 2) & (np.abs(c.z - a * round(s)) <= 2) & (c.y >= 0) & (c.y <= 1), "old_concrete", only="empty")
        for y in range(8, hh - 3, 9): w = s + (3 - s) * y / max(1, hh - 1); c.line((x, y, -w), (x, y, w), "orange_trim", .6)
        if hh > 14: c.line((x, 1, -s), (x, hh - 2, 3), "black_iron", .5); c.line((x, 1, s), (x, hh - 2, -3), "black_iron", .5)
    c.put((np.abs(X - 84) <= 0) & (np.abs(c.z) <= 3) & (np.abs(c.z) % 3 == 0) & (c.y > h) & (c.y <= h + 3), "hazard_stripe"); c.put((X == 84) & (np.abs(c.z) == 3) & (c.y == h + 4), "lamp")
    # the last sled never left: a cradle with four containers, straps still on
    v = c.at(-62, 4, 0, 11, 9, 4)
    v.put(v.box(-9, 9, 0, 0, -2, 2), "orange_trim"); v.put(v.box(-10, -10, 0, 3, -2, 2) | v.box(10, 10, 0, 1, -2, 2), "white_steel")
    for i, m in enumerate(("container_blue", "container_yellow", "container_red")): v.put(v.box(-8 + i * 6, -4 + i * 6, 1, 3, -2, 2), m); v.put(v.box(-6 + i * 6, -6 + i * 6, 1, 4, -2, 2) & ((v.y == 4) | (np.abs(v.z) == 2)), "black_iron")
    # a ramp at the back end, the loading yard and its crane
    for i in range(4): c.put(c.box(-84 - i, -81, 0, 3 - i, -3, 3), "old_concrete")
    v = c.at(-54, 0, 17, 26, 26, 9)
    for i, (x, z, y, m) in enumerate([(-20, 0, 1, "container_red"), (-20, 0, 4, "container_green"), (-12, 2, 1, "container_blue"), (-4, 0, 1, "container_yellow"), (-4, 0, 4, "container_blue"), (-20, 6, 1, "container_yellow")]):
        v.put(v.box(x - 3, x + 3, y, y + 2, z - 1, z + 1), m); v.put(v.box(x - 3, x + 3, y, y + 2, z - 1, z + 1) & (np.abs(v.x - x) == 3) & (v.y == y + 1), "old_steel")
    v.put((np.abs(v.x - 8) <= 1) & (np.abs(v.z) <= 1) & (v.y >= 0) & (v.y <= 17), "orange_trim"); v.put((np.abs(v.x - 8) <= 0) & (np.abs(v.z) <= 0) & (v.y >= 0) & (v.y < 17), "old_steel"); v.line((12, 18, 5), (-3, 18, -17), "orange_trim", 1.0); v.put(v.box(11, 13, 15, 18, 4, 6), "old_concrete"); v.put(v.box(-3, -3, 9, 17, -17, -17), "black_iron"); v.put(v.box(7, 10, 13, 15, -1, 2), "glass"); v.put(v.box(7, 10, 16, 16, -1, 2), "hull_panel")
    # control room with a window on the whole track, power field behind it
    oct_module(c.at(-22, 0, -18, 14, 18, 10), 8, 11, 2, lit=.8, seed=5); v = c.at(-22, 0, -18, 14, 18, 10, down=1); v.put(v.box(-1, 1, 1, 3, 9, 14), "air"); v.put(v.box(-1, 1, 0, 0, 7, 14), "metal_panel"); v.put(v.box(0, 0, 1, 2, 7, 9), "air"); v.put(v.box(-1, 1, 3, 3, 8, 9), "orange_trim"); v.put(v.box(-6, 6, 7, 9, 8, 8), "glass"); v.put(v.box(-4, 4, 1, 1, -5, -5), "old_steel"); v.put(v.box(-4, 4, 2, 2, -5, -5) & (v.x % 2 == 0), "energy_block"); v.put(v.box(4, 5, 1, 2, -2, 2), "navy_panel")
    for x in (2, 12, 22): solar(c.at(x, 0, -20, 6, 8, 6), 4, x)
    rover(c.at(-38, 0, -10, 6, 9, 4), "white_steel")
    # and one container that fell off, half in the dust below the end
    v = c.at(66, 0, 17, 10, 8, 7); q = np.abs(v.y - v.x * .4 - 1); v.put((q < 2) & (np.abs(v.x) < 5) & (np.abs(v.z) < 2), "container_green", only="empty"); v.put((v.r() < 8) & (v.y >= 0) & (v.y < 2.6 - np.abs(v.r() - 6) * .9), DUST, only="empty")
    return c


def small_garden():
    """Twenty four stones for the first crew who stayed. The last one has no name on it."""
    c = Canvas(30, 24, 30, down=4)
    R, n = c.r(), c.noise(5, 2); a = np.arctan2(c.z, c.x)
    c.put((R < 27) & (c.y == 0), "polished_moonstone"); c.put((np.abs(R - 26.4) < .9) & (c.y == 0), "moonstone_bricks"); c.put((R < 27) & (c.y == 0) & (np.abs(((a * 6 / np.pi) % 2) - 1) * R < .8), "silver_dust"); c.put((np.abs(R - 15) < .8) & (c.y == 0), "marble_inlay")
    for i in range(24):
        t = (i + .5) * np.pi / 12; x, z = 21.5 * np.cos(t), 21.5 * np.sin(t); u = (c.x - x) * np.cos(t) + (c.z - z) * np.sin(t); w = -(c.x - x) * np.sin(t) + (c.z - z) * np.cos(t); h = 4 + (i * 7) % 5
        s = (np.abs(u) < .75) & (np.abs(w) < 1.5) & (c.y > 0); c.put(s & (c.y <= h), "polished_basalt" if i != 23 else "white_marble"); c.put(s & (c.y == h), "polished_moonstone" if i != 23 else "white_marble")
        if i != 23: xi, zi = int(round(18.5 * np.cos(t))), int(round(18.5 * np.sin(t))); c.one(xi, 0, zi, "azure_lamp" if i % 3 else "lamp")
    # the only tree on this side of the moon, under a dome of glass
    q = np.sqrt(R ** 2 + (c.y * .95) ** 2.0)
    c.put((q < 11) & (c.y > 0), "air"); c.put((q < 11.8) & (q >= 10.8) & (c.y > 0), "glass"); rib = (np.abs(((a * 4 / np.pi) % 2) - 1) * R < .75) | (np.abs(c.y - 6) < .5); c.put((q < 11.9) & (q >= 10.8) & (c.y > 0) & rib, "hull_panel"); c.put((R < 11.8) & (R > 10) & (c.y == 1), "orange_trim", only="built")
    c.put((R < 10.4) & (c.y == 0), "grass_block"); c.put((R < 10.4) & (c.y == 1) & (c.rand2(5) > .72), {"daisy": 3, "bluebell": 2, "clover": 3, "cherry_petals": 4}); c.put((R < 1.2) & (c.y > 0) & (c.y < 5), "cherry_log"); c.line((0, 4, 0), (3, 7, 1), "cherry_log", .6); c.line((0, 4, 0), (-3, 6, -2), "cherry_log", .6)
    b = np.minimum(np.minimum(np.sqrt((c.x - 3.0) ** 2 + (c.z - 1) ** 2.0 + ((c.y - 7.4) * 1.5) ** 2) / 4.2, np.sqrt((c.x + 3.0) ** 2 + (c.z + 2) ** 2.0 + ((c.y - 6.6) * 1.5) ** 2) / 3.7), np.sqrt(c.x ** 2.0 + (c.z - .5) ** 2 + ((c.y - 8.2) * 1.5) ** 2) / 3.4)
    c.put((b + (n - .5) * .25 < 1) & (q < 10.6), "cherry_leaves", only=["air", "daisy", "bluebell", "clover", "cherry_petals"])
    path = (np.abs(c.x) <= 1) & (c.z > 2); c.put(path & (c.z < 27) & (c.y == 0), "marble_bricks"); c.put(path & (c.y > 0) & (c.y < 4) & (c.z < 14), "air"); c.put((np.abs(c.x) == 2) & (c.z > 9) & (c.z < 13) & (c.y > 0) & (c.y < 5), "hull_panel"); c.put((np.abs(c.x) <= 2) & (c.z > 9) & (c.z < 13) & (c.y == 4), "orange_trim")
    for s in (-1, 1): c.put(c.box(s * 5 - 1, s * 5 + 1, 1, 1, 4, 4), "cherry_planks"); c.put((np.abs(c.x - s * 4) == 0) & (c.z == 25) & (c.y > 0) & (c.y < 4), "moonstone_bricks"); c.one(s * 4, 4, 25, "lamp")
    return c
