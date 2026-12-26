"""Ground for villages on hills: shape the land first (hills, roads, level plots, ponds), draw it once with done(), then build on it."""
from town import *
from city import Ground, front


class Land(Ground):
    """hills(X, Z) -> heights above the village's lowest ground. They fade out to nothing at the edge of the piece."""

    def __init__(self, p, a, S, seed, hills=None, edge=12, rough=40, corner=26, soft=26):
        super().__init__(p, a, S, seed, edge, rough, corner)
        t = self.town.copy()                                         # no crumbs of land standing alone beside the edge
        for _ in range(6): t &= sum(np.roll(np.roll(t, u, 0), v, 1).astype(int) for u in (-1, 0, 1) for v in (-1, 0, 1)) >= 5
        a.v.transpose(0, 2, 1)[self.town & ~t] = 0; self.town = t; self.taken = ~t
        self.up = np.clip(np.minimum(self.edge - edge, self.rim - 3) / soft, 0, 1); self.up = self.up * self.up * (3 - 2 * self.up)
        self.F = (hills(self.X, self.Z) if hills else np.zeros((self.W, self.D))) * self.up
        self.paint = []; self.ponds = []; self.plots = []

    def trail(self, pts, half, name, most=0.5, blend=5, calm=9):
        """A road through these points, level across, never steeper than `most` along. Points may carry a height: (x, z, h)."""
        S_, last = [], None
        for p0, p1 in zip(pts, pts[1:]):
            n = max(2, int(np.hypot(p1[0] - p0[0], p1[1] - p0[1]) * 2))
            S_ += [(p0[0] + (p1[0] - p0[0]) * k / n, p0[1] + (p1[1] - p0[1]) * k / n) for k in range(n)]
        S_.append(tuple(pts[-1][:2])); q = np.array(S_); n = len(q); ker = 9
        q = np.stack([np.convolve(np.pad(q[:, i], ker, mode="edge"), np.ones(2 * ker + 1) / (2 * ker + 1), "valid") for i in (0, 1)], 1)       # rounds the corners
        i = np.clip(np.round(q).astype(int), 0, [self.W - 1, self.D - 1]); h = self.F[i[:, 0], i[:, 1]].copy()
        pin = [(int(np.argmin(np.hypot(q[:, 0] - t[0], q[:, 1] - t[1]))), t[2]) for t in pts if len(t) > 2]
        if len(pin) > 1: a_, b_ = pin[0][0], pin[-1][0]; h[a_:b_ + 1] = np.interp(np.arange(a_, b_ + 1), [t[0] for t in pin], [t[1] for t in pin])
        h = np.convolve(np.pad(h, calm, mode="edge"), np.ones(2 * calm + 1) / (2 * calm + 1), "valid")
        for k in range(1, n): h[k] = min(max(h[k], h[k - 1] - most / 2), h[k - 1] + most / 2)
        near, nh = np.full((self.W, self.D), 99.0), np.zeros((self.W, self.D)); R = int(half + blend + 2)
        for k in range(n):
            x, z = i[k]; s = (slice(max(0, x - R), x + R + 1), slice(max(0, z - R), z + R + 1)); d = np.hypot(self.X[s[0]] - q[k, 0], self.Z[:, s[1]] - q[k, 1]); m = d < near[s]; near[s][m] = d[m]; nh[s][m] = h[k]
        t = np.clip((near - half - 0.5) / blend, 0, 1); keep = near < 98
        self.F[keep] = (np.round(nh) * (1 - t) + self.F * t)[keep]
        m = (near <= half) & self.town; self.road |= m; self.taken |= near <= half + 0.8
        if name: self.paint.append((m, name))
        return m

    def plot(self, x, z, w, d, m=1, at=None, y=None, wall=None, name=None):
        """Levels a plot and gives its ground layer. at: take the height of this spot, such as the road in front of the door. wall: what holds the sides."""
        s = (slice(max(0, x - m), x + w + m), slice(max(0, z - m), z + d + m)); free = self.town[s] & ~self.road[s]
        mid = float(np.median(self.F[s])); h = int(round(float(np.clip(self.F[at], mid - 5, mid + 3)) if at else mid)) if y is None else y - self.S
        self.F[s] = np.where(free, h, self.F[s]); self.taken[s] = True; self.plots.append((s, h, wall, name)); return self.S + h

    def pond(self, mask, level, deep=3, bed="mud", banks=0.45):
        """Water whose surface is `level` above the village's lowest ground (-1: a stream in the ground). Parts of the bank stand level with the water, to climb out on."""
        mask = mask & self.town; lip = mask & ~(np.roll(mask, 1, 0) & np.roll(mask, -1, 0) & np.roll(mask, 1, 1) & np.roll(mask, -1, 1)) & (noise2(self.W, self.D, 7, ("lip", len(self.ponds))) < banks)
        self.F = np.where(lip, level, self.F); self.taken |= mask; mask = mask & ~lip; self.F = np.where(mask, level - deep, self.F); self.ponds.append((mask, level, bed)); self.taken |= mask

    def done(self, grass="grass_block", soil="dirt", rock="stone", clear=16):
        a, S, V = self.a, self.S, self.p.num; self.H = H = np.round(self.F).astype(int) + S; T = self.town
        for y in range(0, min(a.h, H.max() + clear + 1)): a.v[:, y][T] = np.where(y < H - 2, V(rock), np.where(y < H, V(soil), np.where(y == H, V(grass), 1)))[T]
        for m, n in self.paint: self.top(m, n)
        for s, h, wall, name in self.plots:
            box = np.zeros_like(T); box[s] = True; box &= T & ~self.road
            if name: self.top(box, name)
            if wall:
                i, k = np.nonzero(box & ~(np.roll(box, 1, 0) & np.roll(box, -1, 0) & np.roll(box, 1, 1) & np.roll(box, -1, 1)))
                for u, v in zip(i, k): lo = H[max(0, u - 1):u + 2, max(0, v - 1):v + 2].min(); a.v[u, min(lo, S + h):S + h, v] = V(wall)
        for m, level, bed in self.ponds:
            for y in range(S + level - 8, S + level + 1): a.v[:, y][m & (H < y)] = V("water")
            self.top(m, bed)
        return H

    def hold(self, name, least=2, rim=None):
        """Stone faces wherever the ground drops by at least this much. rim: what the edge above is made of."""
        H, a, v = self.H, self.a, self.p.num(name)
        low = np.minimum.reduce([np.roll(np.where(self.town, H, 999), s, k) for k in (0, 1) for s in (-1, 1)]); m = self.town & (H - low >= least)
        for u, k in zip(*np.nonzero(m)): a.v[u, low[u, k]:H[u, k], k] = v
        if rim: self.top(m & ~self.road, rim)
        return m

    def y(self, x, z): return int(self.H[int(x), int(z)])

    def scatter(self, n, draw, where=None, seed=0, gap=2, on=None):
        """draw(x, y, z, k) on free ground, y being the first free layer."""
        r = rng("scatter", self.p.id, seed); c = 0; free = self.town & ~self.taken & (self.edge > 3)
        if where is not None: free = free & where
        for k in range(n * 6):
            x, z = int(r.integers(gap + 1, self.W - gap - 1)), int(r.integers(gap + 1, self.D - gap - 1))
            if not free[x - gap:x + gap + 1, z - gap:z + gap + 1].all(): continue
            y = self.y(x, z) + 1
            if self.a.v[x, y, z] > 1 or on and self.a.v[x, y - 1, z] != self.p.num(on): continue
            draw(x, y, z, c); c += 1
            if c >= n: break

    def plants(self, share, names, where=None, seed=0):
        """Small plants on bare grass."""
        r = rng("plants", self.p.id, seed); m = self.town & (r.random((self.W, self.D)) < share); m = m if where is None else m & where; i, k = np.nonzero(m)
        for u, v in zip(i, k):
            y = self.H[u, v]
            if self.a.v[u, y + 1, v] == 1 and self.a.v[u, y, v] == self.p.num("grass_block") or where is not None and self.a.v[u, y + 1, v] == 1 and self.a.v[u, y, v] in (self.p.num("grass_block"), self.p.num("dirt"), self.p.num("coarse_dirt")): self.a.v[u, y + 1, v] = self.p.num(names[int(r.integers(len(names)))])


