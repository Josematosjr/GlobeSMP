"""The block library: blocks to mine on every world, building materials, their recipes, and where they lie.
Used by build_data.py. The faces are painted in library_art.py; a block that is not named there is painted by its pattern."""

# id, name, colour, hardness, where it can be polished and made into bricks
ROCKS = [
    ("andesite", "Andesite", "#85898c", 1.5, True), ("diorite", "Diorite", "#c6c4be", 1.5, True), ("rhyolite", "Rhyolite", "#b88b80", 1.5, True), ("gneiss", "Gneiss", "#968a86", 1.7, True),
    ("shale", "Shale", "#59606a", 1.2, False), ("chalk", "Chalk", "#e9e4d4", 0.9, True), ("tuff", "Tuff", "#7d7665", 1.2, False), ("quartzite", "Quartzite", "#d9c6bf", 1.8, True),
    ("serpentine", "Serpentine", "#4a7a5c", 1.6, True), ("conglomerate", "Conglomerate", "#8d7b66", 1.4, False), ("rose_marble", "Rose Marble", "#dfb3ab", 1.5, True), ("black_marble", "Black Marble", "#34323c", 1.6, True),
    ("jadestone", "Jadestone", "#5cb088", 1.8, True), ("pumice", "Pumice", "#c6bba8", 0.7, False), ("dripstone", "Dripstone", "#b08a66", 1.2, True), ("flowstone", "Flowstone", "#dbc49a", 1.2, False),
    # Oruna
    ("teal_rock", "Teal Rock", "#3b7b80", 1.6, True), ("ribbon_stone", "Ribbon Stone", "#8a5488", 1.6, True), ("whorl_stone", "Whorl Stone", "#c4879a", 1.5, True), ("bubble_rock", "Bubble Rock", "#cf9ec4", 0.8, False),
    # moons
    ("anorthosite", "Anorthosite", "#c6c8ce", 1.6, True), ("breccia", "Moon Breccia", "#87858a", 1.6, False), ("scoria", "Scoria", "#6e342a", 1.1, True), ("brimstone", "Brimstone", "#8e7630", 1.4, True), ("iron_crust", "Iron Crust", "#8a4430", 1.8, False),
    ("frost_rock", "Frost Rock", "#b2cae6", 1.5, True)]
MINERALS = [("malachite", "Malachite", "#2f9f70", 1.8), ("azurite", "Azurite", "#2f5cc8", 1.8), ("banded_iron", "Banded Iron", "#8c4a38", 2.0), ("fossil_rock", "Fossil Rock", "#c2b394", 1.3)]
# ground dug with a shovel. True: falls like sand
GROUND = [("white_sand", "White Sand", "#f1e8d6", True), ("pink_sand", "Pink Sand", "#ecc0b0", True), ("shell_sand", "Shell Sand", "#e6d6b6", True), ("violet_sand", "Violet Sand", "#a582c4", True), ("teal_sand", "Teal Sand", "#7cc0b4", True), ("char_sand", "Char Sand", "#40332f", True),
          ("river_stones", "River Stones", "#8b8f94", False), ("red_clay", "Red Clay", "#b0573c", False), ("white_clay", "White Clay", "#dcd7cd", False), ("blue_clay", "Blue Clay", "#6d86aa", False), ("peat", "Peat", "#45362a", False), ("silt", "Silt", "#93866f", False),
          ("cracked_mud", "Cracked Mud", "#a08360", False), ("permafrost", "Permafrost", "#737a86", False), ("leaf_litter", "Leaf Litter", "#a26c34", False), ("pine_litter", "Pine Litter", "#6d5433", False), ("golden_moss", "Golden Moss", "#b9a236", False), ("red_moss", "Red Moss", "#a94c3c", False),
          ("star_moss", "Star Moss", "#4558a8", False), ("spore_soil", "Spore Soil", "#744c80", False), ("titan_dust", "Blue Moon Dust", "#66718a", True), ("sparkle_snow", "Sparkling Snow", "#f2f8fe", False)]
TURFS = [("lush_grass", "Lush Grass", "#4c8a34", "dirt", "#7a5638"), ("bloom_grass", "Blooming Grass", "#74a048", "dirt", "#7a5638"), ("rose_turf", "Rose Turf", "#c4607a", "oruna_soil", "#9c5a34"), ("glow_turf", "Glow Turf", "#35a58c", "oruna_soil", "#9c5a34")]
CAVE = [("lichen_rock", "Lichen Rock", "#878c78", "stone", 1.5, 0), ("glow_moss_block", "Glowing Moss", "#35b482", "noise", .4, 6), ("glowworm_rock", "Glowworm Rock", "#4c5058", "stone", 1.5, 5), ("root_block", "Tangled Roots", "#745538", "noise", .8, 0), ("bone_block", "Bone Block", "#e2d9c0", "log", 1.2, 0),
        ("red_mushroom_block", "Red Mushroom Cap", "#c8382f", "noise", .5, 0), ("brown_mushroom_block", "Brown Mushroom Cap", "#a07850", "noise", .5, 0), ("mushroom_stem", "Mushroom Stem", "#e4dac6", "log", .6, 0), ("lumen_rock", "Lumen Rock", "#a87a48", "stone", 1.5, 11), ("geode_shell", "Geode Shell", "#5c5866", "stone", 1.6, 0)]
