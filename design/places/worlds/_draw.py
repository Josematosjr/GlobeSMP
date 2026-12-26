"""Drawing tools for the built places of Oruna and the moons. Shapes are conditions on coordinates; the shared kit bakes the result.

Coordinates: x east, y up, z south, all from the middle of the place. y = 0 is the ground block, so floors are drawn
at y 0 and walls start at y 1. KEEP leaves the land as it is, AIR digs it away (also under water, so rooms are dry).
Shapes are written as conditions on the coordinates: p.put(abs(p.x) < 5, "red_rock").
"""
import numpy as np

KEEP, AIR = 0, 1
NAMES = ["", "air"]  # block number inside a place -> game block id
_index = {"": KEEP, "air": AIR}


def block(name):
    if name not in _index:
        _index[name] = len(NAMES)
        NAMES.append(name)
    return _index[name]


def _hash(x, y, z, seed):
    h = (x.astype(np.int64) * 73856093) ^ (y.astype(np.int64) * 19349663) ^ (z.astype(np.int64) * 83492791) ^ (seed * 2654435761)
    h &= 0xFFFFFFFF
    for m in (0x7FEB352D, 0x846CA68B):
        h ^= h >> 15
        h = (h * m) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / 16777216.0


def noise(x, y, z, cell, seed):
    """Smooth 0 to 1 noise with patches about `cell` blocks wide."""
    out = 0
    fx, fy, fz = np.floor_divide(x, cell), np.floor_divide(y, cell), np.floor_divide(z, cell)
    tx, ty, tz = (x - fx * cell + .5) / cell, (y - fy * cell + .5) / cell, (z - fz * cell + .5) / cell
    for i in (0, 1):
        for j in (0, 1):
            for k in (0, 1):
                w = (tx if i else 1 - tx) * (ty if j else 1 - ty) * (tz if k else 1 - tz)
                out = out + w * _hash(fx + i, fy + j, fz + k, seed)
    return out


class View:
    """A window into a place with its own middle and its own direction. turn = quarter turns, seen from above."""

    def __init__(self, place, cx, cy, cz, rx, down, up, rz, turn=0):
        self.place, self.turn = place, turn % 4
        self.origin = (cx, cy, cz)
        hx, hz = (rx, rz) if turn % 2 == 0 else (rz, rx)
        P = place
        x0, x1 = max(-P.rx, cx - hx), min(P.rx, cx + hx)
        z0, z1 = max(-P.rz, cz - hz), min(P.rz, cz + hz)
        y0, y1 = max(-P.down, cy - down), min(P.up, cy + up)
        self.cut = (slice(x0 + P.rx, x1 + P.rx + 1), slice(y0 + P.down, y1 + P.down + 1), slice(z0 + P.rz, z1 + P.rz + 1))
        wx, wy, wz = np.ogrid[x0:x1 + 1, y0:y1 + 1, z0:z1 + 1]
        self.wx, self.wy, self.wz = wx, wy, wz
        lx, lz = wx - cx, wz - cz
        self.x, self.z = [(lx, lz), (lz, -lx), (-lx, -lz), (-lz, lx)][self.turn]
        self.y = wy - cy
        self.shape = (max(0, x1 - x0 + 1), max(0, y1 - y0 + 1), max(0, z1 - z0 + 1))

    @property
    def a(self):
        return self.place.a[self.cut]

    def at(self, x, y, z, rx, up, rz, turn=0, down=0):
        """A smaller window, placed in this window's own coordinates."""
        dx, dz = [(x, z), (-z, x), (-x, -z), (z, -x)][self.turn]
        ox, oy, oz = self.origin
        return View(self.place, ox + dx, oy + y, oz + dz, rx, down, up, rz, self.turn + turn)

    def mat(self, m, seed=0):
        """A block name, or a mix {"name": share} in soft patches."""
        if isinstance(m, str):
            return block(m)
        n = noise(self.wx, self.wy, self.wz, 4, 11 + seed) * .62 + _hash(self.wx, self.wy, self.wz, 5 + seed) * .38
        n = np.clip((n - .24) / .52, 0, .999)
        out, lo = np.zeros(self.shape, np.uint16), 0.0
        total = sum(m.values())
        for name, share in m.items():
            hi = lo + share / total
            out[np.broadcast_to((n >= lo - 1e-9) & (n < hi), self.shape)] = block(name)
            lo = hi
        return out

    def put(self, where, m, only=None, seed=0):
        """Fill the blocks where the condition holds. only="empty" keeps what is built, only="built" changes just that."""
        if 0 in self.shape:
            return self
        w = np.broadcast_to(where, self.shape)
        a = self.a
        if only == "empty":
            w = w & (a <= AIR)
        elif only == "built":
            w = w & (a > AIR)
        elif only:
            w = w & np.isin(a, [block(o) for o in ([only] if isinstance(only, str) else only)])
        v = self.mat(m, seed)
        a[w] = v if np.isscalar(v) else v[w]
        return self

    # ---- masks
    def box(self, x0, x1, y0, y1, z0, z1):
        return (self.x >= x0) & (self.x <= x1) & (self.y >= y0) & (self.y <= y1) & (self.z >= z0) & (self.z <= z1)

    def r(self):
        return np.sqrt(self.x ** 2.0 + self.z ** 2.0)

    def rand(self, seed=0):
        return _hash(self.wx, self.wy, self.wz, 1000 + seed)

    def rand2(self, seed=0):
        return _hash(self.wx, self.wy * 0, self.wz, 2000 + seed)

    def noise(self, cell, seed=0):
        return noise(self.wx, self.wy, self.wz, cell, 3000 + seed)

    # ---- common parts
    def shell(self, x0, x1, y0, y1, z0, z1, wall, floor=None, roof=None, inside=True):
        """A hollow room."""
        b = self.box(x0, x1, y0, y1, z0, z1)
        i = self.box(x0 + 1, x1 - 1, y0, y1, z0 + 1, z1 - 1)
        if inside:
            self.put(i, "air")
        self.put(b & ~i, wall)
        if floor:
            self.put(self.box(x0, x1, y0 - 1, y0 - 1, z0, z1), floor)
        if roof:
            self.put(self.box(x0, x1, y1, y1, z0, z1), roof)
        return self

    def one(self, x, y, z, m):
        return self.put(self.box(x, x, y, y, z, z), m)

    def line(self, p, q, m, thick=0.6):
        """A beam or cable between two points."""
        p, q = np.array(p, float), np.array(q, float)
        d = q - p
        t = ((self.x - p[0]) * d[0] + (self.y - p[1]) * d[1] + (self.z - p[2]) * d[2]) / max(1e-6, d @ d)
        t = np.clip(t, 0, 1)
        e = (self.x - p[0] - t * d[0]) ** 2 + (self.y - p[1] - t * d[1]) ** 2 + (self.z - p[2] - t * d[2]) ** 2
        return self.put(e <= thick * thick, m)


