#!/usr/bin/env python3
"""houses.py [folder with dumped land] [house ...]: the people in offices, salons and restaurants (design/places/house.py).
Those who work there are there day and night. Guests come during the day, on foot from the door to a chair. For restaurants also
the way of the waiter from their place to every table. Writes data/folk/<house>.map, as plan.py does for towns, and data/houses.json.
Run it again whenever one of these buildings or the land around it changed.

Spots of a house: keep (who works there: job), seat and diner (left free for players), guest (guests sit here; with a table they eat),
wait and gaze (guests stand here), home (where guests come from and go to, behind the scenes)."""
import gzip, json, math, os, sys, tempfile
import numpy as np
import land, plan
from plan import DATA, PLACES, YAW, Town, Unit, gender

DO = {"clerk": "greet", "barber": "attend", "waiter": "serve", "cook": "cook"}  # job -> what they do in their place
plan.DO.update({"guest": "sit", "table": "cafe", "wait": "wait", "gaze": "gaze"})
plan.STAY.update({"guest": (60, 150), "wait": (14, 34)})
GUESTS = {"meridian": 2, "salon": 2, "table": 4}


class House(Town):
    def __init__(self, folder, rec, day, air):
        self.id, self.rec, self.day = rec["id"], rec, day
        self.L = L = land.Land(folder, self.id)
        self.r = np.random.default_rng(int.from_bytes(self.id.encode()[-6:], "big"))
        self.X, self.Z = L.info["x"] - L.ox, L.info["z"] - L.oz
        self.mid = (self.X, float(L.info["heights"][0]), self.Z)
        self.units, self.keep, self.people, self.groups = {}, {}, [], 0
        q, y0 = L.info["piece"], L.info["heights"][0]
        self.at = lambda x, y, z: (x + q["dx"] + self.X, y0 + y, z + q["dz"] + self.Z)
        floor = next(self.at(*q[1:4])[1] for q in rec["house"]["spots"] if q[0] == "keep")
        up = L.N[:, 1] + L.N[:, 3] - floor
        L.off |= L.roofed & L.inside & (up > 0.6) & (up < 1.3) # nobody climbs over counters and tables
        L.C = land._clear(L.L, L.off)
        P = land._parts(L.L, L.off) # the ground that hangs together with the house, not a cave below it
        n = [L.idx[int(z), int(x), int(y)] for x, y, z in (self.at(*q[1:4]) for q in rec["house"]["spots"] if q[0] in ("wait", "gaze"))]
        n = [P[i] for i in n if i >= 0]
        if n: L.main = np.bincount(n).argmax(); L.reach = P == L.main
        self.homes, self.staff, self.tables, pairs = [], [], [], {}
        for kind, x, y, z, look, more in rec["house"]["spots"]:
            x, y, z = self.at(x, y, z)
            s = (x + 0.5, float(y), z + 0.5, YAW[look])
            table = self.at(*more["table"]) if "table" in more else None
            if kind == "keep": self.staff.append((more["job"], s))
            elif kind == "home": self.homes += [n for n in [L.node(s[0], s[2], y, 1.6)] if n >= 0]
            elif kind == "guest" and table: pairs.setdefault(table, []).append(s)
            elif kind == "guest" or kind in ("wait", "gaze"):
                n = L.node(s[0], s[2], y, 1.7)
                if n < 0: self.bad(f"nobody gets to the {kind} at {x} {y} {z}")
                elif air or L.roofed[n]: self.add(kind, [s], [n])
            if kind == "chair" and L.node(s[0], s[2], y, 1.7) < 0: self.bad("nobody gets to a barber's chair")
            if table and all(t["at"] != table for t in self.tables): self.tables.append({"at": table, "seats": []})
            if table: next(t for t in self.tables if t["at"] == table)["seats"].append((s, kind == "diner"))
        for s in pairs.values(): self.add("table", s)
        if not self.homes: # out of sight: the place under a roof that is furthest from where people stand
            c = np.nonzero(L.reach & L.inside & L.roofed)[0]
            if len(c): self.homes = [int(c[np.argmax(np.hypot(L.N[c, 0] - self.X, L.N[c, 2] - self.Z))])]
            else: self.bad("no way out for guests")

    def bad(self, why): print("BAD ", self.id, why, flush=True)

    def everybody(self):
        for n, (job, s) in enumerate(self.staff): # always there
            id = f"{self.id}/{job}" + ("" if n == [q[0] for q in self.staff].index(job) else "2")
            self.people.append({"job": job, "id": id, "acts": [[0, self.day, self.day, DO[job], round(s[0] - self.X, 2), s[1], round(s[2] - self.Z, 2), round(s[3], 2), 0, []]]})
        have = [k for k in ("table", "guest", "wait", "gaze") if k in self.units]
        if not self.homes or not have: return
        what = self.rec["house"]["what"]
        for i in range(GUESTS[what]):
            two = what == "table" and i < 2 and any(len(u.spots) > 1 for u in self.units.get("table", []))
            wish = ["table", "table", "table", "gaze"] if what == "table" and "table" in have else [k for k in have if k != "table"]
            try: self.live("visitor", 2 if two else 1, 0.24 + 0.05 * i + self.r.random() * 0.03, 1, [[self.r.uniform(0.86, 0.97) if what == "table" else self.r.uniform(0.76, 0.88), [k for k in wish if k in have], 1.0]], self.r.uniform(1.4, 1.7))
            except RuntimeError as e: self.bad(str(e))

    def serving(self):
        """For every table: its middle, the seats, and the way of the waiter to the nearest place beside it."""
        L, out = self.L, []
        post = next((s for j, s in self.staff if j == "waiter"), None)
        if post is None: return out
        a = L.node(post[0], post[2], post[1], 1.2)
        if a < 0: self.bad("the waiter can't leave"); return out
        taken = [q for t in self.tables for q in [(t["at"][0], t["at"][2])] + [(s[0] - 0.5, s[2] - 0.5) for s, _ in t["seats"]]]
        for t in self.tables:
            x, y, z = t["at"]; best = None
            for dx in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    if (x + dx, z + dz) in taken or not (0 <= z + dz < L.D and 0 <= x + dx < L.W): continue
                    j = L.idx[int(z + dz), int(x + dx), int(y)]
                    if j < 0 or not L.reach[j]: continue
                    w = L.way(a, int(j), 0.0, post[:3], self.stand(j, 0)[:3])
                    if w and (best is None or land.long(w) < land.long(best)): best = w
            if best is None: self.bad(f"the waiter can't get to the table at {x} {z}"); continue
            out.append({"at": [round(x - self.X), int(y), round(z - self.Z)], "way": [round(float(v) - o, 2) for p in best for v, o in zip(p, (self.X, 0, self.Z))],
                        "seats": [[round(s[0] - 0.5 - self.X), int(s[1]), round(s[2] - 0.5 - self.Z), int(free)] for s, free in t["seats"]]})
        return out

    def rounds(self, tables):
        """When the waiter brings something to guests: [second of the day, table, until when it stands there]."""
        out = []
        for p in self.people:
            if p["job"] != "visitor" or p.get("pals", [0, 1, 0])[2]: continue
            for a in p["acts"]:
                if a[3] != "cafe" or a[1] - a[0] < 40: continue
                for i, t in enumerate(tables):
                    if any(math.hypot(s[0] + 0.5 - a[4], s[2] + 0.5 - a[6]) < 0.4 for s in t["seats"]): out.append([round((a[0] + 5) % self.day, 1), i, round((a[1] - 1) % self.day, 1)])
        return sorted(out)

    def card(self, used, old, town, text):
        h, L = self.rec["house"], self.L.info
        names = json.load(open(os.path.join(DATA, "aliens.json")))["names"]
        cast = []
        for p in self.people:
            if "id" not in p: continue
            if p["id"] in old: cast.append({**old[p["id"]], "job": p["job"]}); continue
            sp = town["folk"][self.r.integers(len(town["folk"]))]
            free = [n for n in names[sp] if n not in used] or names[sp]
            n = free[self.r.integers(len(free))]; used.add(n)
            cast.append({"id": p["id"], "name": n, "species": sp, "gender": gender(n, int(self.r.integers(2))), "job": p["job"]})
        out = {"id": self.id, "name": self.rec["name"], "what": h["what"], "world": L["planet"], "x": L["x"], "z": L["z"], "r": L["r"], "text": text, "folk": town["folk"], "people": cast}
        if "by" in h: out["by"] = h["by"]
        if town.get("suits"): out["suits"] = 1
        if self.tables:
            out["tables"] = self.serving()
            out["rounds"] = self.rounds(out["tables"])
        return out


