#!/usr/bin/env python3
"""Source of truth for Globe's content. Edit the tables, run it, then run check_data.py. Usage: build_data.py <data dir>"""
import json, sys
OUT = sys.argv[1]
def dump(f, d):
    with open(f"{OUT}/{f}.json", "w") as h: json.dump({"version": 1, **d}, h, indent=1, ensure_ascii=False)
def D(*a): return [{"item": i, "count": c, "chance": p} for i, c, p in a]

# ================= BLOCKS =================
B = []
def b(id, name, color, pattern, hard, tool=None, tier=0, drops=None, **k):
    r = dict(id=id, name=name, color=color, pattern=pattern, shape="cube", solid=True, transparent=False, light=0,
             hardness=hard, tool=tool, tier=tier, drops=D((id, 1, 1.0)) if drops is None else drops)
    r.update(k); B.append(r)
def plant(id, name, color, drops=None, **k): b(id, name, color, "leaves", 0, None, 0, drops, shape="cross", solid=False, transparent=True, **k)
def ore(id, name, item, rock, orec, tier, hard=3.0, n=1, **k): b(id, name, rock, "ore", hard, "pickaxe", tier, D((item, n, 1.0)), ore_color=orec, **k)

b("air", "Air", "#000000", "plain", 0, drops=[], solid=False, transparent=True)
b("bedrock", "Bedrock", "#2b2b30", "stone", -1, drops=[])
b("stone", "Stone", "#7d7d80", "stone", 1.5, "pickaxe", 1, D(("cobblestone", 1, 1.0)))
b("cobblestone", "Cobblestone", "#74747a", "cobble", 1.5, "pickaxe", 1, groups=["cobble"])
b("dirt", "Dirt", "#7a5638", "noise", .5, "shovel")
b("grass_block", "Grass", "#7a5638", "grass", .6, "shovel", 0, D(("dirt", 1, 1.0)), color_top="#69a544", color_side="#7a5638")
b("sand", "Sand", "#e3d29a", "sand", .5, "shovel", groups=["sand"])
b("red_sand", "Red Sand", "#c4662f", "sand", .5, "shovel", groups=["sand"])
b("red_rock", "Red Rock", "#a8502c", "stone", 1.3, "pickaxe", 1)
b("gravel", "Gravel", "#8a8480", "noise", .6, "shovel")
b("clay", "Clay", "#9aa3b0", "noise", .6, "shovel")
b("mud", "Mud", "#4f4436", "noise", .5, "shovel")
b("water", "Water", "#3f76d6", "plain", -1, drops=[], shape="liquid", solid=False, transparent=True)
b("ice", "Ice", "#a8d4f0", "ice", .5, "pickaxe", 0, transparent=True)
b("snow_block", "Snow", "#f3f8fc", "snow", .3, "shovel")
b("coral_block", "Coral", "#ef6f8d", "noise", .8, "pickaxe", 1)
WOODS = [("oak", "Oak", "#6b4f2f", "#4b8a35", "#b58d57"), ("birch", "Birch", "#ded9cc", "#7fb24d", "#d8c48f"), ("spruce", "Spruce", "#4a3421", "#2f5f45", "#7d5a36"),
         ("palm", "Palm", "#8f7248", "#58a83f", "#cda466"), ("acacia", "Acacia", "#6e6257", "#8a9a35", "#b5613a"),
         ("goldleaf", "Goldleaf", "#e6d8c4", "#f0b92e", "#e9cf9a"), ("duskwood", "Duskwood", "#3d2b52", "#8d4fc4", "#6d4d8f")]
for i, n, lg, lf, pl in WOODS:
    b(f"{i}_log", f"{n} Log", lg, "log", 1.5, "axe", groups=["logs"])
    b(f"{i}_leaves", f"{n} Leaves", lf, "leaves", .2, None, 0, D(("stick", 1, .1), ("apple" if i == "oak" else "ember_fruit" if i == "goldleaf" else "stick", 1, .08)), transparent=True)
    b(f"{i}_planks", f"{n} Planks", pl, "planks", 1.2, "axe", groups=["planks"])
