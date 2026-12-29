#!/usr/bin/env python3
"""Source of truth for Globe's content. Edit the tables, run it, then run check_data.py. Usage: build_data.py <data dir>"""
import json, sys
import library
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
b("grass_block", "Grass", "#7a5638", "grass", .6, "shovel", 0, D(("dirt", 1, 1.0)), color_top="#689a38", color_side="#7a5638")
b("sand", "Sand", "#e3d29a", "sand", .5, "shovel", groups=["sand"])
b("red_sand", "Red Sand", "#c4703c", "sand", .5, "shovel", groups=["sand"])
b("red_rock", "Red Rock", "#a8502c", "stone", 1.3, "pickaxe", 1, groups=["cobble"])
b("gravel", "Gravel", "#8a8480", "noise", .6, "shovel")
b("clay", "Clay", "#9aa3b0", "noise", .6, "shovel")
b("mud", "Mud", "#4f4436", "noise", .5, "shovel")
b("water", "Water", "#2b62ae", "plain", -1, drops=[], shape="liquid", solid=False, transparent=True)
b("ice", "Ice", "#a8d4f0", "ice", .5, "pickaxe", 0, transparent=True)
b("snow_block", "Snow", "#f3f8fc", "snow", .3, "shovel")
b("coral_block", "Coral", "#ef6f8d", "noise", .8, "pickaxe", 1)
WOODS = [("oak", "Oak", "#80552f", "#3f7034", "#b58d57"), ("birch", "Birch", "#ded9cc", "#7fb24d", "#d8c48f"), ("spruce", "Spruce", "#4a3421", "#38653f", "#7d5a36"),
         ("palm", "Palm", "#8f7248", "#58a83f", "#cda466"), ("acacia", "Acacia", "#6e6257", "#8a9a35", "#b5613a"),
         ("cherry", "Cherry", "#6b3d44", "#f0a8c8", "#e7b1a4"), ("maple", "Maple", "#7a6250", "#cc5f30", "#c98a58"), ("redwood", "Redwood", "#7d4028", "#3c6b3f", "#a8543a"),
         ("mangrove", "Mangrove", "#6a4a3e", "#3f7f3a", "#8a4136"), ("cypress", "Cypress", "#8a7a68", "#3b6640", "#cdb98c"), ("bamboo", "Bamboo", "#8fae3c", "#6fae3f", "#d9c25e"),
         ("goldleaf", "Goldleaf", "#e6d8c4", "#e3ad3a", "#e9cf9a"), ("duskwood", "Duskwood", "#3d2b52", "#7b4ba0", "#6d4d8f"),
         ("crimson", "Crimsonwood", "#c8692e", "#b0343f", "#c7703e"), ("glowcap", "Glowcap", "#e8dcc8", "#2f98ae", "#b9c8d8")]
FRUIT = dict(oak="apple", goldleaf="ember_fruit", cherry="cherries", palm="coconut", crimson="star_fruit")
for i, n, lg, lf, pl in WOODS:
    b(f"{i}_log", f"{n} Log", lg, "log", 1.5, "axe", groups=["logs"])
    b(f"{i}_leaves", f"{n} Leaves", lf, "leaves", .2, None, 0, D((f"{i}_sapling", 1, .06), ("stick", 1, .1), (FRUIT.get(i, "stick"), 1, .08)), transparent=True, **(dict(light=8) if i == "glowcap" else {}))
    b(f"{i}_planks", f"{n} Planks", pl, "planks", 1.2, "axe", groups=["planks"])
next(x for x in B if x["id"] == "bamboo_log")["name"] = "Bamboo"; next(x for x in B if x["id"] == "glowcap_log")["name"] = "Glowcap Stem"; next(x for x in B if x["id"] == "glowcap_leaves")["name"] = "Glowcap"
b("rubber_log", "Rubber Tree Log", "#8c7a5e", "log", 1.5, "axe", 0, D(("rubber_log", 1, 1.0), ("raw_rubber", 1, .6)), groups=["logs"])
# Oruna ground
b("amber_turf", "Amber Turf", "#9c5a34", "grass", .6, "shovel", 0, D(("oruna_soil", 1, 1.0)), color_top="#d99a56", color_side="#9c5a34")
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
b("blue_ice", "Blue Ice", "#78b0dc", "ice", 1.0, "pickaxe", 1)
# Earth rock and ground, second round
def rock(id, name, color, hard=1.5, tier=1, **k): b(id, name, color, "stone", hard, "pickaxe", tier, **k)
def turf(id, name, top, soil="dirt", sc="#7a5638"): b(id, name, sc, "grass", .6, "shovel", 0, D((soil, 1, 1.0)), color_top=top, color_side=sc)
rock("granite", "Granite", "#a8897c", groups=["cobble"]); rock("marble", "Marble", "#e4e2dc", groups=["cobble"]); rock("basalt", "Basalt", "#35343c", 1.8, groups=["cobble"])
rock("limestone", "Limestone", "#cfc7ae", 1.2, groups=["cobble"]); rock("slate", "Slate", "#4c5058", 2.0, groups=["cobble"]); rock("sandstone", "Sandstone", "#d9b26a", 1.1, groups=["cobble"])
rock("red_sandstone", "Red Sandstone", "#b5623a", 1.1, groups=["cobble"]); rock("obsidian", "Obsidian", "#211a2c", 8.0, 3, light=2)
rock("mossy_stone", "Mossy Stone", "#6f7f5a", drops=D(("mossy_cobblestone", 1, 1.0))); b("mossy_cobblestone", "Mossy Cobblestone", "#6a7a56", "cobble", 1.5, "pickaxe", 1, groups=["cobble"])
for i_, n_, c_ in (("red", "Red", "#b4532e"), ("orange", "Orange", "#d07a3a"), ("cream", "Cream", "#e6c79a"), ("umber", "Brown", "#7c4030")): rock(f"{i_}_claystone", f"{n_} Claystone", c_, 1.2, groups=["cobble"])
turf("savanna_grass", "Dry Grass", "#b5a646"); turf("jungle_grass", "Jungle Grass", "#3f8238"); turf("cold_grass", "Cold Grass", "#7fa07a"); turf("autumn_grass", "Autumn Grass", "#b08a3a"); turf("steppe_grass", "Steppe Grass", "#a9ab58")
turf("forest_floor", "Forest Floor", "#6b5230"); b("moss_block", "Moss", "#5f8a3a", "noise", .4, "shovel"); b("coarse_dirt", "Coarse Dirt", "#80603e", "noise", .5, "shovel")
b("black_sand", "Black Sand", "#2f2d33", "sand", .5, "shovel", groups=["sand"]); b("packed_snow", "Packed Snow", "#dfeaf5", "snow", .5, "shovel")
# Reefs
for i_, n_, c_ in (("blue", "Blue", "#3a7be0"), ("yellow", "Yellow", "#f2c53a"), ("purple", "Purple", "#9a4fd0"), ("red", "Red", "#d83a4a"), ("orange", "Orange", "#f0803a"), ("pale", "Pale", "#c9c0b0")): b(f"{i_}_coral", f"{n_} Coral", c_, "noise", .8, "pickaxe", 1)
b("sponge", "Sponge", "#dcc04a", "noise", .5); b("glow_coral", "Glow Coral", "#3fd0ff", "noise", .8, "pickaxe", 1, light=7); b("ember_coral", "Ember Coral", "#ff8a3a", "noise", .8, "pickaxe", 1, light=6)
# Oruna, second round
turf("bloom_turf", "Bloom Turf", "#7d5396", "oruna_soil", "#9c5a34"); turf("crimson_turf", "Crimson Turf", "#a8483a", "oruna_soil", "#9c5a34"); turf("sky_turf", "Sky Moss", "#3f9484", "oruna_soil", "#9c5a34"); turf("marsh_turf", "Marsh Turf", "#3f7a78", "oruna_soil", "#9c5a34")
for i_, n_, c_ in (("ochre", "Ochre", "#d08a48"), ("rust", "Rust", "#a4553a"), ("plum", "Plum", "#6b3a4e"), ("pale", "Pale", "#e8c490")): rock(f"{i_}_rock", f"{n_} Rock", c_, 1.3, groups=["cobble"])
rock("hexstone", "Hexstone", "#4a4660", 1.8, groups=["cobble"]); rock("deep_violet", "Deep Violet Stone", "#3a2c52", 2.0, groups=["cobble"])
for i_, n_, c_ in (("amber", "Amber", "#ffae3a"), ("azure", "Azure", "#4fc0ff")): b(f"{i_}_crystal", f"{n_} Crystal", c_, "crystal", 2.0, "pickaxe", 2, D(("crystal_shard", 2, 1.0)), light=9, transparent=True)
b("amethyst_crystal", "Amethyst", "#a06be8", "crystal", 1.8, "pickaxe", 2, D(("crystal_shard", 2, 1.0)), light=6, transparent=True)
rock("copper_rock", "Copper Rock", "#b8734a", 1.6, groups=["cobble"]); rock("verdigris", "Verdigris", "#6aa88f", 1.6, groups=["cobble"]); b("fused_sand", "Fused Sand", "#e6b878", "crystal", 1.2, "pickaxe", 1)
turf("blue_moss_turf", "Blue Moss", "#3f6fa8", "oruna_soil", "#9c5a34"); b("petrified_log", "Petrified Wood", "#a08a78", "log", 2.0, "pickaxe", 1)
for i_, n_, c_, l_ in (("pale", "Pale", "#e9dff0", 0), ("glassleaf", "Glassleaf", "#9fe8f0", 4), ("black", "Blackwood", "#2f2646", 0), ("frost", "Frost", "#d8f0ff", 0)): b(f"{i_}_leaves", f"{n_} Leaves", c_, "leaves", .2, None, 0, D((f"{i_}_sapling", 1, .06), ("stick", 1, .1)), transparent=True, light=l_)
# Moons, second round
rock("moon_basalt", "Moon Basalt", "#4a4c55", 1.8, groups=["cobble"]); b("silver_dust", "Silver Dust", "#d5d8df", "noise", .5, "shovel", groups=["sand"]); b("dark_dust", "Dark Moon Dust", "#6a6c74", "noise", .5, "shovel", groups=["sand"])
b("helion_crystal", "Helion Crystal", "#7df0e0", "crystal", 2.5, "pickaxe", 3, D(("helion", 1, .5), ("crystal_shard", 1, 1.0)), light=10, transparent=True)
b("cinder", "Cinder", "#2c2627", "noise", .5, "shovel"); b("sulfur_block", "Sulfur Crust", "#cfb648", "sand", .8, "pickaxe", 1, D(("sulfur", 2, 1.0))); rock("lava_crust", "Lava Crust", "#46302c", 1.8, light=5)
rock("rime_rock", "Rime Rock", "#8fa8c8", 1.6, groups=["cobble"]); b("clear_ice", "Clear Ice", "#9fd8f5", "ice", .8, "pickaxe", 1, transparent=True); b("frost_crystal", "Frost Crystal", "#bff4ff", "crystal", 2.0, "pickaxe", 2, D(("crystal_shard", 2, 1.0)), light=8, transparent=True)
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
ore("frostglass_ore", "Frostglass Ore", "frostglass", "#78b0dc", "#f0ffff", 3, 3.5, light=4)
# Ores, third round
ore("tin_ore", "Tin Ore", "raw_tin", "#7d7d80", "#c9dbe4", 2); ore("silver_ore", "Silver Ore", "raw_silver", "#7d7d80", "#f4f7fb", 2); ore("quartz_ore", "Quartz Ore", "quartz", "#7d7d80", "#f7dfd8", 1, n=2)
GEMS = [("ruby", "Ruby", "#e0304a"), ("sapphire", "Sapphire", "#3a7bf0"), ("emerald", "Emerald", "#35c46a"), ("diamond", "Diamond", "#a8f4f0"), ("sunstone", "Sunstone", "#ffb52e"), ("fire_opal", "Fire Opal", "#ff6a4a")]
for i_, n_, c_ in GEMS[:4]: ore(f"{i_}_ore", f"{n_} Ore", i_, "#7d7d80", c_, 3, 3.5)
ore("sunstone_ore", "Sunstone Ore", "sunstone", "#5d4679", "#ffb52e", 3, 3.5, light=5); ore("violet_quartz_ore", "Violet Quartz Ore", "quartz", "#5d4679", "#f3c8ff", 1, n=2); ore("violet_tin_ore", "Violet Tin Ore", "raw_tin", "#5d4679", "#c9dbe4", 2)
ore("moon_iron_ore", "Moon Iron Ore", "raw_iron", "#80838b", "#d8a07a", 2); ore("moon_silver_ore", "Moon Silver Ore", "raw_silver", "#80838b", "#f4f7fb", 2); ore("moon_quartz_ore", "Moon Quartz Ore", "quartz", "#80838b", "#f7dfd8", 1, n=2)
ore("ash_iron_ore", "Ash Iron Ore", "raw_iron", "#3a3335", "#d8a07a", 2); ore("ash_ember_ore", "Ash Emberstone Ore", "emberstone", "#3a3335", "#ff7a2a", 1, light=3); ore("fire_opal_ore", "Fire Opal Ore", "fire_opal", "#3a3335", "#ff6a4a", 3, 3.5, light=5); ore("ash_sulfur_ore", "Ash Sulfur Ore", "sulfur", "#3a3335", "#e6d23a", 1, n=3)
ore("ice_copper_ore", "Ice Copper Ore", "raw_copper", "#78b0dc", "#e0763c", 2, n=2); ore("ice_silver_ore", "Ice Silver Ore", "raw_silver", "#78b0dc", "#5a6478", 2); ore("ice_sapphire_ore", "Ice Sapphire Ore", "sapphire", "#78b0dc", "#2f55e0", 3, 3.5)
# The same ore looks different in every rock it sits in: ORE_IN[ore][rock] -> block.
ORE_IN = {}
def hosted(look, name, color, rocks, ores):
    for o_ in ores:
        q = next(x for x in B if x["id"] == o_); i = f"{look}_{o_.replace('violet_', '')}"
        b(i, f"{name} {q['name'].replace('Violet ', '')}", color, "ore", q["hardness"], "pickaxe", q["tier"], q["drops"], ore_color=q["ore_color"], **(dict(light=q["light"]) if q["light"] else {}))
        for r_ in rocks: ORE_IN.setdefault(o_, {})[r_] = i
