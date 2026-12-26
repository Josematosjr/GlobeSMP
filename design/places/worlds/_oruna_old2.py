"""Oruna, more of the Domewrights: a seated giant, rooms in the sky, and a library wound down into the ground."""
import numpy as np
from worlds._draw import Canvas
from worlds._oruna_old import STONE, SKIN


def ball(c, x, y, z, a, b=None, d=None):
    b, d = b or a, d or a
    return ((c.x - x) / a) ** 2 + ((c.y - y) / b) ** 2 + ((c.z - z) / d) ** 2


def limb(c, p, q, r0, r1):
    """A rounded beam from p to q whose thickness changes on the way. Below 1 is inside."""
    p, q = np.array(p, float), np.array(q, float)
    d = q - p
    t = np.clip(((c.x - p[0]) * d[0] + (c.y - p[1]) * d[1] + (c.z - p[2]) * d[2]) / (d @ d), 0, 1)
    e = (c.x - p[0] - t * d[0]) ** 2 + (c.y - p[1] - t * d[1]) ** 2 + (c.z - p[2] - t * d[2]) ** 2
    return e / (r0 + (r1 - r0) * t) ** 2


def silent_colossus():
    """It sits with a bowl in its lap and looks at the place where both moons rise. The bowl has never been empty."""
    c = Canvas(52, 88, 52, down=6)
    R, n = c.r(), c.noise(6, 2)
    # round steps, worn on the side people came from
    for i in range(6):
        c.put((R < 44 - i * 2.2 - (n > .62) * 1.2) & (c.y == i), STONE if i % 2 else {"violet_cobble": 3, "violet_bricks": 3})
        c.put((np.abs(R - 42.5 + i * 2.2) < .7) & (c.y == i) & (n < .6), "crimson_polished")
    c.put((R < 46) & (c.y == 0), {"violet_cobble": 3, "violet_bricks": 2}, only="empty")
    # a round seat like a drum
    seat = np.sqrt(c.x ** 2.0 + (c.z + 12) ** 2.0)
    c.put((seat < 20) & (c.y > 5) & (c.y <= 20), STONE); c.put((seat < 21) & ((c.y == 8) | (c.y == 19)), "violet_polished"); c.put((np.abs(seat - 20) < .8) & (c.y > 9) & (c.y < 18) & (np.abs(((np.arctan2(c.z + 12, c.x) * 14 / np.pi) % 2) - 1) < .3), "crimson_bricks", only="built")
    body = np.zeros(c.shape, bool)
    parts = []
    for s in (-1, 1):
        parts += [limb(c, (s * 8, 27, -8), (s * 12, 28, 15), 8.2, 6.6), limb(c, (s * 12, 27, 15), (s * 12, 9, 18), 6.4, 4.6), ball(c, s * 12, 8, 21, 5.6, 4, 8.5)]
    parts += [ball(c, 0, 42, -11, 16, 21, 11.5), ball(c, 0, 29, -11, 14.5, 9, 12)]
    parts += [ball(c, -17, 56, -11, 8), limb(c, (-19, 55, -11), (-24, 38, -5), 5.8, 4.8), limb(c, (-24, 38, -5), (-10, 35, 14), 4.8, 3.6), ball(c, -8, 35, 15, 4.2)]
    parts += [ball(c, 17, 56, -11, 8), limb(c, (19, 55, -11), (25, 42, -7), 5.8, 5.0)]     # this arm ends at the elbow
    parts += [limb(c, (0, 58, -10), (0, 66, -9), 5.4, 4.6)]
    for p in parts:
        body |= np.broadcast_to(p < 1 + (n - .5) * .12, c.shape)
    c.put(body, STONE)
    # a mantle of crimson shell over the back and shoulders, falling in folds
    fold = np.sin(np.arctan2(c.x, -(c.z + 9)) * 11) * .7
    mantle = np.minimum(ball(c, 0, 42, -11, 17.2, 22.5, 12.8), np.minimum(ball(c, -17, 56, -11, 9.2), ball(c, 17, 56, -11, 9.2)))
    c.put((mantle < 1) & (c.z < -9 + fold * 2 + (c.y > 52) * 5) & (c.y > 21) & (n > .24), SKIN, only=["", "violet_bricks", "violet_stone", "violet_cobble"])
    c.put((mantle < 1.02) & (np.abs(c.z + 8 - fold * 2 - (c.y > 52) * 5) < .9) & (c.y > 22), "crimson_polished", only="built")
    # the head: a smooth round shell, one ring of light instead of a face
    head = ball(c, 0, 74, -8, 10, 11, 10); c.put(head < 1, "violet_polished"); c.put((head < 1.05) & (c.z < -10), SKIN)
    q = np.sqrt(c.x ** 2.0 + (c.y - 74) ** 2.0); face = (c.z > -4) & (head < 1.12) & (head > .55)
    c.put(face & (q > 4.2) & (q < 6.4), "crimson_polished", only="built"); c.put(face & (q > 5) & (q < 6), "lumite_lamp", only="built")
    crack = np.abs(c.x - 5 - (c.y - 74) * .35 - (n - .5) * 5) < .8
    c.put((head < 1) & crack & (c.y > 70) & (head > .6), "air")
    # the bowl: held in the one hand it has left, and still full
    bowl = np.sqrt(c.x ** 2.0 + (c.z - 13) ** 2.0); k = c.y - 34
    c.put((bowl < 3 + np.clip(k, 0, 7) * 1.15) & (k >= 0) & (k <= 6), "crimson_polished"); c.put((bowl < 1.6 + np.clip(k, 0, 7) * 1.1) & (k >= 2) & (k <= 6), "water"); c.put((bowl < 4.5) & (k == 2), "lumite_lamp")
    # the forearm lies in pieces beside the steps
    for x, z, t, L in [(33, 20, .7, 7), (40, 8, 1.9, 4)]:
        u, w = (c.x - x) * np.cos(t) + (c.z - z) * np.sin(t), -(c.x - x) * np.sin(t) + (c.z - z) * np.cos(t)
        c.put((np.abs(u) < L) & (w ** 2 + (c.y - 4) ** 2.0 < 20) & (c.y > -1), STONE); c.put((np.abs(np.abs(u) - L + 1) < .6) & (w ** 2 + (c.y - 4) ** 2.0 < 21) & (c.y > -1), "crimson_polished")
    # a low door between the feet, and a round room in the seat
    c.put((np.abs(c.x) <= 2) & (c.z > 0) & (c.z < 45) & (c.y > 5) & (c.y <= 9 - (np.abs(c.x) == 2)) & (c.z < 34), "air"); c.put((np.abs(c.x) == 3) & (c.z > 4) & (c.z < 9) & (c.y > 5) & (c.y < 11), "crimson_polished", only="built")
    c.put((ball(c, 0, 6, -11, 11.5, 11, 11.5) < 1) & (c.y > 5), "air"); c.put((seat < 11) & (c.y == 5), "violet_polished"); c.put((np.abs(seat - 7) < .7) & (c.y == 5), "lumite_lamp"); c.put((seat < 2) & (c.y > 5) & (c.y < 8), "violet_polished"); c.put((seat < 1) & (c.y == 8), "lumite_crystal")
    for i in range(6):
        c.put(c.box(-5, 5, i, i, 44 - i * 2, 45 - i * 2) & False, "violet_polished")
    c.put((R > 33) & (R < 46) & (c.y == 1) & (c.rand2(4) > .965), "violet_cobble", only="empty")
    return c