CRYSTALS = [("rose_quartz", "Rose Quartz", "#f59ab4", 6), ("citrine", "Citrine", "#ffcf48", 6), ("peridot", "Peridot", "#96dc4a", 6), ("smoky_crystal", "Smoky Crystal", "#8c7a78", 3), ("rock_salt", "Rock Salt", "#f2b6a2", 2), ("amber_block", "Amber", "#f29c2c", 4), ("ember_glass", "Ember Glass", "#ff7638", 8), ("moon_glass", "Moon Glass", "#e08a42", 3)]
SEA = [("brain_coral", "Brain Coral", "#e47898", 0), ("fire_coral", "Fire Coral", "#fb5a2c", 0), ("turquoise_coral", "Turquoise Coral", "#2cc4b4", 0), ("lime_coral", "Lime Coral", "#a4d43c", 0), ("white_coral", "White Coral", "#efe9de", 0), ("lumen_coral", "Lumen Coral", "#ffdc58", 8), ("veil_coral", "Veil Coral", "#da58d0", 5)]
SEAROCK = [("tide_stone", "Tide Stone", "#4d8c86", "stone", 1.5), ("barnacle_rock", "Barnacle Rock", "#7c827e", "stone", 1.5), ("sea_moss_rock", "Sea Moss Rock", "#4b7250", "stone", 1.4), ("shell_block", "Shell Block", "#f0d6c8", "noise", 1.0), ("vent_rock", "Vent Rock", "#4c3b3a", "stone", 1.6), ("kelp_mat", "Kelp Mat", "#50692c", "noise", .5)]
ICE = [("striped_ice", "Striped Ice", "#8dc2ea"), ("teal_ice", "Teal Ice", "#6cd4c8"), ("violet_ice", "Violet Ice", "#aca4ee"), ("amber_ice", "Amber Ice", "#eec474")]

DYES = [("white", "White", "#f2f0ea"), ("light_grey", "Light Grey", "#a9aaa8"), ("grey", "Grey", "#5a5d64"), ("brown", "Brown", "#7a5030"), ("cyan", "Cyan", "#2a9aa8"), ("light_blue", "Light Blue", "#66b0e8"), ("lime", "Lime", "#8cc83a"), ("magenta", "Magenta", "#c84ab0")]
CONCRETE = dict(white="#dcdad2", light_grey="#a6a6a2", grey="#5e6167", black="#26262c", brown="#6e4a30", red="#a63a30", orange="#dc7a2c", yellow="#e8b934", lime="#7fb63c", green="#4c7a3c", cyan="#2b8590", light_blue="#5d9fd0", blue="#33539f", purple="#74439f", magenta="#b0479a", pink="#de8fae")
METALS = [("tin", "Tin", "#bccfd8", 2.5), ("silver", "Silver", "#e6ebf1", 3), ("bronze", "Bronze", "#c08546", 3), ("steel", "Steel", "#7e868f", 4), ("aluminium", "Aluminium", "#dfe4e8", 3), ("tungsten", "Tungsten", "#6f7c74", 6)]
GEMS = [("ruby", "Ruby", "#d02c44", 0), ("sapphire", "Sapphire", "#3570e0", 0), ("emerald", "Emerald", "#30b862", 0), ("diamond", "Diamond", "#9cecea", 0), ("sunstone", "Sunstone", "#ffb030", 9), ("fire_opal", "Fire Opal", "#ff6646", 6)]
# id, name, colour, pattern, hardness, tool
MADE = [("smooth_stone", "Smooth Stone", "#8c8c90", "panel", 1.6), ("carved_stone", "Carved Stone", "#85858b", "panel", 1.6), ("cracked_bricks", "Cracked Bricks", "#7f7f85", "brick", 1.6), ("carved_sandstone", "Carved Sandstone", "#dcb56c", "panel", 1.3), ("smooth_sandstone", "Smooth Sandstone", "#e0be7c", "panel", 1.3),
        ("quartz_block", "Quartz Block", "#efe6de", "panel", 1.6), ("quartz_bricks", "Quartz Bricks", "#ece2da", "brick", 1.6), ("quartz_pillar", "Quartz Pillar", "#efe6de", "log", 1.6), ("tide_bricks", "Tide Bricks", "#4f948d", "brick", 1.8), ("dark_tide_bricks", "Dark Tide Bricks", "#2c5a5c", "brick", 1.8),
        ("terracotta", "Terracotta", "#b5674a", "panel", 1.4), ("terracotta_tiles", "Terracotta Tiles", "#ad5f42", "panel", 1.4), ("checker_tiles", "Checkered Tiles", "#8a8a8e", "panel", 1.4), ("mosaic_blue", "Blue Mosaic", "#3f78b8", "panel", 1.4), ("mosaic_gold", "Golden Mosaic", "#d0a040", "panel", 1.4),
        ("cinder_block", "Cinder Block", "#8f9194", "panel", 1.6), ("concrete_tiles", "Concrete Tiles", "#a09f9b", "panel", 1.8), ("reinforced_concrete", "Reinforced Concrete", "#85858a", "panel", 5), ("corrugated_metal", "Corrugated Metal", "#a3acb4", "metal", 2.4), ("copper_roof", "Copper Roof", "#c06c40", "brick", 2.0),
        ("steel_beam", "Steel Beam", "#6a717b", "metal", 3), ("parquet", "Parquet", "#b07c48", "planks", 1.2), ("dark_glass", "Dark Glass", "#33363f", "glass", .3), ("glow_sponge", "Glowing Sponge", "#ffe07a", "noise", .5)]


def ground_like(q): return "Moss" in q or "Litter" in q


