"""Hidden places: rare natural ones that stand on no map. One list per world: what kind, how often (the chance in each square of
1024 blocks that has no other wonder), where, of which blocks, and what they are called. The shapes are in native/src/secrets.h,
the names are put together in game/project/scripts/hidden.gd.

New entries go at the end of a world's list: what players found is remembered by its number.

  giant   a hollow tree with steps inside     a wood, b leaves, c lights
  sink    a shaft with a path down its wall   a path, b what lies at the bottom, c what shines; sharp: under the sea
  garden  a hall with a hole in its roof      biome: whose plants, grows: whose trees, b pond, c lights in the roof
  heart   a ball of crystal in the rock       a and c crystals, b shell
  bones   something very large, long ago      a bone, c a light in the skull
  star    a stone that fell                   a stone, b burnt ground, c what it brought
  ring    things standing in a circle         grows: what stands, b ground, c lights

Ruins, what forgotten peoples left (a walls, b trim, floor or roof, c what still shines, grows: hearth or bands, and what hangs from the walls).
Every people has its own landscapes, one way of building and a small history in a few sentences: each place tells one of them.
  arches  ribs leaning in over a round floor  tower  a round tower with steps, broken on one side
  hall    pillars on a platform               home   a small house, a well, a vegetable bed
  wreck   a wooden ship on the sea floor      crash  a ship of the first flyers, long cold (new ones fall as an event of the quests)
Under the ground, each with a tunnel out:
  mine    a hall with three galleries: a planks, b goods, c the seam they followed, grows: posts and lamps
  pool    a lake with an island: a shore, b water, c crystals, grows: the tree on the island and its leaves
  city    a square with houses round it: a walls, b floors and trim, c lights, grows: shelves
"""
def h(kind, chance, r, tall, biomes, names, say, box="loot_chest", **k):
    grows = k.pop("grows", None)
    return dict(kind=kind, chance=chance, r=list(r), h=list(tall), biomes=biomes, names=names, say=say, box=box, **({"grows": {q: x for q, x in zip(("kind", "log", "leaves"), grows) if x}} if grows else {}), **k)
FOREST = ["temperate_forest", "grassland", "flower_meadow", "wetland", "mountains"]
WILD = ["temperate_forest", "grassland", "flower_meadow", "taiga", "autumn_forest", "redwood_forest", "karst_forest", "rainforest", "cherry_grove", "scrubland", "mountains"]
DRY = ["desert", "savanna", "red_outback", "canyonlands", "steppe", "scrubland"]
COLD = ["tundra", "taiga", "ice_cap"]
TREE = ["%s's Oak", "The %s Tree", "Old %s", "Grandmother %s"]
SHAFT = ["%s's Well", "The %s Stair", "%s Deep", "The Long Way Down"]
GARDEN = ["%s's Garden", "The Sunken Garden of %s", "The %s Glade", "The Garden Nobody Planted"]
HEART = ["The Heart of %s", "%s's Lantern", "The %s Heart"]
BONES = ["The Bones of %s", "Sleeping %s", "Big %s", "Here Lies %s"]
STAR = ["%s's Star", "The Star That Missed %s", "The %s Stone"]
RING = ["The %s Ring", "%s's Circle", "The Council of %s"]
SAY = dict(
    giant=["There is a door at the foot, and steps inside. Someone thought of everything.", "It was here before the hill was.", "From up there you can see tomorrow's weather."],
    sink=["The path goes down. So far, it also goes up again.", "Drop a stone and count. Then stop counting.", "The bottom is closer than it looks, and wetter."],
    hole=["The sea has a pocket, and this is what it keeps in it.", "Blue, then darker blue, then no blue at all."],
    garden=["The roof fell in one day, and the forest moved downstairs.", "Rain falls here through a hole in the ground above.", "Somebody ought to water it. Somebody does."],
    heart=["The mountain has been keeping this to itself.", "Every wall is looking at you, in a friendly way.", "It hums, if you don't."],
    bones=["It must have needed a very large breakfast.", "Whatever it was running from, it stopped.", "The skull has the best view."],
    whale=["It sank slowly, and a whole town moved in.", "It sang on the way down. Something still answers.", "Everything here is somebody's house now."],
    star=["It came a long way to make this hole.", "Still warm. Best not to ask.", "Somebody's wish, slightly off target."],
    ring=["Nobody saw them sit down.", "Step inside and the wind stops.", "They were talking a moment ago."])
