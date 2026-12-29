#!/usr/bin/env python3
"""Checks the content against CONTRACTS.md, and that both starts are finishable. Usage: check_data.py <design dir>"""
import json, re, sys, math
from collections import Counter
D = sys.argv[1]; L = lambda n: json.load(open(f"{D}/data/{n}.json"))
B, I, R, P, A, T, RU, IN = L("blocks")["blocks"], L("items")["items"], L("recipes")["recipes"], L("planets")["planets"], L("animals")["animals"], L("tutorial")["steps"], L("rules"), L("intro")["lines"]
err = []; bad = err.append
import os
TOWN = f"{D}/../game/project/data/blocks.places.json"   # what ruins and towns are built of: kept by the people who build those
TOWN = json.load(open(TOWN))["blocks"] if os.path.exists(TOWN) else []
bi = {b["id"]: b for b in B}; ids = {**{b["id"]: b for b in B + TOWN}, **{i["id"]: i for i in I}}
import glob
for f in ("blocks", "items"):   # what other parts add in files of their own: farm, creatures, gear...
    for p_ in sorted(glob.glob(f"{D}/../game/project/data/{f}.*.json")):
        for x in json.load(open(p_)).get(f, []): ids.setdefault(x["id"], x); f == "blocks" and bi.setdefault(x["id"], x)
groups = {}
for x in B + I:
    for g in x.get("groups", []): groups.setdefault("#" + g, set()).add(x["id"])
for n, l in (("block", B), ("item", I), ("recipe", R), ("animal", A), ("step", T)):
    for k, c in Counter(x["id"] for x in l).items():
        if c > 1: bad(f"duplicate {n} {k}")
def ref(x, w):
    if x not in ids and x not in groups: bad(f"{w}: unknown {x}")
def blk(x, w):
    if x not in bi: bad(f"{w}: unknown block {x}")
pats = set("plain noise stone cobble brick planks log grass leaves sand ore glass metal panel crystal ice snow wool lamp crate furnace table".split())
icons = set("pickaxe axe shovel sword hoe ingot lump gem stick food seed plate gear cell tank helmet suit part generic".split())
kinds = set("oak birch spruce palm acacia cactus mushroom crystal spire dead jungle redwood cherry maple bamboo mangrove cypress bush log puff flat boulder hoodoo coral tubes vent berg icespike shards fanpile willow pine baobab coil".split())
lands = set("rough river mesa canyon dune alp karst spire hex crack step volcano".split())
wonder_kinds = set("region peak volcano crater table falls springs arch lake rift spires cavern".split())
PLACES = L("places")["places"]
for k, c in Counter(x["id"] for x in PLACES).items():
    if c > 1: bad(f"duplicate place {k}")
for m in "air bedrock stone cobblestone dirt grass_block sand gravel water ice snow_block oak_log oak_leaves oak_planks glass crafting_table furnace chest torch".split(): blk(m, "required")
for b in B:
    if b["pattern"] not in pats or b["shape"] not in ("cube", "cross", "liquid") or not 0 <= b["tier"] <= 4: bad(f"block {b['id']} field")
    if b["pattern"] == "ore" and "ore_color" not in b: bad(f"ore_color {b['id']}")
    for d in b["drops"]: ref(d["item"], b["id"])
    if "grows_to" in b: blk(b["grows_to"], b["id"])
for i in I:
    if i["icon"] not in icons: bad(f"icon {i['id']}")
    if "places" in i: blk(i["places"], i["id"])
for r in R:
    if r["station"] not in ("hand", "crafting_table", "furnace"): bad(f"station {r['id']}")
    ref(r["out"]["item"], r["id"]); [ref(x["item"], r["id"]) for x in r["in"]]