def blocks(b, D, ALL):
    """b: adds a block. D: makes a drop list."""
    known = {x["id"] for x in ALL}
    cob = dict(groups=["cobble"])
    for i, n, c, h, cut in ROCKS:
        b(i, n, c, "stone", h, "pickaxe", 1, **cob)
        if cut: b(f"polished_{i}", f"Polished {n}", c, "panel", h + .3, "pickaxe", 1); b(f"{i}_bricks", f"{n} Bricks", c, "brick", h + .3, "pickaxe", 1)
    for i, n, c, h in MINERALS: b(i, n, c, "stone", h, "pickaxe", 1, **(cob if i in ("banded_iron", "fossil_rock") else {}))
    for i, n, c, falls in GROUND: b(i, n, c, "snow" if "snow" in i else ("sand" if falls and i != "titan_dust" else "noise"), .5, "shovel", **(dict(groups=["sand"], falls=True) if falls else {}), **(dict(light=4) if i == "star_moss" else {}))
    for i, n, top, soil, sc in TURFS: b(i, n, sc, "grass", .6, "shovel", 0, D((soil, 1, 1.0)), color_top=top, color_side=sc, **(dict(light=5) if i == "glow_turf" else {}))
    for i, n, c, pat, h, l in CAVE: b(i, n, c, pat, h, "axe" if "mushroom" in i or i == "root_block" else "pickaxe", 0 if h < 1 else 1, light=l)
    for i, n, c, l in CRYSTALS: b(i, n, c, "crystal", 1.8, "pickaxe", 1, D(("crystal_shard", 2, 1.0)) if i in ("rose_quartz", "citrine", "peridot", "smoky_crystal") else None, light=l, transparent=True)
    for i, n, c, l in SEA: b(i, n, c, "noise", .8, "pickaxe", 1, light=l)
    for i, n, c, pat, h in SEAROCK: b(i, n, c, pat, h, "shovel" if i == "kelp_mat" else "pickaxe", 0 if h < 1 else 1, **(cob if pat == "stone" else {}))
    for i, n, c in ICE: b(i, n, c, "ice", .8, "pickaxe", 1, transparent=True)
    # building materials
    for i, n, c in DYES[1:]: b(f"{i}_wool", f"{n} Wool", c, "wool", .6, None, 0, groups=["wool"])
    names = {i: n for i, n, _ in DYES}
    for i, c in CONCRETE.items(): b(f"{i}_concrete", f"{names.get(i, i.title())} Concrete", c, "panel", 2.0, "pickaxe", 1, groups=["concrete"])
    glass = dict(white="#f2f0ea", light_grey="#a9aaa8", grey="#5a5d64", brown="#7a5030", cyan="#2a9aa8", light_blue="#66b0e8", lime="#8cc83a", magenta="#c84ab0", orange="#e8802f", pink="#f09ac0", black="#2a2a30")
    for i, c in glass.items(): b(f"{i}_glass", f"{names.get(i, i.title())} Glass", c, "glass", .3, None, 0, transparent=True)
    for i, n, c, h in METALS: b(f"{i}_block", f"{n} Block", c, "metal", h, "pickaxe", 2)
    for i, n, c, l in GEMS: b(f"{i}_block", f"{n} Block", c, "crystal", 3, "pickaxe", 2, light=l)
    for i, n, c, pat, h in MADE: b(i, n, c, pat, h, {"planks": "axe", "glass": None, "noise": None}.get(pat, "pickaxe"), 0 if pat in ("planks", "glass", "noise") else (2 if pat == "metal" else 1), light=10 if i == "glow_sponge" else 0, transparent=pat == "glass")


def items(it):
    for i, n, c in DYES: it(f"{i}_dye", f"{n} Dye", c, "lump")
    it("steel_ingot", "Steel Ingot", "#7e868f", "ingot"); it("cement", "Cement", "#b8b4aa", "lump", info="Mixed with sand and gravel it sets to concrete.")