WORDS = dict(
    earth=["Alder", "Wren", "Marrow", "Hollis", "Bramble", "Odette", "Juniper", "Tamsin", "Fennick", "Quill", "Isolde", "Barnaby", "Sorrel", "Maud", "Thistle", "Linnet", "Corbin", "Hazel", "Ferris", "Yarrow", "Ottoline", "Perrin", "Rook", "Sable", "Tobias", "Willa", "Ansel", "Briony", "Clover", "Dunstan", "Elspeth", "Gorse", "Harrow", "Ivo", "Jessamy", "Kestrel", "Lark", "Merrit", "Nettle", "Orrin"],
    oruna=["Oruvel", "Tishka", "Amberlo", "Quenna", "Sivu", "Marrakel", "Ollin", "Vesh", "Ninuel", "Korro", "Issaly", "Hadu", "Pellume", "Yrsa", "Zemmi", "Tolu", "Ravenni", "Ashoko", "Umbri", "Wessel", "Lanuru", "Dovrei", "Ekko", "Farrun", "Ghili", "Ombra"],
    luna=["Selka", "Tranquil", "Halden", "Mira", "Osric", "Pale Anna", "Quiet", "Copernica", "Dust", "Echo", "Far", "Grey Tom", "Hush", "Lumen", "Nine", "Orbit"],
    ashka=["Cinder", "Brand", "Ember", "Old Smoke", "Scorra", "Vulka", "Tinder", "Kiln", "Soot", "Pyrra", "Ashmere", "Coal Mary", "Flint", "Grate", "Ignes", "Slag"],
    mirel=["Isbrand", "Frostine", "Kelda", "Nix", "Halvard", "Winterly", "Snowdrop", "Eira", "Glace", "Rime", "Solveig", "Tindra", "Ullr", "White Agnes", "Yule", "Zima"])
def ruin(kind, chance, biomes, people, names, say, a, b, c, log=None, vines=None, **k):
    size = dict(arches=((15, 19), (13, 18)), tower=((11, 13), (20, 28)), hall=((14, 18), (8, 11)), home=((14, 15), (0, 0)), wreck=((15, 20), (0, 0)), crash=((15, 18), (0, 0)),
                mine=((12, 15), (9, 11)), pool=((25, 31), (19, 25)), city=((29, 34), (20, 25)))[kind]
    return h(kind, chance, *size, biomes, names, say, k.pop("box", "loot_chest"), people=people, a=a, b=b, c=c, grows=("oak", log or a, vines) if log or vines else None, **k)