b("rubber_log", "Rubber Tree Log", "#8c7a5e", "log", 1.5, "axe", 0, D(("rubber_log", 1, 1.0), ("raw_rubber", 1, .6)), groups=["logs"])
# Oruna ground
b("amber_turf", "Amber Turf", "#9c5a34", "grass", .6, "shovel", 0, D(("oruna_soil", 1, 1.0)), color_top="#e08a3c", color_side="#9c5a34")
b("goldleaf_turf", "Golden Turf", "#9c5a34", "grass", .6, "shovel", 0, D(("oruna_soil", 1, 1.0)), color_top="#d9a93a", color_side="#9c5a34")
b("oruna_soil", "Rust Soil", "#9c5a34", "noise", .5, "shovel")
b("violet_stone", "Violet Stone", "#5d4679", "stone", 1.5, "pickaxe", 1, D(("violet_cobble", 1, 1.0)))
b("violet_cobble", "Violet Cobblestone", "#574370", "cobble", 1.5, "pickaxe", 1, groups=["cobble"])
b("dome_shell", "Dome Shell", "#9c2f45", "brick", 2.0, "pickaxe", 1)
b("salt_block", "Salt", "#f0dcc8", "sand", .6, "shovel")
b("lumite_crystal", "Lumite Crystal", "#b04be8", "crystal", 2.5, "pickaxe", 3, D(("lumite", 1, .35)), light=9, transparent=True)
# Moons
b("regolith", "Moon Dust", "#a9abb0", "noise", .5, "shovel", groups=["sand"])
b("moonstone", "Moonstone", "#80838b", "stone", 1.6, "pickaxe", 1, groups=["cobble"])
b("ash", "Ash", "#4a4446", "noise", .5, "shovel")
b("ash_rock", "Ash Rock", "#3a3335", "stone", 1.8, "pickaxe", 1, groups=["cobble"])
b("magma_rock", "Magma Rock", "#d9501e", "crystal", 1.8, "pickaxe", 1, light=10)
b("blue_ice", "Blue Ice", "#6fb2ea", "ice", 1.0, "pickaxe", 1)
# Ores
ore("coal_ore", "Coal Ore", "coal", "#7d7d80", "#26262a", 1)
ore("iron_ore", "Iron Ore", "raw_iron", "#7d7d80", "#d8a07a", 2)
ore("copper_ore", "Copper Ore", "raw_copper", "#7d7d80", "#e0763c", 2, n=2)
ore("gold_ore", "Gold Ore", "raw_gold", "#7d7d80", "#f7d04a", 3)
ore("bauxite_ore", "Bauxite", "raw_aluminium", "#a35f42", "#e9c3a8", 2, n=2)
ore("ember_ore", "Emberstone Ore", "emberstone", "#5d4679", "#ff7a2a", 1, light=3)
ore("violet_iron_ore", "Violet Iron Ore", "raw_iron", "#5d4679", "#d8a07a", 2)
ore("violet_copper_ore", "Violet Copper Ore", "raw_copper", "#5d4679", "#e0763c", 2, n=2)
ore("titanium_ore", "Titanium Ore", "raw_titanium", "#5d4679", "#dfe8ee", 3, 4.0)
ore("lumite_ore", "Lumite Ore", "lumite", "#5d4679", "#c65cff", 3, 4.0, light=6)
ore("helion_ore", "Helion Ore", "helion", "#80838b", "#7df0e0", 3, 3.5, light=4)
ore("tungsten_ore", "Tungsten Ore", "raw_tungsten", "#3a3335", "#9fb0a0", 4, 5.0)
ore("frostglass_ore", "Frostglass Ore", "frostglass", "#6fb2ea", "#f0ffff", 3, 3.5, light=4)
# Plants. Crops: seed item places the sprout, which becomes grows_to after grow_minutes.
plant("tall_grass", "Tall Grass", "#74ad4a", D(("wheat_seeds", 1, .15)))
plant("wildflower", "Wildflower", "#f2d24b"); plant("fern", "Fern", "#4f8f4a", D(("stick", 1, .1)))
plant("dead_bush", "Dry Bush", "#94723f", D(("stick", 1, .6)))
plant("seaweed", "Seaweed", "#3b8a55"); plant("berry_bush", "Berry Bush", "#b8324a", D(("berries", 2, 1.0)))
plant("wild_wheat", "Wild Wheat", "#dcbf5a", D(("wheat", 1, 1.0), ("wheat_seeds", 1, .6)))
plant("wheat_sprout", "Wheat Sprout", "#8fb050", D(("wheat_seeds", 1, 1.0)), grows_to="wheat_crop", grow_minutes=8)
plant("wheat_crop", "Wheat", "#e4c455", D(("wheat", 2, 1.0), ("wheat_seeds", 2, 1.0)))
plant("amber_grass", "Amber Grass", "#eda04c", D(("sungrain_seeds", 1, .1)))
plant("lantern_flower", "Lantern Flower", "#7fe6e0", light=7); plant("sea_lantern_weed", "Glowweed", "#48e0c0", light=6)
plant("ember_bush", "Ember Bush", "#ff8a3a", D(("ember_fruit", 2, 1.0)))
plant("sungrain_sprout", "Sungrain Sprout", "#d0903a", D(("sungrain_seeds", 1, 1.0)), grows_to="sungrain_crop", grow_minutes=12)
plant("sungrain_crop", "Sungrain", "#ffcf4a", D(("sungrain", 2, 1.0), ("sungrain_seeds", 2, 1.0)))
# Crafted
b("glass", "Glass", "#cfeaf2", "glass", .3, transparent=True)
b("crafting_table", "Workbench", "#9a6b3c", "table", 1.5, "axe", use="crafting_table")
b("furnace", "Furnace", "#6d6d72", "furnace", 2.5, "pickaxe", 1, use="furnace", light=6)
b("chest", "Chest", "#a8743a", "crate", 1.5, "axe", use="chest")
b("bed", "Bed", "#c94a4a", "wool", .4, use="bed")
plant("torch", "Torch", "#ffc65a", light=14)
b("lamp", "Lamp", "#ffe7b0", "lamp", .6, light=15); b("lumite_lamp", "Lumite Lamp", "#d28bff", "lamp", .6, light=15)
b("wool", "Wool", "#eeeeee", "wool", .6, groups=["wool"]); b("lilac_wool", "Lilac Wool", "#b79ae0", "wool", .6, groups=["wool"])
b("brick_block", "Bricks", "#a4533f", "brick", 2.0, "pickaxe", 1); b("stone_bricks", "Stone Bricks", "#86868c", "brick", 1.8, "pickaxe", 1)
b("violet_bricks", "Violet Bricks", "#6d528f", "brick", 1.8, "pickaxe", 1)
b("iron_block", "Iron Block", "#d9dbe0", "metal", 4, "pickaxe", 2); b("copper_block", "Copper Block", "#c8703f", "metal", 3, "pickaxe", 2)
b("gold_block", "Gold Block", "#f5cc45", "metal", 3, "pickaxe", 2); b("titanium_block", "Titanium Block", "#c3d0d9", "metal", 5, "pickaxe", 3)
b("hull_panel", "Hull Panel", "#c9cfd6", "panel", 3, "pickaxe", 1)
b("nation_flag", "Nation Flag", "#ffffff", "wool", 1.0, use="nation_claim")
# Station (unbreakable except in admin creative)
b("station_wall", "Station Wall", "#dfe3e8", "panel", -1, drops=[]); b("station_floor", "Station Floor", "#5b626e", "metal", -1, drops=[])
b("station_trim", "Station Trim", "#ef7f2f", "metal", -1, drops=[]); b("station_light", "Station Light", "#fff1d6", "lamp", -1, drops=[], light=15)
b("station_window", "Station Window", "#9fd6ff", "glass", -1, drops=[], transparent=True)
b("exchange_terminal", "Exchange Terminal", "#38c6b8", "furnace", -1, drops=[], light=8, use="exchange")

# ================= ITEMS =================
I = []
def it(id, name, color, icon, stack=99, **k): I.append(dict(id=id, name=name, color=color, icon=icon, stack=stack, **k))
it("stick", "Stick", "#8f6a3c", "stick", fuel=.5)
it("coal", "Coal", "#26262a", "lump", fuel=8, groups=["coal"]); it("charcoal", "Charcoal", "#3a332e", "lump", fuel=8, groups=["coal"])
it("emberstone", "Emberstone", "#ff7a2a", "lump", fuel=8, groups=["coal"])
for i, n, c, src in [("iron", "Iron", "#d9dbe0", "#d8a07a"), ("copper", "Copper", "#c8703f", "#e0763c"), ("gold", "Gold", "#f5cc45", "#f7d04a"),
                     ("aluminium", "Aluminium", "#e6ebef", "#d59a7d"), ("titanium", "Titanium", "#b9c9d4", "#dfe8ee"), ("tungsten", "Tungsten", "#7f8d84", "#9fb0a0")]:
    it(f"raw_{i}", f"Raw {n}", src, "lump"); it(f"{i}_ingot", f"{n} Ingot", c, "ingot")
