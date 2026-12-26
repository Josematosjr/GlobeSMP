#!/usr/bin/env python3
"""Aeris, the sky world: its planet, landscapes, blocks, items and recipes.
Usage: aeris.py     writes game/project/data/{planets,blocks,items,recipes,animals}.aeris.json. Then run make_textures.py, make_items.py
and import_design.py; the pictures of its plants are in aeris_art.py. How the land is shaped: game/native/src/sky.h.

Landscapes above the clouds come first; "below" marks those of the land under them. zone: where one may lie (sky.h, SkyZone):
0 plains and hills above, 1 mountain ranges above, 2 the land below, 3 its burning mountains, 4 its shores.
What "land" means here:
  rough   hills            alp    how sharp its mountains are       karst  round pillars     spire  needles, made of "tower"
  step    terraces         crack  gorges, with "lava" in them       volcano  cones of fire    hex  six-sided columns
  canyon  how rooted the floating islands are: chance of root bridges and of a root down to the ground
  isles   chance of a floating stone per 256 blocks over this land. Islands off the coast come by themselves
  arches  chance of an arch of rock per 256 blocks
  giant   {log, leaves, other, chance per 64 blocks, size}: trees (below: mushrooms) far taller and wider than the others"""
import json, os
import palette
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game/project/data")
B, I, R = [], [], []
def D(*a): return [{"item": i, "count": c, "chance": p} for i, c, p in a]
def b(id, name, color, pattern, hard, tool=None, tier=0, drops=None, **k):
    B.append({**dict(id=id, name=name, color=color, pattern=pattern, shape="cube", solid=True, transparent=False, light=0, hardness=hard, tool=tool, tier=tier, drops=D((id, 1, 1.0)) if drops is None else drops), **k})
def plant(id, name, color, drops=None, **k): b(id, name, color, "leaves", 0, None, 0, drops, **{**dict(shape="cross", solid=False, transparent=True), **k})
def it(id, name, color, icon, stack=99, **k): I.append(dict(id=id, name=name, color=color, icon=icon, stack=stack, **k))
def say(id, info, **k): I.append(dict(id=id, info=info, **k))
def r(out, n, station, *inp, time=0, id=None): R.append(dict(id=id or out, station=station, out={"item": out, "count": n}, time=time, **{"in": [{"item": a, "count": c} for a, c in inp]}))