def one(folder, rec, day, air):
    H = House(folder, rec, day, air)
    H.everybody()
    raw = json.dumps({"round": day, "people": H.people}, default=float, separators=(",", ":")).encode()
    z = gzip.compress(raw, 9, mtime=0)
    open(os.path.join(DATA, "folk", H.id + ".map"), "wb").write(z)
    print(f"{H.id}: {len(H.people)} people, {len(z)} bytes, {len(H.tables)} tables", flush=True)
    return H


if __name__ == "__main__":
    a = sys.argv[1:]
    folder = a.pop(0) if a and os.path.isdir(a[0]) else ""
    recs = {p["id"]: p for w in ("earth", "worlds") for p in json.load(open(os.path.join(DATA, f"places.{w}.json")))["places"] if "house" in p}
    ids = a or sorted(recs)
    if not folder:
        folder = tempfile.mkdtemp()
        land.dump(ids, folder)
    planets = {p["id"]: p for p in json.load(open(os.path.join(DATA, "planets.json")))["planets"]}
    towns = {t["id"]: t for t in json.load(open(os.path.join(DATA, "towns.json")))["towns"]}
    path = os.path.join(DATA, "houses.json")
    have = {h["id"]: h for h in json.load(open(path))["houses"]} if os.path.exists(path) else {}
    have = {k: v for k, v in have.items() if k in recs}
    old = {p["id"]: p for h in have.values() for p in h["people"]}
    used = {p["name"] for h in have.values() for p in h["people"]} | {p["name"] for t in towns.values() for p in t["people"]}
    for i in ids:
        r = recs[i]; w = r["planet"]
        near = [t for t in towns.values() if t["world"] == w] or list(towns.values())
        town = towns.get(r["house"].get("by")) or min(near, key=lambda t: math.hypot(t["x"] - r["x"], t["z"] - r["z"]))
        day = planets.get(w, {}).get("day_minutes", 20) * 60
        have[i] = one(folder, r, day, planets.get(w, {}).get("breathable", True)).card(used, old, town, r["text"])
    with open(path, "w") as f:
        f.write('{"about":"Written by tools/folk/houses.py. Do not edit by hand.","houses":[\n' + ",\n".join(json.dumps(have[k], separators=(",", ":"), ensure_ascii=False, default=float) for k in sorted(have)) + "\n]}\n")
