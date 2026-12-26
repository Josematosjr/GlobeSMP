"""Mirel, more of the Listeners: a warm town in a hole in the ice, an observatory of wood and copper, a hut with flags,
and the Domewrights' organ, whose pipes come up through the frozen sea."""
import numpy as np
from worlds._draw import Canvas
from worlds._mirel import ICE, PLANK, SLATE, BEAM, a_house, lamp, ice_tree, horn


def warm_hollow():
    """Forty blocks down the water is hot enough to bathe in. In the long dark most of the moon used to live here."""
    c = Canvas(52, 26, 52, down=50)
    R, n = c.r(), c.noise(8, 1); F = -44; t = np.arctan2(c.z, c.x)
    wall = 38 + (n - .5) * 7; roof = F + 27 - (R / 38.0) ** 2 * 13 + (n - .5) * 4
    c.put((R < wall + 2.5) & (c.y >= F - 4) & (c.y < roof + 2), {"rime_rock": 4, "blue_ice": 3, "slate": 1}); c.put((R < wall) & (c.y > F) & (c.y < roof), "air"); c.put((R < wall) & (c.y == F), {"slate": 3, "mossy_stone": 2, "blue_moss_turf": 3})
    # the pool: three basins that spill into each other
    pool = ((R < 17 + (n - .5) * 5) | (((c.x + 17) ** 2 + (c.z - 12) ** 2) < 60)); c.put(pool & (c.y == F), "water"); c.put(pool & (c.y == F - 1), "water"); c.put(pool & (c.y == F - 2), {"verdigris": 7, "slate": 2}); c.put((R < 21 + (n - .5) * 5) & ~pool & (c.y == F), {"verdigris": 2, "slate": 3})
    c.put(pool & (c.y == F - 2) & (np.abs(n - .5) < .035), "azure_lamp")
    for x, z in ((-4, 3), (6, -6)): c.put(((c.x - x) ** 2 + (c.z - z) ** 2 < 9 - (c.y - F) * 3) & (c.y >= F) & (c.y < F + 3), "verdigris"); c.one(x, F + 2, z, "magma_rock")
    # bath houses on stilts at the water, and houses round the wall, all doors to the pool
    for i, a in enumerate((.35, 1.25, 2.2, 3.05, 4.0, 5.3)):
        r = 27 + (i * 3) % 4; x, z = int(round(r * np.cos(a))), int(round(r * np.sin(a))); w, d, h = [(5, 5, 11), (4, 6, 9), (6, 5, 13), (5, 6, 10), (4, 5, 12), (6, 6, 11)][i]
        turn = int(np.round((a + np.pi / 2) / (np.pi / 2))) % 4; a_house(c.at(x, F, z, 10, h + 6, 10, turn=turn), w, d, h, 1 + i % 2, .95, i * 3 + 1, 0.0)
    for x, z in ((12, 6), (-8, -12)):
        v = c.at(x, F, z, 6, 9, 6)
        v.put(v.box(-3, 3, 1, 1, -3, 3), PLANK); v.put((np.abs(v.x) == 3) & (np.abs(v.z) == 3) & (v.y > -2) & (v.y < 6), BEAM)
        for i in range(5): v.put(v.box(-4 + i, 4 - i, 5 + i, 5 + i, -4, 4) & (np.abs(v.x) >= 3 - i), SLATE)
        v.one(0, 5, 0, "lantern"); v.put(v.box(-1, 1, 1, 1, -1, 1), "water"); v.put(v.box(-1, 1, 0, 0, -1, 1), "azure_lamp")
    c.put((np.abs(c.z - 6) <= 1) & (c.x >= 14) & (c.x < 26) & (c.y == F + 1), PLANK); c.put((np.abs(c.x + 8) <= 1) & (c.z <= -14) & (c.z > -25) & (c.y == F + 1), PLANK); c.put((np.abs(c.x + 8) <= 1) & (c.z <= -14) & (c.z > -25) & (c.y > F + 1) & (c.y < F + 5), "air")
    # gardens on shelves, lanterns on strings, light grown on the ceiling
    c.put((R < wall) & (R > 21) & (c.y == F + 1) & (c.rand2(4) > .86), {"fern": 3, "glow_shroom": 2, "bluebell": 2, "frost_bloom": 1}, only=["air"])
    for i in range(9):
        a, b = i * .7, i * .7 + 2.4; p, q = (30 * np.cos(a), F + 15 + i % 3, 30 * np.sin(a)), (30 * np.cos(b), F + 14 + (i * 2) % 4, 30 * np.sin(b))
        for k in range(1, 8):
            f = k / 8.0; x, z = p[0] + (q[0] - p[0]) * f, p[2] + (q[2] - p[2]) * f; y = p[1] + (q[1] - p[1]) * f - 5 * f * (1 - f) * 4 * .6; c.put(c.box(int(x), int(x), int(y), int(y), int(z), int(z)), "paper_lantern" if (i + k) % 3 == 0 else "lantern", only=["air"])
    c.put((R < wall) & (c.y >= roof) & (c.y < roof + 1) & (c.rand2(9) > .93), "frost_crystal", only="built")
    hang = (R < wall - 3) & (R > 9) & (c.rand2(5) > .965); c.put(hang & (c.y < roof) & (c.y > roof - 2 - 5 * c.rand2(6)), "blue_ice", only=["air"])
    # the way down: a spiral cut in the ice around a well of rising steam
    sx, sz = 0, -30; r = np.sqrt((c.x - sx) ** 2.0 + (c.z - sz) ** 2.0); g = (np.arctan2(c.z - sz, c.x - sx) / (2 * np.pi)) % 1.0
    c.put((r < 9) & (c.y > F) & (c.y < 1), "air"); c.put((r < 10.6) & (r >= 9) & (c.y > F + 14) & (c.y < 1), ICE); c.put((r < 10.6) & (r >= 9) & (c.y >= F) & (c.y <= F + 14) & (np.abs(((g * 8) % 1.0) - .5) < .12), ICE)
    for k in range(0, 5):
        y = np.floor(-(g + k) * 10); ok = (y > F) & (r < 9) & (r >= 4.6); c.put(ok & (c.y == y), PLANK); c.put(ok & (c.y == y + 1) & (r < 5.5), BEAM); c.put((r >= 9) & (r < 10) & (c.y == y + 3) & (np.floor(g * 16) % 4 == 0) & (y > F), "lantern")
    c.put((r < 4) & (c.y > F + 1) & (c.y < 0) & (c.y % 11 == 3) & (n > .45), "frost_glass"); c.put((r < 3) & (c.y == F), "azure_lamp"); c.put((r < 1.3) & (c.y == F + 1), "verdigris")
    # what you see from above: one large house over the well, warm light in its gable, and steam pipes
    v = c.at(sx, 0, sz + 0, 16, 24, 16); keep = v.a.copy(); a_house(v, 11, 12, 18, 1, 1, 3, .5, loft=False)
    ins = (v.y <= 0) & (v.r() < 9); arr = v.a; arr[np.broadcast_to(ins, v.shape)] = keep[np.broadcast_to(ins, v.shape)]
    v.put((v.r() >= 9) & (v.r() < 10.2) & (v.y == 1) & ~((v.x > 5) & (np.abs(v.z - 4) < 6)), BEAM); v.put((v.r() >= 9) & (v.y == 0) & (np.abs(v.x) < 10) & (np.abs(v.z) < 11), PLANK)
    v.put(v.box(-1, 1, 1, 1, 9, 10), "air")
    for x, z, h in ((-20, -22, 6), (-24, -34, 8), (18, -40, 5)): w = c.at(x, 0, z, 4, 12, 4, down=2); w.put((w.r() < 2.4) & (w.y >= 0) & (w.y < h), ICE); w.put((w.r() < 1.3) & (w.y > 0) & (w.y < h), "azure_lamp"); w.put((w.r() < 3) & (w.y == h), "copper_block"); w.put((w.r() < 1.4) & (w.y == h), "frost_glass")
    for x, z in ((-7, -14), (7, -13), (-9, -4), (9, 0)): lamp(c, x, z)
    for i, (x, z) in enumerate(((22, -20), (-30, -14), (28, -32), (-14, -46))): ice_tree(c.at(x, 0, z, 6, 18, 6), 9 + i % 3 * 2, 4, i)
    return c


