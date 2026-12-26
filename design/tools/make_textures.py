#!/usr/bin/env python3
"""Paints every block face in the official art style and packs them for the game.
Usage: make_textures.py [sheet.png]      needs design/data/blocks.json (run build_data.py first)
Writes design/maps/blocks.art (packed, with all mip levels) and, when asked, a contact sheet to look at.

Style (Jose, Dec 26: stylized, not realistic, easy on the eye, but not too simple either): painted chunks, as in the official
art. A face has three layers: broad patches of two or three close tones, clear shapes with a light upper edge and a shadow
below (relief() adds those), and a few accents. No noise, no single stray pixels, no outlines around natural blocks.
Light parts are a little warmer, dark parts a little cooler. 16x16 pixels. A pixel's alpha says how much it shines by itself:
1 is not at all, 0.5 is fully, 0 is a hole. A block's average stays its colour in blocks.json, so the far land matches.
Blocks with a pattern this file does not know are left out, and the game draws those itself (tex.gd)."""
import colorsys, gzip, json, os, sys, zlib
import numpy as np
from palette import vivid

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
    up = c * (1 + np.array([0.13, 0.11, 0.06]) * np.clip(t, 0, 4)) + (np.array([1.0, 0.97, 0.85]) - c) * np.clip(t, 0, 4) * 0.06
    d = np.clip(-t, 0, 5)
    dn = c * (1 - 0.155 * d)
    dn = dn + (np.array([0.13, 0.11, 0.24]) - dn) * np.clip(d, 0, 4) * 0.05
    return np.clip(np.where(t >= 0, up, np.clip(dn, 0, 1)), 0, 1)


def relief(im, skip, k=1.0):
    """The light comes from above: a shape's upper edge is lighter, and what lies right below a lighter shape is in its shadow.
    The average stays as it was."""
    lum = im @ np.array([0.3, 0.55, 0.15]); up = np.roll(lum, 1, 0); d = (lum - up) / (lum.mean() + 0.05)
    edge = np.where(d > 0.035, 0.42, np.where(d < -0.035, -0.42, 0.0)) * k
    edge[skip | np.roll(skip, 1, 0)] = 0
    got = np.clip(shade(im, edge), 0, 1); on = ~skip
    if on.any(): got[on] = np.clip(got[on] * (im[on].mean(0) + 0.02) / (got[on].mean(0) + 0.02), 0, 1)
    return got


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
        self.depth = 1.0   # how strongly shapes catch the light, see relief()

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
        plain = np.isnan(self.over[..., 0]); part = plain & ~self.hole
        if self.keep and part.any():
            for _ in range(3): im = np.where(plain[..., None], np.clip(im * (self.c + 0.02) / (im[part].mean(0) + 0.02), 0, 1), im)
        im = np.where(plain[..., None], im, np.nan_to_num(self.over))
        if self.depth: im = relief(im, self.hole | (self.glow > 0.3), self.depth)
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


def bevel(T, k=1.0, side=True): """Natural blocks have no outline: a wall of them is one calm surface."""


# Marks are drawn as text. They never touch, and they run on over the edge, so a face tiles.
def drawn(*rows): return [np.array([[c == "X" for c in l.ljust(max(map(len, r.split("/"))), ".")] for l in r.split("/")]) for r in rows]
DASH = drawn("XXXX", "XXX./.XXX", "XXXXX", "XXX", ".XXX/XXX.", "XXXX/..XX")
FLECK = drawn("XX/X.", "XX./.XX", "XX", ".XX/XX.", "X./XX", "XXX/.X.")
CLOD = drawn("XX/XX", "XXX/.XX", "XXX/XX.", "XX", "X./XX", "XXX")
CHIP = drawn("XX/XX", "XXX/XXX", "XX", "XX/XX", ".XX/XXX/XX.")
UP = drawn("X/X/X", "X./XX/.X", ".X/XX/X.", "X/X", "X/X/X/X")
GRAIN = drawn("X./X./XX/XX/.X/.X", ".X/XX/XX/X./X.", "X/X/X/X/X", "XX/XX/X./X.", ".X/.X/XX/X./X.", "X/X/X")
SPOT = drawn("XX/XX", "XXX/XXX", "XXX/XXX/XX.", ".XX/XXX")

def marks(T, n, shapes, t, gap=1, col=None, glow=None, area=None):
    """n marks of one tone. gap: free pixels between them. area: only here. Returns where they are."""
    if not hasattr(T, "used"): T.used = np.zeros((N, N), bool)
    got = np.zeros((N, N), bool)
    for _ in range(n):
        s = shapes[T.r.integers(len(shapes))]; jj, ii = np.nonzero(s)
        for _ in range(40):
            x, y = T.r.integers(0, 16, 2); yy, xx = (jj + y) % 16, (ii + x) % 16
            if T.used[yy, xx].any() or (area is not None and not area[yy, xx].all()): continue
            m = np.zeros((N, N), bool); m[yy, xx] = True; got |= m
            for dy in range(-gap, gap + 1):
                for dx in range(-gap, gap + 1): T.used |= np.roll(np.roll(m, dy, 0), dx, 1)
            break
    if col is None: T.t[got] = t
    else: T.put(got, col, t, glow)
    return got

