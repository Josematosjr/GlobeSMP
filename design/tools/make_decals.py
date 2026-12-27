#!/usr/bin/env python3
"""Draws the emblems a shipyard paints onto ships, into game/project/data/decals.map: a PNG with one channel, eight squares
in two rows of four. White is painted in the ship's second colour. The nose of the ship is to the right. The order is the
"cell" of data/space.json, "decals". A new one goes at the end; more than eight need another row and a look at hull.gdshader.

Usage: make_decals.py [picture.png]     the picture is the same thing, to look at"""
import math, os, sys
from PIL import Image, ImageDraw

S, K = 128, 8          # size of a square, and how much larger it is drawn
N = S * K
P = lambda pts: [(x * N, y * N) for x, y in pts]


class Pen:
    def __init__(self): self.im = Image.new("L", (N, N), 0); self.d = ImageDraw.Draw(self.im)
    def poly(self, pts, c=255): self.d.polygon(P(pts), fill=c); return self
    def dot(self, x, y, rx, ry=None, c=255): ry = ry or rx; self.d.ellipse(P([(x - rx, y - ry), (x + rx, y + ry)]), fill=c); return self
    def line(self, pts, w, c=255):
        self.d.line(P(pts), fill=c, width=int(w * N), joint="curve")
        for x, y in (pts[0], pts[-1]): self.dot(x, y, w / 2, c=c)
        return self


def curve(a, b, c, n=16):      # from a to c, pulled towards b
    return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in (i / n for i in range(n + 1))]


