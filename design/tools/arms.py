#!/usr/bin/env python3
"""Weapons, shields, bows, blasters, ammunition and things to throw, and how to make them.
Usage: arms.py     writes game/project/data/{items,recipes}.combat.json. The shapes are in client/arm_art.gd,
what shots and effects do is in game/project/data/combat.json, the rules in scripts/arms.gd.

Fields the game reads (scripts/arms.gd):
  arm           how it is held and used: fist sword axe dagger spear hammer bow blaster rifle cannon throw bomb
  reach         blocks from the eyes to what is hit
  breaks        how hard a blow is on somebody's guard, 1 is normal
  ammo          [items] it can fire, the first one is the usual
  shot          what flies, a name in combat.json; an ammunition item can bring its own
  clip, rounds  shots in a full weapon, shots one piece of ammunition gives
  reload, draw  seconds
  spread, aimed degrees a shot may be off, from the hip and aimed
  zoom          how much closer things look while aiming
  block, holds  shield: share of a blow it stops, and how much it can take"""
import json, os
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game/project/data")
I, R = [], []
def it(id, name, color, arm, info, stack=1, **k): I.append(dict(id=id, name=name, color=color, icon="generic", arm=arm, info=info, stack=stack, type=k.pop("type", "Weapon"), **k))
def st(icon, text): return {"icon": icon, "text": text}
def r(out, n, *inp, id=None): R.append(dict(id=id or out, station="crafting_table", out={"item": out, "count": n}, time=0, **{"in": [{"item": a, "count": c} for a, c in inp]}))

# ------------------------------------------------------------------ hand weapons
METAL = [("iron", "Iron", "#d9dbe0", "iron_ingot", 0, 260), ("titanium", "Titanium", "#b9c9d4", "titanium_ingot", 1, 1200), ("tungsten", "Tungsten", "#7f8d84", "tungsten_ingot", 2, 2400)]
for m, n, c, ingot, up, lasts in METAL:
    it(f"{m}_dagger", f"{n} Dagger", c, "dagger", "Very quick and very short. Hits from behind hurt far more.", damage=3.5 + up * .6, attack_speed=2.8, reach=2.9, breaks=.6, durability=lasts, weapon=True, stats=[st("star", "75% more damage from behind")])
    it(f"{m}_spear", f"{n} Spear", c, "spear", "Keeps enemies at a distance. Run and strike for a long thrust.", damage=5 + up * .8, attack_speed=1.3, reach=4.8, breaks=1.0, durability=lasts, weapon=True, stats=[st("star", "Longest reach")])
    it(f"{m}_warhammer", f"{n} Warhammer", c, "hammer", "Slow and heavy. Throws people back and breaks shields.", damage=9 + up * 1.3, attack_speed=.75, reach=3.8, breaks=2.6, durability=lasts, weapon=True, stats=[st("star", "Breaks through a guard")])
    r(f"{m}_dagger", 1, (ingot, 1), ("stick", 1)); r(f"{m}_spear", 1, (ingot, 2), ("stick", 3)); r(f"{m}_warhammer", 1, (ingot, 6), ("stick", 2))
for m in ("wood", "stone", "iron", "titanium", "tungsten"):
    I.append(dict(id=f"{m}_sword", arm="sword", reach=3.7)); I.append(dict(id=f"{m}_axe", arm="axe", reach=3.6, breaks=1.8, stats=[st("star", "Hard on shields")]))

# ------------------------------------------------------------------ shields, worn on the left arm
for id, name, c, block, holds, lasts, weight in (("wood_shield", "Wooden Shield", "#b58d57", .85, 14, 120, "light"), ("iron_shield", "Iron Shield", "#c9cfd6", .95, 22, 420, "heavy"), ("titanium_shield", "Titanium Shield", "#b9c9d4", 1.0, 30, 1500, "light")):
    it(id, name, c, "shield", "Hold the right button to block. Raise it at the last moment to throw a blow back.", slot="off", type="Worn on the left arm", block=block, holds=holds, heavy=weight == "heavy", durability=lasts, stats=[st("armor", f"Stops {round(block * 100)}% from the front"), st("durability", "Heavy, you walk slower behind it" if weight == "heavy" else "Light to carry")])
