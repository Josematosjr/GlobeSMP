#!/usr/bin/env python3
"""plan.py [folder with dumped land] [town ...]: plans the day of everybody who lives in a town: where they work, eat, sit,
talk and sleep, and every way between. Writes data/folk/<town>.map (JSON, gzip) and data/towns.json.

Run it again whenever a town, its stalls (stalls.py) or living.py changed. Without a folder it lets the game write the land first.
One round is one day of that world. Times are seconds after local midnight, so people work by day and sleep at night, and
scripts/alien_round.gd works out everybody's place from the clock alone. Places: blocks from the middle of the town, heights as they are."""
import gzip, json, math, os, sys, tempfile
from concurrent.futures import ProcessPoolExecutor
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
PLACES = os.path.join(HERE, "../../../design/places")
DATA = os.path.join(HERE, "../../project/data")
sys.path[:0] = [HERE, PLACES]
import land, market, living

YAW = {"n": 0.0, "s": math.pi, "e": -math.pi / 2, "w": math.pi / 2}
DO = {"browse": "browse", "table": "cafe", "bench": "sit", "seat": "sit", "gaze": "gaze", "circle": "chat", "garden": "water", "sweep": "sweep", "play": "play", "dance": "dance", "stack": "stack", "guard": "guard", "home": "home", "counter": "sell", "anvil": "hammer", "strum": "strum"}
STAY = {"browse": (16, 40), "table": (60, 130), "bench": (50, 110), "seat": (50, 110), "gaze": (20, 50), "circle": (45, 100), "garden": (14, 30), "sweep": (12, 24), "play": (14, 34), "dance": (50, 110), "stack": (8, 16), "guard": (22, 50)}
OPEN = {"baker": (0.18, 0.80), "cook": (0.24, 0.88), "tavern": (0.32, 1.03), "outfitter": (0.23, 0.90), "fisher": (0.20, 0.82)} # else 0.24 to 0.84, as parts of the day
SEATS = ("chair", "stool", "bench", "sofa")


SHE = set("Ada Cleo Edda Gita Ines Kaya Mira Noor Rosa Ceru Eloa Iluen Luma Neri Uela Drava Kiva Mezza Sorva Vorra Yezza Drumma Hulda Oda Rugga Thumma Linn Wisp Dunya Emra Raka Sirra Tamar Akka".split())
HE = set("Bram Davi Finn Hugo Jonas Leon Otis Aluin Sael Vael Azzo Ravik Tavik Zavi Bodd Gorr Korrin Mottar Stenn Reed Bashir Kesh Naru Zahn".split())


def gender(name, other):
    """1 for a she. Names that fit everybody leave it to chance."""
    return 1 if name in SHE else 0 if name in HE else other


class Unit: ## a place for one or a few people
    def __init__(self, kind, spots, node):
        self.kind, self.spots, self.node, self.book = kind, spots, node, []
        self.x, self.z = spots[0][0], spots[0][2]