def ease(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)


def porch(b, w, h, floor, post, roof, deep=3):
    """A roofed porch along a front (see city.front): b draws in its own directions, v negative is outside."""
    b(0, 0, -deep, w - 1, 0, -1, floor); b(0, h, -deep - 1, w - 1, h, -1, roof)
    for u in range(0, w, max(3, (w - 1) // 3)): b(u, 1, -deep, u, h - 1, -deep, post)


def reflector(a, c, aim, R, skin="plaster_white", back="old_steel", deep=0.28, mast="girder_steel", holes=None):
    """A radio dish around c looking along aim: thin bowl, ribs behind it, three legs that carry the receiver."""
    n = np.array(aim, float); n /= np.linalg.norm(n); c = np.array(c, float); s, X, Y, Z = a.near(*c, R + 2); d = (X - c[0], Y - c[1], Z - c[2])
    t = d[0] * n[0] + d[1] * n[1] + d[2] * n[2]; q = np.sqrt(np.maximum(0, d[0] ** 2 + d[1] ** 2 + d[2] ** 2 - t * t)); f = deep * q * q / R
    u = np.cross(n, (0, 1, 0) if abs(n[1]) < 0.9 else (1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(n, u); ang = np.arctan2(d[0] * w[0] + d[1] * w[1] + d[2] * w[2], d[0] * u[0] + d[1] * u[1] + d[2] * u[2])
    bowl = (q <= R) & (np.abs(t - f) < 0.75); rib = (q <= R - 1) & (t < f - 0.6) & (t > f - 2.4) & (np.abs(np.sin(4 * ang)) * q < 0.8)
    if holes is not None: bowl &= ~holes[s]
    a.v[s][rib] = a._i(back); a.v[s][bowl] = a._i(skin)
    top = c + n * R * 0.95
    for k in range(3): g = k * 2 * np.pi / 3 + 0.5; e = c + (u * np.cos(g) + w * np.sin(g)) * R * 0.8 + n * deep * 0.64 * R; a.line(tuple(e), tuple(top), mast, 0.3)
    a.dome(*[int(round(q)) for q in top], 1.6, back, up=False)
