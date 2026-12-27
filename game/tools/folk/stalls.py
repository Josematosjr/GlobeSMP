#!/usr/bin/env python3
"""stalls.py <folder with dumped land> [town ...]: finds places for the stalls of the living towns and writes them to
design/places/market.json. Bake those towns afterwards (design/places/build.py). A town that already has its stalls in the
dumped land must be dumped without them first: set MARKET=no while baking.
stalls.py --tables <folder> [town ...]: leaves the stalls as they are and finds places for Game Tables, in land with the stalls
and without tables (MARKET=stalls while baking).
stalls.py --barbers <folder> [town ...]: one more stall for a barber in towns that have none, in land as it is now. Nothing else moves."""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from numba import njit
HERE = os.path.dirname(os.path.abspath(__file__))
PLACES = os.path.join(HERE, "../../../design/places")
sys.path[:0] = [HERE, PLACES]
import land, market, living
FILE = os.path.join(PLACES, "market.json")
PLANTS = ("tall_grass", "fern", "flower", "poppy", "daisy", "tulip", "dandelion", "snow_layer", "dead_bush", "petal", "clover", "moss_carpet", "leaf_litter", "pebble", "shrub", "sprout", "grass_tuft")


def bare(L, under):
    """Cells where a stall may stand: flat, four blocks free, nobody's garden, no door or chest beside them."""
    soft = np.array([any(p in n for p in PLANTS) for n in L.names]) & np.isin(L.kind, (land.FREE, land.LOW))
    free = (L.V == 0) | soft[L.V]
    n = L.N.astype(int); x, y, z = n[:, 0], n[:, 1], n[:, 2]
    ok = L.reach & L.inside & (L.K[z, x, y - 1] == land.FULL)
    if not under: ok &= ~L.roofed
    for t in range(4): ok &= free[z, x, y + t]
    bad = np.array(["farmland" in k or "leaves" in k or k in ("ice", "packed_ice") for k in L.names])
    ok &= ~bad[L.V[z, x, y - 1]]
    keep = np.array([k.startswith("loot_") for k in L.names]) | (L.kind == land.DOOR)
    near = np.zeros((L.D, L.W, land.H), bool)
    for a, b, c in np.argwhere(keep[L.V]): near[max(0, a - 2):a + 3, max(0, b - 2):b + 3, max(0, c - 1):c + 2] = True
    return ok & ~near[z, x, y], soft


@njit(cache=True)
def _try(idx, ok, reach, N, px, pz, w, d, turn, cx, cy, cz, far, apart, sides, out):
    """For each node as the corner of a plan of w by d blocks: how good it is, 1e9 if it doesn't fit. sides: one of these
    cells must stay free, the way in behind the counter."""
    fx, fz = ((0, 1), (1, 0), (0, -1), (-1, 0))[turn]
    D, W, H = idx.shape
    for i in range(len(N)):
        out[i] = 1e9
        x, y, z = int(N[i, 0]), int(N[i, 1]), int(N[i, 2])
        if not ok[i] or x + w >= W or z + d >= D: continue
        mx, mz = x + (w - 1) / 2, z + (d - 1) / 2
        r = ((mx - cx) ** 2 + (mz - cz) ** 2) ** 0.5
        if r > far: continue
        good = True
        for a in range(w):
            for c in range(d):
                j = idx[z + c, x + a, y]
                if j < 0 or not ok[j]: good = False; break
            if not good: break
        if not good: continue
        for a in range(w if fx == 0 else d): # two rows for the customers
            for q in range(1, 4):
                if fx == 0: ax, az = x + a, (z + d - 1 + q if fz > 0 else z - q)
                else: ax, az = (x + w - 1 + q if fx > 0 else x - q), z + a
                if ax < 0 or az < 0 or ax >= W or az >= D: good = False; break
                j = idx[az, ax, y]
                if j < 0 or not reach[j] or (q == 1 and not ok[j]): good = False; break
            if not good: break
        if not good: continue
        good = len(sides) == 0
        for q in range(len(sides)):
            ax, az = x + sides[q, 0], z + sides[q, 1]
            if 0 <= ax < W and 0 <= az < D and idx[az, ax, y] >= 0 and ok[idx[az, ax, y]]: good = True
        if not good: continue
        s = r + 5 * abs(y - cy) + (12 if (cx - mx) * fx + (cz - mz) * fz < 0 else 0) + (10 if r < 5 else 0)
        for k in range(len(px)):
            e = max(abs(px[k] - mx), abs(pz[k] - mz))
            if e < apart: s += (apart - e) * 6
        out[i] = s


