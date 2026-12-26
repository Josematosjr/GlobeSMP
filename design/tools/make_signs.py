#!/usr/bin/env python3
"""Writes the signs people write on: blocks.signs.json, items.signs.json and recipes.signs.json in game/project/data.

Run it again after a new kind of planks was added. Shapes: game/project/scripts/client/models_signs.gd, limits and places of the
words: game/project/scripts/signs.gd. Signs with a picture for shops are make_market.py. Ids are in people's saves: never
rename or remove one."""
import json, pathlib

DATA = pathlib.Path(__file__).resolve().parents[2] / "game/project/data"
have = {}
for f in sorted(DATA.glob("blocks*.json")):
    for b in json.loads(f.read_text())["blocks"]:
        if b["id"].endswith("_planks"):
            have[b["id"]] = b


def lighter(h, k):
    return "#" + "".join("%02x" % round(v + (255 - v) * k) for v in (int(h[i:i + 2], 16) for i in (1, 3, 5)))


blocks, items, recipes = [], [], []
for planks, P in have.items():
    id, name = planks[:-7] + "_sign", P["name"].replace(" Planks", "") + " Sign"
    blocks.append({"id": id, "name": name, "shape": "model", "solid": False, "transparent": True, "light": 0, "color": P["color"], "tints": [lighter(P["color"], 0.12)], "hardness": 0.4, "tool": "axe", "tier": 0,
                   "drops": [{"item": id, "count": 1, "chance": 1.0}], "piece": True, "set": "signs", "use": "sign", "hint": "Write", "turns": 4, "wall": True, "hold": True, "eighths": True,
                   "model": "sign_post", "boxes": [[6.5, 0, 6.5, 9.5, 7, 9.5], [0.4, 6.9, 6.4, 15.6, 16, 9.6]],
                   "on": {"model": "sign_post_turned", "boxes": [[6.5, 0, 6.5, 9.5, 7, 9.5], [2, 6.9, 2, 14, 16, 14]]},
                   "flip": {"model": "sign_wall", "boxes": [[0.4, 3.4, 0, 15.6, 12.6, 2]]}})
    items.append({"id": id, "type": "Furniture", "family": "written_sign",
                  "info": "Write four lines for everybody to read, on both sides when it stands on the ground. A dye colours the words, lumite makes them glow."})
    recipes.append({"id": "signs_" + id, "in": [{"item": planks, "count": 6}, {"item": "stick", "count": 1}], "out": {"item": id, "count": 3}, "station": "crafting_table", "time": 0, "family": "written_sign"})

for kind, rows in (("blocks", blocks), ("items", items), ("recipes", recipes)):
    (DATA / f"{kind}.signs.json").write_text('{"%s": [\n%s\n]}\n' % (kind, ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows)))
print(len(blocks), "signs")
