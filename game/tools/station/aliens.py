"""Gives everyone who lives on Meridian Station a daily routine.  python3 aliens.py  (after build.py; needs numpy, numba, scipy)

Reads the station as build.py makes it, notes every bench, chair, stall, console and railing while the furniture is
placed, and plans one round of 15 minutes for each person: where they stand, sit and work, and the way in between.
All rounds have the same length and start together, so every computer shows the same people at the same place
from one shared clock, without sending anything. The result is game/project/data/station_aliens.map (JSON, gzip).
Who the regulars are and what they say is in data/aliens.json, written by hand. Run this again when walls or furniture move;
`-- --selftest aliens` tells when that is needed.
"""
import heapq
import json
import math
import os
import sys
import time
import numpy as np
from numba import njit
from scipy.ndimage import distance_transform_edt, maximum_filter
import build
import black
import decor
from plan import *

ROUND = 900.0
LEVELS = {"main": FLOOR, "atrium": ATRIUM_FLOOR, "hangar": HANGAR_FLOOR, "black": BLACK_FLOOR}
BODY = 0.6           # room a person needs on each side, counted from the middle of the nearest half block that is not free
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../project/data/")
rng = np.random.default_rng(2612)


class Notes(decor.Decor):
    """Places the furniture as usual and writes down what people can do with it."""
    def __init__(self, V):
        super().__init__(V)
        self.notes, self.low, self.group = [], [], 0

    def box(self, x, y, z, w, h, d, col, glow=0.0, tilt=0.0, solid=False, roll=0.0):
        super().box(x, y, z, w, h, d, col, glow, tilt, solid, roll)
        q = self.g[self.part][-1][0]
        self.low.append((q[:, 1].min(), q[:, 1].max(), q[:, [0, 2]]))

    def note(self, kind, x, z, face, near, group=-1, y=0.0):
        """x, z and near in the furniture's own frame; face: the way a person looks, 0 is the front."""
        p, n = self.world((x, y, z)), self.world((near[0], y, near[1]))
        f = self.world((math.sin(face), 0, math.cos(face))) - self.o
        self.notes.append({"kind": kind, "p": (p[0], p[2]), "y": p[1], "yaw": math.atan2(-f[0], -f[2]), "near": (n[0], n[2]), "group": group})

    def new(self):
        self.group += 1
        return self.group

    def bench(self, x=0.0, z=0.0, w=2.6):
        super().bench(x, z, w)
        g = self.new()
        for s in (-1, 1): self.note("bench", x + s * w * 0.24, z + 0.16, 0, (x + s * w * 0.24, z + 1.15), g)

    def table(self, x, z, chairs=4, turn=0.4):
        super().table(x, z, chairs, turn)
        g = self.new()
        for i in range(chairs):
            a = turn + i * math.tau / chairs
            b = a + 0.62
            self.note("chair", x + math.sin(a) * 1.52, z + math.cos(a) * 1.52, a + math.pi, (x + math.sin(b) * 2.15, z + math.cos(b) * 2.15), g)

    def stall(self, k):
        super().stall(k)
        self.note("counter", 0.6 * (1 if k % 2 else -1), -0.25, 0, (0, -0.25), k)
        for x in (-1.5, 0.2, 1.8): self.note("browse", x, 2.45, math.pi, (x, 3.1), k)

    def shop(self, kind, look):
        super().shop(kind, look)
        self.note("shop", 0, -0.35, 0, (0, -0.35), 500 + look)
        for x in (-2.7, 0, 2.7): self.note("browse", x, 2.75, math.pi, (x, 3.4), 500 + look)

    def salon(self):
        super().salon()
        self.note("shop", 0, 0.5, 0, (0, 1.2), 504)
        for x in (-2.7, 0, 2.7): self.note("browse", x, 2.75, math.pi, (x, 3.4), 504)

    def gate(self, name, part):
        super().gate(name, part)
        self.note("gate", 0, 0, 0, (0, 1.3))

    def crate(self, x, y, z, s, col=decor.WOODC, solid=True):
        super().crate(x, y, z, s, col, solid)
        if solid and y == 0: self.note("crate", x, z + s / 2 + 0.62, math.pi, (x, z + s / 2 + 1.0))

    def rail(self, w, z=0.0, posts=3, glow=False):
        super().rail(w, z, posts, glow)
        if glow and self.part == "deck": self.note("rail", 0, z - 0.8, 0, (0, z - 1.4))


