#!/usr/bin/env python3
"""Enemies and sea monsters: who they are, where they live, how they fight and what they leave behind.
Usage: creatures.py     writes game/project/data/{animals,items,recipes}.creatures.json. Then, after a new item:
make_items.py --part creatures (pictures: creatures_art.py). What the fields mean: CONTRACTS.md section 6, "Creatures".
Peaceful animals are in build_data.py; a line here with one of their ids only adds to it."""
import glob, json, os
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game/project/data")
E,O,L,A,M='earth','oruna','luna','ashka','mirel'
R=[]
def c(id,name,planet,**k):
    d={"id":id,"name":name,"planet":planet,"habitat":"land","body":"quadruped","flees":False,"drops":[]}
    d.update(k); d.setdefault("color",d["colors"][0] if "colors" in d else "#666666"); d.setdefault("color2",d["colors"][1] if "colors" in d else "#444444")
    R.append(d)
def at(do,**k): return dict({"do":do},**k)
def drop(i,n=1,most=None,ch=1.0):
    d={"item":i,"count":n,"chance":ch}
    if most: d["most"]=most
    return d
FOREST=['grassland','temperate_forest','taiga','savanna','rainforest','cherry_grove','autumn_forest','redwood_forest','karst_forest','flower_meadow','steppe','scrubland','mountains']
DRY=['desert','red_outback','canyonlands','salt_flat','savanna','scrubland','oasis']
WET=['wetland','mangrove','oasis','rainforest']
ALL_E=FOREST+DRY+['wetland','mangrove','tundra','beach','basalt_coast','volcanic','ice_cap']
ALL_E=list(dict.fromkeys(ALL_E))
# --- what was there already
for i,t in {"wolf":dict(temper="proud",space=5,sight=16,attacks=[at("lunge",hit=3),at("bite",hit=2)],run=4.6),
 "lion":dict(temper="proud",space=6,sight=18,attacks=[at("lunge",hit=4),at("bite",hit=3)],run=4.8),
 "jaguar":dict(temper="proud",space=5,sight=16,attacks=[at("lunge",hit=4),at("bite",hit=3)],run=4.8),
 "brown_bear":dict(temper="proud",space=5,sight=14,attacks=[at("bite",hit=4),at("sweep",hit=4,around=1.6)],run=4.0),
 "polar_bear":dict(temper="proud",space=6,sight=16,attacks=[at("bite",hit=4),at("sweep",hit=4,around=1.6)],run=4.0),
 "bison":dict(attacks=[at("charge",hit=4,range=[3.0,10.0]),at("bite",hit=2)],run=4.4),
 "elephant":dict(attacks=[at("slam",hit=5),at("bite",hit=4)],run=3.6),
 "reef_shark":dict(temper="proud",space=5,sight=12,attacks=[at("bite",hit=3)],run=4.4)}.items(): R.append(dict({"id":i},**t))