def patches(T, k=0.3, gx=3, gy=3, wide=1.2):
    """The first layer: broad patches of close tones."""
    ids, _ = cells(T.r, gx, gy, 0.9, wide); T.t += tones(T.r, gx * gy, [-k, 0, k, 0])[ids]; return ids

def slabs(T, gx, gy, wide=1.3, amp=1.0, crack=-0.95, share=0.7, jitter=0.85):
    """Chunks of rock, each with its own tone. Only some of the joints are cracks, so it stays one piece."""
    ids, seam = cells(T.r, gx, gy, jitter, wide); n = gx * gy
    T.t += tones(T.r, n, [0, 0.32, -0.3, 0.12, -0.12])[ids] * amp
    pair = T.r.random((n, n)) < share; other = np.where(ids != np.roll(ids, 1, 0), np.roll(ids, 1, 0), np.roll(ids, 1, 1))
    cut = seam & pair[np.minimum(ids, other), np.maximum(ids, other)]; T.t[cut] = crack
    foot = np.roll(cut, 1, 0) & ~cut; T.t[foot] += 0.3 * amp
    return ids, cut

def quilt(T, amp=1.0, small=3, big=6):
    """A patchwork of upright rectangles in close tones, the way rock and soil are painted in the official art."""
    y = 0; off = int(T.r.integers(16)); m = np.zeros((N, N)); lv = [-0.55, -0.25, 0.0, 0.25, 0.5]; last = 0.0
    while y < 16:
        h = int(T.r.integers(small, big + 1)); h = 16 - y if 16 - y - h < small else h; x = 0; x0 = int(T.r.integers(16))
        while x < 16:
            w = int(T.r.integers(small, big + 2)); w = 16 - x if 16 - x - w < small else w
            t = float(T.r.choice([q for q in lv if q != last])); last = t; m[(np.arange(y, y + h) + off)[:, None] % 16, (np.arange(x, x + w) + x0)[None, :] % 16] = t; x += w
        y += h
    T.t += m * amp

def lit_seams(T, ids, seam, dark, light=0.0):
    T.t[seam] += dark
    if light: T.t[np.roll(np.roll(seam, 1, 0), 1, 1) & ~seam] += light


# ------------------------------------------------------------------ rock
def stone(T, amp=1.0, crack=0.3, gx=3, gy=4, wide=1.45):
    """A calm patchwork with a few short cracks."""
    k = 0.5 + 0.4 * min(amp, 1.2); quilt(T, k, 5, 8); marks(T, 2, DASH[:3] + drawn("X/X/XX", "XX/.X/.X"), -0.8 * k, 2); marks(T, 1, DASH[3:4], 0.7 * k, 1); T.depth = 0.8

def boulder(T, amp=1.0, seam_k=-1.6):
    """Big blocks of rock with clear joints between some of them."""
    quilt(T, 0.75 * amp, 4, 6); slabs(T, 3, 2, 1.25, 0.6 * amp, -1.1 * min(1.3, amp) if seam_k < 0 else 0.0, 0.7 if seam_k < 0 else 0.0, 0.75)
    marks(T, 2, DASH[3:4] + CLOD[3:4], 0.55 * amp, 2, area=T.t > -0.5)

def strata(T, amp=1.0, joints=True):
    """Layers of cut looking stone. Each layer's edge steps once, and short cracks split some of them."""
    y0 = 0
    for i, hgt in enumerate((5, 3, 5, 3)):
        x = int(T.r.integers(2, 9)); w = int(T.r.integers(5, 9)); step = ((X >= x) & (X < x + w)).astype(int) if i in (1, 3) else 0
        T.t[(Y >= y0 - step) & (Y < y0 + hgt)] = (0.25, -0.25, 0.1, -0.4)[i] * amp
        low = Y == y0 + hgt - 1
        T.t[low] = -0.8 * amp
        if joints and hgt == 5: T.t[(X == (x + 3) % 16) & (Y >= y0) & (Y < y0 + hgt - 1)] = -0.7 * amp
        y0 += hgt
    marks(T, 3, DASH[:1] + DASH[2:4], -0.35 * amp, 1, area=(Y % 8 > 0) & (Y % 8 < 4) & (T.t > -0.4)); marks(T, 3, DASH[2:4], 0.6 * amp, 1, area=(Y % 8 > 0) & (Y % 8 < 4) & (T.t > -0.4))