def places_by_hand(d):
    """Things made of blocks, and good places to stand."""
    def add(kind, ang, r, lat, face, near=None, y=FLOOR, group=-1):
        """face: compass degrees added to ang; 0 looks outwards."""
        x, z = at(ang, r, lat)
        ox, oz = out(ang + face)
        n = at(ang, *(near or (r, lat)))
        d.notes.append({"kind": kind, "p": (x, z), "y": y, "yaw": math.atan2(-ox, -oz), "near": n, "group": group})
    for i in range(24):                                   # looking up at the hologram, and the great tree
        add("gaze", i * 15 + 4, 17.3 + 0.5 * (i % 3), 0, 180)
        if min(abs((i * 15 + 4 - q + 180) % 360 - 180) for q in range(0, 360, 90)) > 9: add("pool", i * 15 + 4, 20.4, 0, 180, y=ATRIUM_FLOOR)
    for i in range(8): add("lotus", i * 45 + 8, 24.6, 0, 180, y=ATRIUM_FLOOR)
    for k in range(4): add("console", 45 + 90 * k, 21 - 1.25, 2.5, 0, (21 - 1.9, 2.5))
    for b in range(72):                                   # transit consoles have two sides
        a = b * 5 + 2.5
        if 192 < a < 258 and b % 2 == 0:
            for s in (-1, 1): add("console", a, 168 + s * 1.2, 0.3 * s, 180 if s > 0 else 0, (168 + s * 1.8, 0.3 * s))
        if 105 < a < 165 and b % 2 == 0: add("plants", a, 159.5 + 2.25, 0, 180, (162.3, 0))
        if 284 < a < 346 and b % 2 == 0 and abs(a - STAGE) > 6: add("plants", a, 159.5 + 2.25, 0, 180, (162.3, 0))
        if 12 < a < 78 and b % 3 == 1: add("plants", a, 168 + 2.25, 0, 180, (171, 0))
    for a in (199, 203, 217, 221, 229, 233, 247, 251):    # under the departure boards
        for v in (-5.6, 0.0): add("board", a, 168 + (4.0 if a % 4 > 1 else -4.0), v * 0.6, 90 if a in (199, 217, 229, 247) else 270)
    for v in (-14, -11, 11, 14): add("bench_work", 270, 159.3, v, 180, (160, v))
    for s in (-1, 1): add("scope", s * 4, 198.2, 0, 0, (197.3, 0))
    for i in range(14): add("dance", STAGE, 170.2 - 1.5 * (i % 3), -7.2 + 14.4 * i / 13, 0)
    for i, v in enumerate((-4.6, -1.0, 1.9, 5.0)): add("stage", STAGE, 173.6 if i != 2 else 174.4, v, 180, y=FLOOR + 1)
    # guards at the arches, helpers at the information point, dockers in their gatehouses
    for a, r, v in ((0, 39.2, 4.7), (90, 39.2, -4.7), (180, 39.2, 4.7), (270, 39.2, -4.7), (0, 151, 4.3), (180, 151, -4.3)): add("guard", a, r, v, 180)
    add("info", 180, 24.5, 5.4, 180)
    add("info", 0, 24.5, -5.4, 180)
    for a in PIERS: add("dock", a, 188.2, 5.9, 200, (188.2, 4.6))
    def black_(kind, x, z, yaw, near=None, group=-1):     # down in the black market, straight in x and z; yaw as a player's
        d.notes.append({"kind": kind, "p": (x, z), "y": BLACK_FLOOR, "yaw": yaw, "near": near or (x, z), "group": group})
    south, east, west = math.pi, -math.pi / 2, math.pi / 2
    for i in range(3): black_("counter", 389.0 + 3.5 * i, 173.3, 0.0, group=700 + i)
    for i, (x, z) in enumerate(black.STALLS): black_("counter", x - 0.1, z, east, group=710 + i)
    for i in range(5): black_("chair", black.COUNTER[0] + (i - 2) * 2.3, black.COUNTER[1] - 1.5, south, (black.COUNTER[0] + (i - 2) * 2.3, black.COUNTER[1] - 2.6), 720 + i)
    for x, z in black.BOARDS: black_("console", x - 1.9, z, east, (x - 2.4, z))
    for x, z in black.STALLS:
        for s in (-1.1, 1.1): black_("browse", x + 2.9, z + s, west, (x + 3.4, z + s), 730 + int(z))
    for x, z, y in ((383.4, 159.0, west), (386.5, 166.0, east), (397.4, 159.0, west), (400.6, 166.0, east), (384.8, 157.3, 0.0), (398.8, 167.6, south), (400.2, 151.6, south), (406.0, 152.4, south), (388.0, 151.3, south), (406.4, 173.8, west), (384.6, 173.9, 0.0)):
        black_("lurk", x, z, y)
    for x, z, y in ((379.4, 151.4, 0.5), (383.6, 151.4, 0.0)): black_("guard", x, z, y)
    g = 950
    for n, x, z in ((2, 394.6, 154.6), (3, 389.2, 165.2), (2, 402.8, 158.4), (2, 388.0, 155.0), (3, 402.8, 165.4)): 
        g += 1
        for i in range(n):
            t = i * math.tau / n + x
            w = 0.95 * (0.72 + 0.1 * n)
            black_("circle", x + math.sin(t) * w, z + math.cos(t) * w, math.atan2(math.sin(t), math.cos(t)), (x + math.sin(t) * (w + 0.5), z + math.cos(t) * (w + 0.5)), g)
    x, z = 398.6, 152.2                                   # somebody up in the market who watches the way in
    d.notes.append({"kind": "lurk", "p": (x, z), "y": FLOOR, "yaw": math.pi * 0.7, "near": (x, z), "group": -1})
    g = 900
    def ring_of(n, ang, r, lat=0.0, y=FLOOR, wide=0.95):  # friends in a circle
        nonlocal g
        g += 1
        x, z = at(ang, r, lat)
        for i in range(n):
            t = i * math.tau / n + ang
            w = wide * (0.72 + 0.1 * n)
            d.notes.append({"kind": "circle", "p": (x + math.sin(t) * w, z + math.cos(t) * w), "y": y, "yaw": math.atan2(math.sin(t), math.cos(t)), "near": (x + math.sin(t) * (w + 0.5), z + math.cos(t) * (w + 0.5)), "group": g})
    for i in range(12): ring_of(2 + i % 3, i * 30 + 12, 27.6 if i % 2 else 35.6)
    for i in range(6): ring_of(2 + (i + 1) % 3, i * 60 + 10, 37.6 if i % 2 else 23.0, y=ATRIUM_FLOOR)
    for i in range(16): ring_of(2 + i % 3, 15 + i * 4.2, 168 + (3.0 if i % 2 else -3.2))
    for i in range(6): ring_of(2 + i % 2, 106 + i * 11, 168 + (3.0 if i % 2 else -2.6))
    for i in range(12): ring_of(2 + i % 3, 195 + i * 5.7, 168 + (6.2 if i % 2 else -4.4))
    for i in range(12): ring_of(2 + i % 3, 284 + i * 5.6, 168 + (3.4 if i % 2 else -2.2))
    for a in (90, 270):
        for v in (-12, 12): ring_of(3, a, 168, v)


