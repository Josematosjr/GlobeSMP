#!/usr/bin/env python3
"""Writes the furniture collection: blocks.home.json, items.home.json and recipes.home.json in game/project/data.

Run it again after blocks, wools or planks were added: every kind of planks gets a door, a chair and so on, every
colour of wool a sofa, a bed and a rug. Shapes are drawn in game/project/scripts/client/models_home.gd, the words
used here are explained in game/project/scripts/pieces.gd. Ids are in people's saves: never rename or remove one.
"""
import json, pathlib

DATA = pathlib.Path(__file__).resolve().parents[2] / "game/project/data"


def read(kind, key):
    out = []
    for f in sorted(DATA.glob(kind + "*.json")):
        if ".home." not in f.name:
            out += json.loads(f.read_text())[key]
    return out


have = {b["id"]: b for b in read("blocks", "blocks")}
old_items = {i["id"]: i for i in read("items", "items")}
things = set(have) | set(old_items)
blocks, items, recipes = [], [], []

RIGHT, LEFT, ABOVE, BELOW, FRONT, BACK = 1, 2, 4, 8, 16, 32
COLOURS = {  # wool id -> name, cloth colour
    "wool": ("white", "White", "#e6e2da"), "light_grey_wool": ("light_grey", "Light Grey", "#a9adb5"), "grey_wool": ("grey", "Grey", "#5c606c"),
    "black_wool": ("black", "Black", "#2b2c36"), "brown_wool": ("brown", "Brown", "#7a5136"), "red_wool": ("red", "Red", "#b8403c"),
    "orange_wool": ("orange", "Orange", "#de7a30"), "yellow_wool": ("yellow", "Yellow", "#e6b942"), "lime_wool": ("lime", "Lime", "#8cc04a"),
    "green_wool": ("green", "Green", "#4d8449"), "cyan_wool": ("cyan", "Cyan", "#36949c"), "light_blue_wool": ("light_blue", "Light Blue", "#77b4de"),
    "blue_wool": ("blue", "Blue", "#365fa6"), "purple_wool": ("purple", "Purple", "#74509e"), "magenta_wool": ("magenta", "Magenta", "#b84f9c"),
    "pink_wool": ("pink", "Pink", "#e294ae"),
}


def hexed(c):
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in c)


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def lighter(h, k):
    return hexed([v + (255 - v) * k for v in rgb(h)])


def piece(id, name, info, recipe, *, boxes, color="#b08350", tool="axe", hard=1.0, tier=0, count=1, station="crafting_table", stats=None, group=None, solid=True, **more):
    b = {"id": id, "name": name, "shape": "model", "solid": solid, "transparent": True, "light": 0, "color": color, "hardness": hard, "tool": tool, "tier": tier,
         "drops": [{"item": id, "count": 1, "chance": 1.0}], "piece": True}
    if "hint" not in more and more.get("use") in HINTS:
        b["hint"] = HINTS[more["use"]]
    if not more.get("cut"):
        b.setdefault("model", id)
    b["boxes"] = boxes
    b.update(more)
    if b.get("cut"):
        b.pop("model", None)
    blocks.append(b)
    kind = "Door" if b.get("use") == "door" and group != "curtain" else ("Building piece" if b.get("cut") or group in ("fence", "wall", "ladder", "pane") else "Furniture")
    it = {"id": id, "info": info, "type": kind}
    if stats:
        it["stats"] = [{"icon": i, "text": t} for i, t in stats]
    if group:
        it["family"] = group
    items.append(it)
    make(id, recipe, count, station, group)


def make(id, recipe, count=1, station="crafting_table", group=None, suffix=""):
    """recipe: "4 #planks, 2 stick". Left out when something in it does not exist yet."""
    if not recipe:
        return
    need = []
    for part in recipe.split(","):
        n, what = part.split()
        if not what.startswith("#") and what not in things and what not in [b["id"] for b in blocks]:
            print("no recipe for", id, "yet:", what)
            return
        need.append({"item": what, "count": int(n)})
    r = {"id": "home_" + id + suffix, "in": need, "out": {"item": id, "count": count}, "station": station, "time": 0}
    if group:
        r["family"] = group
    recipes.append(r)


HINTS = {"seat": "Sit down", "door": "Open", "lamp": "Switch on", "piano": "Play", "telescope": "Look through", "games": "Play", "read": "Read", "fish": "Feed the fish", "plush": "Squeeze"}
FULL = [0, 0, 0, 16, 16, 16]
WALL = {"wall": True, "turns": 4}