# --- Earth
c("night_panther","Night Panther",E,like="panther",variant_of="jaguar",colors=["#4a4468","#363150","#5a5380","#1a1726"],glare="#ffd23c",size=[0.9,1.05,1.9],speed=3.0,run=5.0,health=16,temper="hunter",group="night",biomes=FOREST,weight=1.0,sight=18,attacks=[at("lunge",hit=4),at("bite",hit=3)])
c("horned_brute","Horned Brute",E,like="brute",variant_of="bison",colors=["#6a4634","#4a3029","#d8b48a","#a87a68"],glare="#ff6a2a",size=[1.7,2.3,2.9],speed=2.2,run=4.2,health=45,temper="proud",group="day",biomes=['steppe','savanna','canyonlands','redwood_forest','tundra','grassland','mountains'],space=9,patience=2.6,sight=20,weight=1.0,attacks=[at("charge",hit=6),at("bite",hit=4)])
c("crocodile","Crocodile",E,body="croc",habitat="shore",colors=["#5f8a3a","#c9c98a","#ffc23c","#fbf6ea"],size=[1.1,0.95,3.6],speed=1.6,run=3.6,health=24,temper="hunter",group="day",biomes=WET,sight=9,weight=1.0,attacks=[at("lunge",hit=5,range=[1.5,4.5],high=0.5,wind=0.75),at("bite",hit=4)])
c("dune_scorpion","Dune Scorpion",E,body="scorpion",colors=["#c98a45","#8a5a34","#ffdf4a","#4a3028"],size=[1.6,1.15,1.6],speed=2.4,run=3.9,health=14,temper="hunter",group="night",biomes=DRY,sight=14,weight=1.2,attacks=[at("bite",hit=3,range=[0.0,1.4],effect=["poison",4.0]),at("bite",hit=2)])
c("cave_crawler","Cave Crawler",E,body="bug",colors=["#675e78","#8f7c8c","#ff5a3c","#e6d6c2"],size=[1.3,0.85,1.3],speed=2.6,run=4.2,health=12,temper="hunter",group="cave",biomes=["*"],climb=2,sight=14,weight=1.0,attacks=[at("lunge",hit=3,range=[2.0,5.0],high=0.9),at("bite",hit=2)])
c("shade","Shade",E,body="shade",colors=["#51467a","#3a3158","#c070ff","#7a68a4"],size=[0.9,2.1,0.9],speed=2.2,run=3.7,health=20,temper="hunter",group="night",biomes=ALL_E,fades=True,sight=18,weight=1.3,attacks=[at("bite",hit=3,range=[0.0,1.6],around=1.1),at("sweep",hit=3,range=[0.0,1.4],around=2.0,wind=0.8)])
c("gloom_caster","Gloom Caster",E,body="caster",colors=["#5a4690","#3f3166","#d07cff","#e4d4f4"],size=[0.9,2.4,0.9],speed=2.0,run=3.0,health=16,temper="hunter",group="night",biomes=ALL_E,fades=True,sight=20,ring=8,weight=0.4,attacks=[at("spit",hit=3,shot="gloom_orb"),at("bite",hit=2,range=[0.0,1.4])])
c("dusk_golem","Dusk Golem",E,like="golem",variant_of="golem",colors=["#5a5272","#443d58","#b85cff","#443d58"],glare="#d08cff",size=[1.8,2.5,2.6],speed=1.6,run=2.9,health=60,temper="hunter",group="night",biomes=ALL_E,fades=True,sight=16,weight=0.3,attacks=[at("slam",hit=6),at("bite",hit=4),at("charge",hit=5,range=[5.0,12.0],fast=7.5)])
# Zombies are the people who once lived there, in their clothes and with their tools (client/dead_figure.gd). Same rule for the first name.
def person(sp=0,g=0,**k): return dict(species=sp,gender=g,dead=0,**k)
def dead(id_, name, planet, looks, wear, pose, **k): c(id_, name, planet, **{**dict(kin="zombie", body="person", color="#86a06a", look=looks, wear=wear, pose=pose, mindless=True, slow=1.5, size=[0.8,1.85,0.8], speed=1.4, temper="hunter", group="night", biomes=ALL_E, sight=16, pack=[2,3], skill=0.2, arms=[""], attacks=[]), **k})
TORN=[drop("wool",1,None,0.4)]
dead("zombie","Zombie Traveler",E,[person(body=1,outfit=1,c1=7,c2=5,c3=8,hair=3,back=3,back_c=6,neck=1,neck_c=10,head=0),person(g=1,body=0,outfit=13,c1=18,c2=5,c3=7,hair=9,back=3,back_c=20,neck=0,head=0),person(body=0,outfit=5,c1=20,c2=3,c3=1,hair=2,back=5,back_c=6,neck=1,neck_c=8,head=2)],
  ["dead_face","dead_body",""],dict(hunch=0.16,reach=1.25,limp=0.1,tilt=0.15),run=3.7,health=16,power=2.4,weight=1.2,fades=True,drops=TORN+[drop("bread",1,None,0.3),drop("torch",1,3,0.3)])
dead("zombie_miner","Zombie Miner",E,[person(body=3,height=4,outfit=3,c1=5,c2=3,c3=9,hair=1,head_c=9,head=0,emblem=0),person(body=4,height=3,outfit=14,c1=5,c2=2,c3=9,hair=0,head_c=8,head=0,beard=2)],
  ["dead_lamp","dead_body","dead_tools"],dict(hunch=0.34,limp=0.08,tilt=-0.1),arms=["stone_pickaxe","iron_pickaxe"],run=2.5,health=26,power=1.5,slow=2.2,weight=0.6,fades=True,biomes=[b for b in ALL_E if b in ("mountains","canyonlands","red_outback","steppe","taiga","karst_forest","volcanic","tundra","desert","scrubland")],drops=TORN+[drop("coal",1,3,0.7),drop("raw_iron",1,2,0.4),drop("torch",1,3,0.3),drop("iron_pickaxe",1,None,0.02)])
dead("zombie_guard","Zombie Guard",E,[person(body=3,height=7,outfit=9,c1=15,c2=14,c3=9,hair=1,head_c=15,head=0),person(body=0,height=6,outfit=9,c1=15,c2=14,c3=9,hair=1,head_c=15,head=0)],
  ["dead_cap","dead_body","dead_shield"],dict(hunch=0.06,limp=0.05,tilt=0.1),arms=["iron_sword","iron_spear","stone_sword"],run=2.8,health=28,power=0.85,slow=1.6,pack=[1,2],weight=0.5,fades=True,drops=TORN+[drop("iron_ingot",1,None,0.4),drop("wood_shield",1,None,0.03)])
dead("zombie_farmer","Zombie Farmer",E,[person(body=0,outfit=14,c1=15,c2=10,c3=9,hair=2,head=0),person(g=1,body=0,outfit=14,c1=16,c2=6,c3=9,hair=19,head=0),person(body=4,height=4,outfit=14,c1=15,c2=20,c3=9,hair=0,beard=2,head=0)],
  ["dead_straw","dead_body",""],dict(hunch=0.24,limp=0.2,tilt=0.25,reach=0.8),arms=["stone_hoe","iron_hoe","wood_shovel",""],run=2.9,health=20,power=1.6,weight=0.8,fades=True,biomes=[b for b in ALL_E if b in ("grassland","temperate_forest","savanna","steppe","flower_meadow","autumn_forest","cherry_grove","wetland","oasis","scrubland")],drops=TORN+[drop("wheat",1,3,0.6),drop("carrot",1,2,0.3)])