r("wood_shield", 1, ("#planks", 6), ("stick", 2)); r("iron_shield", 1, ("iron_ingot", 5), ("#planks", 2)); r("titanium_shield", 1, ("titanium_ingot", 5), ("leather", 1))

# ------------------------------------------------------------------ bows
ARROWS = ["arrow", "fire_arrow", "shock_arrow", "blast_arrow"]
it("bow", "Bow", "#8f6a3c", "bow", "Hold a mouse button to draw, let go to shoot. [key:R] changes the arrow.", damage=7, draw=.9, shot="arrow", ammo=ARROWS, durability=300, weapon=True, zoom=1.12, stats=[st("speed", "0.9 seconds to draw")])
it("war_bow", "War Bow", "#7fb7d0", "bow", "Hard to draw, but it shoots far and flat. [key:R] changes the arrow.", damage=10, draw=1.3, shot="arrow", ammo=ARROWS, durability=1100, fast=1.3, weapon=True, zoom=1.2, stats=[st("speed", "1.3 seconds to draw")])
r("bow", 1, ("stick", 4), ("#wool", 2)); r("war_bow", 1, ("bow", 1), ("titanium_ingot", 3), ("leather", 2))
def ammo(id, name, c, info, stats, **k): it(id, name, c, "ammo", info, stack=99, type="Ammunition", stats=stats, **k)
ammo("arrow", "Arrow", "#cfd3da", "Many can be picked up again where they land.", [st("damage", "For bows")], shot="arrow")
ammo("fire_arrow", "Fire Arrow", "#ff8a3a", "Sets what it hits on fire. Water puts it out.", [st("fuel", "Burns for 4 seconds")], shot="fire_arrow")
ammo("shock_arrow", "Shock Arrow", "#6fd8ff", "Stops what it hits for a moment.", [st("time", "Stuns for a moment")], shot="shock_arrow")
ammo("blast_arrow", "Blast Arrow", "#e9533c", "Bursts where it lands. Blocks stay whole.", [st("star", "Hits everything within 3 blocks")], shot="blast_arrow")
r("arrow", 6, ("stick", 2), ("#cobble", 1)); r("fire_arrow", 4, ("arrow", 4), ("#coal", 1)); r("shock_arrow", 4, ("arrow", 4), ("copper_ingot", 2)); r("blast_arrow", 4, ("arrow", 4), ("fuel_cell", 1))