# ------------------------------------------------------------------ one of each kind of wood
WOODS = [b[:-7] for b in have if b.endswith("_planks")]
for w in WOODS:
    P = have[w + "_planks"]
    name, col, pl = P["name"].replace(" Planks", ""), P["color"], w + "_planks"
    t = {"tints": [lighter(col, 0.12)], "color": col}
    piece(w + "_chair", name + " Chair", "A chair with a soft seat. Sit down with a right click.", f"4 {pl},1 #wool", boxes=[[2, 0, 2, 14, 9, 14], [2, 9, 2, 14, 19.5, 4]],
          model="chair", turns=4, seat=[[8, 9, 9]], use="seat", stats=[("seat", "Seats 1")], group="chair", **t)
    piece(w + "_table", name + " Table", "Tables next to each other become one long table.", f"3 {pl},2 stick", boxes=[[0, 13.8, 0, 16, 16, 16], [1, 0, 1, 3.4, 13, 3.4, 0, LEFT | BACK], [12.6, 0, 1, 15, 13, 3.4, 0, RIGHT | BACK],
          [1, 0, 12.6, 3.4, 13, 15, 0, LEFT | FRONT], [12.6, 0, 12.6, 15, 13, 15, 0, RIGHT | FRONT]], model="table", join="table", group="table", **t)
    closed, opened = [0, 0, 13, 16, 16, 16], [0, 0, 0, 3, 16, 16]
    right = [13, 0, 0, 16, 16, 16]
    piece(w + "_door", name + " Door", "Opens with a right click. Two side by side open together.", f"6 {pl},1 stick", count=3, boxes=[closed], model="door", turns=4, hinge=True, use="door", dim=True, **{"pass": True},
          cells=[{}, {"at": [0, 1, 0], "model": ""}], on={"boxes": [opened], "model": "door_open", "dim": False, "cells": [{}, {"model": ""}]}, flip={"model": "door_right", "cells": [{}, {"model": ""}]},
          both={"boxes": [right], "model": "door_right_open", "cells": [{}, {"model": ""}]}, stats=[("box", "2 blocks high")], group="door", **t)
    piece(w + "_trapdoor", name + " Trapdoor", "A hatch for floors and ceilings.", f"3 {pl}", count=2, boxes=[[0, 0, 0, 16, 3, 16]], model="trapdoor", turns=4, halves=True, use="door", dim=True, step=True, **{"pass": True},
          on={"boxes": [[0, 0, 0, 16, 16, 3]], "model": "trapdoor_open", "dim": False}, flip={"boxes": [[0, 13, 0, 16, 16, 16]], "model": "trapdoor_high"}, both={"boxes": [[0, 0, 0, 16, 16, 3]], "model": "trapdoor_open"}, group="trapdoor", **t)
    rail = [[10, 5, 7, 16, 24, 9, RIGHT], [0, 5, 7, 6, 24, 9, LEFT], [7, 5, 10, 9, 24, 16, FRONT], [7, 5, 0, 9, 24, 6, BACK]]
    piece(w + "_fence", name + " Fence", "Too high to jump over. Animals stay inside.", f"2 {pl},2 stick", count=3, boxes=[[6, 0, 6, 10, 24, 10]] + rail, model="fence", join="fence", join_solid=True, tall=True, group="fence", **t)
    piece(w + "_gate", name + " Gate", "A gate for fences. Opens with a right click.", f"1 {pl},4 stick", boxes=[[0, 3, 7, 16, 24, 9]], model="gate", turns=4, join="fence", use="door", tall=True, **{"pass": True},
          on={"boxes": [[0, 3, 0, 2, 16, 9], [14, 3, 0, 16, 16, 9]], "model": "gate_open"}, group="gate", **t)
    piece(w + "_ladder", name + " Ladder", "Walk against it to climb, crouch to hold on.", f"4 stick,1 {pl}", count=4, boxes=[[1, 0, 0, 15, 16, 2]], model="ladder", climb=True, hard=0.4, group="ladder", **WALL, **t)

# ------------------------------------------------------------------ stairs, slabs and walls, in the pictures of the block
CUT = [w + "_planks" for w in WOODS] + ["cobblestone", "stone_bricks", "brick_block", "violet_bricks", "violet_cobble", "sandstone", "sandstone_bricks", "red_sandstone", "red_sandstone_bricks", "polished_granite", "granite_bricks",
       "marble", "polished_marble", "marble_bricks", "polished_basalt", "basalt_bricks", "polished_limestone", "limestone_bricks", "polished_slate", "slate_bricks", "polished_hexstone", "hexstone_bricks", "polished_moonstone",
       "moonstone_bricks", "ash_rock_bricks", "rime_rock_bricks", "ochre_bricks", "plum_bricks", "mossy_bricks", "mossy_cobblestone", "obsidian_tiles", "ice_bricks", "red_roof", "blue_roof", "green_roof", "slate_roof", "thatch",
       "metal_panel", "hull_panel", "metal_grate"]
CUT += [i for i, b in have.items() if i not in CUT and b.get("shape", "cube") == "cube" and "turns" not in b and (  # building blocks that came later
    i.endswith(("_bricks", "_concrete", "_tiles", "_roof")) or i.startswith("polished_")
    or i in ("quartz_block", "terracotta", "smooth_stone", "smooth_sandstone", "copper_roof", "corrugated_metal", "parquet"))]
WALLS = ["cobblestone", "mossy_cobblestone", "stone_bricks", "brick_block", "violet_bricks", "sandstone_bricks", "marble_bricks", "basalt_bricks", "slate_bricks", "hexstone_bricks", "moonstone_bricks"]
for c in CUT:
    if c not in have:
        continue
    B = have[c]
    root = {"brick_block": "brick", "cobblestone": "cobblestone"}.get(c, c[:-7] if c.endswith("_planks") else c[:-1] if c.endswith("bricks") else c)
    name = {"brick_block": "Brick"}.get(c, B["name"][:-7] if c.endswith("_planks") else B["name"][:-1] if c.endswith("bricks") else B["name"])
    same = dict(color=B["color"], tool=B["tool"], hard=B["hardness"], tier=B["tier"], cut=c, step=True, dim=not B["transparent"])
    piece(root + "_stairs", name + " Stairs", "Walk up without jumping. Aim at the upper half of a wall to turn them over.", f"6 {c}", count=6, boxes=[[0, 0, 0, 16, 8, 16], [0, 8, 0, 16, 16, 8]], turns=4, halves=True,
          flip={"boxes": [[0, 8, 0, 16, 16, 16], [0, 0, 0, 16, 8, 8]]}, group="stairs", **same)
    piece(root + "_slab", name + " Slab", "Half a block. Two of them make a whole one.", f"3 {c}", count=6, boxes=[[0, 0, 0, 16, 8, 16]], halves=True, slab=True, flip={"boxes": [[0, 8, 0, 16, 16, 16]]}, group="slab", **same)
    if c in WALLS:
        same.update(step=False, dim=False)
        piece(root + "_wall", name + " Wall", "A low wall that joins its neighbours. Too high to jump over.", f"4 {c}", count=4, boxes=[[4, 0, 4, 12, 16, 12], [12, 0, 5, 16, 13, 11, RIGHT], [0, 0, 5, 4, 13, 11, LEFT], [5, 0, 12, 11, 13, 16, FRONT], [5, 0, 0, 11, 13, 4, BACK]],
              join="wall", join_solid=True, tall=True, group="wall", **same)