dead("zombie_scholar","Zombie Scholar",E,[person(body=1,height=9,outfit=6,c1=1,c2=2,c3=13,hair=4,hair_c=1,head=0),person(g=1,body=1,height=7,outfit=6,c1=0,c2=3,c3=12,hair=20,hair_c=7,head=0)],
  ["dead_glasses","dead_body","dead_books"],dict(hunch=0.1,reach=0.5,tilt=0.3,limp=0.04),calls=True,run=2.6,health=12,power=1.6,sight=24,pack=[1,2],weight=0.4,fades=True,drops=TORN+[drop("book",1,2,0.6),drop("circuit",1,None,0.1)])
# Skeletons have a player's bones and weapons (client/bone_figure.gd). The first one keeps the name quests ask for; all of a "kin" count as it.
def bones(id_, name, planet, c1, c2, glow, wear, **k): c(id_, name, planet, **{**dict(kin="skeleton", body="person", color=["#ddd3d6","#a49caa","#6d6878","#3d3945"][c1], look=dict(species=0, body=1, height=5, hair=0, outfit=0, c1=c1, c2=c2, c3=glow), wear=wear, size=[0.7,1.85,0.7], speed=2.0, temper="hunter", group="night", biomes=ALL_E, sight=20, pack=[1,2], skill=0.35, attacks=[]), **k})
BONE=[drop("old_bone",1,2,0.8)]
bones("skeleton","Skeleton Archer",E,0,10,17,["bone_skull","bone_strap","bone_quiver"],arms=["bow"],run=3.0,health=14,power=0.6,weight=0.6,fades=True,drops=BONE+[drop("arrow",1,4,0.7),drop("bow",1,None,0.02)])
bones("skeleton_brawler","Skeleton Brawler",E,0,5,17,["bone_skull","bone_body",""],arms=[""],pose=dict(hunch=0.38),run=4.3,health=10,power=2.2,skill=0.8,weight=0.7,fades=True,pack=[2,3],drops=BONE)
bones("skeleton_sword","Skeleton Swordsman",E,0,15,17,["bone_helm","bone_plate",""],arms=["iron_sword","stone_sword","iron_axe","iron_spear"],run=3.5,health=16,power=0.65,skill=0.45,weight=0.5,fades=True,drops=BONE+[drop("iron_ingot",1,None,0.25),drop("iron_sword",1,None,0.02)])
bones("skeleton_shield","Skeleton Shieldbearer",E,0,11,17,["bone_helm","bone_plate",""],arms=["iron_sword","iron_axe","iron_dagger"],offs=["wood_shield","iron_shield"],steady=True,run=2.7,health=20,power=0.65,skill=0.3,weight=0.4,fades=True,drops=BONE+[drop("iron_ingot",1,None,0.3),drop("wood_shield",1,None,0.03)])
# --- Oruna
OD=['rust_desert','glass_desert','redstone_mountains','copper_highlands','mesa_lands','hex_barrens','sulfur_basin','ember_fields','salt_shore']
OF=['amber_plains','goldleaf_forest','violet_highlands','domelands','bloom_thicket','crimson_grove','pale_forest','mushroom_forest','glassleaf_wood','lantern_meadow','blue_moss','blackwood','petrified_forest','sky_isles']
OW=['glow_marsh','purple_swamp','bloom_thicket','mushroom_forest']
OX=['crystal_fields','obsidian_highlands','hex_barrens','domelands','pale_cap','copper_highlands']
ALL_O=list(dict.fromkeys(OD+OF+OW+OX))
c("thorn_stalker","Thorn Stalker",O,like="panther",variant_of="jaguar",colors=["#5b3a86","#3f8f86","#7a56a8","#241838"],glare="#6dffb0",size=[0.95,1.1,2.0],speed=3.0,run=5.0,health=18,temper="hunter",group="night",biomes=OF,sight=18,weight=1.0,attacks=[at("lunge",hit=4),at("bite",hit=3)])
c("shardback","Shardback",O,like="golem",variant_of="golem",colors=["#7d7494","#5a5270","#5ff0ff","#5a5270"],glare="#a8fbff",size=[1.8,2.4,2.6],speed=1.7,run=3.4,health=50,temper="proud",group="day",biomes=OX+['amber_plains','violet_highlands'],space=8,patience=2.6,sight=18,weight=1.0,attacks=[at("charge",hit=6),at("slam",hit=5)])
c("marsh_lurker","Marsh Lurker",O,body="croc",habitat="shore",colors=["#3f6f74","#a9d6b8","#ff7ae0","#e8f2d8"],size=[1.1,1.1,3.6],speed=1.6,run=3.6,health=26,temper="hunter",group="day",biomes=OW+['salt_shore'],sight=9,weight=1.0,attacks=[at("lunge",hit=5,range=[1.5,4.5],high=0.5,wind=0.75),at("bite",hit=4)])
c("rift_scorpion","Rift Scorpion",O,body="scorpion",colors=["#8c3f4a","#4a2a44","#46f0d0","#2c1c30"],size=[1.7,1.25,1.7],speed=2.4,run=3.9,health=16,temper="hunter",group="night",biomes=OD,sight=14,weight=1.2,attacks=[at("bite",hit=3,range=[0.0,1.4],effect=["slow",3.0]),at("bite",hit=2)])
c("screecher","Screecher",O,body="bat",habitat="air",colors=["#4a4a8c","#8a6ac0","#ffb03c","#f4ead8"],size=[1.9,0.9,1.1],speed=3.4,run=5.0,health=8,temper="hunter",group="night",biomes=OF+OX,sight=20,ring=5,weight=0.8,pack=[1,2],attacks=[at("lunge",hit=3,range=[2.0,9.0],high=0.0,fast=11.0,wind=0.7)])
c("hollow_shade","Hollow Shade",O,body="shade",colors=["#38607c","#284860","#4cf4ff","#5a90a2"],size=[0.9,2.2,0.9],speed=2.2,run=3.7,health=20,temper="hunter",group="night",biomes=ALL_O,fades=True,sight=18,weight=0.9,attacks=[at("bite",hit=3,range=[0.0,1.6],around=1.1),at("sweep",hit=3,range=[0.0,1.4],around=2.0,wind=0.8)])
c("glimmer_crawler","Glimmer Crawler",O,body="bug",colors=["#2f6a78","#6f4a90","#8dff6a","#e8e0b8"],size=[1.4,0.9,1.4],speed=2.6,run=4.2,health=13,temper="hunter",group="cave",biomes=["*"],climb=2,sight=14,weight=1.0,attacks=[at("lunge",hit=3,range=[2.0,5.0],high=0.9),at("bite",hit=2)])
dead("bloomwalker","Bloomwalker",O,[person(1,body=1,outfit=13,c1=13,c2=3,c3=19,hair=1,hair_c=8,head=0,head_c=12)|{"dead":2},person(1,1,body=0,outfit=17,c1=12,c2=14,c3=19,hair=16,hair_c=10,head=0,head_c=11)|{"dead":2}],
  ["dead_bloom","dead_moss",""],dict(hunch=0.2,reach=1.2,limp=0.12,tilt=0.2),biomes=ALL_O,run=2.9,health=22,power=2.2,touch=["poison",3.0],weight=1.4,fades=True,drops=TORN+[drop("red_mushroom",1,2,0.5)])
