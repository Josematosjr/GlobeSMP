"""Shared parts for the places of Aeris: white stone above the clouds, black stone below them. Only parts, never a whole building."""
from kit import *

WHITE, FLOOR, BRICK, PILLAR, WORN, GOLD = "white_marble", "polished_marble", "marble_bricks", "marble_pillar", "worn_marble", "gold_block"
BLACK, SLAB, DARK, IRON, OLD = "basalt_bricks", "polished_basalt", "ash_rock_bricks", "black_iron", "polished_slate"


class Draw:
    """A piece whose middle is 0, 0, with y counted from its floor. Shapes are given as conditions over X, Y and Z."""
    def __init__(self, p, name, w, h, d, down=0, **more):
        more.setdefault("y", 0)
        more["y"] -= down
        self.p, self.q, self.down, self.cx, self.cz = p, p.piece(name, w, h, d, **more), down, w // 2, d // 2
        self.X, self.Y, self.Z = np.ogrid[:w, :h, :d]
        self.X, self.Y, self.Z = self.X - self.cx, self.Y - down, self.Z - self.cz
        self.r = rng("aeris", p.id, name)

    def win(self, x0, y0, z0, x1, y1, z1):
        """The slices of a box, and X, Y, Z inside it."""
        s = tuple(slice(max(0, int(math.floor(a)) + o), max(0, min(n, int(math.ceil(b)) + o + 1))) for a, b, o, n in ((x0, x1, self.cx, self.q.w), (y0, y1, self.down, self.q.h), (z0, z1, self.cz, self.q.d)))
        return s, self.X[s[0]], self.Y[:, s[1]], self.Z[:, :, s[2]]

    def fill(self, box, f, name, only=None):
        """Every block of a box for which f(X, Y, Z) is true. only: "air" for empty spots, "solid" for what is already built."""
        s, X, Y, Z = self.win(*box)
        v = self.q.v[s]
        m = np.broadcast_to(f(X, Y, Z), v.shape)
        if only == "air": m = m & (v < 2)
        if only == "solid": m = m & (v > 1)
        if isinstance(name, dict):  # a mix, in small patches
            ids, w = [self.p.num(n) for n in name], np.cumsum(list(name.values())) / sum(name.values())
            n = noise3(*v.shape, 5, (self.p.id, "mix", box)) + self.r.random(v.shape) * 0.18  # worn in patches, not speckled
            v[m] = np.array(ids, np.uint8)[np.searchsorted(w, np.argsort(np.argsort(n[m])) / float(max(1, m.sum())) * 0.999)]
        else: v[m] = self.p.num(name)

    def box(self, x0, y0, z0, x1, y1, z1, name, only=None):
        if x0 > x1: x0, x1 = x1, x0
        if z0 > z1: z0, z1 = z1, z0
        self.fill((x0, y0, z0, x1, y1, z1), lambda X, Y, Z: (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1) & (Z >= z0) & (Z <= z1), name, only)

    def disc(self, x, y0, z, r, y1, name, inner=0, only=None, sides=0):
        """An upright round or eight-sided body, or a ring of one."""
        def f(X, Y, Z):
            a, b = np.abs(X - x), np.abs(Z - z)
            q = np.maximum(np.maximum(a, b), (a + b) * 0.7071) if sides == 8 else np.sqrt(a * a + b * b)
            return (q <= r + 0.3) & (q > inner - 0.01 if inner else True) & (Y >= y0) & (Y <= y1)
        self.fill((x - r - 1, y0, z - r - 1, x + r + 1, y1, z + r + 1), f, name, only)

    def spire(self, x, y0, z, r, y1, name, sides=8, ease=1.0, only=None):
        """Tapers to a point."""
        def f(X, Y, Z):
            a, b = np.abs(X - x), np.abs(Z - z)
            q = np.maximum(np.maximum(a, b), (a + b) * 0.7071) if sides == 8 else (np.maximum(a, b) if sides == 4 else np.sqrt(a * a + b * b))
            k = np.clip(1 - (Y - y0) / float(y1 - y0), 0, 1) ** ease
            return (q <= r * k + 0.35) & (Y >= y0) & (Y <= y1)
        self.fill((x - r - 1, y0, z - r - 1, x + r + 1, y1, z + r + 1), f, name, only)

    def gate(self, axis, at0, at1, c, y0, half, high, name="air", only=None):
        """A pointed opening through a wall. axis x: people walk along x."""
        def f(X, Y, Z):
            u, w = (X, np.abs(Z - c)) if axis == "x" else (Z, np.abs(X - c))
            top = y0 + high - half * 1.5 * np.clip(w / (half + 0.5), 0, 1) ** 1.7
            return (u >= at0) & (u <= at1) & (w <= half) & (Y >= y0) & (Y <= top)
        b = (at0, y0, c - half, at1, y0 + high, c + half) if axis == "x" else (c - half, y0, at0, c + half, y0 + high, at1)
        self.fill(b, f, name, only)

    def hoop(self, c, r, t, name, face="x", tilt=0.0, gone=None, wide=None, only=None):
        """A great ring that stands upright, its face towards x or z. tilt leans it back, gone(angle) leaves parts out."""
        cx, cy, cz = c
        R = r + t + 2
        def f(X, Y, Z):
            u, w = (Z - cz, X - cx) if face == "x" else (X - cx, Z - cz)
            v = Y - cy
            v, w = v * math.cos(tilt) + w * math.sin(tilt), w * math.cos(tilt) - v * math.sin(tilt)
            q = np.sqrt(u * u + v * v)
            m = (np.abs(q - r) <= t) & (np.abs(w) <= (wide or t))
            if gone: m = m & ~gone(np.arctan2(np.broadcast_to(v, m.shape), np.broadcast_to(u, m.shape)))
            return m
        self.fill((cx - R, cy - R, cz - R, cx + R, cy + R, cz + R), f, name, only)

    def stair(self, x, z, y0, y1, name, pole):
        """A winding stair. finish() builds it once more after settle, which takes steps that only touch at their corners for loose stones."""
        do = lambda: self.q.spiral(x + self.cx, z + self.cz, y0 + self.down, y1 + self.down, name, 1, pole)
        do(); self.stairs = getattr(self, "stairs", []) + [do]

    def finish(self):
        for do in getattr(self, "stairs", []): do()

    def line(self, a, b, name, t=0.6): self.q.line((a[0] + self.cx, a[1] + self.down, a[2] + self.cz), (b[0] + self.cx, b[1] + self.down, b[2] + self.cz), name, t)

    def curve(self, f, name, n=80, t=0.6):
        g = lambda k: (lambda p: (p[0] + self.cx, p[1] + self.down, p[2] + self.cz))(f(k))
        self.q.curve(g, name, n, t)

    def chest(self, x, y, z, table, grade="chest"): self.p.chest(self.q, x + self.cx, y + self.down, z + self.cz, table, grade)

    def column(self, x, z, y0, y1, r=1, broken=False):
        """A round column with foot and head."""
        self.disc(x, y0, z, r + 1, y0, FLOOR)
        self.disc(x, y0 + 1, z, r, y1, PILLAR)
        if not broken: self.disc(x, y1, z, r + 1, y1, GOLD if r > 1 else FLOOR)

    def blossom(self, x, y, z, h=11, r=6.5, log="skyblossom_log", leaves="skyblossom_leaves"):
        """One of the pink trees, leaning, with a crown of several flat clouds."""
        a = self.r.random() * 6.28
        tip = (x + math.cos(a) * h * 0.3, y + h, z + math.sin(a) * h * 0.3)
        self.curve(lambda t: (x + (tip[0] - x) * t * t, y + h * t, z + (tip[2] - z) * t * t), log, 40, 1.0 if h > 13 else 0.6)
        for k in range(6):
            b = a + k * 1.047 + self.r.random() * 0.5
            q = 0 if k == 0 else r * (0.55 + 0.35 * self.r.random())
            c = (tip[0] + math.cos(b) * q, tip[1] + (2 if k == 0 else -1.5 + 3 * self.r.random()), tip[2] + math.sin(b) * q)
            if k: self.line((tip[0], tip[1] - 2, tip[2]), c, log, 0.5)
            R = r * (0.75 if k == 0 else 0.45 + 0.2 * self.r.random())
            self.fill((c[0] - R, c[1] - 2, c[2] - R, c[0] + R, c[1] + R * 0.6, c[2] + R), lambda X, Y, Z: ((X - c[0]) / R) ** 2 + ((Z - c[2]) / R) ** 2 + ((Y - c[1]) / np.where(Y > c[1], R * 0.55, 1.8)) ** 2 <= 1, leaves, "air")

    def petals(self, y, box, share, name="cherry_petals"):
        """Fallen petals on the floor at height y."""
        s, X, Y, Z = self.win(box[0], y, box[1], box[2], y, box[3])
        v = self.q.v
        i, j = s[0], s[2]
        n = noise2(v.shape[0], v.shape[2], 6, (self.p.id, "petals", y))[i, j]
        m = (v[i, y + self.down - 1, j] > 1) & (v[i, y + self.down, j] < 2) & (n > np.quantile(n, 1 - share)) & (self.r.random(n.shape) < 0.6)
        v[i, y + self.down, j][m] = self.p.num(name)