def fits(L, p, i):
    """Takes the ground for a plan at this node, unless that cuts somebody's way."""
    x0, y0, z0 = L.N[i, :3].astype(int)
    foot = [L.idx[z0 + c, x0 + a, y0] for a in range(p["w"]) for c in range(p["d"])]
    before = int(L.reach.sum())
    L.off[foot] = True
    P = land._parts(L.L, L.off)
    if (P == np.bincount(P[P >= 0]).argmax()).sum() < before - len(foot) - 3:
        L.off[foot] = False
        return None
    L.refresh()
    return foot


def tables(folder, id, m, many=2):
    """Game Tables on the market of a town: near its middle, with room for the stools, out of the way of the shops."""
    t, L = living.TOWNS[id], land.Land(folder, id)
    ok, _ = bare(L, t.get("under"))
    cx, cy, cz = m["middle"][0] - L.ox, m["middle"][1], m["middle"][2] - L.oz
    q = L.info["piece"]; hx, hz, hy = L.info["x"] + q["dx"], L.info["z"] + q["dz"], L.info["heights"][0]
    n, px, pz = L.N, [], []
    for s in m["stalls"]: # nobody plays in front of a counter
        p = market.turned(market.plan(s["shop"], t["wood"], s.get("style", 0)), s["turn"])
        x, z, e = s["x"] - L.ox, s["z"] - L.oz, 1 if s["shop"] == "bench" else 3
        ok &= ~((n[:, 0] >= x - e) & (n[:, 0] < x + p["w"] + e) & (n[:, 2] >= z - e) & (n[:, 2] < z + p["d"] + e))
    if "yard" in m: ok &= np.maximum(abs(n[:, 0] + L.ox - m["yard"][0]), abs(n[:, 2] + L.oz - m["yard"][2])) > 15
    p, out, m["tables"] = market.plan("table"), np.empty(len(n), np.float64), []
    for k in range(many):
        _try(L.idx, ok, L.reach, L.N, np.array(px or [-999.0]), np.array(pz or [-999.0]), p["w"], p["d"], 0, cx, cy, cz, 45, 12.0, np.zeros((0, 2), np.int64), out)
        for i in np.argsort(out)[:60]:
            foot = fits(L, p, i) if out[i] < 1e8 else None
            if foot is None: continue
            x, y, z = L.N[i, :3].astype(int)
            ok[foot] = False
            px.append(x + 1.5); pz.append(z + 1.5)
            over = [[a, h, c, "air", "n"] for a in range(p["w"]) for c in range(p["d"]) for h in range(3) if L.V[z + c, x + a, y + h]]
            m["tables"].append({"x": int(x + L.ox), "y": int(y), "z": int(z + L.oz), "blocks": [[int(x + a + L.ox - hx), int(y + h - hy), int(z + c + L.oz - hz), b, s] for a, h, c, b, s in over + p["blocks"]]})
            break
    print(id, "tables:", " ".join("%d blocks away" % np.hypot(a - cx, b - cz) for a, b in zip(px, pz)) or "none", flush=True)
    return m