def recipes(r, h, t, f):
    """h by hand, t at the workbench, f in the furnace. Everything built in cities and structures is here too."""
    for i, _, _, _, cut in ROCKS:
        if cut: r(f"polished_{i}", 4, t, (i, 4)); r(f"{i}_bricks", 4, t, (f"polished_{i}", 4))
    # dyes
    def dye(c, *ways):
        for k, w in enumerate(ways): r(f"{c}_dye", w[0], h, *[(x, 1) for x in w[1:]], id=f"{c}_dye" + (f"_{k + 1}" if k else ""))
    dye("white", (2, "chalk"), (2, "quartz"), (2, "daisy"), (4, "bone_block")); dye("light_grey", (3, "white_dye", "white_dye", "black_dye"), (2, "ash"), (2, "regolith"))
    dye("grey", (2, "white_dye", "black_dye"), (2, "shale")); dye("brown", (2, "brown_mushroom"), (2, "peat"), (2, "root_block")); dye("cyan", (2, "blue_dye", "green_dye"), (2, "teal_rock"))
    dye("light_blue", (2, "blue_dye", "white_dye"),); dye("lime", (2, "green_dye", "white_dye"),); dye("magenta", (2, "purple_dye", "pink_dye"),)
    for c, x in (("green", "malachite"), ("blue", "azurite"), ("red", "red_clay"), ("orange", "scoria"), ("yellow", "golden_moss"), ("purple", "spore_soil")): r(f"{c}_dye", 3, h, (x, 1), id=f"{c}_dye_from_{x}")
    for c in ("light_grey", "grey", "brown", "cyan", "light_blue", "lime", "magenta"): r(f"{c}_wool", 4, h, ("#wool", 4), (f"{c}_dye", 1))
    r("wool", 4, h, ("#wool", 4), ("white_dye", 1), id="wool_bleached")
    for c in ("white", "light_grey", "grey", "brown", "cyan", "light_blue", "lime", "magenta", "orange", "pink", "black"): r(f"{c}_glass", 8, t, ("glass", 8), (f"{c}_dye", 1))
    # concrete: cement comes from anything chalky
    for k, x in enumerate(("limestone", "chalk", "shell_block", "salt_block", "marble", "anorthosite", "clay")): r("cement", 2, f, (x, 1), time=5, id="cement" + (f"_from_{x}" if k else ""))
    r("light_grey_concrete", 8, t, ("cement", 2), ("#sand", 4), ("gravel", 2)); r("light_grey_concrete", 8, t, ("cement", 2), ("#sand", 4), ("#cobble", 2), id="light_grey_concrete_from_stone")
    for c in CONCRETE:
        r(f"{c}_concrete", 8, t, ("#concrete", 8), (f"{c}_dye", 1), id=f"{c}_concrete" + ("_dyed" if c == "light_grey" else ""))
    r("concrete_tiles", 4, t, ("light_grey_concrete", 4)); r("cinder_block", 4, t, ("cement", 1), ("gravel", 2)); r("reinforced_concrete", 4, t, ("#concrete", 4), ("steel_ingot", 1))
    # metals and gems
    r("steel_ingot", 2, t, ("iron_ingot", 2), ("#coal", 2))
    for m, *_ in METALS: r(f"{m}_block", 1, t, (f"{m}_ingot", 9)); r(f"{m}_ingot", 9, h, (f"{m}_block", 1), id=f"{m}_ingot_from_block")
    for m, *_ in GEMS: r(f"{m}_block", 1, t, (m, 9)); r(m, 9, h, (f"{m}_block", 1), id=f"{m}_from_block")
    r("corrugated_metal", 8, t, ("tin_ingot", 1), ("iron_ingot", 1)); r("copper_roof", 8, t, ("copper_ingot", 2)); r("steel_beam", 8, t, ("steel_ingot", 2))
    # stone and tiles
    r("smooth_stone", 1, f, ("stone", 1), time=4); r("carved_stone", 2, t, ("stone_bricks", 2)); r("cracked_bricks", 1, f, ("stone_bricks", 1), time=4); r("carved_sandstone", 2, t, ("sandstone_bricks", 2)); r("smooth_sandstone", 1, f, ("sandstone", 1), time=4)
    r("quartz_block", 1, t, ("quartz", 4)); r("quartz_bricks", 4, t, ("quartz_block", 4)); r("quartz_pillar", 2, t, ("quartz_block", 2)); r("quartz", 4, h, ("quartz_block", 1), id="quartz_from_block"); r("tide_bricks", 4, t, ("tide_stone", 4)); r("dark_tide_bricks", 4, t, ("tide_bricks", 4), ("black_dye", 1))
    for k, x in enumerate(("red_clay", "clay", "white_clay", "blue_clay")): r("terracotta", 1, f, (x, 1), time=4, id="terracotta" + (f"_from_{x}" if k else ""))
    r("terracotta_tiles", 4, t, ("terracotta", 4)); r("checker_tiles", 8, t, ("marble", 4), ("black_marble", 4)); r("checker_tiles", 8, t, ("white_concrete", 4), ("black_concrete", 4), id="checker_tiles_from_concrete")
    r("mosaic_blue", 8, t, ("terracotta", 4), ("glass", 2), ("blue_dye", 1)); r("mosaic_gold", 8, t, ("terracotta", 4), ("glass", 2), ("gold_ingot", 1)); r("parquet", 4, t, ("#planks", 4)); r("dark_glass", 8, t, ("glass", 8), ("#coal", 1)); r("glow_sponge", 2, t, ("sponge", 2), ("crystal_shard", 2))
    r("clay_brick", 2, f, ("red_clay", 1), time=5, id="clay_brick_from_red_clay"); r("leaf_litter", 1, h, ("fallen_leaves", 3)); r("glass", 1, f, ("quartz", 1), time=3, id="glass_from_quartz"); r("charcoal", 1, f, ("peat", 1), time=4, id="charcoal_from_peat")
    # turf from soil and what grows on it
    for g, s, p in (("grass_block", "dirt", "tall_grass"), ("savanna_grass", "dirt", "dry_grass"), ("jungle_grass", "dirt", "big_fern"), ("cold_grass", "dirt", "snow_grass"), ("lush_grass", "dirt", "clover"), ("bloom_grass", "dirt", "daisy"), ("forest_floor", "dirt", "fern"), ("autumn_grass", "dirt", "fallen_leaves"), ("steppe_grass", "coarse_dirt", "dry_grass"),
                    ("amber_turf", "oruna_soil", "amber_grass"), ("goldleaf_turf", "oruna_soil", "goldleaf_leaves"), ("bloom_turf", "oruna_soil", "ribbon_grass"), ("crimson_turf", "oruna_soil", "coil_fern"), ("sky_turf", "oruna_soil", "sky_grass"), ("marsh_turf", "oruna_soil", "glow_moss"), ("blue_moss_turf", "oruna_soil", "glow_shroom"), ("rose_turf", "oruna_soil", "dusk_petals"), ("glow_turf", "oruna_soil", "lantern_flower")):
        r(g, 2, h, (s, 2), (p, 1))
    # ---- what ruins, towns and landmarks are built of (blocks.places.json)
    moss = lambda out, x, n=4: r(out, n, h, (x, n), ("moss_block", 1))
    worn = lambda out, x, n=4: r(out, n, h, (x, n), ("gravel", 1))
    worn("old_concrete", "light_grey_concrete"); worn("dark_concrete", "grey_concrete"); moss("mossy_concrete", "old_concrete")
    r("asphalt", 8, t, ("gravel", 4), ("#sand", 2), ("#coal", 2)); r("asphalt_line", 8, t, ("asphalt", 8), ("white_dye", 1)); r("pavement", 8, t, ("light_grey_concrete", 4), ("gravel", 4)); moss("mossy_pavement", "pavement")
    r("office_window", 8, t, ("glass", 6), ("steel_ingot", 1), ("grey_dye", 1)); r("tower_glass", 8, t, ("glass", 6), ("aluminium_ingot", 1), ("blue_dye", 1)); r("tower_glass", 8, t, ("glass", 6), ("steel_ingot", 1), ("blue_dye", 1), id="tower_glass_steel"); r("cottage_window", 4, t, ("glass", 4), ("#planks", 1))
    for w in ("office_window", "tower_glass", "cottage_window"): r(f"{w}_lit", 4, t, (w, 4), ("torch", 1))
    r("travertine", 4, t, ("flowstone", 4)); r("travertine", 4, t, ("limestone", 3), ("clay", 1), id="travertine_from_limestone"); worn("worn_travertine", "travertine"); moss("mossy_travertine", "travertine"); r("limestone_block", 4, t, ("limestone", 4)); worn("worn_limestone", "limestone_block")
    r("rose_sandstone", 4, t, ("red_sandstone", 4), ("pink_dye", 1)); r("rose_carving", 2, t, ("rose_sandstone", 2)); r("temple_stone", 4, t, ("tuff", 4)); r("temple_stone", 4, t, ("stone", 4), ("mud", 1), id="temple_stone_from_stone"); moss("mossy_temple_stone", "temple_stone"); r("temple_carving", 2, t, ("temple_stone", 2))
    r("grey_ashlar", 4, t, ("andesite", 4)); r("grey_ashlar", 4, t, ("granite", 4), ("grey_dye", 1), id="grey_ashlar_from_granite"); moss("mossy_ashlar", "grey_ashlar"); r("white_marble", 4, t, ("marble", 4)); worn("worn_marble", "white_marble"); r("marble_inlay", 4, t, ("white_marble", 4), ("jadestone", 1)); r("marble_inlay", 4, t, ("white_marble", 4), ("gold_ingot", 1), id="marble_inlay_gold")
    r("gothic_stone", 4, t, ("limestone", 2), ("sandstone", 2)); r("gothic_tracery", 2, t, ("gothic_stone", 2)); worn("red_brick_old", "brick_block"); moss("mossy_brick_old", "red_brick_old")
    r("green_copper", 4, t, ("verdigris", 2), ("copper_ingot", 1)); r("green_copper", 8, t, ("copper_ingot", 2), ("green_dye", 1), id="green_copper_dyed"); r("dark_green_copper", 4, t, ("green_copper", 4), ("black_dye", 1))
    r("old_steel", 8, t, ("steel_ingot", 2)); r("white_steel", 4, t, ("old_steel", 4), ("white_dye", 1)); r("bridge_red", 4, t, ("old_steel", 4), ("red_dye", 1)); r("rusty_steel", 4, h, ("old_steel", 4), ("mud", 1)); r("black_iron", 8, t, ("iron_ingot", 2), ("#coal", 1))
    r("girder_steel", 8, t, ("steel_ingot", 1)); r("girder_brown", 8, t, ("girder_steel", 8), ("brown_dye", 1)); r("girder_red", 8, t, ("girder_steel", 8), ("red_dye", 1))
    for c in ("red", "blue", "green", "yellow"): r(f"container_{c}", 8, t, ("corrugated_metal", 8), (f"{c}_dye", 1))
    r("solar_glass", 4, t, ("glass", 4), ("quartz", 2), ("wiring", 1)); r("hazard_stripe", 8, t, ("#concrete", 8), ("yellow_dye", 1), ("black_dye", 1))
    r("roof_tile_red", 8, t, ("terracotta", 4)); r("roof_tile_brown", 8, t, ("terracotta", 4), ("brown_dye", 1)); r("roof_slate", 8, t, ("shale", 4)); r("roof_slate", 8, t, ("slate", 3), ("gravel", 1), id="roof_slate_from_slate"); r("roof_thatch", 2, h, ("thatch", 2)); r("roof_thatch", 2, h, ("reeds", 4), id="roof_thatch_from_reeds")
    r("plaster_white", 8, t, ("cement", 1), ("#sand", 4)); [r(f"plaster_{c}", 8, t, ("plaster_white", 8), (d, 1)) for c, d in (("cream", "yellow_dye"), ("ochre", "orange_dye"), ("rose", "pink_dye"), ("blue", "light_blue_dye"))]
    r("mud_plaster", 4, h, ("mud", 2), ("dry_grass", 1)); r("mud_plaster", 4, h, ("dirt", 2), ("wheat", 1), id="mud_plaster_from_dirt"); r("timber_frame", 4, t, ("plaster_white", 2), ("#planks", 2)); r("timber_frame", 4, t, ("mud_plaster", 2), ("#planks", 2), id="timber_frame_from_mud")
    r("red_lacquer", 4, t, ("#planks", 4), ("red_dye", 1), ("dried_kelp", 1)); r("painted_red_planks", 4, t, ("#planks", 4), ("red_dye", 1)); r("dark_beam", 2, t, ("#logs", 1), ("#coal", 1)); worn("driftwood", "#planks")
    for c in ("red", "blue"): r(f"awning_{c}", 4, h, (f"{c}_awning", 4))
    r("paper_lantern", 2, t, ("paper", 4), ("torch", 1), ("red_dye", 1)); r("street_lantern", 2, t, ("glass", 2), ("black_iron", 1), ("torch", 1))
    r("violet_polished", 4, t, ("violet_stone", 4)); r("violet_polished", 4, t, ("violet_bricks", 4), id="violet_polished_from_bricks"); r("crimson_polished", 4, t, ("dome_shell", 4)); r("crimson_bricks", 4, t, ("crimson_polished", 4)); r("frost_glass", 8, t, ("glass", 8), ("frostglass", 1)); r("frost_glass", 4, t, ("glass", 4), ("clear_ice", 1), id="frost_glass_from_ice")
    r("ivy_block", 1, h, ("vines", 4)); r("hanging_vines", 4, h, ("vines", 4))