SHIP = ["The %s", "The Good Ship %s", "%s's Folly", "The Patient %s"]
CRASH = ["The Old %s", "Flight of %s", "%s's Second Try", "The Almost %s"]
def ruins():
    return dict(
        earth=[
            ruin("arches", .24, ["savanna", "steppe", "grassland"], "The Ribwrights", ["%s's Ribs", "The Ribs of %s", "The %s Vault"], [
                "The Ribwrights built the roof last, and ran out of century.", "Every rib is signed with a thumb. One thumb is very small.", "They measured the sky here, and found it too big to cover."],
                "granite_bricks", "polished_granite", "amber_lamp"),
            ruin("tower", .20, ["temperate_forest", "autumn_forest", "redwood_forest", "taiga"], "The Lamplighters", ["%s's Lamp", "The %s Light", "Watch of %s"], [
                "The Lamplighters kept a flame in every tower, each in sight of the next.", "One night a tower stayed dark. They all went to look.", "The last keeper left the lamp burning, and a note: back soon."],
                "stone_bricks", "mossy_bricks", "lantern", vines="vines"),
            ruin("home", .22, ["flower_meadow", "cherry_grove", "wetland", "scrubland"], "The Beekeepers", ["%s's Place", "The House of %s", "%s's Rest"], [
                "The Beekeepers paid for everything in honey, and owed nobody.", "They told the bees all their news. The bees moved first.", "The table is laid for four. The well is still sweet."],
                "oak_planks", "spruce_log", "lantern", log="mossy_cobblestone", vines="bluebell"),
            ruin("hall", .24, ["desert", "oasis", "canyonlands", "red_outback", "salt_flat"], "The Sun Court", ["The Court of %s", "%s's Hall", "The Seat of %s"], [
                "The Sun Court held its meetings at noon, so that nobody would talk for long.", "They kept the water in the south hall and the arguments in the north.", "When the river moved, the Court voted on it. The river did not attend."],
                "sandstone_bricks", "carved_sandstone", "citrine"),
            ruin("hall", .22, ["rainforest", "karst_forest", "mangrove"], "The River Mothers", ["The Steps of %s", "%s's Landing", "The Hall of %s"], [
                "The River Mothers settled quarrels by sending both sides fishing.", "One step for every flood they had outlived.", "The forest asked for its hall back, politely, one root at a time."],
                "mossy_bricks", "polished_jadestone", "glowworm_rock", vines="vines"),
            ruin("tower", .20, ["tundra", "ice_cap", "mountains"], "The Snow Wardens", ["Warden %s's Post", "The %s Watch", "Cold %s"], [
                "The Snow Wardens counted travellers in and counted them out.", "On the last page the two numbers are the same. They closed the book and went home.", "They burned the doors for heat, and then had no reason to stay in."],
                "slate_bricks", "polished_slate", "lantern"),
            ruin("arches", .24, ["volcanic", "basalt_coast"], "The Ash Singers", ["The Choir of %s", "%s's Echo", "The %s Ribs"], [
                "The Ash Singers sang to the mountain so it would sleep.", "It slept for three hundred years. Then somebody had a cold.", "Stand in the middle and hum. The stones remember the second voice."],
                "basalt_bricks", "polished_basalt", "amber_lamp"),
            ruin("home", .30, ["beach"], "The Shore Folk", ["%s's Hut", "The Last House of %s", "%s's Harbour"], [
                "The Shore Folk built one house for each boat, and one more for the sea.", "They went out on a calm morning. It must have been a good one.", "The shells on the sill are sorted by size, then by who found them."],
                "palm_planks", "palm_log", "lantern", log="limestone", vines="wild_wheat"),
            ruin("wreck", .24, ["ocean", "coral_reef", "sea_shelf", "kelp_forest"], "The Long Fleet", SHIP, [
                "Nineteen ships of the Long Fleet set out. The other eighteen sent letters.", "Her cargo was bells. On quiet days you may hear why she sank.", "The captain's log ends in the middle of a joke."],
                "oak_planks", "spruce_log", "glow_sponge", vines="white_wool", sharp=True),
            ruin("wreck", .24, ["deep_ocean", "frozen_sea"], "The Ice Whalers", SHIP, [
                "They followed a whale for a year, and were starting to like it.", "The ice let her go in spring, straight down.", "Everybody got off in time. The cat went back for the ship."],
                "spruce_planks", "redwood_log", "glow_sponge", vines="light_grey_wool", sharp=True),
            h("bones", .14, (26, 34), (0, 0), ["deep_ocean", "ocean"], ["%s's Rest", "The Quiet of %s", "Old %s, Asleep"], "whale", a="bone_block", c="glow_sponge", sharp=True),
            ruin("mine", .075, ["mountains", "taiga", "temperate_forest", "redwood_forest", "autumn_forest", "grassland", "steppe"], "The Tin Company", ["%s's Claim", "The %s Diggings", "Old %s Mine", "%s's Luck"], [
                "The Tin Company dug for tin, found gold, and apologised to the shareholders.", "Gallery three was dug by mistake. It is the best one.", "On the last shift they left the lamps burning, in case somebody was still coming."],
                "spruce_planks", "crate", "gold_ore", log="spruce_log", vines="lantern"),
            ruin("mine", .085, ["desert", "savanna", "red_outback", "canyonlands", "scrubland"], "The Ruby Partners", ["%s's Claim", "The %s Diggings", "Old %s Mine", "%s's Luck"], [
                "Two partners, one shovel. The books say they stayed friends.", "They stopped a hand's width before the good part.", "The heat stayed outside. So, in the end, did they."],
                "acacia_planks", "barrel", "ruby_ore", log="acacia_log", vines="lantern"),
            ruin("pool", .085, WILD, "", ["%s's Mirror", "The Lake of %s", "The %s Tree", "Still %s"], [
                "No wind has ever been here. The water has never moved.", "The tree is made of crystal, and grows one leaf in a hundred years.", "Speak softly. The far shore answers."],
                "moss_block", "water", "amethyst_crystal", log="quartz_block", vines="rose_quartz"),
            ruin("pool", .085, DRY + COLD, "", ["%s's Mirror", "The Lake of %s", "The %s Tree", "Still %s"], [
                "All the rain that never fell up there is down here.", "The tree has no roots. It does not seem to know.", "Somebody laid the stones to the island. They are one step apart, for a short person."],
                "river_stones", "water", "azure_crystal", log="quartz_block", vines="citrine"),
            ruin("city", .070, WILD + DRY, "The Undertown", ["%s Below", "The Town of %s", "%s Underhill", "Lower %s"], [
                "When the Lamplighters went to look for the dark tower, this is what they found, and they stayed.", "They kept the clock on summer all year round. Nobody down here could check.", "The square is swept. Nobody has said by whom."],
                "stone_bricks", "polished_slate", "lantern", log="bookshelf")],
        oruna=[
            ruin("tower", .20, ["glow_marsh", "mushroom_forest", "blue_moss", "lantern_meadow"], "The Lanternkin", ["%s's Glow", "The %s Lantern", "Tower of %s"], [
                "The Lanternkin planted their lights and waited for them to grow.", "They built up to see over the caps. The caps took it as a challenge.", "No door was ever locked here. The hinges are on both sides."],
                "teal_rock_bricks", "polished_teal_rock", "lumen_rock", vines="glow_vine"),
            ruin("arches", .24, ["copper_highlands", "redstone_mountains", "mesa_lands", "rust_desert"], "The Copper Choir", ["The Choir of %s", "%s's Chord", "The %s Ribs"], [
                "When the wind came from the west, the whole valley was in tune.", "The Copper Choir tuned each rib with a hammer and a lot of patience.", "One rib is a little flat. They argued about it for forty years."],
                "ochre_bricks", "verdigris", "amber_lamp"),
            ruin("hall", .22, ["amber_plains", "goldleaf_forest", "domelands", "crimson_grove"], "The Amber Court", ["%s's Court", "The Golden Hall of %s", "The Steps of %s"], [
                "The Amber Court wrote its laws on leaves, so that no law lasted longer than a year.", "Every guest left a stone from home. The floor is made of guests.", "The last harvest feast was so good that everybody moved closer to the kitchen."],
                "ochre_rock", "ochre_bricks", "amber_lamp"),
            ruin("hall", .22, ["violet_highlands", "bloom_thicket", "blackwood", "purple_swamp"], "The Dusk Readers", ["The Library of %s", "%s's Reading Room", "The Quiet Hall of %s"], [
                "The Dusk Readers read by the light of one crystal, and passed it round.", "They lent out every book they had. This is a building full of trust.", "Whispering was allowed. Turning pages loudly was not."],
                "violet_bricks", "plum_bricks", "amethyst_crystal", vines="glow_vine"),
            ruin("arches", .24, ["glass_desert", "petrified_forest", "sulfur_basin", "hex_barrens", "crystal_fields"], "The Glass Tribe", ["%s's Lens", "The Eye of %s", "The %s Circle"], [
                "The Glass Tribe held a lens up here, as wide as a house, and wrote on the ground with the sun.", "The last word they wrote is under your feet.", "They sold the lens to a cloud, the story goes, and were paid in rain."],
                "hexstone_bricks", "polished_hexstone", "azure_lamp"),
            ruin("home", .24, ["sky_isles", "pale_forest", "glassleaf_wood"], "The Cloud Herders", ["%s's Fold", "The House of %s", "%s's Pasture"], [
                "The Cloud Herders brought the clouds down for shearing, twice a year.", "The door faces up the hill, because that is where the flock was.", "They followed one that got away. It was a very fine cloud."],
                "whorl_stone_bricks", "goldleaf_log", "azure_lamp", log="pale_rock", vines="lantern_flower"),
            ruin("tower", .22, ["ember_fields", "obsidian_highlands"], "The Ember Smiths", ["%s's Forge", "The %s Chimney", "Anvil of %s"], [
                "The Ember Smiths borrowed their fire from the ground, and always gave it back.", "They made one perfect nail and retired.", "It was never cold here, and never quiet."],
                "basalt_bricks", "polished_basalt", "ember_glass"),
            ruin("home", .26, ["salt_shore", "pale_cap"], "The Salt Folk", ["%s's House", "The White House of %s", "%s's Store"], [
                "The Salt Folk built with what they had, and then it rained.", "They kept summer in jars. Two jars are missing.", "The well was dug for company as much as for water."],
                "limestone_bricks", "glowcap_log", "azure_lamp", log="pale_rock", vines="glass_reed"),
            ruin("wreck", .24, ["shallow_sea", "teal_deep", "glow_reef"], "The Tide Merchants", SHIP, [
                "The Tide Merchants never bought a map. They sold them.", "She was built for smooth seas and brave passengers, and got neither.", "The hold was full of lamps. The fish have not slept since."],
                "duskwood_planks", "goldleaf_log", "lumen_coral", vines="gold_awning", sharp=True),
            ruin("mine", .085, ["violet_highlands", "copper_highlands", "redstone_mountains", "hex_barrens", "amber_plains", "mesa_lands", "domelands"], "The Amber Court", ["%s's Claim", "The %s Diggings", "Old %s Mine", "%s's Luck"], [
                "The Amber Court paid its miners in days off. They were very rich.", "The seam hummed, so they hummed back, and dug towards it.", "One lamp for each miner. All the lamps are here."],
                "goldleaf_planks", "crate", "sunstone_ore", log="goldleaf_log", vines="amber_lamp"),
            ruin("pool", .090, OG + ["amber_plains", "crystal_fields"], "", ["%s's Mirror", "The Lake of %s", "The %s Tree", "Still %s"], [
                "The tree lights the lake, and the lake lights the tree. Neither started it.", "The water is warm, and a little bit pleased to see you.", "Every leaf rings a different note. Best not to touch all of them."],
                "blue_moss_turf", "water", "azure_crystal", log="amethyst_crystal", vines="lumen_rock"),
            ruin("city", .070, OG + ODRY + ["amber_plains"], "The Quiet City", ["%s Below", "The Town of %s", "%s Underhill", "Lower %s"], [
                "The Dusk Readers moved down here with their books, for the quiet.", "They hung a second sky on the ceiling, and argued about the stars.", "Every door is open. It was a matter of principle."],
                "violet_bricks", "polished_hexstone", "azure_lamp", log="bookshelf")],
        luna=[
            ruin("arches", .16, ["helion_basin", "moon_seas", "silver_fields", "dust_sea", "glass_fields"], "The Listeners", ["%s's Ear", "The Ear of %s", "The %s Array"], [
                "The Listeners built an ear and pointed it at Earth.", "They heard music for sixty years, and never once complained.", "The last thing they wrote down was a recipe."],
                "moonstone_bricks", "polished_moonstone", "azure_lamp"),
            ruin("tower", .16, ["moon_highlands", "rille_lands", "silent_mountains", "shadow_ice"], "The Listeners", ["%s's Station", "The %s Post", "Tower of %s"], [
                "Two Listeners lived in each tower, and took turns being quiet.", "The steps are worn on one side only. They were polite people.", "From the top you can see Earth. That was the point of the top."],
                "anorthosite_bricks", "polished_moonstone", "azure_lamp"),
            ruin("crash", .10, None, "The First Flyers", CRASH, [
                "The First Flyers came here on a dare, and stayed for the view.", "A hundred years ago somebody walked away from it. The footprints are still sharp.", "The manual says: landing, see page nine. There is no page nine."],
                "hull_panel", "dark_dust", "azure_lamp", log="orange_trim"),
            ruin("mine", .09, None, "The Helion Works", ["%s's Claim", "The %s Diggings", "Old %s Mine", "%s's Luck"], [
                "The Helion Works promised light for every home on Earth. They managed a street.", "The canteen served soup in low gravity. It is still on the ceiling.", "Shift report: quiet, quiet, quiet, very quiet."],
                "metal_panel", "crate", "helion_ore", log="steel_beam", vines="azure_lamp"),
            ruin("city", .07, None, "The Listeners", ["%s Below", "The Town of %s", "%s Underhill", "Lower %s"], [
                "The Listeners lived down here, where it was quiet enough to hear.", "The children had never seen rain. They asked Earth to describe it.", "They had one window. Everybody got a turn."],
                "moonstone_bricks", "polished_moonstone", "azure_lamp", log="bookshelf")],
        ashka=[
            ruin("hall", .18, ["ash_plains", "obsidian_flats", "ash_highlands", "sulfur_plains", "violet_veins"], "The Kiln People", ["The Kiln of %s", "%s's Hall", "The Steps of %s"], [
                "The Kiln People fired their houses like pots, with everybody outside.", "Each pillar was a wedding present. The short ones were quick weddings.", "They were never burnt out. They were finished."],
                "ash_rock_bricks", "scoria_bricks", "ember_glass"),
            ruin("arches", .18, ["basalt_columns", "ember_rifts", "cinder_cones", "ember_mountains", "red_glass_plains"], "The Kiln People", ["The Bellows of %s", "%s's Chimneys", "The %s Ribs"], [
                "The Kiln People caught the hot wind here and sent it down to the ovens.", "On feast days the ribs glowed, and you could read by them.", "They let the fire go out on purpose, once, to hear what the mountain sounded like."],
                "basalt_bricks", "brimstone_bricks", "ember_glass"),
            ruin("crash", .10, None, "The First Flyers", CRASH, [
                "The First Flyers packed fire extinguishers. They used them all.", "Whoever flew it walked away a hundred years ago, quickly.", "The hull has been warm ever since. Nobody has asked why."],
                "hull_panel", "cinder", "amber_lamp", log="orange_trim"),
            ruin("mine", .09, None, "The Kiln People", ["%s's Claim", "The %s Diggings", "Old %s Mine", "%s's Luck"], [
                "The Kiln People dug until the wall was warm, and then went home.", "The opals were for the children. The digging was for the grown-ups.", "The planks came from another world, and cost more than the ore."],
                "crimson_planks", "barrel", "fire_opal_ore", log="petrified_log", vines="amber_lamp"),
            ruin("city", .07, None, "The Kiln People", ["%s Below", "The Town of %s", "%s Underhill", "Lower %s"], [
                "Down here the floor did the heating.", "They built with the door towards the square, so that nobody ate alone.", "The ovens are cold. The bread was counted before they left."],
                "ash_rock_bricks", "scoria_bricks", "ember_glass", log="bookshelf")],
        mirel=[
            ruin("tower", .18, ["snow_dunes", "ice_flats", "frost_spires", "glacier", "glass_peaks"], "The Winter Choir", ["%s's Bell Tower", "The %s Bell", "Tower of %s"], [
                "The Winter Choir rang a bell in every storm, so that nobody was lost alone.", "The bell is gone. In a storm you can still tell where it hung.", "The song had forty verses. The forty-first is the wind."],
                "rime_rock_bricks", "ice_bricks", "azure_lamp"),
            ruin("home", .20, ["crevasse_fields", "aurora_gardens", "white_mountains", "frozen_forest"], "The Winter Choir", ["%s's House", "The Warm House of %s", "%s's Hearth"], [
                "Whoever knocked was let in. That was the whole of the law.", "They kept one chair by the fire for somebody who was late.", "The bed under the snow grew turnips, and one rose, for no reason."],
                "frost_rock_bricks", "petrified_log", "azure_lamp", log="rime_rock", vines="frost_bloom"),
            ruin("crash", .10, None, "The First Flyers", CRASH, [
                "The First Flyers brought ice for the drinks. They were embarrassed for years.", "It ran out of fuel, then of road, then of hurry.", "A hundred winters have been at it, and it still looks surprised."],
                "hull_panel", "permafrost", "azure_lamp", log="orange_trim"),
            ruin("mine", .09, None, "The Winter Choir", ["%s's Claim", "The %s Diggings", "Old %s Mine", "%s's Luck"], [
                "The Winter Choir dug for sapphires, to have something blue in winter.", "They sang while they worked. The ice kept the low notes.", "It is warmer in here. That was half the reason."],
                "spruce_planks", "crate", "ice_sapphire_ore", log="petrified_log", vines="azure_lamp"),
            ruin("pool", .09, None, "", ["%s's Mirror", "The Lake of %s", "The %s Tree", "Still %s"], [
                "Under all that ice, one lake forgot to freeze.", "The tree gives no warmth, only the idea of it.", "Drop a pebble in. The rings come back."],
                "packed_snow", "water", "frost_crystal", log="clear_ice", vines="azure_crystal"),
            ruin("city", .07, None, "The Winter Choir", ["%s Below", "The Town of %s", "%s Underhill", "Lower %s"], [
                "When the storms got long, the whole Choir moved downstairs.", "It is always evening here. They liked evenings.", "Forty houses were planned. They ran out of people first, and were glad of the space."],
                "frost_rock_bricks", "ice_bricks", "azure_lamp", log="bookshelf")])