# ------------------------------------------------------------------ ground and rock
SOIL = "#8a6472"
def turf(id, name, top, soil, sc): b(id, name, sc, "grass", .6, "shovel", 0, D((soil, 1, 1.0)), color_top=top, color_side=sc)
turf("cloudgrass", "Cloudgrass", "#74bf5e", "aeris_soil", SOIL); turf("wildmoss", "Wildmoss", "#4a9f88", "aeris_soil", SOIL); turf("sun_turf", "Sunturf", "#e2bf55", "aeris_soil", SOIL)
b("aeris_soil", "Sky Soil", SOIL, "noise", .5, "shovel")
b("aerolith", "Aerolith", "#9a91b4", "stone", 1.4, "pickaxe", 1, groups=["cobble"]); b("pale_aerolith", "Pale Aerolith", "#cfc6dc", "stone", 1.3, "pickaxe", 1, groups=["cobble"])
b("aerolith_bricks", "Aerolith Bricks", "#a9a0c2", "brick", 1.6, "pickaxe", 1); b("pale_aerolith_bricks", "Pale Aerolith Bricks", "#dbd3e6", "brick", 1.6, "pickaxe", 1)
b("storm_rock", "Storm Rock", "#454058", "stone", 1.9, "pickaxe", 1, groups=["cobble"]); b("storm_soil", "Storm Soil", "#3a3c50", "noise", .6, "shovel"); turf("fen_turf", "Fen Turf", "#2c8a86", "storm_soil", "#3a3c50")
say("aerolith", "Light rock. Whole islands of it hang over the clouds.")
# ------------------------------------------------------------------ wood
b("skyblossom_log", "Skyblossom Log", "#80586c", "log", 1.5, "axe", groups=["logs"])
b("skyblossom_leaves", "Skyblossom", "#ffb0dc", "leaves", .2, None, 0, D(("skyblossom_sapling", 1, .06), ("stick", 1, .1)), transparent=True)
b("skyblossom_planks", "Skyblossom Planks", "#d98fae", "planks", 1.2, "axe", groups=["planks"])
b("skyroot", "Skyroot", "#7a5f58", "log", 1.8, "axe", groups=["logs"])
plant("skyblossom_sapling", "Skyblossom Sapling", "#ff9ed0", tree=dict(kind="cherry", log="skyblossom_log", leaves="skyblossom_leaves"), grow_minutes=8)
say("skyblossom_sapling", "Plant it on soil with open sky above. It grows into a tree.", groups=["saplings"])
say("skyroot", "Roots like this one hold the islands together.")
# ------------------------------------------------------------------ what Aeris is known for
b("liftstone", "Liftstone", "#d884ff", "crystal", 2.2, "pickaxe", 3, light=8, transparent=True)
say("liftstone", "Weighs less than nothing. Lifts wind vents, and makes gliders and jetpacks cheaper.")
b("stormglass", "Stormglass", "#6f8fbe", "crystal", 2.4, "pickaxe", 3, light=2, transparent=True); b("stormglass_charged", "Charged Stormglass", "#8fe0ff", "crystal", 2.4, "pickaxe", 3, light=12, transparent=True)
say("stormglass", "It drinks lightning. Set it under the open sky and wait for a storm."); say("stormglass_charged", "Full of lightning. Fills fuel cells and storm lamps.")
b("skycrystal", "Skycrystal", "#c4e6ff", "crystal", 1.6, "pickaxe", 1, light=3); say("skycrystal", "The mountains of Aeris grow it like trees. It hums in the wind.")
b("gloomcap_leaves", "Gloomcap", "#8d55e8", "leaves", .2, None, 0, D(("glow_shroom", 1, .1)), transparent=True, light=8); say("gloomcap_leaves", "The cap of a giant mushroom from under the clouds. It gives its own light.")
it("skysilk", "Skysilk", "#ffe6f6", "cloth", info="Lighter than a feather and very strong. For gliders and parachutes.")
plant("silkbloom", "Silkbloom", "#ffe0f2", D(("silkbloom", 1, 1.0), ("skysilk", 2, 1.0)), form="bush", use="pick", again="silkbloom_bare"); plant("silkbloom_bare", "Silkbloom", "#7fae7a", D(("silkbloom", 1, 1.0)), form="bush", grows_to="silkbloom", grow_minutes=12)
say("silkbloom", "Glow moths spin their silk in it. Pick it, and it comes back.", places="silkbloom_bare")
b("wind_vent", "Wind Vent", "#9fe8dc", "metal", 2.0, "pickaxe", 1, light=5); say("wind_vent", "Wind rises from it, 40 blocks high. Step in and it carries you up. Crouch to sink.")
b("storm_lamp", "Storm Lamp", "#a8e6ff", "lamp", .6, None, 0, light=15); say("storm_lamp", "A bit of lightning, kept in glass.")
# ------------------------------------------------------------------ plants
plant("windgrass", "Windgrass", "#8fd06a"); plant("sunreed", "Sunreed", "#f2cb58"); plant("skybell", "Skybell", "#8f7bff"); plant("puffbloom", "Puffbloom", "#fff0f8")
plant("sky_tendril", "Sky Tendril", "#6fae6a", climb=True)
for k, v in dict(windgrass="The wind combs it all day long.", sunreed="Whole plains of it shine like gold. It grows on Aeris only.", skybell="Rings when the wind touches it. Almost.", puffbloom="One breath, and it is gone.",
                 skyblossom_leaves="Falls all year round, and never runs out.", wild_leaves="Leaves of the oldest trees above the clouds.").items(): say(k, v)
say("sky_tendril", "Hangs from the islands and grows beside the great roots. You can climb it.")
# ------------------------------------------------------------------ ores in the rock of this world
MAIN = {q["id"]: q for q in json.load(open(f"{OUT}/blocks.json"))["blocks"]}
HOST = {}
def hosted(look, name, color, rocks, ores):
    for o in ores:
        q = MAIN[o]; i = f"{look}_{o}"
        b(i, f"{name} {q['name'].replace('Violet ', '')}", color, "ore", q["hardness"], "pickaxe", q["tier"], q["drops"], ore_color=q["ore_color"], light=q["light"])
        for k in rocks: HOST.setdefault(o, {})[k] = i