it("lumite", "Lumite", "#c65cff", "gem"); it("helion", "Helion", "#7df0e0", "gem", fuel=64); it("frostglass", "Frostglass", "#d8fbff", "gem")
it("raw_rubber", "Raw Rubber", "#efe8d2", "lump"); it("rubber", "Rubber", "#3a3a3e", "lump")
it("clay_brick", "Brick", "#a4533f", "ingot"); it("leather", "Leather", "#a0683c", "generic")
it("wheat", "Wheat", "#e4c455", "food"); it("wheat_seeds", "Wheat Seeds", "#9cb45a", "seed", places="wheat_sprout")
it("sungrain", "Sungrain", "#ffcf4a", "food"); it("sungrain_seeds", "Sungrain Seeds", "#d39a3c", "seed", places="sungrain_sprout")
for id, n, c, f in [("apple", "Apple", "#d8343a", 4), ("berries", "Berries", "#b8324a", 2), ("ember_fruit", "Ember Fruit", "#ff8a3a", 4), ("bread", "Bread", "#c98f45", 6),
                    ("sunbread", "Sunbread", "#f2b742", 6), ("raw_meat", "Raw Meat", "#d86a6a", 2), ("cooked_meat", "Cooked Meat", "#8c4a2c", 8),
                    ("raw_fish", "Raw Fish", "#8fb4c4", 2), ("cooked_fish", "Cooked Fish", "#d2a878", 6), ("travel_meal", "Travel Meal", "#5cae7a", 12)]:
    it(id, n, c, "food", food=f)
TOOLS = [("wood", "Wooden", "#b58d57", 1, 2, 60, 0), ("stone", "Stone", "#8a8a90", 2, 4, 140, 1), ("iron", "Iron", "#d9dbe0", 3, 6, 260, 2),
         ("titanium", "Titanium", "#b9c9d4", 4, 8, 1200, 3), ("tungsten", "Tungsten", "#7f8d84", 4, 10, 2400, 4)]
for t, n, c, tier, sp, dur, dm in TOOLS:
    for k, base in (("pickaxe", 2), ("axe", 3), ("shovel", 1), ("sword", 4)):
        it(f"{t}_{k}", f"{n} {k.title()}", c, k, 1, tool=k, tier=tier, speed=sp, damage=base + dm, durability=dur)
it("circuit", "Circuit", "#4fbf6a", "part"); it("wiring", "Wiring", "#e0763c", "part"); it("hull_plate", "Hull Plate", "#c9cfd6", "plate")
it("light_hull", "Light Hull", "#eef3f6", "plate"); it("seal", "Rubber Seal", "#3a3a3e", "part"); it("fuel_cell", "Fuel Cell", "#ffa63d", "cell", boost_seconds=60)
it("helion_cell", "Helion Cell", "#7df0e0", "cell", boost_seconds=300); it("drive_core", "Drive Core", "#c65cff", "part")
it("heat_shield", "Heat Shield", "#7f8d84", "plate"); it("coolant", "Coolant", "#d8fbff", "cell")
it("pod_core", "Pod Core", "#38c6b8", "part", 1, bound=True, info="The heart of your escape pod. It still works.")
it("space_helmet", "Space Helmet", "#f2f4f7", "helmet", 1, slot="head", breath_seconds=120, info="Lets you breathe under water and on moons.")
it("space_suit", "Space Suit", "#f2f4f7", "suit", 1, slot="body", armor=4); it("oxygen_tank", "Oxygen Tank", "#6fc3ff", "tank", 1, slot="back", breath_seconds=600)
it("straw_hat", "Straw Hat", "#e2c26a", "helmet", 1, slot="head")
V = lambda **k: {"vehicle": k}
it("ship_wren", "Wren", "#9fd6df", "generic", 1, info="Small, quick and yours. Place it on open ground.", **V(kind="ship", seats=1, cargo=9, speed_low=90, speed_high=1500, needs_fuel=False, boost=True, high_altitude=1000))
it("ship_heron", "Heron", "#e8b93a", "generic", 1, info="Room for a crew.", **V(kind="ship", seats=4, cargo=27, speed_low=110, speed_high=2200, needs_fuel=False, boost=True, high_altitude=1000))
it("ship_pelican", "Pelican", "#ef7f2f", "generic", 1, info="Slow, huge hold. Built for trade.", **V(kind="ship", seats=2, cargo=81, speed_low=70, speed_high=1200, needs_fuel=False, boost=True, high_altitude=1000))
it("rover", "Rover", "#d8dde2", "generic", 1, info="Drives on planets and moons.", **V(kind="rover", seats=2, cargo=18, speed_mps=22, needs_fuel=False, boost=False))
it("otter", "Otter", "#3fb3ac", "generic", 1, info="A boat that can dive.", **V(kind="submersible", seats=2, cargo=9, speed_mps=14, needs_fuel=False, boost=False))

# ================= RECIPES =================
R = []
def r(out, n, station, *inp, time=0, id=None):
    e = dict(id=id or out, station=station, **{"in": [{"item": a, "count": c} for a, c in inp]}, out={"item": out, "count": n}); e["time"] = time; R.append(e)
h, t, f = "hand", "crafting_table", "furnace"
for i, *_ in WOODS: r(f"{i}_planks", 4, h, (f"{i}_log", 1))
r("oak_planks", 4, h, ("rubber_log", 1), id="planks_from_rubber_log")
r("stick", 4, h, ("#planks", 2)); r("crafting_table", 1, h, ("#planks", 4)); r("torch", 4, h, ("stick", 1), ("#coal", 1))
r("furnace", 1, t, ("#cobble", 8)); r("chest", 1, t, ("#planks", 8)); r("bed", 1, t, ("#planks", 3), ("#wool", 3))
for tt, mat in (("wood", "#planks"), ("stone", "#cobble"), ("iron", "iron_ingot"), ("titanium", "titanium_ingot"), ("tungsten", "tungsten_ingot")):
    for k, m, s in (("pickaxe", 3, 2), ("axe", 3, 2), ("shovel", 1, 2), ("sword", 2, 1)): r(f"{tt}_{k}", 1, t, (mat, m), ("stick", s))
