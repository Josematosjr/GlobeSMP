"""Mirel, third set: the place where the ice was sawn, and a hall between the ribs of something nobody has seen alive."""
import numpy as np
from worlds._draw import Canvas
from worlds._mirel import ICE, PLANK, SLATE, BEAM, a_house, lamp, ice_tree

BONE = {"white_marble": 4, "worn_marble": 3, "limestone": 2}


def rod(c, p, q, thick):
    """A bone from p to q, drawn in a window just large enough for it."""
    lo = [int(np.floor(min(a, b) - thick)) for a, b in zip(p, q)]; hi = [int(np.ceil(max(a, b) + thick)) for a, b in zip(p, q)]
    m = [(a + b) // 2 for a, b in zip(lo, hi)]; h = [b - a + 1 for a, b in zip(lo, hi)]
    v = c.at(m[0], m[1], m[2], h[0], h[1], h[2], down=h[1])
    v.line([a - b for a, b in zip(p, m)], [a - b for a, b in zip(q, m)], BONE, thick)


def blue_cut():
    """Every window on Mirel was sawn out of this hole. At the bottom they stopped, because the ice looked back."""
    c = Canvas(50, 26, 46, down=26)
    n = c.noise(8, 6); X, Z, y = c.x, c.z, c.y
    c.put((np.abs(X) < 42) & (np.abs(Z) < 36) & (y == 0), "packed_snow", only="empty")
    # square terraces, each one shifted, so no wall runs straight down
    T = [(-32, 30, -24, 24, 0, -5), (-27, 30, -24, 17, -5, -10), (-20, 24, -21, 13, -10, -15), (-13, 24, -14, 13, -15, -21)]
    for i, (x0, x1, z0, z1, top, bot) in enumerate(T):
        c.put(c.box(x0 - 2, x1 + 2, bot - 2, top, z0 - 2, z1 + 2), {"blue_ice": 5, "clear_ice": 3, "ice": 2})
    for i, (x0, x1, z0, z1, top, bot) in enumerate(T):
        c.put(c.box(x0, x1, bot + 1, top, z0, z1), "air"); c.put(c.box(x0, x1, bot, bot, z0, z1) & ((X % 6 == 0) | (Z % 6 == 0)), "clear_ice")
    # half sawn blocks still standing on the ledges
    for i, (x, z, b, s) in enumerate([(-30, 14, -5, 2), (-30, 6, -5, 2), (-24, -20, -10, 1), (10, 20, -5, 2), (20, 20, -5, 2), (-24, 10, -10, 2), (27, -18, -10, 2), (27, -4, -10, 1), (-17, -18, -15, 2), (2, -18, -15, 2)]):
        c.put(c.box(x - s, x + s, b + 1, b + 2 + s, z - s, z + s), "clear_ice" if i % 3 else "blue_ice"); c.put(c.box(x - s, x + s, b + 2 + s, b + 2 + s, z - s, z + s) & (n > .5), "snow_block")
    # stairs down along the west and south sides
    for i in range(5): c.put(c.box(-32 + i, -32 + i, -5, -1 - i, 18, 21), PLANK)
    c.put(c.box(-34, -33, 0, 0, 17, 22), PLANK); c.put(c.box(-34, -32, 1, 4, 18, 21), "air")
    for i in range(5): c.put(c.box(-20 + i, -20 + i, -10, -5 - i, 14, 16), PLANK); c.put(c.box(-20 + i, -20 + i, -4 - i, -1, 14, 16), "air")
    for i in range(5): c.put(c.box(16, 19, -15, -10 - i, 13 - i, 13 - i), PLANK)
    for i in range(6): c.put(c.box(-13 + i, -13 + i, -21, -15 - i, 8, 10), PLANK)
    # what they found: an eye as wide as a door in the north wall, dark lids, and the shape of the head behind it
    w = np.sqrt(((X - 6) / 13.0) ** 2 + ((y + 15) / 5.6) ** 2 + ((Z + 24) / 7.0) ** 2); c.put((w < 1) & (Z < -14), {"slate": 3, "polished_slate": 2, "deep_violet": 2}); c.put((X >= -13) & (X <= 24) & (Z == -15) & (y > -21) & (y <= -15), "clear_ice"); c.put((Z <= -16) & (Z >= -17) & (w < 1.25) & (y > -21) & (y <= -15), "clear_ice")
    e = np.sqrt(((X - 6) / 3.6) ** 2 + ((y + 18) / 2.3) ** 2); c.put((e < 1.35) & (Z <= -17) & (Z >= -19) & (y > -21), "slate"); c.put((e < 1) & (Z == -17), "amber_lamp"); c.put((np.abs(X - 6) < 1) & (np.abs(y + 18) < 2.3) & (Z == -17), "obsidian"); c.put((e < 1.5 + (Z + 16) * .25) & (Z >= -16) & (Z <= -14) & (y > -21), "air")
    # a crane on rails that rides over the whole hole
    for z in (-28, 28): c.put(c.box(-36, 36, 1, 1, z, z), "black_iron"); c.put(c.box(-36, 36, 0, 0, z, z) & (X % 4 == 0), BEAM)
    for x in (4, 9):
        for z in (-28, 28): c.put(c.box(x, x, 2, 16, z, z), BEAM); c.line((x, 9, z), (x, 16, z - np.sign(z) * 7), BEAM, .6)
        c.put(c.box(x, x, 17, 17, -31, 31), BEAM)
    c.put(c.box(5, 8, 17, 17, -31, 31) & (Z % 5 == 0), PLANK); c.put(c.box(5, 8, 18, 20, 2, 6), PLANK); c.put(c.box(6, 7, 18, 19, 3, 5), "air"); c.put(c.box(4, 9, 21, 21, 1, 7), SLATE); c.put(c.box(6, 6, -6, 17, 0, 0), "black_iron"); c.put(c.box(4, 8, -10, -7, -2, 2), "clear_ice"); c.put(c.box(4, 8, -7, -7, -2, 2) & ((X == 6) | (Z == 0)), "black_iron"); c.put(c.box(4, 8, -10, -7, -2, 2) & (X == 6) & (np.abs(Z) == 2), "black_iron")
    # the stock yard: cubes with a lamp behind them, sledges, two houses
    for i, (x, z, h) in enumerate([(38, 14, 2), (38, 18, 1), (42, 15, 3), (42, 20, 1), (38, 23, 1)]):
        for k in range(h): c.put(c.box(x - 1, x + 1, 1 + k * 3, 3 + k * 3, z - 1, z + 1), "clear_ice" if (i + k) % 2 else "blue_ice")
    c.one(40, 1, 17, "azure_lamp"); c.one(40, 1, 21, "azure_lamp")
    for x, z in ((-20, 34), (-8, 38)):
        v = c.at(x, 0, z, 6, 6, 3); v.put(v.box(-4, 4, 2, 2, -1, 1), PLANK); v.put(v.box(-5, 5, 1, 1, -1, 1) & (np.abs(v.z) == 1), BEAM); v.put(v.box(5, 5, 2, 3, -1, 1) & (np.abs(v.z) == 1), BEAM); v.put(v.box(-2, 1, 3, 5, -1, 1), "clear_ice")
    a_house(c.at(24, 0, 38, 11, 18, 8, turn=2), 5, 6, 12, 1, .9, 3, .5); a_house(c.at(-41, 0, -6, 9, 18, 9, turn=3), 5, 5, 11, 1, .7, 6, .6)
    for x, z in ((-36, 23), (-37, 12), (33, 31), (14, 34), (36, 9)): lamp(c, x, z)
    for x, z, y0 in ((-28, 22, -5), (28, 8, -10), (-18, 0, -15), (22, 10, -21), (-11, -12, -21)): c.one(x, y0 + 1, z, "lantern")
    for i, (x, z) in enumerate(((-44, 32), (44, -30), (-40, -34))): ice_tree(c.at(x, 0, z, 5, 16, 5), 10, 3.4, i + 2)
    return c


def rib_hall():
    """The Listeners found it lying on the ice and built inside. They say it still hums when the horns do."""
    c = Canvas(62, 40, 32, down=5)
    n = c.noise(5, 8); X, Z, y = c.x, c.z, c.y
    c.put((np.sqrt((X / 58.0) ** 2 + (Z / 26.0) ** 2) + (n - .5) * .2 < 1) & (y == 0), "packed_snow", only="empty")
    size = lambda x: np.clip(1 - ((x - 4) / 52.0) ** 2, .08, 1) ** .6   # how big the body was along its length
    # ribs, in pairs, thick at the back and thin toward the ground, some broken
    for i, x in enumerate(range(-38, 34, 7)):
        s = float(size(x)); w, h = 21 * s, 27 * s; lean = (x - 2) * .06
        for side in (-1, 1):
            stop = {(1, 1): .35, (3, -1): .55, (8, 1): .5}.get((i, side), 0); P = None
            for k in range(0, 27):
                t = k / 26.0; ang = t * np.pi * .62; px, py, pz = x - lean * np.sin(t * 2.4) * 2, h - h * t ** 1.55 * 1.02, side * w * np.sin(ang) / np.sin(np.pi * .5) * (1 - .12 * t)
                if py < -1: break
                if stop and t > 1 - stop: break
                if P: rod(c, P, (px, py, pz), 1.75 - 1.0 * t)
                P = (px, py, pz)
    # the spine with its thorns, dropping to the tail
    P = None
    for x in range(-58, 38, 2):
        s = float(size(x)) if x > -48 else float(size(-48)) * (x + 60) / 12.0; p = (x, max(1.0, 27 * s), 0)
        if P: rod(c, P, p, 1.4 + 1.2 * s)
        if x % 7 in (0, 1) and x > -46: rod(c, p, (x - 3, p[1] + 3 + 6 * s, 0), .9)
        P = p
    # the skull: a long wedge resting on its jaw, the way in
    f = (X - 34) / 26.0; hw = 10.5 - f * 6.2; top = 17 - f * 9.5; sk = (X >= 33) & (X <= 60)
    c.put(sk & (np.abs(Z) <= hw) & (y <= top - np.abs(Z) * .35) & (y > top - 4.5 - np.abs(Z) * .35), BONE); c.put(sk & (np.abs(Z) <= hw) & (np.abs(Z) > hw - 1.7) & (y > 3) & (y <= top - np.abs(Z) * .35), BONE)
    c.put((X >= 36) & (X <= 58) & (np.abs(Z) <= hw + .5) & (np.abs(Z) > hw - 1.5) & (y >= 0) & (y < 2.2), BONE)
    for s in (-1, 1):
        c.put((((X - 40) / 3.4) ** 2 + ((y - 9) / 2.6) ** 2 < 1) & (Z * s > 4), "air"); c.put((((X - 40) / 1.2) ** 2 + ((y - 9) / 1.2) ** 2 < 1) & (Z * s > 5) & (Z * s < 7), "azure_lamp")
    c.put((X >= 38) & (X <= 58) & (np.abs(Z) <= hw) & (np.abs(Z) > hw - 1.2) & (y == 3) & (X % 3 == 0), "white_marble"); c.put((X >= 33) & (X <= 62) & (np.abs(Z) <= 3) & (y > 0) & (y < 6), "air"); c.put((X >= 32) & (X <= 62) & (np.abs(Z) <= 2) & (y == 0), PLANK)
    for x in (37, 45, 53): c.one(x, 1, 4 if x != 53 else 3, "lantern"); c.one(x, 1, -4 if x != 53 else -3, "lantern")
    # the hall: slate between the ribs from the ground up to a slot of frosted glass under the spine
    inn = (X >= -26) & (X <= 30); s = size(X); w, h = 21 * s - 3.2, 27 * s - 3.5; q = np.sqrt((Z / np.maximum(1, w)) ** 2 + (np.maximum(0, y) / np.maximum(1, h)) ** 2.0)
    skin = inn & (q <= 1) & (q > .9) & (y >= 0); c.put(inn & (q <= .9) & (y > 0), "air"); c.put(inn & (q <= 1) & (y == 0), PLANK); c.put(skin, SLATE, only=["", "air", "snow_block"]); c.put(skin & (y > h * .8), "frost_glass", only=[SLATE]); c.put(skin & (y < 3), ICE, only=[SLATE]); c.put(skin & (n > .62) & (y > 8), "snow_block", only=[SLATE])
    c.put(skin & (y >= 5) & (y <= 7) & (X % 7 == 3), "cottage_window_lit", only=[SLATE])
    for x in (-26, 30): c.put((X == x) & (q <= 1) & (y > 0), PLANK, only=["", "air", SLATE, "snow_block"]); c.put((X == x) & (q <= .8) & (y > 6) & (Z % 3 != 0), "frost_glass", only=["birch_planks"])
    c.put((X >= 28) & (X <= 33) & (np.abs(Z) <= 2) & (y > 0) & (y < 6), "air"); c.put((X >= -28) & (X <= -24) & (np.abs(Z) <= 1) & (y > 0) & (y < 4), "air"); c.put((X >= 30) & (X <= 33) & (np.abs(Z) <= 2) & (y == 0), PLANK)
    # inside: a long hearth, tables, sleeping lofts in the curve of the ribs, lights on strings
    c.put(c.box(-12, 14, 0, 0, -2, 2), "polished_slate"); c.put(c.box(-10, 12, 0, 0, -1, 1), "magma_rock"); c.put(c.box(-10, 12, 1, 1, -1, 1) & (c.rand2(3) > .75), "spruce_log"); c.put(c.box(-12, 14, 1, 1, -2, 2) & ((np.abs(Z) == 2) & (X % 5 == 0)), "polished_slate")
    for s_ in (-1, 1):
        for x in (-16, -4, 8, 20):
            c.put(c.box(x - 3, x + 3, 1, 1, min(s_ * 7, s_ * 8), max(s_ * 7, s_ * 8)), PLANK); c.one(x, 2, s_ * 7, "lantern"); c.put(c.box(x - 3, x + 3, 1, 1, s_ * 5, s_ * 5) & (X % 2 == 0), BEAM)
        loft = (X >= -20) & (X <= 24) & (Z * s_ >= 11) & (q <= .9); c.put(loft & (y == 6), PLANK); c.put(loft & (Z * s_ == 11) & (y == 7) & (X % 3 != 0), "birch_log"); c.put((X >= -20) & (X <= 24) & (X % 11 == 2) & (Z * s_ == 11) & (y > 0) & (y < 6), BEAM); c.put(loft & (y == 7) & (Z * s_ == 14) & (X % 6 == 0), "bed"); c.put(loft & (y == 7) & (Z * s_ == 14) & (X % 6 == 2), "blue_wool")
        for i in range(6): x = 18 + i; c.put(c.box(x, x, 1, 6 - i, min(s_ * 9, s_ * 10), max(s_ * 9, s_ * 10)), PLANK)
        c.put((X >= 14) & (X <= 18) & (Z * s_ >= 9) & (Z * s_ <= 11) & (y == 6), PLANK); c.put((X >= 14) & (X <= 18) & (Z * s_ >= 9) & (Z * s_ <= 11) & (y > 6) & (y < 10), "air")
    for x in range(-22, 28, 4): c.put((X == x) & (Z == 0) & (y == 12 + (abs(x) // 4) % 3), "paper_lantern" if x % 8 else "lantern", only=["air"]); c.put((X == x) & (Z == 0) & (y > 12 + (abs(x) // 4) % 3) & (q < .92), "black_iron", only=["air"])
    c.put(c.box(-23, -22, 1, 4, -8, -4) | c.box(-23, -22, 1, 4, 4, 8), "bookshelf"); c.put(c.box(-23, -23, 1, 2, -1, 1), "air")
    for x, z in ((58, 9), (46, 14), (-34, 14), (-30, -20), (12, 27)): lamp(c, x, z)
    a_house(c.at(-44, 0, 18, 9, 16, 9, turn=1), 4, 5, 10, 1, .8, 5, .6)
    for i, (x, z) in enumerate(((52, -24), (-52, -20), (30, 28))): ice_tree(c.at(x, 0, z, 5, 16, 5), 9, 3.2, i + 5)
    return c