hosted("slate", "Slate", "#4c5058", ["slate", "basalt"], ["coal_ore", "iron_ore", "copper_ore", "tin_ore", "silver_ore", "gold_ore", "ruby_ore", "sapphire_ore", "diamond_ore"])
hosted("sandstone", "Sandstone", "#d9b26a", ["sandstone"], ["coal_ore", "iron_ore", "copper_ore", "gold_ore"])
hosted("red", "Red", "#a8502c", ["red_rock", "red_sandstone", "red_claystone", "orange_claystone", "umber_claystone"], ["coal_ore", "iron_ore", "copper_ore", "gold_ore"])
hosted("limestone", "Limestone", "#cfc7ae", ["limestone", "cream_claystone"], ["coal_ore", "iron_ore", "copper_ore", "tin_ore"])
hosted("rust", "Rust", "#a4553a", ["rust_rock", "ochre_rock", "plum_rock", "pale_rock", "copper_rock"], ["ember_ore", "violet_iron_ore", "violet_copper_ore", "titanium_ore", "lumite_ore"])
# Plants. Crops: seed item places the sprout, which becomes grows_to after grow_minutes. More crops, saplings and farm tools: farm.py.
plant("tall_grass", "Tall Grass", "#79b83a", D(("wheat_seeds", 1, .15), ("carrot", 1, .04), ("potato", 1, .04), ("tomato_seeds", 1, .04), ("corn_seeds", 1, .04)))
plant("wildflower", "Wildflower", "#f2d24b"); plant("fern", "Fern", "#4f8f4a")
plant("dead_bush", "Dry Bush", "#94723f", D(("stick", 1, .6)))
plant("seaweed", "Seaweed", "#3b8a55"); plant("berry_bush", "Berry Bush", "#b8324a", D(("berry_bush", 1, 1.0), ("berries", 2, 1.0)), form="bush", use="pick", again="berry_bush_bare")
plant("wild_wheat", "Wild Wheat", "#dcbf5a", D(("wheat", 1, 1.0), ("wheat_seeds", 1, .6)))
plant("wheat_sprout", "Wheat Sprout", "#8fb050", D(("wheat_seeds", 1, 1.0)), form="crop", bed=True, grows_to="wheat_young", grow_minutes=4)
plant("wheat_crop", "Wheat", "#e4c455", D(("wheat", 2, 1.0), ("wheat_seeds", 2, 1.0)), form="crop", bed=True, use="pick", again="wheat_sprout")
plant("amber_grass", "Amber Grass", "#eda04c", D(("amber_grass", 1, .6), ("sungrain_seeds", 1, .1), ("glowroot", 1, .05)))
plant("lantern_flower", "Lantern Flower", "#7fe6e0", light=7); plant("sea_lantern_weed", "Glowweed", "#48e0c0", light=6)
plant("ember_bush", "Ember Bush", "#ff8a3a", D(("ember_bush", 1, 1.0), ("ember_fruit", 2, 1.0)), form="bush", use="pick", again="ember_bush_bare")
plant("sungrain_sprout", "Sungrain Sprout", "#d0903a", D(("sungrain_seeds", 1, 1.0)), form="crop", bed=True, grows_to="sungrain_young", grow_minutes=6)
plant("sungrain_crop", "Sungrain", "#ffcf4a", D(("sungrain", 2, 1.0), ("sungrain_seeds", 2, 1.0)), form="crop", bed=True, use="pick", again="sungrain_sprout")
# Plants, second round. wet: stands in water. flat: lies on the ground.
def wetp(id, name, color, **k): plant(id, name, color, wet=True, **k)
def flat(id, name, color, **k): plant(id, name, color, flat=True, **k)
for x in B:
    if x["id"] in ("seaweed", "sea_lantern_weed"): x["wet"] = True
plant("reeds", "Reeds", "#8aa850"); plant("cattail", "Cattail", "#8a5a34"); plant("lavender", "Lavender", "#a765e0"); plant("poppy", "Poppy", "#e0402f"); plant("daisy", "Daisy", "#f7f3e6"); plant("tulip", "Tulip", "#f08aa0")
plant("bluebell", "Bluebell", "#5a7af0"); plant("orchid", "Orchid", "#e07ad0"); plant("sunflower_stem", "Sunflower Stem", "#5f9a3a", D(("stick", 1, .5))); plant("sunflower", "Sunflower", "#f7c52f")
plant("red_mushroom", "Red Mushroom", "#d8362f"); plant("brown_mushroom", "Brown Mushroom", "#a87a50"); plant("big_fern", "Big Fern", "#3f8a3a"); plant("agave", "Agave", "#7fa08a"); plant("dry_grass", "Dry Grass Tuft", "#c9b45a", D(("dry_grass", 1, 1.0), ("wheat_seeds", 1, .1))); plant("snow_grass", "Frosted Grass", "#c4d8d4")
plant("vines", "Vines", "#4a8a34"); plant("roots", "Hanging Roots", "#8a6a48", D(("stick", 1, .4))); plant("stalagmite", "Stalagmite", "#8a857e"); plant("stalactite", "Stalactite", "#8a857e"); plant("icicle", "Icicle", "#bfe6ff")
plant("glow_shroom", "Glow Mushroom", "#5ce1ff", light=8); plant("glow_vine", "Glow Vine", "#ffc46b", light=7); plant("crystal_cluster", "Crystal Cluster", "#b78cff", D(("crystal_shard", 1, 1.0)), light=6)
flat("cherry_petals", "Cherry Petals", "#f7b8d2"); flat("fallen_leaves", "Fallen Leaves", "#c8702e"); flat("lily_pad", "Lily Pad", "#4f9a3f"); flat("pebbles", "Pebbles", "#9a958e"); flat("clover", "Clover", "#5fa84a"); flat("glow_moss", "Glow Moss", "#4fd8a0", light=5)
wetp("kelp", "Kelp", "#5f7a2c"); wetp("kelp_tip", "Kelp Tip", "#7f9a38", drops=D(("kelp", 1, 1.0))); wetp("sea_grass", "Sea Grass", "#4a9a58"); wetp("pink_fan", "Pink Sea Fan", "#ff8fb8"); wetp("blue_fan", "Blue Sea Fan", "#5a9af0"); wetp("gold_fan", "Golden Sea Fan", "#f7c04a")
wetp("anemone", "Anemone", "#ff9a70", light=4); wetp("glow_kelp", "Glow Kelp", "#2f9aa0", light=4); wetp("glow_kelp_tip", "Glow Kelp Tip", "#6ff0e0", light=9, drops=D(("glow_kelp", 1, 1.0))); wetp("violet_fan", "Violet Sea Fan", "#b06af0", light=3)
plant("ribbon_grass", "Ribbon Grass", "#a05ad0", D(("ribbon_grass", 1, 1.0), ("sungrain_seeds", 1, .1))); plant("coil_fern", "Coil Fern", "#d8503a"); plant("star_bloom", "Star Bloom", "#ffe07a", light=6); plant("glass_reed", "Glass Reed", "#8fe8f0", light=4); plant("bulb_stem", "Bulb Stem", "#5a8a80"); plant("bulb_flower", "Bulb Flower", "#ffb04a", light=9)
plant("sky_grass", "Sky Grass", "#52b09a"); flat("dusk_petals", "Dusk Petals", "#a86ae0"); flat("ember_moss", "Ember Moss", "#f0803a", light=3); plant("ember_vent", "Ember Vent", "#ff7a2a", D(("sulfur", 1, 1.0)), light=9); plant("frost_bloom", "Frost Bloom", "#d8f8ff", light=6)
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
# Building blocks, second round
def made(id, name, color, pat="brick", hard=1.8, tool="pickaxe", tier=1, **k): b(id, name, color, pat, hard, tool, tier, **k)
POLISH = [("granite", "Granite", "#b0917f"), ("marble", "Marble", "#eeece6"), ("basalt", "Basalt", "#3c3b45"), ("limestone", "Limestone", "#d8d0b8"), ("slate", "Slate", "#565b64"), ("hexstone", "Hexstone", "#565070"), ("moonstone", "Moonstone", "#8f929a"), ("ash_rock", "Ash Rock", "#453d40"), ("rime_rock", "Rime Rock", "#a3bad6")]
for i_, n_, c_ in POLISH: made(f"polished_{i_}", f"Polished {n_}", c_, "panel"); made(f"{i_}_bricks", f"{n_} Bricks", c_)
for i_, n_, c_ in (("sandstone", "Sandstone", "#dfba74"), ("red_sandstone", "Red Sandstone", "#bf6b40"), ("ochre", "Ochre", "#d9965a"), ("plum", "Plum", "#7a465c")): made(f"{i_}_bricks", f"{n_} Bricks", c_)
made("mossy_bricks", "Mossy Bricks", "#72805e"); made("marble_pillar", "Marble Pillar", "#e9e6df", "log"); made("obsidian_tiles", "Obsidian Tiles", "#2c2140", "panel", 6, light=3); made("ice_bricks", "Ice Bricks", "#9ccdf2")
for i_, n_, c_ in (("red", "Red", "#b5432f"), ("blue", "Blue", "#2f5f9a"), ("green", "Green", "#4a7a4a"), ("slate", "Grey", "#5a5f6a")): made(f"{i_}_roof", f"{n_} Roof Tiles", c_, "brick", 1.4)
made("path_stones", "Path Stones", "#9a948a", "cobble", 1.2)
made("alloy_block", "Alloy Block", "#aeb6c0", "metal", 4, "pickaxe", 2); made("metal_panel", "Metal Panel", "#8e95a0", "panel", 3); made("metal_grate", "Metal Grate", "#6b727c", "metal", 2.5, transparent=True); made("orange_trim", "Orange Trim", "#e07a2c", "metal", 3); made("navy_panel", "Navy Panel", "#1d2463", "panel", 3)
made("lantern", "Lantern", "#ffa63d", "lamp", .8, None, 0, light=15); made("azure_lamp", "Azure Lamp", "#4fc0ff", "lamp", .8, None, 0, light=15); made("amber_lamp", "Amber Lamp", "#ffb84a", "lamp", .8, None, 0, light=15); made("energy_block", "Energy Block", "#4fc8ff", "crystal", 2.5, light=14)
W3 = lambda id, name, color, pat="wool", hard=.6, **k: made(id, name, color, pat, hard, None, 0, **k)
W3("red_awning", "Red Striped Awning", "#d8433a"); W3("blue_awning", "Blue Striped Awning", "#3a6bc8"); W3("gold_awning", "Gold Striped Awning", "#e3a83a"); W3("navy_banner", "Navy Banner", "#1d2463")
made("bookshelf", "Bookshelf", "#a9743f", "planks", 1.4, "axe", 0); made("barrel", "Barrel", "#8a5a30", "crate", 1.5, "axe", 0); made("crate", "Crate", "#b08048", "crate", 1.2, "axe", 0); W3("hay_bale", "Hay Bale", "#dcb84a"); W3("thatch", "Thatch", "#c9a552")
DYES = [("red", "Red", "#c8352f"), ("orange", "Orange", "#e8802f"), ("yellow", "Yellow", "#f2cc3a"), ("green", "Green", "#4f9a3f"), ("blue", "Blue", "#2f5fc8"), ("purple", "Purple", "#8b4fd0"), ("pink", "Pink", "#f09ac0"), ("black", "Black", "#2a2a30")]
for i_, n_, c_ in DYES: W3(f"{i_}_wool", f"{n_} Wool", c_, groups=["wool"])
for i_, n_, c_ in DYES[:1] + DYES[2:6]: made(f"{i_}_glass", f"{n_} Glass", c_, "glass", .3, None, 0, transparent=True)
library.blocks(b, D, B)   # third round: rocks, ground, crystals, corals and building materials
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
                     ("aluminium", "Aluminium", "#e6ebef", "#d59a7d"), ("titanium", "Titanium", "#b9c9d4", "#dfe8ee"), ("tungsten", "Tungsten", "#7f8d84", "#9fb0a0"), ("tin", "Tin", "#bccfd8", "#c9dbe4"), ("silver", "Silver", "#eef2f7", "#f4f7fb")]:
    it(f"raw_{i}", f"Raw {n}", src, "lump"); it(f"{i}_ingot", f"{n} Ingot", c, "ingot")
it("lumite", "Lumite", "#c65cff", "gem"); it("helion", "Helion", "#7df0e0", "gem", fuel=64); it("frostglass", "Frostglass", "#d8fbff", "gem")
it("quartz", "Quartz", "#f7e6e0", "gem"); [it(i_, n_, c_, "gem") for i_, n_, c_ in GEMS]; it("bronze_ingot", "Bronze Ingot", "#c98a4a", "ingot")
it("crystal_shard", "Crystal Shard", "#b78cff", "gem"); it("sulfur", "Sulfur", "#e6d23a", "lump", fuel=2); it("alloy_ingot", "Alloy Ingot", "#aeb6c0", "ingot"); it("paper", "Paper", "#f2ead6", "generic"); it("book", "Book", "#8a3a34", "generic")
for i_, n_, c_ in DYES: it(f"{i_}_dye", f"{n_} Dye", c_, "lump")
library.items(it)
it("raw_rubber", "Raw Rubber", "#efe8d2", "lump"); it("rubber", "Rubber", "#3a3a3e", "lump")
it("clay_brick", "Brick", "#a4533f", "ingot"); it("leather", "Leather", "#a0683c", "generic")
it("wheat", "Wheat", "#e4c455", "food"); it("wheat_seeds", "Wheat Seeds", "#9cb45a", "seed", places="wheat_sprout")
it("sungrain", "Sungrain", "#ffcf4a", "food"); it("sungrain_seeds", "Sungrain Seeds", "#d39a3c", "seed", places="sungrain_sprout")
MEALS = dict(raw_meat="meats", raw_fish="fishes", cooked_meat="cooked_meats", cooked_fish="cooked_fishes") # more of each: creatures.py
for id, n, c, f in [("apple", "Apple", "#d8343a", 4), ("berries", "Berries", "#b8324a", 2), ("ember_fruit", "Ember Fruit", "#ff8a3a", 4), ("bread", "Bread", "#c98f45", 6),
                    ("sunbread", "Sunbread", "#f2b742", 6), ("raw_meat", "Game Meat", "#d86a6a", 2), ("cooked_meat", "Cooked Meat", "#8c4a2c", 8),
                    ("raw_fish", "Raw Fish", "#8fb4c4", 2), ("cooked_fish", "Cooked Fish", "#d2a878", 6), ("travel_meal", "Travel Meal", "#5cae7a", 12),
                    ("cherries", "Cherries", "#d02a48", 3), ("coconut", "Coconut", "#8a5f3a", 4), ("star_fruit", "Star Fruit", "#ffd84a", 5), ("maple_syrup", "Maple Syrup", "#c8691f", 5), ("dried_kelp", "Dried Kelp", "#4a5a2a", 2),
                    ("mushroom_stew", "Mushroom Stew", "#b9805a", 8), ("fish_stew", "Fish Stew", "#d8945a", 10), ("fruit_salad", "Fruit Salad", "#f0a04a", 9), ("glow_broth", "Glow Broth", "#5ce1d0", 9), ("berry_pie", "Berry Pie", "#b0486a", 9)]:
    it(id, n, c, "food", food=f, **({"groups": [MEALS[id]]} if id in MEALS else {}))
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
it("ship_pelican", "Pelican", "#ef7f2f", "generic", 1, info="Slow, with a huge hold and ten seats. Built for trade, and for taking everybody along.", **V(kind="ship", seats=10, cargo=81, speed_low=70, speed_high=1200, needs_fuel=False, boost=True, high_altitude=1000))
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
for i, tm in (("iron", 4), ("copper", 4), ("gold", 6), ("aluminium", 6), ("titanium", 10), ("tungsten", 14), ("tin", 4), ("silver", 5)): r(f"{i}_ingot", 1, f, (f"raw_{i}", 1), time=tm)
r("charcoal", 1, f, ("#logs", 1), time=6); r("glass", 1, f, ("#sand", 1), time=4); r("rubber", 1, f, ("raw_rubber", 1), time=4)
r("clay_brick", 2, f, ("clay", 1), time=5); r("stone", 1, f, ("cobblestone", 1), time=4)
r("cooked_meat", 1, f, ("raw_meat", 1), time=5); r("cooked_fish", 1, f, ("raw_fish", 1), time=5)
r("bread", 1, h, ("wheat", 3)); r("sunbread", 1, h, ("sungrain", 3)); r("travel_meal", 2, t, ("bread", 1), ("sunbread", 1), ("#cooked_meats", 1))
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