def aurora_house():
    """They stopped listening for one season and looked up instead. The drawings are still on the walls."""
    c = Canvas(56, 60, 48, down=6)
    n = c.noise(7, 3)
    def dome(v, r, open_a, tele, h=0):
        q = v.r(); a = np.arctan2(v.z, v.x); d = np.sqrt(q ** 2 + np.maximum(0, v.y - 5) ** 2.0)
        v.put((q <= r) & (v.y >= -h) & (v.y <= 0), ICE); v.put((q <= r) & (v.y == 0), PLANK); v.put((q <= r - 1) & (v.y > 0) & (v.y <= 5), "air"); v.put((q <= r) & (q > r - 1.3) & (v.y > 0) & (v.y <= 5), PLANK); v.put((q <= r) & (q > r - 1.3) & (np.abs(((a * 6 / np.pi) % 2) - 1) * r < 1) & (v.y > 0) & (v.y <= 5), BEAM); v.put((q <= r) & (q > r - 1.3) & (v.y >= 2) & (v.y <= 3) & (np.abs(((a * 6 / np.pi) % 2) - 1) * r > r * .30), "cottage_window_lit")
        v.put((d < r + 1) & (v.y > 5), "air"); sh = (d < r + 1) & (d >= r - .5) & (v.y > 5); w = -v.x * np.sin(open_a) + v.z * np.cos(open_a); u = v.x * np.cos(open_a) + v.z * np.sin(open_a); slit = (np.abs(w) < r * .24) & (u > -r * .15); v.put(sh & ~slit, "green_copper"); v.put(sh & ~slit & (np.abs(np.abs(w) - r * .24 - .6) < .8), "copper_block"); v.put((d < r + 1.6) & (d >= r - .5) & (v.y == 5), "copper_block")
        if tele:
            L = r * 1.35; e = np.array([np.cos(open_a) * .72, .69, np.sin(open_a) * .72]) * L; v.line((-e[0] * .35, 5, -e[2] * .35), (e[0], 5 + e[1], e[2]), "copper_block", r * .16); v.line((e[0] * .86, 5 + e[1] * .86, e[2] * .86), (e[0], 5 + e[1], e[2]), "gold_block", r * .2); v.line((e[0], 5 + e[1], e[2]), (e[0] * 1.01, 5 + e[1] * 1.01, e[2] * 1.01), "azure_lamp", r * .12); v.put((q < 1.6) & (v.y > 0) & (v.y < 5), "black_iron")
    # a round tower of ice brick with a stair outside, the great dome on top
    v = c.at(0, 0, 0, 22, 58, 22, down=4); q = v.r(); H = 24; a = (np.arctan2(v.z, v.x) / (2 * np.pi) - .56) % 1.0; R = 10.5 - np.clip(v.y, 0, 24) * .1
    v.put((q < R) & (v.y >= 0) & (v.y < H), ICE); v.put((q < R - 1.8) & (v.y > 0) & (v.y < H), "air"); v.put((q < R) & (q > R - 1.8) & (np.abs(((a * 8) % 1.0) - .5) < .09) & (v.y > 3) & (v.y < 21) & (v.y % 8 > 2), "frost_glass"); v.put((q < R - 1.8) & ((v.y == 0) | (v.y == 8) | (v.y == 16)), PLANK); v.put((q < 1) & (v.y > 0) & (v.y < H), BEAM); v.put((np.abs(q - 4) < .7) & (v.y % 8 == 6) & (np.floor(a * 6) % 2 == 0) & (v.y < H), "lantern")
    def stair(v=v, q=q, a=a, R=R):
        for k in range(3):
            y = np.floor((a + k) * 13) - 0; on = (q >= R - .6) & (q < R + 3.2) & (y <= H) & (y >= 0); v.put(on & (v.y > y) & (v.y < y + 5), "air"); v.put(on & (v.y <= y) & (v.y > y - 2), PLANK); v.put(on & (q > R + 2.2) & (v.y == y + 1), BEAM); v.put(on & (np.floor(a * 40) % 5 == 0) & (v.y < y - 1) & (v.y >= y - 4) & (q < R + 1.5), BEAM)
    stair()
    dome(c.at(0, H, 0, 18, 34, 18, down=2), 13, 5.2, True); v = c.at(0, H, 0, 18, 34, 18); g = (np.arctan2(v.z, v.x) / (2 * np.pi) - .25) % 1.0
    v.put((v.r() < 15.5) & (v.r() > 12.5) & (v.y == 0), PLANK, only="empty"); v.put((v.r() > 11) & (v.r() < 14) & (g > .74) & (g < .82) & (v.y > 0) & (v.y < 4), "air"); 
    # doors in the tower
    v = c.at(0, 0, 0, 14, 30, 14); v.put(v.box(-1, 1, 1, 3, 6, 14), "air"); v.put(v.box(-1, 1, 0, 0, 6, 14), PLANK)
    # two small domes on the ground, joined by covered galleries on trestles
    dome(c.at(-34, 2, 12, 12, 26, 12, down=4), 9, 3.9, True, 2); dome(c.at(32, 1, 18, 10, 22, 10, down=4), 7, .6, True, 1)
    def gallery(p, q0, y0, y1):
        d = np.array([q0[0] - p[0], q0[1] - p[1]], float); L = np.hypot(*d); u = ((c.x - p[0]) * d[0] + (c.z - p[1]) * d[1]) / L; w = (-(c.x - p[0]) * d[1] + (c.z - p[1]) * d[0]) / L; y = np.round(y0 + (y1 - y0) * u / L); on = (u >= 0) & (u <= L); k = c.y - y
        c.put(on & (np.abs(w) < 1.8) & (k > 0) & (k < 4), "air"); c.put(on & (np.abs(w) < 2.6) & (k == 0), PLANK); c.put(on & (np.abs(np.abs(w) - 2.2) < .6) & (k == 1), PLANK, only="empty"); c.put(on & (np.abs(np.abs(w) - 2.2) < .6) & (k > 0) & (k < 4) & (np.round(u) % 5 == 0), BEAM, only="empty"); c.put(on & (np.abs(w) < 3.4 - np.abs(k - 4) * 1.4) & (k >= 4) & (k <= 6), SLATE, only="empty"); c.put(on & (np.abs(w) < 3.4 - np.abs(k - 5) * 1.4) & (k >= 5) & (k <= 6) & (n > .5), "snow_block", only="empty"); c.put(on & (np.abs(w) < .6) & (k == 3) & (np.round(u) % 10 == 5), "lantern"); c.put(on & (np.abs(np.abs(w) - 2.2) < .6) & (k < 0) & (c.y >= 0) & (np.round(u) % 5 == 0), BEAM, only="empty")
    gallery((-8, 3), (-27, 10), 0, 2); gallery((8, 4), (27, 15), 0, 1)
    stair()  # once more, so it comes up through the floor of the dome and past the galleries
    a_house(c.at(6, 0, 34, 10, 18, 11, turn=2), 6, 7, 13, 1, 1, 5); a_house(c.at(-16, 0, 36, 9, 15, 9, turn=1), 5, 5, 11, 1, .8, 8)
    # brass circles laid in the snow to read the sky by
    R = np.sqrt((c.x - 34.0) ** 2 + (c.z + 20.0) ** 2); c.put((R < 14) & (c.y == 0), "polished_rime_rock"); c.put(((np.abs(R - 13) < .6) | (np.abs(R - 8) < .5) | (np.abs(np.sqrt((c.x - 38.0) ** 2 + (c.z + 18.0) ** 2) - 6) < .5)) & (c.y == 0), "gold_block"); c.line((34, 1, -20), (40, 11, -27), "copper_block", .8)
    for i in range(12): t = i * np.pi / 6; x, z = int(round(34 + 13 * np.cos(t))), int(round(-20 + 13 * np.sin(t))); c.put(c.box(x, x, 1, 1 + (i % 3 == 0), z, z), "azure_lamp" if i % 3 == 0 else "gold_block")
    for x, z in ((-6, 18), (4, 22), (-24, 26), (18, 24), (-20, -4)): lamp(c, x, z)
    for i, (x, z) in enumerate(((-40, -14), (-34, -24), (-44, -26), (24, 38), (-30, -34), (44, 6))): ice_tree(c.at(x, 0, z, 6, 20, 6), 8 + i % 4 * 2, 4, i + 3)
    return c