def walkable(V, low, y):
    """Free ground on a grid of half blocks, and how far each point is from the next obstacle, in blocks."""
    names = np.array([p in ("air", "station_vine") for p in PALETTE])
    floor = np.array([p not in ("air", "water", "station_leaves", "station_blossom", "station_vine", "station_barrier") for p in PALETTE])
    table = np.array([p.startswith("game_table") for p in PALETTE])[V[y]]
    free = names[V[y]] & names[V[y + 1]] & floor[V[y - 1]] & ~maximum_filter(table, 3) # nobody walks through people who play
    free = np.repeat(np.repeat(free, 2, 0), 2, 1)
    for lo, hi, q in low:                                 # furniture finer than a block, chairs too
        if hi < y + 0.16 or lo > y + 1.85: continue
        c = q.mean(0)
        x0, z0 = np.floor(q.min(0) * 2).astype(int)
        x1, z1 = np.ceil(q.max(0) * 2).astype(int)
        # corners 0, 1 and 4 span the base
        u, v = q[1] - q[0], q[4] - q[0]
        lu, lv = max(1e-6, u @ u), max(1e-6, v @ v)
        for gz in range(max(0, z0), min(1023, z1) + 1):
            for gx in range(max(0, x0), min(1023, x1) + 1):
                p = np.array([(gx + 0.5) / 2, (gz + 0.5) / 2]) - c
                if abs(p @ u) / lu <= 0.5 + 0.2 / math.sqrt(lu) and abs(p @ v) / lv <= 0.5 + 0.2 / math.sqrt(lv): free[gz, gx] = False
    return distance_transform_edt(free) * 0.5


@njit(cache=True)
def between(D, x, z):
    i, j = int(x), int(z)
    u, v = x - i, z - j
    return (D[j, i] * (1 - u) + D[j, i + 1] * u) * (1 - v) + (D[j + 1, i] * (1 - u) + D[j + 1, i + 1] * u) * v