# second round
for i_, _, _ in POLISH: r(f"polished_{i_}", 4, t, (i_, 4)); r(f"{i_}_bricks", 4, t, (f"polished_{i_}", 4))
for a_, o_ in (("sandstone", "sandstone_bricks"), ("red_sandstone", "red_sandstone_bricks"), ("ochre_rock", "ochre_bricks"), ("plum_rock", "plum_bricks"), ("blue_ice", "ice_bricks")): r(o_, 4, t, (a_, 4))
r("sandstone", 1, h, ("sand", 4)); r("red_sandstone", 1, h, ("red_sand", 4)); r("packed_snow", 1, h, ("snow_block", 4)); r("clear_ice", 1, h, ("ice", 4))
r("mossy_cobblestone", 1, h, ("cobblestone", 1), ("moss_block", 1)); r("mossy_bricks", 1, h, ("stone_bricks", 1), ("moss_block", 1)); r("marble_pillar", 2, t, ("marble", 2)); r("obsidian_tiles", 4, t, ("obsidian", 4))
r("path_stones", 4, t, ("gravel", 2), ("#cobble", 2)); r("coarse_dirt", 2, h, ("dirt", 1), ("gravel", 1)); r("slate_roof", 8, t, ("slate", 4))
for c_ in ("red", "blue", "green"): r(f"{c_}_roof", 8, t, ("clay_brick", 4), (f"{c_}_dye", 1))
r("alloy_ingot", 2, t, ("iron_ingot", 1), ("copper_ingot", 1)); r("alloy_block", 1, t, ("alloy_ingot", 9)); r("alloy_ingot", 9, h, ("alloy_block", 1), id="alloy_ingot_from_block")
r("metal_panel", 8, t, ("alloy_ingot", 2)); r("metal_grate", 8, t, ("iron_ingot", 2)); r("orange_trim", 4, t, ("metal_panel", 4), ("orange_dye", 1)); r("navy_panel", 4, t, ("metal_panel", 4), ("blue_dye", 1), ("black_dye", 1))
r("lantern", 2, t, ("glass", 1), ("iron_ingot", 1), ("torch", 2)); r("azure_lamp", 2, t, ("glass", 2), ("crystal_shard", 2), ("blue_dye", 1)); r("amber_lamp", 2, t, ("glass", 2), ("crystal_shard", 2), ("orange_dye", 1)); r("energy_block", 2, t, ("crystal_shard", 6), ("alloy_ingot", 1), ("glass", 1))
for c_, d_ in (("red", "red"), ("blue", "blue"), ("gold", "yellow")): r(f"{c_}_awning", 4, t, ("#wool", 2), (f"{d_}_dye", 1), ("stick", 2))
r("navy_banner", 2, t, ("#wool", 2), ("blue_dye", 1), ("yellow_dye", 1)); r("paper", 3, h, ("reeds", 3)); r("paper", 3, h, ("glass_reed", 3), id="paper_from_glass_reed"); r("book", 1, h, ("paper", 3), ("leather", 1)); r("bookshelf", 1, t, ("#planks", 6), ("book", 3))
r("barrel", 2, t, ("#planks", 6), ("iron_ingot", 1)); r("crate", 4, t, ("#planks", 6), ("stick", 2)); r("hay_bale", 1, h, ("wheat", 9)); r("wheat", 9, h, ("hay_bale", 1), id="wheat_from_block"); r("thatch", 2, h, ("dry_grass", 4)); r("thatch", 2, h, ("amber_grass", 4), id="thatch_from_amber")
DYE_FROM = dict(red=["poppy", "berries", "coil_fern"], orange=["ember_fruit", "fallen_leaves", "ember_moss"], yellow=["sunflower", "sulfur", "star_bloom"], green=["fern", "seaweed", "sky_grass"], blue=["bluebell", "lantern_flower"], purple=["lavender", "ribbon_grass", "dusk_petals"], pink=["tulip", "cherry_petals"], black=["#coal"])
for c_, l_ in DYE_FROM.items():
    for k_, s_ in enumerate(l_): r(f"{c_}_dye", 2, h, (s_, 1), id=f"{c_}_dye" + (f"_{k_ + 1}" if k_ else ""))
r("pink_dye", 2, h, ("red_dye", 1), ("daisy", 1), id="pink_dye_mixed")
for c_, _, _ in DYES: r(f"{c_}_wool", 4, h, ("#wool", 4), (f"{c_}_dye", 1))
for c_ in ("red", "yellow", "green", "blue", "purple"): r(f"{c_}_glass", 8, t, ("glass", 8), (f"{c_}_dye", 1))
r("maple_syrup", 1, f, ("maple_log", 1), time=8); r("dried_kelp", 1, f, ("kelp", 1), time=3); r("mushroom_stew", 1, h, ("red_mushroom", 1), ("brown_mushroom", 1), ("berries", 1)); r("fish_stew", 1, t, ("#cooked_fishes", 1), ("dried_kelp", 1), ("brown_mushroom", 1))
r("fruit_salad", 2, h, ("apple", 1), ("cherries", 1), ("coconut", 1)); r("fruit_salad", 2, h, ("ember_fruit", 1), ("star_fruit", 1), ("berries", 1), id="fruit_salad_two_worlds"); r("glow_broth", 1, t, ("glow_kelp", 2), ("#fishes", 1)); r("berry_pie", 1, t, ("wheat", 2), ("berries", 3))

# third round: ores, then everything in library.py
r("bronze_ingot", 3, t, ("copper_ingot", 2), ("tin_ingot", 1))
library.recipes(r, h, t, f)

# ================= PLANETS =================
C = json.load(open(f"{OUT}/maps.json"))["biome_colors"]
def T(kind, log, leaves, d): return dict(kind=kind, log=log, leaves=leaves, density=d)
def P(**k): return [dict(block=a, density=v) for a, v in k.items()]
def tall(block, d, n=1, tip=None, **k): return [dict(block=block, density=d, **({"tall": n} if n > 1 else {}), **({"tip": tip} if tip else {}), **k)]
def patch(block, d, **k): return [dict(block=block, density=d, clump=True, **k)] # grows in groups
def pads(d): return [dict(block="lily_pad", density=d, floats=True)]
# land: how strongly each landform shows, 0 to 1: rough hills, river, mesa, canyon, dune, alp (sharp mountains), karst (rock pillars), spire (needles), hex (basalt columns), crack, step (terraces), volcano
def bio(id, name, top, under, rock, land, trees=(), plants=(), say="", color=None, **k):
    land = land if isinstance(land, dict) else dict(rough=land)
    return dict(id=id, name=name, map_color="#" + C[id] if id in C else color, top=top, under=under, rock=rock, land=land, trees=list(trees), plants=list(plants), animals=[], discover_text=say, **k)
