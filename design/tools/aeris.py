#!/usr/bin/env python3
"""Aeris, the sky world: its planet, landscapes, blocks, items and recipes.
Usage: aeris.py     writes game/project/data/{planets,blocks,items,recipes,animals}.aeris.json. Then run make_textures.py, make_items.py
and import_design.py; the pictures of its plants are in aeris_art.py. How the land is shaped: game/native/src/sky.h.

Landscapes above the clouds come first; "below" marks those of the storm ground under them. What "land" means here:
  rough   hills            alp    ridges      karst  round pillars     spire  needles       step  terraces
  river   chance that an island has a pond with streams that fall off its rim
  canyon  how rooted the land is: chance of root bridges to other islands and of a root down to the ground
  isles   chance of a small island per 256 blocks       giant  {log, leaves, chance per 64 blocks}: trees over 20 blocks high"""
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
turf("cloudgrass", "Cloudgrass", "#74bf5e", "aeris_soil", SOIL); turf("wildmoss", "Wildmoss", "#3f8f63", "aeris_soil", SOIL)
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
it("skysilk", "Skysilk", "#ffe6f6", "cloth", info="Lighter than a feather and very strong. For gliders and parachutes.")
plant("silkbloom", "Silkbloom", "#ffe0f2", D(("silkbloom", 1, 1.0), ("skysilk", 2, 1.0)), form="bush", use="pick", again="silkbloom_bare"); plant("silkbloom_bare", "Silkbloom", "#7fae7a", D(("silkbloom", 1, 1.0)), form="bush", grows_to="silkbloom", grow_minutes=12)
say("silkbloom", "Glow moths spin their silk in it. Pick it, and it comes back.", places="silkbloom_bare")
b("wind_vent", "Wind Vent", "#9fe8dc", "metal", 2.0, "pickaxe", 1, light=5); say("wind_vent", "Wind rises from it, 40 blocks high. Step in and it carries you up. Crouch to sink.")
b("storm_lamp", "Storm Lamp", "#a8e6ff", "lamp", .6, None, 0, light=15); say("storm_lamp", "A bit of lightning, kept in glass.")
# ------------------------------------------------------------------ plants
plant("windgrass", "Windgrass", "#8fd06a"); plant("skybell", "Skybell", "#8f7bff"); plant("puffbloom", "Puffbloom", "#fff0f8")
plant("sky_tendril", "Sky Tendril", "#6fae6a", climb=True); say("sky_tendril", "Hangs from the islands and grows beside the great roots. You can climb it.")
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
def low(*a, **k): return bio(*a, only=True, below=True, **k)
G, S, A, PA, SR, SS = "cloudgrass", "aeris_soil", "aerolith", "pale_aerolith", "storm_rock", "storm_soil"
ROCK = [A, A, PA, A, A, A, PA]
blossom = lambda d: T("cherry", "skyblossom_log", "skyblossom_leaves", d)
bush = lambda d, leaf="skyblossom_leaves": T("bush", "skyblossom_log", leaf, d)
BIOMES = [
 bio("blossom_isles", "Blossom Isles", "#f2a5cf", G, S, A, dict(rough=.35, river=.95, canyon=.12), [blossom(.05), bush(.02), T("boulder", A, None, .006)],
     patch("windgrass", .34) + P(windgrass=.10, cherry_petals=.16, puffbloom=.03) + patch("skybell", .07) + P(silkbloom=.006), "It is always spring, and it is a long way down.",
     isles=.62, strata=ROCK, giant=dict(log="skyblossom_log", leaves="skyblossom_leaves", chance=.55)),
 bio("windmeadow", "Windmeadows", "#9fd67a", G, S, A, dict(rough=.55, river=.85, canyon=.08), [bush(.004), blossom(.004), T("boulder", PA, None, .006)],
     patch("windgrass", .55) + P(windgrass=.22, puffbloom=.05) + patch("skybell", .12) + P(silkbloom=.004), "The grass runs, and the island stays.",
     isles=.42, strata=ROCK, giant=dict(log="skyblossom_log", leaves="skyblossom_leaves", chance=.06)),
 bio("rootwild", "Rootwild", "#4f9a6a", "wildmoss", S, A, dict(rough=.5, river=.8, step=.5, canyon=.8), [T("jungle", "skyroot", "wild_leaves", .05), T("bush", "skyroot", "wild_leaves", .08), T("log", "skyroot", "wildmoss", .02)],
     P(fern=.12, big_fern=.10, windgrass=.10, glow_moss=.02, silkbloom=.02) + patch("skybell", .05), "The roots were here first. The islands came to them.",
     isles=.5, strata=ROCK, giant=dict(log="skyroot", leaves="wild_leaves", chance=.5)),
 bio("stormglass_crags", "Stormglass Crags", "#c9c0da", PA, PA, PA, dict(rough=.4, river=.25, alp=1, spire=.4), [T("shards", "stormglass", None, .006), T("boulder", PA, A, .012)],
     P(windgrass=.03, crystal_cluster=.008), "Every peak here has been struck, and is waiting for the next one.",
     isles=.4, strata=[PA, PA, A, PA, PA, PA, A], mix=mix((G, .3, 32), (A, .12, 24))),
 bio("liftstone_reach", "Liftstone Reach", "#c98aff", G, S, A, dict(rough=.25, river=.5, karst=.9), [T("shards", "liftstone", "amethyst_crystal", .010), T("crystal", "liftstone", "amethyst_crystal", .003), blossom(.012)],
     patch("windgrass", .3) + P(windgrass=.08, crystal_cluster=.03) + patch("skybell", .10), "Even the stones are trying to leave.",
     isles=.92, strata=ROCK, mix=mix((A, .12, 24)), giant=dict(log="skyblossom_log", leaves="skyblossom_leaves", chance=.1)),
 low("understorm", "Understorm", "#4a4a66", SS, SS, SR, dict(rough=.4, crack=.5), [T("dead", "petrified_log", None, .012), T("boulder", SR, None, .012), T("boulder", A, "liftstone", .002)],
     P(dead_bush=.02, ember_vent=.002, coil_fern=.03), "The sky fell here, once. Pieces of it still do."),
 low("glowfen", "Glowfen", "#2c8a86", "fen_turf", SS, SR, dict(rough=.12, river=1), [T("mushroom", "glowcap_log", "glowcap_leaves", .035), T("bush", "glowcap_log", "glowcap_leaves", .01)],
     P(glow_moss=.10, glow_shroom=.08, coil_fern=.06) + [dict(block="lily_pad", density=.12, floats=True)], "Light without a sun. Something waits in it."),
 low("shatterfields", "Shatterfields", "#6a5a9a", SR, SR, SR, dict(rough=.6, spire=1, hex=.3), [T("shards", "stormglass", "stormglass_charged", .010), T("boulder", SR, None, .02)],
     P(crystal_cluster=.02, ember_vent=.004), "Where all the lightning goes.")]