# ------------------------------------------------------------------ one in each colour
for wool, (c, name, col) in COLOURS.items():
    if wool not in have:
        continue
    t = {"tints": [col], "color": col, "dye": c, "tool": None}
    piece(c + "_sofa", name + " Sofa", "Put several in a row for a longer one. Sit down with a right click.", f"3 {wool},3 #planks", boxes=[[0, 2, 1, 16, 9, 15], [0, 9, 0, 16, 16.5, 4.6], [0, 9, 1, 3, 11.6, 15, 0, LEFT], [13, 9, 1, 16, 11.6, 15, 0, RIGHT]],
          model="sofa", turns=4, join="sofa", join_turn=True, use="seat", seat=[[8, 9, 9.5]], stats=[("seat", "Seats 1")], group="sofa", **t)
    piece(c + "_armchair", name + " Armchair", "The softest seat on any world.", f"4 {wool},2 #planks", boxes=[[0.6, 0, 0.6, 15.4, 9, 15], [0.6, 9, 0.6, 15.4, 17, 4.6], [0.2, 9, 1.6, 3.2, 11, 14.8], [12.8, 9, 1.6, 15.8, 11, 14.8]],
          model="armchair", turns=4, use="seat", seat=[[8, 9, 9.5]], stats=[("seat", "Seats 1")], group="armchair", **t)
    piece(c + "_bed", name + " Bed", "Right click to lie down. You come back here after an accident, for as long as the bed stands.", f"3 {wool},3 #planks", boxes=[[0, 0, 0, 16, 9.6, 16]],
          model="bed", turns=4, use="bed", cells=[{}, {"at": [0, 0, -1], "model": "", "boxes": [[0, 0, 0, 16, 10, 16], [0, 10, 0, 16, 15.4, 2.4]]}], seat=[[8, 10, 8]], stats=[("bed", "You come back here"), ("box", "2 blocks long")], group="bed", **t)
    piece(c + "_rug", name + " Rug", "Lies on the floor and joins its neighbours.", f"2 {wool}", count=4, boxes=[[0, 0, 0, 16, 0.8, 16]], model="rug", join="rug", thin=True, step=True, hard=0.2, group="rug", **t)
    piece(c + "_curtain", name + " Curtain", "Opens with a right click. Hang one under the other for tall windows.", f"2 {wool},1 stick", count=3, boxes=[[0, 0, 0, 16, 16, 2.4]], model="curtain", join="curtain", join_turn=True, use="door", hush=True, solid=False,
          on={"model": "curtain_open"}, hard=0.2, group="curtain", **WALL, **t)

# ------------------------------------------------------------------ the rest
SEAT1 = [("seat", "Seats 1")]


def box_of(n):
    return {"use": "chest", "slots": n, "stats": [("box", f"{n} slots")]}


def lock(kind, n, says):  # a chest with a lock: who may open it is decided in scripts/access.gd
    return {"use": "chest", "lock": kind, "slots": n, "stats": [("box", f"{n} slots"), ("hands", says)]}


def closet(n):  # storage where one also changes clothes, see scripts/wear.gd
    return {**box_of(n), "stats": [("box", f"{n} slots"), ("bag", "Change your clothes here")]}


def lamp(id, name, info, recipe, light, **k):
    piece(id, name, info + " Right click switches it on and off.", recipe, use="lamp", on={"light": light, "model": id + "_on", "hint": "Switch off"}, stats=[("light", "Gives bright light when it is on" if light > 10 else "Gives some light when it is on")], **k)


piece("bar_stool", "Bar Stool", "Goes well with a kitchen counter.", "2 #planks,1 iron_ingot,1 #wool", boxes=[[3, 0, 3, 13, 13.6, 13]], use="seat", seat=[[8, 13.6, 8]], stats=SEAT1)
piece("bench", "Bench", "Put several in a row for a longer one.", "4 #planks,1 iron_ingot", count=2, boxes=[[0, 0, 2, 16, 8, 13], [0, 8, 1.4, 16, 17, 3]], turns=4, join="bench", join_turn=True, use="seat", seat=[[8, 8, 9]], stats=SEAT1)
piece("office_chair", "Pilot's Chair", "Comes out of the same workshop as the seats of the ships.", "2 iron_ingot,2 #wool,1 rubber", boxes=[[2, 0, 2, 14, 9.8, 14], [3, 9.8, 1.8, 13, 21, 4]], turns=4, use="seat", seat=[[8, 9.8, 9]], stats=SEAT1, tool=None, color="#d6d2cc")
piece("coffee_table", "Coffee Table", "A low table for in front of the sofa.", "4 #planks,1 iron_ingot", boxes=[[0.4, 0, 2, 15.6, 7.2, 14]], turns=4)
piece("round_table", "Round Table", "A small table on one foot.", "2 iron_ingot,1 polished_marble", boxes=[[0.4, 14, 0.4, 15.6, 16, 15.6], [3, 0, 3, 13, 1.2, 13], [6.7, 1.2, 6.7, 9.3, 14, 9.3]], color="#eceae4", tool="pickaxe")
TOP = [[0, 9.4, 0, 16, 11.8, 16]]
piece("game_table", "Game Table", "Sit down with others and play cards. Stools come with whoever joins. Two by two blocks.", "8 #planks,1 #wool,1 torch,2 iron_ingot", boxes=TOP + [[8, 0, 8, 16, 9.4, 16]], use="games", light=11,
      cells=[{}, {"at": [1, 0, 0], "model": "", "light": 0, "boxes": TOP + [[0, 0, 8, 8, 9.4, 16]]}, {"at": [0, 0, 1], "model": "", "light": 0, "boxes": TOP + [[8, 0, 0, 16, 9.4, 8]]}, {"at": [1, 0, 1], "model": "", "light": 0, "boxes": TOP + [[0, 0, 0, 8, 9.4, 8]]}],
      stats=[("seat", "Up to 6 players"), ("box", "2 by 2 blocks"), ("light", "Light 11")])
piece("desk", "Desk", "With drawers and a screen. Two blocks wide.", "6 #planks,1 circuit,1 glass", boxes=[[0, 14, 0.6, 16, 16, 15.4], [1, 0, 1.6, 2.6, 12.6, 14.4], [7.5, 16, 4.6, 16, 24.4, 5.6]], turns=4, light=5,
      cells=[{}, {"at": [1, 0, 0], "model": "", "light": 0, "boxes": [[0, 14, 0.6, 16, 16, 15.4], [5, 0, 1.4, 15, 12.6, 14.4], [0, 16, 4.6, 4.5, 24.4, 5.6]]}], stats=[("box", "2 blocks wide"), ("light", "Light 5")])
piece("bed", "Camp Bed", "Right click to lie down. You come back here after an accident, for as long as the bed stands.", None, boxes=[[0, 0, 0, 16, 7.5, 16]], model="cot", tints=["#c94a4a"], color="#c94a4a", turns=4, use="bed", tool=None, hard=0.4, seat=[[8, 7.5, 8]], stats=[("bed", "You come back here")])