def sky_chambers():
    """Three rooms on rocks that never came down. A stair goes up to the first; after that you have to trust the bridges."""
    c = Canvas(56, 96, 56, down=6)
    n, n2 = c.noise(5, 1), c.noise(9, 4)
    isles = [(20, -12, 42, 17), (-20, -22, 50, 14), (-24, 22, 59, 16)]
    for i, (x, z, y, r) in enumerate(isles):
        q = np.sqrt((c.x - x) ** 2.0 + (c.z - z) ** 2.0) + (n - .5) * 6
        dep = (y - c.y) / (r * 1.35)
        rock = (c.y <= y) & (dep < 1) & (q < r * (1 - np.clip(dep, 0, 1) ** 1.4) + .5)
        c.put(rock, {"violet_stone": 6, "deep_violet": 2, "violet_cobble": 1}); c.put(rock & (n2 > .7) & (c.y < y - 4), "lumite_crystal"); c.put(rock & (c.y == y), "goldleaf_turf"); c.put(rock & (c.y < y) & (c.y > y - 3), "oruna_soil")
        hang = (np.roll(rock, -1, 1) & ~rock & (c.y < y - 2) & (c.rand2(i) > .82)); 
        for k in range(5):
            c.put(np.roll(hang, -k, 1) & (c.rand2(i + 5) > .82 + k * .035), "glow_vine" if k % 2 else "hanging_vines", only="empty")
        # the room: a drum and a dome, each broken in its own way
        rr = r * .56; R = np.sqrt((c.x - x) ** 2.0 + (c.z - z) ** 2.0); a = np.arctan2(c.z - z, c.x - x); h = [6, 5, 8][i]; k = c.y - y
        d = np.sqrt(R ** 2 + (np.maximum(0, k - h) * 1.05) ** 2)
        c.put((R < rr + 1.5) & (k == 0), "violet_polished"); wall = (d < rr) & (d > rr - 1.6) & (k > 0)
        lim = [99, 7, 99][i]
        c.put((d < rr) & (k > 0) & (k < h + rr), "air"); c.put(wall & (k <= h) & (k < lim + n * 4), STONE); c.put(wall & (k > h) & ((n > .3) | (i == 0)) & (k < lim + n * 4), SKIN)
        c.put(wall & (np.abs(((a * 4 / np.pi) % 2) - 1) * R < .9) & (k < lim + n * 4), "crimson_polished"); c.put((R < rr - 1.6) & (k == 0) & (np.abs(R - rr * .5) < .7), "lumite_lamp")
        for j in range(4):
            t = [.75, .9, -.4][i] + j * np.pi / 2; w = -(c.x - x) * np.sin(t) + (c.z - z) * np.cos(t); u = (c.x - x) * np.cos(t) + (c.z - z) * np.sin(t)
            c.put((np.abs(w) < 1.6) & (u > 0) & (R < rr + 1) & (k > 0) & (k < 5) & (R > rr - 3), "air")
    # a goldleaf tree has taken the third room
    x, z, y = -24, 22, 59
    c.put(c.box(x + 11, x + 11, y + 1, y + 6, z + 3, z + 3), "goldleaf_log"); c.put(ball(c, x + 11, y + 8, z + 3, 4.6, 3.2, 4.6) < 1, "goldleaf_leaves", only="empty")
    # bridges: ribbons of violet stone that sag and climb, with a rail of ribs
    def bridge(p, q, sag, seed):
        p, q = np.array(p, float), np.array(q, float); d = q - p; L = np.hypot(d[0], d[2])
        u = ((c.x - p[0]) * d[0] + (c.z - p[2]) * d[2]) / L; w = (-(c.x - p[0]) * d[2] + (c.z - p[2]) * d[0]) / L; t = u / L
        y = np.round(p[1] + d[1] * t - sag * 4 * t * (1 - t)); on = (t >= -.04) & (t <= 1.04)
        c.put(on & (np.abs(w) < 2.2) & (c.y > y) & (c.y < y + 4), "air", only=["goldleaf_turf", "oruna_soil", "violet_stone"]); c.put(on & (np.abs(w) < 2.2) & (c.y <= y) & (c.y > y - 2), "violet_bricks"); c.put(on & (np.abs(np.abs(w) - 2.2) < .6) & (c.y >= y - 1) & (c.y <= y + (np.round(u) % 5 == 0) * 2), "crimson_polished"); c.put(on & (np.abs(np.abs(w) - 2.2) < .6) & (c.y == y + 3) & (np.round(u) % 15 == 5), "lumite_lamp")
    bridge((10, 42, -14), (-11, 50, -20), 1.0, 1); bridge((-21, 50, -13), (-23, 59, 11), 1.5, 2)
    # the stair tower that still stands
    tx, tz = 34, 20; R = np.sqrt((c.x - tx) ** 2.0 + (c.z - tz) ** 2.0); a = np.arctan2(c.z - tz, c.x - tx) / (2 * np.pi)
    c.put((R < 11) & (c.y == 0), "violet_polished"); c.put((R < 9) & (c.y > 0) & (c.y <= 47), "air"); c.put((R < 2.2) & (c.y > 0) & (c.y < 48), "violet_polished")
    lap = 14; ph = .32
    for k in range(-1, 5):
        y = np.floor(((a + ph) % 1.0 + k) * lap)
        c.put((R < 7.4) & (R >= 1.8) & (c.y <= y) & (c.y > y - 2) & (c.y > 0) & (c.y <= 42), "violet_bricks")
    skin = (R < 9) & (R > 7.2) & (c.y > 0) & (c.y < 47 + (n - .5) * 6); c.put(skin, STONE); ribs = np.abs(((a * 10 + c.y / 12.0) % 1.0) - .5) < .13
    c.put(skin & ribs, "crimson_polished"); c.put(skin & ~ribs & (n > .60) & (c.y > 6), "air"); c.put(skin & ribs & (c.y % 9 == 4), "lumite_lamp")
    c.put((np.abs(-(c.x - tx) * np.sin(2.2) + (c.z - tz) * np.cos(2.2)) < 1.8) & ((c.x - tx) * np.cos(2.2) + (c.z - tz) * np.sin(2.2) > 6) & (R < 10) & (c.y > 0) & (c.y < 5), "air")
    c.put((R < 7.4) & (R > 1.8) & (c.y == 42) & (np.abs(((a + ph) % 1.0) - .0) < .001), "violet_bricks")
    bridge((31, 42, 13), (24, 42, 2), 0, 3); c.put((np.abs(c.x - 31 + (c.z - 13) * -.6) < 2) & (c.z > 9) & (c.z < 16) & (c.y > 42) & (c.y < 46), "air")
    # what fell
    for x, z, r in [(-4, 6, 5), (8, 34, 4), (-34, -4, 6), (-10, -38, 4)]:
        c.put((ball(c, x, 0, z, r, r * .8, r) < 1 + (n - .5) * .7) & (c.y >= 0), {"violet_stone": 4, "violet_bricks": 2, "crimson_bricks": 1}, only="empty")
    return c