for i, tm in (("iron", 4), ("copper", 4), ("gold", 6), ("aluminium", 6), ("titanium", 10), ("tungsten", 14)): r(f"{i}_ingot", 1, f, (f"raw_{i}", 1), time=tm)
r("charcoal", 1, f, ("#logs", 1), time=6); r("glass", 1, f, ("#sand", 1), time=4); r("rubber", 1, f, ("raw_rubber", 1), time=4)
r("clay_brick", 2, f, ("clay", 1), time=5); r("stone", 1, f, ("cobblestone", 1), time=4)
r("cooked_meat", 1, f, ("raw_meat", 1), time=5); r("cooked_fish", 1, f, ("raw_fish", 1), time=5)
r("bread", 1, h, ("wheat", 3)); r("sunbread", 1, h, ("sungrain", 3)); r("travel_meal", 2, t, ("bread", 1), ("sunbread", 1), ("cooked_meat", 1))
r("brick_block", 1, t, ("clay_brick", 4)); r("stone_bricks", 4, t, ("stone", 4)); r("violet_bricks", 4, t, ("violet_cobble", 4))
for m in ("iron", "copper", "gold", "titanium"):
    r(f"{m}_block", 1, t, (f"{m}_ingot", 9)); r(f"{m}_ingot", 9, h, (f"{m}_block", 1), id=f"{m}_ingot_from_block")
r("wool", 1, h, ("lilac_wool", 1), id="wool_from_lilac")
r("lamp", 2, t, ("glass", 2), ("copper_ingot", 1), ("#coal", 1)); r("lumite_lamp", 4, t, ("glass", 4), ("lumite", 1)); r("nation_flag", 1, t, ("#wool", 2), ("stick", 2), ("copper_ingot", 1))
r("hull_panel", 8, t, ("aluminium_ingot", 2)); r("hull_panel", 4, t, ("iron_ingot", 2), id="hull_panel_from_iron")
r("hull_plate", 1, t, ("iron_ingot", 2)); r("wiring", 1, t, ("copper_ingot", 2)); r("fuel_cell", 1, t, ("copper_ingot", 1), ("#coal", 2))
r("circuit", 2, t, ("wiring", 1), ("gold_ingot", 1), ("glass", 1)); r("circuit", 2, t, ("wiring", 1), ("lumite", 1), ("glass", 1), id="circuit_from_lumite")
r("light_hull", 1, t, ("aluminium_ingot", 3)); r("seal", 2, t, ("rubber", 1)); r("helion_cell", 1, t, ("helion", 1), ("glass", 1), ("copper_ingot", 1))
r("drive_core", 1, t, ("lumite", 4), ("titanium_ingot", 2), ("circuit", 2)); r("heat_shield", 1, t, ("tungsten_ingot", 3)); r("coolant", 1, t, ("frostglass", 2), ("glass", 1))
r("space_helmet", 1, t, ("glass", 4), ("iron_ingot", 2)); r("oxygen_tank", 1, t, ("iron_ingot", 4), ("copper_ingot", 2), ("glass", 1)); r("space_suit", 1, t, ("#wool", 6), ("wiring", 1), ("iron_ingot", 2))
r("straw_hat", 1, h, ("wheat", 5))
r("ship_wren", 1, t, ("pod_core", 1), ("hull_plate", 3), ("wiring", 1), ("fuel_cell", 1))
r("rover", 1, t, ("hull_plate", 4), ("seal", 4), ("circuit", 2), ("fuel_cell", 1)); r("otter", 1, t, ("hull_plate", 4), ("glass", 6), ("seal", 2), ("fuel_cell", 1))
r("ship_heron", 1, t, ("light_hull", 8), ("seal", 4), ("drive_core", 1), ("helion_cell", 2), ("glass", 6))
r("ship_pelican", 1, t, ("light_hull", 12), ("seal", 6), ("drive_core", 2), ("helion_cell", 2), ("heat_shield", 4), ("coolant", 2))

# ================= PLANETS =================
C = json.load(open(f"{OUT}/maps.json"))["biome_colors"]
def T(kind, log, leaves, d): return dict(kind=kind, log=log, leaves=leaves, density=d)
def P(**k): return [dict(block=a, density=v) for a, v in k.items()]
def bio(id, name, top, under, rock, rough, trees=(), plants=(), animals=(), say="", color=None):
    return dict(id=id, name=name, map_color="#" + C[id] if id in C else color, top=top, under=under, rock=rock, roughness=rough, trees=list(trees), plants=list(plants), animals=list(animals), discover_text=say)
def o(block, lo, hi, vein, n, biomes=None): return dict(block=block, min_y=lo, max_y=hi, vein=vein, per_chunk=n, biomes=biomes)
oak, birch, spruce = (lambda d: T("oak", "oak_log", "oak_leaves", d)), (lambda d: T("birch", "birch_log", "birch_leaves", d)), (lambda d: T("spruce", "spruce_log", "spruce_leaves", d))
palm, aca, rub = (lambda d: T("palm", "palm_log", "palm_leaves", d)), (lambda d: T("acacia", "acacia_log", "acacia_leaves", d)), (lambda d: T("oak", "rubber_log", "palm_leaves", d))
gl, dusk = (lambda d: T("oak", "goldleaf_log", "goldleaf_leaves", d)), (lambda d: T("spire", "duskwood_log", "duskwood_leaves", d))
G, DI, S, VS, OS = "grass_block", "dirt", "stone", "violet_stone", "oruna_soil"
earth = [
 bio("ocean", "Ocean", "sand", "sand", S, .2, plants=P(seaweed=.15), animals=["salmon", "dolphin", "sea_turtle"], say="Blue all the way to the edge of the sky."),
 bio("deep_ocean", "Deep Ocean", "gravel", "gravel", S, .4, animals=["tuna", "blue_whale"], say="Something very large is breathing down there."),
 bio("coral_reef", "Coral Reef", "coral_block", "sand", S, .3, plants=P(seaweed=.3), animals=["clownfish", "sea_turtle"], say="A city, built by no one."),
 bio("beach", "Beach", "sand", "sand", S, .05, [palm(.03)], animals=["crab"], say="Your first footprints here. Anyone's first."),
 bio("grassland", "Grassland", G, DI, S, .15, [oak(.04)], P(tall_grass=.35, wildflower=.06, wild_wheat=.03, berry_bush=.01), ["cow", "horse", "sheep", "rabbit"], "Good ground for a town."),
 bio("temperate_forest", "Temperate Forest", G, DI, S, .3, [oak(.4), birch(.15)], P(tall_grass=.15, fern=.08, berry_bush=.03), ["deer", "pig", "chicken", "fox"], "Every tree here planted itself."),
 bio("taiga", "Taiga", G, DI, S, .35, [spruce(.45)], P(fern=.12, berry_bush=.03), ["wolf", "brown_bear", "deer"], "Quiet enough to hear snow land."),
 bio("tundra", "Tundra", "snow_block", DI, S, .15, plants=P(dead_bush=.02), animals=["reindeer", "fox"], say="Flat, white and honest."),
 bio("ice_cap", "Ice Cap", "snow_block", "ice", S, .2, animals=["penguin", "polar_bear"], say="The top of the world. Or the bottom."),
 bio("desert", "Desert", "sand", "sand", S, .3, [T("cactus", "cactus", "cactus", .03)], P(dead_bush=.03), ["camel"], "The sand keeps nothing it is given."),
 bio("savanna", "Savanna", G, DI, S, .15, [aca(.08)], P(tall_grass=.5, wild_wheat=.02, berry_bush=.01), ["elephant", "lion", "giraffe"], "Everything here can see everything else."),
 bio("rainforest", "Rainforest", G, DI, S, .4, [palm(.25), rub(.15), oak(.25)], P(fern=.35, tall_grass=.3, berry_bush=.03), ["parrot", "jaguar"], "Green above, green below, and very loud."),
 bio("wetland", "Wetland", "mud", "clay", S, .05, [oak(.12)], P(tall_grass=.4, fern=.1), ["frog", "duck"], "Half land, half water, undecided."),
 bio("mountains", "Mountains", S, S, S, .9, [spruce(.05)], animals=["goat"], say="Up here you can almost see the station."),
 bio("red_outback", "Red Outback", "red_sand", "red_rock", "red_rock", .35, [aca(.02)], P(dead_bush=.05), ["kangaroo"], "Red earth, wide sky, long shadows.")]