def barbers(folder, id, m, style):
    """A stall for a barber beside those that are there already."""
    if any(s["shop"] == "barber" for s in m["stalls"]): return m
    t, L = living.TOWNS[id], land.Land(folder, id)
    ok, _ = bare(L, t.get("under"))
    if "level" in t: ok &= np.abs(L.N[:, 1] - t["level"]) < 3
    cx, cy, cz = m["middle"][0] - L.ox, m["middle"][1], m["middle"][2] - L.oz
    q = L.info["piece"]; hx, hz, hy = L.info["x"] + q["dx"], L.info["z"] + q["dz"], L.info["heights"][0]
    n, px, pz = L.N, [], []
    for s in m["stalls"] + [{**b, "shop": "table", "turn": 0} for b in m.get("tables", [])]: # the way to other counters and tables stays free
        p = market.turned(market.plan(s["shop"], t["wood"], s.get("style", 0)), s["turn"])
        x, z, e = s["x"] - L.ox, s["z"] - L.oz, 1 if s["shop"] in ("bench", "table") else 3
        ok &= ~((n[:, 0] >= x - e) & (n[:, 0] < x + p["w"] + e) & (n[:, 2] >= z - e) & (n[:, 2] < z + p["d"] + e))
        if e == 3: px.append(x + (p["w"] - 1) / 2); pz.append(z + (p["d"] - 1) / 2)
    if "yard" in m: ok &= np.maximum(abs(n[:, 0] + L.ox - m["yard"][0]), abs(n[:, 2] + L.oz - m["yard"][2])) > 15
    best = []
    for turn in range(4):
        p, out = market.turned(market.plan("barber", t["wood"], style), turn), np.empty(len(n), np.float64)
        _try(L.idx, ok, L.reach, L.N, np.array(px), np.array(pz), p["w"], p["d"], turn, cx, cy, cz, 60, 8.0, np.array(p["sides"], np.int64).reshape(-1, 2), out)
        best += [(out[i], turn, int(i), p) for i in np.argsort(out)[:30] if out[i] < 1e8]
    for s, turn, i, p in sorted(best, key=lambda b: b[0])[:60]:
        if fits(L, p, i) is None: continue
        x, y, z = L.N[i, :3].astype(int)
        over = [[a, h, c, "air", "n"] for a in range(p["w"]) for c in range(p["d"]) for h in range(3) if L.V[z + c, x + a, y + h]]
        m["blocks"] += [[int(x + a + L.ox - hx), int(y + h - hy), int(z + c + L.oz - hz), b, k] for a, h, c, b, k in over + p["blocks"]]
        m["stalls"].append({"shop": "barber", "x": int(x + L.ox), "y": int(y), "z": int(z + L.oz), "turn": turn, "score": round(float(s), 1), "style": style})
        print(id, "barber, score %.1f, %d blocks from the middle" % (s, np.hypot(x - cx, z - cz)), flush=True)
        return m
    print(id, "no place for a barber", flush=True)
    return m


