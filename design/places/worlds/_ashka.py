"""Ashka, the Black Works: the Namers' smiths, who came for tungsten and heat and stopped writing home.
Everything leans inward and stands on something: thick sloped walls of ash brick, black iron, copper roofs gone green,
chimneys like fingers, and orange light from below. Windows are slits, because there is nothing out there to see but fire."""
import numpy as np
from worlds._draw import Canvas

WALL = {"ash_rock_bricks": 6, "ash_rock": 2}
IRON = {"black_iron": 6, "rusty_steel": 2}


def leaning(v, w, d, h, slope=.18, wall=WALL, thick=2, y0=1):
    """A hollow block whose walls lean in. Returns the mask of the inside."""
    k = (v.y - y0) * slope
    out = (np.abs(v.x) <= w - k) & (np.abs(v.z) <= d - k) & (v.y >= y0) & (v.y <= y0 + h)
    ins = (np.abs(v.x) <= w - k - thick) & (np.abs(v.z) <= d - k - thick) & (v.y >= y0) & (v.y < y0 + h)
    v.put(out, wall)
    v.put(ins, "air")
    # iron ribs
    v.put(out & ~ins & ((np.abs(v.x) % 7 == 0) | (np.abs(np.abs(v.x) - (w - k)) < 1) & (np.abs(np.abs(v.z) - (d - k)) < 1)) & (v.y > y0), "black_iron")
    return ins


def chimney(v, r, h, seed=0, lip=True):
    R = v.r()
    t = r * (1 - .42 * np.clip(v.y / h, 0, 1))
    v.put((R <= t) & (v.y >= 0) & (v.y <= h), {"ash_rock_bricks": 5, "ash_rock": 2}); v.put((R <= t - 1.3) & (v.y >= 1) & (v.y <= h), "air")
    v.put((R <= t + .5) & (R > t - 1.3) & ((v.y + seed) % 9 == 0) & (v.y > 2) & (v.y <= h), "black_iron")
    if lip:
        v.put((R <= t + 1.1) & (R > t - 1.3) & (v.y >= h - 1) & (v.y <= h), "green_copper")
    v.put((R <= t - 1.3) & (v.y == max(1, h - 9)), "magma_rock")


def gable(v, w, d, y, m="green_copper", over=1, rise=1.0):
    """A pitched roof along x."""
    for i in range(int((d + over) * rise) + 2):
        z = d + over - i / rise
        if z < 0:
            break
        v.put(v.box(-w - over, w + over, y + i, y + i, -99, 99) & (np.abs(v.z) <= z) & (np.abs(v.z) > z - 2), m)
        v.put(v.box(-w, w, y + i, y + i, -99, 99) & (np.abs(v.z) <= z - 1) & (np.abs(v.x) == w), WALL, only="empty")


def cottage(v, w, d, h, seed=0, lit=.7):
    ins = leaning(v, w, d, h, .12, thick=1)
    v.put(v.box(-w, w, 0, 0, -d, d), "ash_rock")
    gable(v, w - 1, d - 1, h + 1, "green_copper" if seed % 3 else "copper_block", rise=1 + (seed % 2) * .3)
    for x in range(-w + 2, w - 1, 3):
        if x != 0:
            v.put(v.box(x, x, 3, 4, -99, 99) & (np.abs(v.z) >= d - 1), "office_window_lit" if (x * 3 + seed) % 10 < lit * 10 else "air", only="built")
    v.put(v.box(0, 0, 1, 2, d - 1, d + 1), "air"); v.one(0, 3, d, "black_iron"); v.one(0, h, 0, "lantern")
    v.put(v.box(w - 2, w - 1, 1, h + d + 3 + seed % 3, -d + 1, -d + 2), "ash_rock_bricks"); v.put(v.box(w - 2, w - 1, h + d + 4 + seed % 3, h + d + 4 + seed % 3, -d + 1, -d + 2), "magma_rock")
    v.one(-w + 2, 1, -d + 2, "bed")