piece("nightstand", "Nightstand", "Two small drawers beside the bed.", "4 #planks,1 copper_ingot", boxes=[[0.5, 0, 0.5, 15.5, 16, 14.8]], turns=4, **box_of(9))
piece("dresser", "Dresser", "Three wide drawers.", "6 #planks,1 copper_ingot", boxes=[[0, 0, 0, 16, 16, 15]], turns=4, **box_of(18))
piece("wardrobe", "Wardrobe", "Room for every suit and helmet. Two blocks high.", "8 #planks,1 copper_ingot", boxes=[[0, 0, 0, 16, 16, 15]], turns=4, cells=[{}, {"at": [0, 1, 0], "model": ""}], dress=True, **closet(36))
piece("mirror_wardrobe", "Mirror Wardrobe", "Sliding mirror doors with light above. Two blocks wide and two high.", "8 #planks,4 glass,2 iron_ingot,1 torch", boxes=[[0, 0, 0, 16, 16, 15]], turns=4, light=7, cells=[{}, {"at": [1, 0, 0], "model": "", "light": 0}, {"at": [0, 1, 0], "model": "", "light": 0}, {"at": [1, 1, 0], "model": "", "light": 0}], color="#d6d2cc", dress=True, **closet(54))
piece("armoire", "Armoire", "An old one with carved doors and brass feet. Two blocks high.", "8 #planks,2 gold_ingot", boxes=[[0, 0, 0, 16, 16, 15]], turns=4, cells=[{}, {"at": [0, 1, 0], "model": ""}], color="#7b5234", dress=True, **closet(36))
piece("open_closet", "Walk-in Closet", "Everything in sight: coats, shelves, shoes. Two blocks wide and two high.", "8 #planks,3 #wool,2 iron_ingot,1 torch", boxes=[[0, 0, 0, 16, 16, 14]], turns=4, light=8, cells=[{}, {"at": [1, 0, 0], "model": "", "light": 0}, {"at": [0, 1, 0], "model": "", "light": 0}, {"at": [1, 1, 0], "model": "", "light": 0}], dress=True, **closet(54))
piece("suit_locker", "Suit Locker", "From the changing rooms of the station. Two blocks high.", "5 iron_ingot,2 aluminium_ingot,1 glass,1 circuit", boxes=[[0.2, 0, 0, 15.8, 16, 15]], turns=4, light=8, cells=[{}, {"at": [0, 1, 0], "model": "", "light": 0}], color="#d6d2cc", tool="pickaxe", hard=1.5, dress=True, **closet(36))
piece("clothes_rail", "Clothes Rail", "A wardrobe without walls, on wheels. Two blocks high.", "3 iron_ingot,2 #wool", boxes=[[0.4, 0, 3, 15.6, 16, 13]], turns=4, cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[0.4, 0, 5, 15.6, 11, 11]]}], color="#4a4854", tool="pickaxe", hard=0.6, dress=True, **closet(18))
piece("vanity_table", "Vanity Table", "A mirror with lights around it and a drawer below.", "4 #planks,2 glass,1 copper_ingot,1 torch", boxes=[[0, 0, 1, 16, 12, 15]], turns=4, light=9, cells=[{}, {"at": [0, 1, 0], "model": "", "light": 0, "boxes": [[1.4, 0, 1, 14.6, 13, 3]], "solid": False}], color="#eceae4", **box_of(9))
piece("standing_mirror", "Standing Mirror", "Shows you from head to toe. Two blocks high.", "2 glass,2 #planks,1 copper_ingot", boxes=[[2, 0, 4, 14, 16, 12]], turns=4, cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[2, 0, 5, 14, 14, 10]]}], hard=0.5)
piece("wall_mirror", "Wall Mirror", "A round mirror for the hall.", "1 glass,1 copper_ingot", boxes=[[1.6, 1.6, 0, 14.4, 14.4, 1.4]], solid=False, color="#cf9d45", tool=None, hard=0.2, **WALL)
piece("locker", "Locker", "Steel storage from the hangar. Two blocks high.", "5 iron_ingot", boxes=[[0.4, 0, 0.4, 15.6, 16, 15]], turns=4, cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[0.4, 0, 0.4, 15.6, 15.4, 15]]}], color="#d6d2cc", tool="pickaxe", hard=1.5, **box_of(36))
piece("bookcase", "Bookcase", "Shelves full of books. Two blocks high.", "6 #planks,3 book", boxes=[[0, 0, 0, 16, 16, 8]], turns=4, cells=[{}, {"at": [0, 1, 0], "model": ""}], **box_of(18))
piece("wall_shelf", "Wall Shelf", "Hangs on a wall and holds a few things.", "3 #planks,1 iron_ingot", count=2, boxes=[[0, 4.4, 0, 16, 13.6, 6.4]], solid=False, **WALL, **box_of(9))

piece("kitchen_counter", "Kitchen Counter", "Cupboard below, worktop above.", "2 iron_ingot,2 #planks,1 polished_marble", count=2, boxes=[FULL], turns=4, color="#d6d2cc", **box_of(18))
piece("kitchen_sink", "Kitchen Sink", "Running water at home.", "3 iron_ingot,2 #planks,1 polished_marble", boxes=[[0, 0, 0, 16, 16, 16]], turns=4, color="#d6d2cc")
piece("stove", "Stove", "Cooks and smelts like a furnace.", "4 iron_ingot,1 furnace", boxes=[FULL], turns=4, use="furnace", on={"light": 9, "model": "stove_lit"}, color="#d6d2cc", tool="pickaxe", hard=1.8, stats=[("fuel", "Works like a furnace")])
piece("fridge", "Fridge", "Keeps the food together. Two blocks high.", "5 iron_ingot,1 copper_ingot", boxes=[[0.4, 0, 0, 15.6, 16, 16]], turns=4, cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[0.4, 0, 0, 15.6, 15.4, 16]]}], color="#eceae4", tool="pickaxe", hard=1.5, **box_of(27))
piece("wall_cabinet", "Wall Cabinet", "Hangs above the counter and lights it.", "2 iron_ingot,2 #planks", count=2, boxes=[[0, 2, 0, 16, 16, 7.4]], light=6, color="#d6d2cc", **WALL, **box_of(18))

