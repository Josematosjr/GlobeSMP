"""Oruna, the Domewrights: the people who raised the domes. They never built a corner: circles, rings, shells, spirals.
Violet stone for the body, crimson shell for the skin, lumite where the light should come from."""
import numpy as np
from worlds._draw import Canvas, block

STONE = {"violet_bricks": 5, "violet_stone": 2, "violet_cobble": 2}
SKIN = {"crimson_bricks": 4, "dome_shell": 3}


def steps(c, r, n, m, top=0, cut=None):
    """Round stairs that rise towards the middle, one block each."""
    R = c.r()
    for i in range(n):
        c.put((R <= r - i * 2) & (c.y == top + i) & (True if cut is None else ~cut), m, seed=i)


def silent_gate():
    """A ring that stands on the shore and frames the moons. Whatever it opened to, it is closed."""
    c = Canvas(58, 74, 46, down=8)
    R = c.r()
    # sunken round court with a drowned floor
    c.put((R <= 44) & (c.y > 0) & (c.y < 14), "air")
    c.put((R <= 44) & (c.y <= 0) & (c.y > -5), STONE)
    ang = np.arctan2(c.z, c.x)
    c.put((np.abs(R - 40) < 1) & (c.y == 0), "violet_polished")
    c.put((np.abs(R - 26) < 1.2) & (c.y == 0), "crimson_polished")
    c.put((np.abs(((ang * 12 / np.pi) % 2) - 1) < .12) & (R > 27) & (R < 40) & (c.y == 0), "crimson_polished")
    steps(c, 22, 3, "violet_polished", top=1)
    # the ring, a tube of wedge stones
    cy, big = 32, 33
    q = np.sqrt(c.x ** 2.0 + (c.y - cy) ** 2.0)
    a = np.arctan2(c.y - cy, c.x)
    seg = (a * 18 / np.pi) % 2.0
    wedge = np.floor(a * 18 / np.pi / 2).astype(int)
    depth = 5.5 - (np.abs(seg - 1) > .82) * 1.3
    tube = ((q - big) / 6.0) ** 4 + (c.z / depth) ** 4 <= 1
    c.put(tube, STONE)
    c.put(tube & (q > big + 3.6), SKIN)
    c.put(tube & (q < big - 4.0), "violet_polished")
    node = (np.abs(seg - 1) < .20) & (np.abs(q - big) < 1.6) & (wedge % 3 == 0)
    c.put(tube & node, "lumite_lamp")
    c.put(tube & (np.abs(q - big) < .8) & (np.abs(c.z) > 3.5) & ~node, "crimson_polished")
    # shoulders that hold it
    for s in (-1, 1):
        v = c.at(s * 34, 0, 0, 12, 24, 12)
        rr = np.sqrt(v.x ** 2.0 + v.z ** 2.0)
        v.put(rr <= 10.5 - v.y * .28 - (v.y % 6 == 5) * .8, STONE, only="empty")
        v.put((np.abs(rr - (10.5 - v.y * .28)) < 1) & (v.y % 6 == 0), "crimson_bricks", only="built")
    # the break, high on one side, and what fell from it
    bite = (a > .42) & (a < .42 + .62 + .16 * (c.noise(4, 3) - .5)) & (c.y > cy)
    c.put(tube & bite, "air")
    ragged = (np.abs(a - .42) < .10) | (np.abs(a - 1.04) < .10)
    c.put(tube & ragged & (c.y > cy) & (c.noise(3, 9) > .52), "air")
    for x, z, r, h in [(27, 20, 6, 5), (36, 27, 4.5, 4), (17, 30, 3.6, 3), (44, 17, 3, 3), (24, 33, 2.4, 2)]:
        v = c.at(x, 1, z, 9, 9, 9)
        tilt = v.x * .5 + v.z * .3
        v.put(((v.x / r) ** 4 + ((v.y - h * .4 + tilt * .35) / (h * .75)) ** 4 + (v.z / (r * .8)) ** 4 <= 1) & (v.y >= -1), STONE)
        v.put(((v.x / r) ** 4 + ((v.y - h * .4 + tilt * .35) / (h * .75)) ** 4 + (v.z / (r * .8)) ** 4 <= 1) & (v.x > r * .45), SKIN, only="built")
    c.one(27, 6, 20, "lumite_lamp")
    # twelve listeners: round headed stones that face the ring
    for i in range(12):
        t = (i + .5) * np.pi / 6
        x, z = int(round(40 * np.cos(t))), int(round(40 * np.sin(t)))
        if abs(z) < 12 or i in (4, 9):
            continue
        h = [7, 9, 8, 3, 9, 8, 7, 9, 4, 0, 8, 7][i]
        v = c.at(x, 1, z, 3, 14, 3)
        rr = np.sqrt(v.x ** 2.0 + v.z ** 2.0)
        v.put((rr <= 2.3) & (v.y < h), STONE)
        v.put((rr ** 2 + (v.y - h) ** 2.0 <= 5.6) & (h > 5), SKIN)
        if h > 5:
            v.put((rr <= 2.6) & (v.y == h - 4), "violet_polished")
            v.put((rr <= .5) & (v.y == h + 3), "lumite_crystal")
    c.a_[(c.a_ > 1) & (c.y > 0) & (c.y < 4) & (c.noise(5, 5) > .80) & (R > 24)] = 1
    c.settle(1)
    return c


