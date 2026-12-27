#!/usr/bin/env python3
"""offices.py: the counters of Meridian's own buildings, copied from the places into data/jobs.json. Run it after baking one of them."""
import json, os, re
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../project/data")
REGION = {"earth": "Earth operations", "luna": "Moon operations", "oruna": "Oruna operations", "aeris": "Aeris operations"}
places = [p for w in ("earth", "worlds") for p in json.load(open(os.path.join(DATA, f"places.{w}.json")))["places"] if p.get("house", {}).get("what") == "meridian"]
path = os.path.join(DATA, "jobs.json")
text = open(path).read()
have = json.loads(text)["offices"]
for p in sorted(places, key=lambda p: p["id"]):
    h = p["house"]
    o = next((o for o in have if o.get("building") == p["id"] or ("by" in h and o.get("place") == h["by"])), None)
    if o is None:
        o = {"id": p["id"].split("_meridian_")[1], **({"place": h["by"]} if "by" in h else {}), "name": p["name"].replace("Meridian", "Meridian Transport"), "region": REGION.get(p["planet"], "Outer moon operations"), "text": p["text"]}
        if any(q["id"] == o["id"] for q in have): o["id"] = p["planet"] + "_" + o["id"]
        have.append(o)
    o.update(building=p["id"], desk=h["desk"], park=h["park"], look="none")
lines = ",\n".join("\t" + json.dumps(o, ensure_ascii=False) for o in have)
a = text.index('"offices": [')
open(path, "w").write(text[:a] + '"offices": [\n' + lines + text[text.index("\n]", a):])
print(len(have), "offices,", len(places), "with a building")