an = {a["id"]: a for a in A}
for p in P:
    names = {b["id"] for b in p["biomes"]}
    for b in p["biomes"]:
        w = p["id"] + "/" + b["id"]; [blk(b[k], w) for k in ("top", "under", "rock")]
        for t in b["trees"]:
            blk(t["log"], w); t["kind"] in kinds or bad(f"{w}: tree {t['kind']}")
            if t["leaves"]: blk(t["leaves"], w)
        for k in ("snow", "crack_fill", "lava"):
            if k in b: blk(b[k], w)
        for k in b.get("strata", []) + b.get("heads", []): blk(k, w)
        for k in b["land"]:
            if k not in lands: bad(f"{w}: landform {k}")
        for q in b["plants"]: blk(q["block"], w); q.get("tip") and blk(q["tip"], w)
        if sum(q["density"] for q in b["plants"] if not q.get("clump") and not q.get("floats")) > .75: bad(f"{w}: more plants than a small laptop can draw")
        for q in b["patches"]:
            if q["biome"] not in names: bad(f"{w}: patch {q}")
        for q in b.get("features", []): blk(q["block"], w)
        for a in b["animals"]:
            if a not in an: bad(f"{w}: animal {a}")
            elif an[a]["planet"] != p["id"] or b["id"] not in an[a]["biomes"]: bad(f"{w}: {a} disagrees")
    for c in p.get("caves", []):
        [blk(c[k], p["id"]) for k in ("floor", "ceil") if c[k]]; [blk(q["block"], p["id"]) for q in c["grows"] + c["hangs"]]
    for c in p.get("scatter", []) + [q for q in PLACES if q["planet"] == p["id"]]:
        if c["kind"] not in wonder_kinds: bad(f"{p['id']}: wonder kind {c['kind']}")
        [blk(c[k], str(c.get("id", c["kind"]))) for k in "abc" if c.get(k)]
        if set(c.get("biomes") or []) - names or c.get("biome", next(iter(names), "")) not in names: bad(f"{p['id']}: wonder biome {c}")
    for c in p.get("hidden", []):
        w = f"{p['id']}: hidden {c['kind']}"
        if c["kind"] not in "giant sink garden heart bones star ring arches tower hall home wreck crash mine pool city".split(): bad(w)
        [blk(c[k], w) for k in "abc" if c.get(k)]
        if set(c["biomes"] or []) - names or ("biome" in c and c["biome"] not in names): bad(f"{w}: landscape")
        if "grows" in c: [blk(c["grows"][k], w) for k in ("log", "leaves") if c["grows"].get(k)]; c["grows"]["kind"] in kinds or bad(w)
        if not c["say"] or any(n.count("%s") > 1 for n in c["names"]): bad(f"{w}: name")
    for k, v in p.get("ground", {}).items():
        if isinstance(v, str): blk(v, p["id"])
    for o in p["ores"]:
        blk(o["block"], p["id"])
        if o["biomes"] and set(o["biomes"]) - names: bad(f"ore biome {o}")
        if o["min_y"] >= o["max_y"]: bad(f"ore range {o}")
for a in A:
    for d in a["drops"]: ref(d["item"], a["id"])
    pb = {b["id"]: b for p in P if p["id"] == a["planet"] for b in p["biomes"]}
    for b in a["biomes"]:
        if b not in pb or a["id"] not in pb[b]["animals"]: bad(f"animal {a['id']} not listed in {b}")
for s in T:
    if s["goal"]["type"] not in "collect craft place enter_ship reach_space talk move".split(): bad(f"goal {s['id']}")
    if "item" in s["goal"]: ref(s["goal"]["item"], s["id"])
    for x in s["reward"]: ref(x["item"], s["id"])
for t in ("sell_prices", "buy_prices"): [ref(x, t) for x in RU[t]]
for x, y in zip(IN, IN[1:]):   # the film and the crash each have their own clock
    if x.get("part") == y.get("part") and x["t"] + x["dur"] > y["t"]: bad("intro lines overlap")

# --- what each start can reach, respecting tool tiers ---
def reach(planets, start=("pod_core",)):
    have = set(start); src = {}
    for p in P:
        if p["id"] in planets:
            for b in p["biomes"]:
                for k in ("top", "under", "rock"): src[b[k]] = 1
                for t in b["trees"]: src[t["log"]] = 1; src[t["leaves"] or t["log"]] = 1
                for k in b.get("strata", []) + b.get("heads", []) + [b.get("crack_fill"), b.get("snow"), b.get("lava")]:
                    if k: src[k] = 1
                for q in b.get("mix", []): src[q["top"]] = 1
                for q in b["plants"]: src[q["block"]] = src[q.get("tip", q["block"])] = 1
            for o in p["ores"]: src[o["block"]] = 1
            for c in p.get("caves", []):
                for k in [c.get("wall"), c["floor"], c["ceil"], c.get("floor2"), c.get("ceil2")] + [q["block"] for q in c["grows"] + c["hangs"]] + [q["tip"] for q in c["grows"] if "tip" in q]:
                    if k: src[k] = 1
            for k in p.get("beds", []) + p.get("deep_beds", []) + [q[k] for q in p.get("geodes", []) for k in ("shell", "lining")]:
                if k: src[k] = 1
            for k in p.get("ground", {}).values():
                if isinstance(k, str): src[k] = 1
    while True:
        n = len(have); tier = max([ids[i].get("tier", 0) for i in have if ids[i].get("tool") == "pickaxe" and "durability" in ids[i]] + [0])
        pend = set(src) | {ids[h]["places"] for h in have if "places" in ids[h]}
        for q in list(pend):
            if "grows_to" in bi[q]: pend.add(bi[q]["grows_to"])
        for k in pend:
            if bi[k]["tier"] <= tier and bi[k]["hardness"] >= 0: have |= {d["item"] for d in bi[k]["drops"]}
        for a in A:
            if a["planet"] in planets: have |= {d["item"] for d in a["drops"]}
        for r in R:
            if r["station"] != "hand" and r["station"] not in have: continue
            if all((groups[x["item"]] & have) if x["item"][0] == "#" else x["item"] in have for x in r["in"]): have.add(r["out"]["item"])
        if len(have) == n: return have
