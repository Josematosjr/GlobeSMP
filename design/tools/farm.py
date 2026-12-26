#!/usr/bin/env python3
"""Farming: farmland, crops, saplings, bare bushes, hoes, shears, buckets and what is cooked from the harvest.
Usage: farm.py     writes game/project/data/{blocks,items,recipes}.farm.json. Then run make_textures.py, make_items.py
and import_design.py; the pictures are in farm_art.py. What tall grass, leaves and bushes give is in build_data.py.

Fields the game reads (scripts/farm.gd):
  form          "crop" four rows like a hash sign, "bush" a leafy box with twigs. The shape stays "cross".
  bed           true: only grows on farmland
  grows_to, grow_minutes     what it turns into, and when. Dry farmland is slower.
  tree          {kind, log, leaves}: a sapling, and what grows from it
  use "pick"    right click takes the harvest; "again" is the block that stays"""
import json, os
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game/project/data")
B, I, R = [], [], []
def D(*a): return [{"item": i, "count": c, "chance": p} for i, c, p in a]
def plant(id, name, color, drops, **k): B.append(dict(id=id, name=name, color=color, pattern="leaves", shape="cross", solid=False, transparent=True, light=0, hardness=0, tool=None, tier=0, drops=drops, **k))
def it(id, name, color, icon, stack=99, **k): I.append(dict(id=id, name=name, color=color, icon=icon, stack=stack, **k))
def r(out, n, station, *inp, time=0, id=None): R.append(dict(id=id or out, station=station, out={"item": out, "count": n}, time=time, **{"in": [{"item": a, "count": c} for a, c in inp]}))

# ------------------------------------------------------------------ farmland
for i, n, top in (("farmland", "Farmland", "#6a472c"), ("farmland_wet", "Watered Farmland", "#452c1d")):
    B.append(dict(id=i, name=n, color="#7a5638", color_top=top, color_side="#7a5638", pattern="grass", shape="cube", solid=True, transparent=False, light=0, hardness=.6, tool="shovel", tier=0, drops=D(("dirt", 1, 1.0))))
I.append(dict(id="farmland", info="Seeds grow here. Water within 4 blocks makes them grow faster."))

# ------------------------------------------------------------------ crops: three stages, minutes for each of the first two
def crop(id, name, colors, seed, minutes, harvest):
    stages = [f"{id}_sprout", f"{id}_young", f"{id}_crop"]
    for k, s in enumerate(stages[:2]): plant(s, f"{name} Sprout" if k == 0 else f"Young {name}", colors[k], D((seed, 1, 1.0)), form="crop", bed=True, grows_to=stages[k + 1], grow_minutes=minutes)
    plant(stages[2], name, colors[2], harvest, form="crop", bed=True, use="pick", again=stages[0])
crop("carrot", "Carrots", ("#7fb04a", "#5f9a3f", "#e8842c"), "carrot", 4, D(("carrot", 2, 1.0), ("carrot", 1, .6), ("carrot", 1, .3)))
crop("potato", "Potatoes", ("#86a84c", "#5a8a3c", "#b0a45a"), "potato", 4, D(("potato", 2, 1.0), ("potato", 1, .6), ("potato", 1, .3)))
crop("tomato", "Tomatoes", ("#7aa84a", "#4f8a3a", "#d83a2c"), "tomato_seeds", 5, D(("tomato", 2, 1.0), ("tomato", 1, .5), ("tomato_seeds", 1, 1.0), ("tomato_seeds", 1, .3)))
crop("corn", "Corn", ("#84b04a", "#5f9a3a", "#e8c23a"), "corn_seeds", 6, D(("corn", 2, 1.0), ("corn", 1, .5), ("corn_seeds", 1, 1.0), ("corn_seeds", 1, .4)))
crop("glowroot", "Glowroot", ("#4a9a8c", "#3a8a84", "#7df0d8"), "glowroot", 5, D(("glowroot", 2, 1.0), ("glowroot", 1, .6), ("glowroot", 1, .3)))
for i, n, c, m in (("wheat", "Wheat", "#b0b850", 4), ("sungrain", "Sungrain", "#dda03e", 6)): # their first and last stages are older, see build_data.py
    plant(f"{i}_young", f"Young {n}", c, D((f"{i}_seeds", 1, 1.0)), form="crop", bed=True, grows_to=f"{i}_crop", grow_minutes=m)

it("carrot", "Carrot", "#ef8a2c", "food", food=3, places="carrot_sprout", info="Eat it, or plant it on farmland.")
it("potato", "Potato", "#c9a25e", "food", food=1, places="potato_sprout", info="Better baked. Grows on farmland.")
it("tomato", "Tomato", "#dc3a2e", "food", food=3); it("tomato_seeds", "Tomato Seeds", "#d8b070", "seed", places="tomato_sprout", info="Plant on farmland.")
it("corn", "Corn", "#f0c83c", "food", food=2); it("corn_seeds", "Corn Seeds", "#e0b040", "seed", places="corn_sprout", info="Plant on farmland.")
it("glowroot", "Glowroot", "#7df0d8", "food", food=3, places="glowroot_sprout", info="A shining root from Oruna. Grows on farmland.")
it("baked_potato", "Baked Potato", "#b5793a", "food", food=6); it("grilled_corn", "Grilled Corn", "#e0962c", "food", food=6); it("roasted_glowroot", "Roasted Glowroot", "#4fc0ac", "food", food=6)
it("vegetable_stew", "Vegetable Stew", "#d0703a", "food", food=10)
for i in ("wheat_seeds", "sungrain_seeds"): I.append(dict(id=i, info="Plant on farmland."))
r("baked_potato", 1, "furnace", ("potato", 1), time=5); r("grilled_corn", 1, "furnace", ("corn", 1), time=5); r("roasted_glowroot", 1, "furnace", ("glowroot", 1), time=5)
r("vegetable_stew", 1, "hand", ("carrot", 1), ("potato", 1), ("tomato", 1)); r("tomato_seeds", 2, "hand", ("tomato", 1)); r("corn_seeds", 2, "hand", ("corn", 1))