def columns(T, amp=1.0):
    """Basalt: tall slabs, four pixels wide, each with a lit side."""
    T.t += np.array([0.25, -0.2, 0.1, -0.3])[X // 4] * amp; T.t[X % 4 == 0] += 0.45 * amp; T.t[X % 4 == 3] = -1.0 * amp
    for i, y in enumerate((5, 12, 2, 9)): T.t[y, i * 4:i * 4 + 3] = -1.0 * amp; T.t[(y + 5) % 16, i * 4 + 1:i * 4 + 3] -= 0.4 * amp

def speckle(T, a, b): quilt(T, 0.6, 4, 7); marks(T, 7, CLOD, a, 1); marks(T, 6, CLOD, b, 1); marks(T, 3, FLECK[2:3], a * 1.6, 0)

def vein(T, col, n=2, glow=0.0, width=1):
    """Lines that wander across the block and tile."""
    for i in range(n):
        x, y = T.r.integers(0, 16, 2); d = T.r.integers(4)
        for s in range(18):
            m = np.zeros((N, N), bool); m[y % N, x % N] = True
            if width > 1: m[y % N, (x + 1) % N] = True
            T.put(m, col, 0.0, glow if glow else None)
            if T.r.random() < 0.25: d = (d + T.r.choice([-1, 1])) % 4
            dx, dy = ((1, 0), (1, 1), (0, 1), (-1, 1))[d]
            x += dx; y += dy

def craters(T, n=3):
    ids, _ = cells(T.r, 3, 3, 1.0, 1.6); T.t += tones(T.r, 9, [-0.3, 0, 0, 0.3])[ids]; marks(T, 2, DASH[3:4], -0.3, 1); marks(T, 1, DASH[3:4], 0.35, 1); T.depth = 0.2
    for x, y, q in ((3, 4, 2), (10, 9, 3), (4, 12, 1))[:n]:
        d = np.maximum(np.abs(X - x), np.abs(Y - y)); cut = np.abs(X - x) + np.abs(Y - y) < q * 2 + (q < 2)
        T.t[(d <= q) & cut] -= 0.2; T.t[(d == q) & cut & (Y == y + q)] = 0.25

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
    "moonstone": craters, "rime_rock": lambda T: (slabs(T, 3, 3, 1.3, 0.8, -0.6, 0.6), marks(T, 3, DASH, 0.8, 2)),
}

def hexes(T):
    """Six-sided slabs."""
    d1 = np.full((N, N), 99.0); d2 = d1.copy(); ids = np.zeros((N, N), int)
    for i, (cx, cy) in enumerate(((4, 4), (12, 4), (0, 12), (8, 12), (16, 12), (0, -4), (8, -4), (16, -4), (4, 20), (12, 20), (-4, 4), (20, 4))):
        ax, ay = np.abs(X + 0.5 - cx), np.abs(Y + 0.5 - cy); d = np.maximum(ay * 1.02, ax + ay * 0.55)
        n = d < d1; d2 = np.where(n, d1, np.minimum(d2, d)); ids[n] = (0, 1, 2, 3, 2, 2, 3, 2, 0, 1, 1, 0)[i]; d1 = np.minimum(d1, d)
    T.t += np.array([0.2, -0.3, 0.0, 0.3])[ids]; T.t[d2 - d1 < 1.0] = -1.0
ROCK["hexstone"] = hexes

def marble(T): vein(T, "#c9c5d2", 2)
def obsidian(T):
    """Black glass in cut faces, with one crack of violet light that forks."""
    slabs(T, 3, 3, 1.2, 2.2, 1.4, 0.4)
    for x, y in ((3, 0), (3, 1), (4, 2), (4, 3), (5, 4), (6, 5), (6, 6), (7, 7), (8, 7), (9, 8), (10, 9), (10, 10), (11, 11), (5, 8), (4, 9), (4, 10), (3, 11), (12, 6), (13, 5)): T.px(x, y, "#8a3cff", 0.6 if y in (4, 7, 10) else 0, 0.8)
def lava_crust(T):
    """Dark slabs. One crack in the block still glows a little."""
    boulder(T, 0.9); m = np.zeros((N, N), bool); m[[5, 5, 6, 6], [4, 5, 5, 6]] = True; T.put(m, "#a8431c", 0, 0.2)
def mossy(T, moss="#6fa838"):
    """Chunky patches of moss, each with a darker lower edge."""
    ids, _ = cells(rng(moss), 4, 4); on = (rng(moss, 1).random(16) < 0.36)[ids]
    T.put(on, moss, np.where(on & ~np.roll(on, -1, 0), -0.8, 0.0))
def copper(T): boulder(T, 0.8, -1.0); marks(T, 4, SPOT, 0, 1, "#5fb89a")
def verdigris(T): boulder(T, 0.8, -1.0); marks(T, 3, SPOT, 0, 1, "#b8734a")
ROCK.update(marble=marble, obsidian=obsidian, lava_crust=lava_crust, copper_rock=copper, verdigris=verdigris,
            mossy_stone=lambda T: (stone(T, 0.8, 0.3), mossy(T, "#5f8a3a")))