def drowned_choir():
    """Pipes of violet stone, tallest in the middle, standing in the lake since before it froze. Put your ear to one."""
    c = Canvas(46, 52, 46, down=20)
    R, n = c.r(), c.noise(6, 2); t = np.arctan2(c.z, c.x)
    # the ice, thin and clear, broken where the pipes go through
    c.put((R < 42 + (n - .5) * 5) & (c.y <= 0) & (c.y > -2), {"clear_ice": 4, "blue_ice": 2}); c.put((R < 41 + (n - .5) * 5) & (c.y > -17) & (c.y <= -2), "water"); c.put((R < 43 + (n - .5) * 5) & (c.y <= -17), {"violet_stone": 2, "rime_rock": 3}); c.put((R >= 41 + (n - .5) * 5) & (R < 43.5 + (n - .5) * 5) & (c.y <= -1), {"rime_rock": 3, "blue_ice": 2})
    c.put((R < 34) & (c.y == -17), "violet_polished"); c.put((np.abs(R - 30) < .8) & (c.y == -17), "crimson_polished"); c.put((np.abs(R - 12) < .8) & (c.y == -17), "lumite_lamp")
    vein = np.abs(np.sin(c.x * .21 + n * 5) + np.sin(c.z * .19 - n * 4)) < .07; c.put((R < 41) & vein & (c.y <= 0) & (c.y > -2), "frost_crystal", only="built")
    # three rings of pipes, a spiral of heights, each with a round mouth
    k = 0
    for ring, m in ((9, 6), (19, 11), (29, 15)):
        for i in range(m):
            k += 1; a = i * 2 * np.pi / m + ring * .37; jit = np.sin(k * 7.3); x, z = int(round((ring + jit) * np.cos(a))), int(round((ring + jit) * np.sin(a))); r = 2.3 + (k * 5 % 4) * .45; h = int((46 - ring * 1.15) * (.55 + .45 * ((i * 1.0 / m + ring * .11) % 1.0))); broken = k % 6 == 4
            if ring == 29 and i in (3, 4): continue
            v = c.at(x, 0, z, 5, h + 3, 5, down=18); q = v.r(); hh = h * .45 + v.noise(3, k) * 6 if broken else h
            v.put((q < r + 1.6) & (v.y <= 0) & (v.y > -2), "clear_ice"); body = (q < r) & (v.y > -17) & (v.y < hh); v.put(body, {"violet_bricks": 5, "violet_stone": 2}); v.put(body & (q < r - 1.1) & (v.y > 3), "air"); v.put((q < r + .5) & (q > r - 1.1) & (v.y > -17) & (v.y < hh) & ((v.y + k * 3) % 11 == 0), "crimson_polished")
            w = -v.x * np.sin(a) + v.z * np.cos(a); u = v.x * np.cos(a) + v.z * np.sin(a); v.put((np.abs(w) < 1.1) & (u < 0) & (v.y >= 2) & (v.y <= 4) & (q < r + .6), "lumite_lamp" if k % 3 else "air")
            if not broken: v.put((q < r + 1.1) & (q > r - 1.1) & (v.y == h), "crimson_polished")
            v.put((q < r + .8) & (q > r - 1.2) & (v.y > hh - 2 - v.noise(2, k) * 5) & (v.y <= hh) & (v.rand2(k) > .45), "snow_block", only=["violet_bricks", "violet_stone"]); v.put((q >= r) & (q < r + 1) & (v.y > 5) & (v.y < 5 + 9 * v.rand2(k + 3)) & (v.rand2(k + 9) > .72), "blue_ice", only="empty")
    # the middle: a round island with a seat facing every pipe
    c.put((R < 5.4) & (c.y <= 1) & (c.y > -17), {"violet_bricks": 4, "violet_stone": 2}); c.put((R < 5.4) & (c.y == 1), "violet_polished"); c.put((np.abs(R - 4.6) < .8) & (c.y == 2) & (np.abs(t - 1.2) > .4), "crimson_polished"); c.put((R < 1.6) & (c.y == 2), "violet_polished"); c.put((R < 1) & (c.y == 3), "lumite_crystal"); c.put((R < 1.6) & (c.y == 1), "lumite_lamp")
    # the Listeners put a tent here, and a row of small horns
    a_house(c.at(34, 0, 14, 7, 11, 7, turn=1), 3, 4, 7, 1, 1, 2)
    for i, (x, z) in enumerate(((30, 24), (24, 29), (17, 33))): horn(c.at(x, 1, z, 6, 12, 6), 7 + i, 2.6, 1.5, 3.9, i)
    lamp(c, 38, 8); lamp(c, 28, 19)
    return c