hosted("aerolith", "Aerolith", "#9a91b4", ["aerolith", "pale_aerolith"], ["iron_ore", "copper_ore", "silver_ore", "quartz_ore", "coal_ore"])
hosted("storm", "Storm", "#454058", ["storm_rock"], ["gold_ore", "titanium_ore", "diamond_ore", "iron_ore"])

t = "crafting_table"
r("skyblossom_planks", 4, "hand", ("skyblossom_log", 1)); r("aerolith_bricks", 4, t, ("aerolith", 4)); r("pale_aerolith_bricks", 4, t, ("pale_aerolith", 4))
r("wind_vent", 1, t, ("liftstone", 4), ("iron_ingot", 2), ("aerolith", 3)); r("storm_lamp", 2, t, ("stormglass_charged", 1), ("glass", 2))
r("stick", 6, "hand", ("skyroot", 1), id="stick_skyroot")
# what the sky gives makes things lighter: the same gear as in items.gear.json, for less metal
r("glider", 1, t, ("skysilk", 4), ("liftstone", 2), ("stick", 4), id="glider_skysilk"); r("parachute", 2, t, ("skysilk", 2), ("stick", 2), id="parachute_skysilk")
r("jetpack", 1, t, ("liftstone", 6), ("titanium_ingot", 4), ("circuit", 1), ("seal", 2), ("fuel_cell", 2), id="jetpack_liftstone")
r("fuel_cell", 3, t, ("stormglass_charged", 1), ("copper_ingot", 3), id="fuel_cell_stormglass")