def cobble(T):
    """Round stones in clearly different tones, each with a lit upper edge, in dark joints."""
    ids, seam = cells(T.r, 3, 4, 0.75, 1.15)
    T.t += tones(T.r, 12, [-0.8, -0.3, 0.2, 0.6])[ids]; lit_seams(T, ids, seam, -1.9, 0.5); T.depth = 0.4

def brick(T, roof=False):
    row = Y // 4; bx = (X + (row % 2) * 4) % 16; ids = row * 2 + bx // 8
    T.t += tones(T.r, 8, [-0.6, -0.1, 0.2, 0.6])[ids]; joint = (Y % 4 == 3) | (bx % 8 == 7)
    marks(T, 3, DASH[3:4] + FLECK[2:3], -0.5, 1, area=~joint & (Y % 4 == 2)); T.t[Y % 4 == 0] += 0.5; T.t[joint] -= 1.8; T.depth = 0.5

def shingles(T):
    row = Y // 4; bx = (X + (row % 2) * 2) % 16; ids = row * 4 + bx // 4
    T.t += tones(T.r, 16, [-0.8, -0.3, 0.2, 0.7])[ids]; T.t[Y % 4 == 0] += 0.6; T.t[(bx % 4 == 3) & (Y % 4 > 0)] -= 0.9; T.t[Y % 4 == 3] -= 1.7; T.depth = 0.5

# ------------------------------------------------------------------ ground
def soil(T, amp=1.0):
    """Chunky clods in five tones, a few of them clearly dark or light."""
    ids, seam = cells(T.r, 5, 5, 0.9, 1.2); T.t += tones(T.r, 25, [-1.1, -0.6, 0, 0, 0.4, 0.8])[ids] * amp; T.depth = 0.6

def gravel(T):
    """Pebbles."""
    ids, seam = cells(T.r, 5, 5, 0.9); T.t += tones(T.r, 25, [-1.1, -0.5, 0.1, 0.6, 1.0])[ids]; T.t[seam & (T.r.random((N, N)) < 0.5)] -= 0.8; T.depth = 0.5

def smooth(T, amp=0.5): ids, _ = cells(T.r, 4, 4, 0.95, 1.3); T.t += tones(T.r, 16, [-0.7, 0, 0, 0.6])[ids] * amp; marks(T, 2, DASH, -0.8 * amp, 1); T.depth = 0.5

def sand(T):
    """Calm and warm: long flat drifts in close tones, and a grain here and there."""
    ids, _ = cells(T.r, 3, 5, 1.0, 2.0); T.t += tones(T.r, 15, [-0.4, 0, 0, 0.4])[ids]
    marks(T, 1, DASH[3:4], -0.7, 1); marks(T, 1, FLECK[2:3], 0.7, 1); T.depth = 0.35

def turf(T, seed=0, amp=1.0):
    """Large soft patches in close greens with a few short blades: rich, but calm from afar."""
    ids, _ = cells(T.r, 3, 3, 1.0); T.t += tones(T.r, 9, [-0.5, 0, 0, 0.45])[ids] * amp
    ids, _ = cells(T.r, 6, 6, 1.0); T.t += tones(T.r, 36, [-0.45, 0, 0, 0, 0, 0.45])[ids] * amp
    blades(T, 5, amp); T.depth = 0.5

def blades(T, n, amp=1.0):
    """Short blades: a light tip, a dark foot."""
    for _ in range(n):
        x, y = T.r.integers(0, 16, 2); T.t[y, x] += 0.9 * amp; T.t[(y + 1) % 16, x] += 0.45 * amp; T.t[(y + 2) % 16, x] -= 0.8 * amp