# One kind of vein: height range, blocks in a vein, veins per 16x16 blocks. wall: how often it shows in cave walls. hosts: how it looks in other rocks.
def o(block, lo, hi, vein, n, biomes=None): return dict(block=block, min_y=lo, max_y=hi, vein=vein, per_chunk=n, biomes=biomes, **(dict(wall=n) if block.endswith("_ore") else {}), **(dict(hosts=ORE_IN[block]) if block in ORE_IN else {}))
def tree(kind, wood): return lambda d: T(kind, f"{wood}_log", f"{wood}_leaves", d)
oak, birch, spruce, palm, aca = (tree(k, k) for k in ("oak", "birch", "spruce", "palm", "acacia"))
rub = lambda d: T("oak", "rubber_log", "palm_leaves", d)
jungle, redwood, cherry, maple, bamboo, mangrove, cypress = tree("jungle", "oak"), tree("redwood", "redwood"), tree("cherry", "cherry"), tree("maple", "maple"), tree("bamboo", "bamboo"), tree("mangrove", "mangrove"), tree("cypress", "cypress")
gl, dusk, puff, crimson, cap = tree("maple", "goldleaf"), tree("oak", "duskwood"), tree("puff", "duskwood"), tree("flat", "crimson"), tree("mushroom", "glowcap")
willow, pine, baobab = tree("willow", "oak"), tree("pine", "spruce"), tree("baobab", "acacia")
coil = lambda log, leaf, d: T("coil", f"{log}_log", f"{leaf}_leaves", d)
bush = lambda leaf, d, log="oak_log": T("bush", log, leaf, d)
rock_ = lambda a, d, b=None: T("boulder", a, b, d)
log_ = lambda w, d, m=None: T("log", f"{w}_log", m, d)
coral = lambda a, b, d: T("coral", a, b, d)
G, DI, S, VS, OS = "grass_block", "dirt", "stone", "violet_stone", "oruna_soil"
CLAY = ["orange_claystone", "red_claystone", "red_claystone", "cream_claystone", "orange_claystone", "umber_claystone", "red_claystone", "orange_claystone", "cream_claystone", "umber_claystone"]
MESA = ["rust_rock", "rust_rock", "ochre_rock", "rust_rock", "pale_rock", "ochre_rock", "plum_rock", "rust_rock"]
SAND = ["sandstone", "sandstone", "limestone", "sandstone", "orange_claystone", "sandstone"]
REEF = ["coral_block", "blue_coral", "yellow_coral", "purple_coral", "red_coral", "orange_coral"]
earth = [
 bio("ocean", "Ocean", "sand", "sand", S, .3, [rock_("stone", .03, "mossy_stone"), coral("coral_block", "purple_coral", .02)], P(seaweed=.12, sea_grass=.35) + tall("kelp", .05, 9, "kelp_tip", clump=True) + P(pink_fan=.01), "Blue all the way to the edge of the sky.", sea=True),
 bio("deep_ocean", "Deep Ocean", "gravel", "gravel", "basalt", dict(rough=.6, crack=.7), [T("vent", "basalt", "magma_rock", .006), rock_("basalt", .02), T("fanpile", "pale_coral", None, .008)], P(anemone=.02, gold_fan=.01), "Something very large is breathing down there.", sea=True, crack_fill="magma_rock"),
 bio("coral_reef", "Coral Reef", "sand", "sand", "limestone", dict(rough=.3, step=.4), [coral("coral_block", "orange_coral", .10), coral("purple_coral", "blue_coral", .08), T("tubes", "yellow_coral", "purple_coral", .07), T("fanpile", "red_coral", None, .05), T("tubes", "sponge", None, .02)], P(sea_grass=.12, pink_fan=.12, blue_fan=.10, gold_fan=.08, anemone=.07), "A city, built by no one.", sea=True, heads=REEF),
 bio("beach", "Beach", "sand", "sand", "sandstone", .05, [palm(.05), rock_("limestone", .01)], P(agave=.01, dry_grass=.03, pebbles=.02), "Your first footprints here. Anyone's first."),
 bio("grassland", "Grassland", G, DI, S, dict(rough=.2, river=.9), [oak(.028), rock_("stone", .006, "mossy_stone"), bush("oak_leaves", .02)], patch("tall_grass", .55) + P(tall_grass=.22, wild_wheat=.03, berry_bush=.012, daisy=.03, wildflower=.03) + patch("poppy", .05) + patch("bluebell", .05) + patch("lavender", .06) + patch("clover", .08) + pads(.05), "Good ground for a town.", falls=1),
 bio("temperate_forest", "Temperate Forest", G, DI, S, dict(rough=.4, river=.9), [oak(.175), birch(.09), log_("oak", .03, "moss_block"), rock_("mossy_stone", .02, "stone"), bush("oak_leaves", .06)], patch("tall_grass", .30) + P(tall_grass=.07, fern=.10, berry_bush=.03, brown_mushroom=.012) + patch("bluebell", .07) + patch("lavender", .06) + patch("clover", .05) + pads(.08), "Every tree here planted itself."),
 bio("taiga", "Taiga", "cold_grass", DI, "granite", dict(rough=.5, river=.8), [spruce(.30), pine(.05), log_("spruce", .03, "moss_block"), rock_("granite", .03, "mossy_stone")], P(fern=.12, berry_bush=.04, red_mushroom=.012, brown_mushroom=.01, tall_grass=.05) + patch("clover", .03), "Quiet enough to hear snow land.", snow_y=150, snow="snow_block"),
 bio("tundra", "Tundra", "snow_block", DI, "slate", dict(rough=.25, river=.6), [spruce(.01), rock_("slate", .012, "snow_block")], P(dead_bush=.02, snow_grass=.16, pebbles=.02), "Flat, white and honest."),
 bio("ice_cap", "Ice Cap", "snow_block", "packed_snow", "ice", dict(rough=.35, crack=.6, spire=.10), [T("icespike", "blue_ice", "packed_snow", .003)], (), "The top of the world. Or the bottom.", crack_fill="blue_ice"),
 bio("desert", "Desert", "sand", "sand", "sandstone", dict(rough=.15, dune=1), [T("cactus", "cactus", None, .025), T("dead", "acacia_log", None, .003), rock_("sandstone", .004)], P(dead_bush=.02, dry_grass=.02, agave=.006), "The sand keeps nothing it is given.", strata=SAND, arches=.02),
 bio("savanna", "Savanna", "savanna_grass", DI, "red_sandstone", dict(rough=.2, river=.5, mesa=.12), [aca(.045), baobab(.005), bush("acacia_leaves", .03, "acacia_log"), rock_("red_sandstone", .01)], P(dry_grass=.4, tall_grass=.05, wild_wheat=.02, berry_bush=.01), "Everything here can see everything else."),
 bio("rainforest", "Rainforest", "jungle_grass", DI, "limestone", dict(rough=.55, river=1), [jungle(.10), palm(.09), rub(.08), oak(.05), bush("palm_leaves", .15, "palm_log"), log_("rubber", .02, "moss_block")], P(fern=.12, big_fern=.12, tall_grass=.10, berry_bush=.02, orchid=.03, brown_mushroom=.01) + pads(.3), "Green above, green below, and very loud."),
 bio("wetland", "Wetland", "mud", "clay", S, dict(rough=.04, river=1.6), [cypress(.03), willow(.06), oak(.02), log_("oak", .02, "moss_block")], tall("reeds", .16, 2, clump=True) + tall("cattail", .08, clump=True) + P(tall_grass=.2, fern=.06) + pads(.5), "Half land, half water, undecided."),
 bio("mountains", "Mountains", G, DI, S, dict(rough=.8, alp=1), [spruce(.10), pine(.03), rock_("stone", .02)], patch("tall_grass", .45) + P(tall_grass=.14, daisy=.03, fern=.02) + patch("lavender", .07) + patch("poppy", .03) + patch("clover", .05), "Up here you can almost see the station.", rock_y=146, snow_y=172, snow="snow_block"),
 bio("red_outback", "Red Outback", "red_sand", "red_sand", "red_rock", dict(rough=.25, mesa=.3, dune=.3), [aca(.02), rock_("red_rock", .008), bush("acacia_leaves", .02, "acacia_log")], P(dead_bush=.04, dry_grass=.14), "Red earth, wide sky, long shadows."),
 bio("cherry_grove", "Cherry Grove", G, DI, "granite", dict(rough=.6, river=.9, step=.3), [cherry(.15), oak(.02), bush("cherry_leaves", .03, "cherry_log"), rock_("granite", .02, "mossy_stone")], P(cherry_petals=.35, tall_grass=.1, tulip=.03, daisy=.02) + pads(.2), "Spring decided to stay."),
 bio("autumn_forest", "Autumn Forest", "autumn_grass", DI, "slate", dict(rough=.45, river=.9), [maple(.14), birch(.05), oak(.03), log_("maple", .03, "moss_block"), rock_("slate", .015, "mossy_stone")], P(fallen_leaves=.35, fern=.05, red_mushroom=.012, brown_mushroom=.015, berry_bush=.03) + pads(.05), "The whole hill is on fire, and nothing burns."),
 bio("redwood_forest", "Redwood Forest", "forest_floor", DI, "granite", dict(rough=.6, river=.8), [redwood(.15), spruce(.05), log_("redwood", .04, "moss_block"), rock_("mossy_stone", .03)], P(big_fern=.18, fern=.16, brown_mushroom=.02), "They were tall before anyone could count."),
 bio("karst_forest", "Karst Forest", "jungle_grass", DI, "limestone", dict(rough=.3, river=1, karst=1), [bamboo(.16), oak(.03), pine(.05), cherry(.02), bush("bamboo_leaves", .05, "bamboo_log")], P(fern=.14, tall_grass=.12, orchid=.03) + pads(.35), "Someone stood the mountains on end."),
 bio("canyonlands", "Canyonlands", "red_sand", "orange_claystone", "red_claystone", dict(rough=.25, mesa=.8, canyon=1), [T("hoodoo", "red_claystone", "cream_claystone", .02), T("cactus", "cactus", None, .012), bush("cypress_leaves", .01, "cypress_log")], P(dead_bush=.03, dry_grass=.06, agave=.01), "A river had a very long time and nothing else to do.", strata=CLAY, arches=.16),
 bio("mangrove", "Mangrove", "mud", "mud", S, dict(rough=.03, river=1.8), [mangrove(.2)], P(fern=.08) + tall("reeds", .08, 2, clump=True) + pads(.2), "The trees went for a walk and stopped halfway."),
 bio("flower_meadow", "Flower Meadow", G, DI, S, dict(rough=.25, river=.7), [oak(.007), willow(.004), bush("cherry_leaves", .01, "cherry_log")], patch("lavender", .11) + patch("poppy", .09) + patch("tulip", .08) + patch("bluebell", .07) + patch("sunflower", .02) + patch("tall_grass", .4) + P(daisy=.03, tall_grass=.12), "Somebody spilled every colour at once."),
 bio("basalt_coast", "Basalt Coast", "basalt", "basalt", "basalt", dict(rough=.15, hex=1), [bush("oak_leaves", .01, "oak_log")], P(fern=.04, tall_grass=.03), "Somebody very large was paving a road.", "#46505a"),
 bio("volcanic", "Volcanic Land", "black_sand", "basalt", "basalt", dict(rough=.4, volcano=1, hex=.4, crack=.35), [T("dead", "spruce_log", None, .01), rock_("basalt", .03, "obsidian")], P(ember_vent=.01, dead_bush=.02, fern=.03), "The ground is still making up its mind.", lava="magma_rock", crack_fill="magma_rock"),
 bio("kelp_forest", "Kelp Forest", "gravel", "sand", S, dict(rough=.5, step=.3), [rock_("mossy_stone", .05), T("fanpile", "orange_coral", None, .01)], tall("kelp", .28, 24, "kelp_tip", clump=True) + P(sea_grass=.12, seaweed=.06, anemone=.02), "A forest that sways to somebody else's wind.", sea=True),
 bio("steppe", "Steppe", "steppe_grass", DI, S, dict(rough=.22, river=.4), [bush("acacia_leaves", .004, "acacia_log"), rock_("stone", .005)], P(dry_grass=.42, lavender=.02, wild_wheat=.02), "Wind, grass, and more wind."),
 bio("scrubland", "Scrubland", "coarse_dirt", DI, "limestone", dict(rough=.45, river=.6), [cypress(.05), pine(.03), bush("cypress_leaves", .10, "cypress_log"), oak(.01), rock_("limestone", .03)], P(dry_grass=.14, lavender=.05, agave=.02, poppy=.02, tall_grass=.05), "It smells of thyme and warm stone."),
 bio("frozen_sea", "Frozen Sea", "gravel", "gravel", S, .3, [T("berg", "blue_ice", "packed_snow", .008)], P(seaweed=.04, anemone=.02), "The sea here creaks like an old house.", sea=True, floes=True),
 bio("oasis", "Oasis", "jungle_grass", "sand", "sandstone", dict(rough=.05, river=2), [palm(.22), bush("palm_leaves", .06, "palm_log")], P(tall_grass=.16, fern=.08, orchid=.02) + tall("reeds", .1, 2, clump=True) + pads(.3), "Proof that the desert is hiding something."),
 bio("salt_flat", "Salt Flat", "salt_block", "salt_block", "limestone", dict(rough=.02), [rock_("salt_block", .002)], (), "The sky, twice."),
 bio("sea_shelf", "Sea Shelf", "sand", "sand", "limestone", dict(rough=.4, step=.3), [coral("orange_coral", "coral_block", .03), rock_("limestone", .03, "mossy_stone"), T("tubes", "purple_coral", "coral_block", .02)], P(sea_grass=.42, pink_fan=.03, gold_fan=.03, anemone=.015) + tall("kelp", .04, 10, "kelp_tip", clump=True), "Sunlight all the way to the floor.", sea=True)]
oruna = [
 bio("shallow_sea", "Shallow Sea", "salt_block", "salt_block", VS, dict(rough=.3, step=.3), [coral("glow_coral", "purple_coral", .03), T("fanpile", "ember_coral", None, .015)], P(sea_lantern_weed=.10, violet_fan=.06, sea_grass=.10) + tall("glow_kelp", .04, 8, "glow_kelp_tip", clump=True), "Warm, teal and glowing from below.", sea=True),
 bio("teal_deep", "Teal Deep", OS, OS, "deep_violet", dict(rough=.7, crack=.6, hex=.3), [T("vent", "hexstone", "magma_rock", .006), T("shards", "azure_crystal", "amethyst_crystal", .008)], P(sea_lantern_weed=.03, violet_fan=.03) + tall("glow_kelp", .03, 14, "glow_kelp_tip", clump=True), "The light goes further down than it should.", sea=True, crack_fill="azure_crystal"),
 bio("salt_shore", "Salt Shore", "salt_block", "salt_block", "pale_rock", .08, [T("hoodoo", "pale_rock", "salt_block", .005)], tall("glass_reed", .06, 2, clump=True), "It crunches like snow. It is not snow."),
 bio("amber_plains", "Amber Plains", "amber_turf", OS, "ochre_rock", dict(rough=.25, river=.6, mesa=.35), [gl(.022), puff(.015), rock_("ochre_rock", .01, "rust_rock")], patch("amber_grass", .5) + P(amber_grass=.24, ember_bush=.02, lantern_flower=.015) + patch("star_bloom", .03) + patch("ember_moss", .04), "The grass is the colour of a sunset, all day.", arches=.05, strata=MESA),
 bio("goldleaf_forest", "Goldleaf Forest", "goldleaf_turf", OS, "ochre_rock", dict(rough=.45, river=.7), [gl(.155), dusk(.03), log_("goldleaf", .02, "sky_turf"), rock_("ochre_rock", .02)], patch("amber_grass", .4) + P(amber_grass=.14, ember_bush=.04, lantern_flower=.03, coil_fern=.05), "It never stops being autumn."),
 bio("violet_highlands", "Violet Highlands", VS, VS, VS, dict(rough=.8, alp=1, spire=.15), [dusk(.05), T("shards", "amethyst_crystal", None, .006)], P(ribbon_grass=.12, lantern_flower=.02, crystal_cluster=.01), "Two moons, and nothing between you and them.", snow_y=196, snow="salt_block"),
 bio("crystal_fields", "Crystal Fields", "deep_violet", VS, VS, dict(rough=.45, spire=.3, canyon=.3), [T("crystal", "lumite_crystal", "amethyst_crystal", .05), T("shards", "amethyst_crystal", "azure_crystal", .10)], P(lantern_flower=.03, crystal_cluster=.10, ribbon_grass=.08), "They hum when you walk past."),
 bio("rust_desert", "Rust Desert", "red_sand", "red_sand", "rust_rock", dict(rough=.2, dune=1, mesa=.25), [T("dead", "duskwood_log", None, .004), rock_("rust_rock", .006, "plum_rock")], P(dead_bush=.02, ember_vent=.003), "Dry since before anyone could be thirsty.", strata=MESA, arches=.10),
 bio("domelands", "Domelands", "amber_turf", OS, "plum_rock", dict(rough=.15), [puff(.015)], P(ember_bush=.01, coil_fern=.10, amber_grass=.10), "Perfectly round. Nobody knows why.", features=[dict(kind="dome", block="dome_shell", radius=[25, 70])], strata=["plum_rock"]),
 bio("pale_cap", "Pale Cap", "packed_snow", "ice", "rime_rock", dict(rough=.4, spire=.25, crack=.4), [T("shards", "frost_crystal", "azure_crystal", .01)], P(frost_bloom=.02), "Cold air, lilac light.", crack_fill="blue_ice"),
 bio("mesa_lands", "Mesa Lands", "red_sand", "rust_rock", "rust_rock", dict(rough=.2, mesa=1, canyon=.5), [T("hoodoo", "rust_rock", "pale_rock", .015), puff(.012), T("dead", "duskwood_log", None, .003)], P(dead_bush=.03, ember_moss=.05, coil_fern=.02), "Whole countries, one shelf above the next.", strata=MESA, arches=.22),
 bio("bloom_thicket", "Bloom Thicket", "bloom_turf", OS, "plum_rock", dict(rough=.4, river=.8, mesa=.2), [puff(.15), dusk(.03), bush("duskwood_leaves", .05, "duskwood_log")], P(ribbon_grass=.2, dusk_petals=.22, lantern_flower=.03, star_bloom=.02), "Purple, box-shaped and very pleased with itself."),
 bio("glow_marsh", "Glow Marsh", "marsh_turf", OS, "hexstone", dict(rough=.06, river=2), [cap(.10), cap(.05), bush("glowcap_leaves", .03, "glowcap_log")], P(glow_moss=.12, glow_shroom=.08) + tall("glass_reed", .10, 2, clump=True) + tall("bulb_stem", .05, 3, "bulb_flower", clump=True) + pads(.25), "Nobody here needs a torch."),
 bio("sky_isles", "Sky Isles", "sky_turf", OS, "pale_rock", dict(rough=.4, karst=.35), [gl(.06), puff(.05), rock_("pale_rock", .01)], P(sky_grass=.35, star_bloom=.03, lantern_flower=.03), "The ground forgot to come down.", isles=.62, arches=.10),
 bio("hex_barrens", "Hex Barrens", "hexstone", "hexstone", "hexstone", dict(rough=.3, hex=1, crack=.5), [T("shards", "amber_crystal", None, .008), T("spire", "hexstone", None, .003)], P(ember_vent=.01, crystal_cluster=.01), "Every stone has six sides. All of them.", crack_fill="amber_crystal"),
 bio("crimson_grove", "Crimson Grove", "crimson_turf", OS, "rust_rock", dict(rough=.35, river=.9, step=.5), [crimson(.12), log_("crimson", .02, None), rock_("rust_rock", .02, "plum_rock")], P(coil_fern=.22, ember_bush=.03, amber_grass=.10, ember_moss=.10), "Red roofs with nobody under them."),
 bio("glow_reef", "Glow Reef", "salt_block", "salt_block", "hexstone", dict(rough=.4, step=.5), [coral("glow_coral", "purple_coral", .12), coral("ember_coral", "coral_block", .07), T("tubes", "purple_coral", "glow_coral", .08), T("fanpile", "glow_coral", None, .04)], P(violet_fan=.2, sea_lantern_weed=.10, anemone=.06) + tall("glow_kelp", .06, 10, "glow_kelp_tip", clump=True), "At night it is brighter than the moons.", sea=True, heads=["glow_coral", "purple_coral", "ember_coral", "blue_coral"])]