piece("bathtub", "Bathtub", "A warm bath after a long flight. Two blocks wide.", "4 iron_ingot,3 polished_marble,1 copper_ingot", boxes=[[0.2, 0, 0.6, 16, 7, 15.4], [0.2, 7, 0.6, 16, 11, 3], [0.2, 7, 13, 16, 11, 15.4], [0.2, 7, 0.6, 2.6, 11, 15.4]], turns=4, use="seat", seat=[[12, 5, 8]],
      cells=[{}, {"at": [1, 0, 0], "model": "", "boxes": [[0, 0, 0.6, 15.8, 7, 15.4], [0, 7, 0.6, 15.8, 11, 3], [0, 7, 13, 15.8, 11, 15.4], [13.4, 7, 0.6, 15.8, 11, 15.4]]}], color="#eceae4", tool="pickaxe", stats=SEAT1 + [("box", "2 blocks wide")])
piece("toilet", "Toilet", "Every base needs one.", "3 polished_marble,1 iron_ingot", boxes=[[3, 0, 3, 13, 9.4, 15], [2, 7, 0, 14, 17.4, 4]], turns=4, use="seat", seat=[[8, 9.4, 9]], color="#eceae4", tool="pickaxe", stats=SEAT1)
piece("basin", "Wash Basin", "For clean hands.", "2 polished_marble,1 copper_ingot", boxes=[[1, 10, 0, 15, 14, 13], [6, 0, 2, 10, 10, 6]], turns=4, color="#eceae4", tool="pickaxe")
piece("mirror", "Mirror", "With a small light above it.", "2 glass,1 #planks,1 iron_ingot", boxes=[[1.4, 0.6, 0, 14.6, 15.4, 1.2]], solid=False, light=7, color="#7fa4b8", **WALL)

lamp("floor_lamp", "Floor Lamp", "Stands beside the sofa.", "2 copper_ingot,1 torch,1 #wool", 14, boxes=[[4, 0, 4, 12, 1.2, 12], [7, 1.2, 7, 9, 16, 9]], cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[2.6, 5.6, 2.6, 13.4, 13, 13.4], [7, 0, 7, 9, 5.6, 9]]}], color="#cf9d45", tool=None)
blocks[-1]["on"]["cells"] = [{"light": 0}, {"model": ""}]
lamp("table_lamp", "Table Lamp", "Small and warm.", "1 copper_ingot,1 torch,1 #wool", 12, boxes=[[3.6, 0, 3.6, 12.4, 11.6, 12.4]], color="#cf9d45", tool=None)
lamp("pendant_lamp", "Pendant Lamp", "Hangs from the ceiling.", "1 iron_ingot,1 torch", 14, boxes=[[2, 2.4, 2, 14, 16, 14]], solid=False, color="#4a4854", tool=None)
lamp("wall_lamp", "Wall Lamp", "For walls inside and outside.", "1 iron_ingot,1 torch,1 glass", 13, count=2, boxes=[[5.3, 4, 0, 10.7, 13.4, 7.1]], solid=False, color="#4a4854", tool=None, **WALL)
lamp("ceiling_light", "Ceiling Light", "Bright white light from the ships.", "1 aluminium_ingot,1 torch,1 glass", 15, count=2, boxes=[[1, 13.8, 1, 15, 16, 15]], solid=False, color="#d6d2cc", tool=None)
lamp("chandelier", "Chandelier", "Six candles for a big hall.", "3 gold_ingot,3 torch", 15, boxes=[[1.5, 4.6, 1.5, 14.5, 16, 14.5]], solid=False, color="#cf9d45", tool=None)
lamp("fireplace", "Fireplace", "Warm light for the living room.", "4 brick_block,2 #logs,1 torch", 14, boxes=[[0, 0, 0, 16, 2, 15.6], [0, 2, 0, 3, 14, 13], [13, 2, 0, 16, 14, 13], [3, 2, 0, 13, 14, 2], [0, 14, 0, 16, 16, 14]], turns=4, color="#7d7a80", tool="pickaxe", hard=1.5)
lamp("fire_pit", "Fire Pit", "A camp fire in a ring of stones.", "4 #stones,2 #logs", 14, boxes=[[0.4, 0, 0.4, 15.6, 4, 15.6]], color="#7d7a80", tool="pickaxe")
piece("fairy_lights", "Fairy Lights", "Small coloured lights along a wall.", "1 copper_ingot,1 glass,1 torch", count=6, boxes=[[0, 7, 0, 16, 14.4, 1]], solid=False, light=9, color="#ffb84c", tool=None, hard=0.1, stats=[("light", "Light 9")], **WALL)

piece("potted_plant", "Potted Plant", "Never needs water.", "2 clay_brick,1 #plants", boxes=[[3, 0, 3, 13, 12, 13]], solid=False, color="#5b9a4a", tool=None, hard=0.2)
piece("tall_plant", "Tall Plant", "A small tree for indoors. Two blocks high.", "3 clay_brick,2 #plants", boxes=[[3.4, 0, 3.4, 12.6, 7.4, 12.6], [7, 7.4, 7, 9, 16, 9]], cells=[{}, {"at": [0, 1, 0], "model": "", "solid": False, "boxes": [[2, 0, 2, 14, 13, 14]]}], color="#5b9a4a", tool=None, hard=0.2)
piece("hanging_plant", "Hanging Plant", "Hangs from the ceiling.", "1 clay_brick,1 #plants,1 stick", boxes=[[3, 2, 3, 13, 16, 13]], solid=False, color="#5b9a4a", tool=None, hard=0.2)
piece("vase", "Vase of Flowers", "Three flowers that stay fresh.", "2 clay_brick,1 #flowers", boxes=[[4.5, 0, 4.5, 11.5, 15.6, 11.5]], solid=False, color="#3f6ea8", tool=None, hard=0.1)
for p, n in [("planet", "Blue World"), ("mountains", "Evening Peaks"), ("ship", "First Flight"), ("abstract", "Five Shapes")]:
    piece("picture_" + p, f'Picture "{n}"', "Hang it on a wall.", "2 stick,1 paper,1 #dyes", boxes=[[0.6, 1.4, 0, 15.4, 14.6, 1.2]], solid=False, color="#7b5234", tool=None, hard=0.1, group="picture", **WALL)
