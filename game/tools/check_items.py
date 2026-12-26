#!/usr/bin/env python3
"""Lists blocks and items nobody can get: not found in any world, not dropped, not made. Reads what the game reads,
so it also covers the files other areas add (blocks.places.json, items.farm.json, ...). Used by lint.sh."""
import glob, json, os
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../project/data")


def read(kind):
    out = {}
    for f in [f"{DATA}/{kind}.json"] + sorted(glob.glob(f"{DATA}/{kind}.*.json")):
        for x in json.load(open(f))[kind]: out[x["id"]] = {**out.get(x["id"], {}), **x}
    return out


def lands(p):
    """Every block the land of a world is made of."""
    def walk(v):
        if isinstance(v, str): yield v
        elif isinstance(v, dict):
            for k, w in v.items(): yield from ([*v[k], *v[k].values()] if k == "hosts" else walk(w))
        elif isinstance(v, list):
            for w in v: yield from walk(w)
    for k in ("biomes", "ores", "caves", "scatter", "ground", "beds", "deep_beds", "geodes"): yield from walk(p.get(k, []))


def main():
    blocks, items, recipes, animals = (read(k) for k in ("blocks", "items", "recipes", "animals"))
    planets = json.load(open(f"{DATA}/planets.json"))["planets"]
    found = {b for p in planets for b in lands(p) if b in blocks} | {"water", "sand", "ice"}
    have = {"pod_core"}
    for p in json.load(open(f"{DATA}/tutorial.json"))["steps"]: have |= {x["item"] for x in p.get("reward", [])}
    for f in glob.glob(f"{DATA}/jobs/*.json"): have |= {v["item"] for v in json.load(open(f))["vehicles"]}  # lent for a shift
    for a in animals.values(): have |= {d["item"] for d in a.get("drops", [])}
    peoples = {h.get("people") for p in planets for h in p.get("hidden", []) if h.get("box")}   # their keepsakes lie in the chests of their ruins
    have |= {i for i, x in items.items() if x.get("relic") in peoples}
    every = {**blocks, **items}; groups = {}
    for i, x in every.items():
        for g in x.get("groups", []): groups.setdefault("#" + g, set()).add(i)
    while True:
        n = len(have) + len(found)
        found |= {every[i]["places"] for i in have if i in every and "places" in every[i]}
        found |= {i for i in have if i in blocks}
        if "bucket" in have and "milk" in items: have.add("milk")   # from a cow or a goat, see part_meals.gd
        for b in list(found):
            if b not in blocks: continue
            if "grows_to" in blocks[b]: found.add(blocks[b]["grows_to"])
            if blocks[b].get("hardness", 0) >= 0: have |= {d["item"] for d in blocks[b].get("drops", [])}
        for r in recipes.values():
            if all((groups.get(i["item"], set()) & have) if i["item"][0] == "#" else i["item"] in have for i in r["in"]): have.add(r["out"]["item"])
        if n == len(have) + len(found): break
    # Only what is meant to be carried: things that cannot be broken, or that drop something else, are left out.
    lost = [i for i, b in blocks.items() if i not in have and b.get("hardness", 0) >= 0 and any(d["item"] == i for d in b.get("drops", []))]
    lost += [i for i in items if i not in have and i not in blocks and not items[i].get("nobody")]
    known = set(json.load(open(f"{DATA}/loot.json")).get("only_here", []))
    if "bucket" in have: known.add("water_bucket")          # filled at any water, see part_farm.gd
    if "rubber_log" in have: known.add("rubber_sapling")     # from the leaves of a felled rubber tree, see part_farm.gd
    lost = [i for i in lost if i not in known]
    print(f"nobody can get: {', '.join(lost)}" if lost else f"everybody can get all {len(have)} things")
    return len(lost)


if __name__ == "__main__": raise SystemExit(min(1, main()))
