"""Small buildings where people are served: Meridian offices, salons and restaurants. Every one is drawn by hand in earth/ or worlds/; this
file only holds what all of them need: where they stand (_houses.json, found by game/tools/house_sites.gd), the places of people and
things in them, and turning a finished house so that its door looks at the town.

    h = House("earth_salon_example", "Example", 30, 18, 26, text="One line.")
    a = h.a                       # a Piece as everywhere else; draw as if the visitors come from the south
    h.keeper("barber", 6, 5, "s") # who works here, and where they stand
    h.done()

F is the first free layer above the ground. What spots mean: game/tools/folk/houses.py."""
import json, os
from kit import *

SITES = json.load(open(os.path.join(HERE, "_houses.json")))
SIDE = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}
BACK = {"n": "s", "s": "n", "w": "e", "e": "w"}
M = ("#...#", "##.##", "#.#.#", "#...#", "#...#")
G, F = 3, 4


class House:
    def __init__(self, id, name, W, H, D, text, r=None, base="stone", kind="settlement", pad=None, seed=0):
        s = self.s = SITES[id]
        self.p = Place(id, name, s["world"], x=s["x"], z=s["z"], r=r or int(s["r"]), kind=kind, text=text, fill=None)
        a = self.a = self.p.piece("house", W, H, D, sit="ground", y=-G, base=base); a.either = True
        self.W, self.D, self.c, self.m = W, D, W // 2, D // 2
        self.what = id.split("_")[1]; self.spots = []; self.more = {}; self.r = rng("house", id, seed)
        self.p.pad(pad or min(23, max(W, D) / 2 + 1), 13)

    # ---- people and what they use; x and z are blocks, look is where somebody faces
    def spot(self, kind, x, z, look="s", y=F, **more): self.spots.append([kind, x, y, z, look, more])
    def keeper(self, job, x, z, look="s", y=F): self.spot("keep", x, z, look, y, job=job)
    def home(self, *at): [self.spot("home", x, z) for x, z in at]
    def look(self, kind, *at): [self.spot(kind, x, z, l) for x, z, l in at]

    def desk(self, x, z, look="s", y=F):
        """The middle of the counter of an office. The clerk stands behind it, three blocks in front of it stay free."""
        u, w = SIDE[look]
        self.more["desk"] = [x, y, z, look]; self.keeper("clerk", x - u, z - w, look, y)

    def chair(self, x, z, name, back="n", y=F, guest=False):
        """Something to sit on. guest: only for the people who live here, else for players too."""
        self.a.put(x, y, z, name, back); self.spot("guest" if guest else "seat", x, z, BACK[back], y)

    def table(self, x, z, wood="oak", sides="we", y=F, top=None, guest=False, chair=None, table=None):
        """A table with chairs. Here a waiter brings what was ordered."""
        a = self.a
        a.put(x, y, z, table or wood + "_table")
        if top: a.put(x, y + 1, z, top)
        for q in sides:
            u, w = SIDE[q]; a.put(x + u, y, z + w, chair or wood + "_chair", q); self.spot("guest" if guest else "diner", x + u, z + w, BACK[q], y, table=[x, y, z])

    def barber(self, x, z, back="n", y=F):
        """A barber's chair that looks away from its mirror, the barber beside it."""
        self.a.put(x, y, z, "barber_chair", back); self.spot("chair", x, z, BACK[back], y)

    # ---- things many of them have, each in its own colours
    def deck(self, x, z, r=10, floor="pad_deck", rim="pad_edge", light="pad_lamp", shape="round", line=None):
        """Level ground for the ship an office lends out, open to the sky."""
        a, sq = self.a, {"round": 2, "square": 40, "soft": 4}[shape]
        a.cyl(x, 1, z, r + 0.4, G, floor, squash=sq); a.cyl(x, F, z, r + 0.4, min(a.h - 1, F + 12), "air", squash=sq); a.cyl(x, G, z, r + 0.4, G, rim, inner=r - 0.7, squash=sq)
        if line: a.cyl(x, G, z, 5.4, G, line, inner=4.4, squash=sq)
        for k in range(8):
            t = k * math.pi / 4; u, w = round(x + math.cos(t) * r * (1 if k % 2 == 0 or shape == "round" else 1.3)), round(z + math.sin(t) * r * (1 if k % 2 == 0 or shape == "round" else 1.3))
            if 0 <= u < a.w and 0 <= w < a.d and a.v[u, G, w] > 1: a.box(u, G, w, u, G, w, light)
        self.more["park"] = [x, F, z]

    def sign(self, x, y, z, face="s", ink="amber_lamp", back="navy_panel", rim=None, big=1):
        """The M of Meridian on a board that looks s, n, e or w. x, y, z: its lower left corner as one reads it."""
        u, w = {"s": (1, 0), "n": (-1, 0), "e": (0, -1), "w": (0, 1)}[face]; a = self.a; k = 1 if rim else 0
        n = 5 * big
        if back: a.box(x - u * k, y - k, z - w * k, x + u * (n - 1 + k), y + n - 1 + k, z + w * (n - 1 + k), rim or back); a.box(x, y, z, x + u * (n - 1), y + n - 1, z + w * (n - 1), back)
        for j, row in enumerate(M):
            for i, q in enumerate(row):
                if q == "#": a.box(x + u * i * big, y + n - 1 - j * big, z + w * i * big, x + u * (i * big + big - 1), y + n - j * big - big, z + w * (i * big + big - 1), ink)

    def path(self, x0, z0, x1, z1, name):
        """A walk on the ground, with the air above it free."""
        self.a.box(x0, G, z0, x1, G, z1, name); v = self.a.v[min(x0, x1):max(x0, x1) + 1, F:F + 4, min(z0, z1):max(z0, z1) + 1]; v[v == 0] = 1

    def ground(self, name, r=None, seed=0, soft=0.3, plants=(), share=0.04): return self.a.turf(G, r or min(self.W, self.D) / 2 + 1, name, seed=seed, soft=soft, plants=plants, share=share)
    def door(self, x, z, wood, side="n", flip=False, y=F): self.a.box(x, y, z, x, y + 1, z, "air"); self.a.put(x, y, z, wood + "_door", side, on=True, flip=flip)

    # ---- the end
    def done(self):
        a, t = self.a, int(self.s["turn"])
        for q in self.p.pieces:
            q.v = np.ascontiguousarray(np.rot90(q.v, -t, (0, 2)))
        if t:
            names = [self._way(n, t) for n in self.p.pal]; new = []
            for n in names:
                if n not in new: new.append(n)
            to = np.array([new.index(n) for n in names] + [0] * (256 - len(names)), np.uint8)
            self.p.pal[:] = new
            for q in self.p.pieces: q.v = to[q.v]
        W = a.w
        a.w, a.h, a.d = a.v.shape; a.dx, a.dz, a.ax, a.az = -(a.w // 2), -(a.d // 2), a.w // 2, a.d // 2; a.X, a.Y, a.Z = np.ogrid[:a.w, :a.h, :a.d]
        size = [W, self.D]
        def at(x, z):
            w, d = size
            for _ in range(t): x, z, w, d = z, w - 1 - x, d, w
            return x, z
        side = lambda k: "nwse"[("nwse".index(k) + t) % 4]
        out = []
        for kind, x, y, z, look, more in self.spots:
            x, z = at(x, z)
            if "table" in more: u, w = at(more["table"][0], more["table"][2]); more = {**more, "table": [u, more["table"][1], w]}
            out.append([kind, x, y, z, side(look), more])
        rec = {"what": self.what, "spots": out}
        if "by" in self.s: rec["by"] = self.s["by"]
        yaw = {"s": 0.0, "e": 1.5708, "n": 3.1416, "w": -1.5708} # as the counters of offices: 0 looks south
        if "desk" in self.more: x, y, z, look = self.more["desk"]; u, w = at(x, z); rec["desk"] = [u, y, w, yaw[side(look)]]
        if "park" in self.more: x, y, z = self.more["park"]; u, w = at(x, z); rec["park"] = [u, y, w]
        self.p.more["house"] = rec
        return self

    @staticmethod
    def _way(n, t):
        q = n.split("~"); b = furniture().get(q[0])
        if not b or b.get("turns", 1) < 2: return n
        k = int(q.pop()) if len(q) > 1 and q[-1].isdigit() else 0
        k = (k + t) % 4
        return "~".join(q) + ("~%d" % k if k else "")

def pole(a, x, y, z, h, r=0.4):
    """A barber's pole large enough to be seen from the street: red, white and blue winding up."""
    for k in range(h):
        for u in range(int(x - r - 1), int(x + r) + 2):
            for w in range(int(z - r - 1), int(z + r) + 2):
                if math.hypot(u - x, w - z) <= r + 0.3: a.box(u, y + k, w, u, y + k, w, ("red_concrete", "white_concrete", "blue_concrete", "white_concrete")[int((k + math.atan2(w - z, u - x) / math.pi * 2 + 4) % 4)])
