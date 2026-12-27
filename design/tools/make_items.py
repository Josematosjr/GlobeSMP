#!/usr/bin/env python3
"""Builds a small block model for every item that is not a block, and for every plant, and takes its picture.
Usage: make_items.py --part ships     paints only the items of game/project/data/items.ships.json, into items.ships.art.map next to it
       make_items.py [sheet.png]      needs design/data/*.json and design/maps/blocks.art (make_textures.py)
Writes design/maps/items.art: for each item the faces to draw in a hand, and a 64x64 picture for the menus.

A model is a grid of 16x16x16 coloured cells: x to the right, y up, z towards the viewer. Most items start as a
drawing (one letter per cell) that gets a thickness; vehicles and some gear are put together from boxes."""
import json, os, sys, zlib
import numpy as np
from make_textures import ROOT, face, farm, rgb, rng, shade, town_blocks

N = 16


class Model:
    def __init__(self, key):
        self.c = np.zeros((N, N, N, 3)); self.on = np.zeros((N, N, N), bool); self.r = rng("item", key)

    def cell(self, x, y, z, c, t=0.0):
        if 0 <= x < N and 0 <= y < N and 0 <= z < N:
            self.c[x, y, z] = shade(rgb(c) if isinstance(c, str) else c, np.array(t)); self.on[x, y, z] = True

    def box(self, x, y, z, w, h, d, c, t=0.0, worn=0.25):
        """A box in one flat colour with a lighter top and a darker foot."""
        for i in range(w):
            for j in range(h):
                for k in range(d):
                    self.cell(x + i, y + j, z + k, c, t + (0.5 if j == h - 1 and h > 1 else 0) - (0.4 if j == 0 and h > 2 else 0))

    def cut(self, x, y, z, w, h, d): self.on[x:x + w, y:y + h, z:z + d] = False

    def drawing(self, rows, pal, thick):
        """rows from top to bottom. pal: letter -> (colour, tone). thick: letter -> cells deep."""
        self.drawn = True
        rows = [r for r in rows.split("\n") if r.strip()]
        w, h = 16, len(rows); ox, oy = (N - w) // 2, (N - h) // 2
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in ". " : continue
                c, t = pal[ch]; d = thick.get(ch, thick.get("", 2)); z0 = 8 - (d + 1) // 2
                for z in range(z0, z0 + d): self.cell(ox + i, N - 1 - oy - j, z, c, t - (0.35 if z == z0 and d > 2 else 0))

    def ball(self, cx, cy, cz, rx, ry, rz, c, soft=0.35, lumpy=0.0):
        ph = self.r.random(3) * 6
        for x in range(N):
            for y in range(N):
                for z in range(N):
                    u, v, w = (x + .5 - cx) / rx, (y + .5 - cy) / ry, (z + .5 - cz) / rz
                    if u * u + v * v + w * w < 1 + lumpy * np.sin(x * 0.75 + ph[0]) * np.sin(y * 0.8 + ph[1]) * np.sin(z * 0.7 + ph[2]):
                        self.cell(x, y, z, c, 0.7 if v - u * 0.4 > 0.45 else (-0.7 if v - u * 0.4 < -0.5 else 0))   # three flat steps

    def faces(self):
        """Outside faces: (side, x, y, z, length, colour), joined in rows where the colour is the same."""
        out = []; q = np.round(np.clip(self.c, 0, 1) * 255).astype(np.uint8); pad = np.pad(self.on, 1)
        for f, (dx, dy, dz) in enumerate(((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))):
            vis = self.on & ~pad[1 + dx:N + 1 + dx, 1 + dy:N + 1 + dy, 1 + dz:N + 1 + dz]
            seen = np.zeros_like(vis); ax = 1 if f < 2 else 0        # join upwards on the sides, sideways elsewhere
            for x, y, z in np.argwhere(vis):
                if seen[x, y, z]: continue
                p = [x, y, z]; n = 0
                while p[ax] < N and vis[tuple(p)] and not seen[tuple(p)] and (q[tuple(p)] == q[x, y, z]).all(): seen[tuple(p)] = True; p[ax] += 1; n += 1
                out.append((f, x, y, z, n, *q[x, y, z]))
        return out


