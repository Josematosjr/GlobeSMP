#!/usr/bin/env python3
"""Paints every block face in the official art style and packs them for the game.
Usage: make_textures.py [sheet.png]      needs design/data/blocks.json (run build_data.py first)
Writes design/maps/blocks.art (packed, with all mip levels) and, when asked, a contact sheet to look at.

Style: chunky flat patches, few colours per block, a lighter top edge and a darker lower edge, light parts a little
warmer and dark parts a little cooler. 16x16 pixels. A pixel's alpha says how much it shines by itself:
1 is not at all, 0.5 is fully, 0 is a hole. A block's average stays its colour in blocks.json, so the far land matches.
Blocks with a pattern this file does not know are left out, and the game draws those itself (tex.gd)."""
import colorsys, gzip, json, os, sys, zlib
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
N = 16
Y, X = np.mgrid[0:N, 0:N]
EDGE = np.minimum(np.minimum(X, 15 - X), np.minimum(Y, 15 - Y))


def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
def rng(*k): return np.random.default_rng(zlib.crc32("|".join(map(str, k)).encode()))


def shade(c, t):
    """Colour c at tone t: +1 is one step lighter and warmer, -1 one step darker and cooler. t may be an array."""
    c = np.asarray(c, float)
    t = np.asarray(t, float)[..., None]
    up = c + (np.array([1.0, 0.96, 0.86]) - c) * np.clip(t, 0, 4) * 0.13 + c * np.clip(t, 0, 4) * 0.05
    d = np.clip(-t, 0, 5)
    dn = c * (1 - 0.155 * d)
    dn = dn + (np.array([0.13, 0.11, 0.24]) - dn) * np.clip(d, 0, 4) * 0.05
    return np.clip(np.where(t >= 0, up, np.clip(dn, 0, 1)), 0, 1)


class Tile:
    """Tones over a base colour, then loose pixels on top."""
    def __init__(self, base, key):
        self.c = rgb(base) if isinstance(base, str) else np.asarray(base, float)
        self.t = np.zeros((N, N))
        self.over = np.full((N, N, 3), np.nan)
        self.glow = np.zeros((N, N))
        self.hole = np.zeros((N, N), bool)
        self.r = rng(key)
        self.keep = True   # keep the average colour

    def put(self, m, c, t=0.0, glow=None):
        c = rgb(c) if isinstance(c, str) else np.asarray(c, float)
        tt = np.broadcast_to(np.asarray(t, float), (N, N))
        self.over[m] = shade(c, tt)[m]
        self.hole[m] = False
        if glow is not None: self.glow[m] = np.broadcast_to(glow, (N, N))[m]

    def px(self, x, y, c, t=0.0, glow=None):
        if 0 <= x < N and 0 <= y < N:
            m = np.zeros((N, N), bool); m[int(y), int(x)] = True
            self.put(m, c, t, glow)

    def clear(self): self.hole[:] = True; self.keep = False

    def out(self):
        t = np.round(self.t * 2.5) / 2.5
        im = shade(self.c, t)
        plain = np.isnan(self.over[..., 0])
        if self.keep and plain.any():
            for _ in range(3): im = np.where(plain[..., None], np.clip(im * (self.c + 0.02) / (im[plain].mean(0) + 0.02), 0, 1), im)
        im = np.where(plain[..., None], im, np.nan_to_num(self.over))
        a = np.where(self.hole, 0.0, 1 - 0.5 * np.clip(self.glow, 0, 1))
        return np.dstack([im, a])


def cells(r, gx, gy, jitter=0.85, wide=1.0):
    """Chunky patches that tile. Returns the patch number of each pixel and the seams (first pixel of a new patch)."""
    px = ((np.arange(gx)[None, :] + 0.5 + (r.random((gy, gx)) - 0.5) * jitter) * N / gx)
    py = ((np.arange(gy)[:, None] + 0.5 + (r.random((gy, gx)) - 0.5) * jitter) * N / gy)
    best = np.full((N, N), 1e9); ids = np.zeros((N, N), int)
    for i, (cx, cy) in enumerate(zip(px.ravel(), py.ravel())):
        dx = np.abs(X + 0.5 - cx); dx = np.minimum(dx, N - dx)
        dy = np.abs(Y + 0.5 - cy); dy = np.minimum(dy, N - dy)
        d = np.maximum(dx / wide, dy) + 0.25 * (dx / wide + dy)
        ids[d < best] = i; best = np.minimum(best, d)
    seam = (ids != np.roll(ids, 1, 0)) | (ids != np.roll(ids, 1, 1))
    return ids, seam


def tones(r, n, levels): return r.permutation(np.resize(np.array(levels, float), n))


def bevel(T, k=1.0, side=True):
    T.t[0] += 0.75 * k; T.t[15] -= 0.7 * k
    if side: T.t[1:15, 0] += 0.3 * k; T.t[1:15, 15] -= 0.35 * k


def lit_seams(T, ids, seam, dark, light=0.0):
    T.t[seam] += dark
    if light: T.t[np.roll(np.roll(seam, 1, 0), 1, 1) & ~seam] += light


# ------------------------------------------------------------------ rock
def stone(T, amp=1.0, crack=0.3, gx=3, gy=4, wide=1.45):
    ids, seam = cells(T.r, gx, gy, 0.95, wide)
    T.t += tones(T.r, gx * gy, [-0.8, -0.4, 0, 0, 0.4, 0.8])[ids] * amp
    pick = T.r.random(gx * gy) < crack
    T.t[seam & pick[ids]] -= 0.8 * amp
    bevel(T, 0.8, False)

def boulder(T, amp=1.0, seam_k=-1.6):
    ids, seam = cells(T.r, 3, 4, 0.7, 1.35)
    T.t += tones(T.r, 12, [-0.6, -0.2, 0.2, 0.6])[ids] * amp
    lit_seams(T, ids, seam, seam_k, 0.6)
    bevel(T, 0.8, False)

def strata(T, amp=1.0, joints=True):
    y0 = 0
    for i, hgt in enumerate((5, 4, 4, 3)):
        band = (Y >= y0) & (Y < y0 + hgt)
        T.t[band] += (0.7, -0.3, 0.3, -0.5)[i] * amp
        ids, _ = cells(T.r, 3, 4, wide=2.2)
        T.t += np.where(band, tones(T.r, 12, [0, 0, 0.35, -0.35])[ids] * amp, 0)
        T.t[y0 + hgt - 1] -= 0.95 * amp
        if joints and i:
            x = int(T.r.integers(2, 14))
            T.t[y0:y0 + hgt - 1, x] -= 0.8 * amp
            if x < 15: T.t[y0:y0 + hgt - 1, x + 1] += 0.35 * amp
        y0 += hgt
    bevel(T, 0.7, False)