# ------------------------------------------------------------------ landscapes
def P(**k): return [dict(block=a, density=v) for a, v in k.items()]
def patch(block, d, **k): return [dict(block=block, density=d, clump=True, **k)]
def T(kind, log, leaves, d): return dict(kind=kind, log=log, leaves=leaves, density=d)
def mix(*a): return [dict(top=q[0], share=q[1], size_blocks=q[2], **({"rock": True} if len(q) > 3 else {})) for q in a]
def bio(id, name, color, top, under, rock, land, trees, plants, say, **k): return dict(id=id, name=name, map_color=color, top=top, under=under, rock=rock, land=land, trees=trees, plants=plants, animals=[], discover_text=say, **k)
def low(*a, zone=2, **k): return bio(*a, only=True, below=True, zone=zone, **k)
G, S, A, PA, SR, SS = "cloudgrass", "aeris_soil", "aerolith", "pale_aerolith", "storm_rock", "storm_soil"
ROCK = [A, A, PA, A, A, A, PA]
blossom = lambda d: T("cherry", "skyblossom_log", "skyblossom_leaves", d)
bush = lambda d, leaf="skyblossom_leaves": T("bush", "skyblossom_log", leaf, d)
BIOMES = [
 bio("sunreed_plains", "Sunreed Plains", "#ecc75c", "sun_turf", S, PA, dict(rough=.3), [blossom(.0006), bush(.0015, "goldleaf_leaves"), T("boulder", PA, None, .003)],
     patch("sunreed", .62) + P(sunreed=.34, puffbloom=.02), "Gold to the edge of the world, and then clouds.",
     arches=.05, strata=ROCK, giant=dict(log="glowcap_log", leaves="skyblossom_leaves", chance=.05, size=1.35)),
 bio("windmeadow", "Windmeadows", "#9fd67a", G, S, A, dict(rough=.55), [bush(.004), blossom(.004), T("boulder", PA, None, .005)],
     patch("windgrass", .50) + P(windgrass=.15, puffbloom=.05) + patch("skybell", .16) + P(silkbloom=.004), "The grass runs, and never gets there.",
     arches=.05, strata=ROCK, giant=dict(log="skyblossom_log", leaves="skyblossom_leaves", chance=.06, size=1.1)),
 bio("blossom_vale", "Blossom Vale", "#f2a5cf", G, S, A, dict(rough=.45), [blossom(.036), bush(.012), T("boulder", A, None, .005)],
     patch("windgrass", .26) + P(windgrass=.05, cherry_petals=.08, puffbloom=.03) + patch("skybell", .07) + P(silkbloom=.006), "It is always spring here.",
     arches=.05, strata=ROCK, giant=dict(log="skyblossom_log", leaves="skyblossom_leaves", chance=.5, size=1.15)),
 bio("elderwood", "Elderwood", "#4f9a6a", "wildmoss", S, A, dict(rough=.5, step=.35, canyon=.6), [T("jungle", "skyroot", "wild_leaves", .02), T("bush", "skyroot", "wild_leaves", .06), T("log", "skyroot", "wildmoss", .012), T("mushroom", "glowcap_log", "glowcap_leaves", .004)],
     P(fern=.12, big_fern=.10, windgrass=.08, glow_moss=.03, silkbloom=.015) + patch("skybell", .07), "Trees that were old when the clouds were young.",
     strata=ROCK, giant=dict(log="skyroot", leaves="wild_leaves", other="glassleaf_leaves", chance=.85, size=1.9)),
 bio("liftstone_reach", "Liftstone Reach", "#c98aff", G, S, A, dict(rough=.3, karst=.7), [T("shards", "liftstone", "amethyst_crystal", .010), T("crystal", "liftstone", "amethyst_crystal", .003), blossom(.012)],
     patch("windgrass", .3) + P(windgrass=.08, crystal_cluster=.03) + patch("skybell", .10), "Even the stones are trying to leave.",
     isles=.6, arches=.12, strata=ROCK, mix=mix((A, .12, 24)), giant=dict(log="skyblossom_log", leaves="skyblossom_leaves", chance=.1, size=1)),
 bio("crystal_heights", "Crystal Heights", "#bcd8f4", PA, PA, PA, dict(rough=.35, alp=1, spire=.75), [T("shards", "skycrystal", "stormglass", .010), T("boulder", PA, A, .008)],
     P(windgrass=.03, crystal_cluster=.01), "Every peak rings when the wind turns.", zone=1, tower="skycrystal", snow="snow", snow_y=196,
     strata=[PA, PA, A, PA, PA, PA, A], mix=mix((G, .4, 32), (A, .12, 24))),
 bio("golden_ridges", "Golden Ridges", "#e0b04a", "sun_turf", S, "sandstone", dict(rough=.4, alp=.75, step=.55), [T("maple", "goldleaf_log", "goldleaf_leaves", .03), T("bush", "goldleaf_log", "goldleaf_leaves", .02), T("boulder", "sandstone", None, .008)],
     patch("sunreed", .25) + P(sunreed=.10, gold_fan=.03), "The evening stays here a little longer.", zone=1, arches=.10,
     strata=["sandstone", "sandstone", PA, "sandstone", "cream_claystone", "sandstone", PA]),
 low("gloomwood", "Gloomwood", "#5a4a9a", "fen_turf", SS, SR, dict(rough=.3), [T("mushroom", "glowcap_log", "glowcap_leaves", .03), T("mushroom", "glowcap_log", "gloomcap_leaves", .03), T("bush", "glowcap_log", "gloomcap_leaves", .01)],
     P(glow_moss=.12, glow_shroom=.09, coil_fern=.04), "A forest that lights itself. It does not do it for you.", strata=[SR, SR, "basalt"],
     giant=dict(log="glowcap_log", leaves="glowcap_leaves", other="gloomcap_leaves", chance=.8, size=1.15)),
 low("broken_expanse", "Broken Expanse", "#4a4a66", SS, SS, SR, dict(rough=.6, crack=.6, step=.4, karst=.55), [T("dead", "petrified_log", None, .012), T("boulder", SR, None, .012), T("boulder", A, "liftstone", .002)],
     P(dead_bush=.03, crystal_cluster=.004), "Somebody built rings here. Nobody remembers what for.", arches=.7),
 low("storm_spires", "Storm Spires", "#6a5a9a", SR, SR, "basalt", dict(rough=.5, spire=1, hex=.35), [T("shards", "stormglass", "stormglass_charged", .010), T("boulder", SR, None, .015)],
     P(crystal_cluster=.02), "Where all the lightning goes.", arches=.05, strata=["basalt", SR, "basalt", "basalt"]),
 low("ember_wastes", "Ember Wastes", "#c8542a", "ash", "ash", "obsidian", dict(rough=.4, volcano=1, crack=1), [T("boulder", "obsidian", "magma_rock", .008), T("vent", "basalt", None, .003), T("dead", "petrified_log", None, .003)],
     P(ember_vent=.02, ember_bush=.012, ember_moss=.03), "The ground is closer to the fire than you are to the sky.", zone=3, lava="magma_rock", arches=.12,
     strata=["obsidian", "basalt", "obsidian", "basalt", "basalt"], mix=mix(("cinder", .25, 32), ("basalt", .15, 24))),
 low("black_shores", "Black Shores", "#26304a", "black_sand", "black_sand", SR, dict(rough=.12), [T("boulder", "obsidian", None, .006), T("shards", "stormglass", None, .002)],
     P(glow_shroom=.02, glow_moss=.03) + [dict(block="lily_pad", density=.02, floats=True)], "The sea is black, and it is not empty.", zone=4)]
