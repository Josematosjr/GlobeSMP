"""Luna, more of the Quiet Works: a telescope in a bowl, a street under the ground, a yard of dead ships, a mast in the sun."""
import numpy as np
from worlds._draw import Canvas
from worlds._luna import HULL, DUST, oct_r, bank, oct_module, tube, dish, solar, pad, rover


def quiet_dish():
    """On the side that never sees Earth. They wanted to hear something else for once."""
    c = Canvas(66, 58, 66, down=24)
    R, n = c.r(), c.noise(7, 1); a = np.arctan2(c.z, c.x)
    rim = np.clip(8 - np.abs(R - 52) * .75 + (n - .5) * 3, 0, 9)
    c.put((R > 45) & (R < 64) & (c.y <= rim) & (c.y >= 0), DUST)
    y = np.floor(R ** 2 / 46 ** 2.0 * 19 - 17)
    bowl = R < 47
    c.put(bowl & (c.y > y), "air"); c.put(bowl & (c.y <= y) & (c.y > y - 2), "hull_panel")
    c.put(bowl & (c.y == y) & ((np.abs((R % 9) - 4.5) < .5) | (np.abs(((a * 12 / np.pi) % 2) - 1) * R < .9)), "old_steel"); c.put(bowl & (c.y == y) & (np.abs(R - 45) < 1.1), "orange_trim")
    # plates that have come loose
    c.put(bowl & (c.y == y) & (n > .74), "regolith"); c.put(bowl & (R > 8) & (c.y == y + 1) & (c.rand2(6) > .993), "hull_panel")
    c.put((R < 4) & (c.y > -17) & (c.y <= -13), "old_steel"); c.put((R < 2.4) & (c.y == -12), "energy_block")
    # three masts lean in and hold the ear
    for i in range(3):
        t = .5 + i * 2 * np.pi / 3; x, z = 55 * np.cos(t), 55 * np.sin(t)
        c.put(((c.x - x) ** 2 + (c.z - z) ** 2 < 14) & (c.y >= 0) & (c.y < 11), "old_steel")
        tx, tz = 48 * np.cos(t), 48 * np.sin(t)
        for s in (-1.6, 1.6):
            c.line((x - s * np.sin(t), 8, z + s * np.cos(t)), (tx - s * .4 * np.sin(t), 44, tz + s * .4 * np.cos(t)), "hull_panel", .8)
        for k in range(1, 7):
            h = 8 + k * 6 - 3; f = (h - 8) / 36.0; px, pz = x + (tx - x) * f, z + (tz - z) * f; w = 1.6 - 1.0 * f
            c.line((px - w * np.sin(t), h, pz + w * np.cos(t)), (px + w * np.sin(t), h, pz - w * np.cos(t)), "orange_trim" if k % 2 else "old_steel", .6)
        c.line((tx, 44, tz), (6 * np.cos(t), 24, 6 * np.sin(t)), "black_iron", .55); c.line((tx, 44, tz), (6 * np.cos(t), 29, 6 * np.sin(t)), "black_iron", .55); c.line((x, 1, z), (tx, 44, tz), "black_iron", .5)
        c.one(int(round(tx)), 45, int(round(tz)), "lamp")
    v = c.at(0, 24, 0, 9, 12, 9, down=10); q = oct_r(v)
    v.put((q <= 7) & (v.y >= 0) & (v.y <= 5), "hull_panel"); v.put((q <= 7) & (q > 6) & ((v.y == 0) | (v.y == 5)), "orange_trim"); v.put((q <= 7.2) & (q > 6) & (v.y >= 2) & (v.y <= 3) & (np.minimum(np.abs(v.x), np.abs(v.z)) < 2.5), "office_window_lit"); v.put((q <= 4) & (v.y == 6), "old_steel")
    v.put((v.r() <= 2.5 + v.y * -.0) & (v.y < 0) & (v.y >= -4), "old_steel"); v.put((v.r() <= 1) & (v.y < -4) & (v.y >= -8), "orange_trim"); v.put((v.r() < 1) & (v.y == -9), "energy_block")
    # the listening post is dug into the rim, with a window over the bowl
    v = c.at(0, 1, 54, 14, 14, 10, down=2)
    v.put(v.box(-11, 11, 0, 8, -6, 5), "hull_panel"); v.put(v.box(-10, 10, 1, 7, -5, 4), "air"); v.put(v.box(-10, 10, 0, 0, -5, 4), "metal_panel"); v.put(v.box(-10, 10, 3, 6, -6, -6), "glass"); v.put(v.box(-10, 10, 3, 6, -6, -6) & (v.x % 5 == 0), "old_steel"); v.put(v.box(-11, 11, 9, 9, -6, 5), "orange_trim"); v.put(v.box(-10, 10, 9, 10, -5, 4), DUST)
    v.put(v.box(-9, 9, 1, 1, -4, -4), "old_steel"); v.put(v.box(-9, 9, 2, 2, -4, -4) & (v.x % 3 == 0), "energy_block"); v.put(v.box(-8, 8, 1, 1, -2, -2) & (v.x % 4 == 0), "orange_wool"); v.put(v.box(-9, 9, 7, 7, 0, 0) & (v.x % 6 == 0), "lamp"); v.put(v.box(8, 9, 1, 3, 1, 3), "navy_panel"); v.put(v.box(-9, -8, 1, 2, 2, 3), "bookshelf")
    v.put(v.box(-1, 1, 0, 3, 5, 9), "air"); v.put(v.box(-1, 1, -1, -1, 5, 9), "metal_panel"); v.put(v.box(-1, 1, 1, 3, 4, 5), "air"); v.put(v.box(-1, 1, 0, 0, 4, 5), "metal_panel"); v.put(v.box(-12, -11, 1, 3, 0, 1), "air"); v.put(v.box(-14, -12, 1, 6, -1, 2), "air")
    c.put(c.box(-2, 2, 1, 6, 60, 64), "air")
    return c