def columns(T, amp=1.0):
    """Basalt: tall narrow slabs."""
    ids, seam = cells(T.r, 5, 2, 0.8, 0.45)
    T.t += tones(T.r, 10, [-0.8, -0.3, 0.1, 0.5, 0.9])[ids] * amp
    T.t[(ids != np.roll(ids, 1, 1))] -= 0.9 * amp
    bevel(T, 0.8, False)

def speckle(T, a, b):
    stone(T, 0.5, 0.15)
    for col, n in ((a, 9), (b, 7)):
        for _ in range(n):
            x, y = T.r.integers(0, 15, 2)
            w, h = ((2, 1), (1, 2), (2, 2), (1, 1))[T.r.integers(4)]
            T.t[y:y + h, x:x + w] += col

def vein(T, col, n=2, glow=0.0, width=1):
    """Lines that wander across the block and tile."""
    for i in range(n):
        x, y = T.r.integers(0, 16, 2); d = T.r.integers(4)
        for s in range(18):
            m = np.zeros((N, N), bool); m[y % N, x % N] = True
            if width > 1: m[y % N, (x + 1) % N] = True
            T.put(m, col, 0.6 if s % 5 == 0 else 0.0, glow if glow else None)
            if T.r.random() < 0.35: d = (d + T.r.choice([-1, 1])) % 4
            dx, dy = ((1, 0), (1, 1), (0, 1), (-1, 1))[d]
            x += dx; y += dy

def craters(T, n=3):
    stone(T, 0.4, 0.0)
    for x, y, q in ((4, 4, 2.6), (11, 9, 3.4), (5, 13, 1.8))[:n]:
        d = np.hypot(X - x, Y - y)
        T.t[d < q] -= 0.8
        ring = (d >= q) & (d < q + 1.1)
        T.t[ring & (Y + X > x + y)] += 0.7
        T.t[ring & (Y + X <= x + y)] -= 0.35

ROCK = {
    "bedrock": lambda T: boulder(T, 1.6, -1.4),
    "stone": lambda T: stone(T, 0.6, 0.35, 4, 5),
    "red_rock": lambda T: boulder(T), "rust_rock": lambda T: boulder(T, 0.9, -1.4),
    "ochre_rock": strata, "pale_rock": strata, "sandstone": strata, "red_sandstone": strata, "limestone": lambda T: strata(T, 0.7),
    "red_claystone": lambda T: strata(T, 0.8, False), "orange_claystone": lambda T: strata(T, 0.8, False),
    "cream_claystone": lambda T: strata(T, 0.7, False), "umber_claystone": lambda T: strata(T, 0.8, False),
    "slate": lambda T: strata(T, 0.9), "plum_rock": lambda T: boulder(T, 0.9, -1.2),
    "basalt": columns, "moon_basalt": columns,
    "granite": lambda T: speckle(T, 0.9, -1.1),
    "violet_stone": lambda T: stone(T, 1.0, 0.45, 3, 4), "deep_violet": lambda T: stone(T, 1.1, 0.5, 3, 3), "ash_rock": lambda T: boulder(T, 1.0, -1.1),
    "moonstone": craters, "rime_rock": lambda T: (stone(T, 0.8, 0.35), vein(T, "#dff2ff", 1)),
}

def hexes(T):
    """Six-sided slabs."""
    d1 = np.full((N, N), 99.0); d2 = d1.copy(); ids = np.zeros((N, N), int)
    for i, (cx, cy) in enumerate(((4, 4), (12, 4), (0, 12), (8, 12), (16, 12), (0, -4), (8, -4), (16, -4), (4, 20), (12, 20), (-4, 4), (20, 4))):
        ax, ay = np.abs(X + 0.5 - cx), np.abs(Y + 0.5 - cy); d = np.maximum(ay * 1.02, ax + ay * 0.55)
        n = d < d1; d2 = np.where(n, d1, np.minimum(d2, d)); ids[n] = (0, 1, 2, 3, 2, 2, 3, 2, 0, 1, 1, 0)[i]; d1 = np.minimum(d1, d)
    T.t += np.array([0.3, -0.4, 0.0, 0.5])[ids]; T.t[d2 - d1 < 1.0] -= 1.3
ROCK["hexstone"] = hexes

def marble(T): stone(T, 0.3, 0.0, 3, 3); T.c = T.c; bevel(T, 0.2); T.t += 0; vein(T, "#b9b4c4", 2)
def obsidian(T): stone(T, 0.7, 0.2, 3, 3); vein(T, "#8a3cff", 3, 0.9)
def lava_crust(T): boulder(T, 0.8, 0.0); ids, seam = cells(rng("lava_crust"), 3, 4, 0.7, 1.35); m = seam & (T.r.random((N, N)) < 0.8); T.put(m, "#ff7a22", (T.r.random((N, N)) > 0.6) * 1.0, 1.0)
def mossy(T, moss="#5f8a3a"):
    ids, seam = cells(rng(moss), 4, 4); on = rng(moss, 1).random(16) < 0.4
    T.put(on[ids], moss, tones(T.r, 16, [-0.8, 0, 0.7])[ids])
def copper(T): boulder(T, 0.8, -1.0); ids, _ = cells(rng("cu"), 4, 4); T.put(np.isin(ids, [2, 7, 13]), "#6aa88f", 0.2)
def verdigris(T): boulder(T, 0.8, -1.0); ids, _ = cells(rng("ve"), 4, 4); T.put(np.isin(ids, [3, 9]), "#b8734a", 0.0)
ROCK.update(marble=marble, obsidian=obsidian, lava_crust=lava_crust, copper_rock=copper, verdigris=verdigris,
            mossy_stone=lambda T: (stone(T, 0.8, 0.3), mossy(T, "#5f8a3a")))


def cobble(T):
    ids, seam = cells(T.r, 4, 4, 0.75, 1.15)
    T.t += tones(T.r, 16, [-0.9, -0.3, 0.2, 0.7])[ids]
    lit_seams(T, ids, seam, -2.0, 0.8)