b("wild_leaves", "Elderwood Leaves", "#58b09c", "leaves", .2, None, 0, D(("stick", 1, .1)), transparent=True)
UP, DOWN = [q["id"] for q in BIOMES if "below" not in q], [q["id"] for q in BIOMES if "below" in q]
def o(block, lo, hi, vein, n, biomes=None): return dict(block=block, min_y=lo, max_y=hi, vein=vein, per_chunk=n, biomes=biomes, **({"hosts": HOST[block]} if block in HOST else {}))
PLANET = dict(id="aeris", name="Aeris", kind="planet", floating=True, seed=13193, parent=None, width=163840, depth=81920, gravity=.7, breathable=True, day_minutes=24,
  sky=dict(day="#a9b4ee", horizon="#f6d3e4", sunset="#ff9fae", night="#1b1640"), fog="#ecd6ea", water_color="#5fb6e8", liquid=None, height_map=None, biome_map=None, biomes=BIOMES,
  ores=[o("iron_ore", 96, 230, 9, 9), o("copper_ore", 96, 230, 9, 7), o("coal_ore", 96, 230, 12, 7), o("silver_ore", 96, 230, 7, 3.5), o("quartz_ore", 96, 230, 8, 5), o("liftstone", 98, 170, 6, 2.2), o("liftstone", 98, 215, 8, 6, ["liftstone_reach"]), o("stormglass", 100, 230, 6, 5, ["crystal_heights"]),
        o("iron_ore", 4, 84, 9, 8), o("gold_ore", 4, 84, 8, 6), o("titanium_ore", 4, 84, 8, 6), o("diamond_ore", 4, 50, 6, 3), o("stormglass", 4, 84, 7, 4)],
  caves=[dict(share=0, min_y=0, max_y=255, wall=None, floor=None, ceil=None, floor2=None, ceil2=None, grows=[], hangs=[dict(block="sky_tendril", density=.09, tall=9, clump=True), dict(block="roots", density=.03)]),
         dict(share=0, min_y=0, max_y=0, wall=None, floor=None, ceil=None, floor2=None, ceil2=None, grows=[], hangs=[dict(block="glow_vine", density=.02, tall=7, clump=True), dict(block="roots", density=.03)])], # the second list hangs from the roof of the land below
  ground=dict(deep=SR, gravel=PA, clay=S, sky_root="skyroot", sky_moss="wildmoss", sky_vine="sky_tendril", sky_vent="wind_vent", sky_ring=SR, sky_road="pale_aerolith_bricks"),
  tagline="A whole land above the clouds, and another one under them.", strengths=["Liftstone, stormglass and skysilk grow nowhere else", "Low gravity, and wind that carries you", "Room to build where nobody walks by"], challenges=["One wrong step and you are under the clouds", "The land below is the most dangerous place there is", "No gold or titanium up here"], discover_text="Aeris. Mind the edge.")