b("wild_leaves", "Wildwood Leaves", "#4fa06c", "leaves", .2, None, 0, D(("stick", 1, .1)), transparent=True)
UP, DOWN = [q["id"] for q in BIOMES if "below" not in q], [q["id"] for q in BIOMES if "below" in q]
def o(block, lo, hi, vein, n, biomes=None): return dict(block=block, min_y=lo, max_y=hi, vein=vein, per_chunk=n, biomes=biomes, **({"hosts": HOST[block]} if block in HOST else {}))
PLANET = dict(id="aeris", name="Aeris", kind="planet", floating=True, parent=None, width=163840, depth=81920, gravity=.7, breathable=True, day_minutes=24,
  sky=dict(day="#a9b4ee", horizon="#f6d3e4", sunset="#ff9fae", night="#1b1640"), fog="#ecd6ea", water_color="#5fb6e8", liquid=None, height_map=None, biome_map=None, biomes=BIOMES,
  ores=[o("iron_ore", 90, 215, 9, 9), o("copper_ore", 90, 215, 9, 7), o("coal_ore", 90, 215, 12, 7), o("silver_ore", 90, 215, 7, 3.5), o("quartz_ore", 90, 215, 8, 5), o("liftstone", 80, 170, 6, 2.2), o("liftstone", 80, 215, 8, 6, ["liftstone_reach"]), o("stormglass", 100, 215, 6, 5, ["stormglass_crags"]),
        o("iron_ore", 4, 60, 9, 8), o("gold_ore", 4, 60, 8, 6), o("titanium_ore", 4, 60, 8, 6), o("diamond_ore", 4, 40, 6, 3), o("stormglass", 4, 66, 7, 4)],
  caves=[dict(share=0, min_y=0, max_y=255, wall=None, floor=None, ceil=None, floor2=None, ceil2=None, grows=[], hangs=[dict(block="sky_tendril", density=.09, tall=9, clump=True), dict(block="roots", density=.03)])],
  ground=dict(deep=SR, gravel=PA, clay=S, sky_root="skyroot", sky_moss="wildmoss", sky_vine="sky_tendril", sky_vent="wind_vent", sky_ring=SR),
  tagline="Islands over a sea of clouds.", strengths=["Liftstone, stormglass and skysilk grow nowhere else", "Low gravity, and wind that carries you", "Room to build where nobody walks by"], challenges=["One wrong step and you are under the clouds", "The storm ground below is the most dangerous place there is", "No gold or titanium up here"], discover_text="Aeris. Mind the edge.")