def broken_crown():
    """Eleven arms round a mountain top. They held a dome no one has found the rest of."""
    c = Canvas(62, 66, 62, down=10)
    R, n = c.r(), c.noise(6, 2)
    a = np.arctan2(c.z, c.x)
    c.put((R <= 54 + (n - .5) * 5) & (c.y <= 0) & (c.y > -7), STONE)
    c.put((np.abs(R - 50) < 1.2) & (c.y == 0), "crimson_polished"); c.put((np.abs(R - 33) < 1.2) & (c.y == 0), "violet_polished")
    # a floor drawn like a turning shell
    swirl = (a * 7 / (2 * np.pi) + R / 13.0) % 1.0
    c.put((swirl < .16) & (R > 12) & (R < 49) & (c.y == 0), "crimson_bricks")
    c.put((R < 12) & (c.y <= 0) & (c.y > -8), "air"); c.put((R < 13.5) & (R >= 11) & (c.y >= 0) & (c.y <= 1), "violet_polished"); c.put((R < 12) & (c.y <= -8) & (c.y > -10), "amethyst_crystal")
    for i in range(8):  # round steps down to the crystals
        c.put((R < 12 - i * 1.3) & (R >= 12 - (i + 1) * 1.3) & (c.y <= -i) & (c.y > -8), "violet_bricks")
    high = [52, 47, 55, 18, 40, 53, 9, 26, 50, 56, 44]
    for i in range(11):
        t = i * 2 * np.pi / 11 + .12
        ca, sa = np.cos(t), np.sin(t)
        u, w = c.x * ca + c.z * sa, -c.x * sa + c.z * ca
        k = np.clip(c.y / 56.0, 0, 1.1)
        at = 47 + 6 * np.sin(k * np.pi * .9) - 30 * k ** 2.4      # out a little, then in
        thick, wide = 4.6 - 3.0 * k, 6.4 - 4.2 * k
        rag = high[i] + (c.noise(3, i) - .5) * 8 * (high[i] < 45)
        body = (np.abs((u - at) / thick) ** 2.6 + np.abs(w / wide) ** 2.6 <= 1) & (c.y > -4) & (c.y < rag)
        c.put(body, STONE)
        c.put(body & (u > at + thick * .45), SKIN)
        c.put(body & (np.abs(w) < .9) & (u < at - thick * .35), "violet_polished")
        c.put(body & (np.abs((c.y + i * 3) % 13 - 6) < 1) & (np.abs(w) > wide * .45), "crimson_polished")
        c.put(body & (np.abs(w) < .9) & (u < at - thick * .5) & ((c.y + i * 2) % 11 < 2) & (c.y > 5), "lumite_lamp")
        c.put((np.abs(u - 47) < 7.5) & (np.abs(w) < 8.5) & (((u - 47) / 7.5) ** 2 + (w / 8.5) ** 2 < 1) & (c.y >= 0) & (c.y <= 2), "violet_bricks", only="empty")
        if high[i] < 45:     # what broke off lies outside, still curved
            v = c.at(int(round(56 * ca * .72)), 1, int(round(56 * sa * .72)), 11, 9, 11)
            uu, ww = v.x * np.cos(t + 1.1) + v.z * np.sin(t + 1.1), -v.x * np.sin(t + 1.1) + v.z * np.cos(t + 1.1)
            L = (50 - high[i]) * .22 + 3
            v.put((np.abs(uu) < L) & ((ww + uu ** 2 * .05) ** 2 + (v.y - 1) ** 2.0 < 7.5) & (v.y > -2), STONE); v.put((np.abs(uu) < L) & ((ww + uu ** 2 * .05) ** 2 + (v.y - 1) ** 2.0 < 7.5) & (v.y > 2), SKIN, only="built")
    # a last curve of the shell between three arms that kept it
    d = np.sqrt(R ** 2 + (c.y - 14) ** 2.0); t0 = 9.5 * 2 * np.pi / 11 + .12 - 2 * np.pi
    shell = (d < 47) & (d > 45.2) & (np.abs(a - t0) < .36 + (n - .5) * .25) & (c.y > 30 + (n - .5) * 9) & (c.y < 58)
    c.put(shell, {"dome_shell": 4, "crimson_bricks": 3}, only="empty")
    c.a_[(c.a_ > 1) & (c.y == 0) & (c.noise(5, 9) > .72) & (R > 13)] = 0
    c.put((c.y == 1) & (R < 52) & (R > 15) & (c.rand2(4) > .955), {"violet_cobble": 2, "crimson_bricks": 1}, only="empty")
    return c.settle(1)