# ================= WHERE IT LIES =================
def M(top, share, size=32, under=None, rock=False): return dict(top=top, share=share, size_blocks=size, **(dict(under=under) if under else {}), **(dict(rock=True) if rock else {}))
CLIFF = [M("lichen_rock", .07, 32, None, True)]
MIX = dict(
    earth=dict(
        ocean=[M("shell_sand", .14, 64), M("gravel", .16, 64), M("sea_moss_rock", .08), M("silt", .10, 128)], deep_ocean=[M("vent_rock", .12, 64), M("silt", .22, 128), M("barnacle_rock", .10), M("banded_iron", .05)],
        coral_reef=[M("white_sand", .28, 64), M("pink_sand", .15), M("sea_moss_rock", .08, 16)], sea_shelf=[M("shell_sand", .20, 64), M("white_sand", .14, 64), M("kelp_mat", .06, 16), M("sea_moss_rock", .08)], kelp_forest=[M("kelp_mat", .20), M("barnacle_rock", .14), M("river_stones", .12)], frozen_sea=[M("river_stones", .2), M("silt", .2, 64), M("barnacle_rock", .1)],
        beach=[M("white_sand", .28, 128), M("shell_sand", .16), M("river_stones", .05, 16)], grassland=[M("lush_grass", .24, 32), M("bloom_grass", .14, 32), M("coarse_dirt", .035, 16), M("river_stones", .015, 16)], temperate_forest=[M("lush_grass", .22), M("leaf_litter", .16, 16), M("moss_block", .09, 16), M("coarse_dirt", .04, 16)],
        taiga=[M("pine_litter", .22, 16), M("moss_block", .10, 16), M("lush_grass", .06), M("coarse_dirt", .05, 16)], tundra=[M("permafrost", .13), M("golden_moss", .07, 16), M("sparkle_snow", .16)], ice_cap=[M("sparkle_snow", .25, 64), M("striped_ice", .06)],
        desert=[M("white_sand", .10, 128), M("cracked_mud", .05), M("red_sand", .07, 64)], savanna=[M("steppe_grass", .20), M("cracked_mud", .05, 16), M("red_clay", .06), M("coarse_dirt", .07, 16)], rainforest=[M("moss_block", .16, 16), M("leaf_litter", .10, 16), M("lush_grass", .18), M("red_clay", .04, 16)], wetland=[M("peat", .22), M("moss_block", .16, 16), M("silt", .12), M("lush_grass", .14, 16)],
        mountains=[M("lush_grass", .16), M("bloom_grass", .14), M("coarse_dirt", .07, 16), M("andesite", .14, 32, None, True), M("diorite", .08, 32, None, True)], red_outback=[M("red_clay", .14), M("cracked_mud", .08), M("orange_claystone", .05, 16), M("steppe_grass", .08, 16)], cherry_grove=[M("bloom_grass", .24), M("lush_grass", .18), M("moss_block", .07, 16)],
        autumn_forest=[M("leaf_litter", .28, 16), M("moss_block", .06, 16), M("coarse_dirt", .05, 16)], redwood_forest=[M("pine_litter", .28, 16), M("moss_block", .16, 16), M("root_block", .03, 8)], karst_forest=[M("moss_block", .16, 16), M("lush_grass", .18), M("leaf_litter", .06, 16)], canyonlands=[M("red_clay", .14), M("cracked_mud", .10), M("sand", .10)],
        mangrove=[M("peat", .22), M("silt", .18), M("moss_block", .10, 16)], flower_meadow=[M("bloom_grass", .36), M("lush_grass", .18)], basalt_coast=[M("black_sand", .10, 16), M("moss_block", .10, 16), M("tuff", .08)], volcanic=[M("tuff", .14), M("pumice", .10), M("char_sand", .14), M("scoria", .08)], steppe=[M("savanna_grass", .22), M("coarse_dirt", .07, 16), M("bloom_grass", .05)],
        scrubland=[M("savanna_grass", .20, 16), M("red_clay", .06), M("chalk", .05, 16), M("steppe_grass", .14)], oasis=[M("lush_grass", .24, 16), M("sand", .12, 16)], salt_flat=[M("white_sand", .08), M("cracked_mud", .05)]),
    oruna=dict(
        shallow_sea=[M("teal_sand", .24, 64), M("violet_sand", .12), M("bubble_rock", .05, 16)], teal_deep=[M("teal_rock", .20, 64), M("violet_sand", .16), M("vent_rock", .06)], salt_shore=[M("teal_sand", .20, 64), M("pink_sand", .14)], glow_reef=[M("teal_sand", .26), M("violet_sand", .16), M("tide_stone", .08, 16)],
        amber_plains=[M("goldleaf_turf", .20), M("rose_turf", .08), M("spore_soil", .04, 16)], goldleaf_forest=[M("amber_turf", .18), M("leaf_litter", .14, 16), M("golden_moss", .14, 16)], violet_highlands=[M("ribbon_stone", .20), M("spore_soil", .10), M("star_moss", .10, 16)], crystal_fields=[M("ribbon_stone", .16), M("violet_sand", .16)],
        rust_desert=[M("violet_sand", .10, 64), M("scoria", .06), M("cracked_mud", .07)], domelands=[M("rose_turf", .16), M("crimson_turf", .12)], pale_cap=[M("sparkle_snow", .22, 64), M("violet_ice", .08), M("striped_ice", .06)], mesa_lands=[M("red_clay", .12), M("whorl_stone", .08)], bloom_thicket=[M("rose_turf", .26, 16), M("spore_soil", .10, 16), M("star_moss", .07, 16)], glow_marsh=[M("glow_turf", .30, 16), M("star_moss", .12, 16), M("peat", .10, 16)],
        sky_isles=[M("glow_turf", .16), M("rose_turf", .08, 16), M("star_moss", .10, 16)], hex_barrens=[M("ribbon_stone", .10), M("char_sand", .10)], crimson_grove=[M("rose_turf", .10, 16), M("red_moss", .24, 16)], obsidian_highlands=[M("char_sand", .14), M("whorl_stone", .05)], glass_desert=[M("pink_sand", .14), M("violet_sand", .08)], sulfur_basin=[M("brimstone", .20), M("golden_moss", .08, 16)], redstone_mountains=[M("iron_crust", .18), M("red_clay", .14)],
        copper_highlands=[M("malachite", .06, 16), M("teal_rock", .12), M("golden_moss", .10, 16)], pale_forest=[M("white_clay", .14), M("sparkle_snow", .10), M("star_moss", .07, 16)], ember_fields=[M("scoria", .20), M("char_sand", .20)], mushroom_forest=[M("spore_soil", .20, 16), M("glow_turf", .20), M("star_moss", .10, 16)], glassleaf_wood=[M("star_moss", .16, 16), M("golden_moss", .14, 16)],
        purple_swamp=[M("spore_soil", .24, 16), M("peat", .14, 16), M("glow_turf", .10, 16)], lantern_meadow=[M("golden_moss", .18, 16), M("rose_turf", .14)], blue_moss=[M("star_moss", .26), M("glow_turf", .10, 16)], blackwood=[M("spore_soil", .20, 16), M("star_moss", .12, 16), M("root_block", .03, 8)], petrified_forest=[M("ochre_rock", .10), M("cracked_mud", .12), M("whorl_stone", .05)]),
    luna=dict(helion_basin=[M("titan_dust", .16, 64), M("anorthosite", .08)], moon_highlands=[M("silver_dust", .16, 64), M("anorthosite", .14, 32, None, True), M("breccia", .10)], rille_lands=[M("titan_dust", .14, 64), M("breccia", .14)], moon_seas=[M("titan_dust", .28, 128), M("moon_basalt", .08)], silver_fields=[M("anorthosite", .12), M("regolith", .18, 64)], silent_mountains=[M("anorthosite", .22, 64), M("anorthosite", .22, 64, None, True), M("breccia", .10)], dust_sea=[M("silver_dust", .2, 128)], glass_fields=[M("titan_dust", .18), M("moon_glass", .06, 16)], shadow_ice=[M("striped_ice", .10), M("titan_dust", .2, 64)]),
    ashka=dict(obsidian_flats=[M("char_sand", .16), M("scoria", .08)], ash_plains=[M("char_sand", .20, 64), M("scoria", .08), M("ember_glass", .02, 16)], basalt_columns=[M("iron_crust", .10), M("tuff", .08)], ember_rifts=[M("scoria", .20), M("ember_glass", .03, 8)], cinder_cones=[M("scoria", .28), M("iron_crust", .10)], ember_mountains=[M("scoria", .20), M("iron_crust", .20, 32, None, True)], ash_highlands=[M("pumice", .14), M("char_sand", .14)], sulfur_plains=[M("brimstone", .30), M("scoria", .08)], violet_veins=[M("ribbon_stone", .16), M("char_sand", .14)], red_glass_plains=[M("ember_glass", .04, 8), M("scoria", .16)]),
    mirel=dict(snow_dunes=[M("sparkle_snow", .30, 128), M("packed_snow", .14)], ice_flats=[M("striped_ice", .18, 64), M("teal_ice", .10), M("sparkle_snow", .12)], crevasse_fields=[M("teal_ice", .14), M("sparkle_snow", .18)], frost_spires=[M("violet_ice", .16), M("frost_rock", .14)], glacier=[M("striped_ice", .30, 64), M("teal_ice", .12)], aurora_gardens=[M("teal_ice", .14, 16), M("violet_ice", .14, 16), M("star_moss", .07, 16)], white_mountains=[M("frost_rock", .2, 32, None, True), M("sparkle_snow", .2, 64)], glass_peaks=[M("violet_ice", .16), M("teal_ice", .16)], frozen_forest=[M("sparkle_snow", .2), M("frost_rock", .06), M("amber_ice", .04, 16)]))