oruna += [ # these have no place on the map picture, the named regions bring them
 bio("obsidian_highlands", "Obsidian Highlands", "basalt", "basalt", "basalt", dict(rough=.7, mesa=.8, hex=.4), [rock_("obsidian", .03, "basalt"), T("shards", "amethyst_crystal", None, .006)], P(ember_vent=.006, coil_fern=.02), "Black glass, all the way up.", "#2c2733", strata=["basalt", "basalt", "obsidian", "basalt", "hexstone"]),
 bio("glass_desert", "Glass Desert", "fused_sand", "sand", "ochre_rock", dict(rough=.15, dune=.6, spire=.12), [T("shards", "fused_sand", "amber_crystal", .015)], P(crystal_cluster=.01), "Something very hot happened here, once.", "#e6b878"),
 bio("sulfur_basin", "Sulfur Basin", "sulfur_block", "ochre_rock", "ochre_rock", dict(rough=.2, crack=.3, step=.5), [T("hoodoo", "ochre_rock", "sulfur_block", .02)], P(ember_vent=.03, ember_moss=.05), "Yellow, steaming and proud of the smell.", "#cfb648", crack_fill="magma_rock"),
 bio("redstone_mountains", "Redstone Mountains", "rust_rock", "rust_rock", "rust_rock", dict(rough=.8, alp=.9, step=.4), [puff(.01), rock_("plum_rock", .02)], P(coil_fern=.06, ember_moss=.05), "Rust, piled up to the clouds.", "#8f3f2a", strata=MESA),
 bio("copper_highlands", "Copper Highlands", "verdigris", "copper_rock", "copper_rock", dict(rough=.7, alp=.4, step=.8), [T("spire", "copper_rock", "verdigris", .004), gl(.02)], P(sky_grass=.10, amber_grass=.06), "The hills have gone green at the edges.", "#8fa07a", strata=["copper_rock", "copper_rock", "verdigris", "rust_rock", "copper_rock"]),
 bio("pale_forest", "Pale Forest", "salt_block", OS, "pale_rock", dict(rough=.35, river=.8), [T("birch", "glowcap_log", "pale_leaves", .20), T("maple", "glowcap_log", "pale_leaves", .05), coil("glowcap", "pale", .03)], P(frost_bloom=.02, sky_grass=.05, lantern_flower=.03), "White trunks, and somebody whispering.", "#e9dff0"),
 bio("ember_fields", "Ember Fields", "lava_crust", "hexstone", "hexstone", dict(rough=.25, crack=1, volcano=.7), [T("dead", "duskwood_log", None, .01), rock_("basalt", .02)], P(ember_vent=.05, ember_moss=.12, ember_bush=.02), "Warm underfoot. Then warmer.", "#8a3a22", crack_fill="magma_rock", lava="magma_rock"),
 bio("mushroom_forest", "Mushroom Forest", "blue_moss_turf", OS, "hexstone", dict(rough=.4, river=1.2), [cap(.12), T("mushroom", "duskwood_log", "glowcap_leaves", .08), bush("glowcap_leaves", .03, "glowcap_log")], P(glow_shroom=.12, glow_moss=.10, lantern_flower=.04) + pads(.2), "You are the small thing here.", "#2f7fa0"),
 bio("glassleaf_wood", "Glassleaf Wood", "goldleaf_turf", OS, "pale_rock", dict(rough=.4, river=.8), [T("maple", "glowcap_log", "glassleaf_leaves", .13), T("birch", "glowcap_log", "glassleaf_leaves", .08)], P(crystal_cluster=.03, amber_grass=.12), "The wind sounds like somebody washing up.", "#9fe8f0"),
 bio("purple_swamp", "Purple Swamp", "marsh_turf", "mud", "plum_rock", dict(rough=.04, river=2), [T("mangrove", "duskwood_log", "duskwood_leaves", .14), T("willow", "duskwood_log", "duskwood_leaves", .05)], P(ribbon_grass=.1, glow_shroom=.02) + tall("glass_reed", .10, 2, clump=True) + pads(.35), "Roots like fingers, water like wine.", "#5a3f78"),
 bio("lantern_meadow", "Lantern Meadow", "amber_turf", OS, "ochre_rock", dict(rough=.2, river=.6), [puff(.006), coil("goldleaf", "goldleaf", .012)], P(lantern_flower=.16, star_bloom=.14, amber_grass=.14) + tall("bulb_stem", .05, 3, "bulb_flower", clump=True), "Someone left all the lights on.", "#ffd87a"),
 bio("blue_moss", "Blue Moss", "blue_moss_turf", OS, "hexstone", dict(rough=.5, karst=.25, river=.7), [rock_("hexstone", .03, "blue_moss_turf"), coil("glowcap", "glassleaf", .035), T("oak", "glowcap_log", "glassleaf_leaves", .01)], P(sky_grass=.2, glow_moss=.05), "Soft, blue and a little too quiet.", "#3f6fa8"),
 bio("blackwood", "Blackwood", "bloom_turf", OS, "plum_rock", dict(rough=.45, river=.6), [T("jungle", "duskwood_log", "black_leaves", .10), T("oak", "duskwood_log", "black_leaves", .07)], P(glow_shroom=.04, coil_fern=.08, dusk_petals=.06), "Dark at noon.", "#2f2646"),
 bio("petrified_forest", "Petrified Forest", "red_sand", "ochre_rock", "ochre_rock", dict(rough=.25, mesa=.3), [T("dead", "petrified_log", None, .09), T("log", "petrified_log", None, .05), T("hoodoo", "pale_rock", "ochre_rock", .006)], P(dead_bush=.03, crystal_cluster=.01), "It was a forest. It is still standing.", "#a08a78", strata=MESA)]
def planet(**k): return k
PL = [
 planet(id="earth", name="Earth", kind="planet", parent=None, width=16384, depth=8192, gravity=1.0, breathable=True, day_minutes=20,
  sky=dict(day="#5c9ce0", horizon="#c6dcf0", sunset="#ff9a5a", night="#0b1026"), fog="#cfe3f2", water_color="#2b62ae", liquid="water", height_map="earth_height.png", biome_map="earth_biomes.png", biomes=earth,
  ores=[o("coal_ore", 6, 130, 14, 16), o("coal_ore", 110, 240, 14, 12), o("iron_ore", 4, 120, 10, 16), o("iron_ore", 110, 240, 10, 10), o("copper_ore", 20, 170, 11, 15), o("tin_ore", 24, 180, 8, 11), o("silver_ore", 6, 90, 8, 5), o("gold_ore", 4, 64, 8, 5), o("gold_ore", 60, 180, 7, 5, ["red_outback", "canyonlands", "desert", "savanna"]),
  o("bauxite_ore", 40, 170, 9, 3), o("bauxite_ore", 60, 170, 10, 9, ["savanna", "rainforest", "red_outback", "mangrove", "karst_forest"]), o("quartz_ore", 10, 220, 8, 9), o("ruby_ore", 4, 70, 5, 2.5), o("sapphire_ore", 4, 70, 5, 2.5), o("emerald_ore", 4, 110, 5, 2), o("emerald_ore", 100, 240, 5, 9, ["mountains", "taiga", "karst_forest"]), o("diamond_ore", 4, 42, 6, 3),
  o("clay", 85, 100, 12, 1), o("granite", 20, 170, 40, 2), o("limestone", 40, 150, 40, 1.5), o("marble", 30, 120, 34, .8), o("gravel", 10, 120, 24, 1), o("mossy_stone", 80, 150, 16, 1, ["temperate_forest", "rainforest", "redwood_forest", "wetland", "karst_forest"])],
  tagline="Green, generous and familiar.", strengths=["Food everywhere and fast crops", "Most iron, coal and gold", "Only source of rubber and aluminium"], challenges=["Best ores are deep", "No titanium or lumite", "Full gravity: slower climbing, harder falls"], discover_text="Earth. The old songs were right."),
 planet(id="oruna", name="Oruna", kind="planet", parent=None, width=12288, depth=6144, gravity=.8, breathable=True, day_minutes=28,
  sky=dict(day="#a487b4", horizon="#f4b78c", sunset="#ff5f6e", night="#1a0f33"), fog="#e8aa82", water_color="#23838f", liquid="water", height_map="oruna_height.png", biome_map="oruna_biomes.png", biomes=oruna,
  ores=[o("ember_ore", 6, 130, 14, 15), o("ember_ore", 110, 240, 14, 12), o("violet_iron_ore", 4, 130, 10, 16), o("violet_iron_ore", 110, 240, 10, 10), o("violet_copper_ore", 20, 180, 11, 16), o("violet_tin_ore", 24, 180, 8, 9), o("titanium_ore", 6, 100, 8, 8), o("lumite_ore", 6, 120, 7, 5), o("lumite_ore", 60, 200, 8, 10, ["crystal_fields", "violet_highlands"]), o("violet_quartz_ore", 10, 220, 8, 9), o("sunstone_ore", 4, 90, 6, 4), o("ochre_rock", 40, 170, 40, 2), o("plum_rock", 20, 120, 40, 2), o("hexstone", 10, 80, 40, 1.5), o("amethyst_crystal", 20, 90, 6, .6)],
  tagline="Amber plains under two moons.", strengths=["Low gravity: jump higher, fall softer", "Ores close to the surface", "Only source of titanium and lumite", "Two moons close by"], challenges=["Slower crops and fewer animals", "Less water", "No rubber, aluminium or gold"], discover_text="Oruna. Two moons, and room for everyone."),
 planet(id="luna", name="Luna", kind="moon", parent="earth", width=4096, depth=2048, gravity=.35, breathable=False, day_minutes=40,
  sky=dict(day="#05060a", horizon="#0a0c14", sunset="#0a0c14", night="#020308"), fog="#0a0c14", water_color="#2b62ae", liquid=None, height_map=None, biome_map=None,
  biomes=[
   bio("helion_basin", "Helion Basin", "silver_dust", "regolith", "moonstone", dict(rough=.2, crack=.3), [T("shards", "helion_crystal", None, .01), rock_("moonstone", .01)], P(crystal_cluster=.01), "The dust glitters back at you.", "#cfe8e4", crack_fill="helion_crystal"),
   bio("moon_highlands", "Moon Highlands", "regolith", "regolith", "moonstone", dict(rough=.8, alp=.25), [rock_("moonstone", .02)], P(pebbles=.02), "One small step. Then a very long jump.", "#b9bbc0"),
   bio("rille_lands", "Rille Lands", "regolith", "moonstone", "moon_basalt", dict(rough=.35, crack=1), [rock_("moon_basalt", .015)], P(pebbles=.03), "Rivers ran here. Not water.", "#9698a0"),
   bio("moon_seas", "Quiet Seas", "dark_dust", "moon_basalt", "moon_basalt", dict(rough=.1), [rock_("moon_basalt", .006)], P(pebbles=.02), "A sea with no water and no sound.", "#6f727a", only=True),
   bio("silver_fields", "Silver Fields", "silver_dust", "silver_dust", "moonstone", dict(rough=.5), [rock_("moonstone", .02, "silver_dust")], (), "Bright enough to need sunglasses.", "#e2e4ea", only=True),
   bio("silent_mountains", "Silent Mountains", "moonstone", "moonstone", "moonstone", dict(rough=.9, alp=1), [rock_("moonstone", .02)], (), "Mountains with no snow and no sound.", "#8d9098", only=True),
   bio("dust_sea", "Dust Sea", "regolith", "regolith", "moonstone", dict(rough=.1, dune=1), [], (), "It has waves. They have never moved.", "#a9abb0", only=True),
   bio("glass_fields", "Blue Glass Fields", "dark_dust", "moon_basalt", "moon_basalt", dict(rough=.2, spire=.15), [T("shards", "azure_crystal", "clear_ice", .05)], P(crystal_cluster=.03), "A sea of glass, made in one second.", "#7fb8e8", only=True),
   bio("shadow_ice", "Eternal Shadow", "dark_dust", "blue_ice", "rime_rock", dict(rough=.4, crack=.4), [T("shards", "frost_crystal", None, .01), rock_("blue_ice", .02)], P(frost_bloom=.01), "Colder than the space between planets.", "#4f6078", only=True, crack_fill="blue_ice")],
  ores=[o("helion_ore", 10, 180, 7, 12), o("moon_iron_ore", 6, 200, 10, 14), o("moon_silver_ore", 6, 200, 8, 10), o("moon_quartz_ore", 10, 220, 9, 12), o("moon_basalt", 20, 120, 40, 2)], tagline="Silent, grey, full of fuel.", strengths=["Only source of helion, the best ship fuel"], challenges=["No air"], discover_text="Luna. Earth's quiet neighbour."),
 planet(id="ashka", name="Ashka", kind="moon", parent="oruna", width=4096, depth=2048, gravity=.5, breathable=False, day_minutes=14,
  sky=dict(day="#2a1412", horizon="#7a2c18", sunset="#c2401c", night="#120807"), fog="#4a2018", water_color="#5f7f7c", liquid=None, height_map=None, biome_map=None,
  biomes=[
   bio("obsidian_flats", "Obsidian Flats", "obsidian", "basalt", "basalt", dict(rough=.12, crack=.4), [T("shards", "amethyst_crystal", None, .008), T("spire", "obsidian", None, .002)], (), "Every step crunches.", "#2a2036", crack_fill="magma_rock"),
   bio("ash_plains", "Ash Plains", "ash", "ash_rock", "ash_rock", dict(rough=.35, dune=.35, crack=.25), [T("dead", "petrified_log", None, .004), rock_("ash_rock", .015)], P(ember_vent=.006), "Everything here has already burned.", "#4a4446", crack_fill="magma_rock"),
   bio("basalt_columns", "Basalt Columns", "basalt", "basalt", "basalt", dict(rough=.3, hex=1, crack=.35), [T("spire", "basalt", None, .003)], P(ember_vent=.01), "Six-sided, and warm to the touch.", "#35343c", crack_fill="magma_rock"),
   bio("ember_rifts", "Ember Rifts", "lava_crust", "ash_rock", "ash_rock", dict(rough=.6, crack=1.3, volcano=.8), [T("hoodoo", "ash_rock", "lava_crust", .01), rock_("basalt", .02)], P(ember_vent=.04), "The ground is lit from the wrong side.", "#a8401e", crack_fill="magma_rock", lava="magma_rock", arches=.08),
   bio("cinder_cones", "Cinder Cones", "cinder", "ash_rock", "ash_rock", dict(rough=.5, volcano=1, crack=.4), [rock_("ash_rock", .02, "lava_crust")], P(ember_vent=.02), "Every hill here is loaded.", "#5a2c24", crack_fill="magma_rock", lava="magma_rock"),
   bio("ember_mountains", "Ember Mountains", "cinder", "ash_rock", "ash_rock", dict(rough=.8, alp=1, crack=.5), [rock_("lava_crust", .02)], P(ember_vent=.02), "They glow a little, from the inside.", "#7a2c18", only=True, crack_fill="magma_rock"),
   bio("ash_highlands", "Ash Highlands", "ash", "ash", "ash_rock", dict(rough=1, alp=.5), [T("dead", "petrified_log", None, .02)], (), "Grey hills under a red sky.", "#6a6062", only=True),
   bio("sulfur_plains", "Sulfur Plains", "sulfur_block", "ash_rock", "ash_rock", dict(rough=.2, step=.6, crack=.4), [T("vent", "ash_rock", "sulfur_block", .012)], P(ember_vent=.03), "Yellow as a warning.", "#c8b53a", only=True, crack_fill="magma_rock"),
   bio("violet_veins", "Violet Mountains", "ash_rock", "basalt", "basalt", dict(rough=.7, alp=.8), [T("crystal", "amethyst_crystal", None, .02), T("shards", "amethyst_crystal", None, .05)], P(crystal_cluster=.08), "Violet, all the way through.", "#6b3f9a", only=True, strata=["basalt", "basalt", "obsidian", "basalt", "amethyst_crystal", "basalt"]),
   bio("red_glass_plains", "Red Glass Plains", "ash", "obsidian", "obsidian", dict(rough=.2, spire=.3), [T("shards", "red_glass", "amber_crystal", .05)], (), "Red light, through red glass.", "#c8352f", only=True)],
  ores=[o("tungsten_ore", 6, 160, 7, 11), o("ash_iron_ore", 6, 200, 10, 12), o("ash_ember_ore", 6, 220, 14, 13), o("fire_opal_ore", 4, 120, 6, 6), o("ash_sulfur_ore", 40, 220, 9, 8), o("magma_rock", 8, 70, 14, 4), o("obsidian", 10, 90, 24, 2), o("sulfur_block", 40, 120, 14, 1.5), o("amethyst_crystal", 20, 110, 6, 1)], tagline="The burning moon.", strengths=["Only source of tungsten, for the best tools"], challenges=["No air", "Tungsten needs a titanium pickaxe"], discover_text="Ashka. Oruna's bad-tempered moon."),
 planet(id="mirel", name="Mirel", kind="moon", parent="oruna", width=3072, depth=1536, gravity=.4, breathable=False, day_minutes=32,
  sky=dict(day="#0c1a2e", horizon="#2a5478", sunset="#6fa0c8", night="#040a16"), fog="#16304a", water_color="#78b0dc", liquid=None, height_map=None, biome_map=None,
  biomes=[
   bio("snow_dunes", "Snow Dunes", "snow_block", "packed_snow", "rime_rock", dict(rough=.15, dune=1), [rock_("rime_rock", .006, "packed_snow")], (), "Dunes, but they squeak.", "#f3f8fc"),
   bio("ice_flats", "Ice Flats", "packed_snow", "blue_ice", "blue_ice", dict(rough=.12, crack=.4), [T("icespike", "blue_ice", None, .002)], P(frost_bloom=.006), "You can see your own reflection for miles.", "#dcefff", crack_fill="clear_ice"),
   bio("crevasse_fields", "Crevasse Fields", "packed_snow", "blue_ice", "blue_ice", dict(rough=.4, crack=1.4, canyon=.3), [T("icespike", "blue_ice", "packed_snow", .006)], P(frost_bloom=.01), "Step where it is white. Not where it is blue.", "#b4d8f4", crack_fill="clear_ice"),
   bio("frost_spires", "Frost Spires", "blue_ice", "blue_ice", "rime_rock", dict(rough=.6, spire=1, alp=.3), [T("icespike", "blue_ice", "clear_ice", .02), T("shards", "frost_crystal", None, .01)], P(frost_bloom=.02), "Winter, stacked up to the stars.", "#78b0dc"),
   bio("glacier", "Glacier", "blue_ice", "blue_ice", "blue_ice", dict(rough=.3, crack=.7, step=.5), [], (), "It is moving. Give it a thousand years.", "#8fc8f0", only=True, crack_fill="clear_ice"),
   bio("aurora_gardens", "Aurora Gardens", "snow_block", "packed_snow", "rime_rock", dict(rough=.35, crack=.3), [T("crystal", "frost_crystal", "azure_crystal", .02), T("shards", "amethyst_crystal", "frost_crystal", .05)], P(frost_bloom=.14, crystal_cluster=.06), "The sky comes down here to grow.", "#bff4ff", only=True, crack_fill="azure_crystal"),
   bio("white_mountains", "White Mountains", "snow_block", "packed_snow", "rime_rock", dict(rough=.9, alp=1.1), [rock_("rime_rock", .015)], (), "Nothing has ever climbed these.", "#e6eef8", only=True),
   bio("glass_peaks", "Glass Mountains", "clear_ice", "blue_ice", "blue_ice", dict(rough=.7, alp=.8, spire=.6), [T("shards", "clear_ice", "frost_crystal", .05)], (), "You can see the far side, through the near side.", "#a8e0ff", only=True),
   bio("frozen_forest", "Frozen Forest", "snow_block", "packed_snow", "rime_rock", dict(rough=.4, river=0), [T("spruce", "petrified_log", "frost_leaves", .22), T("dead", "petrified_log", None, .03)], P(frost_bloom=.04), "Trees, or something that remembered trees.", "#c8e4f8", only=True)],
  ores=[o("frostglass_ore", 6, 200, 7, 12), o("ice_copper_ore", 6, 200, 10, 12), o("ice_silver_ore", 6, 200, 8, 10), o("ice_sapphire_ore", 4, 140, 6, 7), o("rime_rock", 20, 150, 40, 2), o("clear_ice", 30, 150, 24, 1.5), o("frost_crystal", 20, 120, 5, .8)], tagline="The frozen moon.", strengths=["Only source of frostglass, for coolant"], challenges=["No air"], discover_text="Mirel. Small, bright and very cold."),
 planet(id="meridian", name="Meridian Station", kind="station", parent=None, width=256, depth=256, gravity=1.0, breathable=True, day_minutes=20,
  sky=dict(day="#05060a", horizon="#0a0c14", sunset="#0a0c14", night="#020308"), fog="#0a0c14", water_color="#2b62ae", liquid=None, height_map=None, biome_map=None, biomes=[], ores=[],
  tagline="Neutral ground between worlds.", rules=["No building or claiming", "No fighting", "Home of the Exchange"], discover_text="Meridian Station. The lights were on before anyone came.")]