def sunken_city():
    """The sea came later. The city was built for air, and one dome still holds some."""
    c = Canvas(88, 42, 80, down=8)
    R, n = c.r(), c.noise(6, 3)
    a = np.arctan2(c.z, c.x)
    pave = {"violet_bricks": 4, "violet_polished": 1, "violet_cobble": 2}
    for r in (30, 57):
        c.put((np.abs(R - r + np.sin(a * 3) * 1.5) < 2.6) & (c.y == 0) & (n > .3), pave)
    c.put((np.abs(((a * 3 / np.pi + .15) % 2) - 1) * R < 2.4) & (R > 14) & (R < 72) & (c.y == 0) & (n > .3), pave)

    def house(x, z, r, h, seed, broken=.0, door=0.0):
        """A beehive: a drum, a dome, a round light in the top."""
        v = c.at(x, 0, z, r + 4, h + r + 4, r + 4)
        q, m, b = v.r(), v.noise(4, seed), np.arctan2(v.z, v.x)
        d2 = np.sqrt(q ** 2 + (np.maximum(0, v.y - h) * 1.15) ** 2)
        body, ins = (d2 <= r) & (v.y >= 0), (d2 <= r - 1.5) & (v.y >= 1)
        v.put((q <= r + 1.6) & (v.y == 0), "violet_polished")
        v.put(body, STONE); v.put(body & (v.y > h + 1), SKIN); v.put(ins, "water")
        rib = np.abs(((b * (3 + seed % 3) / np.pi) % 2) - 1) * q < .9
        v.put(body & ~ins & (rib & (v.y > h) | (np.abs(v.y - h) < 1)), "crimson_polished")
        v.put(body & (q < 1.8) & (v.y > h), "water")
        for k in range(3 + seed % 2):       # round windows
            t = door + 1.2 + k * 1.25
            e = np.sqrt((-(v.x) * np.sin(t) + v.z * np.cos(t)) ** 2 + (v.y - h * .62 - 1) ** 2)
            v.put(body & ~ins & (e < 1.5) & (v.x * np.cos(t) + v.z * np.sin(t) > 0) & (v.y > 0), "water")
        e = np.abs(-(v.x) * np.sin(door) + v.z * np.cos(door)); f = v.x * np.cos(door) + v.z * np.sin(door)
        arch = (f > r - 3) & (f < r + 1.5) & (v.y >= 1) & (e ** 2 + (np.maximum(0, v.y - 3) * 1.2) ** 2 < 5)
        v.put((f > r - 3) & (f < r + 1.2) & (v.y >= 1) & (e ** 2 + (np.maximum(0, v.y - 3) * 1.1) ** 2 < 12), "violet_polished"); v.put(arch, "water")
        if broken:
            v.put(body & (v.y > 1) & (m * .8 + v.y / (h + r) * .5 > 1.06 - broken), "water")
        v.put((q < r + 1) & (q > r - .6) & (v.y == h) & (np.abs(((b * 2.5 / np.pi) % 2) - 1) < .12), "lumite_lamp")
        if seed % 2:
            v.one(0, 1, 0, "lumite_lamp")
        return v
    spots = [(-30, -4, 8, 5, 1, .0), (-22, 23, 6, 4, 2, .3), (6, 32, 7, 6, 3, .0), (29, 14, 6, 4, 4, .45), (31, -14, 8, 6, 5, .15), (10, -31, 6, 5, 6, .5), (-17, -28, 7, 5, 7, .0),
             (-58, 10, 7, 5, 8, .35), (-52, 38, 8, 6, 9, .1), (-22, 57, 6, 4, 10, .5), (13, 60, 8, 5, 11, .2), (44, 44, 7, 5, 12, .4), (62, 16, 6, 5, 13, .0), (60, -22, 9, 7, 14, .25), (38, -48, 6, 4, 15, .5), (4, -60, 7, 5, 16, .1), (-36, -50, 8, 5, 17, .4), (-58, -24, 6, 4, 18, .2),
             (-72, 28, 5, 3, 19, .55), (72, 42, 5, 3, 20, .3), (74, -44, 6, 4, 21, .55), (-68, -48, 5, 4, 22, .5)]
    for x, z, r, h, s, br in spots:
        house(x, z, r, h, s, br, door=float(np.arctan2(-z, -x)) + (s % 5 - 2) * .2)
    # the tower in the middle: a shell that winds up towards the light
    v = c.at(0, 0, 0, 17, 40, 17)
    q, b = v.r(), np.arctan2(v.z, v.x)
    turn = ((b / (2 * np.pi)) + v.y / 13.0) % 1.0
    rad = 12.5 * (1 - v.y / 44.0) ** .8 * (.86 + .22 * turn)
    v.put((q <= 15.5 - v.y * 1.0) & (v.y >= 0) & (v.y <= 2), "violet_polished")
    body, ins = (q <= rad) & (v.y >= 0) & (v.y <= 37), (q <= rad - 2) & (v.y > 0) & (v.y <= 33)
    v.put(body, STONE); v.put(body & (turn > .86), "crimson_polished"); v.put(body & (turn < .10), "crimson_bricks"); v.put(ins, "water")
    v.put(body & ~ins & (turn > .42) & (turn < .60) & (np.abs(((b * 5 / np.pi) % 2) - 1) < .38) & (v.y > 3), "lumite_lamp")
    st = np.abs((((b / (2 * np.pi)) - v.y / 11.0) % 1.0) - .5) < .06
    v.put(ins & st & (q > 2), "violet_bricks"); v.put((q < 1.4) & (v.y > 0) & (v.y < 33), "violet_polished")
    for t in (0, np.pi):
        v.put((np.abs(-(v.x) * np.sin(t) + v.z * np.cos(t)) < 2.2) & (v.x * np.cos(t) > 5) & (v.y >= 1) & (v.y <= 5), "water")
    # lights along the streets, still burning, so a diver can follow them in
    for r, k in ((33, 13), (60, 22)):
        for i in range(k):
            t = i * 2 * np.pi / k + r; x, z = int(round(r * np.cos(t))), int(round(r * np.sin(t)))
            c.put(c.box(x, x, 0, 2, z, z), "violet_polished", only="empty"); c.put(c.box(x, x, 3, 3, z, z), "lumite_lamp", only="empty")
    # the dome that kept its air
    v = c.at(-30, 0, -4, 13, 22, 13); q = v.r(); d2 = np.sqrt(q ** 2 + (np.maximum(0, v.y - 5) * 1.15) ** 2)
    v.put((d2 <= 10) & (v.y >= 0), {"violet_bricks": 4, "violet_stone": 1}); v.put((d2 <= 10) & (v.y > 6), "glass"); b = np.arctan2(v.z, v.x)
    v.put((d2 <= 10) & (v.y > 5) & (np.abs(((b * 5 / np.pi) % 2) - 1) * q < 1), "crimson_polished"); v.put((d2 <= 8.6) & (v.y >= 1), "air"); v.put((d2 <= 8.6) & (v.y == 0), "bloom_turf")
    v.put((q < 7) & (v.y == 1) & (v.rand(2) < .4) & (q > 2.4), "lantern_flower"); v.put((q < 1) & (v.y >= 1) & (v.y <= 4), "goldleaf_log"); v.put((q ** 2 + (v.y - 6) ** 2.0 < 9) & (v.y > 3), "goldleaf_leaves", only=["air"]); v.put((np.abs(q - 7.5) < .7) & (v.y == 4) & (np.abs(((b * 3 / np.pi) % 2) - 1) < .15), "lumite_lamp")
    # its lock: down through the floor and up again, so the water stays out
    v.put((np.abs(v.x) <= 1) & (v.z >= 6) & (v.z <= 13) & (v.y >= -5) & (v.y <= -2), "water"); v.put((np.abs(v.x) <= 1) & (np.abs(v.z - 6) <= 1) & (v.y >= -4) & (v.y <= 0), "water"); v.put((np.abs(v.x) <= 1) & (np.abs(v.z - 13) <= 1) & (v.y >= -4) & (v.y <= 1), "water")
    # the sea's own houses on top of theirs
    top = (c.a_ > 1) & (np.isin(np.roll(c.a_, -1, 1), [0, 1]) | (np.roll(c.a_, -1, 1) == block("water")))
    g = c.noise(4, 21); r2 = c.rand2(22)
    for k, m in enumerate(["purple_coral", "pale_coral", "glow_coral", "blue_coral"]):
        grow = np.roll(top & (g > .56 + k * .05) & (r2 > .80 + k * .03) & (r2 < .86 + k * .03) & (c.y >= 0), 1, 1)
        c.put(grow, m, only=["air", "water"]); c.put(np.roll(grow, 1, 1) & (c.rand(k) > .5), m, only=["air", "water"])
    return c