bones("prism_skeleton","Prism Archer",O,1,13,17,["bone_crystal","bone_strap","bone_quiver"],arms=["bow"],biomes=ALL_O,run=3.1,health=15,power=0.6,weight=0.6,fades=True,drops=BONE+[drop("arrow",1,4,0.6),drop("crystal_shard",1,None,0.3)])
bones("prism_duelist","Prism Duelist",O,1,13,17,["bone_crystal","bone_plate",""],arms=["titanium_dagger","iron_sword","iron_spear"],offs=["","iron_shield"],biomes=ALL_O,run=3.7,health=17,power=0.65,skill=0.5,weight=0.6,fades=True,drops=BONE+[drop("crystal_shard",1,2,0.4)])
# --- moons
dead("hollow_suit","Hollow Suit",L,[person(body=0,outfit=0,hair=0,head=0)|{"dead":4},person(body=3,height=7,outfit=0,hair=0,head=0)|{"dead":4}],
  ["dead_visor","space_suit","oxygen_tank"],dict(hunch=0.12,reach=1.0,limp=0.15,tilt=0.1),biomes=["*"],run=2.8,health=24,power=2.4,pack=[1,3],weight=1.2,drops=[drop("wiring",1,None,0.5),drop("oxygen_tank",1,None,0.04)])
bones("char_skeleton","Charred Archer",A,3,11,8,["bone_char","bone_strap","bone_quiver"],arms=["bow"],ammo="fire_arrow",biomes=["*"],run=3.1,health=16,power=0.6,weight=0.6,drops=BONE+[drop("fire_arrow",1,3,0.5)])
bones("char_brawler","Charred Brawler",A,3,11,8,["bone_char","bone_body",""],arms=["","iron_axe"],pose=dict(hunch=0.3),biomes=["*"],run=4.2,health=15,power=1.4,skill=0.7,weight=0.6,drops=BONE+[drop("emberstone",1,None,0.3)])
dead("frozen_walker","Frozen Walker",M,[person(4,body=0,outfit=2,c1=15,c2=3,c3=17,hair=1,hair_c=6,head=0)|{"dead":3},person(1,body=1,outfit=7,c1=16,c2=2,c3=0,hair=0,head=0)|{"dead":3}],
  ["dead_frost","dead_ice",""],dict(hunch=0.14,reach=1.1,limp=0.18,tilt=-0.15),biomes=["*"],run=2.7,health=24,power=2.2,touch=["slow",2.0],pack=[1,3],weight=1.2,drops=TORN+[drop("frostglass",1,None,0.3)])