piece("wall_clock", "Wall Clock", "Shows the time of day where it hangs.", "2 iron_ingot,1 circuit", boxes=[[2, 2, 0, 14, 14, 1.8]], solid=False, color="#eceae4", tool=None, hard=0.3, use="clock", hint="What time is it?", stats=[("time", "Shows the time")], **WALL)
piece("desk_globe", "Globe", "The world on a stand.", "2 clay_brick,1 copper_ingot,1 #dyes", boxes=[[4, 0, 4, 12.6, 12.2, 12]], solid=False, color="#3d7fc0", tool=None, hard=0.2)
piece("holo_globe", "Hologram", "A planet made of light.", "1 circuit,2 aluminium_ingot,1 glass", boxes=[[1.6, 0, 1.6, 14.4, 2.6, 14.4], [2.6, 5, 2.6, 13.4, 14, 13.4, 0, 0, 0]], light=10, color="#4fa8ff", tool="pickaxe", stats=[("light", "Light 10")])
piece("wall_screen", "Wall Screen", "Shows how the base is doing.", "1 circuit,1 glass,2 aluminium_ingot", boxes=[[0, 1, 0, 16, 15, 1.6]], solid=False, light=8, color="#23222c", tool="pickaxe", stats=[("light", "Light 8")], **WALL)
piece("book_stack", "Stack of Books", "Three of them. Right click to read.", "3 book", boxes=[[4, 0, 5, 12, 4.5, 11]], turns=4, solid=False, color="#3f6ea8", tool=None, hard=0.1)
piece("tea_set", "Tea Set", "Tea for three.", "3 clay_brick,1 #planks", boxes=[[1.6, 0, 3.6, 14.4, 5.2, 12.4]], turns=4, solid=False, color="#eceae4", tool=None, hard=0.1)
piece("piano", "Piano", "Right click plays a note. Look left or right for lower or higher ones.", "8 #planks,2 gold_ingot,1 #wool", boxes=[[0, 0, 0, 16, 21, 8], [0, 9.4, 8, 16, 12.4, 14]], turns=4, use="piano", cells=[{}, {"at": [1, 0, 0], "model": ""}], color="#23222c", stats=[("box", "2 blocks wide")])
piece("telescope", "Telescope", "Right click to look through it.", "2 copper_ingot,2 glass,2 stick", boxes=[[2, 0, 2, 14, 16, 14]], turns=4, use="telescope", color="#d6d2cc", tool=None, solid=False)
piece("arcade", "Arcade Machine", "Plays one very old game. Two blocks high.", "2 circuit,1 glass,3 iron_ingot", boxes=[[0.2, 0, 0.2, 15.8, 16, 14]], turns=4, light=6, cells=[{}, {"at": [0, 1, 0], "model": "", "light": 8, "boxes": [[0.2, 0, 0.2, 15.8, 14, 9.4]]}], color="#23222c", tool="pickaxe", stats=[("light", "Light 8")])
piece("aquarium", "Aquarium", "Three fish that are always hungry. Right click to feed them.", "3 glass,1 sand,1 #planks", boxes=[[0, 0, 2, 16, 14, 14]], turns=4, light=9, color="#3d7fc0", tool=None, stats=[("light", "Light 9")])
piece("trophy", "Trophy", "For whoever got there first.", "3 gold_ingot", boxes=[[3.6, 0, 5, 12.4, 9.2, 11]], turns=4, solid=False, color="#cf9d45", tool=None, hard=0.2)

# doors and rails of metal and glass
two = dict(turns=4, hinge=True, use="door", **{"pass": True})
for id, name, info, rec, col, dim in [("glass_door", "Glass Door", "Lets the light in.", "4 glass,2 iron_ingot", "#2d5266", False), ("iron_door", "Steel Door", "Heavy, with a small window.", "6 iron_ingot", "#d6d2cc", True)]:
    piece(id, name, info + " Two side by side open together.", rec, count=2, boxes=[[0, 0, 13, 16, 16, 16]], cells=[{}, {"at": [0, 1, 0], "model": ""}], dim=dim, color=col, tool="pickaxe", hard=1.2,
          on={"boxes": [[0, 0, 0, 3, 16, 16]], "model": id + "_open", "dim": False, "cells": [{}, {"model": ""}]}, flip={"model": id + "_right", "cells": [{}, {"model": ""}]},
          both={"boxes": [[13, 0, 0, 16, 16, 16]], "model": id + "_right_open", "cells": [{}, {"model": ""}]}, stats=[("box", "2 blocks high")], **two)
side, other = [[0, 0, 4, 2, 16, 12]], [[14, 0, 4, 16, 16, 12]]
top = lambda b: b + [[0, 14, 4, 16, 16, 12]]
piece("hull_door", "Sliding Hull Door", "The door of the ships. Two blocks wide and two high.", "6 iron_ingot,1 circuit,1 glass", boxes=[[0, 0, 4, 16, 16, 12]], turns=4, use="door", dim=True, color="#d6d2cc", tool="pickaxe", hard=1.5, **{"pass": True},
      cells=[{}, {"at": [1, 0, 0], "model": ""}, {"at": [0, 1, 0], "model": ""}, {"at": [1, 1, 0], "model": ""}],
      on={"model": "hull_door_open", "dim": False, "cells": [{"boxes": side}, {"model": "", "boxes": other}, {"model": "", "boxes": top(side)}, {"model": "", "boxes": top(other)}]}, stats=[("box", "2 by 2 blocks")])
piece("iron_trapdoor", "Steel Hatch", "A hatch for floors and ceilings.", "3 iron_ingot", count=2, boxes=[[0, 0, 0, 16, 3, 16]], turns=4, halves=True, use="door", dim=True, step=True, color="#d6d2cc", tool="pickaxe", hard=1.2, **{"pass": True},
      on={"boxes": [[0, 0, 0, 16, 16, 3]], "model": "iron_trapdoor_open", "dim": False}, flip={"boxes": [[0, 13, 0, 16, 16, 16]], "model": "iron_trapdoor_high"}, both={"boxes": [[0, 0, 0, 16, 16, 3]], "model": "iron_trapdoor_open"})


def arms(y0, y1, w):
    a, b = 8 - w, 8 + w
    return [[a, y0, a, b, y1, b], [b, y0, a, 16, y1, b, RIGHT], [0, y0, a, a, y1, b, LEFT], [a, y0, b, b, y1, 16, FRONT], [a, y0, 0, b, y1, a, BACK]]


