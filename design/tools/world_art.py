"""Pictures of the keepsakes of forgotten peoples, see relics.py. Used by make_items.py --part world."""
import numpy as np

def items(M):
    N = M.N
    def disc(m, cx, cy, z0, r, deep, c, t=0.0, hole=0.0):   # a round plate that faces the viewer
        for x in range(N):
            for y in range(N):
                d = np.hypot(x + .5 - cx, y + .5 - cy)
                if hole <= d < r:
                    for z in range(z0, z0 + deep): m.cell(x, y, z, c, t + (0.6 if y + .5 - cy > r * 0.45 else (-0.6 if y + .5 - cy < -r * 0.45 else 0)))
    def rod(m, x0, y0, x1, y1, z, c, w=2, t=0.0):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1): m.box(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), z, w, w, 2, c, t, 0)
    def tower(m, rows, c):   # round things that stand up: (from, how many, radius, colour or None)
        for y0, h, r, col in rows:
            for x in range(N):
                for z in range(N):
                    if np.hypot(x + .5 - 8, z + .5 - 8) < r:
                        for y in range(y0, y0 + h): m.cell(x, y, z, col or c, (0.8 if x < 8 - r * 0.4 else 0) - (0.7 if x > 7 + r * 0.45 else 0))
    I = M.ITEMS
    def keystone(m, c):
        for j in range(11): m.box(2 + (10 - j) // 4, 13 - j if j else 13, 5, 12 - 2 * ((10 - j) // 4) if j < 11 else 6, 1, 6, c, 0.3 - j * 0.05, 0)
        m.ball(8, 7, 11, 1.7, 2.3, 0.9, "#6a5a5a")
    def lamp(m, c):
        tower(m, [(1, 2, 4.2, None), (3, 6, 3.2, "#ffd27a"), (9, 1, 4.2, None), (10, 2, 2.6, None)], c); disc(m, 8, 13, 7, 2.6, 2, c, 0, 1.5)
        for x, z in ((5, 5), (10, 5), (5, 10), (10, 10)): m.box(x, 3, z, 1, 6, 1, c, 0, 0)
    def spoon(m, c):
        rod(m, 3, 2, 9, 9, 7, c); m.ball(11.5, 11.5, 8, 3.2, 3.2, 1.8, c); m.ball(11.5, 11.8, 9.2, 2.1, 2.1, 1.2, "#f2a52c"); m.box(11, 6, 8, 1, 4, 1, "#f2a52c", 0.6, 0)
    def dial(m, c):
        disc(m, 8, 8, 6, 6.6, 2, c); disc(m, 8, 8, 8, 5, 1, "#f6e6b0")
        for x, y in ((8, 12), (12, 8), (8, 3), (3, 8)): m.box(x, y, 9, 1, 1, 1, "#8a5a24", 0, 0)
        for j in range(5): m.box(8, 8 + j, 9, 1, 1, 5 - j, "#8a5a24", 0.2, 0)
    def fish(m, c):
        m.ball(7, 8, 8, 5.4, 3.4, 2, c)
        for j in range(4): m.box(11 + j, 8 - j, 7, 1, 1 + 2 * j, 2, c, -0.3 + j * 0.2, 0)
        m.box(6, 11, 7, 4, 2, 2, c, 0.5, 0); m.box(4, 9, 9, 1, 1, 2, "#f4f1da", 0, 0)
    def tally(m, c):
        m.box(4, 2, 7, 8, 12, 2, c); m.box(7, 14, 7, 2, 1, 2, "#8d8d9a")
        for y in (4, 7, 10):
            for x in (5, 7, 9): m.box(x, y, 9, 1, 2, 1, "#f2e3c4", 0, 0)
    def fork(m, c):
        m.box(7, 1, 7, 2, 6, 2, c); m.box(4, 7, 7, 8, 2, 2, c); m.box(4, 9, 7, 2, 6, 2, c, 0.2); m.box(10, 9, 7, 2, 6, 2, c, -0.1)
    def shell(m, c):
        for i in range(-6, 7):
            top = int(6 + 7 * np.sqrt(1 - (i / 7) ** 2)); lo = 3 + abs(i) // 2 * 1
            for y in range(lo, top): m.box(8 + i, y, 6 + abs(i) // 3, 1, 1, 4 - abs(i) // 3, c if i % 3 else "#fff4e4", 0.4 if y > top - 3 else 0, 0)
        m.box(6, 2, 7, 4, 2, 2, "#fff4e4")
    def bell(m, c):
        tower(m, [(2, 2, 5.6, None), (4, 4, 4.4, None), (8, 3, 3.4, None), (11, 1, 2.0, None), (1, 1, 1.6, "#5a4a3a")], c); disc(m, 8, 13, 7, 2.2, 2, c, 0, 1.0)
    def medal(m, c):
        m.box(5, 9, 7, 2, 6, 2, "#c8444a"); m.box(9, 9, 7, 2, 6, 2, "#3f6cae"); disc(m, 8, 6, 6, 4.8, 3, c)
        m.box(6, 5, 9, 4, 3, 1, "#7a5418", 0, 0); m.box(6, 8, 9, 1, 1, 1, "#7a5418", 0, 0); m.box(9, 8, 9, 1, 1, 1, "#7a5418", 0, 0)   # a cat
    def shovel(m, c):
        m.box(7, 8, 7, 2, 7, 2, "#8a5f36"); m.box(4, 3, 7, 5, 6, 2, c); m.box(5, 1, 7, 4, 2, 2, c, -0.4); m.box(9, 5, 7, 1, 3, 2, c, -0.6); m.box(5, 14, 7, 6, 1, 2, "#8a5f36", 0.4)
    def clock(m, c):
        disc(m, 8, 8, 5, 6.6, 4, c); disc(m, 8, 8, 9, 5.2, 1, "#f7f2e2"); m.box(8, 8, 10, 1, 4, 1, "#3a3a4a", 0, 0); m.box(8, 8, 10, 3, 1, 1, "#c8444a", 0, 0); m.box(4, 1, 5, 2, 2, 4, c); m.box(10, 1, 5, 2, 2, 4, c)
    def seed(m, c):
        m.ball(8, 6.5, 8, 4, 5, 4, c); m.ball(8, 6.5, 10.6, 2, 2.6, 1.6, "#eafff4"); m.box(7, 11, 7, 2, 3, 2, "#3f7a4a"); m.box(9, 13, 7, 3, 1, 2, "#4f9a5a")
    def chime(m, c):
        m.box(2, 13, 7, 12, 2, 2, "#8a5f36")
        for i, h in enumerate((9, 7, 10, 5)): m.box(3 + i * 3, 12 - h, 7, 2, h, 2, c if i != 1 else "#58a892", 0.2 - i * 0.1)
    def leaf(m, c):
        for i in range(11):
            w = [1, 3, 5, 6, 7, 7, 6, 5, 4, 2, 1][i]; m.box(8 - w // 2 - w % 2 + 1 - 1, 3 + i, 7, w + 1, 1, 2, c, 0.3 if i > 6 else 0, 0)
        m.box(8, 1, 7, 1, 13, 3, "#8a4a1c", 0, 0)
        for y in (6, 8, 10): m.box(5, y, 9, 2, 1, 1, "#8a4a1c", 0, 0); m.box(10, y, 9, 2, 1, 1, "#8a4a1c", 0, 0)
    def book(m, c):
        m.box(3, 2, 5, 10, 12, 5, c); m.box(4, 3, 4, 10, 10, 5, "#f2ead6", 0, 0); m.box(3, 2, 9, 10, 12, 1, c, 0.2); m.box(6, 6, 10, 4, 4, 1, "#e8c04a", 0, 0); m.box(10, 0, 7, 2, 3, 1, "#c8444a", 0, 0)
    def lens(m, c):
        disc(m, 8, 9, 6, 5.8, 3, "#c89a4a", 0, 4.4); disc(m, 8, 9, 7, 4.5, 1, c, 0.3); m.box(6, 10, 8, 2, 2, 1, "#ffffff", 0, 0); m.box(7, 1, 6, 2, 3, 3, "#c89a4a")
    def comb(m, c):
        m.box(2, 10, 7, 12, 4, 2, c)
        for x in range(2, 14, 2): m.box(x, 3, 7, 1, 7, 2, c, -0.1, 0)
        m.ball(12, 4.5, 8, 2.4, 1.8, 1.8, "#ffffff")
    def nail(m, c):
        m.box(4, 13, 5, 8, 2, 6, c, 0.4); m.box(7, 4, 7, 2, 9, 2, c); m.box(7, 1, 7, 1, 3, 1, c, -0.4, 0); m.box(7, 10, 9, 1, 2, 1, "#ffffff", 0, 0)
    def jar(m, c):
        tower(m, [(1, 9, 4.6, None), (10, 1, 3.8, "#e8f4f0"), (11, 3, 4.2, "#c8743a")], c); m.box(5, 4, 12, 6, 4, 1, "#f7f2e2", 0, 0); m.box(7, 5, 13, 2, 2, 1, "#f2a52c", 0, 0)
    def chart(m, c):
        m.box(2, 3, 7, 12, 10, 2, c); m.box(1, 2, 6, 2, 12, 4, "#c8a878"); m.box(13, 2, 6, 2, 12, 4, "#c8a878")
        for x, y in ((4, 5), (6, 6), (7, 8), (9, 9)): m.box(x, y, 9, 1, 1, 1, "#7a5a3a", 0, 0)
        m.box(10, 9, 9, 3, 1, 1, "#c8303a", 0, 0); m.box(11, 8, 9, 1, 3, 1, "#c8303a", 0, 0)
    def star(m, c):
        for y in range(N):
            for x in range(N):
                dx, dy = x + .5 - 8, y + .5 - 7.5; a = np.arctan2(dx, dy); r = np.hypot(dx, dy); q = abs(((a / (2 * np.pi) * 5) + 0.5) % 1 - 0.5) * 2
                if r < 7.4 - 4.0 * q: m.box(x, y, 7, 1, 1, 2, c, 0.5 if (a / (2 * np.pi) * 5) % 1 < 0.5 else -0.3, 0)
    def ear(m, c):
        tower(m, [(1, 2, 3.4, "#7a5a3a"), (3, 4, 1.5, None)], c)
        for i in range(7): disc(m, 8 + 0 * i, 10, 5 + i, 1.4 + i * 0.6, 1, c, -0.5 + i * 0.15, 0 if i < 3 else 0.4 + i * 0.5)
    def page(m, c):
        m.box(3, 1, 7, 10, 14, 1, c, 0, 0); m.cut(11, 13, 7, 2, 2, 1)
        for y in (3, 5, 7, 9): m.box(5, y, 8, 6 if y != 3 else 3, 1, 1, "#8a94a8", 0, 0)
        m.box(5, 11, 8, 2, 2, 1, "#e07a2c", 0, 0)
    def tin(m, c):
        tower(m, [(2, 11, 4.6, None), (13, 1, 5.0, "#c4c8d0"), (1, 1, 5.0, "#c4c8d0")], c); m.box(5, 5, 12, 6, 5, 1, "#f7f2e2", 0, 0); m.box(6, 6, 13, 4, 2, 1, "#c8444a", 0, 0); m.box(7, 8, 13, 2, 1, 1, "#c4c8d0", 0, 0)
    def tile(m, c):
        m.box(2, 2, 6, 12, 12, 3, c); m.box(3, 3, 9, 10, 10, 1, "#f0dcc0", 0, 0)
        for x, y in ((5, 8), (6, 9), (9, 9), (10, 8), (5, 7), (6, 6), (7, 5), (8, 5), (9, 6), (10, 7), (7, 8), (8, 8), (6, 7), (7, 7), (8, 7), (9, 7), (7, 6), (8, 6), (6, 8), (9, 8)): m.box(x, y, 10, 1, 1, 1, "#c8444a", 0, 0)
    def bar(m, c): m.box(2, 3, 4, 12, 5, 8, c); m.box(3, 8, 5, 10, 1, 6, c, 0.7); m.box(5, 4, 12, 6, 3, 1, "#8a5a14", 0, 0)
    for k, f in dict(keystone=keystone, pocket_lamp=lamp, honey_spoon=spoon, noon_dial=dial, jade_fish=fish, tally_board=tally, tuning_fork=fork, sorted_shell=shell, ship_bell=bell, cat_medal=medal, golden_apology=bar,
                     half_shovel=shovel, summer_clock=clock, lantern_seed=seed, flat_chime=chime, leaf_law=leaf, lent_book=book, small_lens=lens, cloud_comb=comb, perfect_nail=nail, summer_jar=jar, honest_map=chart,
                     paper_star=star, brass_ear=ear, page_nine=page, soup_tin=tin, wedding_tile=tile, quiet_bell=bell).items(): I[k] = f