def underlight():
    """A street in an old lava tube. The Works slept here, under forty blocks of stone and a sky made of lamps."""
    c = Canvas(78, 24, 40, down=46)
    n = c.noise(8, 2); mid = 9 * np.sin(c.x / 26.0); F = -40
    q = np.sqrt(((c.z - mid) / 1.25) ** 2 + (np.maximum(0, c.y - F - 5)) ** 2.0) + (n - .5) * 3
    on = np.abs(c.x) < 68
    tubeair = on & (q < 15) & (c.y > F) & (np.abs(c.x) < 66 + n * 5 - np.maximum(0, q - 8) * .5)
    c.put(on & (q < 17) & (c.y > F - 2) & (np.abs(c.x) < 70), {"moon_basalt": 5, "basalt": 3}); c.put(tubeair, "air")
    dz = c.z - mid
    c.put(on & (np.abs(dz) < 18) & (c.y == F) & (np.abs(c.x) < 66), {"moonstone": 3, "regolith": 2}); c.put(on & (np.abs(dz) < 3.4) & (c.y == F) & (np.abs(c.x) < 66), "moonstone_bricks")
    # a thin stream in a cut channel, and small trees along it
    c.put((np.abs(c.x) < 60) & (np.abs(dz - 5) < 1.3) & (c.y == F), "water"); c.put((np.abs(c.x) < 60) & (np.abs(np.abs(dz - 5) - 2.2) < .8) & (c.y == F), "moonstone_bricks"); c.put((np.abs(c.x) < 60) & (np.abs(dz - 5) < 1.6) & (c.y == F - 1), "moonstone_bricks")
    c.put((np.abs(c.x) < 60) & (np.abs(dz - 5) < 1.6) & (c.y == F) & (np.abs(c.x % 24 - 12) < 1.5), "orange_trim")
    for i, x in enumerate(range(-54, 60, 18)):
        z = int(round(9 * np.sin(x / 26.0))) + 8
        v = c.at(x, F, z, 4, 10, 4); v.put((v.r() < 2.3) & (v.y == 0), "grass_block"); v.put((v.r() < .5) & (v.y > 0) & (v.y < 5 + i % 3), "oak_log"); v.put(v.x ** 2 + ((v.y - 5 - i % 3) * 1.2) ** 2 + v.z ** 2 < 6.5 + i % 2 * 3, "oak_leaves" if i % 3 else "cherry_leaves", only=["air"])
    # house fronts cut into both walls, no two the same
    for i, x in enumerate(range(-57, 62, 13)):
        for s in (-1, 1):
            zc = int(round(9 * np.sin(x / 26.0))) + s * 15; w = 4 + (i * 3 + (s > 0) * 2) % 3; h = 5 + (i * 5 + (s > 0) * 3) % 4; f = 1 + (h > 6)
            v = c.at(x + (s > 0) * 3, F, zc, 7, 14, 8, turn=0 if s < 0 else 2)
            v.put(v.box(-w, w, 0, h + 1, -6, 1), "hull_panel" if (i + s) % 3 else "moonstone_bricks"); v.put(v.box(-w + 1, w - 1, 1, h, -5, 0), "air"); v.put(v.box(-w + 1, w - 1, 0, 0, -5, 0), "metal_panel")
            v.put(v.box(-w, w, h + 1, h + 1, 1, 1), "orange_trim"); v.put(v.box(-w + 1, w - 1, 2, 3, 1, 1) & (np.abs(v.x) > 1) & ((v.x + i) % 4 != 0), "office_window_lit" if (i * 7 + s) % 5 else "glass"); v.put(v.box(0, 0, 1, 2, 1, 2), "air")
            if f == 2:
                v.put(v.box(-w + 1, w - 1, 5, 6, 1, 1) & (np.abs(v.x) % 3 != 2), "office_window_lit"); v.put(v.box(-w, w, 4, 4, 2, 2), "metal_grate"); v.put(v.box(-w + 1, w - 1, 4, 4, -5, 0), "metal_panel")
            v.put(v.box(-1, 1, 3, 3, 2, 3) & (v.y == 3), ["orange_wool", "red_awning", "blue_awning", "gold_awning"][(i + (s > 0)) % 4]); v.one(0, 3 if f == 2 else h, -2, "lamp"); v.one(-w + 1, 1, -5, "bed"); v.put(v.box(w - 1, w - 1, 1, 1 + i % 3, -5, -4), "bookshelf" if i % 2 else "crate")
    # the sky made of lamps
    c.put(on & (np.abs(dz) < 9) & (c.y > F + 14) & (q >= 14.0) & (q < 15.2) & (c.rand2(3) > .93), "lamp", only="built")
    # street lamps, hung low so faces were easy to know
    for i, x in enumerate(range(-61, 64, 9)):
        z = int(round(9 * np.sin(x / 26.0))) + (-4 if i % 2 else 3)
        c.put(c.box(x, x, F + 1, F + 4, z, z), "old_steel"); c.put(c.box(x - 1, x + 1, F + 5, F + 5, z, z), "orange_trim"); c.one(x, F + 5, z, "lamp"); c.one(x + (1 if i % 2 else -1), F + 4, z, "lamp")
    # the skylight at the middle: a shaft with a ramp winding down inside it
    sx, sz = 0, -4
    R = np.sqrt((c.x - sx) ** 2.0 + (c.z - sz) ** 2.0); t = (np.arctan2(c.z - sz, c.x - sx) / (2 * np.pi)) % 1.0
    c.put((R < 13) & (c.y > F + 1) & (c.y < 12), "air"); c.put((R < 14.6) & (R >= 13) & (c.y > F + 16) & (c.y < 4), HULL); c.put((R < 14.6) & (R >= 12.6) & (c.y == 4), "orange_trim")
    for k in range(0, 5):
        yy = np.floor(-(t + k) * 11); ok = (yy > F) & (R < 13) & (R >= 8.4)
        c.put(ok & (c.y == yy), "metal_panel"); c.put(ok & (c.y == yy + 1) & (R < 9.3), "orange_trim"); c.put(ok & (c.y == yy) & (R > 12) & (np.floor(t * 12) % 3 == 0), "lamp")
        c.put(ok & (c.y == yy - 1) & (R < 9.5) & (np.floor(t * 24) % 6 == 0), "old_steel")
    for i in range(6):
        g = i * np.pi / 3 + .2; c.put(((c.x - sx - 8.6 * np.cos(g)) ** 2 + (c.z - sz - 8.6 * np.sin(g)) ** 2 < .8) & (c.y > F) & (c.y < 2), "old_steel", only=["air"])
    # a dome over it, with a door at the head of the ramp
    d = np.sqrt(R ** 2 + (np.maximum(0, c.y - 3) * 1.0) ** 2); sh = (d < 15) & (d >= 13.7) & (c.y > 3); c.put((d < 13.7) & (c.y > 0) & (c.y < 18), "air"); c.put(sh, "glass"); c.put(sh & ((np.abs(((t * 16) % 2) - 1) * R < 1.2) | (np.abs(c.y - 10) < .6)), "hull_panel")
    c.put((R >= 13) & (R < 14.6) & (c.y > 0) & (c.y < 4), "hull_panel"); c.put((R >= 14.6) & (R < 21) & (c.y >= 0) & (c.y <= 4 - (R - 14.6) * .75 + n), DUST, only="empty")
    c.put(c.box(9, 23, 1, 3, sz, sz + 2), "air"); c.put(c.box(12, 23, 0, 0, sz, sz + 2), "metal_panel"); c.put(c.box(13, 19, 4, 4, sz - 1, sz + 3), "orange_trim"); c.put(c.box(13, 19, 1, 4, sz - 1, sz - 1) | c.box(13, 19, 1, 4, sz + 3, sz + 3), "hull_panel"); c.put(c.box(8, 13, 0, 0, sz, sz + 3), "metal_panel")
    return c