c("dust_crawler","Dust Crawler",L,body="bug",colors=["#a9a8b4","#77768a","#5cc8ff","#4a4a58"],size=[1.5,0.95,1.5],speed=2.4,run=4.0,health=14,temper="hunter",group="night",biomes=["*"],climb=2,sight=14,weight=1.0,pack=[1,2],attacks=[at("lunge",hit=3,range=[2.0,5.0],high=1.6),at("bite",hit=2)])
c("pale_caster","Pale Caster",L,body="caster",colors=["#b4b8cc","#7c809c","#7fe8ff","#f2f4ff"],size=[0.9,2.4,0.9],speed=2.0,run=3.0,health=18,temper="hunter",group="night",biomes=["*"],sight=20,ring=8,weight=0.5,attacks=[at("spit",hit=3,shot="gloom_orb"),at("bite",hit=2,range=[0.0,1.4])])
c("ash_crawler","Ash Crawler",A,body="bug",colors=["#6a4c4c","#8f5a48","#ffb03c","#f0d8b8"],size=[1.4,0.9,1.4],speed=2.6,run=4.2,health=14,temper="hunter",group="cave",biomes=["*"],climb=2,sight=14,weight=1.0,attacks=[at("lunge",hit=3,range=[2.0,5.0],high=0.9),at("bite",hit=2)])
c("moon_golem","Moon Golem",L,like="golem",variant_of="golem",colors=["#c3c2cc","#8f8e9e","#7fe0ff","#8f8e9e"],glare="#c8f6ff",size=[1.8,2.4,2.6],speed=1.5,run=3.0,health=55,temper="proud",group="day",biomes=["*"],space=8,patience=2.6,sight=18,weight=1.0,attacks=[at("slam",hit=6),at("charge",hit=5,range=[5.0,12.0],fast=7.5)])
c("cinder_hound","Cinder Hound",A,like="hound",variant_of="wolf",colors=["#5c4a52","#43343c","#ff7a22","#f6e6d2"],glare="#ffb03c",size=[0.75,1.15,1.6],speed=3.0,run=4.8,health=12,temper="hunter",group="night",biomes=["*"],sight=18,weight=1.0,pack=[2,3],attacks=[at("lunge",hit=3),at("bite",hit=2,effect=["burn",2.0])])
c("magma_golem","Magma Golem",A,like="golem",variant_of="golem",colors=["#66504f","#4a3a3c","#ff6a1c","#4a3a3c"],glare="#ffd06a",size=[1.8,2.4,2.6],speed=1.5,run=3.0,health=60,temper="proud",group="day",biomes=["*"],space=8,patience=2.6,sight=18,weight=1.0,attacks=[at("slam",hit=6,effect=["burn",2.0]),at("bite",hit=4)])
c("frost_stalker","Frost Stalker",M,like="panther",variant_of="jaguar",colors=["#e4eef8","#9cc8ec","#ffffff","#5a7898"],glare="#38b8ff",size=[0.95,1.15,2.0],speed=3.0,run=4.9,health=16,temper="hunter",group="night",biomes=["*"],sight=18,weight=1.0,attacks=[at("lunge",hit=4,effect=["slow",2.0]),at("bite",hit=3)])
c("rime_crawler","Rime Crawler",M,body="bug",colors=["#8fb8d8","#5a7ea8","#b8f4ff","#f4faff"],size=[1.4,0.9,1.4],speed=2.4,run=4.0,health=14,temper="hunter",group="cave",biomes=["*"],climb=2,sight=14,weight=1.0,attacks=[at("lunge",hit=3,range=[2.0,5.0],high=0.9),at("bite",hit=2)])
# --- the sea of Earth
SEA=['ocean','deep_ocean','coral_reef','kelp_forest','sea_shelf','frozen_sea']
c("needlefin","Needlefin",E,body="fish",habitat="water",glare="#ffe04a",colors=["#5a6a8c","#c8483c","#d8dce8"],size=[0.35,0.45,1.2],speed=3.0,run=4.6,health=5,temper="hunter",group="sea",biomes=SEA,sight=12,pack=[2,4],weight=1.0,attacks=[at("bite",hit=1.5,rest=1.8,push=1.0)])
c("great_shark","Great Shark",E,body="shark",habitat="water",glare="#ffb03c",colors=["#5f7590","#eef0f4","#465a74"],size=[1.3,1.5,4.4],speed=3.0,run=4.8,health=35,temper="hunter",group="sea",biomes=['ocean','deep_ocean','sea_shelf'],sight=18,weight=0.6,turn=2.4,attacks=[at("lunge",hit=5,range=[2.0,9.0],wind=0.8,fast=11.0),at("bite",hit=4)])
c("reef_octopus","Reef Octopus",E,body="kraken",habitat="water",colors=["#c8553c","#f2b48c","#ffd23c","#3c2a2a"],size=[1.6,1.6,1.6],speed=1.6,run=3.0,health=18,temper="proud",group="sea",biomes=['coral_reef','kelp_forest'],space=6,sight=10,weight=0.7,attacks=[at("sweep",hit=2,around=1.6,push=-4.0,range=[0.0,1.4])])
c("kraken","Kraken",E,body="kraken",habitat="water",colors=["#8c3048","#e8a088","#ffc23c","#2c1c24"],size=[9.0,10.0,9.0],speed=1.6,run=3.4,health=220,temper="hunter",group="deep",huge=True,biomes=['deep_ocean','kelp_forest'],sight=34,weight=0.7,turn=1.0,attacks=[at("sweep",hit=6,range=[0.0,4.0],around=4.0,wind=1.2,rest=2.6),at("sweep",hit=3,range=[2.0,7.0],around=8.5,wind=1.3,rest=2.6,push=-10.0)])
c("leviathan","Leviathan",E,body="leviathan",habitat="water",colors=["#26406e","#8fb0d0","#ff8a2c","#ffe2b0"],size=[5.6,5.6,24.0],speed=2.6,run=5.0,health=260,temper="hunter",group="deep",huge=True,biomes=['ocean','deep_ocean','frozen_sea'],sight=40,weight=1.0,turn=0.8,attacks=[at("charge",hit=7,range=[4.0,26.0],wind=1.4,fast=11.0,long=2.4,rest=3.0,around=1.2),at("bite",hit=6,range=[0.0,3.0],wind=0.9,rest=2.4,around=1.4)])
# --- the sea of Oruna
OS=['shallow_sea','teal_deep','glow_reef','salt_shore']
c("emberfin","Emberfin",O,body="fish",habitat="water",variant_of="lantern_salmon",glare="#ffe04a",colors=["#7a2f4a","#ff9a3c","#f2c8b0"],size=[0.4,0.5,1.1],speed=3.0,run=4.6,health=5,temper="hunter",group="sea",biomes=OS,sight=12,pack=[2,4],weight=1.0,attacks=[at("bite",hit=1.5,rest=1.8,push=1.0)])
c("stinger_jelly","Stinger Jelly",O,body="jelly",habitat="water",colors=["#ff5a8c","#ffd24a","#ff9ac0"],size=[1.6,2.2,1.6],speed=0.8,run=1.6,health=10,temper="hunter",group="sea",biomes=OS,sight=9,pack=[1,3],weight=0.8,attacks=[at("touch",hit=2,range=[0.0,0.6],around=0.7,effect=["poison",3.0])])
c("volt_eel","Volt Eel",O,body="serpent",habitat="water",colors=["#3a5a9c","#c8e86a","#e8ff5a","#f4f6d8"],size=[0.7,0.8,5.4],speed=3.0,run=4.8,health=22,temper="hunter",group="sea",biomes=['teal_deep','glow_reef'],sight=14,weight=0.6,turn=3.0,attacks=[at("sweep",hit=3,range=[0.0,1.5],around=1.6,wind=0.9,effect=["stun",0.6]),at("bite",hit=3)])
c("abyss_serpent","Abyss Serpent",O,body="serpent",habitat="water",colors=["#3a2a6a","#58c8b8","#ff5ad0","#f4e8ff"],size=[2.6,3.4,28.0],speed=3.0,run=5.2,health=240,temper="hunter",group="deep",huge=True,biomes=['teal_deep','glow_reef','shallow_sea'],sight=40,weight=1.0,turn=1.1,attacks=[at("lunge",hit=6,range=[4.0,16.0],wind=1.2,fast=13.0,rest=2.6),at("bite",hit=6,range=[0.0,3.0],wind=0.9,rest=2.2)])
c("tide_crab","Giant Tide Crab",O,body="crab",habitat="land",variant_of="glass_crab",colors=["#c8483c","#ffd9a0","#7a2f3c"],size=[3.4,2.4,2.8],speed=1.6,run=3.2,health=70,temper="proud",group="day",biomes=['salt_shore'],space=8,patience=2.6,sight=16,weight=1.0,attacks=[at("slam",hit=6),at("bite",hit=4,around=1.4)])