def lost_library():
    """You walk down along the shelves. The oldest books are at the top, and near the bottom they are still blank."""
    c = Canvas(44, 20, 44, down=66)
    R, n = c.r(), c.noise(6, 3); a = np.arctan2(c.z, c.x) / (2 * np.pi)
    # above ground only an eye in a low round hill
    c.put((R < 34) & (c.y <= 9 * (1 - (R / 34) ** 2)) & (c.y >= 0), {"violet_cobble": 4, "violet_bricks": 4}); c.put((np.abs(((a * 12) % 1.0) - .5) < .06) & (R < 34) & (np.abs(c.y - np.round(9 * (1 - (R / 34) ** 2))) < 1) & (c.y > 0), "crimson_polished", only="built")
    void = (R < 15) & (c.y > -62) & (c.y < 14); c.put(void, "air"); c.put((np.abs(R - 15.5) < 1.2) & (c.y > 5) & (c.y < 11), "crimson_polished"); c.put((np.abs(R - 15.5) < .7) & (c.y == 10), "lumite_lamp")
    # the ramp goes round behind an arcade, one floor at a time
    lap = 18.0
    for k in range(-1, 4):
        y = np.floor(3 - lap * ((a % 1.0) + k))
        on = (R >= 13.5) & (R < 21) & (y > -62) & (y < 3)
        c.put(on & (c.y > y) & (c.y < y + 6), "air")
    for k in range(-1, 4):
        t = a % 1.0; y = np.floor(3 - lap * (t + k)); on = (R >= 13.5) & (R < 21) & (y > -62) & (y < 3)
        c.put(on & (c.y == y), "violet_polished"); c.put((R >= 13.5) & (R < 22) & (y > -62) & (y < 3) & (c.y == y - 1), STONE); c.put(on & (R < 14.6) & (c.y == y + 1), "crimson_polished")
        shelf = (R >= 21) & (R < 23.2) & (y > -62) & (y < -1); seg = np.abs(((t * 24) % 1.0) - .5)
        c.put(shelf & (c.y > y) & (c.y < y + 5), "bookshelf"); c.put(shelf & (seg > .42) & (c.y > y) & (c.y < y + 6), "violet_polished"); c.put(shelf & (c.y == y + 5), "crimson_bricks")
        c.put(shelf & (seg < .4) & (c.y > y) & (c.y < y + 5) & (n > .68), "air"); c.put((R >= 21) & (R < 22) & (c.y == y + 3) & (seg > .42) & (np.floor(t * 24) % 3 == 0) & (y < -1), "lumite_lamp")
        c.put((np.abs(R - 14.3) < .9) & (c.y > y) & (c.y < y + lap - 1) & (np.abs(((t * 12) % 1.0) - .5) < .05) & (y > -62) & (y < -16 + 14), "violet_polished", only=["air"])
    # way in: a cut through the hill to the head of the ramp
    c.put((np.abs(c.z - 3) <= 2) & (c.x > 13) & (c.x < 36) & (c.y > np.clip(np.round((34 - c.x) / 4.0), 0, 3)) & (c.y < 8), "air"); c.put((np.abs(c.z - 3) <= 2) & (c.x > 15) & (c.x < 36) & (c.y == np.clip(np.round((34 - c.x) / 4.0), 0, 3)), "violet_polished"); c.put((np.abs(np.abs(c.z - 3) - 3) < .6) & (c.x > 26) & (c.x < 34) & (c.y > 0) & (c.y < 5), "crimson_polished", only="built")
    # a thread of light down the middle, and a garden where it ends
    c.put((R < 24) & (c.y <= -62) & (c.y > -66), STONE); c.put((R < 21) & (c.y == -62), "bloom_turf"); c.put((R < 21) & (R > 6) & (c.y > -62) & (c.y < -56), "air", only="empty"); c.put((np.abs(R - 6) < 1.2) & (c.y == -62), "violet_polished"); c.put((R < 5) & (c.y == -62), "water"); c.put((R < 5) & (c.y == -63), "lumite_lamp")
    c.put((R < 21) & (R > 7) & (c.y == -61) & (c.rand2(2) > .8), {"lantern_flower": 3, "star_bloom": 2, "bulb_flower": 1}, only=["air"])
    for y in range(-54, 8, 7):
        c.put((R < 2.3 - abs(y % 3 - 1) * .5) & (np.abs(c.y - y) <= 1), "lumite_crystal"); c.put((R < 1) & (np.abs(c.y - y) == 0), "lumite_lamp")
    c.put((c.x == 0) & (c.z == 0) & (c.y > -56) & (c.y < 9), "black_iron", only=["air"]); c.put(((c.z == 0) | (c.x == 0)) & (R < 16) & (c.y == 9), "black_iron", only=["air"])
    # a room behind the last shelf
    c.put((np.sqrt((c.x + 30) ** 2.0 + c.z ** 2.0) < 9) & (c.y > -62) & (c.y < -62 + 9 - .06 * ((c.x + 30) ** 2 + c.z ** 2)), "air"); c.put((np.sqrt((c.x + 30) ** 2.0 + c.z ** 2.0) < 9) & (c.y == -62), "violet_polished"); c.put((np.abs(c.z) <= 1) & (c.x < -19) & (c.x > -24) & (c.y > -62) & (c.y < -58), "air"); c.put((np.sqrt((c.x + 30) ** 2.0 + c.z ** 2.0) < 2) & (c.y == -54), "lumite_lamp")
    # no bare rock anywhere: everything between the shelves is walled
    c.put((R < 25) & (c.y > -66) & (c.y <= 0), STONE, only=[""]); c.put((np.abs(((a * 24) % 1.0) - .5) < .05) & (R > 14.5) & (R < 16) & (c.y > -60) & (c.y < 3), "violet_polished", only="built")
    c.put((np.sqrt((c.x + 30) ** 2.0 + c.z ** 2.0) < 11) & (c.y > -65) & (c.y < -50), STONE, only=[""])
    c.put((R > 34) & (R < 43) & (c.y == 1) & (c.rand2(8) > .985), "violet_cobble")
    return c