@njit(cache=True)
def search(D, body, sx, sz, tx, tz):
    """A* that likes the open middle of a way. Returns cells from the end to the start."""
    n = D.shape[0]
    G = np.full((n, n), 1e9, np.float32)
    F = np.full((n, n), -1, np.int8)
    DX = np.array([1, -1, 0, 0, 1, 1, -1, -1]); DZ = np.array([0, 0, 1, -1, 1, -1, 1, -1])
    heap = [(0.0, sx, sz)]
    G[sz, sx] = 0
    while heap:
        f, x, z = heapq.heappop(heap)
        if x == tx and z == tz: break
        g = G[z, x]
        if f > g + math.hypot(x - tx, z - tz) + 1e-3: continue
        for k in range(8):
            X, Z = x + DX[k], z + DZ[k]
            if X < 0 or Z < 0 or X >= n or Z >= n: continue
            c = D[Z, X]
            if c < body and not (abs(X - tx) + abs(Z - tz) < 4 and c > 0): continue
            q = g + (1.4142 if k > 3 else 1.0) * (1.0 + 0.9 * max(0.0, 1.7 - c))
            if q < G[Z, X] - 1e-4:
                G[Z, X] = q; F[Z, X] = k
                heapq.heappush(heap, (q + math.hypot(X - tx, Z - tz), X, Z))
    out = [(tx, tz)]
    if G[tz, tx] > 1e8: return out[:0]
    x, z = tx, tz
    while x != sx or z != sz:
        k = F[z, x]
        x -= DX[k]; z -= DZ[k]
        out.append((x, z))
    return out


class Ways:
    def __init__(self, V, low):
        self.D = {k: walkable(V, low, y) for k, y in LEVELS.items()}
        self.kept = {}

    def room(self, lev, p):
        return between(self.D[lev], p[0] * 2 - 0.5, p[1] * 2 - 0.5)

    def cell(self, lev, p):
        """The nearest free cell to a point."""
        D = self.D[lev]
        x, z = int(p[0] * 2), int(p[1] * 2)
        best, bd = None, 9e9
        for dz in range(-5, 6):
            for dx in range(-5, 6):
                X, Z = x + dx, z + dz
                if 0 <= X < 1024 and 0 <= Z < 1024 and D[Z, X] >= BODY and dx * dx + dz * dz < bd: best, bd = (X, Z), dx * dx + dz * dz
        return best

    def clear(self, lev, a, b, need):
        n = max(2, int(math.dist(a, b) * 3))
        return all(self.room(lev, (a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n)) >= need for i in range(n + 1))

    def way(self, lev, a, b, lane):
        """Points from a to b, kept to the right by lane blocks where there is room. None when there is no way."""
        k = (lev, a, b)
        if k not in self.kept:
            s, t = self.cell(lev, a), self.cell(lev, b)
            c = search(self.D[lev], BODY, *s, *t) if s and t else []
            self.kept[k] = [((x + 0.5) / 2, (z + 0.5) / 2) for x, z in c][::-1]
        c = self.kept[k]
        if not c: return None
        P = np.array([a] + c[1:-1] + [b] if len(c) > 2 else [a, b], float)
        # even steps of about a block, smoothed
        def even(P, step):
            d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
            if d[-1] < 0.05: return P
            u = np.linspace(0, d[-1], max(2, int(d[-1] / step) + 1))
            return np.c_[np.interp(u, d, P[:, 0]), np.interp(u, d, P[:, 1])]
        P = even(P, 0.8)
        def smooth(P, n, need):
            for _ in range(n):
                Q = P.copy()
                Q[1:-1] = (P[:-2] + P[1:-1] * 2 + P[2:]) / 4
                for i in range(1, len(P) - 1):
                    if self.room(lev, Q[i]) < need: Q[i] = P[i]
                P = Q
            return P
        P = smooth(P, 8, BODY)
        if len(P) > 6:
            T = np.gradient(P, axis=0)
            T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
            R = np.c_[-T[:, 1], T[:, 0]]                  # to the right of someone walking along T
            Q = P.copy()
            for i in range(1, len(P) - 1):
                w = lane * min(1.0, i / 4, (len(P) - 1 - i) / 4)
                while abs(w) > 0.1 and self.room(lev, P[i] + R[i] * w) < BODY + 0.1: w *= 0.7
                Q[i] = P[i] + R[i] * w
            P = smooth(Q, 6, BODY)
        keep = [0]                                        # leave out points on straight lines
        while keep[-1] < len(P) - 1:
            i = keep[-1]
            j = i + 1
            while j + 1 < len(P) and j - i < 14:
                u = P[j + 1] - P[i]
                l = np.linalg.norm(u)
                m = P[i + 1:j + 1] - P[i]
                if l > 1e-6 and np.abs(m[:, 0] * u[1] - m[:, 1] * u[0]).max() / l > 0.07: break
                if not self.clear(lev, P[i], P[j + 1], 0.34): break
                j += 1
            keep.append(j)
        return [(round(float(x), 2), round(float(z), 2)) for x, z in P[keep]]


def level_of(y): return "atrium" if y > 140 else ("hangar" if y < 80 else ("black" if y < 100 else "main"))