def chain_post(v, x, z, h=6):
    v.put(v.box(x, x, 1, h, z, z), "black_iron"); v.one(x + 1, h, z, "black_iron"); v.one(x + 1, h - 1, z, "lantern")


def the_foundry():
    c = Canvas(86, 66, 62, down=12)
    n = c.noise(6, 1)
    # paved yard, and the river of slag that runs through it
    c.put((np.abs(c.x) < 66 + n * 8) & (np.abs(c.z) < 44 + n * 6) & (c.y == 0), {"ash_rock": 4, "polished_basalt": 3, "ash": 2})
    river = 6 * np.sin(c.x / 17.0) + 27
    cut = np.abs(c.z - river) < 4.6 + np.clip(c.y + 3, 0, 3)
    c.put(cut & (c.y <= 0) & (c.y > -4), "air"); c.put(cut & (c.y <= -4) & (c.y > -7), "magma_rock")
    c.put((np.abs(c.z - river) < 9.4) & ~cut & (c.y >= 0) & (c.y <= 1) & (np.abs(c.x) < 74), "polished_basalt")
    # the furnace hall
    v = c.at(0, 0, -14, 34, 64, 24)
    ins = leaning(v, 28, 17, 22, .22)
    v.put(ins & (v.y == 1), "polished_basalt")
    top = v.at(0, 23, 0, 24, 14, 14)
    leaning(top, 15, 6, 8, .1, IRON, 1, 0); top.put((np.abs(top.z) >= 5) & (top.y >= 2) & (top.y <= 5) & (np.abs(top.x) < 13) & (top.x % 4 != 0), "office_window_lit", only="built"); gable(top, 14, 5, 9, "green_copper", 1, .6)
    face = (np.abs(np.abs(v.z) - (17 - (v.y - 1) * .22)) < 2.4)
    for x in (-21, -14, 14, 21):
        arch = (np.abs(v.x - x) <= 2) & (v.y >= 4) & (v.y <= 14) & ((v.y < 13) | (np.abs(v.x - x) < 2))
        v.put(arch & face, "office_window_lit", only="built"); v.put(arch & face & ((v.y == 8) | (v.x == x)), "black_iron", only="built")
    # the mouth: a round furnace door with the fire behind it
    q = np.sqrt(v.x ** 2.0 + (v.y - 7) ** 2.0)
    v.put((q <= 8.5) & (v.z > 10) & (v.z < 18) & (v.y > 0), IRON); v.put((q <= 6.6) & (v.z > 9) & (v.z <= 18) & (v.y > 0), "air"); v.put((q <= 7.6) & (q > 6.4) & (v.z >= 16) & (v.z < 18) & (v.y > 0), "copper_block")
    v.put((np.abs(v.x) <= 2) & (v.z > -8) & (v.z <= 18) & (v.y <= 1) & (v.y > -2), "magma_rock"); v.put((np.abs(v.x) == 3) & (v.z > -8) & (v.z <= 18) & (v.y <= 1) & (v.y >= 0), "black_iron")
    c.put((np.abs(c.x) <= 2) & (c.z > 3) & (c.z < 24) & (c.y == 0), "magma_rock"); c.put((np.abs(c.x) == 3) & (c.z > 3) & (c.z < 22) & (c.y <= 1) & (c.y >= 0), "black_iron")
    f = v.at(0, 1, -7, 8, 22, 7); R = f.r()
    f.put((R <= 6 - np.abs(f.y - 7) * .28) & (f.y >= 0) & (f.y <= 17), IRON); f.put((R <= 4) & (f.y >= 1) & (f.y <= 6), "magma_rock"); f.put((R <= 6.4) & ((f.y == 4) | (f.y == 11)), "copper_block", only="built"); f.put((np.abs(f.x) <= 2) & (f.z > 0) & (f.y >= 1) & (f.y <= 4), "magma_rock", only="built")
    v.put(v.box(-20, 20, 14, 14, -4, -3) | v.box(-20, 20, 14, 14, 6, 6), "metal_grate"); v.put(v.box(-20, 20, 19, 19, 0, 0) & (v.x % 8 == 0), "lantern", only=["air"])
    for x in (-18, -10, 10, 18):
        v.put(v.box(x, x + 1, 1, 14, 6, 6), "black_iron")
    v.put(v.box(-19, -15, 1, 2, -9, -6), "tungsten_ore"); v.put(v.box(14, 18, 1, 1, 8, 9), "iron_block"); v.one(16, 2, 8, "iron_block"); v.one(12, 1, -4, "furnace"); v.one(13, 1, -4, "furnace"); v.one(14, 1, -4, "crafting_table")
    # chimneys, no two alike
    for i, (x, z, r, h) in enumerate([(-36, -26, 7, 58), (-22, -36, 5.5, 43), (24, -37, 6.5, 52), (38, -22, 5, 36), (8, -38, 4, 30)]):
        chimney(c.at(x, 0, z, 9, h + 1, 9), r, h, i * 2)
    c.line((-34, 20, -24), (-24, 16, -18), IRON, 1.6); c.line((24, 24, -34), (18, 17, -26), IRON, 1.6); c.line((36, 16, -22), (26, 11, -18), "green_copper", 1.4); c.line((-22, 30, -34), (-36, 34, -27), IRON, 1.2)
    # casting yard with a crane that still holds its ladle
    v = c.at(38, 0, 8, 22, 26, 14)
    for i in range(5):
        x = -14 + i * 6
        v.put(v.box(x, x + 3, 0, 1, -6, 5), "black_iron"); v.put(v.box(x + 1, x + 2, 1, 1, -5, 4), "magma_rock" if i < 2 else ("iron_block" if i == 3 else "air"))
    for x in (-17, 17):
        for z in (-8, 8):
            v.put(v.box(x - 1, x, 1, 16, z, z), "rusty_steel")
        v.put(v.box(x - 1, x, 16, 17, -9, 9), "black_iron"); v.line((x, 6, -8), (x, 15, 8), "black_iron", .5)
    v.put(v.box(-18, 18, 17, 18, -2, 0), "copper_block"); v.put(v.box(-18, 18, 18, 18, -1, -1), "black_iron"); v.put(v.box(-7, -3, 19, 20, -3, 1), "black_iron"); v.put(v.box(-5, -5, 12, 17, -1, -1), "black_iron")
    l = v.at(-5, 8, -1, 4, 5, 4); l.put((l.r() <= 3.2 - (4 - l.y) * .2) & (l.y >= 0) & (l.y <= 4), "black_iron"); l.put((l.r() <= 2) & (l.y >= 1) & (l.y <= 4), "magma_rock")
    # bridges over the slag, each a different age
    for x, w, m in ((-30, 3, "polished_basalt"), (4, 5, "ash_rock_bricks"), (52, 2, "metal_grate")):
        zc = 6 * np.sin(x / 17.0) + 27
        arch = np.round(3 - ((c.z - zc) / 9.0) ** 2 * 3)
        c.put((np.abs(c.x - x) <= w) & (np.abs(c.z - zc) <= 9) & (c.y <= arch) & (c.y > arch - 2) & (c.y >= 0), m)
        c.put((np.abs(np.abs(c.x - x) - w) < 1) & (np.abs(c.z - zc) <= 9) & (c.y == arch + 1) & (np.round(c.z) % 2 == 0), "black_iron")
    # homes across the river, stacked against each other for warmth being the joke of the place
    for i, (x, z, w, d, h, t) in enumerate([(-50, 40, 6, 5, 6, 2), (-37, 45, 5, 5, 9, 2), (-21, 43, 7, 5, 5, 2), (-6, 48, 5, 5, 8, 2), (24, 46, 7, 6, 7, 2), (39, 43, 5, 5, 5, 2), (56, 45, 6, 5, 8, 2), (-60, 8, 5, 6, 7, 1), (-58, -8, 6, 5, 5, 1)]):
        cottage(c.at(x, 0, z, 9, 26, 9, turn=t), w, d, h, i, [.8, .3, 1, .6, .7, .2, .9, .5, .7][i])
    # slag heaps and iron waiting for a ship that never came
    for x, z, r, h in [(62, -24, 13, 9), (70, -6, 9, 6), (-66, -34, 11, 8)]:
        q = np.sqrt((c.x - x) ** 2.0 + (c.z - z) ** 2.0) + (n - .5) * 5
        c.put((c.y <= h * (1 - q / r)) & (c.y >= 0) & (q < r), {"ash": 5, "ash_rock": 3, "tungsten_ore": .5}, only="empty")
    for x, z in [(-44, 20), (-14, 14), (14, 14), (-20, 38), (10, 39), (46, 38), (62, 16), (-52, -18), (66, 38)]:
        chain_post(c, x, z)
    return c