def hidden():
    H = dict(
        earth=[
            h("giant", .135, (22, 27), (50, 60), FOREST, TREE, "giant", a="oak_log", b="oak_leaves", c="amber_crystal"),
            h("giant", .16, (20, 25), (40, 50), ["cherry_grove", "flower_meadow"], ["%s's Cherry", "The %s Blossom", "Old %s"], "giant", a="cherry_log", b="cherry_leaves", c="amethyst_crystal"),
            h("giant", .180, (21, 25), (46, 56), ["autumn_forest"], ["%s's Maple", "The %s Tree", "Old %s"], "giant", a="maple_log", b="maple_leaves", c="amber_crystal"),
            h("giant", .180, (23, 28), (56, 66), ["rainforest", "karst_forest"], ["The %s Tree", "%s's Tower", "Mother %s"], "giant", a="rubber_log", b="oak_leaves", c="amber_crystal"),
            h("sink", .120, (15, 20), (30, 46), WILD, SHAFT, "sink", a="moss_block", b="water", c="glowworm_rock", grows=("oak", "oak_log", "vines")),
            h("sink", .180, (14, 19), (28, 44), DRY, SHAFT, "sink", a="sandstone", b="water", c="citrine", grows=("palm", "palm_log", "vines")),
            h("sink", .10, (17, 24), (40, 60), ["ocean", "coral_reef"], ["%s's Eye", "The Blue Hole of %s", "%s Blue"], "hole", a="limestone", c="glow_sponge", sharp=True, box="loot_vault"),
            h("garden", .090, (21, 27), (18, 22), WILD, GARDEN, "garden", biome="cherry_grove", b="water", c="glowworm_rock", grows=("cherry", "cherry_log", "cherry_leaves")),
            h("garden", .150, (21, 27), (18, 22), COLD + ["desert", "red_outback"], GARDEN, "garden", biome="rainforest", b="water", c="glowworm_rock", grows=("birch", "birch_log", "birch_leaves")),
            h("heart", .090, (10, 13), (0, 0), WILD, HEART, "heart", a="amethyst_crystal", b="slate", c="rose_quartz"),
            h("heart", .105, (10, 13), (0, 0), DRY + COLD, HEART, "heart", a="citrine", b="basalt", c="amber_crystal"),
            h("bones", .150, (24, 32), (0, 0), DRY + ["tundra", "ice_cap", "wetland"], BONES, "bones", a="bone_block", c="amber_block"),
            h("star", .075, (14, 19), (6, 9), WILD + DRY + COLD, STAR, "star", a="obsidian", b="basalt", c="helion_crystal", box=None),
            h("ring", .105, (10, 13), (0, 0), WILD, ["The %s Ring", "%s's Dance Floor", "The Council of %s"], "ring", b="moss_block", c="glowworm_rock", grows=("mushroom", "mushroom_stem", "red_mushroom_block"), box="loot_crate"),
            h("ring", .105, (10, 13), (0, 0), ["tundra", "ice_cap"], RING, "ring", b="packed_snow", c="frost_crystal", grows=("icespike", "blue_ice", "packed_snow"), box="loot_crate")],
        oruna=[
            h("giant", .14, (22, 27), (48, 58), ["goldleaf_forest", "amber_plains", "lantern_meadow"], ["The %s Tree", "Golden %s", "Old %s"], "giant", a="goldleaf_log", b="goldleaf_leaves", c="amber_crystal"),
            h("giant", .14, (22, 27), (46, 56), ["crimson_grove"], ["Red %s", "The %s Tree", "%s's Parasol"], "giant", a="crimson_log", b="crimson_leaves", c="ember_glass"),
            h("giant", .14, (22, 27), (48, 58), ["pale_forest", "glassleaf_wood", "blue_moss"], ["White %s", "The %s Tree", "Whispering %s"], "giant", a="glowcap_log", b="glassleaf_leaves", c="lumen_rock"),
            h("giant", .14, (22, 27), (46, 56), ["bloom_thicket", "blackwood", "violet_highlands", "purple_swamp"], ["Violet %s", "The %s Tree", "Mother %s"], "giant", a="duskwood_log", b="duskwood_leaves", c="amethyst_crystal"),
            h("sink", .09, (15, 21), (32, 50), OG + ["amber_plains"], SHAFT, "sink", a="blue_moss_turf", b="water", c="lumen_rock", grows=("oak", "glowcap_log", "glow_vine")),
            h("sink", .10, (15, 20), (30, 46), ODRY, SHAFT, "sink", a="ochre_rock", b="magma_rock", c="amber_crystal"),
            h("sink", .10, (17, 24), (40, 60), ["shallow_sea", "teal_deep", "glow_reef"], ["%s's Eye", "The Violet Hole of %s", "%s Below"], "hole", a="pale_rock", c="lumen_coral", sharp=True, box="loot_vault"),
            h("garden", .09, (21, 27), (18, 22), OG + ODRY, GARDEN, "garden", biome="bloom_thicket", b="water", c="lumen_rock", grows=("puff", "duskwood_log", "duskwood_leaves")),
            h("heart", .07, (10, 14), (0, 0), OG + ODRY + ["amber_plains"], HEART, "heart", a="azure_crystal", b="deep_violet", c="peridot"),
            h("bones", .10, (24, 34), (0, 0), ODRY + ["amber_plains", "salt_shore"], BONES, "bones", a="bone_block", c="azure_crystal"),
            h("star", .05, (14, 19), (6, 9), OG + ODRY + ["amber_plains"], STAR, "star", a="obsidian", b="hexstone", c="helion_crystal", box=None),
            h("ring", .08, (10, 13), (0, 0), OG + ["amber_plains"], RING, "ring", b="blue_moss_turf", c="lumen_rock", grows=("coil", "glowcap_log", "glassleaf_leaves"), box="loot_crate"),
            h("ring", .06, (10, 13), (0, 0), ODRY, RING, "ring", b="pale_rock", c="amber_crystal", grows=("shards", "azure_crystal", "amethyst_crystal"), box="loot_crate")],
        luna=[
            h("sink", .10, (15, 22), (34, 52), None, ["%s's Well", "The %s Stair", "The Dry Sea of %s"], "sink", a="moon_basalt", c="helion_crystal"),
            h("heart", .12, (11, 15), (0, 0), None, HEART, "heart", a="moon_glass", b="moon_basalt", c="helion_crystal"),
            h("star", .10, (15, 21), (7, 10), None, STAR, "star", a="obsidian", b="moon_basalt", c="amber_crystal", box=None),
            h("ring", .08, (10, 13), (0, 0), None, RING, "ring", b="moon_basalt", c="moon_glass", grows=("shards", "azure_crystal", "clear_ice"), box="loot_crate")],
        ashka=[
            h("giant", .08, (20, 25), (44, 54), None, ["The %s Tree", "Black %s", "What Is Left of %s"], "giant", a="petrified_log", c="ember_glass"),
            h("sink", .10, (15, 21), (32, 48), None, ["%s's Chimney", "The %s Stair", "%s's Kettle"], "sink", a="obsidian", b="magma_rock", c="ember_glass"),
            h("heart", .09, (10, 14), (0, 0), None, HEART, "heart", a="fire_opal_block", b="basalt", c="amber_crystal"),
            h("bones", .09, (24, 34), (0, 0), None, BONES, "bones", a="bone_block", c="ember_glass"),
            h("ring", .07, (10, 13), (0, 0), None, RING, "ring", b="ash_rock", c="ember_glass", grows=("spire", "obsidian", "amethyst_crystal"), box="loot_crate")],
        mirel=[
            h("giant", .08, (21, 26), (46, 56), None, ["White %s", "The %s Tree", "Frozen %s"], "giant", a="petrified_log", b="frost_leaves", c="frost_crystal"),
            h("sink", .10, (15, 22), (32, 50), None, SHAFT, "sink", a="packed_snow", b="clear_ice", c="frost_crystal"),
            h("garden", .10, (21, 27), (18, 22), None, GARDEN, "garden", biome="frozen_forest", a="blue_moss_turf", b="water", c="glow_moss_block", grows=("spruce", "petrified_log", "frost_leaves")),
            h("heart", .09, (10, 14), (0, 0), None, HEART, "heart", a="violet_ice", b="rime_rock", c="frost_crystal"),
            h("bones", .08, (24, 34), (0, 0), None, BONES, "bones", a="bone_block", c="azure_crystal"),
            h("ring", .07, (10, 13), (0, 0), None, RING, "ring", b="packed_snow", c="frost_crystal", grows=("icespike", "blue_ice", "clear_ice"), box="loot_crate")])
    R = ruins()
    for w in H: H[w] += R[w]
    return {w: [{**q, "say": SAY[q["say"]] if isinstance(q["say"], str) else q["say"]} for q in l] for w, l in H.items()}
OG = ["goldleaf_forest", "bloom_thicket", "crimson_grove", "violet_highlands", "glassleaf_wood", "blue_moss", "pale_forest", "blackwood", "lantern_meadow"]
ODRY = ["rust_desert", "mesa_lands", "hex_barrens", "glass_desert", "ember_fields", "domelands", "petrified_forest", "copper_highlands", "sulfur_basin"]
