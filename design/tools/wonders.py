"""Natural wonders and named regions of every world. Used by build_data.py, written to places.json.
Row: name, kind, where, radius, height or depth, options, discovery text.
where: (latitude, longitude) on Earth and Luna, or the biomes to look for on the other worlds ("a|b", "" anywhere). There the tool picks a free spot, far from the others.
Kinds: region (only a name, or also a biome), peak, volcano, crater, table, falls, springs, arch, lake, rift, spires, cavern. Options are explained at struct Feat in worldgen.h.
"""
E, N, NE, SE = dict(ux=1.0, uz=0.0), dict(ux=0.0, uz=1.0), dict(ux=.7071, uz=-.7071), dict(ux=.7071, uz=.7071)
def W(name, kind, where, r, h=0, text="", **k): return dict(name=name, kind=kind, where=where, r=r, h=h, text=text, **k)

EARTH = [
 W("Grand Canyon", "rift", (36.1, -112.1), 210, 95, "Two billion years, one layer at a time.", len=1750, biome="canyonlands", plateau=176, **E),
 W("Yellowstone", "springs", (44.5, -110.6), 330, 0, "The ground here breathes out.", a="sulfur_block", b="orange_claystone", c="magma_rock"),
 W("Yosemite Valley", "falls", (37.74, -119.6), 260, 84, "Granite, water and a very long drop.", biome="redwood_forest", **E),
 W("Niagara Falls", "falls", (43.08, -79.07), 230, 44, "You hear it long before you see it.", sharp=True, **NE),
 W("Amazon Rainforest", "region", (-4.5, -62), 5200, 0, "Everything here is eating, growing, or both."),
 W("Congo Basin", "region", (0, 22), 4200, 0, "The oldest quiet on Earth."),
 W("Sahara", "region", (22.5, 9), 7000, 0, "An ocean that forgot its water."),
 W("Namib Desert", "region", (-24.7, 15.4), 900, 0, "Red dunes, walking slowly to the sea.", biome="red_outback"),
 W("Himalayas", "region", (29, 84.5), 4200, 0, "The roof of the world, still being raised."),
 W("Mount Everest", "peak", (27.99, 86.93), 520, 110, "There is no more up.", biome="mountains"),
 W("Alps", "region", (46.4, 9.5), 1800, 0, "Snow on the shoulders, flowers at the feet."),
 W("Matterhorn", "peak", (45.98, 7.66), 210, 96, "A mountain drawn by a child, and perfect.", biome="mountains"),
 W("Andes", "region", (-17, -68.5), 2800, 0, "The spine of a continent."),
 W("Patagonia", "spires", (-49.3, -73.0), 340, 120, "The wind lives here. You are visiting.", biome="mountains", sharp=True, a="granite"),
 W("Great Barrier Reef", "region", (-17.8, 147.2), 2000, 0, "Built by animals smaller than a fingertip.", biome="coral_reef"),
 W("Galapagos Islands", "volcano", (-0.6, -90.9), 330, 84, "Nothing here has learned to be afraid.", biome="volcanic"),
 W("Icelandic Highlands", "region", (64.7, -18.6), 900, 0, "Ice on top, fire below, sheep in between.", biome="volcanic"),
 W("Geysir", "springs", (64.31, -20.3), 170, 0, "Stand back. No, further.", a="sulfur_block", b="limestone", c="magma_rock"),
 W("Amazon River Delta", "region", (-0.6, -50.6), 1100, 0, "A river that cannot decide where to end.", biome="wetland"),
 W("Okavango Delta", "region", (-19.3, 22.8), 900, 0, "A river that ends in the sand, on purpose.", biome="wetland"),
 W("Dead Sea", "lake", (31.5, 35.5), 240, 14, "You could not sink if you tried.", a="salt_block", b="salt_block", biome="salt_flat"),
 W("Great Salt Lake", "lake", (41.1, -112.5), 420, 10, "What is left when a sea leaves.", a="salt_block", b="salt_block", biome="salt_flat"),
 W("Antarctica", "region", (-82, 20), 9000, 0, "Nobody owns this. It would not notice."),
 W("Victoria Falls", "falls", (-17.92, 25.86), 250, 62, "The smoke that thunders.", sharp=True, **SE),
 W("Angel Falls", "falls", (5.97, -62.54), 230, 118, "The water is mist before it lands.", biome="rainforest", **E),
 W("Mount Fuji", "volcano", (35.36, 138.73), 400, 142, "It has been asleep for a while. Let it.", biome="mountains", sharp=True, a="basalt"),
 W("Kilimanjaro", "volcano", (-3.07, 37.35), 520, 132, "Snow, in sight of elephants.", biome="mountains", sharp=True, a="stone"),
 W("Uluru", "table", (-25.34, 131.04), 190, 62, "One stone. One very old stone.", a="red_rock", sharp=True),
 W("Zhangjiajie Pillars", "region", (29.3, 110.4), 700, 0, "Stone towers, standing in their own clouds.", biome="karst_forest"),
 W("Ha Long Bay", "region", (20.9, 107.1), 600, -9, "A dragon came down here, they said.", biome="karst_forest"),
 W("Monument Valley", "table", (36.98, -110.1), 130, 78, "Every sunset looks rehearsed.", biome="canyonlands"),
 W("Delicate Arch", "arch", (38.74, -109.5), 46, 60, "It will fall one day. Not today.", biome="canyonlands", **N),
 W("Meteor Crater", "crater", (35.03, -111.02), 150, 44, "Ten seconds of bad luck, fifty thousand years ago."),
 W("Salar de Uyuni", "region", (-20.1, -67.5), 850, 0, "After rain, you walk on the sky.", biome="salt_flat"),
 W("Giant's Causeway", "region", (55.1, -6.6), 260, 0, "Six sides, forty thousand times.", biome="basalt_coast"),
 W("Mount Vesuvius", "volcano", (40.82, 14.43), 240, 84, "It looks harmless. It always looked harmless."),
 W("Mariana Trench", "rift", (11.35, 142.2), 130, 45, "The deepest dark there is.", len=1500, a="magma_rock", sea=True, **NE),
 W("Son Doong Cave", "cavern", (17.55, 106.15), 62, 24, "A cave with its own weather.", y=52, a="moss_block", b="water", biome="rainforest"),
 W("Crystal Cave of Naica", "cavern", (27.85, -105.5), 44, 18, "Crystals the size of trees, waiting in the dark.", y=44, a="limestone", c="amethyst_crystal"),
 W("Valley of Flowers", "region", (30.7, 79.6), 420, 0, "High, hidden and in full colour.", biome="flower_meadow"),
 W("Siwa Oasis", "region", (29.2, 25.5), 330, 0, "Palms, water, and three days of sand around it.", biome="oasis"),
 W("Lake Baikal", "lake", (53.6, 108.2), 520, 40, "A fifth of all the sweet water, kept cold.", a="gravel", b="gravel"),
]
ORUNA = [
 W("The Golden Basin", "region", "amber_plains", 3600, 0, "A whole country the colour of late afternoon."),
 W("Crimson Dunes", "region", "rust_desert", 3000, 0, "The sand moves when you are not looking."),
 W("The Obsidian Highlands", "region", "violet_highlands|mesa_lands", 1500, 0, "Black glass, all the way up.", biome="obsidian_highlands"),
 W("The Violet Forest", "region", "bloom_thicket", 2200, 0, "The leaves were never green."),
 W("The Crystal Expanse", "region", "crystal_fields|violet_highlands", 1700, 0, "It rings, very softly, all night.", biome="crystal_fields"),
 W("The Twin Canyons", "rift", "mesa_lands|amber_plains", 170, 100, "Two rivers, one argument.", len=1900, twin=640, plateau=168, **E),
 W("The Amber Plains", "region", "amber_plains", 3000, 0, "Walk a day. It will still be there."),
 W("The Glass Desert", "region", "rust_desert", 1400, 0, "Something very hot happened here, once.", biome="glass_desert"),
 W("The Sulfur Basin", "springs", "hex_barrens|rust_desert", 420, 0, "Yellow, steaming and proud of the smell.", a="sulfur_block", b="ochre_rock", c="magma_rock", biome="sulfur_basin"),
 W("The Floating Mesas", "region", "sky_isles|mesa_lands", 1500, 0, "The cliffs let go of the ground.", biome="sky_isles"),
 W("The Redstone Mountains", "region", "mesa_lands|violet_highlands", 1900, 0, "Rust, piled up to the clouds.", biome="redstone_mountains"),
 W("The Silent Plateau", "table", "violet_highlands|amber_plains", 620, 58, "No wind, no birds, no answer."),
 W("The Shattered Coast", "region", "salt_shore", 1000, 0, "The land broke here, and stayed broken.", biome="hex_barrens"),
 W("The Luminous Marshes", "region", "glow_marsh", 1800, 0, "Night never quite arrives."),
 W("The Ancient Riverlands", "region", "goldleaf_forest|amber_plains", 2000, 0, "Old water, taking its time."),
 W("The Copper Highlands", "region", "amber_plains|mesa_lands", 1500, 0, "The hills have gone green at the edges.", biome="copper_highlands"),
 W("The Pale Forest", "region", "goldleaf_forest", 1500, 0, "White trunks, and somebody whispering.", biome="pale_forest"),
 W("The Ember Fields", "region", "hex_barrens|rust_desert", 1300, 0, "Warm underfoot. Then warmer.", biome="ember_fields"),
 W("The Bluewater Basin", "lake", "amber_plains|goldleaf_forest", 640, 30, "Nobody has explained the colour.", a="azure_crystal", b="pale_rock"),
 W("The Twilight Valley", "rift", "violet_highlands", 420, 90, "The sun visits for an hour.", len=1300, **SE),
 W("The Giant Mushroom Forest", "region", "glow_marsh|bloom_thicket", 1300, 0, "You are the small thing here.", biome="mushroom_forest"),
 W("The Glowing Jungle", "region", "glow_marsh|crimson_grove", 1100, 0, "It lights up when you step on it.", biome="mushroom_forest"),
 W("The Glass-Leaf Wood", "region", "crystal_fields|goldleaf_forest", 900, 0, "The wind sounds like somebody washing up.", biome="glassleaf_wood"),
 W("The Purple Swamp", "region", "bloom_thicket|glow_marsh", 900, 0, "Roots like fingers, water like wine.", biome="purple_swamp"),
 W("The Lantern Meadow", "region", "amber_plains", 800, 0, "Someone left all the lights on.", biome="lantern_meadow"),
 W("The Red Canopy", "region", "crimson_grove", 1600, 0, "The rain here falls through red."),
 W("The Blue Moss", "region", "sky_isles|goldleaf_forest", 800, 0, "Soft, blue and a little too quiet.", biome="blue_moss"),
 W("The Blackwood", "region", "bloom_thicket|goldleaf_forest", 1000, 0, "Dark at noon.", biome="blackwood"),
 W("The Petrified Forest", "region", "rust_desert|mesa_lands", 1000, 0, "It was a forest. It is still standing.", biome="petrified_forest"),
 W("The Giant Crystal Caves", "cavern", "crystal_fields", 66, 26, "Every wall is a window.", y=50, a="deep_violet", c="lumite_crystal"),
 W("The Hidden Lake", "cavern", "amber_plains", 64, 22, "A lake that has never seen the sky.", y=46, a="hexstone", b="water", c="amber_crystal"),
 W("The Underground River", "cavern", "goldleaf_forest", 58, 20, "It goes somewhere. Nobody has followed it.", y=42, a="violet_stone", b="water", c="azure_crystal"),
 W("The Glowing Lake", "cavern", "glow_marsh", 60, 24, "The water is awake.", y=44, a="glow_coral", b="water", c="azure_crystal"),
 W("The Great Cavern", "cavern", "mesa_lands", 72, 30, "You could keep a city down here.", y=52, a="rust_rock", c="amber_crystal"),
 W("The Lava Tunnels", "cavern", "hex_barrens", 60, 20, "Mind the bright bits.", y=36, a="hexstone", b="magma_rock", c="amber_crystal"),
 W("The Impact Basin", "crater", "rust_desert|amber_plains", 420, 74, "Something came down hard.", sharp=True, a="plum_rock"),
 W("The Quiet Crater", "crater", "mesa_lands", 230, 62, "There is something in the middle.", a="hexstone"),
 W("The Metal Mountain", "peak", "violet_highlands|mesa_lands", 360, 104, "Compasses give up here.", biome="copper_highlands"),
 W("The Great Arch", "arch", "mesa_lands|rust_desert", 60, 92, "A door, with no wall.", **N),
 W("The Horizon", "table", "violet_highlands|mesa_lands", 260, 88, "Two moons rise. Sit down for this."),
 W("The Seven Falls", "falls", "goldleaf_forest|crimson_grove", 250, 80, "Amber leaves, white water.", **E),
 W("The Ember Peak", "volcano", "hex_barrens|rust_desert", 300, 124, "It mutters.", biome="ember_fields"),
]
LUNA = [
 W("Sea of Tranquility", "region", (8.5, 31.4), 1900, 0, "The first footprints are still here.", biome="moon_seas"),
 W("Oceanus Procellarum", "region", (18.4, -57.4), 5000, 0, "An ocean of storms, and not a breath of wind.", biome="moon_seas"),
 W("Mare Imbrium", "region", (32.8, -15.6), 2500, 0, "The sea of rains. It has never rained.", biome="moon_seas"),
 W("Mare Serenitatis", "region", (28, 17.5), 1500, 0, "Serene is one word for it.", biome="moon_seas"),
 W("Mare Crisium", "region", (17, 59.1), 1000, 0, "A round, dark thought.", biome="moon_seas"),
 W("Mare Nubium", "region", (-21.3, -16.6), 1500, 0, "Sea of clouds. Bring your own.", biome="moon_seas"),
 W("Mare Fecunditatis", "region", (-7.8, 51.3), 1900, 0, "The sea of plenty, plenty of dust.", biome="moon_seas"),
 W("Mare Nectaris", "region", (-15.2, 35.5), 700, 0, "Sweet name, dry place.", biome="moon_seas"),
 W("Mare Humorum", "region", (-24.4, -38.6), 850, 0, "Small, dark and moody.", biome="moon_seas"),
 W("Mare Frigoris", "region", (56, 1.4), 1500, 0, "The sea of cold tells the truth.", biome="moon_seas"),
 W("Tycho Crater", "crater", (-43.3, -11.4), 420, 84, "Its rays reach half way round the moon.", sharp=True, biome="silver_fields"),
 W("Copernicus Crater", "crater", (9.6, -20.1), 440, 80, "Terraces like an amphitheatre for giants.", sharp=True, biome="silver_fields"),
 W("Plato Crater", "crater", (51.6, -9.4), 460, 40, "A dark lake of stone.", a="moon_basalt"),
 W("Aristarchus Plateau", "table", (24, -48), 520, 46, "The brightest place on a grey world.", biome="silver_fields"),
 W("Clavius Crater", "crater", (-58.4, -14.4), 640, 74, "A crater with craters in it."),
 W("Kepler Crater", "crater", (8.1, -38), 250, 66, "Small, sharp and splashed with light.", sharp=True, biome="silver_fields"),
 W("Gassendi Crater", "crater", (-17.6, -40.1), 400, 50, "The floor is cracked like old paint."),
 W("Eratosthenes Crater", "crater", (14.5, -11.3), 270, 70, "The full stop at the end of a mountain range.", sharp=True),
 W("Vallis Schroteri", "rift", (26.2, -50.8), 110, 70, "The widest road no one ever drove.", len=900, **NE),
 W("Vallis Alpes", "rift", (48.5, 3.2), 120, 60, "A cut through the mountains, clean as a ruler.", len=700, **E),
 W("Montes Apenninus", "region", (18.9, -3.7), 1100, 0, "Mountains with no snow and no sound.", biome="silent_mountains"),
 W("The Silver Horizon", "table", (-30, 75), 420, 70, "Every star, and all of them sharp."),
 W("The Black Basin", "crater", (-52, 130), 520, 100, "The sun has never been to the bottom.", a="dark_dust"),
 W("Crystal Regolith Fields", "region", (5, 100), 900, 0, "The dust glitters back at you.", biome="helion_basin"),
 W("The Eternal Shadow", "crater", (-84, 20), 520, 90, "Colder than the space between planets.", biome="shadow_ice", a="blue_ice"),
 W("The Blue Glass Fields", "region", (-12, 150), 800, 0, "A sea of glass, made in one second.", biome="glass_fields"),
 W("The Broken Rim", "crater", (30, 125), 500, 70, "Half a crater, and a landslide.", biome="silent_mountains"),
 W("The Lunar Canyon", "rift", (-5, -105), 170, 110, "It takes a dropped stone a while.", len=1700, **SE),
 W("The White Highlands", "region", (60, 120), 1700, 0, "Old, bright and full of holes.", biome="silver_fields"),
 W("The Great Lunar Arch", "arch", (-8, 85), 62, 96, "In this gravity, stone gets ideas.", y=2, **N),
 W("The Dust Sea", "region", (-35, -90), 1700, 0, "It has waves. They have never moved.", biome="dust_sea"),
 W("The Frozen Reservoir", "cavern", (-86, 100), 60, 22, "Water, kept in the dark for later.", y=46, a="blue_ice", b="clear_ice", c="frost_crystal"),
 W("The Lava Cathedral", "cavern", (14, -57), 74, 34, "Lava built it, and left by the back door.", y=52, a="moon_basalt", c="helion_crystal"),
 W("Marius Hills Lava Tube", "cavern", (13, -52), 56, 20, "A tunnel big enough for a town.", y=48, a="moon_basalt"),
 W("The Giant Cavern", "cavern", (-20, 60), 66, 28, "Your torch does not reach the other side.", y=50, a="moonstone", c="helion_crystal"),
 W("The Observatory Ridge", "peak", (12, 170), 420, 90, "A quiet place to listen from.", biome="silent_mountains"),
 W("The Far-Side Valley", "rift", (-28, 175), 320, 80, "Earth has never seen this.", len=1200, **NE),
 W("The Meteor Shower Basin", "spires", (-48, 60), 420, 34, "Do not stand here on the wrong night.", a="dark_dust"),
 W("Relay Mountain", "peak", (40, -120), 380, 100, "High enough to call home from.", biome="silent_mountains"),
 W("Mare Orientale", "crater", (-19.4, -92.8), 1050, 90, "A bullseye the size of a country.", a="moon_basalt", sharp=True),
]
MIREL = [
 W("The Great Glacier", "region", "ice_flats", 2600, 0, "It is moving. Give it a thousand years.", biome="glacier"),
 W("The Frozen Expanse", "region", "ice_flats|snow_dunes", 2400, 0, "White, then more white."),
 W("The Blue Ice Sea", "lake", "ice_flats", 900, 0, "A sea that stopped in the middle of a wave.", c="clear_ice", b="blue_ice"),
 W("The Crystal Highlands", "region", "frost_spires", 1500, 0, "The hills have edges.", biome="aurora_gardens"),
 W("The Shattered Plains", "region", "crevasse_fields", 1900, 0, "Step where it is white. Not where it is blue."),
 W("The Southern Basin", "crater", "ice_flats|snow_dunes", 560, 72, "All the snow ends up here.", a="blue_ice"),
 W("The White Mountains", "region", "frost_spires|snow_dunes", 1600, 0, "Nothing has ever climbed these.", biome="white_mountains"),
 W("The Frozen Canyon", "rift", "ice_flats", 170, 110, "Blue walls, a mile of them.", len=1500, a="clear_ice", **E),
 W("The Great Ice Wall", "table", "ice_flats|crevasse_fields", 760, 84, "It simply stops you.", biome="glacier"),
 W("The Sapphire Plateau", "table", "ice_flats", 420, 58, "Polished by nothing but time.", biome="glacier"),
 W("The Deep Freeze Basin", "crater", "snow_dunes", 420, 96, "The cold rolls downhill and waits.", a="clear_ice"),
 W("The Crystal Spire Fields", "spires", "frost_spires", 520, 140, "Winter, sharpened.", sharp=True, a="blue_ice"),
 W("The Broken Ice Valley", "rift", "crevasse_fields", 260, 80, "Somebody dropped it.", len=900, **NE),
 W("The Polar Rift", "rift", "crevasse_fields|frost_spires", 120, 130, "It goes down further than light does.", len=2000, a="azure_crystal", **SE),
 W("The White Desert", "region", "snow_dunes", 2000, 0, "Dunes, but they squeak."),
 W("The Frozen Meteor Basin", "crater", "ice_flats", 330, 60, "It came in hot. Look at it now.", sharp=True, a="rime_rock"),
 W("The Singing Glacier", "spires", "ice_flats|frost_spires", 300, 110, "Listen.", sharp=True, a="clear_ice", biome="glacier"),
 W("The Blue Cathedral", "cavern", "frost_spires", 74, 36, "Light comes down blue, and slowly.", y=54, a="blue_ice", c="azure_crystal"),
 W("The Twin Ice Spires", "peak", "frost_spires|ice_flats", 150, 112, "Two of them. They lean together.", twin=230),
 W("The Glass Mountains", "region", "frost_spires", 1100, 0, "You can see the far side, through the near side.", biome="glass_peaks"),
 W("The Aurora Basin", "region", "ice_flats", 900, 0, "The sky comes down here to grow.", biome="aurora_gardens"),
 W("The Frozen Forest", "region", "snow_dunes|ice_flats", 900, 0, "Trees, or something that remembered trees.", biome="frozen_forest"),
 W("The Deep Blue Rift", "rift", "ice_flats", 200, 120, "Do not lean over. All right, lean a little.", len=1100, a="clear_ice", **E),
 W("The Giant Ice Arch", "arch", "ice_flats|crevasse_fields", 60, 96, "The wind made it, back when there was wind.", y=1, **N),
 W("The Hollow Mountain", "peak", "frost_spires", 340, 108, "Knock. It answers.", under=dict(r=56, h=24, y=56, a="rime_rock", c="frost_crystal")),
 W("The Ice Mirror", "lake", "ice_flats", 420, 0, "There are two of you now.", c="clear_ice", b="packed_snow"),
 W("The Blue Garden", "cavern", "snow_dunes", 62, 24, "Something is growing, and it is not cold.", y=46, a="glow_coral", b="water", c="azure_crystal"),
 W("The Blue Abyss", "cavern", "ice_flats", 78, 38, "An ocean, kept under the floor.", y=44, a="blue_ice", b="water", flood=True),
 W("The Submerged Crystal Forest", "cavern", "crevasse_fields", 66, 28, "Crystals, standing in black water.", y=42, a="rime_rock", b="water", c="frost_crystal"),
 W("The Blackwater Caverns", "cavern", "ice_flats", 58, 22, "It is only dark. Probably.", y=38, a="rime_rock", b="water"),
 W("The Ancient Ice Cathedral", "cavern", "frost_spires|ice_flats", 70, 34, "Pillars nobody carved.", y=52, a="clear_ice", c="frost_crystal"),
 W("The Thermal Lake", "cavern", "snow_dunes|crevasse_fields", 56, 20, "Warm water. On this moon!", y=34, a="glow_coral", b="water", c="amber_crystal"),
 W("The Mineral Cathedral", "cavern", "frost_spires", 60, 28, "Every colour the surface refused.", y=46, a="amethyst_crystal", c="azure_crystal"),
 W("The Great Subglacial Cavern", "cavern", "ice_flats", 82, 36, "The ice above you is older than walking.", y=50, a="blue_ice", c="frost_crystal"),
 W("The Shattered Ridge", "region", "crevasse_fields|frost_spires", 900, 0, "The moon cracked, and healed badly.", biome="white_mountains"),
]
ASHKA = [
 W("The Great Caldera", "crater", "ember_rifts|cinder_cones", 760, 100, "The lid came off, a long time ago.", a="magma_rock", biome="ember_rifts"),
 W("The Ember Mountains", "region", "cinder_cones", 1900, 0, "They glow a little, from the inside.", biome="ember_mountains"),
 W("The Blackstone Plateau", "table", "basalt_columns", 620, 66, "Flat, black and warm as a stove."),
 W("The Molten Valley", "rift", "ember_rifts", 200, 90, "The river here is not water.", len=1700, a="magma_rock", **E),
 W("The Obsidian Sea", "lake", "obsidian_flats", 900, 0, "Waves of black glass.", c="obsidian", b="basalt"),
 W("The Crimson Rift", "rift", "ember_rifts|ash_plains", 130, 130, "The moon's own wound.", len=2200, a="magma_rock", **SE),
 W("The Ashen Highlands", "region", "ash_plains", 1900, 0, "Grey hills under a red sky.", biome="ash_highlands"),
 W("The Sulfur Plains", "region", "ash_plains|cinder_cones", 1300, 0, "Yellow as a warning.", biome="sulfur_plains"),
 W("The Burning Canyon", "rift", "basalt_columns|ember_rifts", 150, 100, "Walk along the top.", len=1200, a="magma_rock", **NE),
 W("The Volcanic Crown", "volcano", "cinder_cones", 430, 150, "The tallest temper on Ashka."),
 W("The Shattered Caldera", "crater", "cinder_cones|ember_rifts", 480, 90, "It blew out sideways.", a="lava_crust", sharp=True),
 W("The Lava Fields", "region", "ember_rifts", 1600, 0, "Dry land, in places."),
 W("The Black Glass Desert", "region", "obsidian_flats", 1700, 0, "Every step crunches."),
 W("The Geothermal Basin", "springs", "ash_plains", 360, 0, "Everything hisses at you.", a="sulfur_block", b="lava_crust", c="magma_rock"),
 W("The Magma River", "rift", "ash_plains|ember_rifts", 80, 40, "Slow, bright and in no hurry.", len=2400, a="magma_rock", **E),
 W("The Crystal Volcanoes", "volcano", "cinder_cones|obsidian_flats", 260, 118, "It threw up jewels.", biome="violet_veins"),
 W("The Ashfall Basin", "crater", "ash_plains", 520, 60, "It snows here. Sort of.", a="ash"),
 W("The Eternal Flame", "volcano", "ember_rifts", 210, 112, "It was burning before you had a name."),
 W("The Black Horizon", "region", "obsidian_flats|basalt_columns", 1200, 0, "Sky and ground, the same dark glass.", biome="obsidian_flats"),
 W("The Crimson Cathedral", "arch", "ember_rifts|basalt_columns", 62, 98, "Stand under it. Feel the heat.", y=3, **N),
 W("The Burning Spires", "spires", "ember_rifts", 420, 124, "Needles with fire at their feet.", sharp=True, a="lava_crust"),
 W("The Purple Mountains", "region", "basalt_columns|obsidian_flats", 1300, 0, "Violet, all the way through.", biome="violet_veins"),
 W("The Lava Mirror", "lake", "ember_rifts|ash_plains", 460, 0, "So still that it looks solid. It is, mostly.", c="magma_rock", b="basalt"),
 W("The Broken Volcano", "volcano", "cinder_cones", 330, 104, "Half of it is somewhere else."),
 W("The Ancient Impact Crater", "crater", "ash_plains|obsidian_flats", 600, 84, "Even fire gets hit sometimes.", sharp=True, a="obsidian"),
 W("The Molten Archipelago", "lake", "ember_rifts", 700, 0, "Islands, in the wrong kind of sea.", c="magma_rock", b="lava_crust"),
 W("The Red Glass Plains", "region", "obsidian_flats|ash_plains", 900, 0, "Red light, through red glass.", biome="red_glass_plains"),
 W("The Firefall Cliffs", "falls", "ember_rifts|cinder_cones", 220, 92, "It pours, and it never cools.", b="magma_rock", biome="ember_rifts", **E),
 W("The Sulfur Lake", "lake", "ash_plains", 380, 0, "Do not taste it.", c="sulfur_block", b="ash_rock"),
 W("The Giant Obsidian Pillars", "spires", "obsidian_flats", 380, 138, "Somebody's chess set.", a="obsidian"),
 W("The Shattered Core", "rift", "basalt_columns|ember_rifts", 320, 150, "You can see where the moon almost ended.", len=1500, a="magma_rock", **NE),
 W("The Obsidian Cathedral", "cavern", "obsidian_flats", 72, 34, "Black walls, violet echoes.", y=52, a="obsidian", c="amethyst_crystal"),
 W("The Molten Caverns", "cavern", "ember_rifts", 66, 24, "The floor is exactly what you think it is.", y=36, a="lava_crust", b="magma_rock"),
 W("The Purple Crystal Network", "cavern", "basalt_columns", 64, 26, "Crystals, room after room.", y=48, a="basalt", c="amethyst_crystal"),
 W("The Underground Lava Ocean", "cavern", "ash_plains|ember_rifts", 88, 34, "A sea with its own light.", y=34, a="basalt", b="magma_rock"),
 W("The Blackstone Labyrinth", "cavern", "basalt_columns", 60, 18, "Left. No, left.", y=44, a="moon_basalt"),
 W("The Hollow Volcano", "volcano", "cinder_cones", 320, 124, "Empty, for now.", under=dict(r=62, h=26, y=44, a="lava_crust", b="magma_rock", c="amber_crystal")),
 W("The Red Glass Caves", "cavern", "ash_plains|obsidian_flats", 56, 22, "Like standing inside a lantern.", y=46, a="red_glass", c="amber_crystal"),
 W("The Great Basalt Chamber", "cavern", "basalt_columns|obsidian_flats", 80, 36, "Six-sided, floor to roof.", y=50, a="basalt", c="amber_crystal"),
]
ALL = dict(earth=EARTH, oruna=ORUNA, luna=LUNA, ashka=ASHKA, mirel=MIREL)


