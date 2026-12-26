"""City parts: buildings that have stood empty for a very long time, streets, wrecks, bridges.
Every building is worked out from its own seed: plan, height, front, setbacks, roof, damage and what grows on it."""
from kit import *

FH = 4  # one storey


class Building:
    """Draws into its own box, which is then set into the city. w, d: footprint. floors: storeys above the ground floor."""

    def __init__(self, place, w, d, floors, style, seed, open_floors=2, ruin=0.4, lit=0.0, crown=None, steps=None):
        self.r = rng("b", place.id, seed)
        self.w, self.d, self.style, self.lit, self.seed = w, d, style, lit, seed
        self.gf = 6 if style != "brick" else 5
        self.top = self.gf + floors * FH
        self.a = a = Piece(place, "b", w + 4, self.top + 26, d + 4, None, "ground", 0, None, None)
        self.p = place
        self.x0, self.z0 = 2, 2
        self.x1, self.z1 = w + 1, d + 1
        getattr(self, style)(floors, open_floors, crown, steps)
        self.damage(ruin)

    # ---- fronts. Each returns a grid of blocks for one storey band, by distance along the wall and height
    def shell(self, x0, y0, z0, x1, y1, z1, front, slab="old_concrete", hollow=0, core=True):
        """A block of storeys. front(u, v, n) -> block name array for a wall n wide. hollow: storeys left open inside, from below."""
        a = self.a
        if x1 - x0 < 3 or z1 - z0 < 3 or y1 < y0: return
        a.box(x0, y0, z0, x1, y1, z1, "dark_concrete")
        for f in range(hollow):
            b, t = y0 + (f and self.gf + (f - 1) * FH), y0 + self.gf + f * FH - 1
            if t > y1: break
            a.box(x0 + 1, b, z0 + 1, x1 - 1, t - 1, z1 - 1, "air")
            a.box(x0 + 1, t, z0 + 1, x1 - 1, t, z1 - 1, slab)
            if core and x1 - x0 > 9 and z1 - z0 > 9: self.stairs((x0 + x1) // 2 - 2, b, (z0 + z1) // 2 - 2, t - b + 1)
            for x in range(x0 + 5, x1 - 3, 6):
                for z in range(z0 + 5, z1 - 3, 6):
                    if a.v[x, b, z] == 1: a.box(x, b, z, x, t - 1, z, slab)
        v = np.arange(y0, y1 + 1) - y0
        for axis, n, at in ((0, x1 - x0 + 1, (z0, z1)), (2, z1 - z0 + 1, (x0, x1))):
            g = front(np.arange(n)[:, None], v[None, :], n)
            for c in at:
                if axis == 0: a.v[x0:x1 + 1, y0:y1 + 1, c] = g
                else: a.v[c, y0:y1 + 1, z0:z1 + 1] = g.T

    def stairs(self, x, y, z, h):
        """Winding stairs in a five by five well, open to the storey above."""
        a = self.a
        ring = [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (4, 1), (4, 2), (4, 3), (4, 4), (3, 4), (2, 4), (1, 4), (0, 4), (0, 3), (0, 2), (0, 1)]
        a.box(x, y + h - 1, z, x + 4, y + h - 1, z + 4, "air")
        a.box(x + 2, y, z + 2, x + 2, y + h - 1, z + 2, "old_concrete")
        for k in range(h): 
            for j in range(3): 
                q = ring[(k * 2 + j) % 16]
                a.box(x + q[0], y + k, z + q[1], x + q[0], y + k, z + q[1], "old_concrete")

    def names(self, *n): return [self.p.num(k) for k in n]

    def glassy(self, wall, pane, lit, pier=3, wide=2, sill=1, high=2, band=None, dead=0.16):
        """Regular windows: wide panes between piers, one row per storey, some dark, some out, a few still lit."""
        W_, P_, L_, B_ = self.names(wall, pane, lit, band or wall)
        r = self.r

        def f(u, v, n):
            m = pier - 0
            step = m + wide - 2
            off = ((n - 1) % step) // 2
            col = (u - off) % step
            fl, y = (v // FH), v % FH
            win = (col >= step - wide) & (y >= sill) & (y < sill + high) & (u > 0) & (u < n - 1) & (u - off < ((n - 1) // step) * step)
            g = np.where(y == FH - 1, B_, W_) * np.ones_like(u)
            key = (u - off) // step * 131 + fl
            dice = rng("pane", self.seed, int(r.integers(1 << 30))).random(4096)[key % 4096]
            g = np.where(win, np.where(dice < self.lit, L_, np.where(dice > 1 - dead, 1, P_)), g)
            return g.astype(np.uint8)
        return f

    def ground_floor(self, x0, z0, x1, z1, wall, glass="office_window", door=True):
        """Tall shop windows and a doorway on each street side."""
        a = self.a
        for c, axis in ((z0, 0), (z1, 0), (x0, 2), (x1, 2)):
            lo, hi = (x0, x1) if axis == 0 else (z0, z1)
            for u in range(lo + 1, hi):
                k = (u - lo) % 5
                m = wall if k == 0 or u == hi - 1 else ("air" if self.r.random() < 0.5 else glass)
                for y in range(0, self.gf - 2):
                    q = (u, y, c) if axis == 0 else (c, y, u)
                    a.v[q] = self.p.num(m if y else (wall if m != "air" else "air"))
            mid = (lo + hi) // 2
            if door:
                q = (mid - 1, 0, c, mid + 1, 3, c) if axis == 0 else (c, 0, mid - 1, c, 3, mid + 1)
                a.box(*q, "air")

    # ---- kinds
    def tiers(self, steps, floors):
        """Setbacks: list of (share of the height, blocks taken off each side)."""
        out, y = [], 0
        for k, (s, inset) in enumerate(steps): out.append((y, int(round(floors * s)), inset)); y = int(round(floors * s))
        return out

    def deco(self, floors, hollow, crown, steps, wall="old_concrete", pane="office_window", lit="office_window_lit", trim="dark_concrete"):
        r = self.r
        steps = steps or [(0.45 + r.random() * 0.15, 0), (0.72 + r.random() * 0.1, 2 + int(r.integers(0, 2))), (1.0, 5 + int(r.integers(0, 2)))]
        front = self.glassy(wall, pane, lit, pier=3, wide=1 + int(r.integers(1, 3)), sill=0, high=3, band=trim)
        for k, (f0, f1, i) in enumerate(self.tiers(steps, floors)):
            y0, y1 = (self.gf + f0 * FH if f0 else 0), self.gf + f1 * FH - 1
            b = (self.x0 + i, y0, self.z0 + i, self.x1 - i, y1, self.z1 - i)
            if b[3] - b[0] < 4 or b[5] - b[2] < 4: break
            self.shell(*b, front, hollow=hollow if k == 0 else 0)
            self.a.walls(b[0], y1 + 1, b[2], b[3], y1 + 1, b[5], wall)
            self.last = b
        self.ground_floor(self.x0, self.z0, self.x1, self.z1, wall)
        x0, _, z0, x1, y, z1 = self.last
        cx, cz = (x0 + x1) // 2, (z0 + z1) // 2
        if crown == "spire":
            for k in range(3): self.a.box(x0 + 2 + k * 2, y + 1 + k * 3, z0 + 2 + k * 2, x1 - 2 - k * 2, y + 3 + k * 3, z1 - 2 - k * 2, wall)
            self.a.box(cx, y + 8, cz, cx + 1, y + 15, cz + 1, "old_steel"); self.a.box(cx, y + 15, cz, cx, y + 24, cz, "girder_steel")
        elif crown == "scales":  # shrinking shells of steel with triangular lights
            for k in range(6): self.a.box(x0 + k, y + 1 + k * 3, z0 + k, x1 - k, y + 3 + k * 3, z1 - k, "white_steel" if k % 2 else "old_steel")
            self.a.box(cx, y + 18, cz, cx, y + 25, cz, "white_steel")
        elif crown == "copper": self.a.hip(x0, y + 1, z0, x1, z1, "green_copper", 0, 2)
        elif r.random() < 0.6: self.water_tower(cx - 2, y + 1, cz - 2)

    def stone(self, floors, hollow, crown, steps):
        self.deco(floors, hollow, crown, steps, wall=["gothic_stone", "worn_limestone", "temple_stone"][int(self.r.integers(0, 3))], trim="old_concrete")

    def brickdeco(self, floors, hollow, crown, steps):
        self.deco(floors, hollow, crown, steps, wall="red_brick_old", trim="worn_travertine")

    def glass(self, floors, hollow, crown, steps):
        """Curtain wall: panes everywhere, a steel line every storey and every few blocks."""
        S, P_, L_ = self.names("old_steel", "tower_glass", "tower_glass_lit")
        every = int(self.r.integers(4, 8))
        r = self.r

        def f(u, v, n):
            dice = rng("gl", self.seed, n).random(4096)[(u // 2 * 57 + v // FH * 131) % 4096]
            g = np.where((u % every == 0) | (u == n - 1) | (v % (FH * 2) == FH * 2 - 1), S, np.where(dice < self.lit, L_, np.where(dice > 0.88, 1, P_)))
            return g.astype(np.uint8)
        self.shell(self.x0, 0, self.z0, self.x1, self.top - 1, self.z1, f, "dark_concrete", hollow)
        self.ground_floor(self.x0, self.z0, self.x1, self.z1, "old_steel", "tower_glass")
        self.a.walls(self.x0, self.top, self.z0, self.x1, self.top + 1, self.z1, "old_steel")
        self.a.box(self.x0 + 4, self.top, self.z0 + 4, self.x0 + 8, self.top + 3, self.z0 + 9, "old_concrete")
        if r.random() < 0.5: self.a.box(self.x1 - 4, self.top, self.z1 - 4, self.x1 - 4, self.top + 12, self.z1 - 4, "girder_steel")
        self.last = (self.x0, 0, self.z0, self.x1, self.top, self.z1)

    def slab(self, floors, hollow, crown, steps):
        """Post-war block: bands of concrete and long rows of windows."""
        C, P_, L_ = self.names("old_concrete" if self.r.random() < 0.6 else "dark_concrete", "office_window", "office_window_lit")

        def f(u, v, n):
            y = v % FH
            dice = rng("sl", self.seed, n).random(4096)[(u // 3 * 57 + v // FH * 131) % 4096]
            g = np.where((y < 2) | (u % 7 == 0) | (u == n - 1), C, np.where(dice < self.lit, L_, np.where(dice > 0.84, 1, P_)))
            return g.astype(np.uint8)
        self.shell(self.x0, 0, self.z0, self.x1, self.top - 1, self.z1, f, "old_concrete", hollow)
        self.ground_floor(self.x0, self.z0, self.x1, self.z1, "old_concrete")
        self.a.walls(self.x0, self.top, self.z0, self.x1, self.top, self.z1, "old_concrete")
        self.a.box(self.x0 + 3, self.top, self.z0 + 3, self.x0 + 7, self.top + 3, self.z0 + 7, "dark_concrete")
        self.last = (self.x0, 0, self.z0, self.x1, self.top, self.z1)

    def brick(self, floors, hollow, crown, steps):
        """Tenement: brick front, cornice, iron fire stairs, a water tank on the roof."""
        wall = ["red_brick_old", "red_brick_old", "brick_block", "plaster_ochre", "worn_travertine"][int(self.r.integers(0, 5))]
        f = self.glassy(wall, "cottage_window", "cottage_window_lit", pier=3, wide=1 + int(self.r.random() < 0.3), sill=1, high=2, dead=0.3)
        self.gf = 5
        self.shell(self.x0, 0, self.z0, self.x1, self.top - 1, self.z1, f, "oak_planks", hollow)
        self.ground_floor(self.x0, self.z0, self.x1, self.z1, wall, "cottage_window")
        for q in ((self.x0 - 1, self.top - 1, self.z0 - 1, self.x1 + 1, self.top - 1, self.z0 - 1), (self.x0 - 1, self.top - 1, self.z1 + 1, self.x1 + 1, self.top - 1, self.z1 + 1)): self.a.box(*q, "worn_travertine")
        self.a.walls(self.x0, self.top, self.z0, self.x1, self.top, self.z1, wall)
        c = self.x0 + 3 + int(self.r.integers(0, max(1, self.w - 9)))
        for k in range(floors):
            y = self.gf + k * FH
            self.a.box(c, y, self.z1 + 1, c + 4, y, self.z1 + 1, "girder_steel")
            for s in range(3): self.a.box(c + 1 + s, y + 1 + s, self.z1 + 1, c + 1 + s, y + 1 + s, self.z1 + 1, "girder_steel")
        if self.r.random() < 0.55: self.water_tower(self.x0 + 3, self.top, self.z0 + 3)
        self.last = (self.x0, 0, self.z0, self.x1, self.top, self.z1)

    def paris(self, floors, hollow, crown, steps):
        """Cream stone, iron balconies, slate mansard roof with chimneys."""
        f = self.glassy("gothic_stone", "cottage_window", "cottage_window_lit", pier=3, wide=1 + int(self.r.random() < 0.25), sill=0, high=3, band="worn_limestone", dead=0.24)
        self.gf = 5
        self.top = 5 + floors * FH
        self.shell(self.x0, 0, self.z0, self.x1, self.top - 1, self.z1, f, "oak_planks", hollow)
        self.ground_floor(self.x0, self.z0, self.x1, self.z1, "gothic_stone", "cottage_window")
        for y in (5 + FH - 1, self.top - FH - 1): self.a.walls(self.x0 - 1, y, self.z0 - 1, self.x1 + 1, y, self.z1 + 1, "old_steel")
        for k, i in enumerate((0, 0, 1, 1, 2, 4)):
            self.a.walls(self.x0 + i, self.top + k, self.z0 + i, self.x1 - i, self.top + k, self.z1 - i, "roof_slate", 2)
        self.a.box(self.x0 + 4, self.top + 5, self.z0 + 4, self.x1 - 4, self.top + 5, self.z1 - 4, "roof_slate")
        for u in range(self.x0 + 2, self.x1 - 2, 4):
            for c in (self.z0, self.z1): self.a.box(u, self.top + 1, c, u + 1, self.top + 2, c, "cottage_window")
        for k in range(2): x = self.x0 + 5 + int(self.r.integers(0, max(1, self.w - 10))); self.a.box(x, self.top + 4, self.z0 + 5, x + 2, self.top + 8, self.z0 + 5, "red_brick_old")
        self.last = (self.x0, 0, self.z0, self.x1, self.top + 5, self.z1)

    def water_tower(self, x, y, z):
        a = self.a
        for q in ((x, z), (x + 3, z), (x, z + 3), (x + 3, z + 3)): a.box(q[0], y, q[1], q[0], y + 3, q[1], "dark_beam")
        a.cyl(x + 1.5, y + 4, z + 1.5, 2.4, y + 7, "driftwood")
        a.box(x, y + 8, z, x + 3, y + 8, z + 3, "roof_slate"); a.box(x + 1, y + 9, z + 1, x + 2, y + 9, z + 2, "roof_slate")

    # ---- time
    def damage(self, ruin):
        a, r = self.a, self.r
        if ruin <= 0: return
        w, h, d = a.v.shape
        top = np.nonzero((a.v > 1).any(axis=(0, 2)))[0].max()
        X, Z = np.arange(w)[:, None] / w - 0.5, np.arange(d)[None, :] / d - 0.5
        if r.random() < ruin * 1.1:  # a slice off the top
            t = r.random() * 6.283
            lim = top * (1 - ruin * r.random() * 0.45) - (X * math.cos(t) + Z * math.sin(t) + 0.5) * top * ruin * 0.55
            a.crumble(np.maximum(lim, 7), 5, 6, (self.seed, 1), keep=())
            self.show(np.maximum(lim, 7), (0, 0, w, d))
        for k in range(int(r.random() * ruin * 5)):  # bites out of the corners and walls, floors show inside
            cx, cz = [(0, 0), (w, 0), (0, d), (w, d), (w // 2, 0), (0, d // 2)][int(r.integers(0, 6))]
            cy, q = r.random() * top * 0.9 + 4, 3 + r.random() * 0.36 * min(w, d)
            m = ((a.X - cx) / q) ** 2 + ((a.Y - cy) / (q * 1.3)) ** 2 + ((a.Z - cz) / q) ** 2 + (noise3(w, h, d, 5, (self.seed, k)) - 0.5) < 1
            solid = m & (a.v > 1)
            a.v[solid] = 1
            fl = ((np.arange(h) - self.gf) % FH == FH - 1)[None, :, None]
            inner = np.zeros_like(m); inner[4:-4, :, 4:-4] = True
            a.v[solid & fl & inner & (noise3(w, h, d, 3, (self.seed, k, 2)) > 0.36)] = self.p.num("old_concrete")
        a.settle()
        for n, m in (("old_concrete", "mossy_concrete"), ("dark_concrete", "mossy_concrete"), ("red_brick_old", "mossy_brick_old"), ("gothic_stone", "mossy_ashlar")):
            if n in self.p.pal and (a.v == self.p.num(n)).any(): a.swap(n, m, 0.10 + ruin * 0.12, 8, self.seed, rough=0.08)
        a.vines(0.035 + ruin * 0.04, self.seed, 10)
        a.grow(0.08 + ruin * 0.14, self.seed, min_y=3, fill=1.0)
        if ruin > 0.3 and r.random() < 0.5:
            x, z = int(r.integers(5, max(6, w - 5))), int(r.integers(5, max(6, d - 5)))
            col = np.nonzero(a.v[x, :, z] > 1)[0]
            if len(col) and col.max() + 10 < h: a.tree(x, col.max() + 1, z, 0.7 + r.random() * 0.4, seed=self.seed)

    def show(self, lim, box):
        """Hollows out the top storeys under a break, so floors and columns are visible."""
        a = self.a
        w, h, d = a.v.shape
        x0, _, z0, x1, _, z1 = self.last
        y = np.arange(h)[None, :, None]
        near = (y > lim[:, None, :] - 9) & (y > self.gf + 1)
        ins = np.zeros((w, h, d), bool); ins[x0 + 1:x1, :, z0 + 1:z1] = True
        fl = ((np.arange(h) - self.gf) % FH == FH - 1)[None, :, None]
        post = ((np.arange(w) % 5 == 2)[:, None, None] & (np.arange(d) % 5 == 2)[None, None, :])
        a.v[near & ins & ~fl & ~post & (a.v == self.p.num("dark_concrete"))] = 1

    def set(self, city, x, y, z, turn=0):
        """Puts it into the city with its north-west corner at x, z and the street level at y."""
        city.paste(self.a, x - 2, y, z - 2, turn)


def street_things(a, y, mask_road, mask_walk, seed, cars=40, lamps=30, trees=40):
    """Wrecks, lamp posts and young trees that broke through. The masks say where."""
    r = rng("st", a.p.id, seed)
    xs, zs = np.nonzero(mask_road)
    for k in range(cars):
        i = int(r.integers(0, len(xs)))
        x, z = xs[i], zs[i]
        along = "x" if mask_road[max(0, x - 8):x + 9, z].mean() > mask_road[x, max(0, z - 8):z + 9].mean() else "z"
        if (a.v[max(0, x - 1):x + 6, y + 1, max(0, z - 1):z + 6] > 1).any() or not mask_road[min(a.w - 1, x + 4), min(a.d - 1, z + 4)]: continue
        a.car(x, y + 1, z, along, ["container_blue", "container_yellow", "container_yellow", "rusty_steel", "rusty_steel", "white_steel", "container_red"][int(r.integers(0, 7))], seed + k)
    xs, zs = np.nonzero(mask_walk)
    for k in range(lamps + trees):
        i = int(r.integers(0, len(xs)))
        x, z = xs[i], zs[i]
        if (a.v[max(0, x - 1):x + 2, y + 1:y + 6, max(0, z - 1):z + 2] > 1).any(): continue
        if k < lamps:
            a.box(x, y + 1, z, x, y + 6, z, "old_steel"); a.box(x, y + 7, z, min(a.w - 1, x + 1), y + 7, z, "old_steel")
        else:
            a.box(x, y, z, x, y, z, "dirt"); a.tree(x, y + 1, z, 0.6 + r.random() * 0.75, seed=seed + k)


class Ground:
    """The ground a city stands on: an uneven edge, streets, squares, pavements, and a map of what is already built on."""

    def __init__(self, p, a, S, seed, edge=16, rough=50, corner=26):
        W, D = a.w, a.d
        self.p, self.a, self.S, self.W, self.D, self.r = p, a, S, W, D, rng("ground", p.id, seed)
        self.X, self.Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
        self.rim = np.minimum(np.minimum(self.X, W - 1 - self.X), np.minimum(self.Z, D - 1 - self.Z))
        self.edge = self.rim + (noise2(W, D, 40, (seed, 1)) - 0.5) * rough + (noise2(W, D, 8, (seed, 2)) - 0.5) * 10
        self.town = (self.edge > edge) & (np.minimum(self.X, W - 1 - self.X) + np.minimum(self.Z, D - 1 - self.Z) > corner)
        for y in range(0, S + 1): a.v[:, y][self.town] = p.num("stone" if y < S - 1 else "dirt")
        for y in range(S + 1, S + 14): a.v[:, y][self.town] = 1
        self.taken = ~self.town
        self.road = np.zeros((W, D), bool); self.walk = np.zeros((W, D), bool)
        self.lay(self.town, "grass_block")

    def lay(self, mask, name, y=None): self.a.v[:, self.S if y is None else y][mask & self.town] = self.p.num(name)

    def streets(self, mask, block, side=3, pave="pavement"):
        """Streets where the mask says, with a pavement of this width beside them."""
        self.road |= mask & self.town
        w = np.zeros_like(self.road)
        for u in range(-side, side + 1):
            for v in range(-side, side + 1): w |= np.roll(np.roll(self.road, u, 0), v, 1)
        self.walk = w & self.town & ~self.road
        self.lay(self.walk, pave); self.lay(self.road, block)
        self.taken |= self.road | self.walk

    def relief(self, hills, xs, zs, half=6, soft=26):
        """Raises hills under the city. xs, zs: the middles of the streets, which stay level across and take the slope along them. hills(x, z) -> height."""
        def snap(q, roads):
            px, py = [-20.0], [-20.0]
            for c in roads: px += [c - half, c + half]; py += [c, c + 0.01]
            return np.interp(q, px + [q.max() + 60], py + [q.max() + 60])
        up = np.clip((self.rim - 8) / soft, 0, 1)
        self.H = H = np.where(self.town, np.round(hills(snap(self.X, xs), snap(self.Z, zs)) * up), 0).astype(int) + self.S
        for y in range(self.S, H.max() + 1): self.a.v[:, y][self.town & (H > y)] = self.p.num("stone"); self.a.v[:, y][self.town & (H == y)] = self.p.num("grass_block")
        return H

    def top(self, mask, name, up=0):
        """Like lay, on a city with hills."""
        i, k = np.nonzero(mask & self.town); self.a.v[i, self.H[i, k] + up, k] = self.p.num(name)

    def take(self, x, z, w, d, m=1): self.taken[max(0, x - m):x + w + m, max(0, z - m):z + d + m] = True

    def free(self, x, z, w, d): return x > 1 and z > 1 and x + w < self.W - 1 and z + d < self.D - 1 and not self.taken[x:x + w, z:z + d].any()

    def faces(self, x, z, w, d, far=7):
        """The sides of a plot that look onto a street, nearest first."""
        n = {"n": self.road[x:x + w, max(0, z - far):z], "s": self.road[x:x + w, z + d:z + d + far], "w": self.road[max(0, x - far):x, z:z + d], "e": self.road[x + w:x + w + far, z:z + d]}
        return sorted([k for k in n if n[k].any()], key=lambda k: -n[k].mean())

    def lots(self, tries, most, w, d, draw, street=True, gap=1):
        """Looks for free plots of a random size, beside a street, and lets draw(x, z, w, d, face, k) build there."""
        n = 0
        for k in range(tries):
            q, t = int(self.r.integers(*w)), int(self.r.integers(*d))
            x, z = int(self.r.integers(3, self.W - q - 3)), int(self.r.integers(3, self.D - t - 3))
            if not self.free(x, z, q, t): continue
            f = self.faces(x, z, q, t)
            if street and not f: continue
            draw(x, z, q, t, f[0] if f else "s", n); self.take(x, z, q, t, gap); n += 1
            if n >= most: break
        return n


def mounds(*list_):
    """Round hills for Ground.relief, each (x, z, height, radius)."""
    def f(x, z):
        h = 0
        for cx, cz, t, q in list_: h = np.maximum(h, t * (0.5 + 0.5 * np.cos(np.pi * np.clip(np.hypot(x - cx, z - cz) / q, 0, 1))))
        return h
    return f


def front(a, x, z, w, d, face):
    """Lets a house be drawn once and look any way: box(u0, y0, v0, u1, y1, v1, name) with u along the street and v into the plot. Also returns the turn itself."""
    T = {"n": lambda u, v: (x + u, z + v), "s": lambda u, v: (x + w - 1 - u, z + d - 1 - v), "w": lambda u, v: (x + v, z + w - 1 - u), "e": lambda u, v: (x + d - 1 - v, z + u)}[face]
    def box(u0, y0, v0, u1, y1, v1, name): p, q = T(u0, v0), T(u1, v1); a.box(min(p[0], q[0]), y0, min(p[1], q[1]), max(p[0], q[0]), y1, max(p[1], q[1]), name)
    return box, T