# ------------------------------------------------------------------ bushes: picked empty, the berries come back
for i, n, c, full in (("berry", "Berry Bush", "#4a7f3a", "berries"), ("ember", "Ember Bush", "#7a3a34", "ember_fruit")):
    plant(f"{i}_bush_bare", n, c, D((f"{i}_bush", 1, 1.0)), form="bush", grows_to=f"{i}_bush", grow_minutes=10)
    I.append(dict(id=f"{i}_bush", places=f"{i}_bush_bare", info="Plant it anywhere. Pick the fruit, and it grows back."))

# ------------------------------------------------------------------ saplings: name of the leaves they drop from -> tree
TREES = [("oak", "Oak Sapling", "#4f8a3c", "oak", "oak_log", "oak_leaves"), ("birch", "Birch Sapling", "#7fb24d", "birch", "birch_log", "birch_leaves"), ("spruce", "Spruce Sapling", "#38653f", "spruce", "spruce_log", "spruce_leaves"),
         ("palm", "Palm Sapling", "#58a83f", "palm", "palm_log", "palm_leaves"), ("acacia", "Acacia Sapling", "#8a9a35", "acacia", "acacia_log", "acacia_leaves"), ("cherry", "Cherry Sapling", "#f0a8c8", "cherry", "cherry_log", "cherry_leaves"),
         ("maple", "Maple Sapling", "#cc5f30", "maple", "maple_log", "maple_leaves"), ("redwood", "Redwood Sapling", "#3c6b3f", "redwood", "redwood_log", "redwood_leaves"), ("mangrove", "Mangrove Sapling", "#3f7f3a", "mangrove", "mangrove_log", "mangrove_leaves"),
         ("cypress", "Cypress Sapling", "#3b6640", "cypress", "cypress_log", "cypress_leaves"), ("bamboo", "Bamboo Shoot", "#6fae3f", "bamboo", "bamboo_log", "bamboo_leaves"), ("rubber", "Rubber Tree Sapling", "#4a9a4a", "oak", "rubber_log", "palm_leaves"),
         ("goldleaf", "Goldleaf Sapling", "#e3ad3a", "maple", "goldleaf_log", "goldleaf_leaves"), ("duskwood", "Duskwood Sapling", "#7b4ba0", "puff", "duskwood_log", "duskwood_leaves"), ("crimson", "Crimsonwood Sapling", "#b0343f", "flat", "crimson_log", "crimson_leaves"),
         ("glowcap", "Young Glowcap", "#2f98ae", "mushroom", "glowcap_log", "glowcap_leaves"), ("pale", "Pale Sapling", "#e9dff0", "birch", "glowcap_log", "pale_leaves"), ("glassleaf", "Glassleaf Sapling", "#9fe8f0", "maple", "glowcap_log", "glassleaf_leaves"),
         ("black", "Blackwood Sapling", "#4a3c6a", "oak", "duskwood_log", "black_leaves"), ("frost", "Frost Sapling", "#d8f0ff", "spruce", "petrified_log", "frost_leaves")]
for i, n, c, kind, log, leaves in TREES:
    plant(f"{i}_sapling", n, c, D((f"{i}_sapling", 1, 1.0)), tree=dict(kind=kind, log=log, leaves=leaves), grow_minutes=10 if kind in ("redwood", "mushroom") else 7)
    I.append(dict(id=f"{i}_sapling", info="Plant it on soil with open sky above. It grows into a tree.", groups=["saplings"]))

# ------------------------------------------------------------------ tools
for t, n, c, mat, tier, sp, dur in (("wood", "Wooden", "#b58d57", "#planks", 1, 2, 60), ("stone", "Stone", "#8a8a90", "#cobble", 2, 4, 140), ("iron", "Iron", "#d9dbe0", "iron_ingot", 3, 6, 260),
                                   ("titanium", "Titanium", "#b9c9d4", "titanium_ingot", 4, 8, 1200), ("tungsten", "Tungsten", "#7f8d84", "tungsten_ingot", 4, 10, 2400)):
    it(f"{t}_hoe", f"{n} Hoe", c, "hoe", 1, tool="hoe", tier=tier, speed=sp, durability=dur, apply="block", info="Turns soil into farmland for seeds."); r(f"{t}_hoe", 1, "crafting_table", (mat, 2), ("stick", 2))
it("shears", "Shears", "#d9dbe0", "shears", 1, tool="shears", tier=1, speed=6, durability=240, apply="animal", info="Shear sheep for wool. Cuts leaves and plants whole."); r("shears", 1, "crafting_table", ("iron_ingot", 2))
it("bucket", "Bucket", "#c3c8d0", "bucket", 16, apply="liquid", info="Takes water with you."); r("bucket", 1, "crafting_table", ("iron_ingot", 3))
it("water_bucket", "Water Bucket", "#c3c8d0", "bucket", 1, info="Pour it out where you need water, such as beside a field.")

import palette
for f, l in (("blocks", palette.blocks(B)), ("items", I), ("recipes", R)):
    json.dump({f: l}, open(f"{OUT}/{f}.farm.json", "w"), separators=(",", ":"), sort_keys=True)
print(len(B), "blocks", len(I), "items", len(R), "recipes")