def place(planets, out):
    """Turns the rows into positions. Same rows, same result."""
    import json, math
    import numpy as np
    from PIL import Image
    sites = json.load(open(f"{out}/crash_sites.json"))["sites"]
    res = []
    for p in planets:
        if p["id"] not in ALL: continue
        w, d = p["width"], p["depth"]
        bm = None
        if p.get("biome_map"):
            im = np.array(Image.open(f"{out}/../maps/{p['biome_map']}").convert("RGB")).astype(int)
            code = im[..., 0] * 65536 + im[..., 1] * 256 + im[..., 2]
            bm = {b["id"]: code == int(b["map_color"][1:], 16) for b in p["biomes"]}
        taken = [(s["u"] * w, s["v"] * d, 700) for s in sites.get(p["id"], [])]
        rng = np.random.default_rng(len(p["id"]) * 977 + w)
        def far(x, z, r):
            m = 1e9
            for a, b, q in taken:
                dx = abs(a - x); dx = min(dx, w - dx)
                m = min(m, math.hypot(dx, z - b) - q - r)
            return m
        rows = ALL[p["id"]]
        for row in [r for r in rows if isinstance(r["where"], tuple)]: # fixed ones first
            la, lo = row["where"]
            row["x"], row["z"] = int((lo + 180) / 360 * w) % w, int(np.clip((90 - la) / 180 * d, 300, d - 300))
            taken.append((row["x"], row["z"], row.get("len", 0) or row["r"] * (.5 if row["kind"] == "region" else 1)))
        for row in [r for r in rows if "x" not in r]:
            r = row.get("len", 0) or row["r"]
            if bm is not None:
                ok = np.zeros_like(next(iter(bm.values())))
                for b in row["where"].split("|"): ok = ok | bm[b]
                ys, xs = np.nonzero(ok); k = max(1, int(r / w * ok.shape[1] * .5))
                # prefer the inside of large areas
                pad = np.pad(ok, ((k, k), (0, 0)))
                inside = (np.roll(ok, k, 1) & np.roll(ok, -k, 1) & pad[2 * k:, :] & pad[:-2 * k, :])[ys, xs]
                if inside.sum() > 50: ys, xs = ys[inside], xs[inside]
                pick = rng.integers(0, len(ys), 400)
                cand = [((xs[i] + .5) / ok.shape[1] * w, (ys[i] + .5) / ok.shape[0] * d) for i in pick]
            else: cand = [(rng.random() * w, (.08 + .84 * rng.random()) * d) for _ in range(400)]
            x, z = max(cand, key=lambda c: min(far(*c, r), 6000) - (0 if r + 600 < c[1] < d - r - 600 else 1e6))
            row["x"], row["z"] = int(x), int(z)
            taken.append((row["x"], row["z"], r))
        for row in rows:
            e = dict(id=p["id"] + "_" + "".join(c if c.isalnum() else "_" for c in row["name"].lower().replace("'", "")).strip("_"), name=row["name"], planet=p["id"], natural=True, **{k: v for k, v in row.items() if k not in ("name", "where", "twin", "under", "plateau", "sea", "flood") and v != ""})
            if row.get("plateau"): e["y"] = row["plateau"]
            if row.get("sea") or row.get("flood"): e["sharp"] = True
            if row["kind"] in ("rift",) and "ux" not in e: e.update(E)
            res.append(e)
            if "twin" in row: res.append(dict(e, id=e["id"] + "_2", hidden=True, x=int(e["x"] - row["twin"] * e.get("uz", .7071)) % w, z=int(e["z"] + row["twin"] * e.get("ux", .7071))))
            if "under" in row: res.append(dict(id=e["id"] + "_inside", name=e["name"], planet=p["id"], natural=True, hidden=True, kind="cavern", x=e["x"], z=e["z"], text="", **row["under"]))
    return res