def halfway_hut():
    """A stove, a bed and a rope of flags. The rule was: burn what you need and leave one more log than you found."""
    c = Canvas(26, 24, 26, down=4)
    a_house(c.at(0, 0, -2, 8, 18, 9), 4, 5, 10, 2, 1, 2, .7); v = c.at(0, 1, -2, 6, 10, 7); v.one(-2, 1, -3, "bed"); v.one(2, 1, -4, "furnace"); v.put(v.box(3, 3, 1, 16, -3, -3) & (v.y < 13), "brick_block"); v.one(2, 1, 1, "crafting_table")
    c.put(c.box(-9, -6, 1, 1, -4, 2), "spruce_log"); c.put(c.box(-9, -6, 2, 2, -4, 0), "spruce_log"); c.put(c.box(-8, -6, 3, 3, -4, -2), "spruce_log")
    # the mast and its flags, each family a colour
    mast = (9, 7); c.put(c.box(mast[0], mast[0], 1, 17, mast[1], mast[1]), BEAM); c.one(mast[0], 18, mast[1], "lantern"); C = ["red_wool", "yellow_wool", "blue_wool", "wool", "orange_wool", "green_wool", "purple_wool"]
    k = 0
    for ex, ez in ((-19, 12), (22, 18), (20, -14)):
        L = int(np.hypot(ex - mast[0], ez - mast[1])); c.put(c.box(ex, ex, 1, 3, ez, ez), BEAM)
        for i in range(1, L, 2):
            f = i / L; x, z = int(round(mast[0] + (ex - mast[0]) * f)), int(round(mast[1] + (ez - mast[1]) * f)); y = int(round(17 - 14 * f - 4 * f * (1 - f))); c.put(c.box(x, x, y, y, z, z), C[k % 7]); k += 1
    # a sled with its load tied down
    v = c.at(-4, 0, 14, 8, 6, 5); v.put(v.box(-5, 4, 1, 1, -1, 1) & (np.abs(v.z) == 1), PLANK); v.put(v.box(-4, 3, 2, 2, -1, 1), PLANK); v.put(v.box(-3, -1, 3, 4, -1, 1), "crate"); v.put(v.box(0, 2, 3, 3, -1, 1), "blue_wool"); v.put(v.box(5, 5, 2, 2, -1, 1), PLANK)
    lamp(c, 3, 8); ice_tree(c.at(-15, 0, -12, 6, 20, 6), 11, 4, 2); ice_tree(c.at(14, 0, -18, 6, 18, 6), 8, 3, 5)
    return c