N = None
# Layers of other rock in the ground. One region has one of them, every fourth layer (worldgen.h, bed()).
BEDS = dict(
    earth=([N, "andesite", N, "diorite", "shale", N, "granite", "tuff", N, "gneiss", "chalk", N, "rhyolite", N, "conglomerate", "limestone", N, "quartzite", "marble", N, "rose_marble", N], [N, "gneiss", N, "black_marble", N, "serpentine", "basalt", N]),
    oruna=([N, "teal_rock", N, "ribbon_stone", N, "whorl_stone", "pale_rock", N, "ochre_rock", "bubble_rock", N, "plum_rock", N], [N, "ribbon_stone", N, "teal_rock", "hexstone", N]),
    luna=([N, "anorthosite", N, "breccia", N, "moon_basalt", N], [N, "breccia", "titan_dust", N]), ashka=([N, "scoria", N, "tuff", "iron_crust", N, "basalt", "brimstone", N], [N, "scoria", N, "obsidian", N]),
    mirel=([N, "frost_rock", N, "striped_ice", "teal_ice", N, "violet_ice", N], [N, "frost_rock", N, "slate", N]))
# lumps of other stone and ground: block, lowest, highest, size, how many per 16x16, biomes
LUMPS = dict(
    earth=[("malachite", 20, 130, 14, .6), ("azurite", 20, 130, 12, .5), ("banded_iron", 20, 160, 24, .8), ("fossil_rock", 40, 170, 18, .9), ("rock_salt", 30, 120, 22, .7), ("amber_block", 60, 150, 6, .5), ("jadestone", 8, 80, 16, .5), ("serpentine", 20, 120, 24, .6), ("red_clay", 85, 140, 20, .8), ("white_clay", 80, 130, 18, .5), ("blue_clay", 70, 100, 18, .5), ("dripstone", 20, 110, 26, 1.2), ("bone_block", 50, 120, 7, .25), ("glowworm_rock", 10, 80, 9, .9)],
    oruna=[("azurite", 20, 130, 12, .6), ("malachite", 20, 130, 12, .5), ("lumen_rock", 10, 120, 9, 1.4), ("rock_salt", 40, 140, 22, 1.0), ("jadestone", 8, 80, 14, .5), ("fossil_rock", 50, 150, 14, .5)],
    luna=[("moon_glass", 20, 180, 10, 1.0), ("titan_dust", 30, 160, 24, 1.0)], ashka=[("ember_glass", 6, 160, 10, 1.4), ("brimstone", 20, 180, 24, 1.0)], mirel=[("amber_ice", 20, 180, 14, .8), ("violet_ice", 20, 180, 22, 1.0), ("rock_salt", 20, 140, 16, .5)])