def planet():
    p = Pen(); ring = Image.new("L", (N, N), 0); d = ImageDraw.Draw(ring)
    for r, c in ((0.47, 255), (0.385, 0)): d.ellipse(P([(0.5 - r, 0.5 - r * 0.3), (0.5 + r, 0.5 + r * 0.3)]), fill=c)
    gap = Image.new("L", (N, N), 0); d = ImageDraw.Draw(gap)
    for r, c in ((0.51, 255), (0.35, 0)): d.ellipse(P([(0.5 - r, 0.5 - r * 0.34), (0.5 + r, 0.5 + r * 0.34)]), fill=c)
    front = Image.new("L", (N, N), 0); ImageDraw.Draw(front).rectangle((0, N // 2, N, N), fill=255)
    p.dot(0.5, 0.5, 0.29); p.line(curve((0.27, 0.36), (0.45, 0.4), (0.6, 0.27)), 0.03, 0)
    ball = Image.new("L", (N, N), 0); ImageDraw.Draw(ball).ellipse(P([(0.18, 0.18), (0.82, 0.82)]), fill=255)
    black = Image.new("L", (N, N), 0)
    p.im.paste(black, (0, 0), Image.composite(gap, black, front))
    behind = Image.composite(black, ring, Image.composite(black, ball, front))
    p.im.paste(255, (0, 0), behind)
    p.im = p.im.rotate(20, Image.BICUBIC); p.d = ImageDraw.Draw(p.im); p.dot(0.86, 0.16, 0.035); p.dot(0.14, 0.8, 0.025)
    return p.im


def wings():
    p = Pen()
    for s in (-1, 1):
        for i in range(4):     # feathers, the upper ones are the longest
            y = 0.36 + i * 0.085; far = 0.47 - i * 0.075
            p.poly(curve((0.5 + s * 0.09, y), (0.5 + s * far * 0.6, y - 0.05), (0.5 + s * far, y - 0.1 + i * 0.012)) + curve((0.5 + s * far, y - 0.1 + i * 0.012), (0.5 + s * far * 0.75, y + 0.07), (0.5 + s * 0.09, y + 0.062)))
    p.poly([(0.5 + math.cos(a) * r, 0.47 + math.sin(a) * r) for i in range(10) for a, r in [(-math.pi / 2 + i * math.pi / 5, 0.135 if i % 2 == 0 else 0.06)]])
    p.poly([(0.44, 0.62), (0.56, 0.62), (0.5, 0.76)])
    return p.im


def lion():                    # a head from the front: mane, ears, face cut out of it
    p = Pen(); n = 13
    pts = []
    for i in range(n):
        a = -math.pi / 2 + i * 2 * math.pi / n; b = a + math.pi / n
        r = 0.47 if math.sin(a) < 0.55 else 0.44
        pts += [(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r), (0.5 + math.cos(b) * 0.36, 0.5 + math.sin(b) * 0.36)]
    p.poly(pts)
    for s in (-1, 1): p.dot(0.5 + s * 0.19, 0.27, 0.085, c=0).dot(0.5 + s * 0.19, 0.275, 0.05)
    face = curve((0.3, 0.33), (0.5, 0.2), (0.7, 0.33)) + curve((0.73, 0.48), (0.7, 0.62), (0.61, 0.7)) + curve((0.6, 0.76), (0.5, 0.84), (0.4, 0.76)) + curve((0.39, 0.7), (0.3, 0.62), (0.27, 0.48))
    p.poly(face, 0)
    mid = curve((0.33, 0.35), (0.5, 0.25), (0.67, 0.35)) + curve((0.69, 0.48), (0.66, 0.6), (0.58, 0.68)) + curve((0.57, 0.74), (0.5, 0.79), (0.43, 0.74)) + curve((0.42, 0.68), (0.34, 0.6), (0.31, 0.48))
    p.poly(mid)
    for s in (-1, 1):
        p.poly([(0.5 + s * 0.15, 0.43), (0.5 + s * 0.055, 0.485), (0.5 + s * 0.14, 0.495)], 0)      # eyes
        p.line([(0.5 + s * 0.16, 0.375), (0.5 + s * 0.05, 0.43)], 0.018, 0)                          # brows
        p.line(curve((0.5, 0.66), (0.5 + s * 0.04, 0.715), (0.5 + s * 0.085, 0.685)), 0.018, 0)
    p.poly([(0.435, 0.585), (0.565, 0.585), (0.5, 0.645)], 0).line([(0.5, 0.63), (0.5, 0.67)], 0.018, 0)
    return p.im


def leaf():
    p = Pen()
    side = curve((0.5, 0.05), (0.86, 0.3), (0.72, 0.62)) + curve((0.72, 0.62), (0.64, 0.76), (0.5, 0.79))
    p.poly(side + [(1 - x, y) for x, y in reversed(side)])
    p.line([(0.5, 0.2), (0.5, 0.95)], 0.028, 0).line([(0.5, 0.79), (0.5, 0.94)], 0.034)
    for i in range(4):
        y = 0.36 + i * 0.11
        for s in (-1, 1): p.line([(0.5, y + 0.05), (0.5 + s * (0.15 + 0.012 * i), y - 0.07)], 0.02, 0)
    p.im = p.im.rotate(-38, Image.BICUBIC)
    return p.im


def star():
    p = Pen(); f = lambda R, r: [(0.5 + math.cos(-math.pi / 2 + i * math.pi / 5) * (R if i % 2 == 0 else r), 0.53 + math.sin(-math.pi / 2 + i * math.pi / 5) * (R if i % 2 == 0 else r)) for i in range(10)]
    p.dot(0.5, 0.5, 0.48).dot(0.5, 0.5, 0.435, c=0)
    p.poly(f(0.385, 0.16)); return p.im


def comet():
    p = Pen()
    for y0, y1, w, x in ((0.3, 0.42, 0.05, 0.1), (0.5, 0.5, 0.07, 0.02), (0.7, 0.58, 0.05, 0.16)): p.poly([(x, y0), (0.72, y1 - w), (0.72, y1 + w)])
    p.dot(0.73, 0.5, 0.26, c=0).dot(0.73, 0.5, 0.215)
    p.poly([(0.73 + math.cos(i * math.pi / 4) * (0.15 if i % 2 == 0 else 0.05), 0.5 + math.sin(i * math.pi / 4) * (0.15 if i % 2 == 0 else 0.05)) for i in range(8)], 0)
    return p.im


def stripes():                 # three bands that lean forward; this one and the next are stretched along the hull
    p = Pen()
    for x, w in ((0.08, 0.22), (0.42, 0.13), (0.67, 0.07)): p.poly([(x, 1), (x + w, 1), (x + w + 0.18, 0), (x + 0.18, 0)])
    return p.im


def checker():
    p = Pen(); n = 8
    for y in range(4):
        for x in range(n):
            if (x + y) % 2 == 0 and not (x in (0, n - 1) and y in (0, 3)): p.poly([(x / n, y / 4), ((x + 1) / n, y / 4), ((x + 1) / n, (y + 1) / 4), (x / n, (y + 1) / 4)])
    return p.im


out = Image.new("L", (S * 4, S * 2), 0)
for i, f in enumerate((planet, wings, lion, leaf, star, comet, stripes, checker)):
    im = f().resize((S - 8, S - 8), Image.LANCZOS)          # a rim of nothing, so small sizes don't bleed into each other
    out.paste(im, (i % 4 * S + 4, i // 4 * S + 4))
here = os.path.dirname(os.path.abspath(__file__))
to = f"{here}/../../game/project/data/decals.map"
out.save(to, "PNG", optimize=True)
if len(sys.argv) > 1: out.save(sys.argv[1])
print(f"8 emblems, {os.path.getsize(to) / 1024:.1f} KB")