piece("railing", "Steel Railing", "For bridges, stairs and landing pads.", "3 iron_ingot", count=6, boxes=arms(0, 24, 1.5), join="rail", join_solid=True, tall=True, color="#8e8a94", tool="pickaxe", hard=1.2)
piece("glass_railing", "Glass Railing", "For balconies with a view.", "3 glass,1 iron_ingot", count=4, boxes=arms(0, 24, 1.2), join="rail", join_solid=True, tall=True, color="#2d5266", tool="pickaxe", hard=0.6)
piece("iron_bars", "Iron Bars", "Join their neighbours like glass panes.", "3 iron_ingot", count=8, boxes=arms(0, 16, 0.8), join="pane", join_solid=True, color="#4a4854", tool="pickaxe", hard=1.5)
piece("iron_ladder", "Steel Ladder", "Walk against it to climb, crouch to hold on.", "2 iron_ingot", count=6, boxes=[[1, 0, 0, 15, 16, 2]], climb=True, color="#a3a8b2", tool="pickaxe", hard=0.8, group="ladder", **WALL)
for g in ["glass", "red_glass", "yellow_glass", "green_glass", "blue_glass", "purple_glass"]:
    if g in have:
        piece(g + "_pane", have[g]["name"] + " Pane", "A thin window that joins its neighbours.", f"3 {g}", count=8, boxes=arms(0, 16, 1), join="pane", join_solid=True, cut=g, color=have[g]["color"], tool=None, hard=0.3, group="pane")

# ------------------------------------------------------------------ to relax: sinking in, swinging, soaking, reading. Shapes in client/models_cozy.gd
# "pose": how one sits in it (Avatar.REST), "seat": [x, y, z, turned by so many quarters] for each place, "live": what moves while somebody sits there or
# after a right click (client/part_cozy.gd): the "on" model is what stands still, "moves" the shape that moves around "pivot"
for wool, (c, name, col) in COLOURS.items():
    if wool in have:
        piece(c + "_bean_bag", name + " Bean Bag", "Drop into it with a right click. Getting up again is the hard part.", f"3 {wool},1 #wool", boxes=[[0.6, 0, 0.6, 15.4, 6.4, 15.6], [2.4, 6.4, 0.4, 13.6, 13, 6.4]], model="bean_bag", turns=4, use="seat", seat=[[8, 5.6, 9.4]], pose="lounge",
              stats=SEAT1, group="bean_bag", tints=[col], color=col, dye=c, tool=None, hard=0.4)
SWAY = {"use": "seat", "live": "sway", "turns": 4, "stats": SEAT1}
piece("hanging_chair", "Hanging Chair", "An egg of cane that swings while you sit in it. Two blocks high.", "8 stick,3 iron_ingot,2 #wool", boxes=[[1, 0, 1, 15, 1.2, 15], [1.2, 6.6, 1.2, 14.8, 10.4, 14.6], [1.2, 10.4, 0.6, 14.8, 16, 3.4]],
      cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[1.2, 0, 0.6, 14.8, 10, 3.4], [3.4, 9, 2, 12.6, 15.6, 12]]}], seat=[[8, 10.2, 8.4]], pose="lounge", moves="hanging_chair_seat", pivot=[8, 30.4, 8.2], on={"model": "hanging_chair_frame", "cells": [{}, {"model": ""}]}, color="#cda067", **SWAY)
piece("rocking_chair", "Rocking Chair", "Rocks slowly while you sit in it.", "6 #planks,2 #wool", boxes=[[1.6, 0, 1.4, 14.4, 10, 14.4], [1.6, 10, 0.4, 14.4, 21.6, 3.2]], seat=[[8, 10, 9]], pose="lounge", moves="rocking_chair", pivot=[8, 22, 8], on={"model": ""}, color="#7b5234", **SWAY)
piece("sun_lounger", "Sun Lounger", "Lie back and look at the sky. Two blocks long.", "6 #planks,3 #wool", boxes=[[1, 0, 0, 15, 7.4, 15.4]], turns=4, use="seat", seat=[[8, 7.4, 1.4]], pose="recline", cells=[{}, {"at": [0, 0, -1], "model": "", "boxes": [[1, 0, 8, 15, 9, 16], [1, 0, 2, 15, 14, 8]]}],
      color="#b98a55", stats=SEAT1 + [("box", "2 blocks long")])
RIM = [[0, 0, 0, 16, 13.2, 3.6], [0, 0, 3.6, 3.6, 13.2, 16], [3.6, 0, 3.6, 16, 4, 16]]  # the corner at the back left. The others are this one turned
def corner(t):
    q = RIM
    for _ in range(t):
        q = [[a[2], a[1], 16 - a[3], a[5], a[4], 16 - a[0]] for a in q]
    return [[round(v, 2) for v in a] for a in q]
piece("hot_tub", "Hot Tub", "Warm water, bubbles and room for four. Two by two blocks.", "10 #planks,3 iron_ingot,1 circuit,1 torch", boxes=corner(0), use="seat", seat=[[16, 5, 6.4], [16, 5, 25.6, 2], [6.4, 5, 16, 1], [25.6, 5, 16, 3]], pose="soak", live="soak", light=8,
      cells=[{}, {"at": [1, 0, 0], "model": "", "light": 0, "boxes": corner(3)}, {"at": [0, 0, 1], "model": "", "light": 0, "boxes": corner(1)}, {"at": [1, 0, 1], "model": "", "light": 0, "boxes": corner(2)}], color="#4fc3dc", hard=1.2,
      stats=[("seat", "Seats 4"), ("box", "2 by 2 blocks"), ("light", "Light 8")])
BENCH, BOARD = [[0, 0, 1, 16, 9, 12]], [[0, 14, 0, 16, 16, 16], [4, 0, 3, 13, 14, 13]]
piece("picnic_table", "Picnic Table", "Room for four and for the food between them. Two blocks wide, three deep.", "10 #planks,2 iron_ingot,1 #wool", boxes=[[0, 0, 2, 16, 9, 11]], turns=4, use="seat", seat=[[8, 9, 6.4], [24, 9, 6.4], [8, 9, 41.6, 2], [24, 9, 41.6, 2]],
      cells=[{}, {"at": [1, 0, 0], "model": ""}, {"at": [0, 0, 1], "model": "", "boxes": BOARD}, {"at": [1, 0, 1], "model": "", "boxes": BOARD}, {"at": [0, 0, 2], "model": "", "boxes": [[0, 0, 5, 16, 9, 14]]}, {"at": [1, 0, 2], "model": "", "boxes": [[0, 0, 5, 16, 9, 14]]}],
      color="#b98a55", stats=[("seat", "Seats 4"), ("box", "2 by 3 blocks")])
