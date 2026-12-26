#!/usr/bin/env python3
"""Writes radio, record player, instruments and records: blocks, items, recipes and prices in game/project/data/*.music.json.

The songs, stations and what an instrument plays are written by hand in data/music.json, every song there gets a record here.
Shapes: client/models_music.gd (furniture), client/tool_art.gd (instruments in the hand). Rules: server/part_music.gd and
CONTRACTS.md section 6. Ids and state names are in people's saves: never rename one.
After this: make_items.py --part music (pictures of the records), tools/bake_tools.sh (of the instruments), --selftest music.
"""
import json, pathlib

DATA = pathlib.Path(__file__).resolve().parents[2] / "game/project/data"
song = json.loads((DATA / "music.json").read_text())
blocks, items, recipes = [], [], []


def make(id, text, count=1):
    need = [{"item": w, "count": int(n)} for n, w in (q.split() for q in text.split(","))]
    recipes.append({"id": "music_" + id, "in": need, "out": {"item": id, "count": count}, "station": "crafting_table", "time": 0})


def piece(id, name, info, recipe, box, color, states, stats, **more):
    blocks.append({"id": id, "name": name, "shape": "model", "solid": True, "transparent": True, "light": 0, "color": color, "hardness": 0.6, "tool": "axe", "tier": 0,
                   "drops": [{"item": id, "count": 1, "chance": 1.0}], "piece": True, "model": id, "boxes": [box], "turns": 4, "use": "music", "states": states, **more})
    items.append({"id": id, "info": info, "type": "Music", "stats": [{"icon": i, "text": t} for i, t in stats]})
    make(id, recipe)


piece("radio", "Radio", "Four stations, on the air all day. Set it down, or hold it and right click into the air to carry the music with you.", "2 iron_ingot,1 copper_ingot,2 #planks",
      [2, 0, 5, 14, 9.6, 11], "#c8553d", [{"name": "playing", "model": "radio_on", "light": 4}], [("sound", "Four stations"), ("people", "Everybody near hears it")], hint="Choose a station", solid=False)
piece("record_player", "Record Player", "Plays the records you find, buy or swap with others.", "4 #planks,1 copper_ingot,1 gold_ingot",
      [1, 0, 1, 15, 8, 15], "#7b5234", [{"name": "loaded", "model": "record_player_loaded"}, {"name": "playing", "model": "record_player_on"}], [("sound", "Plays records")], hint="Play a record")

for id, name, info, recipe, color in (
        ("guitar", "Guitar", "Hold the right button to play. Look up for higher notes, down for lower ones. It always fits what others play around you.", "5 #planks,2 #wool,1 iron_ingot", "#c4772f"),
        ("flute", "Flute", "Hold the right button to play. Every look up or down is another note, so this one carries the melody.", "2 reeds,1 copper_ingot", "#d8a657"),
        ("hand_drum", "Hand Drum", "Hold the right button to play. Look down for a calm beat, up for a busy one.", "3 #planks,1 leather,1 #wool", "#b8603a")):
    items.append({"id": id, "name": name, "color": color, "icon": "generic", "stack": 1, "info": info, "type": "Instrument", "art": id, "instrument": True, "stats": [{"icon": "sound", "text": "Plays along with others"}]})
    make(id, recipe)

EASY = {"ember_road": "red_dye", "promenade": "blue_dye", "zero_gravity": "yellow_dye"}   # what everybody knows by heart can be pressed at home
for id, t in song["tunes"].items():
    st = next(s for s in song["stations"] if id in s["tunes"])
    items.append({"id": "record_" + id, "name": "Record: " + t["name"], "color": t["color"], "icon": "generic", "stack": 1, "type": "Record", "groups": ["records"],
                  "info": f"By {t['by']}. Put it on a record player." + ("" if id in EASY else " Found in old chests, or bought in taverns."), "stats": [{"icon": "sound", "text": st["name"]}]})
    if id in EASY:
        make("record_" + id, f"3 coal,1 {EASY[id]}")

for key, rows in (("blocks", blocks), ("items", items), ("recipes", recipes)):
    ids = [r["id"] for r in rows]
    assert len(ids) == len(set(ids)), ids
    (DATA / f"{key}.music.json").write_text('{"%s": [\n%s\n]}\n' % (key, ",\n".join(json.dumps(r, separators=(",", ":"), ensure_ascii=False) for r in rows)))
(DATA / "trade.music.json").write_text(json.dumps({"values": {"#records": 34}}) + "\n")
print(len(blocks), "blocks,", len(items), "items,", len(recipes), "recipes")