class Town:
    def __init__(self, folder, id, day):
        self.id, self.t, self.day = id, living.TOWNS[id], day
        self.L = L = land.Land(folder, id)
        self.r = np.random.default_rng(int.from_bytes(id.encode()[-6:], "big"))
        self.m = json.load(open(os.path.join(PLACES, "market.json")))[id]
        self.X, self.Z = L.info["x"] - L.ox, L.info["z"] - L.oz # from the middle of the town to the grid
        self.mid = (self.m["middle"][0] - L.ox, self.m["middle"][1], self.m["middle"][2] - L.oz)
        self.units, self.keep, self.people, self.groups, self.late = {}, {}, [], 0, 0
        self.find()

    def add(self, kind, spots, node=None):
        node = [self.L.node(s[0], s[2], s[1], 1.7) for s in spots] if node is None else node
        if min(node) >= 0: self.units.setdefault(kind, []).append(Unit(kind, spots, node))

    def find(self):
        L, r, n = self.L, self.r, self.L.N
        taken = []
        for s in self.m["stalls"]:
            p = market.turned(market.plan(s["shop"], self.t["wood"], s.get("style", 0)), s["turn"])
            x0, z0, y = s["x"] - L.ox + 0.5, s["z"] - L.oz + 0.5, float(s["y"])
            q = {}
            for k, x, z, look in p["spots"]: q.setdefault(k, []).append((x0 + x, y, z0 + z, YAW[look]))
            for k in ("counter", "anvil"):
                if k in q: self.keep[s["shop"]] = Unit(k, q[k][:1], [L.node(q[k][0][0], q[k][0][2], y, 1.2)])
            if s["shop"] == "smith": self.keep["smith"].kind = "anvil"
            b = q.get("browse", []) + q.get("wait", [])
            if b: self.add("browse", b[:1])
            if len(b) > 2: self.add("browse", b[1:3])
            t = q.get("table", [])
            for i in range(0, len(t), 2): self.add("table", t[i:i + 2])
            if "bench" in q: self.add("bench", q["bench"])
            taken += [(x0 + p["w"] / 2, z0 + p["d"] / 2)]
        for q in self.m.get("tables", []): # nobody walks through people who play
            x, y, z = q["x"] - L.ox, q["y"], q["z"] - L.oz
            for c in range(4):
                for a in range(4):
                    if L.idx[z + c, x + a, y] >= 0: L.off[L.idx[z + c, x + a, y]] = True
        L.refresh()
        for i, k in enumerate(L.names): # chairs and benches that were there before
            w = k.split("~")
            if not any(a in w[0] for a in SEATS) or any("part" in a for a in w): continue
            look = "senw"[int(w[-1]) if w[-1].isdigit() else 0]
            for z, x, y in np.argwhere(L.V == i):
                s = (x + 0.5, float(y), z + 0.5, YAW[look])
                if any(abs(u.x - s[0]) < 0.6 and abs(u.z - s[2]) < 0.6 for v in self.units.values() for u in v for q in u.spots) or abs(y - self.mid[1]) > 25: continue
                if any(abs(q[0] - s[0]) < 0.6 and abs(q[2] - s[2]) < 0.6 for v in self.units.values() for u in v for q in u.spots): continue
                self.add("seat", [s])
        far = np.hypot(n[:, 0] - self.mid[0], n[:, 2] - self.mid[2])
        self.far = far
        away = np.full(len(n), 99.0)
        for x, z in taken: away = np.minimum(away, np.maximum(abs(n[:, 0] + 0.5 - x), abs(n[:, 2] + 0.5 - z)))
        ok = L.reach & L.inside & (n[:, 3] < 0.05) & (abs(n[:, 1] - self.mid[1]) < 12)
        under = self.t.get("under", False)
        out = ok & (~L.roofed | under)
        pick = lambda mask, many, gap: self.pick(np.nonzero(mask)[0], many, gap)
        for i in pick(out & (L.C >= 2) & (away > 4.5) & (far < 42), 14, 5): self.ring("circle", i, 0.62 if r.random() < 0.6 else 0.72, 2 if r.random() < 0.6 else 3)
        for i in pick(out & (L.C >= 3) & (away > 5) & (far < 50), 4, 9): self.ring("play", i, 1.25, 3)
        for i in pick(out & (L.C >= 1) & (away > 2.6) & (away < 7) & (far < 34), 16, 5): self.add("sweep", [self.stand(i, r.random() * 6.28)], [i])
        for i in pick(out & (L.C >= 1) & (away > 4) & (far > 14) & (far < 62), 12, 12): self.add("guard", [self.stand(i, math.atan2(self.mid[0] - n[i, 0], self.mid[2] - n[i, 2]))], [i])
        for i in pick(out & (away > 2.8) & (away < 4.2), 6, 6):
            j = np.argmin([abs(n[i, 0] - x) + abs(n[i, 2] - z) for x, z in taken]); x, z = taken[j]
            self.add("stack", [self.stand(i, math.atan2(n[i, 0] - x, n[i, 2] - z))], [i])
        green = np.array([any(a in k for a in ("leaves", "flower", "poppy", "daisy", "tulip", "farmland", "wheat", "carrot", "potato", "fern", "bush")) for k in L.names])
        a, b, c = n[:, 0].astype(int), n[:, 1].astype(int), n[:, 2].astype(int)
        gaze, garden = [], []
        for yaw, dx, dz in ((0.0, 0, -1), (math.pi, 0, 1), (-math.pi / 2, 1, 0), (math.pi / 2, -1, 0)):
            q = lambda s: (np.clip(c + dz * s, 0, L.D - 1), np.clip(a + dx * s, 0, L.W - 1))
            clear = np.ones(len(n), bool)
            for s in (2, 3, 4, 6, 8, 11):
                z, x = q(s)
                for y in (1, 0, -1, -2): clear &= np.isin(L.K[z, x, np.maximum(b + y, 0)], (land.FREE, land.WATER))
            z, x = q(1)
            clear &= L.K[z, x, b + 1] == land.FREE
            gaze += [(i, yaw) for i in np.nonzero(ok & clear & (far < 75) & (away > 3))[0]]
            near = ok & (far < 60) & (away > 3) & (green[L.V[z, x, b]] | green[L.V[z, x, b - 1]]) & (L.idx[z, x, b] < 0) & (L.K[z, x, b + 1] == land.FREE) # leaning over it, not with the head in a tree
            garden += [(i, yaw) for i in np.nonzero(near)[0]]
        for kind, all, many, gap in (("gaze", gaze, 10, 6), ("garden", garden, 10, 5)):
            if not all: continue
            yaws = dict(all)
            for i in self.pick(np.array(sorted(yaws)), many, gap): self.add(kind, [self.stand(i, yaws[i])], [i])
        # home: indoors, off the market, by the wall
        indoor = L.reach & L.inside & L.roofed & (n[:, 3] < 0.05) & (away > 8)
        some = indoor & (L.C <= 1) & (far < 80)
        if some.sum() < 60: some = L.reach & L.inside & (away > 10) & (L.C == 0)
        self.homes = self.pick(np.nonzero(some)[0], 40, 3)
        for k in ("tavern", "cook"): # music and dance in the evening
            if k in self.keep:
                x, z = self.keep[k].x, self.keep[k].z
                e = np.hypot(n[:, 0] - x, n[:, 2] - z)
                c = np.nonzero(out & (L.C >= 1) & (away > 3.4) & (e < 13))[0]
                if len(c) < 4: continue
                s = self.pick(c, 3, 3)
                self.add("strum", [self.stand(s[0], math.atan2(n[s[0], 0] - x, n[s[0], 2] - z) )], [s[0]])
                for i in s[1:]: self.ring("dance", i, 0.7, 2)
                break

    def pick(self, c, many, gap):
        """Some of these places, the ones near the market more often, never two close together."""
        n, out = self.L.N, []
        if len(c) == 0: return out
        for i in c[np.argsort(self.far[c] * (0.35 + self.r.random(len(c))) if hasattr(self, "far") else self.r.random(len(c)))]:
            if all(abs(n[i, 0] - n[j, 0]) + abs(n[i, 2] - n[j, 2]) + 3 * abs(n[i, 1] - n[j, 1]) >= gap for j in out): out.append(int(i))
            if len(out) >= many: break
        return out

    def stand(self, i, yaw):
        n = self.L.N[i]
        return (float(n[0]) + 0.5, float(n[1] + n[3]), float(n[2]) + 0.5, float(yaw))

    def ring(self, kind, i, r, many):
        x, y0, z, _ = self.stand(i, 0)
        a0, s = self.r.random() * 6.28, []
        for k in range(many):
            a = a0 + k * 2 * math.pi / many
            y = self.L.height(x + math.cos(a) * r, z + math.sin(a) * r, y0)
            if y is None or abs(y - y0) > 0.6 or not self.L.fits(x + math.cos(a) * r, z + math.sin(a) * r, y0): return # nor half inside a step
            s.append((x + math.cos(a) * r, y, z + math.sin(a) * r, math.atan2(math.cos(a), math.sin(a)))) # they look at each other
        self.add(kind, s, [i] * many)

    # ------------------------------------------------------------ people
    def free(self, u, a, b):
        return all((a - s) % self.day > e - s and (s - a) % self.day > b - a for s, e in u.book)

    def live(self, job, many, wake, bed, wishes, speed=1.55, id=""):
        """One day of somebody, or of friends who spend it together. wishes: [until, kinds or a unit, how long] in parts of the day."""
        D, r = self.day, self.r
        home = [self.homes[(len(self.people) + k) % len(self.homes)] if k == 0 or many == 1 else None for k in range(many)]
        for k in range(1, many): home[k] = home[0]
        h = Unit("home", [self.stand(i, r.random() * 6.28) for i in home], home)
        t, at, plan, last = wake * D, h, [], []
        lanes = [0.0] if many == 1 else [0.42, -0.42] if many == 2 else [0.0, 0.7, -0.7]
        acts = [[["", t, 0, "home", h, k, None]] for k in range(many)]

        def walk(u, until, dur):
            nonlocal t, at
            ways = [self.L.way(at.node[k], u.node[k], lanes[k], at.spots[k][:3], u.spots[k][:3]) for k in range(many)]
            if None in ways: return False
            s = max(land.long(w) for w in ways) / (speed * r.uniform(0.92, 1.08)) + 0.6
            for k in range(many): acts[k][-1][1], acts[k][-1][2], acts[k][-1][6] = t, t + s, ways[k]
            t += s
            end = max(until * D, t + 5) if dur is None else min(t + dur, max(until * D, t + 6))
            for k in range(many): acts[k].append([t, end, 0, DO[u.kind], u, k, None])
            if u.kind != "home": u.book.append((t - s * 0.5, end + 1))
            t, at = end, u
            return True

        for until, what, dur in wishes:
            if isinstance(what, Unit): walk(what, until, dur); continue
            n = 0
            while t < until * D - 8 and n < 60:
                n += 1
                kind = what[r.integers(len(what))]
                a, b = STAY.get(kind, (30, 60)); d = r.uniform(a, b) * dur
                all = [u for u in self.units.get(kind, []) if len(u.spots) >= many and u not in last[-4:] and self.free(u, t, t + d + 60)]
                if not all: continue
                u = min(all, key=lambda u: math.hypot(u.x - at.x, u.z - at.z) + 0.6 * math.hypot(u.x - self.mid[0], u.z - self.mid[2]) + r.random() * 30)
                if walk(u, until, d): last.append(u)
        if not walk(h, bed, 0.0): raise RuntimeError(self.id + ": no way home for " + job)
        shift = D
        self.groups += many > 1
        for k in range(many):
            q = acts[k]
            q[0][0] = q[-1][0] - shift # they came home yesterday
            q[0][0] = min(q[0][0], q[0][1] - 1)
            out = []
            for a, b in zip(q[:-1], q[1:]):
                x, y, z, yaw = a[4].spots[a[5]]
                leg = [v for p in a[6][1:-1] for v in (round(float(p[0]) - self.X, 2), round(p[1], 2), round(p[2] - self.Z, 2))]
                out.append([round(a[0], 2), round(a[1], 2), round(a[2], 2), a[3], round(x - self.X, 2), round(y, 2), round(z - self.Z, 2), round(yaw, 2), 0, [[-1, leg]]])
            p = {"job": job, "acts": out}
            if id: p["id"] = id
            if many > 1: p["pals"] = [self.groups, many, k]
            self.people.append(p)

    def everybody(self):
        r = self.r
        has = lambda *k: [q for q in k if q in self.units]
        idle = has("bench", "seat", "gaze", "circle", "browse", "table")
        single = has("browse", "browse", "bench", "seat", "gaze", "table")
        for job, u in self.keep.items():
            a, b = OPEN.get(job, (0.24, 0.84))
            a += r.uniform(-0.012, 0.012); mid = r.uniform(0.44, 0.56)
            rest = has("table", "bench", "seat", "gaze") or ["browse"]
            w = [[mid, u, None], [mid + 0.035, rest, 0.6], [b, u, None]]
            if b < 0.92: w.append([min(b + 0.07, 0.95), has("table", "circle", "bench") or rest, 1.0])
            self.live(job, 1, a - 0.03, 1, w, id=self.id + "/" + job)
        self.live("guide", 1, 0.25, 1, [[0.88, has("circle", "bench", "guard") or single, 1.4]], id=self.id + "/guide")
        self.live("patrol", 1, 0.22, 1, [[0.72, ["guard"], 1.0]], 1.35)
        self.live("patrol", 1, 0.70, 1, [[1.23, ["guard"], 1.0]], 1.35)
        self.live("sweeper", 1, 0.2, 1, [[0.5, ["sweep"], 1.0], [0.55, has("bench", "seat") or single, 1.0], [0.8, ["sweep"], 1.0]], 1.3)
        if "garden" in self.units: self.live("gardener", 1, 0.24, 1, [[0.78, ["garden"], 1.0], [0.84, has("bench", "seat") or single, 1.0]], 1.4)
        if "stack" in self.units: self.live("porter", 1, 0.19, 1, [[0.5, ["stack"], 1.0], [0.56, has("table", "bench") or single, 1.0], [0.76, ["stack"], 1.0], [0.85, has("table", "bench") or single, 1.0]])
        if "strum" in self.units:
            self.live("minstrel", 1, 0.36, 1, [[0.68, single, 1.0], [0.96, self.units["strum"][0], None]])
            for i in range(2): self.live("visitor", 2, 0.3 + i * 0.02, 1, [[0.70, has("circle", "browse", "bench", "circle"), 1.0], [0.88 + i * 0.03, ["dance", "dance", "table"] if "table" in self.units else ["dance"], 1.0]])
        for i in range(2 if "play" in self.units else 0): self.live("kid", 3 if i == 0 else 2, 0.27 + i * 0.02, 1, [[0.80, has("play", "play", "circle", "browse"), 0.8]], 2.4)
        big = len(self.keep) > 5
        for i in range(3 if big else 2): self.live("visitor", 2 if i else 3, r.uniform(0.24, 0.32), 1, [[r.uniform(0.82, 0.93), has("circle", "circle", "browse", "bench", "table") if i else ["circle"], 1.0]])
        for i in range(8 if big else 5): self.live("visitor", 1, r.uniform(0.21, 0.34), 1, [[r.uniform(0.78, 0.94), single, 1.0]], r.uniform(1.4, 1.8))

    def card(self):
        L = self.L.info
        used, cast = set(), []
        path = os.path.join(DATA, "towns.json") # whoever lives here already stays who they are: players know them
        old = {p["id"]: p for t in (json.load(open(path))["towns"] if os.path.exists(path) else []) for p in t["people"]}
        used |= {old[p["id"]]["name"] for p in self.people if p.get("id") in old}
        names = json.load(open(os.path.join(DATA, "aliens.json")))["names"]
        for p in self.people:
            if "id" not in p: continue
            if p["id"] in old: cast.append({**old[p["id"]], "job": p["job"]}); continue
            sp = self.t["folk"][self.r.integers(len(self.t["folk"]))]
            free = [n for n in names[sp] if n not in used] or names[sp]
            n = free[self.r.integers(len(free))]; used.add(n)
            cast.append({"id": p["id"], "name": n, "species": sp, "gender": gender(n, int(self.r.integers(2))), "job": p["job"]})
        rec = next(p for w in ("earth", "worlds") for p in json.load(open(os.path.join(DATA, f"places.{w}.json")))["places"] if p["id"] == self.id)
        out = {"id": self.id, "name": rec["name"], "world": L["planet"], "x": L["x"], "z": L["z"], "r": L["r"], "shops": list(self.keep), "folk": sorted(set(self.t["folk"])), "people": cast}
        if self.t.get("suits"): out["suits"] = 1
        if "yard" in self.m: out["yard"] = self.m["yard"]
        if self.m.get("tables"): out["tables"] = [[q["x"] + 2, q["y"], q["z"] + 2] for q in self.m["tables"]]
        s = self.units.get("strum")
        if s: out["music"] = [round(s[0].x - self.X, 1), round(s[0].spots[0][1], 1), round(s[0].z - self.Z, 1), 0.69, 0.96]
        return out