# --- planet scale: Jose wants planets about 100,000 blocks across, so about 314,000 around ---
SIZE = dict(earth=(315392, 157696), oruna=(315392, 157696), luna=(78848, 39424), ashka=(78848, 39424), mirel=(53248, 26624), meridian=(256, 256))
# smaller pockets of other biomes inside each large region, so a walk always has something new
PATCH = dict(
 grassland=[("temperate_forest", .20, 500), ("flower_meadow", .12, 300), ("wetland", .04, 250)], temperate_forest=[("grassland", .15, 350), ("flower_meadow", .06, 250), ("autumn_forest", .06, 400), ("wetland", .04, 250)],
 taiga=[("grassland", .08, 300), ("mountains", .08, 700)], tundra=[("taiga", .1, 300)], desert=[("oasis", .012, 128), ("salt_flat", .03, 300), ("red_outback", .06, 500)], savanna=[("grassland", .12, 500), ("wetland", .05, 250)],
 rainforest=[("wetland", .06, 300), ("karst_forest", .06, 500)], wetland=[("grassland", .15, 250), ("mangrove", .08, 250)], mountains=[("flower_meadow", .12, 250), ("taiga", .15, 400)], red_outback=[("savanna", .12, 400), ("canyonlands", .06, 500)],
 ocean=[("sea_shelf", .12, 500), ("kelp_forest", .08, 400), ("coral_reef", .02, 200)], sea_shelf=[("coral_reef", .12, 250), ("kelp_forest", .12, 300)], coral_reef=[("sea_shelf", .15, 128)], kelp_forest=[("ocean", .15, 200)],
 cherry_grove=[("grassland", .10, 300), ("flower_meadow", .12, 250)], autumn_forest=[("temperate_forest", .12, 400)], redwood_forest=[("flower_meadow", .05, 200)], karst_forest=[("cherry_grove", .06, 300)], steppe=[("grassland", .10, 400), ("flower_meadow", .05, 300)],
 scrubland=[("grassland", .12, 300), ("temperate_forest", .06, 300)], volcanic=[("grassland", .08, 300)],
 amber_plains=[("goldleaf_forest", .12, 500), ("bloom_thicket", .10, 400), ("lantern_meadow", .04, 250), ("crystal_fields", .02, 180)], goldleaf_forest=[("amber_plains", .15, 350), ("glassleaf_wood", .06, 300), ("crimson_grove", .06, 300)],
 violet_highlands=[("crystal_fields", .10, 250), ("goldleaf_forest", .08, 400)], rust_desert=[("glass_desert", .06, 400), ("mesa_lands", .08, 500), ("petrified_forest", .04, 250)], crystal_fields=[("violet_highlands", .12, 400)],
 domelands=[("amber_plains", .15, 400)], shallow_sea=[("glow_reef", .14, 300)], teal_deep=[("glow_reef", .02, 200)], mesa_lands=[("rust_desert", .12, 500), ("bloom_thicket", .05, 250), ("sulfur_basin", .02, 200)], bloom_thicket=[("amber_plains", .12, 300), ("purple_swamp", .05, 250)],
 glow_marsh=[("mushroom_forest", .15, 300)], sky_isles=[("blue_moss", .10, 300)], hex_barrens=[("ember_fields", .10, 300), ("obsidian_highlands", .06, 400)], crimson_grove=[("goldleaf_forest", .10, 300)],
 moon_highlands=[("silver_fields", .06, 500), ("silent_mountains", .06, 900)], rille_lands=[("moon_seas", .10, 500)], helion_basin=[("glass_fields", .05, 250)],
 ash_plains=[("sulfur_plains", .06, 300), ("ember_rifts", .08, 400)], obsidian_flats=[("red_glass_plains", .08, 300)], basalt_columns=[("violet_veins", .06, 300)], ice_flats=[("aurora_gardens", .05, 300), ("glacier", .10, 500)], snow_dunes=[("frozen_forest", .06, 400)], frost_spires=[("glass_peaks", .08, 300)])
def sc(kind, chance, r, h, biomes=None, **k): return dict(kind=kind, chance=chance, r=list(r), h=list(h), biomes=biomes, **k)
GREEN = ["grassland", "temperate_forest", "taiga", "rainforest", "cherry_grove", "autumn_forest", "redwood_forest", "mountains", "karst_forest", "flower_meadow", "scrubland"]
OGREEN = ["goldleaf_forest", "bloom_thicket", "crimson_grove", "violet_highlands", "sky_isles", "glassleaf_wood", "blue_moss", "pale_forest", "blackwood"]
SCATTER = dict(
 earth=[sc("falls", .05, (80, 150), (26, 62), GREEN), sc("springs", .10, (60, 120), (0, 0), ["volcanic"], a="sulfur_block", b="orange_claystone", c="magma_rock"), sc("springs", .008, (50, 90), (0, 0), ["taiga", "mountains", "tundra"], a="limestone", b="sulfur_block", c="limestone"),
        sc("lake", .05, (50, 170), (8, 20), ["taiga", "tundra", "temperate_forest", "autumn_forest", "mountains", "grassland", "steppe"], a="gravel", b="sand"), sc("table", .04, (50, 120), (26, 60), ["savanna", "red_outback", "canyonlands"]), sc("arch", .04, (18, 40), (24, 56), ["canyonlands", "desert", "red_outback"]),
        sc("crater", .006, (60, 130), (18, 36), ["desert", "tundra", "steppe", "red_outback"]), sc("cavern", .02, (30, 52), (14, 22), None, y=[38, 54], a="moss_block", b="water"), sc("cavern", .016, (28, 46), (14, 22), None, y=[36, 52], a="limestone", b="water", c="amethyst_crystal"), sc("cavern", .012, (30, 50), (12, 20), None, y=[26, 36], a="basalt", b="magma_rock")],
 oruna=[sc("falls", .06, (80, 160), (30, 76), OGREEN), sc("springs", .06, (60, 130), (0, 0), ["hex_barrens", "rust_desert", "ember_fields", "sulfur_basin"], a="sulfur_block", b="ochre_rock", c="magma_rock"), sc("lake", .05, (60, 180), (8, 20), ["amber_plains", "goldleaf_forest", "bloom_thicket", "lantern_meadow", "crimson_grove"], a="pale_rock", b="salt_block"),
        sc("arch", .10, (22, 48), (30, 74), ["mesa_lands", "rust_desert", "amber_plains", "hex_barrens"], y=[0, 5]), sc("table", .06, (60, 160), (34, 80), ["mesa_lands", "amber_plains", "rust_desert", "crimson_grove"]), sc("crater", .02, (70, 180), (24, 50), ["rust_desert", "hex_barrens", "amber_plains", "glass_desert"], sharp=True),
        sc("spires", .05, (90, 200), (40, 86), ["violet_highlands", "crystal_fields", "hex_barrens"], sharp=True), sc("cavern", .03, (32, 58), (16, 26), None, y=[38, 56], a="deep_violet", c="azure_crystal"), sc("cavern", .02, (30, 54), (14, 24), None, y=[36, 50], a="glow_coral", b="water", c="amethyst_crystal"), sc("cavern", .02, (30, 50), (14, 22), None, y=[28, 40], a="hexstone", b="magma_rock", c="amber_crystal")],
 luna=[sc("arch", .015, (24, 46), (34, 70), None, y=[0, 5]), sc("cavern", .05, (32, 60), (16, 26), None, y=[40, 56], a="moon_basalt", c="helion_crystal"), sc("cavern", .03, (30, 50), (14, 22), None, y=[30, 44], a="blue_ice", b="clear_ice"), sc("crater", .08, (110, 260), (30, 62), None, sharp=True), sc("table", .02, (80, 200), (26, 60))],
 ashka=[sc("volcano", .07, (140, 300), (50, 100), ["ash_plains", "ember_rifts", "cinder_cones", "ember_mountains"]), sc("lake", .09, (50, 170), (0, 0), ["ember_rifts", "ash_plains", "cinder_cones"], c="magma_rock", b="lava_crust"), sc("arch", .04, (24, 50), (34, 76)), sc("falls", .05, (80, 150), (34, 76), ["ember_rifts", "cinder_cones", "ember_mountains", "ash_highlands"], b="magma_rock"),
        sc("spires", .05, (90, 200), (40, 90), ["obsidian_flats", "basalt_columns"], a="obsidian", sharp=True), sc("springs", .05, (60, 120), (0, 0), ["sulfur_plains", "ash_plains"], a="sulfur_block", b="lava_crust", c="magma_rock"), sc("cavern", .05, (32, 60), (16, 26), None, y=[30, 48], a="basalt", b="magma_rock", c="amber_crystal"), sc("cavern", .04, (32, 56), (16, 26), None, y=[40, 56], a="obsidian", c="amethyst_crystal")],
 mirel=[sc("lake", .08, (60, 200), (0, 0), ["ice_flats", "snow_dunes", "glacier"], c="clear_ice", b="packed_snow"), sc("spires", .08, (90, 200), (40, 90), ["ice_flats", "crevasse_fields", "glacier"], a="blue_ice", sharp=True), sc("arch", .05, (24, 50), (34, 76)), sc("rift", .05, (50, 90), (50, 90), ["ice_flats", "snow_dunes", "glacier"], a="clear_ice", len=300),
        sc("cavern", .07, (34, 64), (18, 28), None, y=[42, 58], a="blue_ice", c="frost_crystal"), sc("cavern", .05, (32, 56), (16, 24), None, y=[36, 48], a="rime_rock", b="water", c="azure_crystal"), sc("crater", .04, (90, 200), (26, 54), None, a="blue_ice")])
