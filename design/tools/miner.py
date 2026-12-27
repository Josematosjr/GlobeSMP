#!/usr/bin/env python3
"""Writes the miner's things: bench, rock finder, geodes and minerals, in game/project/data/*.miner.json.

What geodes hold, what levels do and what the rock finder hears is written by hand in data/miner.json. Shapes:
client/models_miner.gd. Rules: scripts/lode.gd, server/part_miner.gd and CONTRACTS.md section 6. Ids are in people's
saves: never rename one. After this: make_items.py --part miner (pictures), --selftest miner.
"""
import json, pathlib

DATA = pathlib.Path(__file__).resolve().parents[2] / "game/project/data"
lode = json.loads((DATA / "miner.json").read_text())
blocks, items, recipes, values = [], [], [], {}


def make(id, text):
    need = [{"item": w, "count": int(n)} for n, w in (q.split() for q in text.split(","))]
    recipes.append({"id": "miner_" + id, "in": need, "out": {"item": id, "count": 1}, "station": "crafting_table", "time": 0})


def piece(id, name, info, kind, box, color, stats, **more):
    blocks.append({"id": id, "name": name, "shape": "model", "solid": True, "transparent": True, "light": 0, "color": color, "hardness": 0.4, "tool": None, "tier": 0,
                   "drops": [{"item": id, "count": 1, "chance": 1.0}], "piece": True, "model": id, "boxes": [box], "turns": 4, **more})
    items.append({"id": id, "info": info, "type": kind, "stats": [{"icon": i, "text": t} for i, t in stats]})


piece("miners_bench", "Miner's Bench", "Cracks geodes, and gets more metal out of ore than a furnace. Press [key:RMB] with a geode or raw metal in your hand.", "Mining",
      [0.6, 0, 1.4, 15.4, 13.4, 14.6], "#8a6242", [("tool", "Opens geodes"), ("star", "%d raw metal and %d coal give %d ingots" % (lode["refine"]["ore"], lode["refine"]["coal"], lode["refine"]["ingots"]))],
      use="miner", hint="Miner's bench", hardness=1.0, tool="axe")
make("miners_bench", "4 #planks,3 #stones,2 iron_ingot")

items.append({"id": "rock_finder", "name": "Rock Finder", "color": "#d8a84e", "icon": "generic", "stack": 1, "durability": 320, "type": "Mining", "info": "[key:RMB] to listen into the rock. Ore close by answers with a light you can see through the stone. Better miners hear farther, and rarer things.",
              "stats": [{"icon": "tool", "text": "Shows ore through rock"}]})
make("rock_finder", "3 copper_ingot,1 iron_ingot,2 quartz")

GEODES = {"geode": ("Geode", "#8b8494", "Hidden in every kind of rock.", 14), "deep_geode": ("Deep Geode", "#5a5570", "Only from far below the ground.", 22), "star_geode": ("Star Geode", "#4c6a86", "Only from moons and asteroids.", 32)}
MINERALS = {   # name, color, box height, words, price
    "agate": ("Agate", "#d9825a", 9, "Rings in orange and white, no two alike.", 12), "pyrite": ("Pyrite", "#e0be58", 8, "Perfect cubes that nobody has cut. Many took it for gold.", 24),
    "azurite": ("Azurite", "#3f66d8", 9, "As blue as the deep sea. Few miners ever find one.", 80), "garnet": ("Garnet", "#b8324a", 8, "Dark red and heavy, from where the rock was once hot.", 18),
    "celestite": ("Celestite", "#a9d2f0", 10, "Pale blue like a morning sky.", 36), "dioptase": ("Dioptase", "#1fae88", 10, "Greener than any emerald, and much rarer.", 120),
    "pallasite": ("Pallasite", "#c9b85a", 8, "Iron from a broken world, with drops of green glass in it.", 26), "moldavite": ("Moldavite", "#5f9c4a", 10, "Glass that fell from the sky while it was still hot.", 52),
    "star_opal": ("Star Opal", "#d6c8f4", 9, "A little night sky with all its colors.", 170)}
for id, (name, color, info, price) in GEODES.items():
    items.append({"id": id, "name": name, "color": color, "icon": "generic", "stack": 99, "type": "Geode", "groups": ["geodes"], "info": info + " Open it at a miner's bench.", "stats": [{"icon": "star", "text": "A mineral inside, sometimes a gem"}]})
    values[id] = price
for id, (name, color, high, info, price) in MINERALS.items():
    rare = next(i for g in lode["geodes"].values() for i, m in enumerate(g["minerals"]) if m[0] == id)
    piece(id, name, info + " Looks good on a shelf.", "Mineral", [4, 0, 4, 12, high, 12], color, [("star", ["Common", "Uncommon", "Very rare"][rare]), ("tool", "From a " + next(GEODES[k][0].lower() for k, g in lode["geodes"].items() if any(m[0] == id for m in g["minerals"])))],
          solid=False, groups=["minerals"], hardness=0.1)
    values[id] = price

for key, rows in (("blocks", blocks), ("items", items), ("recipes", recipes)):
    ids = [r["id"] for r in rows]
    assert len(ids) == len(set(ids)), ids
    (DATA / f"{key}.miner.json").write_text('{"%s": [\n%s\n]}\n' % (key, ",\n".join(json.dumps(r, separators=(",", ":"), ensure_ascii=False) for r in rows)))
(DATA / "trade.miner.json").write_text(json.dumps({"values": values}) + "\n")
print(len(blocks), "blocks,", len(items), "items,", len(recipes), "recipes")