# ------------------------------------------------------------------ drawings
DRAW = {
"key": """
................
.........HHHH...
........HLLLHH..
........HL..HH..
........HL..HH..
........HHHHHD..
.........HHHD...
........HH......
.......HH.......
......HH........
.....HH.........
....HHDH........
...HH..DH.......
..HHDH..........
..HD.DH.........
................
""",
"pickaxe": """
....LLLLLL......
...LHHHHHHLL....
..HHHDDDDHHHL...
.HD......sSHHL..
.........SsDHHL.
........Ss..DHH.
.......Ss....HH.
......Ss.....HH.
.....Ss......HD.
....Ss.......H..
...Ss...........
..Ss............
.Ss.............
.s..............
""", "axe": """
.....LLL........
...LLHHHLL......
..LHHHHHHHSs....
.LHHHHHHHSsHH...
.LHHHHHHSsHHH...
.LHHHHHSsHHD....
.LHHHHDDDHD.....
.LHHHD.Ss.......
..HHD.Ss........
..DD.Ss.........
....Ss..........
...Ss...........
..Ss............
.Ss.............
.s..............
""", "shovel": """
...........LLL..
..........LHHHL.
.........LHHHHH.
.........HHHHHD.
.........SHHHD..
........SsDDD...
.......Ss.......
......Ss........
.....Ss.........
....Ss..........
...Ss...........
..Ss............
.SSs............
.Ss.............
""", "sword": """
.............LL.
............LHHD
...........LHHD.
..........LHHD..
.........LHHD...
........LHHD....
.......LHHD.....
......LHHD......
.CC..LHHD.......
.CCCLHHD........
..CCCHD.........
...CCC..........
..SsCCC.........
.Ss..CC.........
CC..............
CC..............
""", "stick": """
............Ss..
...........Ss...
..........Ss....
.........SSs....
........Ss......
.......Ss.......
......Ss........
.....SSs........
....Ss..........
...Ss...........
..Ss............
""", "paper": """
...LLLLLLLL.....
...LHHHHHHLD....
...LHKKKHHHLL...
...LHHHHHHHHH...
...LHKKKKKKHH...
...LHHHHHHHHH...
...LHKKKKHHHH...
...LHHHHHHHHH...
...LHKKKKKHHH...
...LHHHHHHHHH...
...LHHHHHCCHH...
...DDDDDDDDDD...
""", "hide": """
..HH......HH....
.LHHHHLLLHHHH...
..HHHHHHHHHD....
..LHHHDHHHHD....
...HHHHHHHH.....
..LHHHHHHHHD....
..LHHDHHHHHD....
..HHHHHHDHHH....
.LHHHHHHHHHHD...
.HHHD.HH.HHHD...
..DD......DD....
""", "sheaf": """
.L..H..L..H.L...
LHL.LH.HL.LHHL..
HLH.HHLHH.HLHH..
LHH.HLHHLHHHLH..
.HLHHHHLHHHLH...
..HHLHHHHHHH....
...HHHHLHHH.....
....CCCCCC......
....CcccCC......
....HHHHHH......
...HLHHHDHH.....
...HHHDHHHD.....
..HHDHHHDHHD....
""", "seeds": """
......LH........
......HHD.......
..LH...D..LH....
..HHD....LHHD...
...D..LH..DD....
.....LHHD.......
..LH..HD...LH...
.LHHD....LHHHD..
..DD..LH..DDD...
.....LHHD.......
......DD........
""", "meat": """
..........WW....
.........WWWW...
.........WWW....
.......ssW......
.....HHHs.......
...LHHHHHD......
..LHHHLHHD......
.LHHHHHHHD......
.LHHHLHHHD......
.LHHHHHHD.......
..HHHHDD........
...DDD..........
""", "fish": """
.......DD.......
......HHHD......
D...LLHHHHHH....
HD.LHHHHHHHHHH..
HHHHHHDHHHHKHHH.
HHLLLLLLLLHHHH..
HD.LLLLLLLLLL...
D....LLLLLL.....
.......DD.......
""", "star": """
.......L........
......LHL.......
......LHH.......
.....LHHHD......
.LLLLHHWHHHHHH..
..LHHHWWWHHHD...
...LHHHWHHHD....
....HHHHHHD.....
....LHHHHHD.....
...LHHDDHHHD....
...HHD...DHH....
..HD.......DD...
""", "kelp": """
...HH....L......
..LHH...HH......
..LHHD.LHHD.....
...HHDLHHD......
..LHHDLHHD.HH...
..LHHDHHD.LHD...
...HHHHHDLHHD...
...LHHHHLHHD....
....HHHHHHD.....
....CCCCCC......
....HHHHHH......
...HHD.HHD......
...HD...HD......
""", "circuit": """
.HHHHHHHHHHHHH..
.HWHWHWHWHWHWH..
.HHHHHHHHHHHHH..
.HCCCHKKKKHCHH..
.HHHCHKLLKHCCH..
.HWHCCKLLKHHCH..
.HHHHHKKKKCCCH..
.HCCCHHCHHHHHH..
.HCHCCCCHHWWHH..
.HCHHHHHHHWWHH..
.HCCCCCCCHHHHH..
.HDWDWDWDWDWDH..
""", "wire": """
...LHHHHHHD.....
..LHDDDDDDHD....
.LHDLHHHHDDHD...
.HDLHD..HHDHD...
.HDHD....HDHD...
.HDHD....HDHD...
.HDHHD..LHDHD...
.HHDHHHHHDHHD...
..HHDDDDDHHD....
...HHHHHHHDHH...
..........DDHC..
............CC..
""", "plate": """
.LLLLLLLLLLLLLD.
.LHHHHHHHHHHHHD.
.LHKHHHHHHHHKHD.
.LHHHHHHHHHHHHD.
.LHHDDDDDDDDHHD.
.LHHDHHHHHHLHHD.
.LHHDHHHHHHLHHD.
.LHHDHHHHHHLHHD.
.LHHLLLLLLLLHHD.
.LHHHHHHHHHHHHD.
.LHKHHHHHHHHKHD.
.LHHHHCCCCHHHHD.
.DDDDDDDDDDDDDD.
""", "shieldplate": """
.LLLLLLLLLLLLLL.
.LHHHHDLHHHHHD..
.LHHHHDLHHHHHD..
.DDDDDDDDDDDDDD.
.LHDLHHHHHDLHHD.
.LHDLHHHHHDLHHD.
.DDDDDDDDDDDDDD.
.LHHHHDLHHHHHHD.
.LHHHHDLHHHHHHD.
.DDDDDDDDDDDDDD.
..LDLHHHHHDLHD..
..LDLHHHHHDLHD..
...DDDDDDDDDD...
""", "berries": """
....G...GG......
.....GG.G.......
......GGG.......
...LH..G.LH.....
..LHHD.GLHHD....
..HHHDLHHHHD....
...DDLHHD.LH....
....LHHHDLHHD...
.LH..DDD.HHHD...
LHHD.LHHD.DD....
HHHDLHHHD.......
.DD..HHD........
""", "cherries": """
........GGG.....
.......GGGGG....
......GsGGG.....
.....s.s........
....s...s.......
...s....s.......
..LHH...s.......
.LHHHH..LHH.....
.LHHHHDLHHHH....
.HHHHHDLHHHHD...
..HHDD.HHHHHD...
........HHDD....
"""}