def cave(share, floor=None, ceil=None, grows=(), hangs=(), lo=0, hi=255): return dict(share=share, floor=floor, ceil=ceil, grows=list(grows), hangs=list(hangs), min_y=lo, max_y=hi)
CAVES = dict(
 earth=[cave(.14, "moss_block", "moss_block", P(big_fern=.12, fern=.14, glow_moss=.08, brown_mushroom=.04), tall("vines", .25, 5) + P(roots=.06), 40), cave(.22, None, None, P(stalagmite=.10, pebbles=.05), P(stalactite=.16)), cave(.12, "forest_floor", None, P(glow_shroom=.14, brown_mushroom=.10, red_mushroom=.08), P(roots=.12), 0, 90), cave(.10, None, None, P(crystal_cluster=.12), P(stalactite=.04), 0, 70)],
 oruna=[cave(.24, "blue_moss_turf", None, P(glow_shroom=.12, star_bloom=.06, sky_grass=.14), tall("glow_vine", .16, 6)), cave(.18, "deep_violet", "deep_violet", P(crystal_cluster=.18), P(stalactite=.03)), cave(.14, "hexstone", None, P(ember_moss=.18, ember_vent=.03), P(stalactite=.08), 0, 70), cave(.14, "marsh_turf", None, tall("bulb_stem", .08, 3, "bulb_flower") + P(glow_moss=.12), tall("glow_vine", .08, 3))],
 luna=[cave(.14, None, None, P(crystal_cluster=.08, pebbles=.08)), cave(.12, "blue_ice", None, P(frost_bloom=.03), P(icicle=.12), 0, 48)],
 ashka=[cave(.25, "lava_crust", None, P(ember_vent=.08), P(stalactite=.08)), cave(.18, None, None, P(crystal_cluster=.16)), cave(.12, "sulfur_block", None, P(ember_vent=.05), P(stalactite=.05))],
 mirel=[cave(.32, "packed_snow", None, P(frost_bloom=.06), tall("icicle", .22, 2)), cave(.20, None, None, P(crystal_cluster=.10, frost_bloom=.06), P(icicle=.10)), cave(.14, "blue_moss_turf", None, P(glow_shroom=.12, glow_moss=.12), P(icicle=.06), 0, 60)])
GROUND = dict(earth=dict(deep="slate", gravel="gravel", clay="clay", cave_pool="magma_rock"), oruna=dict(deep="deep_violet", gravel="salt_block", clay="oruna_soil", cave_pool="magma_rock"), luna=dict(deep="moon_basalt"), ashka=dict(deep="basalt", cave_pool="magma_rock", pool_y=30), mirel=dict(deep="rime_rock", cave_pool="clear_ice", pool_y=24))
import wonders, hidden
HIDDEN = hidden.hidden()
library.caves(CAVES, cave, P, tall)
library.spread(PL, o, T)
# Rocks with ore in them lie about on every world, so the first ore can be seen from afar.
OUTCROP = dict(earth=[("coal_ore", .0045), ("iron_ore", .0035), ("copper_ore", .003), ("tin_ore", .002)], oruna=[("ember_ore", .0045), ("violet_iron_ore", .0035), ("violet_copper_ore", .003), ("violet_quartz_ore", .002)],
 luna=[("moon_iron_ore", .004), ("moon_quartz_ore", .004), ("helion_ore", .0025)], ashka=[("ash_iron_ore", .004), ("ash_ember_ore", .004), ("tungsten_ore", .0025)], mirel=[("ice_copper_ore", .004), ("ice_silver_ore", .004), ("frostglass_ore", .0025)])
for p in PL:
    for q in p["biomes"]: q["trees"] += [rock_(q["rock"], n_, ORE_IN.get(o_, {}).get(q["rock"], o_)) for o_, n_ in OUTCROP[p["id"]]]
for p in PL:
    p["width"], p["depth"] = SIZE[p["id"]]
    for q in p["biomes"]: q["patches"] = [dict(biome=x, share=y, size_blocks=z) for x, y, z in PATCH.get(q["id"], [])]
    if p["biomes"]: p.update(hidden=HIDDEN[p["id"]], hidden_words=hidden.WORDS[p["id"]], scatter=SCATTER[p["id"]], caves=CAVES[p["id"]], ground=GROUND[p["id"]])
PLACES = wonders.place(PL, OUT)
b("cactus", "Cactus", "#4f9a4a", "leaves", .5)

# ================= ANIMALS =================
A = []
def a(id, name, pl, biomes, size, c, c2, body, sp, hp, drops, hab="land", like=None, prio=2, flees=True):
    e = dict(id=id, name=name, planet=pl, biomes=biomes, size=size, color=c, color2=c2, body=body, speed=sp, health=hp, habitat=hab, drops=drops, flees=flees, priority=prio)
    if like: e["variant_of"] = like
    A.append(e)
a_ = a
MORE = dict(cow=["flower_meadow", "steppe"], horse=["steppe", "savanna"], sheep=["flower_meadow", "mountains"], rabbit=["flower_meadow", "scrubland", "steppe"], fox=["autumn_forest", "redwood_forest"], deer=["autumn_forest", "redwood_forest", "cherry_grove"], pig=["autumn_forest", "scrubland"], chicken=["cherry_grove", "karst_forest"],
 brown_bear=["redwood_forest", "autumn_forest"], goat=["scrubland", "canyonlands", "volcanic"], camel=["oasis", "salt_flat"], parrot=["karst_forest", "mangrove", "oasis"], jaguar=["karst_forest"], frog=["mangrove"], duck=["oasis", "cherry_grove"], salmon=["kelp_forest", "sea_shelf", "frozen_sea"], dolphin=["sea_shelf"], sea_turtle=["sea_shelf"], clownfish=["sea_shelf"], penguin=["frozen_sea"], tuna=["ocean"],
 amber_deer=["lantern_meadow", "pale_forest", "glassleaf_wood"], lilac_sheep=["bloom_thicket", "lantern_meadow", "blue_moss"], shale_boar=["crimson_grove", "blackwood", "petrified_forest"], crest_hen=["crimson_grove", "sky_isles"], glass_fox=["glass_desert", "glassleaf_wood"], shale_goat=["mesa_lands", "hex_barrens", "redstone_mountains", "copper_highlands", "obsidian_highlands"], dune_camel=["mesa_lands", "glass_desert"], lantern_salmon=["glow_reef"], sail_ray=["glow_reef"], glass_crab=["sulfur_basin"])
def a(id, name, pl, biomes, *r_, **k): a_(id, name, pl, biomes + [x for x in MORE.get(id, []) if x not in biomes], *r_, **k)
# Every animal leaves what fits it: one meat of its own, and at most two things more. Items: creatures.py.
def M(meat, n=2, *more): return D((meat, n, 1.0), *more)
HIDE, FEATHER, SCALE = ("leather", 1, .7), ("feather", 1, 1.0), ("fish_scale", 1, .6); F = D(("raw_fish", 1, 1.0), ("fish_scale", 1, .4))
q = "quadruped"
a("cow", "Cow", "earth", ["grassland"], [.9, 1.4, 1.6], "#5a3d2b", "#f2efe8", q, 1.6, 10, M("beef", 3, HIDE), prio=1)
a("sheep", "Sheep", "earth", ["grassland"], [.8, 1.1, 1.3], "#efece4", "#4a4038", q, 1.6, 8, D(("wool", 2, 1.0), ("mutton", 1, 1.0)), prio=1)
a("pig", "Pig", "earth", ["temperate_forest"], [.8, .9, 1.3], "#eba7a4", "#d98682", q, 1.7, 8, M("pork"), prio=1)
a("chicken", "Chicken", "earth", ["temperate_forest"], [.4, .7, .5], "#f7f5ef", "#d8343a", "bird", 1.6, 4, M("poultry", 1, FEATHER), prio=1)
a("deer", "Deer", "earth", ["temperate_forest", "taiga"], [.7, 1.6, 1.5], "#a06a3c", "#f0e2cc", q, 3.4, 10, M("venison", 2, HIDE, ("antler", 1, .5)), prio=1)
a("horse", "Horse", "earth", ["grassland"], [.9, 1.8, 2.0], "#7a4a2a", "#2b1d14", q, 4.0, 15, D(("leather", 2, 1.0)))
a("rabbit", "Rabbit", "earth", ["grassland"], [.3, .4, .5], "#b59a7a", "#ffffff", q, 3.2, 3, M("raw_meat", 1, ("pelt", 1, .4)))
a("fox", "Fox", "earth", ["temperate_forest", "tundra"], [.5, .7, 1.0], "#d9702c", "#ffffff", q, 3.4, 6, D(("pelt", 1, 1.0)))
a("wolf", "Wolf", "earth", ["taiga"], [.6, .9, 1.3], "#8c8f94", "#dcdde0", q, 3.4, 10, D(("pelt", 1, 1.0), ("fang", 1, .5)))
a("brown_bear", "Brown Bear", "earth", ["taiga"], [1.2, 1.5, 2.1], "#5e4029", "#7b583a", q, 2.6, 24, M("raw_meat", 3, ("pelt", 2, 1.0)), flees=False)
a("polar_bear", "Polar Bear", "earth", ["ice_cap"], [1.3, 1.5, 2.3], "#f4f3ea", "#d9d7ca", q, 2.6, 24, M("frost_meat", 3, ("frost_pelt", 2, 1.0)), flees=False)
a("penguin", "Penguin", "earth", ["ice_cap"], [.4, .9, .4], "#23262e", "#ffffff", "biped", 1.2, 5, D(("feather", 2, 1.0)), prio=1)
a("reindeer", "Reindeer", "earth", ["tundra"], [.8, 1.6, 1.7], "#8b7460", "#e6ddd0", q, 3.0, 12, M("venison", 2, ("frost_pelt", 1, .7), ("antler", 1, .5)))
a("camel", "Camel", "earth", ["desert"], [1.0, 2.2, 2.2], "#c99b5c", "#a37a43", q, 2.4, 16, M("raw_meat", 2, HIDE), prio=1)
a("elephant", "Elephant", "earth", ["savanna"], [2.0, 3.0, 3.6], "#8d8b8c", "#f0ead8", q, 1.8, 50, M("raw_meat", 6, ("leather", 4, 1.0)), prio=1, flees=False)
a("giraffe", "Giraffe", "earth", ["savanna"], [1.1, 4.4, 2.2], "#dba850", "#7d4e24", q, 2.8, 22, M("raw_meat", 4, ("leather", 2, 1.0)))
a("lion", "Lion", "earth", ["savanna"], [.9, 1.2, 1.9], "#cf9a4e", "#7a4a20", q, 3.4, 18, D(("pelt", 2, 1.0), ("fang", 1, .7)), flees=False)
a("jaguar", "Jaguar", "earth", ["rainforest"], [.8, 1.0, 1.7], "#d99a3c", "#2b2016", q, 3.4, 16, D(("pelt", 1, 1.0), ("fang", 1, .7)))
a("parrot", "Parrot", "earth", ["rainforest"], [.3, .4, .5], "#d8343a", "#2f7be0", "bird", 3.0, 3, D(("feather", 2, 1.0)), "air")
a("frog", "Frog", "earth", ["wetland"], [.3, .3, .3], "#5fa04a", "#e6d85a", q, 1.6, 3, M("raw_meat", 1))
a("duck", "Duck", "earth", ["wetland"], [.4, .5, .6], "#3f7a4a", "#b9a68c", "bird", 1.8, 4, M("poultry", 1, FEATHER))
a("goat", "Mountain Goat", "earth", ["mountains"], [.7, 1.2, 1.3], "#eeeae0", "#6d6257", q, 3.0, 10, M("mutton", 2, ("horn", 1, .5)))
a("kangaroo", "Kangaroo", "earth", ["red_outback"], [.7, 1.6, 1.0], "#b5794a", "#e8cfae", "biped", 3.8, 10, M("raw_meat", 2, HIDE))
a("crab", "Crab", "earth", ["beach"], [.5, .3, .4], "#e0593a", "#f4b08a", "crab", 1.2, 3, M("crab_meat", 1, ("shell_plate", 1, .4)))
a("salmon", "Salmon", "earth", ["ocean"], [.2, .3, .7], "#e88a72", "#8a9aa8", "fish", 2.2, 3, M("salmon_fillet", 1, SCALE), "water", prio=1)
a("tuna", "Tuna", "earth", ["deep_ocean"], [.4, .6, 1.5], "#3d5f86", "#d4dde4", "fish", 3.6, 8, M("tuna_steak", 3, SCALE), "water")
a("clownfish", "Clownfish", "earth", ["coral_reef"], [.15, .2, .3], "#ff7f2a", "#ffffff", "fish", 1.6, 2, F, "water")
a("dolphin", "Dolphin", "earth", ["ocean"], [.6, .7, 2.0], "#7c93a8", "#dfe7ec", "shark", 4.2, 14, D(("raw_fish", 1, 1.0)), "water", flees=False)
a("sea_turtle", "Sea Turtle", "earth", ["ocean", "coral_reef"], [1.0, .5, 1.1], "#5a7a4a", "#c9b87a", "turtle", 1.2, 14, D(("shell_plate", 2, 1.0)), "water")
a("blue_whale", "Blue Whale", "earth", ["deep_ocean"], [3.2, 3.0, 14.0], "#4a6f92", "#a9bfd0", "shark", 1.6, 120, D(("raw_fish", 8, 1.0), ("pearl", 1, 1.0)), "water", flees=False)
a("amber_deer", "Amber Deer", "oruna", ["amber_plains", "goldleaf_forest"], [.7, 1.8, 1.5], "#d99a56", "#7fe6e0", q, 3.8, 10, M("venison", 2, HIDE, ("antler", 1, .5)), like="deer", prio=1)
a("lilac_sheep", "Lilac Sheep", "oruna", ["amber_plains"], [.8, 1.1, 1.3], "#b79ae0", "#3d2b52", q, 1.6, 8, D(("lilac_wool", 2, 1.0), ("mutton", 1, 1.0)), like="sheep", prio=1)
a("shale_boar", "Shale Boar", "oruna", ["goldleaf_forest"], [.9, 1.0, 1.4], "#5d4679", "#c65cff", q, 2.0, 12, M("pork", 3, ("tusk", 1, .7)), like="pig", prio=1)
a("crest_hen", "Crest Hen", "oruna", ["goldleaf_forest", "domelands"], [.4, .9, .5], "#9c2f45", "#ffcf4a", "bird", 1.8, 4, M("poultry", 1, FEATHER), like="chicken", prio=1)
a("glass_fox", "Glass Fox", "oruna", ["crystal_fields", "pale_cap"], [.5, .7, 1.0], "#d9c2ff", "#ffffff", q, 3.6, 6, D(("pelt", 1, 1.0), ("crystal_shard", 1, .5)), like="fox")
a("shale_goat", "Shale Goat", "oruna", ["violet_highlands"], [.7, 1.2, 1.3], "#5d4679", "#dfe8ee", q, 3.4, 10, M("mutton", 2, ("horn", 1, .5)), like="goat")
a("dune_camel", "Dune Camel", "oruna", ["rust_desert"], [1.0, 2.4, 2.3], "#c4502a", "#f0dcc8", q, 2.8, 16, M("raw_meat", 2, HIDE), like="camel", prio=1)
a("glass_crab", "Glass Crab", "oruna", ["salt_shore"], [.6, .4, .5], "#a8f0ea", "#f0dcc8", "crab", 1.2, 4, M("crab_meat", 1, ("crystal_shard", 1, .4)), like="crab")
a("lantern_salmon", "Lantern Salmon", "oruna", ["shallow_sea"], [.2, .3, .7], "#35b5ab", "#fff07a", "fish", 2.2, 3, M("salmon_fillet", 1, SCALE), "water", like="salmon", prio=1)
a("sail_ray", "Sail Ray", "oruna", ["shallow_sea", "teal_deep"], [2.2, .3, 2.0], "#1c6f78", "#ff8a3a", "ray", 2.0, 14, D(("raw_fish", 2, 1.0), HIDE), "water", flees=False)

