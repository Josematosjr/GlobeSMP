"""Ashka, third set: the station where the ore line ended, and a bell that was lowered into a lake of fire."""
import numpy as np
from worlds._draw import Canvas
from worlds._ashka import WALL, IRON, leaning, chimney, gable, cottage, chain_post


def _wagon(v, load=None, tipped=False):
    """Along x. Ten long, four wide."""
    v.put(v.box(-5, 5, 2, 2, -2, 2), "black_iron"); v.put(v.box(-5, 5, 3, 4, -2, 2) & ((np.abs(v.x) == 5) | (np.abs(v.z) == 2)), "rusty_steel"); v.put(v.box(-4, 4, 3, 4, -1, 1), load or "air")
    if load: v.put(v.box(-3, 3, 5, 5, -1, 1) & (v.rand2(3) > .3), load)
    v.put((v.y == 1) & (np.abs(np.abs(v.x) - 3) <= 1) & (np.abs(v.z) == 1), "polished_basalt")


def last_stop():
    """The ore line from the north ended here. One engine is still waiting for a signal."""
    c = Canvas(66, 40, 40, down=4)
    n = c.noise(6, 4); X, Z = c.x, c.z
    c.put((np.abs(X) < 60 + n * 5) & (np.abs(Z) < 30 + n * 6) & (c.y == 0) & (n > .3), {"cinder": 3, "ash_rock": 3, "coarse_dirt": 1})
    TR = (-9, 0, 9)
    for z in TR:  # sleepers and rails, ending in the ash to the west and at buffers in the east
        on = (X > -62 + n * 6) & (X < 44); c.put(on & (np.abs(Z - z) <= 2) & (c.y == 0), {"gravel": 3, "cinder": 2}); c.put(on & (np.abs(Z - z) <= 2) & (c.y == 0) & (X % 3 == 0), "dark_beam"); c.put(on & (np.abs(Z - z) == 1) & (c.y == 0), "rusty_steel")
        c.put(c.box(44, 45, 1, 3, z - 2, z + 2), "black_iron"); c.put(c.box(43, 43, 2, 2, z - 1, z + 1) & (np.abs(Z - z) == 1), "hazard_stripe")
    # platforms between the tracks
    for z in (-4, 5): c.put((X > -26) & (X < 44) & (Z >= z - 0) & (Z <= z + (0 if z < 0 else 0)) & (c.y == 1), "polished_basalt")
    c.put((X > -26) & (X < 47) & (Z > 11) & (Z < 18) & (c.y <= 1) & (c.y >= 0), "polished_ash_rock"); c.put((X > -26) & (X < 47) & (Z == 12) & (c.y == 1), "hazard_stripe")
    # the shed: seven iron arches with green copper on them, some of it fallen in
    q = np.sqrt((Z / 21.0) ** 2 + (np.maximum(0, c.y - 5) / 17.0) ** 2); shed = (X >= -24) & (X <= 42)
    skin = shed & (q <= 1.04) & (q > .97) & (c.y > 5); fallen = (n + c.noise(9, 7) > 1.12) | (np.abs(Z) < 3)
    c.put(skin & ~fallen & (c.y > 9), "green_copper"); c.put(skin & fallen & (np.abs(Z) < 3) & (n > .42), "glass")
    arch = shed & ((X + 24) % 11 == 0); c.put(arch & (q <= 1.06) & (q > .93) & (c.y > 4), "black_iron"); c.put(arch & (np.abs(np.abs(Z) - 20.5) <= 1) & (c.y >= 0) & (c.y <= 6), WALL); c.put(arch & (q < .95) & (c.y == 15), "black_iron"); c.put(arch & (Z == 0) & (c.y > 15) & (q < .95), "black_iron")
    c.put(shed & (np.abs(np.abs(Z) - 20) < 1) & (c.y == 6), "black_iron"); c.put(shed & ((X + 24) % 11 == 5) & (np.abs(Z) == 5) & (c.y == 12), "lantern"); c.put(shed & ((X + 24) % 11 == 5) & (np.abs(Z) == 5) & (c.y > 12) & (q < .98), "black_iron")
    # the engine: long boiler, tall stack, a plough for the ash
    v = c.at(-6, 0, 0, 20, 14, 5); r = np.sqrt((v.y - 5.0) ** 2 + v.z ** 2.0)
    v.put(v.box(-14, 13, 2, 2, -2, 2), "black_iron"); v.put((r < 2.9) & (v.x >= -12) & (v.x <= 4), "black_iron"); v.put((r < 3.1) & (r > 2) & (v.x >= -12) & (v.x <= 4) & (v.x % 5 == 0), "copper_block"); v.put((r < 2.2) & (v.x == -13), "old_steel"); v.put((r < 1) & (v.x == -14), "lamp")
    v.put((v.x == -9) & (v.z == 0) & (v.y > 7) & (v.y < 12), "black_iron"); v.put((np.abs(v.x + 9) + np.abs(v.z) <= 1) & (v.y == 11), "copper_block"); v.put((np.abs(v.x + 3) + np.abs(v.z) <= 1) & (v.y == 8), "copper_block")
    v.put(v.box(5, 12, 3, 9, -3, 3), "black_iron"); v.put(v.box(6, 12, 3, 8, -2, 2), "air"); v.put(v.box(6, 11, 6, 7, -3, 3) & (np.abs(v.z) == 3) & (v.x % 3 != 0), "air"); v.put(v.box(4, 13, 10, 10, -3, 3), "green_copper"); v.put(v.box(5, 5, 3, 5, -1, 1), "furnace"); v.one(5, 4, 0, "magma_rock"); v.one(9, 8, 2, "lantern")
    for x in (-11, -8, -5, -2, 1): v.put((np.sqrt((v.x - x) ** 2 + (v.y - 1.6) ** 2.0) < 1.5) & (np.abs(v.z) == 2) & (v.y > 0), "old_steel" if x % 2 else "rusty_steel")
    v.put((v.x >= -17 + v.y) & (v.x <= -14) & (np.abs(v.z) <= v.x + 18) & (v.y >= 1) & (v.y <= 3), "rusty_steel"); v.put((np.abs(v.x - 9) <= 4) & (v.y == 1) & (np.abs(v.z) == 1), "polished_basalt")
    for i in range(3): v.put(v.box(9 + i, 9 + i, 1, 2, 3, 3), "black_iron")
    _wagon(c.at(15, 0, 0, 6, 7, 3), "coal_ore"); _wagon(c.at(28, 0, 0, 6, 7, 3), "iron_ore"); _wagon(c.at(20, 0, -9, 6, 7, 3)); _wagon(c.at(32, 0, -9, 6, 7, 3), "sulfur_block"); _wagon(c.at(-40, 0, 9, 6, 7, 3), "obsidian"); _wagon(c.at(-28, 0, 9, 6, 7, 3), "cinder")
    # station house on the south platform, with the clock that stopped
    v = c.at(16, 1, 27, 20, 34, 10, turn=2); ins = leaning(v, 14, 7, 9, .1); v.put(v.box(-14, 14, 0, 0, -7, 7), "polished_ash_rock"); gable(v, 13, 6, 10)
    v.put((np.abs(v.z) >= 5) & (np.abs(v.z) <= 7) & (v.y >= 3) & (v.y <= 6) & ((v.x + 14) % 4 < 2) & (np.abs(v.x) < 12) & (np.abs(v.x) > 3), "office_window_lit", only="built"); v.put((np.abs(v.x) <= 1) & (v.y >= 1) & (v.y <= 4) & (v.z > 3) & (v.z < 9), "air"); v.put((np.abs(v.x) <= 2) & (v.y == 5) & (v.z > 6) & (v.z < 9), "black_iron")
    for x in (-8, 0, 8): v.one(x, 8, 0, "lantern")
    v.put(v.box(-9, -4, 1, 1, -1, -1) | v.box(4, 9, 1, 1, -1, -1), "duskwood_planks"); v.put(v.box(8, 11, 1, 2, 2, 2), "dark_beam"); v.put(v.box(-12, -11, 1, 3, -3, 1), "bookshelf")
    v = c.at(-3, 1, 27, 6, 38, 6); t = (np.maximum(np.abs(v.x), np.abs(v.z)) <= 4) & (v.y >= -1); v.put(t & (v.y <= 25), WALL); v.put(t & (v.y <= 25) & (np.abs(v.x) == 4) & (np.abs(v.z) == 4), "black_iron")
    for f in range(4):
        for ax in (v.x, v.z):
            other = v.z if ax is v.x else v.x; v.put((ax * (1 if f % 2 else -1) == 4) & ((other ** 2 + (v.y - 20) ** 2.0) < 10), "white_marble"); v.put((ax * (1 if f % 2 else -1) == 4) & (((other == 0) & (v.y >= 20) & (v.y <= 22)) | ((v.y == 20) & (other >= 0) & (other <= 1))), "black_iron")
    for i in range(8): v.put((np.maximum(np.abs(v.x), np.abs(v.z)) <= 5 - i * .7) & (v.y == 26 + i), "green_copper")
    # coal tower and water crane beside the outer track
    v = c.at(-40, 0, -20, 9, 26, 8); v.put((np.abs(np.abs(v.x) - 5) <= 1) & (np.abs(np.abs(v.z) - 4) <= 1) & (v.y >= 0) & (v.y <= 9), IRON); k = np.maximum(0, 13 - v.y) * .6; v.put((np.abs(v.x) <= 6 - k) & (np.abs(v.z) <= 5 - k) & (v.y >= 9) & (v.y <= 19), "rusty_steel"); v.put((np.abs(v.x) <= 5 - k) & (np.abs(v.z) <= 4 - k) & (v.y >= 10) & (v.y <= 18), "coal_ore"); gable(v, 6, 5, 20); v.line((0, 10, 4), (0, 6, 9), "black_iron", 1.0); v.put(v.box(-8, -8, 0, 20, 0, 0), "black_iron")
    cottage(c.at(-20, 0, -28, 9, 24, 9, turn=0), 6, 5, 6, 4); cottage(c.at(34, 0, -26, 9, 24, 9), 5, 5, 7, 7, .5)
    # signals, still set to stop
    for x, z in ((-34, 4), (-50, -4), (-34, -14)):
        c.put(c.box(x, x, 1, 9, z, z), "black_iron"); c.put(c.box(x, x, 8, 8, z + 1, z + 3), "red_wool"); c.one(x, 9, z + 1, "red_glass"); c.one(x, 10, z, "lantern")
    for x in (-22, -8, 6, 38): c.put(c.box(x, x, 2, 5, 17, 17), "black_iron"); c.one(x, 6, 17, "lantern")
    for x in (-14, 28): c.put(c.box(x - 2, x + 2, 2, 2, 16, 16), "duskwood_planks")
    return c