oruna = [
 bio("shallow_sea", "Shallow Sea", "salt_block", "salt_block", VS, .2, plants=P(sea_lantern_weed=.15), animals=["lantern_salmon", "sail_ray"], say="Warm, teal and glowing from below."),
 bio("teal_deep", "Teal Deep", OS, OS, VS, .4, plants=P(sea_lantern_weed=.04), animals=["sail_ray"], say="The light goes further down than it should."),
 bio("salt_shore", "Salt Shore", "salt_block", "salt_block", VS, .05, animals=["glass_crab"], say="It crunches like snow. It is not snow."),
 bio("amber_plains", "Amber Plains", "amber_turf", OS, VS, .15, [gl(.04)], P(amber_grass=.35, ember_bush=.02, lantern_flower=.02), ["amber_deer", "lilac_sheep"], "The grass is the colour of a sunset, all day."),
 bio("goldleaf_forest", "Goldleaf Forest", "goldleaf_turf", OS, VS, .3, [gl(.45), dusk(.06)], P(amber_grass=.15, ember_bush=.04, lantern_flower=.05), ["amber_deer", "crest_hen", "shale_boar"], "It never stops being autumn."),
 bio("violet_highlands", "Violet Highlands", VS, VS, VS, .9, [dusk(.06)], P(lantern_flower=.03), ["shale_goat"], "Two moons, and nothing between you and them."),
 bio("crystal_fields", "Crystal Fields", VS, VS, VS, .5, [T("crystal", "lumite_crystal", "lumite_crystal", .08)], P(lantern_flower=.06), ["glass_fox"], "They hum when you walk past."),
 bio("rust_desert", "Rust Desert", "red_sand", "red_rock", "red_rock", .35, [T("dead", "duskwood_log", "duskwood_leaves", .01)], P(dead_bush=.03), ["dune_camel"], "Dry since before anyone could be thirsty."),
 bio("domelands", "Domelands", "dome_shell", "dome_shell", VS, .1, plants=P(ember_bush=.01), animals=["crest_hen"], say="Perfectly round. Nobody knows why."),
 bio("pale_cap", "Pale Cap", "snow_block", "ice", VS, .2, animals=["glass_fox"], say="Cold air, lilac light.")]
def planet(**k): return k
PL = [
 planet(id="earth", name="Earth", kind="planet", parent=None, width=16384, depth=8192, gravity=1.0, breathable=True, day_minutes=20,
  sky=dict(day="#7db8f0", horizon="#cfe6f7", sunset="#ff9a5a", night="#0b1026"), fog="#cfe3f2", water_color="#3f76d6", liquid="water", height_map="earth_height.png", biome_map="earth_biomes.png", biomes=earth,
  ores=[o("coal_ore", 40, 200, 10, 12), o("iron_ore", 8, 140, 6, 10), o("copper_ore", 30, 140, 7, 7), o("gold_ore", 8, 45, 5, 2), o("bauxite_ore", 70, 150, 8, 8, ["savanna", "rainforest", "red_outback"]), o("clay", 85, 100, 12, 1)],
  tagline="Green, generous and familiar.", strengths=["Food everywhere and fast crops", "Most iron, coal and gold", "Only source of rubber and aluminium"], challenges=["Best ores are deep", "No titanium or lumite", "Full gravity: slower climbing, harder falls"], discover_text="Earth. The old songs were right."),
 planet(id="oruna", name="Oruna", kind="planet", parent=None, width=12288, depth=6144, gravity=.8, breathable=True, day_minutes=28,
  sky=dict(day="#58c4c0", horizon="#ffd0a0", sunset="#ff5f6e", night="#1a0f33"), fog="#f0b48a", water_color="#35b5ab", liquid="water", height_map="oruna_height.png", biome_map="oruna_biomes.png", biomes=oruna,
  ores=[o("ember_ore", 40, 200, 9, 11), o("violet_iron_ore", 30, 170, 5, 8), o("violet_copper_ore", 40, 170, 8, 10), o("titanium_ore", 20, 80, 5, 4), o("lumite_ore", 20, 110, 4, 2), o("lumite_ore", 60, 160, 5, 6, ["crystal_fields"])],
  tagline="Amber plains under two moons.", strengths=["Low gravity: jump higher, fall softer", "Ores close to the surface", "Only source of titanium and lumite", "Two moons close by"], challenges=["Slower crops and fewer animals", "Less water", "No rubber, aluminium or gold"], discover_text="Oruna. Two moons, and room for everyone."),
 planet(id="luna", name="Luna", kind="moon", parent="earth", width=4096, depth=2048, gravity=.35, breathable=False, day_minutes=40,
  sky=dict(day="#05060a", horizon="#0a0c14", sunset="#0a0c14", night="#020308"), fog="#0a0c14", water_color="#3f76d6", liquid=None, height_map=None, biome_map=None,
  biomes=[bio("moon_highlands", "Moon Highlands", "regolith", "moonstone", "moonstone", .6, say="One small step. Then a very long jump.", color="#b9bbc0"), bio("moon_seas", "Quiet Seas", "regolith", "regolith", "moonstone", .15, say="A sea with no water and no sound.", color="#7f828a")],
  ores=[o("helion_ore", 40, 130, 5, 5), o("iron_ore", 20, 100, 4, 3)], tagline="Silent, grey, full of fuel.", strengths=["Only source of helion, the best ship fuel"], challenges=["No air"], discover_text="Luna. Earth's quiet neighbour."),
 planet(id="ashka", name="Ashka", kind="moon", parent="oruna", width=4096, depth=2048, gravity=.5, breathable=False, day_minutes=14,
  sky=dict(day="#2a1412", horizon="#7a2c18", sunset="#c2401c", night="#120807"), fog="#4a2018", water_color="#d9501e", liquid=None, height_map=None, biome_map=None,
  biomes=[bio("ash_plains", "Ash Plains", "ash", "ash_rock", "ash_rock", .3, say="Everything here has already burned.", color="#4a4446"), bio("ember_rifts", "Ember Rifts", "ash_rock", "magma_rock", "ash_rock", .8, say="The ground is lit from the wrong side.", color="#d9501e")],
  ores=[o("tungsten_ore", 20, 110, 4, 5), o("magma_rock", 8, 90, 14, 6)], tagline="The burning moon.", strengths=["Only source of tungsten, for the best tools"], challenges=["No air", "Tungsten needs a titanium pickaxe"], discover_text="Ashka. Oruna's bad-tempered moon."),
 planet(id="mirel", name="Mirel", kind="moon", parent="oruna", width=3072, depth=1536, gravity=.4, breathable=False, day_minutes=32,
  sky=dict(day="#0c1a2e", horizon="#2a5478", sunset="#6fa0c8", night="#040a16"), fog="#16304a", water_color="#6fb2ea", liquid=None, height_map=None, biome_map=None,
  biomes=[bio("ice_flats", "Ice Flats", "snow_block", "ice", "blue_ice", .15, say="You can see your own reflection for miles.", color="#dcefff"), bio("frost_spires", "Frost Spires", "blue_ice", "blue_ice", "blue_ice", .9, say="Winter, stacked up to the stars.", color="#6fb2ea")],
  ores=[o("frostglass_ore", 30, 140, 5, 5), o("copper_ore", 20, 90, 4, 3)], tagline="The frozen moon.", strengths=["Only source of frostglass, for coolant"], challenges=["No air"], discover_text="Mirel. Small, bright and very cold."),
 planet(id="meridian", name="Meridian Station", kind="station", parent=None, width=256, depth=256, gravity=1.0, breathable=True, day_minutes=20,
  sky=dict(day="#05060a", horizon="#0a0c14", sunset="#0a0c14", night="#020308"), fog="#0a0c14", water_color="#3f76d6", liquid=None, height_map=None, biome_map=None, biomes=[], ores=[],
  tagline="Neutral ground between worlds.", rules=["No building or claiming", "No fighting", "Home of the Exchange"], discover_text="Meridian Station. The lights are on. Nobody is home.")]
