"""Drawing tools for built places, the baker, and a quick preview picture.

    from kit import *
    p = Place("earth_example", "Example", "earth", lat=41.89, lon=12.49, r=60, kind="ruin", text="One line.")
    a = p.piece("hall", 20, 12, 14, sit="ground", y=1, base="stone")
    a[0:20, 0, 0:14] = "travertine"
    p.bake()

x grows east, z grows south, y up. A piece starts out as "keep" everywhere (leaves the land alone); "air" carves.
See PLACES.md in the project's toolchain folder and README.md here."""
import collections, gzip, hashlib, json, math, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "../.."))
DATA = os.path.join(ROOT, "game/project/data")
SIZES = {"earth": 315392, "oruna": 315392, "luna": 78848, "ashka": 78848, "mirel": 53248, "aeris": 163840}
ALL = []  # every place made in this run


# ---------------------------------------------------------------- noise and dice
def rng(*seed):
    return np.random.default_rng(int(hashlib.sha256(repr(seed).encode()).hexdigest()[:12], 16))


def noise2(w, d, cell, seed):
    """Smooth noise, 0 to 1, on a w by d grid."""
    g = rng("n2", seed).random((int(w / cell) + 3, int(d / cell) + 3))
    x, z = np.arange(w) / cell, np.arange(d) / cell
    ix, iz = x.astype(int), z.astype(int)
    s = lambda t: t * t * (3 - 2 * t)
    tx, tz = s(x - ix)[:, None], s(z - iz)[None, :]
    a, b, c, e = g[np.ix_(ix, iz)], g[np.ix_(ix + 1, iz)], g[np.ix_(ix, iz + 1)], g[np.ix_(ix + 1, iz + 1)]
    return (a * (1 - tx) + b * tx) * (1 - tz) + (c * (1 - tx) + e * tx) * tz


def noise3(w, h, d, cell, seed):
    """Smooth noise, 0 to 1, indexed x, y, z."""
    n = [int(v / cell) + 3 for v in (w, h, d)]
    g = rng("n3", seed).random(n)
    s = lambda t: t * t * (3 - 2 * t)
    ax = [np.arange(v) / cell for v in (w, h, d)]
    i = [a.astype(int) for a in ax]
    t = [s(a - k) for a, k in zip(ax, i)]
    g = g[i[0]] * (1 - t[0])[:, None, None] + g[i[0] + 1] * t[0][:, None, None]
    g = g[:, i[1]] * (1 - t[1])[None, :, None] + g[:, i[1] + 1] * t[1][None, :, None]
    return g[:, :, i[2]] * (1 - t[2])[None, None, :] + g[:, :, i[2] + 1] * t[2][None, None, :]