al = reach({p["id"] for p in P})
for p in ("earth", "oruna"):
    h = reach({p})
    for s in T:
        g = s["goal"].get("item")
        if g and g != "exchange_terminal" and not (groups[g] & h if g[0] == "#" else g in h): bad(f"{p}: tutorial needs {g}")
    for need in ("ship_wren", "space_helmet", "oxygen_tank", "bed", "iron_pickaxe"):
        if need not in h: bad(f"{p}: cannot make {need}")
    if "ship_heron" in h: bad(f"{p}: Heron needs no travel")
    print(p, "cannot make alone:", sorted(i for i in al - h if any(r["out"]["item"] == i for r in R)))
never = [x for x in ids if x not in al and bi.get(x, {}).get("hardness", 0) >= 0 and x not in ("air",)]
print("unobtainable:", never)

# --- tutorial: every {word} is known on every planet one can start on, and every item in the lists exists ---
TW = L("tutorial")["words"]
if set(TW) != {"earth", "oruna"}: bad("tutorial words for the wrong planets")
for s in T:
    for p, w in TW.items():
        for k in re.findall(r"{(\w+)}", s["title"] + s["text"]):
            if not isinstance(w.get(k), str): bad(f"tutorial {s['id']}: no word {k} on {p}")
        for q in s.get("parts", []):
            for i in [q.get("item", q.get("put"))] + q.get("also", []):
                if i not in groups and i not in ids and not any(x["id"] == i for x in I): bad(f"tutorial {s['id']}: {i}")
                if i in groups and (i not in w["names"] or w["icons"].get(i) not in groups[i]): bad(f"tutorial {s['id']}: {i} has no name or picture on {p}")
            if q.get("at") and q["at"] not in w["spots"]: bad(f"tutorial {s['id']}: marker {q['at']}")

# --- tutorial tallies: materials gathered by the steps cover the ship ---
need = Counter()
def cost(item, n):
    if item in ("iron_ingot", "copper_ingot", "#coal", "pod_core"): need[item] += n; return
    r = next(r for r in R if r["out"]["item"] == item); k = math.ceil(n / r["out"]["count"])
    for x in r["in"]: cost(x["item"], x["count"] * k)
cost("ship_wren", 1); got = {s["goal"].get("item"): s["goal"]["count"] for s in T}
print("ship needs", dict(need)); smelt = got["iron_ingot"] + got["copper_ingot"]
if got["iron_ingot"] < need["iron_ingot"] or got["copper_ingot"] < need["copper_ingot"] or got["#coal"] < need["#coal"] + math.ceil(smelt / 8): bad("tutorial counts too low")
if got["#cobble"] < 11: bad("cobble")   # stone pickaxe 3 + furnace 8
if got["#logs"] * 4 < 4 + 3 + 2: bad("logs")   # workbench 4, wood pickaxe 3, one batch of sticks 2 gives 4 sticks for both pickaxes

# --- no money loop: nothing bought at the Exchange (then crafted) sells back at a profit ---
best = {k: float(v) for k, v in RU["buy_prices"].items()}
for _ in range(30):
    for r in R:
        c = 0
        for x in r["in"]:
            opts = [best.get(i, 1e9) for i in (groups[x["item"]] if x["item"][0] == "#" else [x["item"]])]; c += min(opts) * x["count"]
        c /= r["out"]["count"]
        if c < best.get(r["out"]["item"], 1e9): best[r["out"]["item"]] = c
for k, v in RU["sell_prices"].items():
    if best.get(k, 1e9) <= v: bad(f"money loop on {k}: cost {best[k]:.1f}, sells {v}")
# --- maps ---
try:
    import numpy as np
    from PIL import Image
    M = L("maps"); S = L("crash_sites")["sites"]
    for p in ("earth", "oruna"):
        im = np.array(Image.open(f"{D}/maps/{p}_biomes.png").convert("RGB")).astype(int); h = np.array(Image.open(f"{D}/maps/{p}_height.png"))
        px = set(np.unique(im[..., 0] * 65536 + im[..., 1] * 256 + im[..., 2]).tolist()); bs = next(q for q in P if q["id"] == p)["biomes"]
        cols = {int(b["map_color"][1:], 16): b for b in bs}
        if len(cols) != len(bs) or px - set(cols): bad(f"{p}: map colours differ from biomes")
        if len(S[p]) != 100: bad(f"{p}: {len(S[p])} crash sites")
        for s in S[p]:
            y, x = int(s["v"] * h.shape[0]), int(s["u"] * h.shape[1]); c = im[y, x]
            b = cols[int(c[0] * 65536 + c[1] * 256 + c[2])]
            if h[y, x] <= M["sea_level"] or b["id"] != s["biome"] or not b["trees"]: bad(f"{p} site {s['id']}")
        print(p, "height", h.min(), h.max(), "seam step", int(np.abs(h[:, 0].astype(int) - h[:, -1]).max()))
except ImportError: print("maps skipped, needs numpy and pillow")
print("\n".join("ERROR " + e for e in err) or "ALL CHECKS PASSED"); sys.exit(bool(err))