# --- planet scale: Jose wants planets about 100,000 blocks across, so about 314,000 around ---
SIZE = dict(earth=(315392, 157696), oruna=(315392, 157696), luna=(78848, 39424), ashka=(78848, 39424), mirel=(53248, 26624), meridian=(256, 256))
# smaller pockets of other biomes inside each large region, so a walk always has something new
PATCH = dict(grassland=[("temperate_forest", .22, 500), ("wetland", .05, 250)], temperate_forest=[("grassland", .25, 350), ("wetland", .05, 250)], taiga=[("grassland", .12, 300), ("mountains", .08, 700)],
 tundra=[("taiga", .1, 300)], desert=[("red_outback", .08, 500), ("savanna", .05, 200)], savanna=[("grassland", .15, 500), ("wetland", .05, 250)], rainforest=[("wetland", .1, 300), ("grassland", .05, 200)],
 wetland=[("grassland", .2, 250)], mountains=[("taiga", .2, 400)], red_outback=[("savanna", .12, 400)], ocean=[("coral_reef", .02, 200)],
 amber_plains=[("goldleaf_forest", .22, 500), ("crystal_fields", .03, 180)], goldleaf_forest=[("amber_plains", .25, 350), ("crystal_fields", .03, 180)], violet_highlands=[("goldleaf_forest", .12, 400), ("crystal_fields", .08, 250)],
 rust_desert=[("amber_plains", .08, 300), ("domelands", .06, 500)], crystal_fields=[("violet_highlands", .15, 400)], domelands=[("amber_plains", .15, 400)], shallow_sea=[("salt_shore", .02, 120)],
 moon_highlands=[("moon_seas", .2, 700)], ash_plains=[("ember_rifts", .15, 400)], ice_flats=[("frost_spires", .15, 400)])
for p in PL:
    p["width"], p["depth"] = SIZE[p["id"]]
    for q in p["biomes"]:
        q["patches"] = [dict(biome=x, share=y, size_blocks=z) for x, y, z in PATCH.get(q["id"], [])]
        if q["id"] == "domelands": q["features"] = [dict(kind="dome", block="dome_shell", radius=[25, 70], spacing_blocks=400)]
        if q["id"] == "amber_plains": q["features"] = [dict(kind="dome", block="dome_shell", radius=[15, 35], spacing_blocks=3000)]
b("cactus", "Cactus", "#4f9a4a", "leaves", .5)

# ================= ANIMALS =================
A = []
def a(id, name, pl, biomes, size, c, c2, body, sp, hp, drops, hab="land", like=None, prio=2, flees=True):
    e = dict(id=id, name=name, planet=pl, biomes=biomes, size=size, color=c, color2=c2, body=body, speed=sp, health=hp, habitat=hab, drops=drops, flees=flees, priority=prio)
    if like: e["variant_of"] = like
    A.append(e)