def brick(T, roof=False):
    row = Y // 4; bx = (X + (row % 2) * 4) % 16
    ids = row * 2 + bx // 8
    T.t += tones(T.r, 8, [-0.6, -0.1, 0.2, 0.6])[ids]
    T.t[Y % 4 == 0] += 0.7
    T.t[(Y % 4 == 3) | (bx % 8 == 7)] -= 1.9
    if roof: T.t[Y % 4 == 2] -= 0.6

def shingles(T):
    row = Y // 4; bx = (X + (row % 2) * 2) % 16; ids = row * 4 + bx // 4
    T.t += tones(T.r, 16, [-0.8, -0.3, 0.2, 0.7])[ids]
    T.t[Y % 4 == 0] += 0.8; T.t[Y % 4 == 3] -= 1.8; T.t[(bx % 4 == 3) & (Y % 4 > 0)] -= 0.9


# ------------------------------------------------------------------ ground
def soil(T, amp=1.0):
    ids, seam = cells(T.r, 5, 5, 0.9, 1.2)
    T.t += tones(T.r, 25, [-1.1, -0.6, 0, 0, 0.4, 0.8])[ids] * amp
    bevel(T, 0.35, False)

def gravel(T):
    ids, seam = cells(T.r, 5, 5, 0.9)
    T.t += tones(T.r, 25, [-1.2, -0.5, 0.1, 0.6, 1.1])[ids]; T.t[seam & (T.r.random((N, N)) < 0.5)] -= 0.9

def smooth(T, amp=0.5):
    ids, _ = cells(T.r, 4, 4, 0.95, 1.3); T.t += tones(T.r, 16, [-0.7, 0, 0, 0.6])[ids] * amp; bevel(T, 0.45, False)

def sand(T):
    ids, _ = cells(T.r, 3, 5, 1.0, 2.0)
    T.t += tones(T.r, 15, [-0.45, 0, 0, 0.45])[ids]
    for _ in range(5): T.t[T.r.integers(16), T.r.integers(16)] += T.r.choice([-0.8, 0.8])
    bevel(T, 0.3, False)

def turf(T, seed=0, amp=1.0):
    """Large soft patches with a few short blades, so that a meadow is calm and not a grid of dots."""
    ids, _ = cells(T.r, 3, 3, 1.0); T.t += tones(T.r, 9, [-0.45, 0, 0, 0.4])[ids] * amp
    ids, _ = cells(T.r, 6, 6, 1.0); T.t += tones(T.r, 36, [-0.4, 0, 0, 0, 0, 0.4])[ids] * amp
    blades(T, 5)

def blades(T, n, amp=1.0):
    """Short blades: a light tip, a dark foot."""
    for _ in range(n):
        x, y = T.r.integers(0, 16, 2)
        T.t[y, x] += 0.9 * amp; T.t[(y + 1) % 16, x] += 0.35 * amp; T.t[(y + 2) % 16, x] -= 0.8 * amp