def G(shell, lining, lo, hi, chance): return dict(shell=shell, lining=lining, min_y=lo, max_y=hi, chance=chance)
GEODES = dict(earth=[G("geode_shell", "amethyst_crystal", 12, 90, .05), G("geode_shell", "rose_quartz", 12, 90, .04), G("geode_shell", "citrine", 12, 90, .035), G("geode_shell", "smoky_crystal", 12, 70, .03)], oruna=[G("ribbon_stone", "peridot", 12, 100, .05), G("geode_shell", "azure_crystal", 12, 90, .045), G("whorl_stone", "rose_quartz", 12, 90, .045), G("teal_rock", "citrine", 12, 90, .03)],
              luna=[G("breccia", "moon_glass", 12, 110, .05), G("geode_shell", "azure_crystal", 12, 90, .04)], ashka=[G("obsidian", "ember_glass", 12, 120, .06), G("geode_shell", "amethyst_crystal", 12, 90, .04)], mirel=[G("frost_rock", "frost_crystal", 12, 120, .06), G("violet_ice", "azure_crystal", 12, 100, .04)])


def calm(mix):
    """Two other kinds of ground and one other rock are enough for one landscape, and in large patches."""
    ground = [dict(m, share=round(m["share"] * .75, 3), size_blocks=max(32, m["size_blocks"])) for m in mix if not m.get("rock")][:2]
    return ground + [dict(m, share=round(m["share"] * .7, 3), size_blocks=32) for m in mix if m.get("rock")][:1]