# ------------------------------------------------------------------ animals: gentle above the clouds, dangerous below (server/part_creatures.gd, CONTRACTS.md "Creatures")
A = []
def a(id, name, biomes, size, c, c2, body, sp, hp, drops, **k):
    A.append({**dict(id=id, name=name, planet="aeris", biomes=biomes, size=size, color=c, color2=c2, body=body, speed=sp, health=hp, habitat="land", drops=drops, flees="temper" not in k, priority=2), **k})
M = lambda n: D(("raw_meat", n, 1.0), ("leather", 1, .7))
Q = "quadruped"; SUN, MEADOW, BLOSSOM, ROOT, LIFT, CRAG, RIDGE = UP; FEN, STORM, SHATTER, EMBER, SHORE = DOWN
a("cloud_grazer", "Cloud Grazer", [BLOSSOM, MEADOW, SUN], [.8, 1.1, 1.3], "#fdfbff", "#f3bfe0", Q, 1.5, 8, D(("wool", 2, 1.0), ("mutton", 1, 1.0), ("skysilk", 1, .2)), priority=1)
a("aether_stag", "Aether Stag", [BLOSSOM, ROOT, SUN], [.8, 1.75, 1.6], "#f3f1ff", "#8fe6ff", Q, 2.6, 12, D(("venison", 2, 1.0), ("leather", 1, .7), ("antler", 1, .4)), like="stag")
a("nimbus_hare", "Nimbus Hare", [MEADOW, LIFT, BLOSSOM, SUN], [.4, .6, .6], "#f6f6ff", "#ffb9cf", Q, 2.8, 3, D(("raw_meat", 1, 1.0)), like="hare")
a("aeris_ibex", "Aeris Ibex", [CRAG, RIDGE, LIFT], [.75, 1.3, 1.4], "#f1eae2", "#c9a86a", Q, 2.0, 14, D(("mutton", 2, 1.0), ("leather", 1, .7), ("horn", 1, .4)), like="ibex")
a("lightwing", "Lightwing", [BLOSSOM, ROOT, LIFT, MEADOW], [.45, .5, .7], "#fffaf0", "#ffd77a", "bird", 3.0, 3, D(("poultry", 1, .6), ("feather", 1, .7)), habitat="air")
a("thunderhog", "Thunderhog", [STORM, EMBER], [1.4, 1.5, 2.2], "#2f2940", "#b46bff", Q, 1.6, 30, D(("pork", 3, 1.0), ("tusk", 1, .4), ("stormglass", 1, .35)), temper="proud", group="night", weight=.8, space=7, patience=2.4, sight=18, run=4.2, glare="#e0b0ff", like="hog",
  attacks=[dict(do="charge", hit=6), dict(do="slam", hit=5, effect=["stun", .7])])
a("stormfang", "Stormfang", [STORM, SHATTER, EMBER], [.75, 1.1, 1.6], "#2e2840", "#b56dff", Q, 2.2, 16, D(("leather", 1, 1.0), ("stormglass", 1, .2)), temper="hunter", group="night", weight=1.3, pack=[2, 3], sight=30, run=5.0, glare="#e0b0ff", like="hound", variant_of="wolf", colors=["#453d5f", "#5f527f", "#9a3cff", "#efe6ff"],
  attacks=[dict(do="lunge", hit=4), dict(do="bite", hit=3)])
VOID = ["#433b60", "#5c5180", "#9a3cff", "#2a2440"] # body, plates, light, claws
a("void_stalker", "Void Stalker", [FEN, SHATTER, STORM], [1.2, 2.9, 2.2], VOID[0], VOID[2], Q, 2.4, 34, D(("leather", 2, 1.0), ("dark_shard", 1, .5), ("stormglass", 1, .3)), like="stalker", variant_of="stalker", colors=VOID, glare="#e0b0ff", temper="hunter", group="night", weight=.8, sight=30, run=4.8,
  attacks=[dict(do="lunge", hit=5, range=[3.0, 9.0]), dict(do="bite", hit=4, range=[0.0, 1.6])])
a("shard_wyrm", "Shard Wyrm", [SHATTER, STORM, SHORE], [1.8, 2.4, 5.2], VOID[0], VOID[2], "wyrm", 2.0, 46, D(("dark_shard", 2, .8), ("stormglass", 2, .6), ("shell_plate", 1, .5)), colors=["#393252", "#5b4f80", "#9a3cff", "#8076a6"], temper="hunter", group="night", weight=.6, sight=24, run=3.8, turn=2.6,
  attacks=[dict(do="bite", hit=6, range=[0.0, 2.2], around=1.3, wind=.8, rest=1.9), dict(do="spit", shot="gloom_orb", hit=3, range=[6.0, 16.0])])