# --- what they leave behind: few things, each worth selling and each a second way to something that is needed anyway
ARROWS = any('"id": "arrow"' in t or '"id":"arrow"' in t for t in (open(f).read() for f in glob.glob(f"{OUT}/items*.json"))) # they come with the bows of the combat part
I = [dict(id=i, name=n, color=c, icon="gem", stack=99, info=t) for i, n, c, t in (
    ("fang", "Fang", "#f0e4c8", "From beasts with a bite. Good tips for arrows." if ARROWS else "From beasts with a bite. Traders buy it."),
    ("shell_plate", "Shell Plate", "#a8683c", "From crawlers, scorpions and crabs. Makes seals without rubber."),
    ("dark_shard", "Dark Shard", "#8a4dd8", "Left by creatures of the night. Burns well in fuel cells."),
    ("golem_core", "Golem Core", "#4fd8e8", "The heart of a golem. Makes circuits without gold."),
    ("old_bone", "Old Bone", "#e6dfcc", "From skeletons. Grinds down to white dye."),
    ("pearl", "Pearl", "#f2e6f4", "From the deep. Traders pay well for it."),
    ("great_scale", "Great Scale", "#3f6cae", "From the giants of the sea. Strong enough for a heat shield."))]
# --- what animals leave: each its own meat, and at most one or two things more. Every dish and shop that wants "#meats" or "#fishes" takes any of them.
def food(i, n, c, f, g, t): I.append(dict(id=i, name=n, color=c, icon="food", stack=99, food=f, groups=[g], info=t))
for q in (("beef", "Beef", "#c8453f", 2, "From cattle and bison. A furnace makes a steak of it."), ("pork", "Pork", "#ee9a90", 2, "From pigs and boars. A furnace roasts it."), ("mutton", "Mutton", "#c25a5a", 2, "From sheep and goats. A furnace roasts it."),
    ("poultry", "Poultry", "#f2c4a8", 2, "From hens and ducks. A furnace roasts it."), ("venison", "Venison", "#9c3038", 2, "From deer and reindeer. A furnace roasts it."),
    ("frost_meat", "Frost Meat", "#7f9fd0", 3, "From animals of the ice. Keeps for ages. Cook it in a furnace."), ("tail_meat", "Tail Meat", "#e8b8a0", 2, "From the tail of something with too many teeth. Cook it in a furnace.")): food(*q[:4], "meats", q[4])