a("reef_shark", "Reef Shark", "earth", ["coral_reef", "ocean", "sea_shelf"], [.7, .8, 2.4], "#7f8f9c", "#e8eef2", "shark", 3.4, 18, D(("raw_fish", 2, 1.0), ("fang", 1, .5)), "water", flees=False)
a("manta_ray", "Manta Ray", "earth", ["sea_shelf", "deep_ocean", "coral_reef"], [2.6, .3, 2.0], "#2c3a4a", "#e6edf2", "ray", 2.0, 14, D(("raw_fish", 2, 1.0), HIDE), "water")
a("angelfish", "Angelfish", "earth", ["coral_reef", "kelp_forest"], [.12, .5, .4], "#f7d23a", "#3a6bc8", "fish", 1.5, 2, F, "water", prio=1)
a("jellyfish", "Jellyfish", "earth", ["ocean", "deep_ocean", "kelp_forest"], [.6, .9, .6], "#f0a8d8", "#ffffff", "jelly", .5, 3, D(("jelly", 1, 1.0)), "water")
a("squid", "Squid", "earth", ["deep_ocean", "frozen_sea"], [.6, .6, 1.8], "#a8484a", "#e8b0a0", "squid", 2.4, 10, M("tentacle", 2, ("black_dye", 2, 1.0)), "water")
a("seal", "Seal", "earth", ["frozen_sea", "ice_cap"], [.7, .6, 1.6], "#8a8f98", "#d8dce0", "shark", 2.0, 12, M("frost_meat", 2, ("frost_pelt", 1, .7)), "water")
a("bison", "Bison", "earth", ["steppe", "grassland"], [1.1, 1.8, 2.2], "#4a3322", "#2a1c12", q, 2.2, 24, M("beef", 4, HIDE, ("horn", 1, .7)), flees=False)
a("panda", "Panda", "earth", ["karst_forest"], [1.0, 1.2, 1.5], "#f2f0ea", "#22222a", q, 1.2, 18, D(("pelt", 1, 1.0)), prio=1)
a("glow_jelly", "Lantern Jelly", "oruna", ["teal_deep", "glow_reef", "shallow_sea"], [.9, 1.2, .9], "#6ff0e0", "#d35cff", "jelly", .5, 5, D(("jelly", 2, 1.0)), "water", prio=1)
a("ember_eel", "Ember Eel", "oruna", ["teal_deep", "glow_reef"], [.3, .3, 2.6], "#5a2030", "#ff8a3a", "squid", 2.6, 10, F, "water")
for id, g in {"glow_jelly": .75, "lantern_salmon": .4, "ember_eel": .5, "jellyfish": .25}.items(): next(x for x in A if x["id"] == id)["glow"] = g  # shines by itself
for p in PL:
    for q_ in p["biomes"]: q_["animals"] = [x["id"] for x in A if x["planet"] == p["id"] and q_["id"] in x["biomes"]]

# ================= TUTORIAL =================
# {words} in the texts are filled in for the planet the player crashed on (TUTORIAL_WORDS). Steps keep their place and
# their id: a save only knows the number of the step. What the fields mean: CONTRACTS.md, section 3.
def s(id, title, text, typ, item=None, n=1, reward=(), secs=30, **more):
    g = dict(type=typ, count=n)
    if item: g["item"] = item
    return dict(id=id, title=title, text=text, goal=g, reward=[dict(item=i, count=c) for i, c in reward], target_seconds=secs, **more)
def metal(ore, ingot, n): return [dict(put="furnace"), dict(item="stone_pickaxe", n=1, also=["iron_pickaxe"], at="crafting_table"),
    dict(item="raw_" + ore, n=n, also=[ingot], oven=True, at=ore), dict(item=ingot, n=n, at="furnace")]
TU = [
 s("wake", "You made it to {planet}", "Climb out. [key:W@foot][key:A@foot][key:S@foot][key:D@foot] to walk, [key:Space@foot] to jump, [key:Ctrl@foot] to run. {arrive}", "move", n=5, reward=[("pod_core", 1), ("travel_meal", 2), ("torch", 4)], secs=15),
 s("wood", "Chop 5 logs", "You need a new ship to leave {planet}. Follow the marker to {a_tree} and hold [key:LMB@foot] on the trunk.", "collect", "#logs", 5, secs=40,
   parts=[dict(item="#logs", n=5, at="wood")]),
 s("bench", "Make a workbench", "Open your inventory with [key:E@foot]. At the top of Crafting, make planks from your logs, then make the workbench.", "craft", "crafting_table", 1, secs=30,
   make=["crafting_table"], parts=[dict(item="#planks", n=4), dict(item="crafting_table", n=1)]),
 s("pick", "Make a wooden pickaxe", "Choose the workbench with [key:Wheel@foot] and place it on the ground with [key:RMB@foot]. Stay beside it, open [key:E@foot] and make sticks, then the pickaxe.", "craft", "wood_pickaxe", 1, secs=30,
   make=["wood_pickaxe"], parts=[dict(put="crafting_table"), dict(item="stick", n=2, at="crafting_table"), dict(item="wood_pickaxe", n=1, at="crafting_table")]),
 s("stone", "Mine 11 stone", "Hold the wooden pickaxe and mine the bare rock at the marker with [key:LMB@foot]. A stone pickaxe takes 3 and a furnace takes 8.", "collect", "#cobble", 11, secs=45,
   parts=[dict(item="#cobble", n=11, at="rock")]),
 s("furnace", "Make a furnace", "Go back to your workbench and open [key:E@foot]. Make a stone pickaxe and a furnace, then place the furnace on the ground with [key:RMB@foot].", "place", "furnace", 1, secs=40,
   make=["stone_pickaxe", "furnace"], parts=[dict(item="stone_pickaxe", n=1, at="crafting_table"), dict(item="furnace", n=1, at="crafting_table"), dict(put="furnace")]),
 s("coal", "Mine 4 {coal}", "Look for {coal_look}. That is {coal}: fuel for your furnace, and later for your ship.", "collect", "#coal", 4, secs=30,
   parts=[dict(item="#coal", n=4, at="coal")]),
 s("iron", "Make 6 iron ingots", "With the stone pickaxe, mine iron ore: {iron_look}. Open the furnace with [key:RMB@foot], put in the raw iron and {coal}, then take the ingots out.", "collect", "iron_ingot", 6, secs=80,
   make=["stone_pickaxe"], fuel=True, parts=metal("iron", "iron_ingot", 6)),
 s("copper", "Make 3 copper ingots", "Now mine copper ore: {copper_look}. Smelt it in the furnace the same way and take the ingots out.", "collect", "copper_ingot", 3, secs=45,
   make=["stone_pickaxe"], fuel=True, parts=metal("copper", "copper_ingot", 3)),
 s("ship", "Craft your ship, the Wren", "Stand at your workbench and open [key:E@foot]. Make the parts below, then choose the Wren at the top of Crafting and make it.", "craft", "ship_wren", 1, secs=45,
   make=["ship_wren"], parts=[dict(item="hull_plate", n=3, at="crafting_table"), dict(item="wiring", n=1, at="crafting_table"), dict(item="fuel_cell", n=1, at="crafting_table"), dict(item="pod_core", n=1), dict(item="ship_wren", n=1, at="crafting_table")]),
 s("board", "Get into the Wren", "Choose the Wren with [key:Wheel@foot] and place it on open ground with [key:RMB@foot]. Then stand beside it and press [key:F@foot].", "enter_ship", reward=[("space_helmet", 1)], secs=20),
 s("space", "Leave {planet}", "[key:Space@ship] to take off, then hold [key:W@ship] and climb until the sky turns black.", "reach_space", secs=60),
 s("station", "Land at Meridian Station", "Fly to the Meridian marker. Close to the station press [key:F@ship] to land, then use an Exchange Terminal with [key:RMB@foot].", "talk", "exchange_terminal", 1, secs=70)]
def words(planet, a_tree, tree, log, plank, stone, coal, fuel_ore, coal_look, iron_look, copper_look, arrive):
    return dict(planet=planet, a_tree=a_tree, coal=coal.lower(), coal_look=coal_look, iron_look=iron_look, copper_look=copper_look, arrive=arrive,
        spots=dict(wood=tree, rock="Bare rock", coal=fuel_ore, iron="Iron ore", copper="Copper ore", furnace="Your furnace", crafting_table="Your workbench"),
        names={"#logs": "Logs", "#planks": "Planks", "#cobble": "Stone", "#coal": coal}, icons={"#logs": log, "#planks": plank, "#cobble": stone, "#coal": coal.lower()})
TUTORIAL_WORDS = dict(
 earth=words("Earth", "an oak tree", "Oak tree", "oak_log", "oak_planks", "cobblestone", "Coal", "Coal ore", "grey rock with black spots", "grey rock with pale orange spots", "grey rock with dark orange spots",
   "Hungry later? Pick the red berry bushes."),
 oruna=words("Oruna", "a goldleaf tree", "Goldleaf tree", "goldleaf_log", "goldleaf_planks", "violet_cobble", "Emberstone", "Emberstone ore", "violet rock with glowing orange spots", "violet rock with pale orange spots", "violet rock with dark orange spots",
   "You jump higher on this world. Hungry later? Pick the orange ember bushes."))

# ================= RULES =================
SELL = dict(fang=3, old_bone=2, shell_plate=4, dark_shard=5, golem_core=22, pearl=20, great_scale=45, tin_ingot=3, silver_ingot=8, bronze_ingot=4, quartz=2, ruby=14, sapphire=14, emerald=16, diamond=28, sunstone=14, fire_opal=20, coal=1, emberstone=1, iron_ingot=4, copper_ingot=3, gold_ingot=12, aluminium_ingot=6, titanium_ingot=14, tungsten_ingot=30, lumite=16, helion=18, frostglass=18, rubber=6,
            wheat=1, sungrain=2, bread=3, sunbread=6, cooked_meat=2, cooked_fish=2, steak=2, roast_pork=2, roast_mutton=2, roast_poultry=2, roast_venison=3, grilled_salmon=2, seared_tuna=3, pelt=3, frost_pelt=5, antler=4, tusk=3, horn=3, feather=1, fish_scale=1, jelly=2, wool=2, lilac_wool=3, leather=2, travel_meal=6)
BUY = dict(oak_log=4, goldleaf_log=5, glass=5, iron_ingot=12, copper_ingot=9, coal=4, bread=10, travel_meal=20, wool=8, wheat_seeds=5, sungrain_seeds=8, bed=40, chest=20, fuel_cell=30, space_helmet=60, oxygen_tank=120, space_suit=120,
           rubber=30, aluminium_ingot=30, titanium_ingot=60, lumite=70)
RU = dict(currency=dict(name="Credits", symbol="◎", whole_numbers_only=True), starting_credits=100, tutorial_reward_credits=150, nation_create_cost=500, claim_cost=25, claim_size=32, claims_per_member=8, plot_size=64, personal_plots=1, nation_plots_per_member=61, nation_free_plots=4, plot_cost=25, tax_max_percent=20,
 sell_prices=SELL, buy_prices=BUY, sell_daily_limit_credits=600, player_trade_fee_percent=0,
 personal_claims_free=1, nation_free_claims=4, claims_must_touch=True, claim_upkeep_per_day=1, unpaid_days_before_claims_lapse=14, lapse_never_deletes_builds=True,
 nation_min_founders=1, nation_name_length=[3, 24], nation_tag_length=[2, 4], nations_per_player=1, roles=["leader", "officer", "citizen"], leader_inactive_days_before_succession=30,
 government_labels=["Republic", "Monarchy", "Democracy", "Empire", "Federation", "City-state", "Commune", "Custom"], relations=["neutral", "friendly", "allied", "embargo"],
 war_enabled=False, player_damage="everywhere except on personal plots, in the station and during the tutorial", no_claim_zones=["crash_sites", "meridian"], no_claim_distance_from_crash_site=96)

# ================= INTRO =================
# intro.json belongs to the opening film (game/project/scripts/client/intro) and is edited by hand.
LORE = dict(homeworld="Ilvane", people="Ilvani", star="The Lantern", summary="You are one of the Ilvani, the last people of a dead world. An old song named two living worlds around a yellow star, and it was right. Both are empty. Someone named them, built Meridian Station and left, and nobody knows who or why. The pods scattered on the way down, so everyone starts alone and finds each other.",
 open_mysteries=["Who built Meridian Station?", "Who was on Earth before, and where did they go?", "What made the domes on Oruna?"])

import palette
dump("blocks", dict(blocks=palette.blocks(B))); dump("items", dict(items=I)); dump("recipes", dict(recipes=R)); dump("planets", dict(planets=PL)); dump("animals", dict(animals=A)); dump("places", dict(places=PLACES))
dump("tutorial", dict(steps=TU, words=TUTORIAL_WORDS)); dump("rules", RU); dump("lore", LORE)
print(len(B), "blocks", len(I), "items", len(R), "recipes", len(A), "animals", sum(x["target_seconds"] for x in TU) / 60, "tutorial minutes")