def more_turf(T, b, which):
    """The other pictures of turf: tufts, flowers, worn ground, and the side of a low step."""
    i = b["id"]; r = T.r; glow = 0.8 if b.get("light") else None
    (soil if i == "forest_floor" else turf)(T)
    if which == "grass_a":      # thick tufts
        for x, y in ((3, 4), (10, 2), (7, 10), (13, 12), (1, 13)):
            x += int(r.integers(-1, 2)); y += int(r.integers(-1, 2))
            for dx, dy, t in ((0, 0, 1.1), (2, 0, 0.8), (1, 1, 0.5), (-1, 1, 0.9), (3, 1, 0.5), (0, 2, -0.5), (1, 2, -1.0), (2, 2, -1.2)): T.t[(y + dy) % 16, (x + dx) % 16] = t
    elif which == "grass_b":    # small flowers or fallen bits, by the kind of turf
        cols = FLOWERS.get(i, ["#f4f1e2", "#f2d24b"])
        blades(T, 3)
        for k, (x, y) in enumerate(((3, 3), (11, 5), (6, 11), (13, 13), (2, 14))):
            x += int(r.integers(-1, 2)); y += int(r.integers(-1, 2)); c = cols[k % len(cols)]
            T.t[(y + 1) % 16, x % 16] -= 0.9
            T.px(x % 16, y % 16, c, 0.4, glow); T.px((x + 1) % 16, y % 16, c, -0.5, glow)
            if k % 2: T.px(x % 16, (y - 1) % 16, c, 0.8, glow)
    elif which == "grass_c":    # the soil shows through
        ids, _ = cells(rng(i, "worn"), 4, 4, 1.0); on = np.isin(ids, rng(i, "w").permutation(16)[:4])
        T.put(on, b["color_side"], tones(r, 64, [-0.6, 0, 0.5])[(X // 2 + Y // 2 * 8) % 64])
        T.t[np.roll(on, 1, 0) & ~on] += 0.5
    else:                       # lighter at the top, darker at the foot
        T.t += np.array([0.7, 0.35, 0.1, 0, 0, 0, 0, 0, -0.1, -0.2, -0.3, -0.4, -0.6, -0.8, -1.1, -1.5])[:, None]
        T.keep = False

FLOWERS = {"savanna_grass": ["#f0e6b0", "#d98a3a"], "autumn_grass": ["#d8642a", "#e8a83a"], "forest_floor": ["#a8602c", "#c08a3c"], "cold_grass": ["#f2f4fa", "#b8a8e0"], "steppe_grass": ["#f2e8c0", "#c878b0"],
           "jungle_grass": ["#f07a8a", "#f4e080"], "amber_turf": ["#ffe9a8", "#c8503a"], "goldleaf_turf": ["#fff0b0", "#d06a2a"], "bloom_turf": ["#ffb8f0", "#e8d0ff"], "crimson_turf": ["#ffb088", "#f2d8c0"],
           "sky_turf": ["#d8fff4", "#f2e080"], "marsh_turf": ["#c8f0e0", "#e0a8d8"], "blue_moss_turf": ["#d0e8ff", "#a8f0f0"], "rose_turf": ["#ffd8e0", "#fff0d8"], "glow_turf": ["#9affe0", "#e8fff4"], "bloom_grass": ["#f7f3e6", "#f2d24b", "#e07ad0"]}

def grass_side(T, top, deep=False):
    soil(T, 0.9)
    lens = rng(T.r.integers(1 << 30)).integers(*((7, 13) if deep else (3, 7)), 16)   # strong colours hang down further, or hills turn into stripes
    for x in range(16):                                    # blades hang over the edge, two pixels wide
        n = int(lens[(x // 2) * 2 % 16]) - (x % 4 == 3)
        for y in range(n):
            T.px(x, y, top, (0.9 if y == 0 else (0.35 if (x // 2) % 2 else -0.2)) - (0.8 if y == n - 1 else 0))
        T.t[n:n + 1, x] -= 1.2

def coral(T):
    ids, seam = cells(T.r, 4, 4, 0.9)
    T.t += tones(T.r, 16, [-0.9, -0.2, 0.3, 0.8])[ids]; T.t[seam] -= 1.1
    for _ in range(7): x, y = T.r.integers(1, 14, 2); T.t[y, x] += 1.4; T.t[y + 1, x + 1] -= 0.9

def moss(T): turf(T, 0, 1.0); T.t[T.r.random((N, N)) < 0.08] += 0.9
def sponge(T):
    smooth(T, 0.8)
    for x, y, q in ((3, 3, 2), (9, 2, 1), (13, 6, 2), (6, 8, 1), (2, 11, 1), (10, 12, 2), (14, 13, 1)): T.t[y:y + q, x:x + q] -= 2.2; T.t[min(15, y + q), x:x + q] += 0.7
GROUND = {"gravel": gravel, "clay": smooth, "mud": lambda T: smooth(T, 0.9), "moss_block": moss, "sponge": sponge, "regolith": lambda T: craters(T, 2),
          "silver_dust": lambda T: smooth(T, 0.6), "dark_dust": lambda T: smooth(T, 0.8), "ash": lambda T: smooth(T, 1.0), "cinder": gravel, "coarse_dirt": gravel}

def snow(T):
    ids, _ = cells(T.r, 4, 4, 0.95, 1.2); lv = tones(T.r, 16, [0, 0, 1, 0, -1, -0.5])[ids]
    T.t += lv * 0.6; bevel(T, 0.4, False)

def ice(T):
    ids, seam = cells(T.r, 4, 4, 0.9, 1.2)
    T.t += tones(T.r, 16, [-0.7, -0.3, 0, 0.4, 0.9])[ids]
    for x0, y0, n in ((2, 6, 4), (9, 12, 5), (10, 4, 3)):
        for i in range(n): T.t[y0 - i, x0 + i] += 1.5
    bevel(T, 0.8, False)


# ------------------------------------------------------------------ wood
def bark(T, light=False):
    ids, _ = cells(T.r, 4, 3, 0.9, 0.55)
    T.t += tones(T.r, 12, [-0.9, -0.4, 0.1, 0.5, 0.8])[ids]
    T.t[ids != np.roll(ids, 1, 1)] -= 1.2
    T.t[(ids != np.roll(ids, 1, 0))] -= 0.5

def birch(T):
    smooth(T, 0.7)
    for y, x, n in ((2, 1, 5), (5, 9, 4), (8, 4, 3), (10, 11, 5), (13, 2, 4)): T.put((Y == y) & (X >= x) & (X < x + n), "#3a3530", 0.3); T.put((Y == y + 1) & (X >= x + 1) & (X < x + n - 1), "#5a534a")

def bamboo(T):
    T.t += np.choose(X % 4, [0.9, 0.3, -0.3, -1.6]); T.t[(Y + (X // 4) * 5) % 16 == 0] -= 1.5; T.t[(Y + (X // 4) * 5) % 16 == 1] += 0.7

def palm_bark(T):
    T.t += np.where(Y % 4 == 0, 0.9, np.where(Y % 4 == 3, -1.3, 0)); T.t += tones(T.r, 16, [-0.5, 0, 0.4])[(X // 3 + Y // 4 * 5) % 16]

def rings(T, wood, bark_c):
    d = np.maximum(np.abs(X - 7.5), np.abs(Y - 7.5)); corner = (np.abs(X - 7.5) + np.abs(Y - 7.5)) > 12.5
    T.keep = False
    T.t += tones(T.r, 16, [-0.4, 0, 0.4])[(X // 3 + Y // 3 * 5) % 16]
    m = (d < 6.6) & ~corner
    T.put(m, wood, np.where(d.astype(int) % 2 == 1, -0.9, 0.5) + np.where((X > 8) & (Y > 8), -0.3, 0))
    T.put((d < 1), wood, -1.3)
    T.t[d > 7] += np.where(Y == 0, 0.6, -0.2)[d > 7]

def planks(T):
    row = Y // 4
    T.t += np.array([0.35, -0.3, 0.5, -0.15])[row]
    ids, _ = cells(T.r, 3, 4, 0.9, 2.4); T.t += tones(T.r, 12, [-0.45, 0, 0, 0.45])[ids]
    T.t[Y % 4 == 0] += 0.5; T.t[Y % 4 == 3] -= 1.7
    for i, x in enumerate((11, 4, 13, 7)): T.t[i * 4:i * 4 + 3, x] -= 1.3; T.t[i * 4 + 1, (x + 2) % 16] -= 1.1

def shelf(T):
    planks(T)
    for y in (1, 9):
        T.put((Y >= y) & (Y < y + 6) & (X > 0) & (X < 15), "#2b1f22")
        x = 1
        while x < 15:
            w = int(T.r.integers(1, 4)); hgt = int(T.r.integers(4, 7)); c = ["#a83c36", "#35619a", "#c89a3c", "#4f7f4a", "#6b4a8a", "#d8cbb0"][T.r.integers(6)]
            m = (X >= x) & (X < min(15, x + w)) & (Y >= y + 6 - hgt) & (Y < y + 6)
            T.put(m, c, np.where(X == x, 0.5, -0.3)); T.put(m & (Y == y + 7 - hgt + 1), "#e8d090"); x += w

def leaves(T, kind="square"):
    """Leaf tiles laid over a dark inside, with a few holes."""
    T.keep = False
    base = T.c.copy(); T.t -= 3.0; T.hole[T.r.random((N, N)) < 0.5] = True
    n = {"square": 34, "needle": 34, "small": 46, "big": 16}[kind]
    order = np.sort(T.r.random(n))
    for i in range(n):
        x, y = T.r.integers(0, 16, 2)
        w, h = {"square": [(3, 3), (3, 2), (2, 3), (4, 3)], "needle": [(1, 4), (2, 3), (1, 3), (2, 4)], "small": [(2, 2), (2, 1), (1, 2), (2, 2)], "big": [(5, 4), (4, 5), (6, 3), (4, 4)]}[kind][T.r.integers(4)]
        tone = -1.5 + 2.7 * order[i]
        m = np.zeros((N, N), bool); m[np.ix_((y + np.arange(h)) % 16, (x + np.arange(w)) % 16)] = True
        T.put(m, base, tone)
        top = np.zeros((N, N), bool); top[y % 16, (x + np.arange(w)) % 16] = True
        if h > 1: T.put(top, base, tone + 0.55)


# ------------------------------------------------------------------ made things
def glass(T):
    T.clear(); f = T.c
    T.put(EDGE == 0, f * 0.45 + np.array([0.36, 0.88, 1.0]) * 0.55, np.where((X == 0) | (Y == 0), 0.6, -0.5))
    for x, y in ((3, 6), (4, 5), (5, 4), (6, 3), (4, 7), (10, 12), (11, 11), (12, 10)): T.px(x, y, f, 1.5)

def tinted(T):
    T.clear(); T.put(EDGE == 0, T.c, np.where((X == 0) | (Y == 0), 0.8, -0.6))
    T.put((EDGE > 0) & ((X + Y) % 2 == 0), T.c, np.where((X - Y) % 11 < 3, 0.9, 0))

def metal(T):
    ids, _ = cells(T.r, 3, 3, 1.0); T.t += tones(T.r, 9, [-0.3, 0, 0, 0.3])[ids]
    T.t[0] += 1.1; T.t[:, 0] += 0.6; T.t[15] -= 1.6; T.t[:, 15] -= 1.1
    q = (EDGE == 3); T.t[q & ((Y == 3) | (X == 3))] -= 1.4; T.t[q & ((Y == 12) | (X == 12))] += 0.9
    T.t[EDGE > 3] -= 0.35
    for x in (1, 14):
        for y in (1, 14): T.t[y, x] -= 1.0

def alloy(T):
    T.t[EDGE == 0] += np.where((X == 0) | (Y == 0), 1.2, -1.0)[EDGE == 0]; T.t[EDGE == 1] += 0.4; T.t[EDGE == 2] += 0.1
    T.t[EDGE == 3] -= np.where((X == 3) | (Y == 3), 2.6, 0.6)[EDGE == 3]
    T.t[EDGE > 3] -= 1.1; T.t[(EDGE > 3) & ((X - Y) % 16 < 3)] += 0.45

def grate(T):
    T.clear(); m = (EDGE == 0) | (X % 5 == 0) | (Y % 5 == 0); T.put(m, T.c, np.where((X % 5 == 0) & (Y % 5 == 0), 0.9, np.where(Y % 5 == 0, 0.3, -0.5)))

def polished(T):
    ids, _ = cells(T.r, 3, 3, 1.0); T.t += tones(T.r, 9, [-0.35, 0, 0, 0.35])[ids]
    T.t[0] += 1.0; T.t[:, 0] += 0.5; T.t[15] -= 1.3; T.t[:, 15] -= 0.9

def panel(T):
    polished(T); T.t[7] -= 1.3; T.t[8] += 0.6
    T.t[8:, 8] -= 1.1; T.t[9:15, 9] += 0.4

def tiles(T):
    ids = Y // 8 * 2 + X // 8; T.t += np.array([0.3, -0.3, -0.2, 0.4])[ids]
    T.t[(Y % 8 == 0) | (X % 8 == 0)] += 0.7; T.t[(Y % 8 == 7) | (X % 8 == 7)] -= 1.4

def lamp(T, cross=True):
    T.keep = False; c = T.c.copy()
    d = np.maximum(np.abs(X - 7.5), np.abs(Y - 7.5))
    T.put(d < 7, c, np.round(np.clip(2.4 - d * 0.4, -0.4, 3)), 1.0)
    T.put(EDGE == 0, "#4a4048", np.where((X == 0) | (Y == 0), 0.8, -0.6), 0.0)
    T.put((EDGE == 1), "#5a4a48", np.where((X == 1) | (Y == 1), -0.9, 0.4), 0.0)
    if cross: T.put(((X == 7) | (X == 8)) & (EDGE < 4) | ((Y == 7) | (Y == 8)) & (EDGE < 4), "#5a4a48", 0.2, 0.0)

def lantern(T):
    lamp(T, False)
    m = (X == 5) | (X == 10); T.put(m & (EDGE > 1), "#5a3c28", 0.2, 0.0)
    for y in (0, 1, 14, 15): T.put(Y == y, "#5a3c28", 1.0 if y in (0, 14) else -0.6, 0.0)

def energy(T):
    T.keep = False; c = T.c.copy()
    T.put(EDGE >= 0, "#123a78", 0.0, 0.25)
    ids, seam = cells(T.r, 4, 4); T.put(seam & (T.r.random((N, N)) < 0.5), "#1f6fd0", 0, 0.6)
    d = np.abs(X - 7.5) + np.abs(Y - 7.5)
    T.put(d < 6.5, "#2f9cf0", 0, 0.8); T.put(d < 4, c, 0.8, 1.0); T.put(d < 2, "#e8fbff", 0, 1.0)
    T.put(EDGE == 0, "#5ce1ff", np.where((X == 0) | (Y == 0), 1.2, 0), 1.0)
    for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)): T.px(x, y, "#9ff0ff", 0, 1.0)

def crystal(T, glow=0.55):
    """Big cut faces with bright ridges."""
    ids, seam = cells(T.r, 3, 3, 0.9, 0.7)
    lv = tones(T.r, 9, [-1.4, -0.6, 0.2, 0.9, 1.6])
    side = ((X * 2 + Y) // 5) % 2
    T.t += lv[ids] * 1.25 + side * 0.5 - 0.5; T.t[seam] += 2.0
    T.glow[:] = np.clip(glow + (lv[ids] + side * 0.5) * 0.10 + seam * 0.3, 0.03, 1.0)   # only the bright faces shine, so the cut stays visible in the dark
    T.t[15] -= 0.8

def magma(T):
    ids, seam = cells(T.r, 2, 2, 0.9, 1.2); T.keep = False   # dark plates that float on the melt
    T.put(X >= 0, "#3d2422", tones(T.r, 12, [-0.6, 0, 0.6])[ids], 0.0)
    near = seam | np.roll(seam, -1, 0) & (T.r.random((N, N)) < 0.6)
    edge = seam | np.roll(seam, -1, 0) | np.roll(seam, -1, 1)
    T.put(edge, "#c8401a", 0.0, 0.55); T.put(seam, "#ff7a22", 0.0, 0.85); T.put(seam & near & (T.r.random((N, N)) < 0.22), "#ffc04a", 0.4, 1.0)

def fused(T): stone(T, 1.0, 0.0); T.t[(X - Y) % 7 == 0] += 0.9

def ore(T, col, shine, host):
    host(T)
    spots = ((3, 3, 0), (10, 2, 1), (7, 8, 2), (12, 10, 0), (2, 11, 1), (8, 13, 3))
    shapes = (((0, 0), (1, 0), (0, 1), (1, 1), (2, 1), (1, 2)), ((0, 0), (1, 0), (2, 0), (1, 1), (2, 1)), ((1, 0), (0, 1), (1, 1), (2, 1), (1, 2), (2, 2)), ((0, 0), (1, 0), (0, 1)))
    for x, y, s in spots:
        for dx, dy in shapes[s]:
            if y + dy + 1 < 16 and x + dx + 1 < 16: T.t[y + dy + 1, x + dx + 1] -= 1.1
        for dx, dy in shapes[s]:
            T.px(x + dx, y + dy, col, 1.3 if (dx, dy) == shapes[s][0] else (-0.8 if dx + dy > 2 else 0.0), shine)

def wool(T):
    T.t += np.where((X // 2 + Y // 2) % 2 == 0, 0.25, -0.25); ids, _ = cells(T.r, 3, 3); T.t += tones(T.r, 9, [-0.3, 0, 0.3])[ids]; bevel(T, 0.7)
def awning(T): T.put((X // 4) % 2 == 1, "#f1ead9", np.where(Y > 12, -0.6, 0.1)); T.t[(X % 4 == 0)] += 0.4; T.t[Y > 12] -= 0.7
def hay(T, tied=True):
    T.t += tones(T.r, 48, [-1.0, -0.4, 0.1, 0.5, 1.0])[(X * 7 + (Y // 5) * 13 + (X // 3) * 5) % 48]
    if tied: [T.put((Y == y) | (Y == y + 1), "#8a4a2c", 0.4 if False else np.where(Y == y, 0.5, -0.5)) for y in (3, 11)]
    else: T.t[Y % 5 == 4] -= 1.3
def bed(T): wool(T); T.put(Y < 5, "#f0ece2", np.where(Y == 0, 0.5, -0.1)); T.put(Y == 5, "#f0ece2", -1.5); T.put(Y > 12, "#8a5f3a", np.where(Y == 13, 0.6, -0.4))
def banner(T): wool(T); T.put(EDGE == 1, "#e3b04b"); d = np.hypot(X - 7.5, Y - 7.5); T.put((d > 2.6) & (d < 4), "#e3b04b", 0.4); T.put((np.abs(X + Y - 15) < 1) & (EDGE > 3), "#e3b04b", 0.8)

def crate(T):
    planks(T); f = EDGE < 2
    T.t[f] = np.where((EDGE == 0) & ((X == 0) | (Y == 0)), 0.6, np.where(EDGE == 1, -0.7, -1.2))[f]
    d = (np.abs(X - Y) < 2) & (EDGE > 1); T.t[d] = np.where(X >= Y, 0.3, -0.9)[d]
def chest(T):
    planks(T); T.put(EDGE == 0, "#4a3426", np.where(Y == 0, 0.8, 0)); T.put(Y == 5, "#4a3426", -0.5)
    T.put((np.abs(X - 7.5) < 2) & (Y > 3) & (Y < 9), "#d8c27a", np.where(Y == 4, 0.9, np.where(Y == 8, -1, 0)))
def barrel(T):
    T.t += np.choose(X % 4, [0.6, 0.1, -0.2, -1.4]); [T.put((Y == y) | (Y == y + 1), "#6d6a74", np.where(Y == y, 0.7, -0.6)) for y in (2, 12)]
def table_top(T): planks(T); T.t[EDGE == 0] = -0.9; T.put((EDGE > 2) & ((X == 3) | (Y == 3) | (X == 12) | (Y == 12) | (X == 7) | (Y == 7)), "#5f4026")
def table(T):
    planks(T); T.put(Y < 3, "#c99a5c", np.where(Y == 0, 0.8, -0.3)); T.put(Y == 3, "#5f4026", -0.6)
    T.put((X >= 3) & (X <= 4) & (Y > 5) & (Y < 13), "#8a5f3a", 0.2); T.put((X >= 2) & (X <= 5) & (Y > 5) & (Y < 8), "#b9bcc6", np.where(Y == 6, 0.8, -0.4))
    T.put((X >= 10) & (X <= 12) & (Y > 5) & (Y < 11) & (X + Y < 22), "#b9bcc6", np.where(X == 10, 0.8, -0.3)); T.put((X >= 10) & (X <= 11) & (Y > 10) & (Y < 13), "#8a5f3a")
def furnace(T):
    brick(T); T.t *= 0.7
    T.put((X > 2) & (X < 13) & (Y > 1) & (Y < 6), "#2c2a34", np.where(Y == 2, -0.8, 0.0))
    T.put((X > 2) & (X < 13) & (Y > 7) & (Y < 15), "#3a363f", np.where(Y == 8, 1.0, 0.2)); T.put((X > 3) & (X < 12) & (Y > 8) & (Y < 15), "#23141a", 0, 0.0)
    for x in range(4, 12):
        hgt = [3, 4, 5, 4, 5, 6, 4, 3][x - 4]
        for y in range(15 - hgt, 15): T.px(x, y, "#ff8a24" if y < 13 else "#ffd05a", 0.4 if y == 15 - hgt else 0, 1.0)


LEAF = {"spruce_leaves": "needle", "redwood_leaves": "needle", "cypress_leaves": "needle", "palm_leaves": "big", "glowcap_leaves": "big", "cherry_leaves": "small", "bamboo_leaves": "needle",
        "duskwood_leaves": "square", "station_blossom": "small", "goldleaf_leaves": "small", "acacia_leaves": "small", "glassleaf_leaves": "big"}
FLOWERY = {"bloom_grass": ["#f7f3e6", "#f2d24b", "#e07ad0"], "rose_turf": ["#ffc0cc", "#8a3a58"], "glow_turf": ["#9affe0", "#e8fff4"]}
HOST = {"#7d7d80": ROCK["stone"], "#5d4679": ROCK["violet_stone"], "#a35f42": lambda T: boulder(T, 0.8, -1.2), "#80838b": lambda T: stone(T, 0.5, 0.2), "#3a3335": ROCK["ash_rock"], "#78b0dc": ice,
        "#4c5058": ROCK["slate"], "#d9b26a": ROCK["sandstone"], "#a8502c": ROCK["red_rock"], "#cfc7ae": ROCK["limestone"], "#a4553a": ROCK["rust_rock"]}
RING = {"birch_log": "#d8c48f", "marble_pillar": "#efece4", "petrified_log": "#8fa8c8", "bamboo_log": "#d9c25e", "glowcap_log": "#b9c8d8"}


_lib = {}
def library():
    if not _lib:
        import library_art
        _lib.update(library_art.painters(sys.modules[__name__]))
    return _lib

def face(b, pat):
    """One face as 16x16 colour and alpha, or None when the pattern belongs to someone else."""
    i, col = b["id"], b["color"]
    T = Tile(col, i + "." + pat)
    if b.get("town") and pat != "plant":
        import town_art
        if pat in town_art.PAINT: town_art.PAINT[pat](T, b)
        else: {"planks": planks, "brick": brick, "glass": glass, "leaves": leaves}[pat](T)
        if "moss" in b: town_art.moss(T, b)
        return T.out()
    if i.startswith("farmland") or pat == "bush":
        import farm_art
        farm_art.field(T, b, pat) if pat != "bush" else farm_art.heap(T, b)
        return T.out()
    if pat not in ("grass_side", "grass_top", "soil", "log_top"):
        paint = library().get("concrete" if i.endswith("_concrete") and i != "reinforced_concrete" else i)
        if paint: paint(T); return T.out()
    if pat == "stone": (ROCK.get(i) or stone)(T)
    elif pat == "cobble": tiles(T) if i == "path_stones" else cobble(T); (mossy(T) if "mossy" in i else None)
    elif pat == "brick":
        if "roof" in i: shingles(T)
        elif i == "dome_shell": polished(T)
        else: brick(T)
        if "mossy" in i: mossy(T)
        if i == "ice_bricks": T.t[(X - Y) % 9 == 0] += 0.8
    elif pat == "noise":
        if "coral" in i:
            coral(T)
            if b.get("light"): T.glow[:] = np.clip(0.35 + T.t * 0.3, 0.1, 1)
        else: GROUND.get(i, soil)(T)
    elif pat == "sand": sand(T)
    elif pat == "snow": snow(T)
    elif pat == "ice": ice(T)
    elif pat == "wool":
        if "awning" in i: awning(T)
        elif i == "bed": bed(T)
        elif i in ("navy_banner",): banner(T)
        elif i in ("hay_bale", "thatch"): hay(T, i == "hay_bale")
        else: wool(T)
    elif pat in ("grass_a", "grass_b", "grass_c", "grass_edge"):
        T = Tile(b["color_top"], i + "." + pat); more_turf(T, b, pat)
    elif pat == "grass_top":
        T = Tile(b["color_top"], i + "." + pat); (soil if i == "forest_floor" else turf)(T)
        if i in FLOWERY:
            for k in range(9): x, y = T.r.integers(0, 15, 2); c = FLOWERY[i][k % len(FLOWERY[i])]; T.px(x, y, c, 0.5, 0.8 if b.get("light") else None); T.px(x + 1, y, c, -0.2, 0.8 if b.get("light") else None)
    elif pat == "grass_side": T = Tile(b["color_side"], i + "." + pat); grass_side(T, b["color_top"], b["color_side"] == "#9c5a34" or i == "forest_floor")
    elif pat == "soil": T = Tile(b["color_side"], i + "." + pat); soil(T)
    elif pat == "log":
        if i == "birch_log": birch(T)
        elif i == "bamboo_log": bamboo(T)
        elif i == "palm_log": palm_bark(T)
        elif i == "marble_pillar": T.t += np.choose(X % 4, [0.6, 0.2, -0.2, -0.9])
        elif i in ("glowcap_log", "rubber_log"): smooth(T, 1.0); T.t[:, 0] += 0.5; T.t[:, 15] -= 0.6
        else: bark(T)
    elif pat == "log_top":
        c = rgb(col); rings(T, RING.get(i) or (c * 0.35 + rgb("#d8a866") * 0.65), col)
    elif pat == "planks": shelf(T) if i == "bookshelf" else planks(T)
    elif i == "cactus":
        T.t += np.choose(X % 4, [0.7, 0.2, -0.4, -1.5]); T.t[0] += 0.6; T.t[15] -= 0.6
        for x, y in ((1, 3), (5, 8), (9, 2), (13, 11), (1, 12), (9, 13), (13, 5)): T.px(x, y, "#f3efc8", 0.4)
    elif i == "glowcap_leaves":   # a mushroom's cap: smooth, with pale shining spots
        smooth(T, 0.8); T.t[Y == 0] += 0.4; T.glow[:] = 0.04
        for x, y, w, h in ((2, 2, 3, 3), (9, 1, 2, 2), (12, 6, 3, 3), (5, 8, 4, 3), (1, 12, 2, 2), (10, 12, 3, 2)):
            m = (X >= x) & (X < x + w) & (Y >= y) & (Y < y + h); T.put(m, "#c8fbff", np.where(Y == y, 0.5, -0.2), 0.6)
    elif pat == "leaves":
        leaves(T, LEAF.get(i, "square"))
        if b.get("light"): T.glow[T.t > -9] = 0.0; lum = np.nan_to_num(T.over).mean(2); T.glow = np.where(lum > np.percentile(lum[lum > 0], 70), 0.38, 0.05)
        if i == "cherry_leaves": [T.px(*T.r.integers(0, 16, 2), "#fff0f6", 0.5) for _ in range(9)]
    elif pat == "glass": glass(T) if i == "glass" else tinted(T)
    elif pat == "crystal":
        if i == "magma_rock": magma(T)
        elif i == "fused_sand": fused(T)
        elif i == "energy_block": energy(T)
        else: crystal(T, 0.14 if b.get("light", 0) < 8 else 0.22)
    elif pat == "metal":
        if i == "metal_grate": grate(T)
        elif i == "alloy_block": alloy(T)
        elif i in ("orange_trim", "station_trim"): polished(T); T.put((Y > 5) & (Y < 10), "#3a3844", np.where(Y == 6, -0.6, 0.2))
        else: metal(T)
    elif pat == "panel":
        if i == "obsidian_tiles": tiles(T); vein(T, "#8a3cff", 2, 0.8)
        elif i.startswith("polished"): polished(T)
        else: panel(T)
    elif pat == "lamp": lantern(T) if i == "lantern" else lamp(T)
    elif pat == "crate": {"chest": chest, "barrel": barrel}.get(i, crate)(T)
    elif pat == "table": table(T)
    elif pat == "table_top": table_top(T)
    elif pat == "furnace": furnace(T)
    elif pat == "furnace_top": T = Tile(col, "ft"); polished(T); T.put((EDGE > 4), "#2c2a34", np.where(EDGE == 5, -0.8, 0.3))
    elif pat == "ore": ore(T, b["ore_color"], 0.9 if b.get("light") else (0.0 if i.endswith("coal_ore") else 0.2), HOST[b["color"]])   # metal and gems glint a little in the dark
    elif pat == "plant":
        import plant_art, farm_art   # farm_art adds the crops and saplings
        T = plant_art.draw(b, Tile(col, i))
        if T is None: return None
    else: return None
    return T.out()


def faces_of(b):
    """The faces a block has, named as Data._load_blocks asks for them."""
    p = b["pattern"]
    if b["id"] in ("air", "water", "exchange_terminal", "station_window"): return []   # the last two: station_art.gd
    if b["shape"] == "cross": return ["plant", "bush"] if b.get("form") == "bush" else ["plant"]
    return {"grass": ["grass_side", "grass_top"] + ([] if b["id"].startswith("farmland") else ["grass_a", "grass_b", "grass_c", "grass_edge"]) + ["noise"], "log": ["log", "log_top"], "table": ["table", "table_top", "planks"], "furnace": ["furnace", "stone"]}.get(p, [p])


# Faces the game may slide and mirror from block to block, so that ground and rock never look stamped.
LOOSE = {"stone", "noise", "soil", "sand", "snow", "ice", "grass_side", "grass_top", "grass_a", "grass_b", "grass_c", "grass_edge", "ore", "leaves", "crystal", "cobble"}
def loose(b, f): return f in LOOSE and b["id"] not in ("farmland", "farmland_wet", "hexstone", "path_stones", "cactus", "furnace", "energy_block")


def mips(im):
    """All sizes from 16 to 1. Holes stay holes and shine stays shine when seen from afar."""
    out = []; im = im.copy(); solid = im[..., 3] > 0
    if (~solid).any() and solid.any(): im[~solid, :3] = im[solid, :3].mean(0) * 0.9
    while True:
        out.append(np.round(np.clip(im, 0, 1) * 255).astype(np.uint8).tobytes())
        if im.shape[0] == 1: return b"".join(out)
        q = im.reshape(im.shape[0] // 2, 2, im.shape[1] // 2, 2, 4).swapaxes(1, 2).reshape(im.shape[0] // 2, im.shape[1] // 2, 4, 4)
        on = (q[..., 3] > 0).astype(float); n = on.sum(2)
        w = np.where(n[..., None] > 0, on, 1.0); w = w / w.sum(2, keepdims=True)
        a = (q[..., 3] * w).sum(2)
        c = w * (0.3 + 3.0 * (1 - q[..., 3]) * on); c = c / c.sum(2, keepdims=True)   # what shines gives the colour from afar
        im = np.dstack([(q[..., :3] * c[..., None]).sum(2), np.where(n >= 2, a, 0.0)])


def town_blocks():
    """The blocks of ruins and towns: a list kept by the people who build those."""
    p = os.path.join(os.path.dirname(ROOT), "game/project/data/blocks.places.json")
    return [dict(b, town=True) for b in json.load(open(p))["blocks"]] if os.path.exists(p) else []


def farm(kind):
    """What farm.py adds to the blocks or items."""
    p = os.path.join(os.path.dirname(ROOT), f"game/project/data/{kind}.farm.json")
    return json.load(open(p))[kind] if os.path.exists(p) else []


def main():
    blocks = json.load(open(f"{ROOT}/data/blocks.json"))["blocks"] + town_blocks() + farm("blocks")
    index, turn, raw, pics = [], [], [], []
    for b in blocks:
        for f in faces_of(b):
            im = face(b, {"noise": "soil"}.get(f, f) if b["pattern"] == "grass" else ("furnace_top" if b["pattern"] == "furnace" and f == "stone" else f))
            if im is None: continue
            index.append(b["id"] + "." + f); turn.append(int(loose(b, f))); raw.append(mips(im)); pics.append(im)
    head = json.dumps({"faces": index, "loose": turn}, separators=(",", ":")).encode()
    data = len(head).to_bytes(4, "little") + head + b"".join(raw)
    open(f"{ROOT}/maps/blocks.art", "wb").write(gzip.compress(data, 9, mtime=0))
    print(len(index), "faces,", os.path.getsize(f"{ROOT}/maps/blocks.art") // 1024, "KB")
    if len(sys.argv) > 1: sheet(sys.argv[1], index, pics)


def sheet(path, index, pics, cols=20, z=5):
    from PIL import Image, ImageDraw
    W = 16 * z + 8; H = 16 * z + 20
    im = Image.new("RGB", (cols * W, (len(pics) + cols - 1) // cols * H), (52, 58, 78)); d = ImageDraw.Draw(im)
    for i, p in enumerate(pics):
        x, y = i % cols * W + 4, i // cols * H + 4
        q = Image.fromarray(np.round(np.dstack([p[..., :3], p[..., 3] > 0]) * 255).astype(np.uint8), "RGBA").resize((16 * z, 16 * z), 0)
        im.paste(q, (x, y), q); d.text((x, y + 16 * z + 1), index[i].split(".")[0][:14], fill=(220, 225, 235))
    im.save(path)


if __name__ == "__main__":
    sys.modules["make_textures"] = sys.modules["__main__"]; sys.path.insert(0, HERE); main()