for q in (("salmon_fillet", "Salmon Fillet", "#ff8f66", 2, "From salmon. A furnace grills it."), ("tuna_steak", "Tuna Steak", "#d8506a", 3, "From tuna. A furnace sears it."), ("crab_meat", "Crab Meat", "#f0704a", 2, "From crabs. Cook it in a furnace."), ("tentacle", "Tentacle", "#c86a8a", 2, "From squid and worse. Cook it in a furnace.")): food(*q[:4], "fishes", q[4])
for q in (("steak", "Steak", "#8a4028", 9, "Beef, done right."), ("roast_pork", "Roast Pork", "#c8824a", 8, "Crisp on the outside."), ("roast_mutton", "Roast Mutton", "#94502c", 8, "Best shared."), ("roast_poultry", "Roast Poultry", "#d8944a", 7, "One leg for you, one for a friend."), ("roast_venison", "Roast Venison", "#6e3024", 9, "A dinner from the forest.")): food(*q[:4], "cooked_meats", q[4])
for q in (("grilled_salmon", "Grilled Salmon", "#e08a50", 7, "Pink inside."), ("seared_tuna", "Seared Tuna", "#b0606a", 8, "Seared on both sides.")): food(*q[:4], "cooked_fishes", q[4])
I += [dict(id=i, name=n, color=c, icon="gem", stack=99, info=t, **({"groups": ["horns"]} if i in ("antler", "tusk", "horn") else {})) for i, n, c, t in (
    ("pelt", "Pelt", "#b9763c", "Warm fur. Three make a bed, tailors like it."), ("frost_pelt", "Frost Pelt", "#e8f2fa", "Thick fur from the ice. Lines a space suit."),
    ("antler", "Antler", "#c9a878", "From deer. A good grip for a dagger."), ("tusk", "Tusk", "#f2e8d0", "From boars. Makes points for arrows and the grip of a dagger."), ("horn", "Horn", "#8a7058", "From goats and bison. Makes points for arrows and the grip of a dagger."),
    ("feather", "Feather", "#f4f1ea", "Makes arrows fly straight, and beds soft."), ("fish_scale", "Fish Scale", "#6fd0d8", "Shines. A lot of them are as strong as one great scale."), ("jelly", "Jelly", "#9ae8f0", "Cool and wobbly. Makes coolant without frostglass."))]
# --- raiders: hostile aliens on every world (how many and how hard: Creatures.DANGER). Bodies like players, see person_beast.gd
RAID=dict(kin="raider",power=0.75,planets=[E,O,L,A,M,"aeris"],body="person",size=[0.8,1.85,0.8],speed=2.4,temper="hunter",group="raid",biomes=["*"],sight=26)
def raider_looks(c1, c2): return [dict(species=s_, body=b_, height=h_, gender=0, c1=c1_, c2=c2_, c3=10, outfit=0, hair=0, back=0, neck=0, head=0) for s_, b_, h_, c1_, c2_ in ((1,1,8,c1[0],c2[0]),(4,1,9,c1[1],c2[1]),(5,3,6,c1[0],c2[1]))]
c("raider_scout","Raider Scout",E,**RAID,color="#4a4452",look=raider_looks((2,3),(4,4)),wear=["raider_mask","raider_plate",""],run=4.7,health=18,weight=1.0,arms=["iron_sword","iron_dagger","iron_spear","iron_axe","titanium_dagger"],bag=["throwing_knife","smoke_bomb"],skill=0.5,attacks=[],
  drops=[drop("circuit",1,None,0.25),drop("dark_shard",1,None,0.3),drop("throwing_knife",1,3,0.3),drop("iron_dagger",1,None,0.04)])
c("raider_gunner","Raider Gunner",E,**RAID,color="#4a4452",look=raider_looks((11,11),(4,2)),wear=["raider_mask","raider_plate",""],run=4.0,health=18,weight=1.0,arms=["blaster","blaster","long_blaster","bow","war_bow"],close="iron_dagger",bag=["grenade"],skill=0.4,attacks=[],
  drops=[drop("energy_cell",4,10,0.6),drop("circuit",1,None,0.3),drop("grenade",1,None,0.15),drop("blaster",1,None,0.03)])
c("raider_guard","Raider Guard",E,**dict(RAID,size=[1.0,1.95,1.0]),color="#3d3945",look=[dict(l,species=3,body=3,height=10) for l in raider_looks((3,3),(4,11))],wear=["raider_mask","raider_bulk",""],run=3.4,health=34,weight=0.6,arms=["iron_sword","iron_axe","iron_spear","iron_warhammer","heavy_blaster"],offs=["iron_shield"],steady=True,bag=["pulse_grenade"],skill=0.35,attacks=[],
  drops=[drop("circuit",1,2,0.5),drop("titanium_ingot",1,None,0.3),drop("power_cell",1,4,0.3),drop("iron_shield",1,None,0.04)])

def r(id, out, n, *inp): return dict(id=id, station="crafting_table", time=0, out=dict(item=out, count=n), **{"in": [dict(item=a, count=c_) for a, c_ in inp]})
X = [r("white_dye_from_bone", "white_dye", 2, ("old_bone", 1)), r("arrow_from_fang", "arrow", 6, ("fang", 1), ("stick", 1)), r("seal_from_shell", "seal", 1, ("shell_plate", 2)), r("fuel_cell_from_shard", "fuel_cell", 1, ("dark_shard", 2), ("copper_ingot", 1)),
     r("circuit_from_core", "circuit", 2, ("golem_core", 1), ("wiring", 1), ("glass", 1)), r("heat_shield_from_scale", "heat_shield", 1, ("great_scale", 2))]