class Canvas(View):
    def __init__(self, rx, up, rz, down=10):
        self.rx, self.rz, self.up, self.down = rx, rz, up, down
        self.a_ = np.zeros((2 * rx + 1, up + down + 1, 2 * rz + 1), np.uint16)
        self.place = self
        super().__init__(self, 0, 0, 0, rx, down, up, rz)

    @property
    def a(self):
        return self.a_

    def crumble(self, amount, seed=0, low=2, keep=(), cell=7):
        """Age a ruin: bites taken out from the top down, never leaving bits in the air."""
        n = self.noise(cell, seed) * .75 + self.rand(seed) * .25
        built = (self.a_ > AIR) & (self.y >= low)
        if keep:
            built &= ~np.isin(self.a_, [block(k) for k in keep])
        h = np.clip((self.y - low) / 22.0, 0, 1)
        self.a_[built & (n < amount * (.45 + .8 * h))] = AIR
        return self.settle(low)

    def settle(self, low=2):
        """Drop everything that no longer touches the ground through other blocks."""
        solid = self.a_ > AIR
        hold = np.zeros_like(solid)
        base = low + self.down
        hold[:, :base] = solid[:, :base]
        while True:
            g = hold.copy()
            g[1:] |= hold[:-1]; g[:-1] |= hold[1:]
            g[:, 1:] |= hold[:, :-1]; g[:, :-1] |= hold[:, 1:]
            g[:, :, 1:] |= hold[:, :, :-1]; g[:, :, :-1] |= hold[:, :, 1:]
            g &= solid
            if (g == hold).all():
                break
            hold = g
        self.a_[solid & ~hold] = AIR
        return self

    def rubble(self, m, share, seed=0, near=6):
        """Fallen blocks around the foot of walls."""
        wall = (self.a_[:, self.down + 1:self.down + 4] > AIR).any(axis=1)
        w = wall.copy()
        for _ in range(near):
            g = w.copy()
            g[1:] |= w[:-1]; g[:-1] |= w[1:]; g[:, 1:] |= w[:, :-1]; g[:, :-1] |= w[:, 1:]
            w = g
        ring = (w & ~wall)[:, None, :]
        n = noise(self.wx, self.wy * 0, self.wz, 3, 77 + seed) * .6 + self.rand2(seed) * .4
        self.put(ring & (self.y == 1) & (n > 1 - share), m, only="empty")
        self.put(ring & (self.y == 2) & (n > 1 - share * .55), m, only="empty")
        return self