# ------------------------------------------------------------------ blasters
CELLS = ["energy_cell", "ember_cell", "pulse_cell"]
it("blaster", "Blaster", "#dfe6ee", "blaster", "Quick and good at everything close by. [key:R] reloads or changes the cell.", damage=4, attack_speed=3.2, shot="bolt", ammo=CELLS, clip=12, reload=1.5, spread=2.2, aimed=.8, zoom=1.2, durability=900, weapon=True, stats=[st("box", "12 shots"), st("time", "Weaker far away")])
it("long_blaster", "Long Blaster", "#c98a4a", "rifle", "Exact over a long way, but slow. Hold the right button to look through the sight.", damage=9, attack_speed=.9, shot="beam_bolt", ammo=["focus_cell"], clip=5, reload=2.2, spread=5.0, aimed=.05, zoom=3.2, durability=700, weapon=True, stats=[st("box", "5 shots"), st("star", "Exact when aimed")])
it("heavy_blaster", "Heavy Blaster", "#ffa63d", "cannon", "A slow, heavy hit that bursts. You walk slowly with it in your hands.", damage=11, attack_speed=.6, shot="heavy_bolt", ammo=["power_cell"], clip=3, reload=2.8, spread=2.5, aimed=1.2, zoom=1.15, heavy=True, durability=500, weapon=True, stats=[st("box", "3 shots"), st("star", "Hits everything within 2 blocks")])
r("blaster", 1, ("hull_plate", 2), ("circuit", 1), ("glass", 1)); r("long_blaster", 1, ("blaster", 1), ("titanium_ingot", 3), ("quartz", 4)); r("heavy_blaster", 1, ("blaster", 1), ("titanium_ingot", 5), ("circuit", 2))
ammo("energy_cell", "Energy Cell", "#4fb8ff", "Fills a blaster.", [st("box", "12 shots")], rounds=12, shot="bolt")
ammo("ember_cell", "Ember Cell", "#ff7a2a", "For a blaster. Its shots set things on fire.", [st("box", "12 shots"), st("fuel", "Burns for 3 seconds")], rounds=12, shot="ember_bolt")
ammo("pulse_cell", "Pulse Cell", "#b78cff", "For a blaster. Its shots slow down what they hit.", [st("box", "12 shots"), st("time", "Slows for 2 seconds")], rounds=12, shot="pulse_bolt")
ammo("focus_cell", "Focus Cell", "#e0304a", "Fills a long blaster.", [st("box", "5 shots")], rounds=5, shot="beam_bolt")
ammo("power_cell", "Power Cell", "#ffc23d", "Fills a heavy blaster.", [st("box", "3 shots")], rounds=3, shot="heavy_bolt")
r("energy_cell", 3, ("copper_ingot", 1), ("#coal", 1)); r("ember_cell", 2, ("energy_cell", 2), ("#coal", 2)); r("pulse_cell", 2, ("energy_cell", 2), ("quartz", 1)); r("focus_cell", 2, ("energy_cell", 2), ("quartz", 2)); r("power_cell", 2, ("energy_cell", 2), ("fuel_cell", 1))

# ------------------------------------------------------------------ to throw
def thrown(id, name, c, info, dmg, speed, reach, breaks, back, **k): it(id, name, c, "throw", info, stack=16, damage=dmg, attack_speed=speed, reach=reach, breaks=breaks, shot=id, weapon=True, stats=[st("star", f"{back} of 10 can be picked up again")], **k)
thrown("throwing_knife", "Throwing Knife", "#dcdee9", "Light and quick. Right click throws it.", 4, 2.6, 2.8, .4, 8)
thrown("throwing_axe", "Throwing Axe", "#c3c7d6", "Slower, but it hits hard. Right click throws it.", 7, 1.1, 3.2, 1.6, 8)
thrown("throwing_spear", "Throwing Spear", "#c06f2c", "Flies the furthest. Right click throws it.", 8, 1.0, 4.2, 1.0, 9)
r("throwing_knife", 4, ("iron_ingot", 2)); r("throwing_axe", 2, ("iron_ingot", 2), ("stick", 1)); r("throwing_spear", 2, ("iron_ingot", 1), ("stick", 4))
def bomb(id, name, c, info, stats): it(id, name, c, "bomb", info, stack=16, shot=id, attack_speed=1.2, type="To throw", stats=stats)
bomb("grenade", "Grenade", "#6f7a52", "Bounces, then bursts. Blocks stay whole.", [st("damage", "12 damage in the middle"), st("star", "4.5 blocks wide around it")])
bomb("smoke_bomb", "Smoke Bomb", "#a9aab4", "A thick cloud. Nobody inside can be aimed at by creatures or turrets.", [st("time", "12 seconds")])
bomb("pulse_grenade", "Pulse Grenade", "#7a6cff", "Stops blasters, shields and turrets for a while.", [st("time", "5 seconds")])
r("grenade", 2, ("iron_ingot", 2), ("fuel_cell", 1), ("#coal", 1)); r("smoke_bomb", 2, ("iron_ingot", 1), ("#coal", 2), ("#wool", 1)); r("pulse_grenade", 2, ("copper_ingot", 2), ("circuit", 1))

for k, l in (("items", I), ("recipes", R)):
    open(f"{OUT}/{k}.combat.json", "w").write('{"%s": [\n' % k + ",\n".join(json.dumps(x, separators=(",", ":")) for x in l) + "\n]}\n")
print(len(I), "items", len(R), "recipes")