def more_turf(T, b, which):
    """The other pictures of turf: tufts, flowers, fallen bits, and the side of a low step."""
    i = b["id"]; glow = 0.8 if b.get("light") else None; lit = 0.6 if i == "forest_floor" else 0.8
    if which != "grass_edge": turf(T, 0, 0.8 if which == "grass_b" else 1.0)
    if which == "grass_a":      # thick tufts, light above and dark at the foot
        for x, y in ((3, 4), (10, 2), (7, 10), (13, 12), (1, 13)):
            x += int(T.r.integers(-1, 2)); y += int(T.r.integers(-1, 2))
            for dx, dy, t in ((0, 0, 1.1), (2, 0, 0.8), (1, 1, 0.5), (-1, 1, 0.9), (3, 1, 0.5), (0, 2, -0.5), (1, 2, -1.0), (2, 2, -1.1)): T.t[(y + dy) % 16, (x + dx) % 16] = t * lit * 1.2
    elif which == "grass_b":    # small square flowers
        cols = FLOWERS.get(i, ["#ffffff", "#ffd83a"])
        for k, (x, y) in enumerate(((3, 4), (11, 10), (4, 12))):
            x += int(T.r.integers(-1, 2)); y += int(T.r.integers(-1, 2)); c = cols[k % len(cols)]
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)): T.px(x + dx, y + dy, c, 0, glow); T.used = getattr(T, "used", np.zeros((N, N), bool))
            T.px(x, y, "#f2a52a" if c != "#ffd83a" else "#c8702a", 0, glow); T.used |= np.maximum(np.abs(X - x), np.abs(Y - y)) < 3
    elif which == "grass_c": marks(T, 4, CLOD, 0.2, 1, b["color_side"])      # the soil shows through
    else: T.keep = False; T.t[:] = -0.45; T.t += np.array([0, 0.25, -0.2, 0.1])[(X // 2) % 4]; T.t[:2] = 0.3; marks(T, 6, UP, 0.35, 1, area=Y > 3); marks(T, 4, UP, -1.0, 1, area=Y > 3); T.t[14:] = -1.0

FLOWERS = {"savanna_grass": ["#f0e6b0", "#d98a3a"], "autumn_grass": ["#d8642a", "#e8a83a"], "forest_floor": ["#a8602c", "#c08a3c"], "cold_grass": ["#f2f4fa", "#b8a8e0"], "steppe_grass": ["#f2e8c0", "#c878b0"],
           "jungle_grass": ["#f07a8a", "#f4e080"], "amber_turf": ["#ffe9a8", "#c8503a"], "goldleaf_turf": ["#fff0b0", "#d06a2a"], "bloom_turf": ["#ffb8f0", "#e8d0ff"], "crimson_turf": ["#ffb088", "#f2d8c0"],
           "sky_turf": ["#d8fff4", "#f2e080"], "marsh_turf": ["#c8f0e0", "#e0a8d8"], "blue_moss_turf": ["#d0e8ff", "#a8f0f0"], "rose_turf": ["#ffd8e0", "#fff0d8"], "glow_turf": ["#9affe0", "#e8fff4"], "bloom_grass": ["#f7f3e6", "#f2d24b", "#e07ad0"]}

def grass_side(T, top, deep=False):
    """Turf hangs over the edge in crisp teeth, over plain soil."""
    r = rng(T.r.integers(1 << 30)); base = 7 if deep else 5; x = 0; n = np.zeros(16, int); last = 0
    while x < 16:
        w = int(r.integers(1, 4)); k = int(r.choice([q for q in (0, 1, 2, 3) if q != last])); n[x:x + w] = base - 1 + k; last = k; x += w
    lap = Y < n[None, :]; under = Y == n[None, :]
    soil(T); T.t[under] = -1.6; T.t[np.roll(under, 1, 0) & ~lap & ~under] -= 0.5
    blade = np.array([0.0, 0.3, -0.15, 0.15, -0.3])[r.integers(0, 5, 16)]
    T.put(lap, top, np.where(Y == 0, 0.7, np.where(Y == 1, 0.25, np.where(Y >= n[None, :] - 1, -0.75, -0.2 + blade[None, :]))))

def coral(T): patches(T, 0.3); marks(T, 5, SPOT, -1.0, 1); marks(T, 6, CLOD, 0.9, 1)
def moss(T): patches(T, 0.35, 4, 4); marks(T, 7, FLECK + CLOD[:3], 0.95, 1); marks(T, 5, CLOD, -0.95, 1)
def sponge(T):
    for x, y, q in ((3, 3, 2), (9, 2, 2), (13, 7, 2), (7, 8, 3), (2, 11, 2), (11, 12, 2)): T.t[y:y + q, x:x + q] = -1.5

GROUND = {"gravel": gravel, "clay": smooth, "mud": lambda T: smooth(T, 0.9), "moss_block": moss, "sponge": sponge, "regolith": lambda T: craters(T, 1),
          "silver_dust": lambda T: smooth(T, 0.6), "dark_dust": lambda T: smooth(T, 0.8), "ash": lambda T: smooth(T, 1.0), "cinder": gravel, "coarse_dirt": gravel}

def snow(T):
    """Soft drifts in white and pale blue."""
    ids, _ = cells(T.r, 3, 3, 0.9, 1.4); lv = tones(T.r, 9, [0, 1, 2, 0])[ids]; T.put(lv == 1, T.c * [0.95, 0.975, 1.0]); T.put(lv == 2, T.c * [0.91, 0.955, 1.0]); marks(T, 4, DASH, 0, 1, T.c * [0.84, 0.91, 1.0]); T.depth = 0.35

def ice(T):
    """Large panes, light cracks and one stepped glint."""
    ids, seam = cells(T.r, 3, 3, 0.9, 1.1); T.t += tones(T.r, 9, [0, 0.3, -0.3, 0.12, -0.12])[ids]
    pair = T.r.random((9, 9)) < 0.25; T.t[seam & pair[ids, np.roll(ids, 1, 0)]] = 0.6; T.depth = 0.35
    for i in range(4): T.t[9 - i, 5 + i:7 + i] = 0.7

# ------------------------------------------------------------------ wood
def bark(T, light=False):
    """Long plates of bark in clearly different tones, split by dark grooves."""
    ids, _ = cells(T.r, 4, 3, 0.9, 0.55)
    T.t += tones(T.r, 12, [-0.9, -0.4, 0.1, 0.5, 0.8])[ids]; T.t[ids != np.roll(ids, 1, 1)] -= 1.2; T.t[ids != np.roll(ids, 1, 0)] -= 0.5; T.depth = 0.6

def birch(T):
    T.t += np.array([0.25, 0, -0.2, 0.1])[X // 4]; marks(T, 5, GRAIN[2:3] + GRAIN[5:], -0.4, 1)
    for y, x, rows in ((1, 2, "XXXX/.XX."), (4, 10, ".XXX/XXX."), (8, 1, "XXX/..X"), (9, 8, "XXXXX/.XXX."), (13, 3, ".XXX/XXXX"), (13, 12, "XXX")):
        m = np.zeros((N, N), bool); jj, ii = np.nonzero(drawn(rows)[0]); m[(jj + y) % 16, (ii + x) % 16] = True; T.put(m, "#3a3530")

def bamboo(T):
    T.t += np.choose(X % 4, [0.9, 0.3, -0.3, -1.6]); T.t[(Y + (X // 4) * 5) % 16 == 0] -= 1.5; T.t[(Y + (X // 4) * 5) % 16 == 1] += 0.7

def palm_bark(T):
    q = (Y + (X // 4) % 2) % 5; T.t += np.where(q == 0, 0.6, np.where(q == 4, -0.9, 0))

def rings(T, wood, bark_c):
    d = np.maximum(np.abs(X - 7.5), np.abs(Y - 7.5)).astype(int); T.keep = False
    lv = np.array([-0.9, 0.35, -0.7, 0.3, 0.1, -0.75, 0.35, 0])[d]; T.put(d < 7, wood, lv)
    for x, y in ((11, 4), (12, 4), (4, 11), (3, 11)): T.px(x, y, wood, -0.8)
    T.put(d == 7, bark_c, np.where((X // 3 + Y // 3) % 2 == 0, 0.3, -0.35))

def planks(T):
    """Four broad boards, each in its own tone, with worn stretches, knots and dark joints."""
    row = Y // 4; T.t += np.array([0.35, -0.3, 0.5, -0.15])[row]
    ids, _ = cells(T.r, 3, 4, 0.9, 2.4); T.t += tones(T.r, 12, [-0.45, 0, 0, 0.45])[ids]
    T.t[Y % 4 == 0] += 0.45; T.t[Y % 4 == 3] -= 1.7; T.depth = 0.0
    for i, x in enumerate((11, 4, 13, 7)): T.t[i * 4:i * 4 + 3, x] -= 1.3; T.t[i * 4 + 1, (x + 2) % 16] -= 1.1; T.t[i * 4 + 1:i * 4 + 3, (x + 9) % 16] -= 0.35

def shelf(T):
    planks(T)
    for y in (1, 9):
        T.put((Y >= y) & (Y < y + 6) & (X > 0) & (X < 15), "#2b1f22")
        x = 1
        while x < 15:
            w = int(T.r.integers(1, 4)); hgt = int(T.r.integers(4, 7)); c = ["#a83c36", "#35619a", "#c89a3c", "#4f7f4a", "#6b4a8a", "#d8cbb0"][T.r.integers(6)]
            m = (X >= x) & (X < min(15, x + w)) & (Y >= y + 6 - hgt) & (Y < y + 6)
            T.put(m, c, np.where(X == x, 0.5, -0.3)); T.put(m & (Y == y + 7 - hgt + 1), "#e8d090"); x += w

# Leaves, drawn one by one, with two pointed corners: L the lit half, M the other half, C the heart of a blossom.
LEAFS = {
    "square": ("LLL../LLLM./LLMMM/.MMMM/..MMM", "LLL./LLLM/LMMM/.MMM", "LLLL./LLLMM/.LMMM/..MMM"),
    "small": ("LL./LLM/.MM", "LLL./LLMM/.MMM", "LL/LM/MM"),
    "needle": ("L../LL./LLM/.LM/.MM/..M", "L./LM/LM/.M", "LL./.LM/.LM/..M"),
    "big": ("LLLLL.../LLLLLMM./.LLMMMMM/...MMMMM", "LLLL../LLLLM./LLLMMM/.MMMMM/...MMM"),
    "maple": ("..L../LLLMM/.LMM./.L.M.", "..LL../LLLMMM/.LLMM./.LLMM./.L..M."),
    "bloom": (".LL./LLCM/LCMM/.MM.", ".L./LCM/.M."),
}
COUNT = {"square": 27, "small": 40, "needle": 34, "big": 13, "maple": 22, "bloom": 30}
def leaves(T, kind="square", heart=None):
    """Leaf over leaf, from dark ones deep inside to bright ones in front, with gaps that let the light and the trunk through."""
    T.depth = 0.0; T.keep = False; base = T.c.copy(); T.t[:] = -3.0; T.hole[T.r.random((N, N)) < 0.55] = True; n = COUNT[kind]
    for i, q in enumerate(np.sort(T.r.random(n))):
        x, y = T.r.integers(0, 16, 2); rows = LEAFS[kind][T.r.integers(len(LEAFS[kind]))].split("/"); tone = -2.2 + 3.2 * q
        if kind not in ("maple", "bloom") and T.r.random() < 0.5: rows = [r[::-1] for r in rows]
        w = max(map(len, rows))
        for ch, up in (("L", 0.6), ("M", -0.15), ("C", 0.0)):
            m = np.zeros((N, N), bool); at = [((y + j) % 16, (x + k) % 16) for j, r in enumerate(rows) for k, c in enumerate(r) if c == ch]
            if not at: continue
            m[tuple(np.array(at).T)] = True; T.put(m, heart if ch == "C" and heart and q > 0.72 else base, tone + up)

# ------------------------------------------------------------------ made things
def glass(T):
    T.clear(); f = T.c
    T.put(EDGE == 0, f * 0.45 + np.array([0.36, 0.88, 1.0]) * 0.55, np.where((X == 0) | (Y == 0), 0.6, -0.5))
    for x, y in ((3, 6), (4, 5), (5, 4), (6, 3), (4, 7), (10, 12), (11, 11), (12, 10)): T.px(x, y, f, 1.5)

def tinted(T):
    """A bold frame and wide glints of its colour. The rest is open."""
    T.clear(); T.put(EDGE < 2, T.c, np.where(EDGE == 0, -0.4, 0.4)); q = X + Y; T.put((EDGE > 2) & ((q > 8) & (q < 13) | (q > 14) & (q < 17)), T.c, 0.9)

def metal(T):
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
    """Cut and rubbed smooth: a lit rim, and a quiet sheen across the face."""
    T.t[EDGE > 0] += np.where((X + Y) % 16 < 5, 0.18, np.where((X + Y) % 16 > 11, -0.12, 0.0))[EDGE > 0]
    T.t[0] = 0.95; T.t[:, 0] = 0.55; T.t[15] = -1.2; T.t[:, 15] = -0.75

def panel(T):
    polished(T); T.t[7] -= 1.3; T.t[8] += 0.6
    T.t[8:, 8] -= 1.1; T.t[9:15, 9] += 0.4

def tiles(T):
    ids = Y // 8 * 2 + X // 8; T.t += np.array([0.3, -0.3, -0.2, 0.4])[ids]; T.t[(X % 8 + Y % 8) % 7 == 3] += 0.22
    T.t[(Y % 8 == 0) | (X % 8 == 0)] += 0.4; T.t[(Y % 8 == 7) | (X % 8 == 7)] = -1.35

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
    """Cut faces in clear steps of light, with bright ridges."""
    ids, seam = cells(T.r, 3, 3, 0.95, 0.75); lv = tones(T.r, 9, [-1.1, 0, 0.8, 0.3, -0.5]); T.t += lv[ids] * 0.8
    T.t[~seam & (np.roll(seam, -1, 0) | np.roll(seam, -1, 1))] -= 0.35; pair = T.r.random((9, 9)) < 0.7; ridge = seam & pair[ids, np.roll(ids, 1, 1)]; T.t[ridge] = 1.3
    T.glow[:] = np.clip(glow + lv[ids] * 0.06 + ridge * 0.08, 0.03, 1.0)   # the ridges shine, so the cut stays visible in the dark

def magma(T):
    """Bright melt with a few big patches that begin to cool. Flat, so that a lake of it is one warm surface."""
    T.keep = False; T.put(X >= 0, "#ffb325", 0.0, 0.95); ids, _ = cells(T.r, 3, 3, 0.8, 1.2)
    cool = np.isin(ids, [0, 4, 5]); T.put(cool, "#f57a16", 0.0, 0.7); T.put(cool & np.roll(cool, 1, 0) & np.roll(cool, -1, 0) & np.roll(cool, 1, 1) & np.roll(cool, -1, 1), "#ea6512", 0.0, 0.6)
    marks(T, 3, CLOD, 0, 1, "#ffd965", 1.0, area=~cool)

def fused(T): T.t[(X - Y) % 8 < 2] = 0.8

def ore(T, col, shine, host):
    """Four bold lumps: light corner, dark foot."""
    host(T)
    for x, y, rows in ((2, 1, ".XX./XXXX/XXX."), (10, 3, "XXX./XXXX/.XX."), (4, 9, "XXXX/XXXX/.XXX"), (12, 11, ".XX/XXX/XX."), (0, 6, "XX/X.")):
        s = drawn(rows)[0]; jj, ii = np.nonzero(s); m = np.zeros((N, N), bool); m[(y + jj) % 16, (x + ii) % 16] = True
        low = m & ~np.roll(m, -1, 0); T.over[np.roll(m, 1, 0) & ~m] = np.nan; T.t[np.roll(m, 1, 0) & ~m] = -1.2
        T.put(m, col, np.where(low, -1.0, 0.0), shine); T.put(m & ~low & ~np.roll(m, -1, 1), col, -0.45, shine); T.put(m & ~np.roll(m, 1, 0), col, 0.8, shine); T.put(m & ~np.roll(m, 1, 0) & ~np.roll(m, 1, 1), col, 1.9, shine)

def wool(T):
    """Knitted rows."""
    q = (X + (Y // 2 % 2) * 2) % 4; T.t += np.where(Y % 2 == 0, np.array([0.3, 0.3, -0.1, -0.45])[q], np.array([0.1, 0.1, -0.25, -0.45])[q]); T.depth = 0.4
def awning(T): T.put((X // 4) % 2 == 1, "#f1ead9", np.where(Y > 12, -0.6, 0.1)); T.t[(X % 4 == 0)] += 0.4; T.t[Y > 12] -= 0.7
def hay(T, tied=True):
    T.t += np.array([0, 0.3, -0.25, 0.1, -0.1, 0.3, 0, -0.3])[X // 2]
    marks(T, 6, UP + GRAIN[5:], -0.8, 1); marks(T, 5, UP, 0.8, 1)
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


LEAF = {"spruce_leaves": "needle", "redwood_leaves": "needle", "cypress_leaves": "needle", "palm_leaves": "big", "glowcap_leaves": "big", "gloomcap_leaves": "big", "cherry_leaves": "bloom", "bamboo_leaves": "big", "birch_leaves": "small", "maple_leaves": "maple", "crimson_leaves": "maple",
        "duskwood_leaves": "square", "station_blossom": "bloom", "goldleaf_leaves": "small", "acacia_leaves": "small", "glassleaf_leaves": "big", "skyblossom_leaves": "bloom", "wild_leaves": "square"}
FLOWERY = {"bloom_grass": ["#f7f3e6", "#f2d24b", "#e07ad0"], "rose_turf": ["#ffc0cc", "#8a3a58"], "glow_turf": ["#9affe0", "#e8fff4"]}
HOST = {"#7d7d80": ROCK["stone"], "#5d4679": ROCK["violet_stone"], "#a35f42": lambda T: boulder(T, 0.8, -1.2), "#80838b": lambda T: stone(T, 0.5, 0.2), "#3a3335": ROCK["ash_rock"], "#78b0dc": ice,
        "#4c5058": ROCK["slate"], "#d9b26a": ROCK["sandstone"], "#a8502c": ROCK["red_rock"], "#cfc7ae": ROCK["limestone"], "#a4553a": ROCK["rust_rock"], "#9a91b4": ROCK["limestone"], "#454058": ROCK["slate"]}
HOST = {vivid(k, .55): v for k, v in HOST.items()}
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
            for c in FLOWERY[i][:2]: marks(T, 1, CLOD[:1], 0, 1, c, 0.8 if b.get("light") else None)
    elif pat == "grass_side": T = Tile(b["color_side"], i + "." + pat); grass_side(T, b["color_top"], b["color_side"] == vivid("#9c5a34", .55) or i == "forest_floor")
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
        T.t += np.choose(X % 4, [0.35, 0.35, -0.1, -0.9])
        for x, y in ((1, 3), (5, 8), (9, 2), (13, 11), (1, 12), (9, 13), (13, 5)): T.px(x, y, "#f3efc8", 0.4)
    elif i in ("glowcap_leaves", "gloomcap_leaves"):   # a mushroom's cap: smooth, with pale shining spots
        patches(T, 0.35); marks(T, 4, CLOD, -0.6, 1); T.glow[:] = 0.04
        for x, y, w, h in ((2, 2, 3, 3), (9, 1, 2, 2), (12, 6, 3, 3), (5, 8, 4, 3), (1, 12, 2, 2), (10, 12, 3, 2)):
            m = (X >= x) & (X < x + w) & (Y >= y) & (Y < y + h); T.put(m, "#c8fbff", np.where(Y == y, 0.5, -0.2), 0.6)
    elif pat == "leaves":
        leaves(T, LEAF.get(i, "square"), {"cherry_leaves": "#e0487a", "skyblossom_leaves": "#ffd9ee", "station_blossom": "#f6d860"}.get(i))
        if b.get("light"): lum = np.nan_to_num(T.over).mean(2); T.glow = np.where(lum > np.percentile(lum[lum > 0], 70), 0.38, 0.05)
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
    elif pat == "ore": ore(T, b["ore_color"], 0.5 if b.get("light") else (0.0 if i.endswith("coal_ore") else 0.05), HOST[b["color"]])   # metal and gems glint a little in the dark
    elif pat == "plant":
        import plant_art, farm_art, aeris_art   # farm_art adds the crops and saplings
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
    """What farm.py and aeris.py add to the blocks or items."""
    out = []
    for part in ("farm", "aeris"):
        p = os.path.join(os.path.dirname(ROOT), f"game/project/data/{kind}.{part}.json")
        if os.path.exists(p): out += json.load(open(p))[kind]
    return out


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