def town(folder, id):
    t = living.TOWNS[id]
    L = land.Land(folder, id)
    ok, soft = bare(L, t.get("under"))
    x, z = L.N[:, 0] + L.ox - L.info["x"], L.N[:, 2] + L.oz - L.info["z"]
    use = L.reach & L.inside & (L.roofed * (not t.get("under")) == 0)
    if "level" in t: ok &= np.abs(L.N[:, 1] - t["level"]) < 3 # the market belongs on this floor
    # the middle of the market: the most open place near the middle of the town
    can = np.nonzero(use & ok)[0]
    pick = np.random.default_rng(5).choice(can, min(len(can), 500), replace=False)
    about = [((np.abs(L.N[can] - L.N[i])[:, [0, 2]].max(1) < 22) & (np.abs(L.N[can, 1] - L.N[i, 1]) < 2)).sum() for i in pick]
    m = int(pick[np.argmax(np.minimum(about, 900) / 30 + np.minimum(L.C[pick], 9) - L.far[pick] * 0.2)]); cx, cy, cz = L.N[m][:3]
    ox, oz = L.ox, L.oz
    q = L.info["piece"]; hx, hz, hy = L.info["x"] + q["dx"], L.info["z"] + q["dz"], L.info["heights"][0]
    px, pz, stalls, blocks, r = [], [], [], [], np.random.default_rng(len(id) * 77)
    jobs = t["shops"].split()
    for job in jobs + ["bench"] * 4 + ["rent"] * 2:
        best = []
        for turn in range(4):
            p = market.turned(market.plan(job, t["wood"]), turn)
            out = np.empty(len(L.N), np.float64)
            sides = np.array(p["sides"], np.int64).reshape(-1, 2)
            _try(L.idx, ok, L.reach, L.N, np.array(px or [-999.0]), np.array(pz or [-999.0]), p["w"], p["d"], turn, cx, cy, cz, 60 if job != "bench" else 45, {"bench": 14.0, "rent": 6.0}.get(job, 8.0), sides, out)
            out += r.random(len(out)) * 2
            for i in np.argsort(out)[:30]:
                if out[i] < 1e8: best.append((out[i], turn, int(i), p))
        best.sort(key=lambda b: b[0])
        for s, turn, i, p in best[:60]:
            x0, y0, z0 = L.N[i, :3].astype(int)
            foot = fits(L, p, i)
            if foot is None: continue
            break
        else:
            if job != "bench": print("   no place for", job)
            continue
        ok[foot] = False
        fx, fz = ((0, 1), (1, 0), (0, -1), (-1, 0))[turn]
        for a in range(-2, p["w"] + 2): # room around it, more in front
            for c in range(-2, p["d"] + 2):
                j = L.idx[z0 + c, x0 + a, y0] if 0 <= z0 + c < L.D and 0 <= x0 + a < L.W else -1
                if j >= 0: ok[j] = False
        px.append(x0 + (p["w"] - 1) / 2); pz.append(z0 + (p["d"] - 1) / 2)
        for a in range(p["w"]):
            for c in range(p["d"]):
                for h in range(3):
                    if L.V[z0 + c, x0 + a, y0 + h]: blocks.append([int(x0 + a + ox - hx), int(y0 + h - hy), int(z0 + c + oz - hz), "air", "n"])
        for a, h, c, n, k in p["blocks"]: blocks.append([int(x0 + a + ox - hx), int(y0 + h - hy), int(z0 + c + oz - hz), n, k])
        stalls.append({"shop": job, "x": int(x0 + ox), "y": int(y0), "z": int(z0 + oz), "turn": turn, "score": round(float(s), 1)})
    out = {}
    if "yard" in t: # level ground for a ship, open to the mechanic
        n = market.YARD
        dx, dz, *made = t["yard"]
        x0, z0 = int(dx - n // 2 + L.info["x"] - ox), int(dz - n // 2 + L.info["z"] - oz)
        s = next(s for s in stalls if s["shop"] == "mechanic")
        a, c = s["x"] - ox - (x0 + 12), s["z"] - oz - (z0 + 12)
        turn = (0 if c > 0 else 2) if abs(c) >= abs(a) else 1 if a > 0 else 3
        full = np.isin(L.kind, (land.FULL,)) & np.array(["leaves" not in k and "log" not in k for k in L.names])
        y0 = int(np.median(land.H - np.argmax(full[L.V[z0:z0 + n, x0:x0 + n]][:, :, ::-1], axis=2)))
        p = market.turned(market.yard(*made), turn)
        for a, h, c, name, k in p["blocks"]: blocks.append([int(x0 + a + ox - hx), int(y0 + h - hy), int(z0 + c + oz - hz), name, k])
        # the nose points away from the open side; yaw as a player's: 0 looks north
        out["yard"] = [x0 + 12 + ox + 0.5, y0, z0 + 12 + oz + 0.5, round([0, np.pi / 2, np.pi, -np.pi / 2][turn], 4)]
    print(id, "middle", int(cx + ox), int(cy), int(cz + oz), "room", int(L.C[m]), "|", " ".join("%s %d" % (a["shop"], a["score"]) for a in stalls), flush=True)
    return {"piece": q["name"], "middle": [int(cx + ox), int(cy), int(cz + oz)], "stalls": stalls, "blocks": blocks, **out}


if __name__ == "__main__":
    have = json.load(open(FILE)) if os.path.exists(FILE) else {}
    args = sys.argv[1:]
    more = args[0] == "--barbers"
    only = args[0] == "--tables"
    if only or more: del args[0]
    ids = args[1:] or list(living.TOWNS)
    with ProcessPoolExecutor(3) as ex:
        if more: go = ex.map(barbers, [args[0]] * len(ids), ids, [have[i] for i in ids], [1 + k % 2 for k in range(len(ids))])
        else: go = ex.map(tables, [args[0]] * len(ids), ids, [have[i] for i in ids]) if only else ex.map(town, [args[0]] * len(ids), ids)
        for id, r in zip(ids, go): have[id] = r
    with open(FILE, "w") as f: f.write("{\n" + ",\n".join('"%s":%s' % (k, json.dumps(have[k], separators=(",", ":"))) for k in sorted(have)) + "\n}\n")