def spread(planets, o, T):
    """Puts the library into the ground of every world."""
    for p in planets:
        w = p["id"]
        if w not in BEDS: continue
        p["beds"], p["deep_beds"] = ([x for x in l if x] for l in BEDS[w]); p["geodes"] = [dict(g, chance=g["chance"] * .5) for g in GEODES[w]]
        p["ores"] = [o(b, lo, hi, round(n * 1.3), c * .35) for b, lo, hi, n, c in LUMPS[w]] + p["ores"]
        for q in p["biomes"]:
            q["mix"] = calm(MIX[w].get(q["id"], [])) + (CLIFF if w == "earth" and not q.get("sea") else [])
    bio = {(p["id"], q["id"]): q for p in planets for q in p["biomes"]}
    C = lambda a, b, d: T("coral", a, b, d)
    more = {("earth", "coral_reef"): [C("brain_coral", "rose_marble", .0), C("fire_coral", "orange_coral", .06), C("turquoise_coral", "blue_coral", .06), T("tubes", "lime_coral", "yellow_coral", .04), T("fanpile", "white_coral", None, .02), T("boulder", "brain_coral", None, .03)],
            ("earth", "sea_shelf"): [C("turquoise_coral", "white_coral", .02), T("boulder", "brain_coral", None, .01), T("boulder", "shell_block", "sea_moss_rock", .004), T("boulder", "tide_stone", "barnacle_rock", .012)], ("earth", "ocean"): [T("boulder", "tide_stone", "sea_moss_rock", .012), T("boulder", "shell_block", None, .002)],
            ("earth", "deep_ocean"): [T("vent", "vent_rock", "sulfur_block", .008), T("boulder", "tide_stone", "barnacle_rock", .01)], ("earth", "kelp_forest"): [T("boulder", "sea_moss_rock", "barnacle_rock", .03)], ("earth", "frozen_sea"): [T("boulder", "barnacle_rock", None, .015)],
            ("oruna", "glow_reef"): [C("lumen_coral", "glow_coral", .07), C("veil_coral", "purple_coral", .08), T("tubes", "turquoise_coral", "lumen_coral", .04)], ("oruna", "shallow_sea"): [C("veil_coral", "glow_coral", .02), T("boulder", "tide_stone", "teal_rock", .01)], ("oruna", "teal_deep"): [C("lumen_coral", None, .008), T("vent", "vent_rock", "lumen_rock", .005)],
            ("earth", "wetland"): [T("log", "root_block", "moss_block", .01)], ("earth", "redwood_forest"): [T("mushroom", "mushroom_stem", "brown_mushroom_block", .006)], ("earth", "temperate_forest"): [T("mushroom", "mushroom_stem", "red_mushroom_block", .003)], ("oruna", "mushroom_forest"): [T("mushroom", "mushroom_stem", "red_mushroom_block", .02)],
            ("earth", "tundra"): [T("dead", "bone_block", None, .0008)], ("earth", "desert"): [T("log", "bone_block", None, .0008)], ("oruna", "rust_desert"): [T("log", "bone_block", None, .001)]}
    for k, v in more.items(): bio[k]["trees"] += [x for x in v if x["density"] > 0]


def caves(CAVES, cave, P, tall):
    """The kinds of caves. One kind is one place with one calm look: a rock for all its walls (wall), one floor, and at most
    one accent (floor2 or ceil2) in a few connected patches. What glows is an accent, never a surface (Jose, Dec 26: "this is too much")."""
    def k(share, wall=None, floor=None, grows=(), hangs=(), floor2=None, ceil2=None, lo=0, hi=255):
        return dict(cave(share, floor, None, grows, hangs, lo, hi), **{n: v for n, v in (("wall", wall), ("floor2", floor2), ("ceil2", ceil2)) if v})
    CAVES.update(
        earth=[k(.16, None, "moss_block", P(big_fern=.04, fern=.03, brown_mushroom=.01), tall("vines", .08, 6) + P(roots=.03), "glow_moss_block", lo=40), k(.24, None, None, P(stalagmite=.02), P(stalactite=.04)), k(.16, "limestone", None, P(stalagmite=.03), P(stalactite=.06), None, "flowstone"),
               k(.10, "slate", None, (), tall("glow_vine", .015, 4), None, "glowworm_rock"), k(.12, None, "forest_floor", P(glow_shroom=.03, brown_mushroom=.03), P(roots=.04), hi=90), k(.08, "limestone", "rock_salt", P(crystal_cluster=.02), hi=80), k(.10, None, None, P(crystal_cluster=.05), hi=70)],
        oruna=[k(.24, None, "star_moss", P(glow_shroom=.05, star_bloom=.02, sky_grass=.08), tall("glow_vine", .06, 6)), k(.16, "deep_violet", None, P(crystal_cluster=.06), P(stalactite=.03)), k(.12, None, "hexstone", P(ember_moss=.05), P(stalactite=.06), hi=70), k(.14, None, "red_moss", tall("bulb_stem", .04, 3, "bulb_flower") + P(glow_moss=.04), tall("glow_vine", .03, 3)),
               k(.10, None, "teal_sand", P(crystal_cluster=.02), (), None, "lumen_rock"), k(.10, "plum_rock", None, P(star_bloom=.04), P(stalactite=.05))],
        luna=[k(.24, None, None, P(crystal_cluster=.04, pebbles=.04)), k(.14, None, "blue_ice", P(frost_bloom=.02), P(icicle=.08), hi=60), k(.14, None, "titan_dust", (), (), None, "moon_glass")],
        ashka=[k(.26, None, None, P(ember_vent=.015), P(stalactite=.04), "lava_crust"), k(.18, None, None, P(crystal_cluster=.06)), k(.14, None, "sulfur_block", P(ember_vent=.02), P(stalactite=.05)), k(.12, None, "char_sand", (), (), None, "ember_glass")],
        mirel=[k(.32, None, "packed_snow", P(frost_bloom=.03), tall("icicle", .14, 2)), k(.20, None, None, P(crystal_cluster=.05, frost_bloom=.02), P(icicle=.06)), k(.14, None, "star_moss", P(glow_shroom=.05), P(icicle=.04), hi=60), k(.14, None, "teal_ice", P(crystal_cluster=.03), (), None, "violet_ice")])