X += [dict(r(o, o, 1, (i, 1)), station="furnace", time=5) for i, o in (("beef", "steak"), ("pork", "roast_pork"), ("mutton", "roast_mutton"), ("poultry", "roast_poultry"), ("venison", "roast_venison"), ("salmon_fillet", "grilled_salmon"), ("tuna_steak", "seared_tuna"))]
X += [dict(r(o + "_from_" + i, o, 1, (i, 1)), station="furnace", time=5) for i, o in (("frost_meat", "cooked_meat"), ("tail_meat", "cooked_meat"), ("crab_meat", "cooked_fish"), ("tentacle", "cooked_fish"))]
X += [r("bed_from_pelts", "bed", 1, ("#planks", 3), ("pelt", 3)), r("bed_from_feathers", "bed", 1, ("#planks", 3), ("feather", 6)), r("space_suit_from_frost_pelt", "space_suit", 1, ("frost_pelt", 4), ("wiring", 1), ("iron_ingot", 2)), r("arrow_from_horn", "arrow", 8, ("#horns", 1), ("stick", 2)), r("arrow_from_feather", "arrow", 10, ("feather", 1), ("stick", 2), ("#cobble", 1)),
      r("dagger_from_horn", "iron_dagger", 1, ("iron_ingot", 1), ("#horns", 1)), r("great_scale_from_scales", "great_scale", 1, ("fish_scale", 24)), r("coolant_from_jelly", "coolant", 1, ("jelly", 4), ("glass", 1))]
HIDE = drop("leather", 1, None, .6)
TAIL, PELT, FROST = drop("tail_meat", 1, 2), drop("pelt"), drop("frost_pelt")
FANG, FANGS = drop("fang", 1, None, .5), drop("fang", 1, 2)
SHELL, SHARD, CORE = drop("shell_plate", 1, 2, .8), drop("dark_shard", 1, 2, .8), drop("golem_core")
LEAVES = dict(night_panther=[FANG, PELT], horned_brute=[drop("beef", 2, 4), drop("leather", 1, 2), drop("horn", 1, 2)], crocodile=[TAIL, drop("leather", 1, 2), FANG], dune_scorpion=[SHELL], cave_crawler=[SHELL], shade=[SHARD], gloom_caster=[SHARD], dusk_golem=[drop("dark_shard", 2, 4), CORE],
    thorn_stalker=[FANG, PELT], shardback=[drop("crystal_shard", 1, 3), CORE], marsh_lurker=[TAIL, drop("leather", 1, 2), FANG], rift_scorpion=[SHELL], screecher=[FANG], hollow_shade=[SHARD], glimmer_crawler=[SHELL],
    dust_crawler=[SHELL], pale_caster=[SHARD], ash_crawler=[SHELL], moon_golem=[CORE], cinder_hound=[FANG, drop("emberstone", 1, None, .5)], magma_golem=[CORE, drop("emberstone", 1, 3)], frost_stalker=[FANG, FROST, drop("frost_meat", 1, 2)], rime_crawler=[SHELL],
    needlefin=[drop("raw_fish"), drop("fish_scale", 1, None, .5)], great_shark=[drop("raw_fish", 2, 3), FANGS], reef_octopus=[drop("tentacle", 1, 2), drop("pearl", 1, None, .25)], emberfin=[drop("raw_fish"), drop("fish_scale", 1, None, .5)], stinger_jelly=[drop("jelly", 1, 2), drop("pearl", 1, None, .15)], volt_eel=[drop("raw_fish", 1, 2), drop("pearl", 1, None, .25)],
    tide_crab=[drop("crab_meat", 2, 4), drop("shell_plate", 2, 4), drop("pearl", 1, None, .5)], kraken=[drop("tentacle", 4, 6), drop("great_scale", 1, 2), drop("pearl", 2, 4)], leviathan=[drop("great_scale", 2, 3), FANGS, drop("pearl", 1, 2)], abyss_serpent=[drop("great_scale", 2, 3), FANGS, drop("pearl", 1, 2)])
for x in R:
    if x["id"] in LEAVES: x["drops"] = LEAVES.pop(x["id"])
assert not LEAVES, LEAVES
if not ARROWS: X = [x for x in X if x["out"]["item"] != "arrow"]
for f, l in (("animals", R), ("items", I), ("recipes", X)):
    open(f"{OUT}/{f}.creatures.json", "w").write('{"%s": [\n' % f + ",\n".join("\t" + json.dumps(x) for x in l) + "\n]}\n")
VALUE = dict(fang=5, old_bone=3, shell_plate=6, dark_shard=8, golem_core=32, pearl=28, great_scale=64, beef=5, pork=4, mutton=4.5, poultry=4, venison=6, frost_meat=6, tail_meat=6,
    salmon_fillet=4.5, tuna_steak=6, crab_meat=5, tentacle=6, pelt=7, frost_pelt=10, antler=8, tusk=7, horn=7, feather=1.5, fish_scale=2.6, jelly=4)
ALSO = dict(cook=["#meats", "#fishes"], tavern=["#cooked_meats", "#cooked_fishes"], fisher=["#fishes", "fish_scale"], tailor=["pelt", "frost_pelt", "feather"], grocer=["feather", "#horns"], outfitter=["frost_pelt", "jelly"]) # what shops of trade.json buy as well
json.dump({"values": VALUE, "also": {k: {"buys": v} for k, v in ALSO.items()}}, open(f"{OUT}/trade.creatures.json", "w"), indent="\t")
print(len(R), "creatures", len(I), "items", len(X), "recipes")