a("storm_serpent", "Storm Serpent", [STORM, SHORE, SHATTER], [4.0, 1.5, 6.0], "#2b2850", VOID[2], "drake", 3.0, 28, D(("skysilk", 2, .7), ("stormglass_charged", 1, .3), ("fang", 1, .6)), habitat="air", colors=["#403c74", "#5d5398", "#a04bff", "#a99be0"], temper="hunter", group="night", weight=.5, sight=34, run=5.2, ring=9, turn=2.2,
  attacks=[dict(do="spit", shot="bolt", hit=4, range=[6.0, 20.0], wind=1.1, rest=3.2), dict(do="lunge", hit=5, range=[2.0, 12.0], high=0.0, fast=11.0, wind=.9)])
a("rift_brute", "Rift Brute", [EMBER, FEN, SHORE], [1.8, 2.4, 3.0], VOID[0], VOID[2], Q, 2.0, 50, D(("raw_meat", 3, 1.0), ("leather", 2, 1.0), ("dark_shard", 1, .5)), like="brute", variant_of="bison", colors=["#4d4468", "#383050", "#9a55e0", "#71659a"], glare="#e0a8ff", temper="proud", group="night", weight=.6, space=9, patience=2.6, sight=20, run=4.2,
  attacks=[dict(do="charge", hit=6), dict(do="bite", hit=4)])
a("rift_golem", "Rift Golem", [EMBER, SHATTER], [1.9, 2.6, 2.7], VOID[0], VOID[2], Q, 1.5, 64, D(("dark_shard", 2, 1.0), ("golem_core", 1, .3)), like="golem", variant_of="golem", colors=["#50486c", "#3f3757", "#9a3cff", "#3f3757"], glare="#e0b0ff", temper="proud", group="night", weight=.4, space=8, patience=2.6, sight=18, run=3.0,
  attacks=[dict(do="slam", hit=6), dict(do="bite", hit=4)])
a("glass_scuttler", "Glass Scuttler", [SHATTER, SHORE], [1.6, 1.0, 1.4], "#3a3257", "#c77dff", "crab", 1.6, 26, D(("stormglass", 2, .8), ("quartz", 2, .5)), temper="hunter", group="night", weight=1.0, sight=20, run=3.4,
  attacks=[dict(do="sweep", hit=5), dict(do="bite", hit=4)])
a("fen_lurker", "Fen Lurker", [FEN, SHORE], [1.3, 1.1, 1.4], "#2c2a4a", "#9f7bff", "frog", 1.4, 22, D(("raw_meat", 2, 1.0), ("glow_shroom", 2, .6)), temper="hunter", group="night", weight=1.0, sight=22, run=4.0, glare="#e0b0ff", like="lurker",
  attacks=[dict(do="lunge", hit=5, range=[3.0, 10.0]), dict(do="spit", shot="venom", hit=2)])
a("storm_wisp", "Storm Wisp", [STORM, FEN, SHATTER], [.9, 1.3, .9], "#8a55e8", "#c79bff", "jelly", 1.8, 10, D(("skysilk", 1, .5), ("stormglass_charged", 1, .15)), habitat="air", temper="hunter", group="night", weight=.8, sight=26, run=3.4, ring=6,
  attacks=[dict(do="spit", shot="bolt", hit=3, range=[5.0, 18.0], wind=1.1, rest=3.0), dict(do="touch", hit=2, effect=["stun", .5])])
for q in BIOMES: q["animals"] = [x["id"] for x in A if q["id"] in x["biomes"]]

for f, l in (("blocks", palette.blocks(B)), ("items", I), ("recipes", R), ("planets", [PLANET]), ("animals", A)):
    json.dump({f: l}, open(f"{OUT}/{f}.aeris.json", "w"), separators=(",", ":"), sort_keys=True)
print(len(B), "blocks", len(I), "items", len(R), "recipes")