def pal(c, wood="#8a5f36", accent="#e0a33a"):
    return {"H": (c, 0), "L": (c, 1.5), "D": (c, -1.7), "S": (wood, 0.4), "s": (wood, -1.2), "C": (accent, 0.3), "c": (accent, -1), "W": ("#f3ead6", 0.2), "K": ("#2b2a36", 0), "G": ("#5b9038", 0.2)}


def lump(m, c, n=5):
    m.ball(8, 6, 8, 5.4, 4.6, 5, c, 0.7, 0.3)

def rawore(m, c):
    m.ball(8, 6.5, 8, 5.6, 4.8, 5, "#85808e", 0.7, 0.25)
    pts = np.argwhere(m.on)
    for x, y, z in ((10, 9, 11), (5, 8, 11), (8, 4, 12), (12, 6, 9), (6, 10, 8), (3, 5, 8), (9, 10, 6), (11, 3, 10)):
        p = pts[np.argmin(((pts - (x, y, z)) ** 2).sum(1))]
        for d in ((0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0)):
            q = p + d
            if (q < 16).all(): m.cell(*q, c, 0.9 if d[1] else 0.1)

def ingot(m, c, brick=False):
    if brick: m.box(2, 4, 5, 12, 5, 6, c); return
    for y, (x0, z0) in enumerate(((1, 4), (1, 4), (2, 5), (2, 5), (3, 6))): m.box(x0, 5 + y, z0, 16 - 2 * x0, 1, 16 - 2 * z0, c, (-0.9, -0.3, 0.1, 0.3, 1.0)[y], 0.15)
    m.box(6, 9, 7, 4, 1, 2, c, -0.2, 0)

def crystals(m, c, spec, core="#ffffff"):
    for x, z, w, y0, h in spec:
        for y in range(h):
            k = max(1, min(w, h - y)) if y > h - w - 1 else w
            o = (w - k) // 2
            for i in range(k):
                for j in range(k): m.cell(x + o + i, y0 + y, z + o + j, c, (1.6 if i == 0 else (-0.8 if i == k - 1 and k > 1 else 0.2)) + 0.09 * (y - h / 2) + (0.4 if j == k - 1 else 0))

def octa(m, c):
    for y in range(14):
        r = 5.6 * (1 - abs(y - 7.5) / 7.4)
        for x in range(N):
            for z in range(N):
                if abs(x + .5 - 8) + abs(z + .5 - 8) * 0.9 < r + 0.8: m.cell(x, 1 + y, z, c, (1.3 if x < 7 else -0.5) + (0.7 if y > 7 else -0.4) + (0.6 if x == 7 else 0))

def dye(m, c):
    """A little clay bowl heaped with powder."""
    for y, r in ((2, 3.2), (3, 4.4), (4, 5.2), (5, 5.6)):
        for x in range(N):
            for z in range(N):
                d = np.hypot(x + .5 - 8, z + .5 - 8)
                if d < r: m.cell(x, y, z, "#a5744f", (0.7 if y == 5 else -0.3) - (0.5 if y == 2 else 0))
    for y, r in ((5, 4.6), (6, 4.3), (7, 3.3), (8, 2.1), (9, 1.0)):
        for x in range(N):
            for z in range(N):
                if np.hypot(x + .5 - 8, z + .5 - 8) < r: m.cell(x, y, z, c, 0.2 * (y - 6) + [0, 0.4, -0.4][m.r.integers(3)])