def boneyard():
    """Ships that came home and were never fixed. The crew that took them apart numbered every piece."""
    c = Canvas(82, 40, 64, down=6)
    n = c.noise(6, 5)
    c.put((np.abs(c.x) < 74 + n * 6) & (np.abs(c.z) < 54 + n * 6) & (c.y == 0) & (n > .56), "regolith")
    def fus(v, L, r, body, cut=99, ribs=5, nose=True, skin=.0):
        """A lying hull along x with its plates partly gone."""
        m = v.noise(5, 3); u = v.x / float(L); rad = r * np.where(u > .55, np.sqrt(np.clip(1 - ((u - .55) / .45) ** 2, 0, 1)), 1) if nose else r + v.x * 0.0
        q = np.sqrt((v.y - r + 1) ** 2.0 + v.z ** 2.0); on = (np.abs(v.x) <= L) & (v.y >= 0); wall = on & (q <= rad) & (q > rad - 1.3) & (v.x < cut)
        v.put(on & (q <= rad - 1.3), "air"); v.put(on & (q <= rad) & (q > rad - 1.3) & (v.x % ribs == 0), "old_steel"); v.put(wall & (m > skin), body); v.put(wall & (v.x % ribs == 0), "old_steel"); v.put(on & (q <= rad - 1) & (v.y == 1), "metal_grate", only="empty")
        return q, rad
    # the hauler, cut in two
    v = c.at(-30, 0, -26, 40, 26, 16); fus(v, 36, 9, HULL, 99, 6, True, .40); v.put(v.box(-2, 6, 0, 22, -12, 12), "air"); v.put(v.box(-9, -6, 0, 3, 7, 11), "air")
    for z in (-6, 0, 6):
        q = np.sqrt((v.y - 8) ** 2.0 + (v.z - z) ** 2.0); v.put((v.x <= -36) & (v.x > -40) & (q < 2 + (-36 - v.x) * .5), "black_iron"); v.put((v.x < -37) & (q < 1.6), "air")
    v.put(v.box(-30, -12, 17, 17, -1, 1) | v.box(-30, -29, 17, 24, 0, 0) | v.box(-28, -26, 17, 22, 0, 0), "orange_trim"); v.put(v.box(-20, -10, 2, 3, -5, 5) & (v.rand2(2) > .5), {"container_blue": 1, "container_yellow": 1}); v.put(v.box(27, 29, 10, 13, -9, 9), "glass", only="built")
    # a round lander, legs folded, on its side
    v = c.at(40, 0, -30, 16, 26, 16); q = np.sqrt(v.x ** 2 + (v.y - 8) ** 2.0 * 1.3 + v.z ** 2.0); v.put((q < 12) & (v.y >= 0), "titanium_block"); v.put((q < 10.6) & (v.y >= 1), "air"); v.put((np.abs(q - 11.4) < .8) & (np.abs(v.z) < 1.2) & (v.y >= 0), "orange_trim"); v.put((np.abs(q - 11.4) < .9) & (v.noise(5, 9) > .58) & (v.y > 3), "air")
    v.put((q < 11) & (v.y == 0), "metal_panel"); v.put(v.box(-2, 2, 1, 4, 8, 14), "air")
    for a in (.6, 2.3, 3.9, 5.4): v.line((9 * np.cos(a), 12, 9 * np.sin(a)), (14 * np.cos(a), 20, 14 * np.sin(a)), "old_steel", .7); v.put((np.abs(v.x - 14 * np.cos(a)) < 2) & (np.abs(v.z - 14 * np.sin(a)) < 2) & (v.y == 20), "old_steel")
    # a needle with its nose in the dust
    v = c.at(48, 0, 18, 16, 38, 16)
    p, e = np.array([-6.0, -3, 0]), np.array([8.0, 34, 3]); d = e - p; L = np.sqrt(d @ d); s = ((v.x - p[0]) * d[0] + (v.y - p[1]) * d[1] + (v.z - p[2]) * d[2]) / L; q = np.sqrt(np.maximum(0, (v.x - p[0]) ** 2 + (v.y - p[1]) ** 2 + (v.z - p[2]) ** 2 - s ** 2)); rad = 4.6 * np.sqrt(np.clip(s / 16.0, 0, 1))
    v.put((q < rad) & (s < L), "hull_panel"); v.put((q < rad - 1.2) & (s < L) & (v.y > 2), "air"); v.put((q < rad + .1) & (q > rad - 1.3) & (np.abs(s % 9 - 4) < .6) & (s < L), "navy_panel"); v.put((q < rad) & (s < L) & (v.noise(4, 4) > .66) & (v.y > 5), "air")
    for t in (0, 2.1, 4.2): v.put((s > L - 10) & (s < L) & (q < 10 - (L - s) * .5) & (np.abs(-(v.x - p[0] - d[0] * s / L) * np.sin(t) + (v.z - p[2] - d[2] * s / L) * np.cos(t)) < .8) & ((v.x - p[0] - d[0] * s / L) * np.cos(t) + (v.z - p[2] - d[2] * s / L) * np.sin(t) > 0), "orange_trim")
    v.put((np.abs(v.x + 5) ** 2.0 + v.z ** 2.0 < 60) & (v.y >= 0) & (v.y < 3 - (np.sqrt(np.abs(v.x + 5) ** 2.0 + v.z ** 2.0)) * .35 + v.noise(3, 2)), DUST, only="empty")
    # engines standing in a row like bells
    for i, (x, r, h) in enumerate([(-60, 4, 8), (-49, 5, 10), (-37, 3, 7), (-27, 4, 9)]):
        v = c.at(x, 1, 24 + i % 2 * 3, r + 2, h + 5, r + 2); q = v.r(); k = r * (1 - .55 * (v.y / float(h)) ** .7); on = (v.y >= 0) & (v.y <= h); v.put(on & (q <= k + .3) & (q > k - 1), ["black_iron", "copper_block", "old_steel", "titanium_block"][i]); v.put((q <= 2) & (v.y > h) & (v.y < h + 4), "old_steel"); v.put(on & (q < k + .5) & (q > k - 1) & (v.y == h // 2), "orange_trim")
        if i == 1: v.put((np.abs(v.x) <= 1) & (v.z > 0) & (v.y < 3), "air"); v.one(0, 0, 0, "lamp")
    # the gantry on its rails, carrying half a wing
    v = c.at(4, 0, 22, 18, 34, 28)
    for x in (-14, 14):
        v.put((v.x == x) & (v.y == 0), "old_steel"); v.put((np.abs(v.x - x) <= 1) & (np.abs(v.z) <= 4) & (v.y >= 1) & (v.y <= 2), "black_iron")
        for z in (-4, 4): v.line((x, 2, z), (x, 24, z * .4), "orange_trim", .8)
        for y in range(5, 24, 5): v.put((v.x == x) & (v.y == y) & (np.abs(v.z) <= 4 - y * .1), "old_steel")
    v.put(v.box(-16, 16, 24, 26, -2, 2) & ((np.abs(v.z) == 2) | (v.y == 24)) & ((v.y != 25) | (v.x % 3 == 0)), "orange_trim"); v.put(v.box(-3, 1, 21, 23, -2, 2), "old_steel"); v.put((v.x == -1) & (v.z == 0) & (v.y > 13) & (v.y < 21), "black_iron"); v.put((np.abs(v.y - 12 - np.round(v.z * .12)) < 1) & (v.x > -8 + np.abs(v.z) * .3) & (v.x < 5) & (np.abs(v.z) < 13), "hull_panel"); v.put((np.abs(v.y - 12 - np.round(v.z * .12)) < 1) & (v.x == 5) & (np.abs(v.z) < 13), "orange_trim")
    # the breakers' hut, neat piles, their rover
    v = c.at(-8, 0, 46, 11, 14, 11); oct_module(v, 7, 5, 1, False, .8, 3); v.put(v.box(-1, 1, 1, 3, -11, -6), "air"); v.put(v.box(-1, 1, 0, 0, -11, -6), "metal_panel"); v.one(3, 1, 3, "bed"); v.put(v.box(-4, -3, 1, 2, 3, 3), "crate")
    for i in range(16):
        x, z = [(-62, 42), (-56, 42), (-50, 42), (-44, 42), (-62, 49), (-56, 49), (-50, 49), (18, 50), (24, 50), (30, 50), (30, 44), (-70, -4), (-64, -4), (66, -2), (66, 4), (24, 44)][i]; h = 1 + (i * 5) % 4
        c.put(c.box(x - 1, x + 1 + i % 2, 1, h, z - 1, z + 1), ["hull_panel", "old_steel", "titanium_block", "container_red", "metal_grate"][i % 5]); c.one(x, h + 1, z, "orange_trim") if i % 3 == 0 else None
    rover(c.at(20, 0, -6, 7, 9, 6, turn=1), "hull_panel")
    for x, z in ((-70, 14), (-14, 6), (26, 32), (62, -12), (0, -48)): c.put(c.box(x, x, 1, 7, z, z), "old_steel"); c.put(c.box(x - 1, x + 1, 8, 8, z, z), "lamp")
    return c


def last_light():
    """The sun never climbs over the rim here, so they built something tall enough to reach it, and passed the light down."""
    c = Canvas(48, 104, 48, down=22)
    R, n = c.r(), c.noise(6, 2)
    # the mast: three legs that meet, with rings
    for i in range(3):
        t = i * 2 * np.pi / 3 + .3; c.line((15 * np.cos(t), 0, 15 * np.sin(t)), (2 * np.cos(t), 84, 2 * np.sin(t)), "hull_panel", 1.1); c.put(((c.x - 15 * np.cos(t)) ** 2 + (c.z - 15 * np.sin(t)) ** 2 < 11) & (c.y >= 0) & (c.y < 4), "old_steel")
    for y in range(10, 84, 9):
        r = 15 - 13 * y / 84.0; c.put((np.abs(R - r) < .8) & (c.y == y), "orange_trim" if y % 2 else "old_steel")
    c.put((R < 1.2) & (c.y > 4) & (c.y < 96), "old_steel")
    # mirrors on three levels, each turned to the sun, one ring gone dark
    for j, (y, r, m) in enumerate([(88, 12, 9), (76, 9, 7), (64, 8, 6)]):
        for i in range(m):
            t = i * 2 * np.pi / m + j * .5
            if (i * 5 + j * 3) % 7 == 0: continue
            x, z = r * np.cos(t), r * np.sin(t); c.line((0, y - 3, 0), (x, y, z), "old_steel", .55); u = (c.x - x) * np.cos(t) + (c.z - z) * np.sin(t); w = -(c.x - x) * np.sin(t) + (c.z - z) * np.cos(t)
            c.put((np.abs(w) < 2.6) & (np.abs(c.y - y) < 3.2) & (np.abs(u + (c.y - y) * .45) < .75), "solar_glass"); c.put((np.abs(w) < 2.6) & (np.abs(np.abs(c.y - y) - 3) < .6) & (np.abs(u + (c.y - y) * .45) < .75), "hull_panel")
    c.put((R < 2.6) & (c.y > 95) & (c.y < 100), "lamp"); c.put((R < .8) & (c.y >= 100) & (c.y < 104), "orange_trim")
    # where the light lands: a glass drum with the only green thing for a thousand blocks
    q = oct_r(c); c.put((q <= 12) & (c.y >= 0) & (c.y <= 5), "hull_panel", only="empty"); c.put((q <= 11) & (c.y > 0) & (c.y < 6), "air"); c.put((q <= 11) & (q > 3) & (c.y == 0), "grass_block"); c.put((q <= 12) & (q > 11) & (c.y >= 2) & (c.y <= 4) & (np.minimum(np.abs(c.x), np.abs(c.z)) < 4.4), "glass"); c.put((q <= 11) & (c.y == 6), "glass"); c.put((q <= 12) & (q > 10.9) & (c.y == 6), "orange_trim"); c.put((q <= 11) & (c.y == 6) & ((c.x % 5 == 0) | (c.z % 5 == 0)), "old_steel"); c.put((R < 3) & (c.y == 0), "energy_block"); c.put((R < 1.2) & (c.y > 0) & (c.y < 8), "lamp")
    c.put((q <= 10) & (q > 4) & (c.y == 1) & (c.rand2(3) > .45), {"wheat_crop": 3, "daisy": 1, "fern": 1}); bank(c, q - 12, 3)
    c.put(c.box(-1, 1, 1, 3, 10, 22), "air"); c.put(c.box(-1, 1, 0, 0, 10, 22), "metal_panel"); c.put(c.box(-1, 1, 1, 1, 4, 11), "air"); c.put(c.box(-1, 1, 0, 0, 4, 11), "moonstone_bricks")
    # the ice store: a ramp down to a cold round room
    x, z = -26, -10; r = np.sqrt((c.x - x) ** 2.0 + (c.z - z) ** 2.0)
    c.put((r < 12) & (c.y > -19) & (c.y < -5), {"rime_rock": 2, "clear_ice": 1, "moon_basalt": 3}); c.put((r < 10) & (c.y > -17) & (c.y < -8), "air"); c.put((r < 10) & (r > 7) & (c.y == -16) & (n > .4), "blue_ice"); c.put((r < 10) & (r > 8) & (c.y > -17) & (c.y < -10 - (r < 9) * 2) & (n > .5), "clear_ice"); c.put((r < 4) & (c.y == -17), "azure_lamp"); c.put((r < 1.5) & (c.y > -17) & (c.y < -8), "old_steel")
    for i in range(18):
        zz = 24 - i - 0; c.put(c.box(x - 1, x + 1, -i + 0, -i + 4, zz, zz), "air"); c.put(c.box(x - 2, x + 2, -i - 1, -i - 1, zz, zz), "metal_panel"); c.put((c.box(x - 2, x - 2, -i, -i + 4, zz, zz) | c.box(x + 2, x + 2, -i, -i + 4, zz, zz)), "hull_panel" if i % 5 else "lamp")
    c.put(c.box(x - 1, x + 1, -16, -13, -2, 7), "air"); c.put(c.box(x - 1, x + 1, -17, -17, -2, 7), "metal_panel")
    # tanks, a small pad and somebody's bench facing the light
    for i, (tx, tz, tr) in enumerate([(26, -16, 5), (33, -5, 4), (20, -28, 4)]):
        v = c.at(tx, 0, tz, tr + 2, 16, tr + 2); k = np.sqrt(v.x ** 2 + np.maximum(0, np.abs(v.y - 6) - 3) ** 2.0 + v.z ** 2.0); v.put((k <= tr) & (v.y >= 1), "hull_panel"); v.put((k <= tr + .2) & (k > tr - 1) & (np.abs(v.y - 6) < 1), "blue_wool" if i == 1 else "orange_trim"); v.put((np.abs(np.abs(v.x) - 2) < .6) & (np.abs(np.abs(v.z) - 2) < .6) & (v.y >= 0) & (v.y < 3), "old_steel")
    c.line((26, 3, -16), (12, 3, -5), "copper_block", .7); c.line((-18, 1, -8), (-12, 2, -4), "copper_block", .7)
    pad(c.at(26, 0, 26, 12, 4, 12), 11); c.put(c.box(-6, -4, 1, 1, 27, 27), "oak_planks")
    return c