def one(job):
    folder, id, day = job
    T = Town(folder, id, day)
    T.everybody()
    os.makedirs(os.path.join(DATA, "folk"), exist_ok=True)
    raw = json.dumps({"round": day, "people": T.people}, default=float, separators=(",", ":")).encode()
    z = gzip.compress(raw, 9, mtime=0)
    open(os.path.join(DATA, "folk", id + ".map"), "wb").write(z)
    kinds = {k: len(v) for k, v in T.units.items()}
    noon = sum(1 for p in T.people if not any(a[3] == "home" and a[0] <= t < a[2] for a in p["acts"] for t in (day * 0.5, day * 1.5)))
    print(f"{id}: {len(T.people)} people, {noon} out at noon, {len(z) // 1024} KB, {kinds}", flush=True)
    return T.card()


if __name__ == "__main__":
    a = sys.argv[1:]
    folder = a.pop(0) if a and os.path.isdir(a[0]) else ""
    ids = a or list(living.TOWNS)
    if not folder:
        folder = tempfile.mkdtemp()
        land.dump(ids, folder)
    days = {p["id"]: p.get("day_minutes", 20) * 60 for p in json.load(open(os.path.join(DATA, "planets.json")))["planets"]}
    path = os.path.join(DATA, "towns.json")
    have = {t["id"]: t for t in json.load(open(path))["towns"]} if os.path.exists(path) else {}
    with ProcessPoolExecutor(3) as ex:
        for t in ex.map(one, [(folder, i, days[i.split("_")[0]]) for i in ids]): have[t["id"]] = t
    with open(path, "w") as f:
        f.write('{"about":"Written by tools/folk/plan.py. Do not edit by hand.","towns":[\n' + ",\n".join(json.dumps(have[k], separators=(",", ":"), ensure_ascii=False, default=float) for k in sorted(have)) + "\n]}\n")