def bowl(m, c, bits, wood="#8a5f36"):
    for y, r in ((2, 3.4), (3, 5.0), (4, 6.0), (5, 6.6), (6, 7.0), (7, 7.0)):
        for x in range(N):
            for z in range(N):
                d = np.hypot(x + .5 - 8, z + .5 - 8)
                if d < r and (y < 6 or d > 5.8): m.cell(x, y, z, wood, (0.8 if y == 7 else 0) - (0.6 if y == 2 else 0) + [0, 0.3, -0.3][(x // 2 + z // 3) % 3])
                elif d < r and y == 6: m.cell(x, y, z, c, [0, 0.4, -0.3, 0][m.r.integers(4)])
    for i, (x, z) in enumerate(((5, 6), (9, 5), (7, 10), (11, 9), (4, 9), (8, 7), (10, 11))): m.box(x, 6, z, 2, 2, 2, bits[i % len(bits)], 0, 0.2)

def loaf(m, c):
    for x in range(1, 15):
        k = 1 if x in (1, 14) else 0
        for y in range(3 + k, 11 - k):
            for z in range(4 + k, 12 - k):
                if y > 8 - k and z in (4 + k, 11 - k): continue
                m.cell(x, y, z, c, 0.9 if y == 10 - k else (-1.4 if y == 3 + k else [0, 0.3, -0.3][(x // 2 + z // 2) % 3]))
    for x in (4, 7, 10): m.box(x, 10, 5, 1, 1, 6, "#f3d9a0", 0, 0)

def pie(m, c):
    for y, r in ((3, 5.4), (4, 6.0), (5, 6.6), (6, 7.0)):
        for x in range(N):
            for z in range(N):
                d = np.hypot(x + .5 - 8, z + .5 - 8)
                if d < r: m.cell(x, y, z, "#d9a55c" if d > 5.4 or y < 6 else c, (0.7 if y == 6 else -0.4) + (0.4 if (x + z) % 3 == 0 else 0))
    for k in (4, 7, 10): m.box(2, 7, k, 12, 1, 1, "#e6bb74", 0, 0.2); m.box(k, 7, 2, 1, 1, 12, "#d9a55c", 0, 0.2)
    for x in range(N):
        for z in range(N):
            if np.hypot(x + .5 - 8, z + .5 - 8) > 6.8: m.on[x, 7, z] = False

def round_fruit(m, c, stem=True, leaf=True):
    m.ball(8, 6.5, 8, 5.4, 5.2, 5.4, c, 0.25)
    m.on[7:9, 11:13, 7:9] = False
    if stem: m.box(7, 10, 7, 1, 4, 1, "#6b4a2e", 0, 0)
    if leaf: m.box(8, 12, 7, 4, 1, 2, "#5b9038", 0.5, 0)

def cell(m, c):
    for y0, h, r, col, t in ((1, 2, 4.6, "#5a5762", 0), (3, 9, 3.8, c, 0.3), (12, 2, 4.6, "#5a5762", 0.6), (14, 1, 2.2, "#b9b4b2", 0.4)):
        for x in range(N):
            for z in range(N):
                d = np.hypot(x + .5 - 8, z + .5 - 8)
                if d < r:
                    for y in range(y0, y0 + h): m.cell(x, y, z, col, t + (0.9 if x < 7 and col == c else 0) - (0.7 if x > 9 else 0) + (0.8 if y == y0 + h - 1 and col != c else 0))
    for x, z in ((4, 4), (11, 4), (4, 11), (11, 11)): m.box(x, 2, z, 1, 11, 1, "#8e8a94", 0.4, 0.2)

def bottle(m, c):
    for y0, h, r in ((1, 8, 4.4), (9, 1, 3.4), (10, 2, 1.8)):
        for x in range(N):
            for z in range(N):
                if np.hypot(x + .5 - 8, z + .5 - 8) < r:
                    for y in range(y0, y0 + h): m.cell(x, y, z, c, (1.4 if x == 5 else 0) - (0.8 if x > 10 else 0) + 0.08 * y)
    m.box(6, 12, 6, 4, 2, 4, "#a5744f", 0.2); m.box(4, 3, 11, 8, 4, 2, "#f2ead6", 0, 0); m.box(6, 4, 12, 4, 2, 1, "#c8502c", 0, 0)

def torus(m, c):
    for x in range(N):
        for y in range(N):
            for z in range(N):
                d = np.hypot(np.hypot(x + .5 - 8, y + .5 - 8) - 4.9, z + .5 - 8)
                if d < 1.9: m.cell(x, y, z, c, (1.0 if y > 8 else -0.4) * (0.8 if z > 7 else 0.2) + [0, 0.3][(x + y) % 2])

def tray(m, c):
    m.box(1, 3, 3, 14, 2, 10, "#b9b4b2"); m.cut(2, 4, 4, 12, 1, 8)
    m.box(2, 4, 4, 5, 3, 4, c); m.box(8, 4, 4, 5, 2, 3, "#e6a24a"); m.box(8, 4, 8, 2, 3, 3, "#d8343a"); m.box(11, 4, 8, 2, 2, 3, "#e8d090"); m.box(3, 4, 9, 3, 2, 2, "#5b9038")

def core(m, c):
    m.box(2, 1, 2, 12, 2, 12, "#5a5762"); m.box(2, 13, 2, 12, 2, 12, "#5a5762")
    for x, z in ((2, 2), (12, 2), (2, 12), (12, 12)): m.box(x, 3, z, 2, 10, 2, "#8e8a94")
    m.ball(8, 8, 8, 4.3, 4.6, 4.3, c, 0.5); m.ball(8, 8, 8, 2, 2, 2, "#ffffff"); m.box(7, 3, 7, 2, 1, 2, "#e07a2c"); m.box(7, 12, 7, 2, 1, 2, "#e07a2c"); m.box(6, 14, 6, 4, 1, 4, "#e07a2c", 0.4)

def podcore(m, c):
    m.box(1, 2, 3, 14, 11, 10, "#5a5762"); m.box(2, 13, 4, 12, 1, 8, "#8e8a94", 0.4)
    m.box(3, 5, 12, 6, 6, 2, "#1d2463", 0, 0); m.box(4, 7, 13, 4, 1, 1, c, 0.8, 0); m.box(4, 9, 13, 3, 1, 1, c, 0.8, 0); m.box(4, 6, 13, 2, 1, 1, c, 0.3, 0)
    m.box(10, 8, 12, 3, 3, 2, "#e07a2c"); m.box(10, 4, 12, 3, 2, 2, "#b9b4b2")

def helmet(m, c):
    m.box(3, 2, 3, 10, 10, 10, c); m.box(4, 12, 4, 8, 1, 8, c, 0.6); m.box(2, 5, 5, 1, 4, 5, "#e07a2c"); m.box(13, 5, 5, 1, 4, 5, "#e07a2c")
    m.box(4, 4, 12, 8, 6, 2, "#2a5f96", 0.2, 0.3); m.box(5, 8, 13, 3, 1, 1, "#bfefff", 0.6, 0); m.box(4, 10, 12, 8, 1, 2, c, -0.6); m.box(3, 1, 3, 10, 1, 10, "#5a5762")

def suit(m, c):
    m.box(4, 7, 6, 8, 7, 4, c); m.box(1, 8, 6, 3, 6, 4, c, -0.2); m.box(12, 8, 6, 3, 6, 4, c, -0.4); m.box(1, 6, 6, 3, 2, 4, "#5a5762"); m.box(12, 6, 6, 3, 2, 4, "#5a5762")
    m.box(4, 2, 6, 3, 5, 4, c, -0.1); m.box(9, 2, 6, 3, 5, 4, c, -0.3); m.box(4, 0, 6, 3, 2, 5, "#5a5762"); m.box(9, 0, 6, 3, 2, 5, "#5a5762"); m.box(4, 6, 6, 8, 1, 4, "#e07a2c", 0, 0)
    m.box(6, 9, 10, 4, 3, 1, "#1d2463", 0, 0); m.box(7, 10, 11, 2, 1, 1, "#5ce1ff", 0.6, 0); m.box(5, 14, 6, 6, 1, 4, "#8e8a94")

def tank(m, c):
    for cx in (5, 11):
        for x in range(N):
            for z in range(N):
                d = np.hypot(x + .5 - cx, z + .5 - 8)
                for y in range(1, 13):
                    if d < (2.9 if 1 < y < 12 else 2.0): m.cell(x, y, z, c if y not in (4, 9) else "#5a5762", (0.8 if x < cx - 1 else 0) - (0.7 if x > cx else 0))
    m.box(4, 13, 7, 8, 1, 2, "#8e8a94"); m.box(7, 14, 7, 2, 1, 2, "#e07a2c"); m.box(6, 5, 6, 4, 5, 4, "#5a5762")

def strawhat(m, c):
    for y, r in ((4, 7.6), (5, 7.0), (6, 4.6), (7, 4.4), (8, 4.2), (9, 3.4)):
        for x in range(N):
            for z in range(N):
                d = np.hypot(x + .5 - 8, z + .5 - 8)
                if d < r: m.cell(x, y, z, c if y != 6 else "#c8502c", 0.5 * ((x + z + y) % 2) - (0.4 if y == 4 else 0) + 0.1 * (y - 5))

def book(m, c):
    m.box(2, 3, 4, 12, 10, 1, c); m.box(2, 3, 10, 12, 10, 1, c, 0.2); m.box(2, 3, 5, 1, 10, 5, c, -0.4); m.box(3, 4, 5, 10, 8, 5, "#efe6cc", 0, 0.3)
    m.box(4, 5, 11, 8, 1, 1, "#e3b04b", 0, 0); m.box(4, 10, 11, 8, 1, 1, "#e3b04b", 0, 0); m.box(6, 7, 11, 4, 2, 1, "#e3b04b", 0.3, 0)

HULL, DARK, TRIM, LIGHT = "#d3cfcd", "#5a5762", "#e07a2c", "#5ce1ff"
def wren(m, c):
    m.box(6, 5, 1, 4, 4, 13, HULL); m.box(7, 5, 14, 2, 3, 2, HULL, -0.2); m.box(6, 8, 7, 4, 2, 5, "#2a5f96", 0.4, 0.3); m.box(1, 5, 3, 5, 1, 6, HULL, 0.2); m.box(10, 5, 3, 5, 1, 6, HULL, -0.2)
    m.box(0, 5, 2, 2, 3, 7, DARK); m.box(14, 5, 2, 2, 3, 7, DARK); m.box(0, 6, 1, 2, 1, 1, LIGHT, 0.6, 0); m.box(14, 6, 1, 2, 1, 1, LIGHT, 0.6, 0); m.box(6, 4, 3, 4, 1, 8, DARK); m.box(7, 9, 1, 2, 3, 4, TRIM); m.box(3, 6, 4, 2, 1, 4, TRIM, 0.2, 0); m.box(11, 6, 4, 2, 1, 4, TRIM, 0, 0)
def heron(m, c):
    m.box(5, 4, 1, 6, 6, 12, HULL); m.box(6, 4, 13, 4, 4, 2, HULL, -0.2); m.box(5, 9, 9, 6, 2, 3, "#2a5f96", 0.4, 0.3); m.box(0, 5, 2, 5, 2, 7, HULL); m.box(11, 5, 2, 5, 2, 7, HULL, -0.3); m.box(0, 4, 1, 3, 4, 8, DARK); m.box(13, 4, 1, 3, 4, 8, DARK)
    m.box(0, 5, 0, 3, 2, 1, LIGHT, 0.6, 0); m.box(13, 5, 0, 3, 2, 1, LIGHT, 0.6, 0); m.box(5, 10, 2, 6, 2, 5, "#e8b93a"); m.box(6, 5, 0, 4, 3, 1, LIGHT, 0.4, 0); m.box(5, 3, 2, 6, 1, 9, DARK); m.box(3, 7, 3, 2, 1, 5, TRIM, 0, 0); m.box(11, 7, 3, 2, 1, 5, TRIM, 0, 0)
def pelican(m, c):
    m.box(3, 3, 1, 10, 8, 10, HULL); m.box(4, 3, 11, 8, 6, 3, HULL, -0.1); m.box(5, 4, 14, 6, 3, 2, DARK); m.box(4, 8, 11, 8, 2, 2, "#2a5f96", 0.4, 0.3); m.box(0, 4, 1, 3, 5, 9, DARK); m.box(13, 4, 1, 3, 5, 9, DARK); m.box(0, 5, 0, 3, 3, 1, LIGHT, 0.6, 0); m.box(13, 5, 0, 3, 3, 1, LIGHT, 0.6, 0)
    m.box(3, 11, 2, 10, 1, 3, TRIM); m.box(3, 11, 7, 10, 1, 3, TRIM); m.box(5, 11, 5, 6, 2, 2, DARK); m.box(4, 2, 2, 2, 1, 8, DARK); m.box(10, 2, 2, 2, 1, 8, DARK); m.box(13, 9, 3, 1, 1, 5, TRIM, 0, 0)
def rover(m, c):
    m.box(3, 5, 1, 10, 3, 14, HULL); m.box(4, 8, 3, 8, 3, 7, HULL, 0.2); m.box(4, 8, 10, 8, 2, 1, "#2a5f96", 0.4, 0.3); m.box(12, 8, 4, 1, 2, 5, "#2a5f96", 0.2, 0.2); m.box(3, 8, 4, 1, 2, 5, "#2a5f96", 0.4, 0.2); m.box(4, 11, 4, 8, 1, 5, DARK); m.box(5, 12, 5, 1, 3, 1, DARK, 0.4); m.box(4, 14, 5, 3, 1, 1, TRIM)
    for z in (1, 6, 11):
        for x in (1, 12): m.box(x, 1, z, 3, 4, 4, "#2f2e3a", 0, 0.4); m.box(x if x < 5 else x + 2, 2, z + 1, 1, 2, 2, "#b9b4b2", 0, 0)
    m.box(3, 6, 15, 2, 1, 1, "#ffd27a", 0.6, 0); m.box(11, 6, 15, 2, 1, 1, "#ffd27a", 0.6, 0); m.box(6, 7, 11, 4, 1, 3, TRIM, 0, 0)
def otter(m, c):
    m.box(4, 3, 1, 8, 7, 12, c); m.box(5, 4, 13, 6, 5, 2, c, 0.2); m.box(5, 5, 14, 6, 3, 2, "#bfefff", 0.2, 0.3); m.box(6, 10, 4, 4, 3, 5, "#2f7f96"); m.box(7, 13, 6, 1, 2, 1, DARK); m.box(3, 6, 2, 1, 1, 9, TRIM); m.box(12, 6, 2, 1, 1, 9, TRIM); m.box(1, 5, 3, 3, 1, 3, DARK); m.box(12, 5, 3, 3, 1, 3, DARK); m.box(6, 5, 0, 4, 3, 1, DARK); m.box(5, 2, 3, 6, 1, 8, DARK); m.box(5, 4, 15, 1, 1, 1, "#ffd27a", 0.6, 0); m.box(10, 4, 15, 1, 1, 1, "#ffd27a", 0.6, 0)
def hovercraft(m, c):
    m.box(2, 1, 1, 12, 3, 14, "#2f2e3a", 0.1, 0.3); m.box(1, 1, 3, 14, 3, 10, "#2f2e3a", 0.1, 0.3); m.box(2, 4, 2, 12, 1, 12, DARK, 0.2)
    m.box(5, 5, 11, 6, 2, 3, c); m.box(4, 5, 9, 8, 3, 3, c, 0.2); m.box(7, 8, 10, 2, 1, 2, "#b9b4b2"); m.box(4, 5, 4, 8, 3, 5, HULL); m.box(5, 8, 5, 6, 2, 4, "#2a5f96", 0.4, 0.3); m.box(5, 10, 4, 6, 1, 4, HULL, 0.2); m.box(5, 8, 4, 6, 2, 1, HULL)
    m.box(2, 5, 5, 2, 2, 7, HULL); m.box(12, 5, 5, 2, 2, 7, HULL); m.box(4, 6, 14, 1, 1, 1, "#ffd27a", 0.6, 0); m.box(11, 6, 14, 1, 1, 1, "#ffd27a", 0.6, 0)
    for x in (2, 9):
        m.box(x, 5, 1, 5, 1, 2, DARK); m.box(x, 11, 1, 5, 1, 2, c); m.box(x, 6, 1, 1, 5, 2, HULL); m.box(x + 4, 6, 1, 1, 5, 2, HULL); m.box(x + 2, 6, 1, 1, 5, 1, TRIM); m.box(x + 1, 8, 1, 3, 1, 1, "#b9b4b2")
def gull(m, c):
    m.box(3, 2, 0, 10, 1, 12, "#2f7f96"); m.box(2, 3, 0, 12, 2, 12, HULL); m.box(3, 3, 12, 10, 2, 2, HULL); m.box(5, 3, 14, 6, 2, 2, HULL); m.box(2, 5, 0, 1, 1, 12, TRIM); m.box(13, 5, 0, 1, 1, 12, TRIM); m.box(3, 5, 12, 2, 1, 2, TRIM); m.box(11, 5, 12, 2, 1, 2, TRIM); m.box(5, 5, 14, 6, 1, 2, TRIM); m.box(3, 5, 0, 10, 1, 12, "#b07a48", 0.2); m.box(5, 5, 12, 6, 1, 2, HULL)
    m.box(4, 6, 2, 8, 2, 2, "#3f6f9a"); m.box(6, 6, 8, 4, 2, 2, DARK); m.box(3, 6, 10, 10, 3, 1, "#7fd0ff", 0.3, 0.3); m.box(1, 2, 0, 2, 4, 2, DARK); m.box(13, 2, 0, 2, 4, 2, DARK)
    m.box(3, 6, 4, 1, 5, 1, DARK); m.box(12, 6, 4, 1, 5, 1, DARK); m.box(3, 9, 10, 1, 2, 1, DARK); m.box(12, 9, 10, 1, 2, 1, DARK); m.box(2, 11, 3, 12, 1, 9, HULL, 0.2); m.box(3, 12, 5, 10, 1, 1, TRIM)
def landingpad(m, c):
    m.box(0, 4, 0, 16, 2, 16, DARK, 0.1, 0.4); m.box(1, 6, 1, 14, 1, 14, "#8d8792", 0.1, 0.3)
    for x in range(16):
        for z in range(16):
            r = ((x - 7.5) ** 2 + (z - 7.5) ** 2) ** 0.5
            if 5.2 < r < 6.6 and x not in (7, 8) and z not in (7, 8): m.box(x, 6, z, 1, 1, 1, TRIM, 0, 0)
    m.box(5, 6, 5, 1, 1, 6, "#e8e4e2", 0, 0); m.box(10, 6, 5, 1, 1, 6, "#e8e4e2", 0, 0); m.box(6, 6, 7, 4, 1, 2, "#e8e4e2", 0, 0)
    for x in (0, 14):
        for z in (0, 14): m.box(x, 6, z, 2, 3, 2, HULL); m.box(x, 9, z, 2, 1, 2, "#ffd27a", 0.6, 0)


T2 = {"": 2}
def tool(kind): return lambda m, c: m.drawing(DRAW[kind], pal(c), {"H": 2, "L": 2, "D": 2, "S": 2, "s": 2, "C": 4, "": 2})
def flat(kind, t=None, **k): return lambda m, c: m.drawing(DRAW[kind], pal(c, **k), t or T2)

ITEMS = {
    "blank_key": flat("key", {"": 2}), "chest_key": flat("key", {"": 2}),
    "stick": flat("stick"), "paper": flat("paper", {"": 1}, accent="#c8502c"), "book": book, "leather": flat("hide"), "wheat": flat("sheaf", {"H": 4, "L": 4, "C": 5, "c": 5}, accent="#a5493a"), "sungrain": flat("sheaf", {"H": 4, "L": 4, "C": 5, "c": 5}, accent="#7b4ba0"),
    "wheat_seeds": flat("seeds"), "sungrain_seeds": flat("seeds"), "apple": round_fruit, "ember_fruit": lambda m, c: (round_fruit(m, c), m.box(6, 5, 12, 2, 2, 2, "#ffe08a", 0.4, 0), m.box(10, 7, 11, 2, 2, 2, "#ffe08a", 0.4, 0)), "coconut": lambda m, c: (round_fruit(m, c, False, False), m.box(6, 8, 12, 1, 1, 2, "#3a2418", 0, 0), m.box(9, 8, 12, 1, 1, 2, "#3a2418", 0, 0), m.box(7, 6, 12, 2, 1, 2, "#3a2418", 0, 0)),
    "berries": flat("berries", {"H": 4, "L": 4, "D": 3, "G": 1}), "cherries": flat("cherries", {"H": 5, "L": 5, "D": 4, "G": 2, "s": 1}), "star_fruit": flat("star", {"H": 4, "L": 3, "D": 3, "W": 6}), "bread": loaf, "sunbread": loaf,
    "raw_meat": flat("meat", {"H": 6, "L": 5, "D": 5, "W": 2, "s": 3}), "cooked_meat": flat("meat", {"H": 6, "L": 5, "D": 5, "W": 2, "s": 3}), "raw_fish": flat("fish", {"H": 4, "L": 4, "D": 2, "K": 5}), "cooked_fish": flat("fish", {"H": 4, "L": 4, "D": 2, "K": 5}),
    "travel_meal": tray, "maple_syrup": bottle, "dried_kelp": flat("kelp", {"C": 4, "": 2}, accent="#b58d57"), "mushroom_stew": lambda m, c: bowl(m, c, ["#d8362f", "#efe3cf", "#a87a50"]), "fish_stew": lambda m, c: bowl(m, c, ["#8fb4c4", "#5b9038", "#f0e0c0"]),
    "fruit_salad": lambda m, c: bowl(m, c, ["#d8343a", "#ffd84a", "#5b9038", "#d02a48"]), "glow_broth": lambda m, c: bowl(m, c, ["#e8fffa", "#48e0c0"], "#4a4660"), "berry_pie": pie,
    "clay_brick": lambda m, c: ingot(m, c, True), "lumite": lambda m, c: crystals(m, c, ((5, 5, 6, 1, 13), (2, 7, 3, 1, 7), (11, 5, 4, 1, 8))), "helion": octa, "frostglass": lambda m, c: crystals(m, c, ((6, 6, 4, 1, 14), (3, 5, 3, 1, 9), (10, 7, 3, 1, 10), (7, 10, 3, 1, 6))), "crystal_shard": lambda m, c: crystals(m, c, ((6, 6, 4, 2, 12), (4, 7, 2, 2, 6))),
    "rubber": lambda m, c: m.box(3, 4, 4, 10, 6, 8, c), "raw_rubber": lambda m, c: lump(m, c), "circuit": flat("circuit", {"K": 4, "W": 3, "": 2}, accent="#e8c25a"), "wiring": flat("wire", {"": 2, "H": 3, "L": 3}, accent="#b9b4b2"), "hull_plate": flat("plate", {"": 2, "K": 3}), "light_hull": flat("plate", {"": 2, "K": 3}, accent="#4fa8ff"), "heat_shield": flat("shieldplate", {"": 2, "D": 1}),
    "seal": torus, "fuel_cell": cell, "helion_cell": cell, "coolant": cell, "drive_core": core, "pod_core": podcore, "space_helmet": helmet, "space_suit": suit, "oxygen_tank": tank, "straw_hat": strawhat, "ship_wren": wren, "ship_heron": heron, "ship_pelican": pelican, "rover": rover, "otter": otter, "hovercraft": hovercraft, "gull": gull, "landing_pad": landingpad,
}
KINDS = {"pickaxe": tool("pickaxe"), "axe": tool("axe"), "shovel": tool("shovel"), "sword": lambda m, c: m.drawing(DRAW["sword"], pal(c, accent="#c8963a" if c != "#b58d57" else "#7a5232"), {"C": 3, "": 2}), "ingot": ingot, "lump": lump, "gem": octa}


def build(it, plants):
    i, c = it["id"], it["color"]; m = Model(i)
    if i in plants:                      # a plant: its picture, one cell thick
        im = face(plants[i], "plant")
        for y in range(N):
            for x in range(N):
                if im[y, x, 3] > 0: m.c[x, N - 1 - y, 7:9] = im[y, x, :3]; m.on[x, N - 1 - y, 7:9] = True
        return m
    f = ITEMS.get(i) or (dye if i.endswith("_dye") else (rawore if i.startswith("raw_") else KINDS.get(it.get("icon"), lump)))
    f(m, c); return m


# ------------------------------------------------------------------ pictures
def picture(m, size=64, flat=False, yaw=-0.62, pitch=0.42):
    """Looks at the model from the upper left, with the same three brightnesses as a block's picture."""
    S = size * 3; pts = []
    if flat: yaw, pitch = -0.4, 0.2
    cy, sy, cp, sp = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch)
    cam = lambda p: (p[..., 0] * cy + p[..., 2] * sy, p[..., 1] * cp - (-p[..., 0] * sy + p[..., 2] * cy) * sp, p[..., 1] * sp + (-p[..., 0] * sy + p[..., 2] * cy) * cp)
    F = m.faces()
    corners = np.array([[x + a, y + b, z + c] for _, x, y, z, *_ in F for a in (0, 1) for b in (0, 1) for c in (0, 1)], float) - 8
    X, Y, _ = cam(corners); lo = np.array([X.min(), Y.min()]); hi = np.array([X.max(), Y.max()]); k = min((S - 12) / (hi - lo).max(), S / 17.0); mid = (lo + hi) / 2
    n = int(k * 1.35) + 2; g = (np.arange(n) + 0.5) / n; A, B = np.meshgrid(g, g); buf = np.zeros((S, S, 4)); depth = np.full((S, S), -1e9)
    bright = (0.60, 0.86, 1.14, 0.45, 0.94, 0.5)
    for f, x, y, z, ln, r_, g_, b_ in F:
        nx = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))[f]
        if cam(np.array(nx, float))[2] <= 0.01: continue
        for i in range(ln):
            p = np.zeros((n, n, 3)); xx, yy, zz = (x, y + i, z) if f < 2 else (x + i, y, z)
            a, b = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[f // 2]
            p[..., f // 2] = 1 - f % 2; p[..., a] = A; p[..., b] = B
            u, v, d = cam(p + np.array([xx, yy, zz]) - 8)
            u = ((u - mid[0]) * k + S / 2).astype(int); v = (S / 2 - (v - mid[1]) * k).astype(int); ok = (u >= 0) & (v >= 0) & (u < S) & (v < S)
            u, v, d = u[ok], v[ok], d[ok]; w = d > depth[v, u] + 1e-6
            depth[v[w], u[w]] = d[w]; buf[v[w], u[w], :3] = np.clip(np.array([r_, g_, b_]) / 255 * bright[f], 0, 1); buf[v[w], u[w], 3] = 1
    a = buf[..., 3] > 0; big = a.copy()
    for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2), (1, 1), (-1, 1), (1, -1), (-1, -1), (3, 1), (3, -1), (-3, 1), (-3, -1), (1, 3), (-1, 3), (1, -3), (-1, -3)): big |= np.roll(a, (dy, dx), (0, 1))
    line = big & ~a; buf[line] = (0.06, 0.06, 0.11, 0.85)
    q = buf.reshape(size, 3, size, 3, 4).swapaxes(1, 2).reshape(size, size, 9, 4); al = q[..., 3].mean(2)
    return np.dstack([(q[..., :3] * q[..., 3:]).sum(2) / np.maximum(q[..., 3].sum(2), 1e-6)[..., None], al])


def main():
    out = f"{ROOT}/maps/items.art"
    if "--part" in sys.argv:             # a part of the game with its own files, see CONTRACTS.md section 6
        at = sys.argv.index("--part"); part = sys.argv[at + 1]; del sys.argv[at:at + 2]
        game = f"{ROOT}/../game/project/data"; out = f"{game}/items.{part}.art.map"; blocks = []
        if os.path.exists(f"{os.path.dirname(os.path.abspath(__file__))}/{part}_art.py"): __import__(f"{part}_art").items(sys.modules[__name__])
        items = [i for i in json.load(open(f"{game}/items.{part}.json"))["items"] if i["id"] in ITEMS and "color" in i]
    else:
        blocks = json.load(open(f"{ROOT}/data/blocks.json"))["blocks"] + town_blocks() + farm("blocks"); items = json.load(open(f"{ROOT}/data/items.json"))["items"] + [i for i in farm("items") if "color" in i]
        import farm_art, aeris_art; farm_art.items(sys.modules[__name__]); aeris_art.items(sys.modules[__name__])
    plants = {b["id"]: b for b in blocks if b["shape"] == "cross"}
    names, raw, pics, most = [], [], [], 0
    index = []
    for it in items + list(plants.values()):
        if it["id"] in names: continue
        m = build(it, plants); F = m.faces(); im = np.round(np.clip(picture(m, flat=it["id"] in plants or getattr(m, "drawn", False)), 0, 1) * 255).astype(np.uint8)
        body = np.array(F, np.uint8).tobytes(); most = max(most, len(F))
        names.append(it["id"]); raw.append(zlib.compress(im.tobytes() + body, 9)); index.append([it["id"], len(F), len(raw[-1]), int(it["id"] in plants or getattr(m, "drawn", False))]); pics.append(im)
    head = json.dumps(index, separators=(",", ":")).encode()
    open(out, "wb").write(len(head).to_bytes(4, "little") + head + b"".join(raw))   # each item packed by itself, so the game opens only what it shows
    print(len(names), "item models, at most", most, "faces,", os.path.getsize(out) // 1024, "KB")
    if len(sys.argv) > 1:
        from PIL import Image, ImageDraw
        cols = 16; W, H = 104, 116; S = Image.new("RGB", (cols * W, (len(pics) + cols - 1) // cols * H), (38, 42, 62)); d = ImageDraw.Draw(S)
        for i, p in enumerate(pics):
            q = Image.fromarray(p, "RGBA").resize((96, 96), 1); x, y = i % cols * W + 4, i // cols * H + 2; S.paste(q, (x, y), q); d.text((x, y + 98), names[i][:16], fill=(220, 225, 235))
        S.save(sys.argv[1])


if __name__ == "__main__": main()