# ------------------------------------------------------------------ animals: gentle above the clouds, dangerous below (server/part_creatures.gd, CONTRACTS.md "Creatures")
A = []
def a(id, name, biomes, size, c, c2, body, sp, hp, drops, **k):
    A.append({**dict(id=id, name=name, planet="aeris", biomes=biomes, size=size, color=c, color2=c2, body=body, speed=sp, health=hp, habitat="land", drops=drops, flees="temper" not in k, priority=2), **k})
M = lambda n: D(("raw_meat", n, 1.0), ("leather", 1, .7))
Q = "quadruped"; BLOSSOM, MEADOW, ROOT, CRAG, LIFT = UP; STORM, FEN, SHATTER = DOWN
a("cloudling", "Cloudling", [BLOSSOM, MEADOW], [.8, 1.1, 1.3], "#fdfbff", "#f3bfe0", Q, 1.5, 8, D(("wool", 2, 1.0), ("raw_meat", 1, 1.0), ("skysilk", 1, .2)), priority=1)
a("petal_deer", "Petal Deer", [BLOSSOM, ROOT], [.7, 1.7, 1.5], "#f0b4d2", "#fff3f8", Q, 2.6, 10, M(2))
a("wind_hare", "Wind Hare", [MEADOW, LIFT, BLOSSOM], [.35, .5, .55], "#e6f2dc", "#ffb9cf", Q, 2.8, 3, D(("raw_meat", 1, 1.0)))
a("crag_goat", "Crag Goat", [CRAG, LIFT], [.7, 1.2, 1.3], "#d9d2ea", "#8f86b4", Q, 2.0, 12, M(2))
a("ribbonwing", "Ribbonwing", [BLOSSOM, ROOT, LIFT], [.35, .45, .6], "#ff8fc6", "#ffe08a", "bird", 3.0, 3, D(("raw_meat", 1, .6)), habitat="air")
a("thunderhog", "Thunderhog", [STORM, SHATTER], [1.4, 1.5, 2.2], "#4a4560", "#8fe0ff", Q, 1.6, 30, D(("raw_meat", 3, 1.0), ("leather", 2, 1.0), ("stormglass", 1, .35)), temper="proud", group="night", weight=1.0, space=7, patience=2.4, sight=18, run=4.2,
  attacks=[dict(do="charge", hit=6), dict(do="slam", hit=5, effect=["stun", .7])])
a("stormfang", "Stormfang", [STORM, SHATTER], [.75, 1.1, 1.6], "#4d4870", "#9fe4ff", Q, 2.2, 16, D(("leather", 1, 1.0), ("stormglass", 1, .2)), temper="hunter", group="night", weight=1.6, pack=[2, 3], sight=30, run=5.0,
  attacks=[dict(do="lunge", hit=4), dict(do="bite", hit=3)])
a("glass_scuttler", "Glass Scuttler", [SHATTER], [1.6, 1.0, 1.4], "#4d6f9e", "#a8f0ff", "crab", 1.6, 26, D(("stormglass", 2, .8), ("quartz", 2, .5)), temper="hunter", group="night", weight=1.0, sight=20, run=3.4,
  attacks=[dict(do="sweep", hit=5), dict(do="bite", hit=4)])
a("fen_lurker", "Fen Lurker", [FEN], [1.3, 1.1, 1.4], "#1f6f70", "#9ff5d0", "frog", 1.4, 22, D(("raw_meat", 2, 1.0), ("glow_shroom", 2, .6)), temper="hunter", group="night", weight=1.0, sight=22, run=4.0,
  attacks=[dict(do="lunge", hit=5, range=[3.0, 10.0]), dict(do="spit", shot="venom", hit=2)])
a("storm_wisp", "Storm Wisp", [STORM, FEN, SHATTER], [.9, 1.3, .9], "#7a8cff", "#b8f2ff", "jelly", 1.8, 10, D(("skysilk", 1, .5), ("stormglass_charged", 1, .15)), habitat="air", temper="hunter", group="night", weight=.8, sight=26, run=3.4, ring=6,
  attacks=[dict(do="spit", shot="bolt", hit=3, range=[5.0, 18.0], wind=1.1, rest=3.0), dict(do="touch", hit=2, effect=["stun", .5])])
for q in BIOMES: q["animals"] = [x["id"] for x in A if q["id"] in x["biomes"]]

for f, l in (("blocks", palette.blocks(B)), ("items", I), ("recipes", R), ("planets", [PLANET]), ("animals", A)):
    json.dump({f: l}, open(f"{OUT}/{f}.aeris.json", "w"), separators=(",", ":"), sort_keys=True)
print(len(B), "blocks", len(I), "items", len(R), "recipes")