def dome_kiln():
    """Here the shells of Oruna's domes were fired. The last one is still in the kiln, half done."""
    c = Canvas(66, 60, 66, down=26)
    R, n = c.r(), c.noise(6, 4)
    a = np.arctan2(c.z, c.x)
    # the bowl: ring terraces down to the fire
    bowl = 44 + np.floor(c.y / 5.0) * 5.5
    c.put((R < bowl) & (c.y <= 0) & (c.y > -21), "air")
    c.put((R < bowl + 2.2) & (R >= bowl) & (c.y <= 0) & (c.y > -21), {"violet_bricks": 4, "violet_stone": 1, "ash_rock": 2}); c.put((R < 46) & (c.y % 5 == 0) & (c.y <= 0) & (c.y > -21) & (R >= bowl - 5.6) & (R < bowl), "air")
    c.put((R < 46) & (c.y <= -21) & (c.y > -24), "magma_rock")
    c.put((np.abs(R - 45) < 1.3) & (c.y >= 0) & (c.y <= 1), "violet_polished")
    # eight curved arms rise out of the fire and hold the shell
    for i in range(8):
        t = i * np.pi / 4 + .2
        ca, sa = np.cos(t), np.sin(t)
        u, w = c.x * ca + c.z * sa, -c.x * sa + c.z * ca
        h = 40 if i not in (2, 6) else (17 if i == 2 else 25)
        curve = 20 + 13 * np.sin(np.clip((c.y + 21) / 45.0, 0, 1.1) * np.pi)
        c.put((np.abs(u - curve) < 2.6 - (c.y + 21) * .02) & (np.abs(w) < 2.4 - (c.y + 21) * .02) & (c.y > -22) & (c.y < h - 14), {"violet_bricks": 4, "violet_stone": 2})
        c.put((np.abs(u - curve) < 3) & (np.abs(w) < 2.8) & (c.y > -22) & (c.y < h - 14) & ((c.y + i) % 8 == 0), "crimson_polished", only="built")
    c.put((R > 31.6) & (R < 35) & (c.y > -10) & (c.y <= -5), "air"); c.put((R > 31.6) & (R < 36.5) & (c.y == -10), "violet_bricks", only="empty")
    # the shell, thin as it was, open on one side, still glowing low down
    d = np.sqrt(R ** 2 + ((c.y - 14) * 1.0) ** 2)
    ragged = c.y < 14 + 27 - 16 * (np.sin(a * 2 + .7) + 1) * .5 - (n - .5) * 9 - np.where(np.abs(a - 1.9) < .75, 26 * (1 - np.abs(a - 1.9) / .75), 0)
    shell = (d <= 27.5) & (d > 25) & (c.y > -8) & ragged
    c.put(shell, {"dome_shell": 4, "crimson_bricks": 3}); c.put(shell & (np.abs(((a * 6 / np.pi) % 2) - 1) * R < 1.3), "crimson_polished")
    c.put(shell & (c.y < -4 + (n - .5) * 5), "magma_rock"); c.put(shell & (n > .66) & (c.y < 6) & (c.rand(2) > .5), "magma_rock")
    # pieces waiting on the rim: curved plates like fallen petals
    for x, z, t, r in [(52, 14, .3, 7), (50, 27, 1.1, 6), (-54, 10, 2.8, 8), (-44, -36, 3.9, 6), (12, -55, 4.8, 7)]:
        v = c.at(x, 1, z, 10, 12, 10)
        e = np.sqrt(v.x ** 2.0 + (v.y + 1) ** 2.0 + v.z ** 2.0); u = v.x * np.cos(t) + v.z * np.sin(t)
        v.put((e <= r) & (e > r - 1.7) & (u > -r * .15) & (v.y >= -1), {"dome_shell": 3, "crimson_bricks": 2}); v.put((e <= r) & (e > r - 1.7) & (np.abs(u + r * .1) < 1), "crimson_polished", only="built")
    # way down: a path that spirals along the terraces
    for i in range(240):
        t = -1.2 + i * .0175; y = -int(i / 11.5); rr = 41 - i * .088
        x, z = rr * np.cos(t), rr * np.sin(t)
        c.put((np.abs(c.x - x) < 2) & (np.abs(c.z - z) < 2) & (c.y > y) & (c.y < y + 5), "air", only=["violet_bricks", "violet_stone", "ash_rock"]); c.put((np.abs(c.x - x) < 2) & (np.abs(c.z - z) < 2) & (c.y == y), "violet_polished")
    # tall markers with fire in their heads
    for i in range(5):
        t = i * 1.257 + .6; x, z = int(round(55 * np.cos(t))), int(round(55 * np.sin(t))); v = c.at(x, 0, z, 4, 24, 4); h = [17, 14, 6, 19, 15][i]; q = v.r()
        v.put((q <= 2.7 - v.y * .06) & (v.y >= 0) & (v.y <= h), {"violet_bricks": 3, "violet_stone": 1})
        if h > 8:
            v.put(q ** 2 + (v.y - h - 1) ** 2.0 <= 6.5, "crimson_polished"); v.put(q ** 2 + (v.y - h - 1) ** 2.0 <= 3.2, "magma_rock"); v.put((np.abs(v.x) < 1) & (np.abs(v.y - h - 1) <= 1) | (np.abs(v.z) < 1) & (np.abs(v.y - h - 1) <= 1), "magma_rock", only="built")
    return c