piece("parasol", "Parasol", "Shade for a garden or a beach. Two blocks high.", "2 #planks,3 #wool,1 iron_ingot", boxes=[[3, 0, 3, 13, 2, 13], [7, 2, 7, 9, 16, 9]], cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[7, 0, 7, 9, 16, 9]]}], color="#e07a2c", tool=None, hard=0.4, stats=[("box", "2 blocks high")])
for p, name, info, need in [("bear", "Bear", "Has been hugged a lot and is ready for more.", "3 brown_wool,1 red_dye"), ("rabbit", "Rabbit", "One ear up, one ear down.", "3 wool,1 pink_dye"), ("fox", "Fox", "Looks as if it knows something.", "3 orange_wool,1 white_dye"),
                            ("penguin", "Penguin", "Wears a scarf, even in the desert.", "2 black_wool,1 wool,1 orange_dye"), ("whale", "Whale", "The only one that fits on a shelf.", "3 blue_wool,1 wool,1 pearl"), ("visitor", "Visitor", "Nobody knows who made the first one.", "2 lime_wool,2 purple_wool,1 gold_ingot")]:
    piece("plush_" + p, "Plush " + name, info + " Right click to squeeze it.", need, boxes=[[3.6, 0, 3, 12.4, 11, 13]], turns=4, solid=False, use="plush", live="plush", moves="plush_" + p, on={"model": ""}, group="plush", color="#a8703f", tool=None, hard=0.1)

for b in blocks:  # pieces from above that learned something
    if b["id"] == "book_stack":
        b.update(use="read", hint=HINTS["read"])
    elif b["id"] == "aquarium":
        b.update(use="fish", hint=HINTS["fish"], live="fish", on={"model": "aquarium_tank"})
    elif b.get("use") == "bed":  # lying down
        b.update(pose="lie" if "cells" in b else "flop", seat=[[8, b["seat"][0][1], 4 if "cells" in b else 13]])  # the camp bed is short: the legs hang over its end

# what stands in the place of a door while it swings, never saved
blocks.append({"id": "home_moving", "name": "Door", "shape": "model", "solid": False, "transparent": True, "light": 0, "color": "#808080", "hardness": -1, "tool": None, "tier": 0, "drops": [], "boxes": [], "model": "", "admin": True})

# Three blocks from build_data.py that are more than a cube. Only what is different is written here, Data puts it on top.
blocks += [
    {"id": "torch", "shape": "model", "pattern": "", "piece": True, "model": "torch", "boxes": [[6, 0, 6, 10, 13, 10]], "turns": 4, "wall": True, "hold": True, "weak": True,
     "flip": {"model": "torch_wall", "boxes": [[6, 3, 0, 10, 15.5, 7.4]]}},
    {"id": "chest", "shape": "model", "pattern": "", "transparent": True, "piece": True, "model": "chest", "boxes": [[1, 0, 1.4, 15, 13, 14.8]], "turns": 4, "slots": 27,
     "lid": "chest_lid", "pivot": [8, 8.6, 1.6], "on": {"model": "chest_box"}},
    {"id": "furnace", "shape": "model", "pattern": "", "transparent": True, "piece": True, "model": "furnace", "boxes": [FULL], "turns": 4, "light": 0,
     "on": {"light": 10, "model": "furnace_on"}, "flip": {"look": True}},  # flip: one that stands in a town
]
items.append({"id": "torch", "type": "Light", "info": "Light for caves and dark evenings. Stands on the ground and hangs on walls."})

# chests with a lock. Who opens them doesn't depend on whose land they stand on
for i, nm, info, need, n, says, col in [
        ("private", "Private Chest", "Only you can open it, wherever it stands. Nobody else can break it while something is inside.", "1 chest,2 iron_ingot,1 blue_dye", 27, "Only you", "#2f6fc4"),
        ("friends", "Friends Chest", "You and your friends can open it. Nobody else can break it while something is inside.", "1 chest,2 iron_ingot,1 orange_dye", 27, "You and your friends", "#d0722a"),
        ("nation", "Nation Chest", "Everybody in your nation can open it. Only officers can take it away while something is inside.", "2 chest,2 gold_ingot,1 purple_dye", 54, "Citizens of your nation", "#6a45b0"),
        ("keyed", "Key Chest", "Whoever carries its key can open it. The first key comes with it, more are cut on its screen from blank keys.", "1 chest,3 iron_ingot", 27, "Whoever has the key", "#6f7684")]:
    c = "chest_" + i
    piece(c, nm, info, need, boxes=[[1, 0, 1.4, 15, 13, 14.8]], turns=4, lid=c + "_lid", pivot=[8, 8.6, 1.6], on={"model": c + "_box"}, color=col, hard=2.5, group="chest", **lock({"private": "me", "keyed": "key"}.get(i, i), n, says))

# groups that recipes above ask for
def group(name, ids):
    for i in ids:
        if i in things:
            it = next((x for x in items if x["id"] == i), None)
            if it is None:
                it = {"id": i}
                items.append(it)
            it["groups"] = sorted(set((have.get(i, {}).get("groups") or []) + (old_items.get(i, {}).get("groups") or []) + it.get("groups", []) + [name]))


group("plants", ["fern", "big_fern", "tall_grass", "agave", "amber_grass", "ribbon_grass", "coil_fern", "dry_grass", "reeds", "cattail"])
group("flowers", ["wildflower", "poppy", "daisy", "tulip", "bluebell", "orchid", "lavender", "sunflower", "lantern_flower", "star_bloom"])
group("dyes", [i for i in sorted(things) if i.endswith("_dye")])
group("stones", ["stone", "cobblestone", "violet_stone", "violet_cobble", "moonstone", "basalt", "granite", "limestone", "slate", "ash_rock"])
# a dye changes the colour of a piece that comes in colours
for i in sorted(things):
    if i.endswith("_dye"):
        next(x for x in items if x["id"] == i)["apply"] = "block"

for b in blocks:  # an open door says "Close"
    if b.get("use") == "door":
        b["on"]["hint"] = "Close"

for kind, key, rows in [("blocks", "blocks", blocks), ("items", "items", items), ("recipes", "recipes", recipes)]:
    ids = [r["id"] for r in rows]
    assert len(ids) == len(set(ids)), [i for i in ids if ids.count(i) > 1]
    (DATA / f"{kind}.home.json").write_text('{"%s": [\n%s\n]}\n' % (key, ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows)))
print(len(blocks), "pieces,", len(recipes), "recipes")
