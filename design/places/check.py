#!/usr/bin/env python3
"""check.py: distances between places, natural wonders and crash sites, sizes, and blocks that don't exist. Chests are checked on the
finished land by game/tools/walk_places.sh and `--selftest loot`."""
import json, math, os, sys
import kit

DATA = os.path.normpath(os.path.join(kit.HERE, "../../game/project/data"))
load = lambda f: json.load(open(os.path.join(DATA, f)))
sites = load("crash_sites.json")["sites"]
WIDTH = {"earth": 315392, "oruna": 315392, "luna": 78848, "ashka": 78848, "mirel": 53248, "aeris": 163840}  # Data.SIZES
blocks = kit.ways()
built = [p for f in ("places.earth.json", "places.worlds.json") for p in load(f)["places"]]
wild = [p for p in load("places.json")["places"] if p["kind"] != "region"]  # places may stand inside a named region
bad = 0
NEIGHBOURS = [{"earth_new_york", "earth_statue_of_liberty"}, {"mirel_drowned_choir", "mirel_the_ice_mirror"},  # meant to share the same water
              {"earth_mountain_monastery", "earth_mount_everest"}, {"earth_ski_town", "earth_matterhorn"},  # at the foot of the mountain
              {"earth_star_dig", "earth_meteor_crater"}]  # the camp stands on the floor of the crater


def say(t):
    global bad
    bad += 1
    print("BAD ", t)


def apart(p, q):
    """How far two places stay from each other. Offices, salons and restaurants stand beside their own town and beside each other there."""
    a, b = p.get("house", {}).get("by"), q.get("house", {}).get("by")
    return 0 if a and (a == q["id"] or a == b) or b and b == p["id"] else 32


def far(p, x, z):
    w = WIDTH[p["planet"]]
    return math.hypot((x - p["x"] + w / 2) % w - w / 2, z - p["z"])


seen = set()
for i, p in enumerate(built):
    if p["id"] in seen: say(f"{p['id']} is there twice")
    seen.add(p["id"])
    for b in p["palette"][2:]:
        if b not in blocks: say(f"{p['id']} uses {b}, which doesn't exist")
    if len(p["palette"]) > 252: say(f"{p['id']} has too many kinds of blocks")
    for q in p["pieces"]:
        if max(q["w"], q["d"]) > 900 or q["h"] > 255: say(f"{p['id']} {q['name']} is too large")
    for c in p["chests"]:
        if c["grade"] not in ("crate", "chest", "vault"): say(f"{p['id']} has a chest of grade {c['grade']}")
    if sum(c["grade"] == "vault" for c in p["chests"]) > 1: say(f"{p['id']} has more than one vault")
    for q in built[:i] + wild:
        if q["planet"] == p["planet"] and {p["id"], q["id"]} not in NEIGHBOURS and far(p, q["x"], q["z"]) < p["r"] + q["r"] + apart(p, q): say(f"{p['id']} touches {q['id']}")
    w = WIDTH[p["planet"]]
    for s in sites.get(p["planet"], []):
        d = far(p, s["u"] * w, s["v"] * w / 2)
        if d < p["r"] + 160: say(f"{p['id']} is {d:.0f} blocks from a crash site")
print(f"{len(built)} places, {sum(len(p['chests']) for p in built)} chests, {bad} bad")
sys.exit(bad > 0)