def area_of(s):
    lev = level_of(s["y"])
    if lev != "main": return lev
    x, z = s["p"][0] - C, s["p"][1] - C
    r, a = math.hypot(x, z), math.degrees(math.atan2(x, -z)) % 360
    if r < 62: return "concourse"
    if r < 150: return "bridge"
    if r > 181 and (a < 9 or a > 351): return "deck"
    if r > 181: return "docks"
    for lo, hi, n in ((12, 81, "market"), (81, 99, "commons"), (99, 171, "homes"), (171, 261, "transit"), (261, 279, "workshops"), (279, 348, "promenade")):
        if lo <= a < hi: return n
    return "deckhall"


# what people like to do in their free time: kind of place -> [activity, how long at least, at most, how popular]
FREE = {"bench": ["sit", 45, 110, 3.0], "chair": ["cafe", 60, 150, 4.0], "browse": ["browse", 14, 34, 4.0], "gaze": ["gaze", 12, 30, 3.0], "pool": ["gaze", 15, 40, 2.0], "lotus": ["lotus", 60, 140, 0.8],
        "console": ["type", 12, 30, 2.0], "rail": ["lean", 25, 70, 3.0], "scope": ["scope", 14, 30, 2.5], "board": ["wait", 20, 50, 2.5], "dance": ["dance", 35, 90, 4.0], "circle": ["chat", 40, 100, 3.0], "lurk": ["lurk", 40, 110, 3.0]}
WORK = {"sweeper": {"plants": ["sweep", 10, 20], "browse": ["sweep", 8, 16], "gaze": ["sweep", 10, 20], "board": ["sweep", 10, 20], "bench": None},
        "gardener": {"plants": ["water", 14, 30], "pool": ["water", 10, 18]},
        "porter": {"crate": ["stack", 6, 12], "dock": ["lift", 5, 9], "browse": ["deliver", 5, 9]},
        "mechanic": {"crate": ["weld", 18, 40], "bench_work": ["hammer", 16, 34], "console": ["type", 10, 22]},
        "patrol": {"guard": ["guard", 20, 45], "circle": None, "board": ["guard", 14, 30], "gaze": ["guard", 14, 30], "rail": ["guard", 14, 30]}}