M = lambda n=2: D(("raw_meat", n, 1.0)); ML = lambda n=2: D(("raw_meat", n, 1.0), ("leather", 1, .7)); F = D(("raw_fish", 1, 1.0))
q = "quadruped"
a("cow", "Cow", "earth", ["grassland"], [.9, 1.4, 1.6], "#5a3d2b", "#f2efe8", q, 1.6, 10, ML(3), prio=1)
a("sheep", "Sheep", "earth", ["grassland"], [.8, 1.1, 1.3], "#efece4", "#4a4038", q, 1.6, 8, D(("wool", 2, 1.0), ("raw_meat", 1, 1.0)), prio=1)
a("pig", "Pig", "earth", ["temperate_forest"], [.8, .9, 1.3], "#eba7a4", "#d98682", q, 1.7, 8, M(), prio=1)
a("chicken", "Chicken", "earth", ["temperate_forest"], [.4, .7, .5], "#f7f5ef", "#d8343a", "bird", 1.6, 4, M(1), prio=1)
a("deer", "Deer", "earth", ["temperate_forest", "taiga"], [.7, 1.6, 1.5], "#a06a3c", "#f0e2cc", q, 3.4, 10, ML(), prio=1)
a("horse", "Horse", "earth", ["grassland"], [.9, 1.8, 2.0], "#7a4a2a", "#2b1d14", q, 4.0, 15, D(("leather", 1, 1.0)))
a("rabbit", "Rabbit", "earth", ["grassland"], [.3, .4, .5], "#b59a7a", "#ffffff", q, 3.2, 3, M(1))
a("fox", "Fox", "earth", ["temperate_forest", "tundra"], [.5, .7, 1.0], "#d9702c", "#ffffff", q, 3.4, 6, [])
a("wolf", "Wolf", "earth", ["taiga"], [.6, .9, 1.3], "#8c8f94", "#dcdde0", q, 3.4, 10, [])
a("brown_bear", "Brown Bear", "earth", ["taiga"], [1.2, 1.5, 2.1], "#5e4029", "#7b583a", q, 2.6, 24, ML(3), flees=False)
a("polar_bear", "Polar Bear", "earth", ["ice_cap"], [1.3, 1.5, 2.3], "#f4f3ea", "#d9d7ca", q, 2.6, 24, ML(3), flees=False)
a("penguin", "Penguin", "earth", ["ice_cap"], [.4, .9, .4], "#23262e", "#ffffff", "biped", 1.2, 5, [], prio=1)
a("reindeer", "Reindeer", "earth", ["tundra"], [.8, 1.6, 1.7], "#8b7460", "#e6ddd0", q, 3.0, 12, ML())
a("camel", "Camel", "earth", ["desert"], [1.0, 2.2, 2.2], "#c99b5c", "#a37a43", q, 2.4, 16, ML(), prio=1)
a("elephant", "Elephant", "earth", ["savanna"], [2.0, 3.0, 3.6], "#8d8b8c", "#f0ead8", q, 1.8, 50, [], prio=1, flees=False)
a("giraffe", "Giraffe", "earth", ["savanna"], [1.1, 4.4, 2.2], "#dba850", "#7d4e24", q, 2.8, 22, [])
a("lion", "Lion", "earth", ["savanna"], [.9, 1.2, 1.9], "#cf9a4e", "#7a4a20", q, 3.4, 18, [], flees=False)
a("jaguar", "Jaguar", "earth", ["rainforest"], [.8, 1.0, 1.7], "#d99a3c", "#2b2016", q, 3.4, 16, [])
a("parrot", "Parrot", "earth", ["rainforest"], [.3, .4, .5], "#d8343a", "#2f7be0", "bird", 3.0, 3, [], "air")
a("frog", "Frog", "earth", ["wetland"], [.3, .3, .3], "#5fa04a", "#e6d85a", q, 1.6, 3, [])
a("duck", "Duck", "earth", ["wetland"], [.4, .5, .6], "#3f7a4a", "#b9a68c", "bird", 1.8, 4, M(1))
a("goat", "Mountain Goat", "earth", ["mountains"], [.7, 1.2, 1.3], "#eeeae0", "#6d6257", q, 3.0, 10, M())
a("kangaroo", "Kangaroo", "earth", ["red_outback"], [.7, 1.6, 1.0], "#b5794a", "#e8cfae", "biped", 3.8, 10, M())
a("crab", "Crab", "earth", ["beach"], [.5, .3, .4], "#e0593a", "#f4b08a", "crab", 1.2, 3, [])
a("salmon", "Salmon", "earth", ["ocean"], [.2, .3, .7], "#e88a72", "#8a9aa8", "fish", 2.2, 3, F, "water", prio=1)
a("tuna", "Tuna", "earth", ["deep_ocean"], [.4, .6, 1.5], "#3d5f86", "#d4dde4", "fish", 3.6, 8, D(("raw_fish", 3, 1.0)), "water")
a("clownfish", "Clownfish", "earth", ["coral_reef"], [.15, .2, .3], "#ff7f2a", "#ffffff", "fish", 1.6, 2, F, "water")
a("dolphin", "Dolphin", "earth", ["ocean"], [.6, .7, 2.0], "#7c93a8", "#dfe7ec", "fish", 4.2, 14, [], "water", flees=False)
a("sea_turtle", "Sea Turtle", "earth", ["ocean", "coral_reef"], [1.0, .5, 1.1], "#5a7a4a", "#c9b87a", "fish", 1.2, 14, [], "water")
a("blue_whale", "Blue Whale", "earth", ["deep_ocean"], [3.2, 3.0, 14.0], "#4a6f92", "#a9bfd0", "fish", 1.6, 120, [], "water", flees=False)
a("amber_deer", "Amber Deer", "oruna", ["amber_plains", "goldleaf_forest"], [.7, 1.8, 1.5], "#e08a3c", "#7fe6e0", q, 3.8, 10, ML(), like="deer", prio=1)
a("lilac_sheep", "Lilac Sheep", "oruna", ["amber_plains"], [.8, 1.1, 1.3], "#b79ae0", "#3d2b52", q, 1.6, 8, D(("lilac_wool", 2, 1.0), ("raw_meat", 1, 1.0)), like="sheep", prio=1)
a("shale_boar", "Shale Boar", "oruna", ["goldleaf_forest"], [.9, 1.0, 1.4], "#5d4679", "#c65cff", q, 2.0, 12, M(3), like="pig", prio=1)
a("crest_hen", "Crest Hen", "oruna", ["goldleaf_forest", "domelands"], [.4, .9, .5], "#9c2f45", "#ffcf4a", "bird", 1.8, 4, M(1), like="chicken", prio=1)
a("glass_fox", "Glass Fox", "oruna", ["crystal_fields", "pale_cap"], [.5, .7, 1.0], "#d9c2ff", "#ffffff", q, 3.6, 6, [], like="fox")
a("shale_goat", "Shale Goat", "oruna", ["violet_highlands"], [.7, 1.2, 1.3], "#5d4679", "#dfe8ee", q, 3.4, 10, M(), like="goat")
a("dune_camel", "Dune Camel", "oruna", ["rust_desert"], [1.0, 2.4, 2.3], "#c4502a", "#f0dcc8", q, 2.8, 16, ML(), like="camel", prio=1)
a("glass_crab", "Glass Crab", "oruna", ["salt_shore"], [.6, .4, .5], "#a8f0ea", "#f0dcc8", "crab", 1.2, 4, [], like="crab")
a("lantern_salmon", "Lantern Salmon", "oruna", ["shallow_sea"], [.2, .3, .7], "#35b5ab", "#fff07a", "fish", 2.2, 3, F, "water", like="salmon", prio=1)
a("sail_ray", "Sail Ray", "oruna", ["shallow_sea", "teal_deep"], [2.2, .3, 2.0], "#1c6f78", "#ff8a3a", "fish", 2.0, 14, [], "water", flees=False)