def the_bell():
    """They let it down on four chains to see what the fire was standing on. It came back up empty."""
    c = Canvas(46, 58, 46, down=20)
    R, n = c.r(), c.noise(6, 5); a = np.arctan2(c.z, c.x); rim = 25 + (n - .5) * 5
    # the lake: a sunken round pit with a skin of cooled rock and fire in the cracks
    F = -12; inner = rim - np.maximum(0, c.y - F) * -.35
    c.put((R < inner + 3) & (c.y <= 0) & (c.y > F - 4), {"basalt": 4, "ash_rock": 2, "obsidian": 1}); c.put((R < inner) & (c.y > F), "air")
    crack = np.abs(c.noise(7, 9) - .5) < .13; c.put((R < inner) & (c.y <= F) & (c.y > F - 3), "obsidian"); c.put((R < inner) & (c.y == F) & (crack | (R < 11)), "magma_rock"); c.put((R < inner) & (c.y == F) & ~crack & (R > 11), "lava_crust")
    c.put((R > inner) & (R < inner + 4 + n * 3) & (c.y >= 0) & (c.y < 2.6 - (R - inner) * .5 + n), {"basalt": 3, "ash_rock": 2}, only="empty")
    # four pylons, leaning over the edge, and the crown that carries the chains
    for i in range(4):
        t = np.pi / 4 + i * np.pi / 2; px, pz = 35 * np.cos(t), 35 * np.sin(t); qx, qz = 9 * np.cos(t), 9 * np.sin(t)
        c.put((np.maximum(np.abs(c.x - round(px)), np.abs(c.z - round(pz))) <= 4 - np.maximum(0, c.y - 3)) & (c.y >= 0) & (c.y <= 5), WALL)
        for s in (-1, 1):
            ox, oz = -np.sin(t) * 2.2 * s, np.cos(t) * 2.2 * s; c.line((px + ox, 4, pz + oz), (qx + ox * .6, 44, qz + oz * .6), "black_iron", .95)
        for k in range(1, 9):
            f = k / 9.0; mx, my, mz = px + (qx - px) * f, 4 + 40 * f, pz + (qz - pz) * f; w = 2.2 * (1 - .4 * f); c.line((mx - np.sin(t) * w, my, mz + np.cos(t) * w), (mx + np.sin(t) * w, my, mz - np.cos(t) * w), "rusty_steel", .6)
        c.line((px * 1.12, 2, pz * 1.12), (qx, 44, qz), "black_iron", .5)
    c.put((np.abs(R - 9) < 1.3) & (c.y >= 43) & (c.y <= 45), "black_iron"); c.put((R < 10) & (c.y == 46), "green_copper"); c.put((R < 7) & (c.y == 47), "green_copper"); c.put((R < 4) & (c.y >= 48) & (c.y < 51), "copper_block"); c.put((R < 1) & (c.y > 50) & (c.y < 55), "black_iron"); c.one(0, 55, 0, "lamp")
    for i in range(4):
        t = i * np.pi / 2; x, z = int(round(4 * np.cos(t))), int(round(4 * np.sin(t))); c.put((c.x == x) & (c.z == z) & (c.y > 12) & (c.y < 46) & (c.y % 3 != 0), "black_iron"); c.put((c.x == x) & (c.z == z) & (c.y > 12) & (c.y < 46) & (c.y % 3 == 0), "rusty_steel")
    # the bell hangs with its lip just over the fire, a gangway leads in through its shoulder
    y = c.y + 9; rb = np.where(y < 3, 9.6 - y * .5, np.where(y < 15, 8.2 - (y - 3) * .07, np.sqrt(np.maximum(0, 7.4 ** 2 - ((y - 15) * 1.3) ** 2))))
    b = (y >= 0) & (y <= 20); c.put(b & (R <= rb), "copper_block"); c.put(b & (R <= rb) & (n > .52), "green_copper", only="built"); c.put((y >= 1) & (y < 19) & (R <= rb - 1.6), "air")
    c.put(b & (R <= rb + .6) & (R > rb - 1) & ((y == 4) | (y == 14)), "black_iron"); c.put((R < 6.8) & ((y == 0) | (y == 9)), "metal_grate"); c.put((R < 6.8) & (y == 0) & (R > 3), "black_iron"); c.put((R < 3) & (y == 0), "red_glass")
    port = (np.abs(((a * 4 / np.pi) % 2) - 1) * R < 1.3); c.put((y >= 11) & (y <= 12) & (R <= rb) & (R > rb - 1.7) & port & (np.abs(c.x) > 2), "yellow_glass"); c.put((y >= 5) & (y <= 6) & (R <= rb) & (R > rb - 1.7) & port, "red_glass")
    for i in range(9): t = .6 + i * .36; x, z = int(round(4.6 * np.cos(t))), int(round(4.6 * np.sin(t))); c.put((np.abs(c.x - x) <= 1) & (np.abs(c.z - z) <= 1) & (R < 6.8) & (y > 0) & (y == i + 1), "metal_grate"); c.put((np.abs(c.x - x) <= 1) & (np.abs(c.z - z) <= 1) & (R < 6.8) & (y > i + 1) & (y < i + 5), "air")
    c.one(0, 7, -4, "lantern"); c.put((R < 5.6) & (R > 4.4) & (y == 10) & (c.z < -3), "old_steel"); c.put((R < 5.6) & (R > 4.4) & (y == 11) & (c.z < -3) & (c.x % 2 == 0), "energy_block"); c.one(5, 1, -2, "lantern")
    gang = (np.abs(c.x) <= 1) & (c.z > 6) & (c.z < 31); c.put(gang & (c.y == 0), "metal_grate"); c.put(gang & (c.y > 0) & (c.y < 5) & (c.z < 30), "air"); c.put((np.abs(c.x) == 2) & (c.z > 9) & (c.z < 28) & (c.y == 1), "black_iron"); c.put((np.abs(c.x) == 2) & (c.z > 9) & (c.z < 28) & (c.y == 0), "black_iron"); c.put((np.abs(c.x) == 2) & (c.y == 2) & (np.isin(c.z, (12, 19, 26))), "lantern")
    # the winch house with its drum, a hut for the night watch, crates of rock samples
    v = c.at(-33, 0, 6, 9, 22, 11, turn=1); leaning(v, 8, 6, 9, .12); v.put(v.box(-8, 8, 0, 0, -6, 6), "ash_rock"); gable(v, 7, 5, 10, "copper_block"); v.put(v.box(-1, 1, 1, 4, 4, 8), "air"); v.put(v.box(-5, 5, 3, 5, 5, 7) & (np.abs(v.x) > 2) & (np.abs(v.x) < 5), "office_window_lit", only="built"); d = np.sqrt((v.y - 3.5) ** 2 + (v.z + 1) ** 2.0); v.put((d < 2.6) & (np.abs(v.x) <= 3), "rusty_steel"); v.put((d < 3.2) & (np.abs(v.x) == 4), "black_iron"); v.one(0, 8, 1, "lantern")
    cottage(c.at(31, 0, 8, 9, 22, 9, turn=3), 5, 5, 6, 5, .8); chimney(c.at(-34, 0, -8, 5, 22, 5), 3, 18, 2)
    for x, z, h, m in ((8, 33, 2, "crate"), (9, 33, 1, "obsidian"), (10, 34, 1, "crate"), (-7, 34, 1, "magma_rock"), (-8, 35, 2, "crate")): c.put(c.box(x, x, 1, h, z, z), m)
    for x, z in ((4, 32), (-4, 32), (24, 28), (-22, 30)): chain_post(c, x, z)
    return c