# ---------------------------------------------------------------- places and pieces
class Piece:
    def __init__(self, place, name, w, h, d, at, sit, y, base, anchor):
        self.p, self.name, self.w, self.h, self.d = place, name, w, h, d
        self.dx, self.dz = at if at is not None else (-(w // 2), -(d // 2))
        self.sit, self.y, self.base = sit, y, base
        self.ax, self.az = anchor if anchor else (w // 2, d // 2)
        self.v = np.zeros((w, h, d), np.uint8)
        self.X, self.Y, self.Z = np.ogrid[:w, :h, :d]

    def _i(self, name):
        return name if isinstance(name, (int, np.integer, np.ndarray)) else self.p.num(name)

    def __setitem__(self, key, name):
        self.v[key] = self._i(name)

    def __getitem__(self, key):
        return self.v[key]

    def solid(self):
        return self.v > 1

    # ---- shapes; every one takes a block name last and stays inside the piece
    def _cut(self, x0, y0, z0, x1, y1, z1):
        return (slice(max(0, x0), max(0, x1 + 1)), slice(max(0, y0), max(0, y1 + 1)), slice(max(0, z0), max(0, z1 + 1)))

    def box(self, x0, y0, z0, x1, y1, z1, name):
        """Filled box, both corners included. With piece.either = True the corners may come in any order (else a swapped box is empty)."""
        if getattr(self, "either", False): x0, x1, z0, z1 = min(x0, x1), max(x0, x1), min(z0, z1), max(z0, z1)
        self.v[self._cut(x0, y0, z0, x1, y1, z1)] = self._i(name)

    def walls(self, x0, y0, z0, x1, y1, z1, name, t=1):
        for a in ((x0, y0, z0, x0 + t - 1, y1, z1), (x1 - t + 1, y0, z0, x1, y1, z1), (x0, y0, z0, x1, y1, z0 + t - 1), (x0, y0, z1 - t + 1, x1, y1, z1)):
            self.box(*a, name)

    def room(self, x0, y0, z0, x1, y1, z1, wall, floor=None, roof=None, inside="air"):
        """Walls with a cleared inside."""
        self.box(x0, y0, z0, x1, y1, z1, inside)
        self.walls(x0, y0, z0, x1, y1, z1, wall)
        if floor: self.box(x0, y0, z0, x1, y0, z1, floor)
        if roof: self.box(x0, y1, z0, x1, y1, z1, roof)

    def cyl(self, cx, y0, cz, r, y1, name, inner=0, rz=None, squash=2):
        """Upright round (or oval) column from y0 to y1. inner: radius left hollow."""
        q = (np.abs((self.X[:, 0, :] - cx) / r) ** squash + np.abs((self.Z[:, 0, :] - cz) / (rz or r)) ** squash) <= 1
        if inner:
            k = inner / r
            q &= (np.abs((self.X[:, 0, :] - cx) / (r * k)) ** squash + np.abs((self.Z[:, 0, :] - cz) / ((rz or r) * k)) ** squash) > 1
        self.v[:, max(0, y0):y1 + 1, :][np.broadcast_to(q[:, None, :], (self.w, len(range(self.h)[max(0, y0):y1 + 1]), self.d))] = self._i(name)

    def near(self, cx, cy, cz, r, ry=None):
        """The part of the box within r of a point: its slices and its X, Y, Z."""
        ry = ry or r
        s = tuple(slice(max(0, int(c - q) - 1), max(0, min(n, int(c + q) + 3))) for c, q, n in ((cx, r, self.w), (cy, ry, self.h), (cz, r, self.d)))
        return s, self.X[s[0]], self.Y[:, s[1]], self.Z[:, :, s[2]]

    def dome(self, cx, cy, cz, r, name, ry=None, shell=0, up=True):
        """Half ball (or whole with up=False). shell: wall thickness, 0 for solid."""
        ry = ry or r
        s, X, Y, Z = self.near(cx, cy, cz, r, ry)
        q = ((X - cx) / r) ** 2 + ((Y - cy) / ry) ** 2 + ((Z - cz) / r) ** 2
        m = q <= 1
        if shell: m &= (((X - cx) / (r - shell)) ** 2 + ((Y - cy) / max(1, ry - shell)) ** 2 + ((Z - cz) / (r - shell)) ** 2) > 1
        if up: m &= Y >= cy
        self.v[s][m] = self._i(name)

    def cone(self, cx, y0, cz, r, y1, name, r1=0.0, square=False):
        """Tapers from r at y0 to r1 at y1."""
        k = r + (r1 - r) * (self.Y - y0) / max(1, y1 - y0)
        a, b = np.abs(self.X - cx), np.abs(self.Z - cz)
        m = (np.maximum(a, b) <= k) if square else (a * a + b * b <= k * k)
        m = m & (self.Y >= y0) & (self.Y <= y1)
        self.v[m] = self._i(name)

    def line(self, a, b, name, t=0.6, over=True):
        """Straight beam between two points, t is half its thickness."""
        a, b = np.array(a, float), np.array(b, float)
        n = int(np.abs(b - a).max() * 2) + 1
        r = int(math.ceil(t - 0.5))
        for k in range(n + 1):
            c = a + (b - a) * k / n
            lo = np.floor(c - r + 0.5 - (t % 1 if t < 1 else 0) * 0).astype(int)
            hi = np.floor(c + r + 0.5).astype(int)
            s = self._cut(*lo, *hi)
            if over: self.v[s] = self._i(name)
            else: self.v[s] = np.where(self.v[s] > 1, self.v[s], self._i(name))

    def curve(self, f, name, n=200, t=0.6, over=True):
        """Beam along f(0..1) -> (x, y, z)."""
        pts = [f(k / n) for k in range(n + 1)]
        for a, b in zip(pts, pts[1:]): self.line(a, b, name, t, over)

    def arch(self, axis, at, thick, c, y0, half, name="air", rise=None):
        """Round-topped opening. axis 'x': passes through along x, centred on z=c; at..at+thick-1 is its depth."""
        rise = rise if rise is not None else half
        for k in range(-int(half), int(half) + 1):
            top = y0 + rise + int(round(math.sqrt(max(0, (half + 0.4) ** 2 - k * k))))
            if axis == "x": self.box(at, y0, c + k, at + thick - 1, top - 1, c + k, name)
            else: self.box(c + k, y0, at, c + k, top - 1, at + thick - 1, name)

    def spiral(self, cx, cz, y0, y1, name="old_steel", r=1, pole="girder_steel", floors=()):
        """A winding stair from floor y0 to floor y1, 2 r + 1 blocks wide. Stairs on the same spot join up. floors: levels that get a landing."""
        for f in floors: self.box(cx - r - 1, f, cz - r - 1, cx + r + 1, f, cz + r + 1, name)
        ring = [(-1, -1), (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0)]
        wide = [(-2, -2), (-1, -2), (0, -2), (1, -2), (2, -2), (2, -1), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (-1, 2), (-2, 2), (-2, 1), (-2, 0), (-2, -1)]
        for y in range(y0, y1 + 1):
            i = y % 8
            for u, w in [ring[i]] + (wide[i * 2:i * 2 + 2] if r == 2 else []):
                if y > y0: self.box(cx + u, y, cz + w, cx + u, y, cz + w, name)
                self.box(cx + u, y + 1, cz + w, cx + u, y + 3, cz + w, "air")
            if pole: self.box(cx, y, cz, cx, y + (1 if y == y1 else 0), cz, pole)

    def flight(self, x, y, z, dx, dz, n, name, wide=1, up=1, under=None):
        """n steps from (x, y, z), each one block further and higher (up=-1: lower), wide blocks to both sides."""
        for k in range(n):
            u, h, w = x + dx * k, y + up * k, z + dz * k
            q = (abs(dz) * wide, abs(dx) * wide)
            self.box(u - q[0], h, w - q[1], u + q[0], h, w + q[1], name); self.box(u - q[0], h + 1, w - q[1], u + q[0], h + 4, w + q[1], "air")
            if under is not None: self.box(u - q[0], under, w - q[1], u + q[0], h - 1, w + q[1], name)

    def gable(self, x0, y0, z0, x1, z1, roof, wall=None, along="x", over=1, step=1, thick=1):
        """Pitched roof whose ridge runs along x or z. over: how far it hangs out. Gives back the ridge height."""
        a0, a1 = (z0 - over, z1 + over) if along == "x" else (x0 - over, x1 + over)
        b0, b1 = (x0 - over, x1 + over) if along == "x" else (z0 - over, z1 + over)
        k, y = 0, y0
        while a0 + k <= a1 - k:
            for s in (a0 + k, a1 - k):
                q = (b0, y, s, b1, y + thick - 1, s) if along == "x" else (s, y, b0, s, y + thick - 1, b1)
                self.box(*q, roof)
            if wall and k >= over:
                for e in ((x0, x1) if along == "x" else (z0, z1)):
                    q = (e, y0, a0 + k + 1, e, y + thick - 2 if thick > 1 else y - 1, a1 - k - 1) if along == "x" else (a0 + k + 1, y0, e, a1 - k - 1, y - 1, e)
                    for yy in (y,):
                        r = (e, yy, a0 + k + 1, e, yy, a1 - k - 1) if along == "x" else (a0 + k + 1, yy, e, a1 - k - 1, yy, e)
                        self.box(*r, wall)
            k += 1
            y += step
        return y - step

    def hip(self, x0, y0, z0, x1, z1, roof, over=1, step=1, top=None):
        """Roof sloping on all four sides."""
        k, y = -over, y0
        while x0 + k <= x1 - k and z0 + k <= z1 - k:
            self.walls(x0 + k, y, z0 + k, x1 - k, y + step - 1, z1 - k, roof)
            if min(x1 - x0 - 2 * k, z1 - z0 - 2 * k) <= 1: self.box(x0 + k, y, z0 + k, x1 - k, y, z1 - k, top or roof)
            k += 1
            y += step
        return y - step

    def windows(self, x0, y0, z0, x1, y1, z1, name, w=1, h=2, gx=2, gy=2, lit=None, share=0.0, seed=0, skip=0.0):
        """Rows of windows in a flat wall, or in all four walls if both axes have an extent. share: how many are lit."""
        if x0 != x1 and z0 != z1:
            for k, q in enumerate(((x0, z0, x1, z0), (x0, z1, x1, z1), (x0, z0, x0, z1), (x1, z0, x1, z1))): self.windows(q[0], y0, q[1], q[2], y1, q[3], name, w, h, gx, gy, lit, share, (seed, k), skip)
            return
        r = rng("win", self.p.id, seed, x0, y0, z0)
        along = 0 if z0 == z1 else 2
        a0, a1 = (x0, x1) if along == 0 else (z0, z1)
        span = a1 - a0 + 1
        n = (span + gx) // (w + gx)
        pad = (span - n * (w + gx) + gx) // 2
        for y in range(y0, y1 - h + 2, h + gy):
            for k in range(n):
                if skip and r.random() < skip: continue
                a = a0 + pad + k * (w + gx)
                m = lit if lit and r.random() < share else name
                q = (a, y, z0, a + w - 1, y + h - 1, z0) if along == 0 else (x0, y, a, x0, y + h - 1, a + w - 1)
                self.box(*q, m)

    def put(self, x, y, z, name, back="n", on=False, flip=False):
        """A piece of furniture, a door or a real stair with all its parts. back: the side its back stands against (n, w, s, e);
        a bed has its head there, a stair climbs that way, a door's sheet hangs on that side of its block. on: open or lit. flip: upside down, or a door hinged right."""
        for u, v, w, n in parts(name, back, on, flip): self.box(x + u, y + v, z + w, x + u, y + v, z + w, n)

    def homely(self, wood="oak", seed=0, share=0.14, doors=0.6, kitchen=False, area=None):
        """Real furniture for houses that are already drawn: two blocks of wool on a floor under a roof become a bed with something beside it, narrow
        doorways get a door that stands open, lamps under a ceiling hang from it, and bare spots along inside walls get a few pieces. Paths to chests stay free."""
        r, v, names = rng("homely", self.p.id, self.name, seed), self.v, self.p.pal
        full = np.zeros(256, bool); soft = np.zeros(256, bool)
        for i, n in enumerate(names):
            full[i] = i > 1 and n in opaque(); soft[i] = n in ("snow_block", "water") or "leaves" in n or "log" in n
        bare = np.zeros(256, bool)                   # caves and mines stay empty
        for i, n in enumerate(names): bare[i] = n in ("stone", "dirt", "coarse_dirt", "gravel", "sand", "red_sand", "granite", "limestone", "andesite", "moss_block", "grass_block")
        S = full[v] & ~soft[v]; free = v <= 1; w, h, d = v.shape
        roof = np.zeros_like(S)                      # a ceiling 3 to 8 blocks above this one
        for k in range(3, 9): roof[:, :h - k] |= S[:, k:]
        for i, n in enumerate(names):
            if "awning" in n: roof &= ~np.isin(v, [i])
        inside = roof & (v != 0)
        keep = np.zeros((w, d), bool)
        for c in self.p.chests:
            if c["piece"] == self.name: keep[max(0, c["x"] - 2):c["x"] + 3, max(0, c["z"] - 2):c["z"] + 3] = True
        side = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}; back = {"n": "s", "s": "n", "w": "e", "e": "w"}; count = collections.Counter()
        ok = lambda x, z: 1 < x < w - 2 and 1 < z < d - 2 and (area is None or area[0] <= x <= area[2] and area[1] <= z <= area[3])
        have = furniture()
        # beds
        for i, n in enumerate(list(names)):
            if not n.endswith("_wool") or n[:-5] + "_bed" not in have: continue
            for x, y, z in np.argwhere((v == i) & inside):
                if not ok(x, z) or v[x, y, z] != i or not S[x, y - 1, z] or not free[x, y + 1, z]: continue
                near = [q for q, (a, b) in side.items() if v[x + a, y, z + b] == i]
                if len(near) != 1: continue
                a, b = side[near[0]]
                if sum(v[x + a + e, y, z + b + f] == i for e, f in side.values()) != 1 or not S[x + a, y - 1, z + b] or not free[x + a, y + 1, z + b]: continue
                head = near[0] if S[x + 2 * a, y, z + 2 * b] or S[x + 2 * a, y + 1, z + 2 * b] else back[near[0]]
                fx, fz = (x, z) if head == near[0] else (x + a, z + b)
                v[x, y, z] = v[x + a, y, z + b] = 1; self.put(fx, y, fz, n[:-5] + "_bed", head); count["beds"] += 1
                hx, hz = fx + side[head][0], fz + side[head][1]
                for q in ("nswe" if head in "we" else "wens")[:2]:
                    e, f = side[q]
                    if ok(hx + e, hz + f) and v[hx + e, y, hz + f] == 1 and S[hx + e, y - 1, hz + f] and not keep[hx + e, hz + f] and (S[hx + e + side[head][0], y, hz + f + side[head][1]]):
                        self.put(hx + e, y, hz + f, "nightstand", head); break
        # doors
        shut = np.zeros((w, d), bool)
        for x, y, z in np.argwhere((v == 1) & (np.roll(v, -1, 1) == 1) & np.roll(S, 1, 1)):
            if not ok(x, z) or y + 5 >= h or S[x, y + 2, z] == S[x, y + 3, z] == False: continue
            for (a, b), t in (((1, 0), "n"), ((0, 1), "w")):
                u, m = v[x - a, y, z - b], v[x + a, y, z + b]
                if u != m or not S[x - a, y:y + 2, z - b].all() or not S[x + a, y:y + 2, z + b].all(): continue
                if not all(free[x + s * b, y:y + 2, z + s * a].all() and S[x + s * b, y - 1, z + s * a] and not (S[x + s * b - a, y, z + s * a - b] and S[x + s * b + a, y, z + s * a + b]) for s in (-1, 1)): continue
                shut[x - 2:x + 3, z - 2:z + 3] = True
                if r.random() > doors: continue
                if not S[x, y + 2, z]: v[x, y + 2, z] = v[x - a, y + 1, z - b]
                self.put(x, y, z, wood + "_door", t, on=True, flip=r.random() < 0.5); count["doors"] += 1; break
        # lamps that hang
        for n, to in (("lamp", "ceiling_light"), ("lantern", "pendant_lamp")):
            if n not in names: continue
            for x, y, z in np.argwhere((v == names.index(n)) & np.roll(S, -1, 1)):
                if ok(x, z) and all(free[x + a, y, z + b] for a, b in side.values()) and free[x, y - 1, z]: v[x, y, z] = 1; self.put(x, y, z, to, on=True); count["lamps"] += 1
        # in the middle of a room: a table with chairs under a lamp, or a rug
        cloth = ("red", "blue", "green", "yellow", "orange", "purple", "brown", "cyan")
        for x, y, z in np.argwhere((v == 1) & roof & np.roll(S, 1, 1) & (np.roll(v, -1, 1) == 1)):
            if not ok(x, z) or bare[v[x, y - 1, z]] or r.random() > share * 1.5: continue
            q = (slice(x - 2, x + 3), slice(z - 2, z + 3))
            if shut[q].any() or keep[q].any() or not (v[q[0], y, q[1]] == 1).all() or not (v[q[0], y + 1, q[1]] == 1).all() or not S[q[0], y - 1, q[1]].all() or not roof[q[0], y, q[1]].all(): continue
            if r.random() < 0.6:
                self.put(x, y, z, wood + "_table"); e = r.random() < 0.5
                for t in ("we" if e else "ns"): self.put(x + side[t][0], y, z + side[t][1], wood + "_chair", t)
                up = next((k for k in range(y + 2, min(h - 1, y + 7)) if v[x, k, z] != 1), None)
                if up and S[x, up, z] and up > y + 2: self.put(x, up - 1, z, "pendant_lamp", on=True)
            else:
                c = cloth[int(r.integers(0, len(cloth)))]
                for i in (-1, 0, 1):
                    for j in (-1, 0, 1): self.put(x + i, y, z + j, c + "_rug")
            shut[x - 4:x + 5, z - 4:z + 5] = True; count["sets"] += 1
        # along the walls
        things = [wood + "_chair", "potted_plant", "dresser", "bookcase", "wardrobe", "coffee_table", wood + "_table", "bench"] + (["kitchen_counter", "stove", "kitchen_sink", "fridge"] if kitchen else ["vase", wood + "_chair"])
        for x, y, z in np.argwhere((v == 1) & roof & np.roll(S, 1, 1) & (np.roll(v, -1, 1) == 1)):
            if not ok(x, z) or keep[x, z] or shut[x, z] or r.random() > share or v[x, y, z] != 1: continue
            for q, (a, b) in side.items():
                if not (S[x + a, y, z + b] and S[x + a, y + 1, z + b]) or bare[v[x + a, y + 1, z + b]] or bare[v[x, y - 1, z]]: continue
                around = [(x + i, z + j) for i in range(-1, 2) for j in range(-1, 2) if (i * a + j * b) <= 0 and (i, j) != (0, 0)]
                if all(free[i, y, j] and v[i, y, j] == 1 and S[i, y - 1, j] for i, j in around): self.put(x, y, z, things[int(r.integers(0, len(things)))], q); shut[x - 1:x + 2, z - 1:z + 2] = True; count["pieces"] += 1
                break
        return dict(count)

    def paste(self, other, x, y, z, turn=0, mirror=False):
        """Copies another piece (or array) in, skipping its keep cells."""
        a = other.v if isinstance(other, Piece) else other
        if mirror: a = a[::-1]
        a = np.rot90(a, turn, (0, 2))
        x0, y0, z0 = max(0, x), max(0, y), max(0, z)
        x1, y1, z1 = min(self.w, x + a.shape[0]), min(self.h, y + a.shape[1]), min(self.d, z + a.shape[2])
        if x0 >= x1 or y0 >= y1 or z0 >= z1: return
        s = a[x0 - x:x1 - x, y0 - y:y1 - y, z0 - z:z1 - z]
        t = self.v[x0:x1, y0:y1, z0:z1]
        t[s > 0] = s[s > 0]

    # ---- age
    def swap(self, names, to, share, cell=6, seed=0, area=None, rough=0.25):
        """Turns patches of some blocks into another, such as clean stone into mossy stone."""
        s = area or (slice(None),) * 3
        v = self.v[s]
        ids = [self.p.num(n) for n in ([names] if isinstance(names, str) else names)]
        n = noise3(*v.shape, cell, (self.p.id, "swap", to, seed)) * (1 - rough) + rough * rng(self.p.id, "sw", to, seed).random(v.shape)
        cut = np.quantile(n[::3, ::2, ::3], 1 - share)
        v[np.isin(v, ids) & (n > cut)] = self.p.num(to)

    def sweep(self, y, area=None):
        """Keeps wild plants off paved ground and water at height y. Needed where a pad has the flag keep_plants."""
        soil = [self.p.num(n) for n in ("grass_block", "jungle_grass", "autumn_grass", "savanna_grass", "moss_block", "forest_floor", "dirt")]
        v = self.v[area or (slice(None),) * 3]
        for k in (1, 2, 3): v[:, y + k][(v[:, y] > 1) & ~np.isin(v[:, y], soil) & (v[:, y + k] == 0)] = 1

    def crumble(self, height, rough=6, cell=9, seed=0, area=None, keep=()):
        """Everything above a ragged line falls away. height: a number, or an array over x, z."""
        s = area or (slice(None),) * 3
        v = self.v[s]
        w, h, d = v.shape
        top = np.broadcast_to(np.asarray(height, float), (w, d)) + (noise2(w, d, cell, (self.p.id, "cr", seed)) - 0.5) * 2 * rough
        top = top + (rng(self.p.id, "cr2", seed).random((w, d)) - 0.5) * 1.5
        m = (np.arange(h)[None, :, None] > top[:, None, :]) & (v > 1)
        for k in keep: m &= v != self.p.num(k)
        v[m] = 1

    def holes(self, share, cell=5, seed=0, area=None, names=None, to="air"):
        """Bites out of walls and floors."""
        s = area or (slice(None),) * 3
        v = self.v[s]
        n = noise3(*v.shape, cell, (self.p.id, "ho", seed))
        m = (n > np.quantile(n[::3, ::2, ::3], 1 - share)) & (v > 1)
        if names: m &= np.isin(v, [self.p.num(k) for k in names])
        v[m] = self.p.num(to)

    def settle(self, area=None):
        """Drops blocks that hang free after damage (nothing solid below, beside or connected within two steps)."""
        s = area or (slice(None),) * 3
        v = self.v[s]
        held = np.zeros(v.shape, bool)
        solid = v > 1
        held[:, 0] = solid[:, 0]
        for y in range(1, v.shape[1]):
            h = held[:, y - 1] & solid[:, y]
            for _ in range(7):
                g = h.copy()
                g[1:] |= h[:-1]; g[:-1] |= h[1:]; g[:, 1:] |= h[:, :-1]; g[:, :-1] |= h[:, 1:]
                g &= solid[:, y]
                if (g == h).all(): break
                h = g
            held[:, y] = h
        v[solid & ~held] = 1

    def vines(self, share, seed=0, long=7, area=None, on=None, top=False):
        """Ivy that spreads down walls from ledges and roof edges."""
        s = area or (slice(None),) * 3
        v = self.v[s]
        w, h, d = v.shape
        solid = v > 1
        free = ~solid
        r = rng(self.p.id, "vine", seed)
        patch = noise3(w, h, d, 11, (self.p.id, "vp", seed))
        cut = np.quantile(patch[::3, ::3, ::3], 1 - min(1, share * 2.2))
        vine = self.p.num("hanging_vines")
        ivy = self.p.num("ivy_block")
        for ax, sh in ((0, 1), (0, -1), (2, 1), (2, -1)):
            nb = np.roll(solid, sh, ax)
            edge = [slice(None)] * 3
            edge[ax] = 0 if sh == 1 else -1
            nb[tuple(edge)] = False
            spot = free & nb & (patch > cut) & (r.random(v.shape) < 0.16)
            # begin where the wall ends above, or anywhere with small chance
            above = np.ones_like(solid); above[:, :-1] = ~np.roll(nb, -1, 1)[:, :-1]
            spot &= above | (r.random(v.shape) < 0.2)
            xs, ys, zs = np.nonzero(spot)
            ln = r.integers(2, long + 1, len(xs))
            thick = r.random(len(xs)) < 0.35
            for k in range(long):
                go = k < ln
                yy = ys - k
                go &= yy >= 0
                a, b, c = xs[go], yy[go], zs[go]
                ok = free[a, b, c]
                a, b, c, t = a[ok], b[ok], c[ok], thick[go][ok] & (k < 2)
                v[a, b, c] = np.where(t, ivy, vine)
        if top: self.grow(top if isinstance(top, float) else 0.12, seed, area)

    def grow(self, share, seed=0, area=None, what=("moss_block",), plants=("tall_grass", "fern"), min_y=1, fill=0.75):
        """Moss, grass and ferns on flat open tops. fill: 1 gives closed patches, which cost far fewer faces."""
        s = area or (slice(None),) * 3
        v = self.v[s]
        w, h, d = v.shape
        r = rng(self.p.id, "grow", seed)
        n = noise2(w, d, 7, (self.p.id, "gr", seed))
        spot = (n > np.quantile(n, 1 - min(1, share * 1.6))) & (r.random((w, d)) < fill)
        for y in range(min_y, h - 1):
            m = (v[:, y] > 1) & (v[:, y + 1] < 2) & spot
            if not m.any(): continue
            v[:, y][m] = r.choice([self.p.num(k) for k in what], int(m.sum()))
            g = m & (r.random((w, d)) < 0.45)
            v[:, y + 1][g] = r.choice([self.p.num(k) for k in plants], int(g.sum()))

    def rubble(self, blocks, amount, y=0, seed=0, area=None, high=3):
        """Heaps of fallen stones on the floor at height y. area: x0, z0, x1, z1."""
        x0, z0, x1, z1 = area or (0, 0, self.w - 1, self.d - 1)
        w, d = x1 - x0 + 1, z1 - z0 + 1
        n = noise2(w, d, 5, (self.p.id, "ru", seed)) * 0.7 + noise2(w, d, 2, (self.p.id, "ru2", seed)) * 0.3
        cut = np.quantile(n, 1 - amount)
        up = np.where(n > cut, 1 + (n - cut) / max(1e-6, n.max() - cut) * high, 0).astype(int)
        r = rng(self.p.id, "rub", seed)
        ids = [self.p.num(b) for b in blocks]
        for k in range(high + 1):
            if y + k >= self.h: break
            t = self.v[x0:x1 + 1, y + k, z0:z1 + 1]
            m = (up > k) & (t < 2)
            t[m] = r.choice(ids, int(m.sum()))

    def turf(self, y, r, name="grass_block", cx=None, cz=None, seed=0, soft=0.25, plants=(), share=0.04, only=None):
        """Lays ground with a ragged round edge where nothing has been drawn yet, so a place on a beach still has its lawn."""
        cx, cz = self.w / 2 if cx is None else cx, self.d / 2 if cz is None else cz
        n = noise2(self.w, self.d, 17, (self.p.id, "turf", seed)) * 0.7 + noise2(self.w, self.d, 5, (self.p.id, "turf2", seed)) * 0.3
        d = np.hypot(np.arange(self.w)[:, None] - cx, np.arange(self.d)[None, :] - cz)
        m = (d < r * (1 - soft + 2 * soft * (n - 0.35))) & (self.v[:, y] == 0)
        if only is not None: m &= only
        self.v[:, y][m] = self._i(name)
        if plants and y + 1 < self.h:
            dice = rng(self.p.id, "tp", seed)
            drift = noise2(self.w, self.d, 9, (self.p.id, "tq", seed))
            g = m & (self.v[:, y + 1] == 0) & (dice.random(m.shape) < share * 2.4 * np.clip(drift * 2.4 - 0.7, 0.05, 1.6))
            self.v[:, y + 1][g] = dice.choice([self.p.num(k) for k in plants], int(g.sum()))
        return m

    # ---- things to scatter
    def tree(self, x, y, z, size=1.0, log="oak_log", leaves="oak_leaves", seed=0, bare=False):
        """Broad tree with a crown of several clumps."""
        r = rng("tree", self.p.id, seed, x, z)
        h = max(3, int(round((6 + r.random() * 3) * size)))
        self.box(x, y, z, x, y + h, z, log)
        if size > 1.5: self.box(x, y, z, x + 1, y + h - 1, z + 1, log)
        if bare: return
        lf = self._i(leaves)
        for k in range(3 + int(size * 2)):
            a = r.random() * 6.283
            q = 0 if k == 0 else r.random() * 2.2 * size
            cx, cz, cy = x + math.cos(a) * q, z + math.sin(a) * q, y + h + (1 if k == 0 else r.random() * 2.4 * size - 1.6 * size)
            rr = (2.2 + r.random() * 1.0) * size
            s, X, Y, Z = self.near(cx, cy, cz, rr)
            m = ((X - cx) / rr) ** 2 + ((Y - cy) / (rr * 0.72)) ** 2 + ((Z - cz) / rr) ** 2 <= 1
            m &= (self.v[s] < 2) & (((X * 7 + Y * 13 + Z * 5 + k) % 11) > 0)
            self.v[s][m] = lf

    def pine(self, x, y, z, h=12, log="spruce_log", leaves="spruce_leaves"):
        for k in range(h // 5, h + 1):
            t = (h - k) / h
            q = max(0, round(t * h * 0.3 + (0.9 if (h - k) % 3 else -0.6)))
            x0, z0 = max(0, x - q), max(0, z - q)
            m = np.abs(np.arange(x0, min(self.w, x + q + 1)) - x)[:, None] + np.abs(np.arange(z0, min(self.d, z + q + 1)) - z)[None, :] <= q
            if y + k < self.h:
                s = self.v[x0:x + q + 1, y + k, z0:z + q + 1]
                s[m & (s < 2)] = self._i(leaves)
        self.box(x, y, z, x, y + h - 1, z, log)

    def cypress(self, x, y, z, h=11, leaves="spruce_leaves", log="spruce_log"):
        self.box(x, y, z, x, y + 1, z, log)
        for k in range(1, h):
            q = 1 if 1 < k < h - 3 else 0
            self.box(x - q, y + k, z, x + q, y + k, z, leaves)
            self.box(x, y + k, z - q, x, y + k, z + q, leaves)

    def palm(self, x, y, z, h=9, seed=0):
        r = rng("palm", seed, x, z)
        lx, lz = r.integers(-2, 3), r.integers(-2, 3)
        for k in range(h): self.box(x + int(lx * (k / h) ** 2), y + k, z + int(lz * (k / h) ** 2), x + int(lx * (k / h) ** 2), y + k, z + int(lz * (k / h) ** 2), "palm_log")
        x, z = x + int(lx), z + int(lz)
        for a in range(8):
            c, s = [(1, 0), (0, 1), (-1, 0), (0, -1), (1, 1), (-1, 1), (-1, -1), (1, -1)][a]
            for k in range(1, 5 if a < 4 else 4): self.box(x + c * k, y + h - (k > 2) - (k > 3), z + s * k, x + c * k, y + h - (k > 2) - (k > 3), z + s * k, "palm_leaves")
        self.box(x, y + h, z, x, y + h + 1, z, "palm_leaves")

    def lamp(self, x, y, z, h=4, post="dark_beam", light="street_lantern"):
        self.box(x, y, z, x, y + h - 1, z, post)
        self.box(x, y + h, z, x, y + h, z, light)

    def car(self, x, y, z, along="x", body="container_blue", seed=0):
        """Wreck of a car, 5 by 2."""
        r = rng("car", seed, x, z)
        n, m = (4, 1) if along == "x" else (1, 4)
        self.box(x, y, z, x + n, y, z + m, body)
        a = (x + 1, y + 1, z, x + 3, y + 1, z + 1) if along == "x" else (x, y + 1, z + 1, x + 1, y + 1, z + 3)
        self.box(*a, "tower_glass" if r.random() < 0.6 else "rusty_steel")


class Place:
    def __init__(self, id, name, planet, x=None, z=None, r=40, kind="ruin", text="", lights=0, lat=None, lon=None, turn=0, protect=None, shift=(0, 0), **more):
        W = SIZES[planet]
        if lat is not None:
            x, z = (lon + 180) / 360 * W, (90 - lat) / 180 * W / 2
        self.id, self.name, self.planet, self.r, self.kind, self.text = id, name, planet, r, kind, text
        self.x, self.z, self.turn, self.lights = int(round(x)) + shift[0], int(round(z)) + shift[1], turn, lights
        self.pal, self.pieces, self.pads, self.chests = ["keep", "air"], [], [], []
        self.more = dict(more)
        self.fill = self.more.pop("fill", "stone" if planet == "earth" else None)
        if protect is not None: self.more["protect"] = protect
        ALL.append(self)

    def num(self, name):
        if name not in self.pal:
            assert name.split("~")[0] in colors(), f"no block called {name} ({self.id})"
            assert len(self.pal) < 250, "too many kinds of block in " + self.id
            self.pal.append(name)
        return self.pal.index(name)

    def piece(self, name, w, h, d, at=None, sit="ground", y=0, base=None, anchor=None):
        q = Piece(self, name, w, h, d, at, sit, y, base, anchor)
        self.pieces.append(q)
        return q

    def pad(self, radius, edge, y=0, flags="", at=(0, 0)):
        self.pads.append({"dx": int(at[0]), "dz": int(at[1]), "radius": float(radius), "edge": float(edge), "y": int(y), "flags": flags})

    def chest(self, piece, x, y, z, table="ruin_common", grade="chest"):
        self.chests.append({"x": int(x), "y": int(y), "z": int(z), "piece": piece.name, "table": table, "grade": grade})
        piece[x, y, z] = "loot_" + grade
        if y + 1 < piece.h and piece.v[x, y + 1, z] == 0: piece[x, y + 1, z] = "air"

    # ---- baking
    def record(self):
        ps = [{"name": q.name, "dx": int(q.dx), "dz": int(q.dz), "w": q.w, "h": q.h, "d": q.d, "sit": q.sit, "y": int(q.y), "base": q.base, "ax": int(q.ax), "az": int(q.az)} for q in self.pieces]
        for q in ps:
            if not q["base"]: del q["base"]
        out = {"id": self.id, "name": self.name, "planet": self.planet, "x": self.x, "z": self.z, "r": self.r, "kind": self.kind, "text": self.text,
               "turn": self.turn, "lights": self.lights, "palette": self.pal, "pads": self.pads, "pieces": ps, "chests": self.chests, **self.more}
        return out

    def _market(self):
        """The stalls and Game Tables of a town where people live, planned by game/tools/folk/stalls.py."""
        m = market().get(self.id)
        if not m: return
        more = [] if os.environ.get("MARKET") == "stalls" else [b for t in m.get("tables", []) for b in t["blocks"]]
        q = next(q for q in self.pieces if q.name == m["piece"])
        for x, y, z, name, back in m["blocks"] + more:
            for u, v, w, n in parts(name, back) if name in furniture() else [(0, 0, 0, name)]:
                # planned in the finished world, so a place that lies turned there needs them turned back
                a, c = x + u + int(q.dx), z + w + int(q.dz)
                for _ in range(int(self.turn) % 4): a, c = c, -a
                a, c = a - int(q.dx), c - int(q.dz)
                assert 0 <= a < q.w and 0 <= c < q.d, f"{self.id}: {name} stands outside"
                q[a, y + v, c] = n

    def bake(self, folder=None):
        if not self.pads and not self.more.pop("wild", False):  # wild=True: the land stays exactly as it is
            far = max(max(abs(q.dx), abs(q.dx + q.w), abs(q.dz), abs(q.dz + q.d)) for q in self.pieces)
            self.pad(far + 2, max(12, far // 3))
        if os.environ.get("MARKET") != "no": self._market()
        head, body = b"GPL1", []
        self.blocks = 0
        if self.fill:  # blocks nobody can see become one kind: smaller files, and truer colours far away
            seen = np.array([True, True] + [n not in opaque() for n in self.pal[2:]])
            self.pal.append(self.fill)
            self.more["fill"] = len(self.pal) - 1
            for q in self.pieces:
                shut = ~seen[q.v]
                hid = shut.copy()
                for ax in range(3):
                    lo, hi = [slice(None)] * 3, [slice(None)] * 3
                    lo[ax], hi[ax] = slice(1, None), slice(None, -1)
                    hid[tuple(lo)] &= shut[tuple(hi)]; hid[tuple(hi)] &= shut[tuple(lo)]
                    for e in (0, -1): lo[ax] = e; hid[tuple(lo)] = False
                q.v[hid] = self.more["fill"]
        at = {q.name: q for q in self.pieces}
        for i, c in enumerate(self.chests):  # later strokes must not bury or replace a chest
            v, x, y, z = at[c["piece"]].v, c["x"], c["y"], c["z"]
            assert self.pal[v[x, y, z]] == "loot_" + c["grade"], f"{self.id} chest {i}: drawn over with {self.pal[v[x, y, z]]}"
            assert any(self.pal[v[x + a, y + b, z + d]] not in opaque() for a, b, d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, 1, 0))), f"{self.id} chest {i} is walled in"
        for q in self.pieces:
            v = np.ascontiguousarray(q.v.transpose(2, 0, 1)).reshape(-1, q.h)  # z, x, then height
            n = len(v)
            last = q.h - np.argmax(v[:, ::-1] > 0, axis=1)
            last[(v == 0).all(axis=1)] = 0
            change = np.ones(v.shape, bool)
            change[:, 1:] = v[:, 1:] != v[:, :-1]
            change &= np.arange(q.h)[None, :] < last[:, None]
            c, y = np.nonzero(change)
            end = np.where(np.append(c[1:], -1) == c, np.append(y[1:], 0), last[c])
            body.append(np.bincount(c, minlength=n).astype("<u2").tobytes() + (end - y).astype(np.uint8).tobytes() + v[c, y].tobytes())
            self.blocks += int((v > 1).sum())
        raw = head + b"".join(body)
        folder = folder or os.path.join(DATA, "places")
        os.makedirs(folder, exist_ok=True)
        z = gzip.compress(raw, 9, mtime=0)
        path = os.path.join(folder, self.id + ".place")
        if not os.path.exists(path) or open(path, "rb").read() != z: open(path, "wb").write(z)
        self.rec = self.record()
        self.rec["sum"] = hashlib.sha256(raw).hexdigest()[:12]
        print(f"{self.id}: {self.blocks} blocks, {len(self.pal) - 2} kinds, {len(z) // 1024} KB")
        return self


def save_index(which):
    """Merges the places made in this run into places.<which>.json, in the design data and in the game."""
    for path in (os.path.join(ROOT, f"design/data/places.{which}.json"), os.path.join(DATA, f"places.{which}.json")):
        have = {}
        if os.path.exists(path): have = {p["id"]: p for p in json.load(open(path))["places"]}
        for p in ALL:
            if hasattr(p, "rec"): have[p.id] = p.rec
        with open(path, "w") as f:
            f.write('{"version":1,"places":[\n' + ",\n".join(json.dumps(have[k], separators=(",", ":"), ensure_ascii=False) for k in sorted(have)) + "\n]}\n")


# ---------------------------------------------------------------- quick look, without the game
_col = None


def block_files():
    """The game's block lists. GLOBE_BLOCKS can name another data folder to read first, such as one with newer blocks."""
    dirs = [d for d in (os.environ.get("GLOBE_BLOCKS"), DATA) if d]
    names = {f: d for d in reversed(dirs) for f in os.listdir(d) if f.startswith("blocks") and f.endswith(".json")}
    return [os.path.join(names[f], f) for f in sorted(names)]


_market = None


def market():
    global _market
    if _market is None:
        path = os.path.join(HERE, "market.json")
        _market = json.load(open(path)) if os.path.exists(path) else {}
    return _market


_furniture = None


def parts(name, back="n", on=False, flip=False):
    """The blocks a piece of furniture is made of: where each lies from the first one, and its name."""
    t = "nwse".index(back); b = furniture()[name]; on = on and "on" in b; flip = flip and "flip" in b
    for i, c in enumerate(b.get("cells", [{}])):
        u, v, w = c.get("at", [0, 0, 0])
        for _ in range(t): u, w = w, -u
        state = "-".join((["part%d" % i] if i else []) + (["on"] if on else []) + (["flip"] if flip else []))
        yield u, v, w, name + ("~" + state if state else "") + ("~%d" % t if t and b.get("turns", 1) > 1 else "")


def furniture():
    """Everything that is not a cube: how it turns and which parts it has."""
    global _furniture
    if _furniture is None: _furniture = {b["id"]: b for f in block_files() for b in json.load(open(f))["blocks"] if b["shape"] == "model"}
    return _furniture


def ways():
    """The names of all blocks, with every way a piece of furniture can stand (see scripts/pieces.gd)."""
    out = {b["id"] for f in block_files() for b in json.load(open(f))["blocks"]}
    for b in furniture().values():
        kinds = ["-".join((["part%d" % i] if i else []) + (["on"] if on else []) + (["flip"] if flip else []))
                 for i in range(len(b.get("cells", [{}]))) for on in range(1 + ("on" in b)) for flip in range(1 + ("flip" in b))]
        out |= {b["id"] + ("~" + k if k else "") + ("~%d" % t if t else "") for k in kinds for t in range(b.get("turns", 1))}
    return out


_opaque = None


def opaque():
    global _opaque
    if _opaque is None:
        _opaque = set()
        for f in block_files(): _opaque |= {b["id"] for b in json.load(open(f))["blocks"] if b["shape"] == "cube" and not b.get("transparent")}
    return _opaque


def colors():
    global _col
    if _col is None:
        _col = {}
        for f in block_files():
            for b in json.load(open(f))["blocks"]:
                    c = b.get("color_top", b.get("color", "#8a8a8a"))
                    a = [int(c[i:i + 2], 16) for i in (1, 3, 5)]
                    if b.get("moss"):
                        m = [int(b["moss"][i:i + 2], 16) for i in (1, 3, 5)]
                        a = [(p + q) // 2 for p, q in zip(a, m)]
                    _col[b["id"]] = a
    return _col


def preview(place, path, view=0, scale=3, ground="grass_block", only=None):
    """Draws the place at an angle from above. view: which corner to look from, 0 to 3."""
    from PIL import Image
    lo_x = min(q.dx for q in place.pieces); hi_x = max(q.dx + q.w for q in place.pieces)
    lo_z = min(q.dz for q in place.pieces); hi_z = max(q.dz + q.d for q in place.pieces)
    y0 = {}
    for q in place.pieces: y0[q.name] = q.y + (y0[q.sit] if q.sit in y0 else (0 if q.sit != "fixed" else -min(p.y for p in place.pieces if p.sit == "fixed")))
    lo_y = min(-3, min(y0.values())); hi_y = max(y0[q.name] + q.h for q in place.pieces)
    V = np.zeros((hi_x - lo_x, hi_y - lo_y, hi_z - lo_z), np.uint8)
    gnd = place.num(ground)
    V[:, :max(1, 1 - lo_y)] = gnd
    for q in place.pieces:
        if only and q.name not in only: continue
        s = V[q.dx - lo_x:q.dx - lo_x + q.w, y0[q.name] - lo_y:y0[q.name] - lo_y + q.h, q.dz - lo_z:q.dz - lo_z + q.d]
        s[q.v > 0] = q.v[q.v > 0]
    V[V == 1] = 0
    V = np.rot90(V, view, (0, 2))
    pal = np.array([colors().get(n.split("~")[0], [255, 0, 255]) for n in place.pal], float)
    w, h, d = V.shape
    # looking towards -x, -z from above: faces +x, +z and top are visible
    pad = np.zeros((w + 1, h + 1, d + 1), np.uint8); pad[:w, :h, :d] = V
    vis = (V > 0) & ((pad[1:, :h, :d] == 0) | (pad[:w, :h, 1:] == 0) | (pad[:w, 1:, :d] == 0))
    x, y, z = np.nonzero(vis)
    order = np.argsort(x + z + y, kind="stable")
    x, y, z = x[order], y[order], z[order]
    s = scale
    W, H = (w + d) * s + 4, (w + d) * s // 2 + h * s + 4
    img = np.zeros((H, W, 3), np.uint8); img[:] = (150, 178, 205)
    c = pal[V[x, y, z]] * (0.93 + 0.12 * ((x * 7 + y * 13 + z * 5) % 5) / 4)[:, None]
    sx = (x - z + d) * s
    sy = (w + d) * s // 2 + h * s - ((w - x) + (d - z)) * s // 2 - y * s
    top, right, left = [np.clip(c * k, 0, 255).astype(np.uint8) for k in (1.08, 0.86, 0.66)]
    px = []
    for dy in range(-(s // 2), s + s // 2 + 1):
        for dx in range(-s, s):
            e = abs(dx + 0.5) / s
            if abs(dy) <= s / 2 * (1 - e) + 0.01: px.append((dx, dy, 0))
            elif 0 < dy <= s + s / 2 * (1 - e): px.append((dx, dy, 1 if dx >= 0 else 2))
    for part in range(0, len(sx), 400000):  # nearest cubes last, so they win
        q = slice(part, part + 400000)
        a = np.stack([sy[q] + dy for _, dy, _ in px], 1)
        b = np.stack([sx[q] + dx for dx, _, _ in px], 1)
        k = np.stack([(top, right, left)[f][q] for _, _, f in px], 1)
        ok = (a >= 0) & (a < H) & (b >= 0) & (b < W)
        img[a[ok], b[ok]] = k[ok]
    Image.fromarray(img).save(path)