# ================= TUTORIAL =================
def s(id, title, text, typ, item=None, n=1, reward=(), secs=30):
    g = dict(type=typ, count=n)
    if item: g["item"] = item
    return dict(id=id, title=title, text=text, goal=g, reward=[dict(item=i, count=c) for i, c in reward], target_seconds=secs)
TU = [
 s("wake", "You made it", "Climb out and look around.", "move", n=5, reward=[("pod_core", 1), ("travel_meal", 2), ("torch", 4)], secs=15),
 s("wood", "Gather wood", "Your pod's core still works. It needs a new ship. Start with a tree.", "collect", "#logs", 5, secs=40),
 s("bench", "Build a workbench", "Open your inventory and craft planks, then a workbench.", "craft", "crafting_table", 1, secs=30),
 s("pick", "Make a pickaxe", "Place the workbench. Craft sticks and a wooden pickaxe.", "craft", "wood_pickaxe", 1, secs=30),
 s("stone", "Break some stone", "Mine the rocks nearby.", "collect", "#cobble", 11, secs=45),
 s("furnace", "Better tools", "Craft a stone pickaxe, then a furnace, and place the furnace.", "place", "furnace", 1, secs=40),
 s("coal", "Find fuel", "Mine the dark or glowing ore near the crash.", "collect", "#coal", 4, secs=30),
 s("iron", "Smelt iron", "Mine iron ore and put it in the furnace with your fuel.", "collect", "iron_ingot", 6, secs=80),
 s("copper", "Smelt copper", "Same again, with copper.", "collect", "copper_ingot", 3, secs=45),
 s("ship", "Build the Wren", "At the workbench, make 3 hull plates, wiring and a fuel cell. Add the pod core.", "craft", "ship_wren", 1, secs=45),
 s("board", "Climb in", "Place the Wren on open ground and get in.", "enter_ship", reward=[("space_helmet", 1)], secs=20),
 s("space", "Go up", "Point at the sky and hold thrust.", "reach_space", secs=60),
 s("station", "Dock at Meridian", "Follow the marker and use the Exchange Terminal.", "talk", "exchange_terminal", 1, secs=70)]

# ================= RULES =================
SELL = dict(coal=1, emberstone=1, iron_ingot=4, copper_ingot=3, gold_ingot=12, aluminium_ingot=6, titanium_ingot=14, tungsten_ingot=30, lumite=16, helion=18, frostglass=18, rubber=6,
            wheat=1, sungrain=2, bread=3, sunbread=6, cooked_meat=2, cooked_fish=2, wool=2, lilac_wool=3, leather=2, travel_meal=6)
BUY = dict(oak_log=4, goldleaf_log=5, glass=5, iron_ingot=12, copper_ingot=9, coal=4, bread=10, travel_meal=20, wool=8, wheat_seeds=5, sungrain_seeds=8, bed=40, chest=20, fuel_cell=30, space_helmet=60, oxygen_tank=120, space_suit=120,
           rubber=30, aluminium_ingot=30, titanium_ingot=60, lumite=70)
RU = dict(currency=dict(name="Credits", symbol="◎", whole_numbers_only=True), starting_credits=100, tutorial_reward_credits=150, nation_create_cost=500, claim_cost=25, claim_size=32, claims_per_member=8, tax_max_percent=20,
 sell_prices=SELL, buy_prices=BUY, sell_daily_limit_credits=600, player_trade_fee_percent=0,
 personal_claims_free=1, nation_free_claims=4, claims_must_touch=True, claim_upkeep_per_day=1, unpaid_days_before_claims_lapse=14, lapse_never_deletes_builds=True,
 nation_min_founders=1, nation_name_length=[3, 24], nation_tag_length=[2, 4], nations_per_player=1, roles=["leader", "officer", "citizen"], leader_inactive_days_before_succession=30,
 government_labels=["Republic", "Monarchy", "Democracy", "Empire", "Federation", "City-state", "Commune", "Custom"], relations=["neutral", "friendly", "allied", "embargo"],
 war_enabled=False, player_damage="only outside claims, and only if both players turned it on", no_claim_zones=["crash_sites", "meridian"], no_claim_distance_from_crash_site=96)

# ================= INTRO =================
L = [(0.0, 4.5, "Ilvane was our home for ten thousand years.", "Dusk city on a cracked, dry seabed. The sun is swollen and dim."),
     (5.0, 4.5, "Then its sun began to go out.", "Lights go off across the city, one district at a time."),
     (10.0, 5.0, "We had one old song about a yellow star, and two living worlds beside it.", "Crowds walk quietly toward rows of pods. A child looks up."),
     (15.5, 4.0, "It was enough. We left.", "Hundreds of pods rise together. Ilvane goes dark below."),
     (20.0, 5.0, "The song was true. Earth. Oruna. Not one light on either.", "The pod drops out of the dark. Both planets hang ahead, then the player's choice fills the window."),
     (25.5, 4.0, "Meridian Station should have guided us down.", "The silent station slides past. Its beacon flickers and fails. The pods scatter."),
     (30.0, 3.0, "Brace.", "First person inside the pod. Fire on the glass, ground coming up fast."),
     (33.5, 3.5, "No one is coming to build this world for us.", "Impact, black screen. Slow breathing."),
     (37.5, 2.5, "Good.", "The hatch opens on the real crash site. Player has control.")]
IN = dict(lines=[dict(t=t0, dur=d, text=x, shot=sh) for t0, d, x, sh in L], total_seconds=40, skippable=True, choose_planet_before=True)
LORE = dict(homeworld="Ilvane", people="Ilvani", star="The Lantern", summary="You are one of the Ilvani, the last people of a dead world. An old song named two living worlds around a yellow star, and it was right. Both are empty. Someone named them, built Meridian Station and left, and nobody knows who or why. The pods scattered on the way down, so everyone starts alone and finds each other.",
 open_mysteries=["Who built Meridian Station?", "Who was on Earth before, and where did they go?", "What made the domes on Oruna?"])

dump("blocks", dict(blocks=B)); dump("items", dict(items=I)); dump("recipes", dict(recipes=R)); dump("planets", dict(planets=PL)); dump("animals", dict(animals=A))
dump("tutorial", dict(steps=TU)); dump("rules", RU); dump("intro", IN); dump("lore", LORE)
print(len(B), "blocks", len(I), "items", len(R), "recipes", len(A), "animals", sum(x["target_seconds"] for x in TU) / 60, "tutorial minutes")