class Plan:
    def __init__(self, spots, ways):
        self.S, self.W = spots, ways
        self.circle = 0
        self.busy = [[] for _ in spots]
        self.by_kind = {}
        self.gates = {}
        for i, s in enumerate(spots):
            s["lev"], s["area"] = level_of(s["y"]), area_of(s)
            self.by_kind.setdefault(s["kind"], []).append(i)
            if s["kind"] == "gate": self.gates.setdefault(s["lev"], []).append(i)
        self.folk = []

    def free(self, i, a, b):
        if b - a >= ROUND: return not self.busy[i]
        for k in (-ROUND, 0, ROUND):
            for x, y in self.busy[i]:
                if a + k < y and b + k > x: return False
        return True

    def leg(self, i, j, lane):
        """The way from spot i to spot j: a list of [level, points], one for each floor. Through the transit gates between floors and for long trips."""
        a, b = self.S[i], self.S[j]
        far = math.dist(a["p"], b["p"])
        if a["lev"] == b["lev"] and (far < 95 or (far < 170 and hash((i * 7 + j)) % 3)):
            w = self.W.way(a["lev"], a["near"], b["near"], lane)
            return [[a["lev"], w]] if w else None
        g1 = min(self.gates[a["lev"]], key=lambda g: math.dist(self.S[g]["p"], a["p"]))
        g2 = min(self.gates[b["lev"]], key=lambda g: math.dist(self.S[g]["p"], b["p"]))
        if g1 == g2: return None
        w1 = self.W.way(a["lev"], a["near"], self.S[g1]["near"], lane)
        w2 = self.W.way(b["lev"], self.S[g2]["near"], b["near"], lane)
        if not w1 or not w2: return None
        return [[a["lev"], w1 + [tuple(round(v, 2) for v in self.S[g1]["p"])]], [b["lev"], [tuple(round(v, 2) for v in self.S[g2]["p"])] + w2]]

    @staticmethod
    def long(leg): return sum(math.dist(p, q) for _, w in leg for p, q in zip(w, w[1:]))

    def time(self, leg, v): return self.long(leg) / v + 1.6 * (len(leg) - 1) + 1.4   # gates take a moment, so do sitting down and turning

    def pick(self, areas, kinds, n, at_, last, v, reach):
        """A place for n people, as a list of spots. Friends want places that belong together."""
        c = []
        for k in kinds:
            if not kinds[k]: continue
            for i in self.by_kind.get(k, []):
                s = self.S[i]
                if s["area"] not in areas or i in last: continue
                if last and math.dist(s["p"], self.S[last[0]]["p"]) > reach and s["lev"] == self.S[last[0]]["lev"]: continue
                c.append((k, i))
        if not c: return None
        w = np.array([(kinds[k][3] if len(kinds[k]) > 3 else 1.0) * areas[self.S[i]["area"]] / len(self.by_kind[k]) ** 0.55 for k, i in c])
        k, i = c[rng.choice(len(c), p=w / w.sum())]
        if n == 1: return [i] if k != "circle" else None
        g = self.S[i]["group"]
        mates = [j for j in self.by_kind[k] if self.S[j]["group"] == g and g >= 0] if k in ("bench", "chair", "circle", "browse") else sorted((j for j in self.by_kind[k] if self.S[j]["lev"] == self.S[i]["lev"]), key=lambda j: math.dist(self.S[j]["p"], self.S[i]["p"]))[:n]
        if len(mates) < n or (k == "circle" and len(mates) != n) or max(math.dist(self.S[j]["p"], self.S[i]["p"]) for j in mates[:n]) > 6: return None
        return mates[:n]

    def roam(self, who, areas, kinds, v, reach=120.0, stay=1.0):
        """One round for a person or a few friends who do everything together. who: list of dictionaries that get "acts"."""
        n = len(who)
        lanes = [0.45 + 0.95 * i for i in range(n)] if n > 1 else [float(rng.uniform(0.3, 1.5))]
        for attempt in range(60):
            t0 = float(rng.uniform(0, ROUND))
            first = self.pick(areas, kinds, n, 0, [], v, reach)
            if not first: continue
            stops, t, here = [], t0, first
            ok = True
            for step in range(40):
                k = kinds[self.S[here[0]]["kind"]]
                stop = {"at": here, "do": k[0], "a": t, "b": t + float(rng.uniform(k[1], k[2])) * stay}
                back = [self.leg(h, f, l) for h, f, l in zip(here, first, lanes)] if step else None
                if step and all(back):
                    home = max(self.time(b, v) for b in back)
                    left = t0 + ROUND - home - stop["b"]
                    if left < 25 * stay + 20:              # time to go back to where the round began
                        stop["b"] = t0 + ROUND - home
                        if stop["b"] - stop["a"] < 4 or not all(self.free(h, stop["a"] - 2, stop["b"] + 2) for h in here): ok = False; break
                        stop["legs"] = back
                        stop["next"] = t0 + ROUND
                        stops.append(stop)
                        break
                if not all(self.free(h, stop["a"] - 2, stop["b"] + 2) for h in here): ok = False; break
                for _ in range(30):
                    to = self.pick(areas, kinds, n, stop["b"], here, v, reach)
                    if not to: continue
                    legs = [self.leg(h, f, l) for h, f, l in zip(here, to, lanes)]
                    if not all(legs): continue
                    walk = max(self.time(l, v) for l in legs)
                    if walk > 150 or not all(self.free(h, stop["b"] + walk - 2, stop["b"] + walk + 40) for h in to): continue
                    break
                else: ok = False; break
                stop["legs"], stop["next"] = legs, stop["b"] + walk
                stops.append(stop)
                t, here = stop["next"], to
            else: ok = False
            if not ok or len(stops) < 2 or "legs" not in stops[-1]: continue
            for s in stops:
                for h in s["at"]: self.busy[h].append((s["a"] - 2, s["b"] + 2))
            self.circle += 1
            for i, p in enumerate(who):
                if n > 1: p["pals"] = [self.circle, n, i]      # friends who go about together
                p["acts"] = [self.act(s["at"][i], s["do"], s["a"] - (t0 // ROUND) * ROUND, s["b"], s["next"], s["legs"][i]) for s in stops]
                self.folk.append(p)
            return True
        print("no round found for", [p.get("id", p["job"]) for p in who])
        return False

    def act(self, i, do, a, b, c, leg):
        s = self.S[i]
        return [round(a, 2), round(b, 2), round(c, 2), do, round(s["p"][0], 2), s["y"], round(s["p"][1], 2), round(s["yaw"], 3), s["group"], [[LEVELS[l], [v for q in w for v in q]] for l, w in leg] if leg else []]

    def stay(self, p, i, do):
        """Somebody who works at one place all day."""
        if not self.free(i, 0, ROUND): return False
        self.busy[i].append((0, ROUND))
        p["acts"] = [self.act(i, do, 0.0, ROUND, ROUND, None)]
        self.folk.append(p)
        return True

    def best(self, kind, area, test=lambda s: 0.0):
        c = [i for i in self.by_kind.get(kind, []) if self.S[i]["area"] == area and self.free(i, 0, ROUND)]
        return min(c, key=lambda i: test(self.S[i])) if c else -1


def main():
    t = time.time()
    V = build.blocks()
    d = Notes(V)
    d.all()
    places_by_hand(d)
    print("station %.0f s, %d places to be" % (time.time() - t, len(d.notes)))
    W = Ways(V, d.low)
    good = []
    for s in d.notes:                                     # only what can be reached and stood at
        lev = level_of(s["y"])
        if s["y"] not in LEVELS.values() and s["kind"] != "stage": continue
        s["p"], s["near"] = tuple(map(float, s["p"])), tuple(map(float, s["near"]))
        seat = s["kind"] in ("bench", "chair", "gate", "stage", "counter", "shop")
        if not seat and W.room(lev, s["p"]) < 0.3: continue
        if s["kind"] not in ("stage", "counter", "shop"):
            c = W.cell(lev, s["near"])
            if c is None or W.room(lev, s["near"]) < 0.3: continue
            home = {"main": (C, C + 26.0), "atrium": (C, C + 34.0), "hangar": (C - 28.0, C + 4), "black": (392.5, 156.5)}[lev]
            if not W.way(lev, home, s["near"], 0.0): continue
        good.append(s)
    kinds = {}
    for s in good: kinds[s["kind"]] = kinds.get(s["kind"], 0) + 1
    print("reachable %.0f s:" % (time.time() - t), kinds)
    P = Plan(good, W)
    cast = json.load(open(DATA + "aliens.json"))["people"]
    look = lambda x, z: (lambda s: math.dist(s["p"], (x, z)))
    door = lambda a, r: look(*at(a, r))
    # the regulars first, so they get the places their stories are about
    for q in cast:
        p = {"id": q["id"], "job": q["job"]}
        j = q["spot"]
        if j[0] == "none": continue                       # has a routine of their own below
        if j[0] == "roam":
            P.roam([p], {a: 1.0 for a in j[1]}, FREE if q["job"] not in WORK else {k: v for k, v in WORK[q["job"]].items()}, j[2])
            continue
        i = P.best(j[0], j[1], look(*[(392.5, 173.3), *black.STALLS, (402.6, 171.6)][j[2]]) if j[1] == "black" else door(j[2], j[3]))
        if i < 0 or not P.stay(p, i, j[4]): print("NO PLACE for", q["id"])
    n0 = len(P.folk)
    for area, n in (("market", 13),):                     # the other sellers
        for i in range(n):
            k = P.best("counter", area, door(45, 168))
            if k >= 0: P.stay({"job": "seller"}, k, "sell")
    for i in range(3):
        k = P.best("stage", "promenade", lambda s: s["p"][0])
        if k >= 0: P.stay({"job": "band"}, k, ("strum", "drum", "keys")[i])
    for k in range(3):                                    # the brokers' helpers
        k = P.best("counter", "black", look(392.5, 173))
        if k >= 0: P.stay({"job": "shady"}, k, "sell")
    k = P.best("lurk", "market", look(398, 152))
    if k >= 0: P.stay({"job": "shady"}, k, "lurk")
    k = P.best("guard", "black", look(383, 151))
    if k >= 0: P.stay({"job": "shady"}, k, "guard")
    for g in (951, 952, 954):                             # people who whisper all day
        s = [i for i in P.by_kind["circle"] if P.S[i]["group"] == g]
        if len(s) == (3 if g == 952 else 2): [P.stay({"job": "shady", "pals": [9000 + g, len(s), n]}, i, "chat") for n, i in enumerate(s)]
    for k in range(5): P.stay({"job": "shady"}, P.best("lurk", "black", look(*[(406, 152), (384, 159), (400, 166), (388, 151), (384, 174)][k])), "lurk")
    for a in (75, 165, 255, 345): P.stay({"job": "docker"}, P.best("dock", "docks", door(a, 188)), "signal")
    for a in (0, 180, 270): P.stay({"job": "guard"}, P.best("guard", "concourse", door(a, 39)), "guard")
    every = {"concourse": 1.0, "bridge": 0.2}
    R = P.roam
    for areas, n, job, v in (({"concourse": 1, "commons": .5}, 1, "sweeper", 1.3), ({"market": 1}, 1, "sweeper", 1.3), ({"transit": 1}, 1, "sweeper", 1.3), ({"homes": 1}, 1, "gardener", 1.6), ({"promenade": 1}, 1, "gardener", 1.6), ({"atrium": 1}, 1, "gardener", 1.6),
                             ({"hangar": 1}, 3, "porter", 1.7), ({"docks": 1, "market": 1}, 3, "porter", 1.8), ({"workshops": 1}, 1, "porter", 1.7), ({"hangar": 1}, 4, "mechanic", 1.8), ({"workshops": 1}, 4, "mechanic", 1.8), ({"concourse": 1, "transit": 1, "market": .5}, 3, "patrol", 1.7)):
        for i in range(n): R([{"job": job}], areas, WORK[job], v, 200.0)
    # everybody else: where they mostly are, how many groups, how many in each
    crowd = [({"concourse": 1.0}, 9, 1), ({"concourse": 1.0}, 7, 2), ({"concourse": 1.0}, 3, 3), ({"concourse": 1.0}, 1, 4), ({"market": 1.0}, 24, 1), ({"market": 1.0}, 14, 2), ({"market": 1.0}, 4, 3), ({"promenade": 1.0}, 15, 1), ({"promenade": 1.0}, 14, 2), ({"promenade": 1.0}, 5, 3),
             ({"transit": 1.0}, 16, 1), ({"transit": 1.0}, 8, 2), ({"transit": 1.0}, 2, 3), ({"atrium": 1.0}, 6, 1), ({"atrium": 1.0}, 4, 2), ({"atrium": 1.0}, 1, 3), ({"deck": 1.0}, 4, 1), ({"deck": 1.0}, 3, 2), ({"homes": 1.0}, 9, 1), ({"homes": 1.0}, 5, 2), ({"commons": 1.0, "homes": .3, "market": .3}, 3, 1),
             ({"concourse": 1.0, "market": 1.0, "deck": .6}, 5, 1), ({"concourse": 1.0, "transit": 1.0, "promenade": .6}, 5, 1), ({"concourse": 1.0, "atrium": 1.0, "market": .6}, 4, 1), ({"transit": 1.0, "homes": 1.0, "concourse": .6}, 3, 1), ({"concourse": 1.0, "atrium": 1.0, "promenade": 1.0}, 2, 2), ({"docks": .5, "transit": 1.0, "concourse": 1.0}, 3, 1)]
    for areas, groups, n in crowd:
        for i in range(groups): R([{"job": "visitor"} for _ in range(n)], areas, FREE, float(rng.uniform(1.7, 2.35)) if n == 1 else float(rng.uniform(1.6, 1.95)), 110.0)
    for groups, n in ((9, 1), (2, 2)):                    # and those who prefer the dark
        for i in range(groups): R([{"job": "shady"} for _ in range(n)], {"black": 1.0}, FREE, float(rng.uniform(1.3, 1.7)), 110.0)
    kids(P, W)
    out = {"round": ROUND, "people": P.folk}
    raw = json.dumps(out, separators=(",", ":")).encode()
    build.gz(DATA + "station_aliens.map", raw)
    areas = {}
    for p in P.folk:
        for a in p["acts"]: areas.setdefault(area_of({"p": (a[4], a[6]), "y": a[5]}), [0.0])[0] += (a[1] - a[0]) / ROUND
    print("%d people, %d of them regulars, %d KB, %.0f s" % (len(P.folk), n0, os.path.getsize(DATA + "station_aliens.map") // 1024, time.time() - t))
    print("standing or sitting, on average:", {k: round(v[0], 1) for k, v in areas.items()})
    print("walking, on average: %.1f" % sum((a[2] - a[1]) / ROUND for p in P.folk for a in p["acts"]))


def kids(P, W):
    """Three children who chase each other round the pool of the atrium, stop to laugh, and run on."""
    pts = [at(a, 22.0) for a in range(0, 361, 6)]
    if min(W.room("atrium", p) for p in pts) < BODY: print("no room for the children"); return
    for k in range(3):
        acts, t, v = [], 0.0, 4.3
        n = 45
        for i in range(n):                                # each run is 120 degrees on, so the round ends where it began
            a0 = 120.0 * i + k * 4.0
            a1 = a0 + 120.0
            way = [at(a0 + (a1 - a0) * j / 30, 22.0 + 0.5 * math.sin(j * 0.6 + k)) for j in range(31)]
            run = sum(math.dist(p, q) for p, q in zip(way, way[1:])) / v + 1.4
            stay_ = ROUND / n - run
            x, z = at(a0, 22.0 + 0.5 * math.sin(k))
            ox, oz = out(a0 + 90 if k == 0 else a0 - 60)
            acts.append([round(t, 2), round(t + stay_ + k * 0.5, 2), round(t + ROUND / n, 2), "play", round(x, 2), ATRIUM_FLOOR, round(z, 2), round(math.atan2(-ox, -oz), 3), 800, [[ATRIUM_FLOOR, [round(float(c), 2) for q in way for c in q]]]])
            t += ROUND / n
        P.folk.append({"job": "kid", "id": "pell" if k == 0 else "", "acts": acts})


if __name__ == "__main__": main()