def deepcore():
    """They drilled until the drill came up wet with light. Then they pulled the ladders up."""
    c = Canvas(46, 84, 46, down=56)
    R, n = c.r(), c.noise(5, 2)
    c.put((R < 11 + (n - .5) * 2.5 + np.maximum(0, c.y + 9) * .9) & (c.y <= 0) & (c.y > -50), "air")
    c.put((R < 15) & (c.y <= -50) & (c.y > -54), "magma_rock"); c.put((R < 15 + (n - .5) * 5) & (c.y > -50) & (c.y < -38), "air", only=["ash_rock"])
    # the way down: a stair of grating wound round the shaft wall, with a digging bay at every turn
    a = np.arctan2(c.z, c.x) / (2 * np.pi)
    lap = 31
    for k in range(4):
        y = np.floor(-6 - lap * ((a % 1.0) + k))
        ring = (R < 12.6) & (R > 7.6) & (y > -50)
        c.put(ring & (c.y > y) & (c.y < y + 5), "air")
    for k in range(4):
        y = np.floor(-6 - lap * ((a % 1.0) + k))
        ring = (R < 12.6) & (R > 7.6) & (y > -50)
        c.put(ring & (c.y == y), "metal_grate"); c.put(ring & (R < 8.5) & (c.y == y + 1) & (n > .35), "black_iron"); c.put(ring & (R > 11.7) & (c.y == y - 1), "black_iron")
    for i in range(6):
        t = (.12 + i * .23) * 2 * np.pi; y = int(np.floor(-6 - lap * (.12 + i * .23))); u, w = c.x * np.cos(t) + c.z * np.sin(t), -c.x * np.sin(t) + c.z * np.cos(t)
        if i % 2 == 0:
            c.put((u > 10) & (u < 21) & (np.abs(w) < 2.4) & (c.y > y) & (c.y < y + 5), "air"); c.put((u > 12.4) & (u < 21) & (np.abs(w) < 2.4) & (c.y == y), "magma_rock"); c.put((u > 20) & (u < 22.5) & (np.abs(w) < 2.4) & (c.y > y) & (c.y < y + 5), {"tungsten_ore": 3, "ash_rock": 2})
        c.one(int(round(13 * np.cos(t + .3))), y + 2, int(round(13 * np.sin(t + .3))), "lantern")
    # what the drill came up wet with
    c.put((R < 13) & (c.y == -50) & (n > .42), "lumite_lamp"); c.put((R < 14) & (R > 3) & (c.y > -50) & (c.y < -46) & (c.rand2(6) > .93) & (c.y < -49 + c.rand2(7) * 4), "lumite_crystal", only=["air"])
    # deck on four leaning legs
    for sx in (-1, 1):
        for sz in (-1, 1):
            for dx in (0, 2):
                c.line((sx * (30 + dx), 0, sz * (30 + dx)), (sx * 15, 13, sz * 15), IRON, 1.5)
            c.put(c.box(sx * 31 - 3, sx * 31 + 3, -1, 1, sz * 31 - 3, sz * 31 + 3), WALL)
        c.line((sx * 30, 1, -30), (sx * 16, 12, 14), "black_iron", .6); c.line((sx * 30, 1, 30), (sx * 16, 12, -14), "black_iron", .6)
    sq = np.maximum(np.abs(c.x), np.abs(c.z))
    c.put((sq <= 19) & (np.abs(c.x) + np.abs(c.z) <= 31) & (c.y >= 13) & (c.y <= 14), "black_iron"); c.put((sq <= 18) & (np.abs(c.x) + np.abs(c.z) <= 30) & (c.y == 14), "metal_grate"); c.put((R < 6) & (c.y >= 13) & (c.y <= 14), "air")
    c.put((np.abs(sq - 19) < 1) & (np.abs(c.x) + np.abs(c.z) <= 31) & (c.y == 15) & ((c.x + c.z) % 2 == 0), "copper_block")
    # the tower
    top = 74
    for y in range(15, top):
        k = 8.5 - (y - 15) * .1
        f = c.at(0, y, 0, 10, 0, 10); fs = np.maximum(np.abs(f.x), np.abs(f.z))
        e = (np.abs(np.abs(f.x) - k) < .8) & (np.abs(np.abs(f.z) - k) < .8); f.put(e, IRON)
        m = (y - 15) % 12; s = -k + m / 11 * 2 * k
        for sgn in (-1, 1):
            f.put((np.abs(f.x - s * sgn) < .7) & (np.abs(np.abs(f.z) - k) < .7), "black_iron"); f.put((np.abs(f.z - s * sgn) < .7) & (np.abs(np.abs(f.x) - k) < .7), "black_iron")
        if m == 0:
            f.put((fs <= k + .5) & (fs > k - 1), "green_copper")
    c.put((sq <= 4) & (c.y >= top) & (c.y <= top + 2), "copper_block"); c.put((sq <= 2) & (c.y >= top + 3) & (c.y <= top + 5), "black_iron"); c.one(0, top + 6, 0, "magma_rock")
    # the string and the drill
    c.put((R < 1.2) & (c.y < top) & (c.y > -40), {"iron_block": 5, "rusty_steel": 2}); c.put((R < 3) & (c.y > 30) & (c.y < 38), "copper_block"); c.put((R < 3.6) & ((c.y == 30) | (c.y == 38)), "black_iron")
    c.put((R < 4.5 - np.abs(c.y + 40) * .5) & (np.abs(c.y + 40) < 7), "black_iron"); c.put((R < 4.8 - np.abs(c.y + 40) * .5) & (np.abs(c.y + 40) < 7) & ((c.y + np.round(np.arctan2(c.z, c.x) * 2)) % 3 == 0), "copper_block")
    # cabins on the deck and hanging under it
    v = c.at(-14, 14, 4, 6, 14, 9); ins = leaning(v, 4, 7, 5, .1, IRON, 1); v.put((v.y >= 3) & (v.y <= 4) & (np.abs(v.x) >= 3) & (v.z % 3 != 0), "office_window_lit", only="built"); v.put(v.box(-5, 5, 7, 7, -8, 8), "green_copper"); v.put(v.box(3, 5, 1, 2, 0, 0), "air"); v.one(0, 5, 0, "lantern"); v.one(-2, 1, -5, "bed"); v.one(-2, 1, 4, "crafting_table")
    v = c.at(11, 3, -11, 7, 13, 7); v.shell(-5, 5, 0, 9, -5, 5, IRON, roof="black_iron"); v.put(v.box(-5, 5, 0, 0, -5, 5), "black_iron"); v.put(v.box(-5, 5, 3, 5, -5, 5) & (v.x % 4 != 0) & (v.z % 4 != 0), "office_window_lit", only="built"); v.one(0, 8, 0, "lantern")
    for i, (x, z) in enumerate([(4, 0), (4, -1), (4, -2), (4, -3), (4, -4), (3, -4), (2, -4), (1, -4), (0, -4), (-1, -4), (-2, -4)]):  # steps down from the deck
        v.put(v.box(x, x, 12 - i, 12, z, z), "air"); v.put(v.box(x, x, 11 - i, 11 - i, z, z), "metal_grate")
    v = c.at(12, 14, 12, 6, 18, 6); q = v.r(); v.put((q <= 4) & (v.y >= 1) & (v.y <= 11), "green_copper"); v.put((q <= 4.4) & (v.y % 4 == 0) & (v.y > 0) & (v.y < 12), "black_iron"); v.put((q <= 2.5) & (v.y == 12), "copper_block"); c.line((12, 24, 12), (3, 32, 3), "green_copper", .9)
    # stairs down to the ground
    for i in range(14):
        c.put(c.box(-2, 1, 13 - i, 13 - i, 20 + i, 20 + i), "metal_grate"); c.put((c.box(-3, -3, 14 - i, 14 - i, 20 + i, 20 + i) | c.box(2, 2, 14 - i, 14 - i, 20 + i, 20 + i)) & (c.z % 2 == 0), "black_iron")
    c.put(c.box(-2, 1, 1, 16, 33, 33), "air"); c.put(c.box(-3, -3, 1, 4, 34, 34) | c.box(2, 2, 1, 4, 34, 34), "black_iron"); c.one(-3, 5, 34, "lantern"); c.one(2, 5, 34, "lantern")
    # drill mud, spilled and set hard
    q = np.sqrt((c.x + 32) ** 2.0 + (c.z - 4) ** 2.0) + (n - .5) * 6; c.put((q < 10) & (c.y <= 5 * (1 - q / 10)) & (c.y >= 0), {"ash_rock": 3, "obsidian": 2, "ash": 2}, only="empty")
    for i in range(6):
        v = c.at(30 + (i % 3) * 3, 1 + (i // 3) * 3 - 0, 0, 2, 3, 9); q = np.sqrt(v.x ** 2.0 + (v.y - 1) ** 2.0); v.put((q < 1.2) & (np.abs(v.z) < 8 - i % 2), "rusty_steel"); v.put((q < .5) & (np.abs(v.z) < 8 - i % 2), "black_iron")
    return c
