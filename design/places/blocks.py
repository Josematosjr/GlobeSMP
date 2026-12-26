#!/usr/bin/env python3
"""Building blocks for ruins, towns and landmarks. Writes game/project/data/blocks.places.json.
Ids are forever. Patterns are drawn in tex.gd and tex_places.gd."""
import json, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/project/data/blocks.places.json")
B = []


def add(id, name, color, pattern, hard=1.8, tool="pickaxe", tier=1, light=0, clear=False, shape="cube", solid=True, **more):
    B.append({"id": id, "name": name, "color": color, "pattern": pattern, "shape": shape, "solid": solid, "transparent": clear,
              "light": light, "hardness": hard, "tool": tool, "tier": tier, "drops": [{"item": id, "count": 1, "chance": 1.0}], **more})


# cities
add("old_concrete", "Old Concrete", "#97958f", "slab")
add("dark_concrete", "Dark Concrete", "#64656c", "slab")
add("mossy_concrete", "Mossy Concrete", "#97958f", "slab", moss="#5e7f3c")
add("asphalt", "Cracked Asphalt", "#43454b", "asphalt")
add("asphalt_line", "Painted Asphalt", "#43454b", "asphalt_line", line="#d8b64a")
add("pavement", "Pavement", "#a09d96", "paving")
add("mossy_pavement", "Mossy Pavement", "#a09d96", "paving", moss="#6b8a45")
add("office_window", "Office Window", "#2c3d50", "window", 0.6, None, 0, frame="#85837e")
add("office_window_lit", "Lit Office Window", "#ffc46b", "window", 0.6, None, 0, light=9, frame="#85837e")
add("tower_glass", "Tower Glass", "#3f617c", "window", 0.6, None, 0, frame="#4c5560")
add("tower_glass_lit", "Lit Tower Glass", "#ffd08a", "window", 0.6, None, 0, light=9, frame="#4c5560")
add("cottage_window", "Cottage Window", "#3a4a58", "pane", 0.6, None, 0, frame="#6a4a30")
add("cottage_window_lit", "Lit Cottage Window", "#ffc46b", "pane", 0.6, None, 0, light=11, frame="#6a4a30")
# old stone
add("travertine", "Travertine", "#cdb794", "ashlar")
add("worn_travertine", "Worn Travertine", "#b59c7b", "ashlar")
add("mossy_travertine", "Mossy Travertine", "#bda683", "ashlar", moss="#66853f")
add("limestone_block", "Limestone Block", "#dfc894", "ashlar")
add("worn_limestone", "Worn Limestone", "#c9ae79", "ashlar")
add("rose_sandstone", "Rose Sandstone", "#c57f5c", "banded")
add("rose_carving", "Carved Rose Sandstone", "#d08f6b", "carved")
add("temple_stone", "Temple Stone", "#8b8578", "ashlar")
add("mossy_temple_stone", "Mossy Temple Stone", "#857f70", "ashlar", moss="#55793a")
add("temple_carving", "Temple Carving", "#958e7e", "carved")
add("grey_ashlar", "Granite Blocks", "#8f9296", "ashlar")
add("mossy_ashlar", "Mossy Granite Blocks", "#868a8c", "ashlar", moss="#5b7d3d")
add("white_marble", "White Marble", "#dcd6c8", "marble")
add("worn_marble", "Worn Marble", "#bfb7a6", "marble")
add("marble_inlay", "Marble Inlay", "#dcd6c8", "inlay", line="#8a4b3d")
add("gothic_stone", "Gothic Stone", "#c0b394", "ashlar")
add("gothic_tracery", "Gothic Tracery", "#c0b394", "carved")
add("red_brick_old", "Old Red Brick", "#7c4436", "brick")
add("mossy_brick_old", "Mossy Old Brick", "#74443a", "brick", moss="#5b7d3d")
# metal
add("green_copper", "Weathered Copper", "#74b39d", "sheet", 2.4, tier=2)
add("dark_green_copper", "Dark Weathered Copper", "#4f8c79", "sheet", 2.4, tier=2)
add("bridge_red", "Bridge Red Steel", "#b9402b", "sheet", 2.6, tier=2)
add("rusty_steel", "Rusty Steel", "#7f4b2f", "rust", 2.4, tier=2)
add("old_steel", "Old Steel", "#565c66", "sheet", 2.6, tier=2)
add("white_steel", "Painted Steel", "#d5d8da", "sheet", 2.6, tier=2)
add("girder_brown", "Iron Lattice", "#7a5a43", "lattice", 2.2, tier=2, clear=True)
add("girder_red", "Red Lattice", "#b9402b", "lattice", 2.2, tier=2, clear=True)
add("girder_steel", "Steel Lattice", "#7b828c", "lattice", 2.2, tier=2, clear=True)
add("container_red", "Red Container", "#a8402f", "ribbed", 2.0)
add("container_blue", "Blue Container", "#2f5f8f", "ribbed", 2.0)
add("container_green", "Green Container", "#3f7350", "ribbed", 2.0)
add("container_yellow", "Yellow Container", "#c9962f", "ribbed", 2.0)
add("solar_glass", "Solar Panel", "#22366b", "solar", 0.8, tier=0, line="#7f93b8")
add("hazard_stripe", "Hazard Stripes", "#d9a92c", "hazard", 2.0, line="#2c2c30")
# towns
add("roof_tile_red", "Red Roof Tiles", "#ad4a31", "tiles", 1.4)
add("roof_tile_brown", "Brown Roof Tiles", "#77492f", "tiles", 1.4)
add("roof_slate", "Slate Roof", "#4c5464", "tiles", 1.4)
add("roof_thatch", "Thatch", "#b89552", "thatch", 0.6, "axe", 0)
add("plaster_white", "White Plaster", "#ddd5c4", "plaster", 1.2)
add("plaster_cream", "Cream Plaster", "#e2cda0", "plaster", 1.2)
add("plaster_ochre", "Ochre Plaster", "#d3965a", "plaster", 1.2)
add("plaster_rose", "Rose Plaster", "#d49a8c", "plaster", 1.2)
add("plaster_blue", "Blue Plaster", "#7fa8c4", "plaster", 1.2)
add("mud_plaster", "Mud Plaster", "#b88a5d", "plaster", 1.0)
add("timber_frame", "Timber Frame", "#ddd2ba", "timber", 1.2, "axe", 0, line="#5a3d28")
add("red_lacquer", "Red Lacquer Wood", "#a5312a", "planks", 1.2, "axe", 0)
add("painted_red_planks", "Barn Planks", "#93382c", "planks", 1.2, "axe", 0)
add("dark_beam", "Dark Beam", "#4b3526", "planks", 1.4, "axe", 0)
add("driftwood", "Driftwood Planks", "#8c8071", "planks", 1.2, "axe", 0)
add("awning_red", "Red Striped Awning", "#c33d38", "awning", 0.4, None, 0, line="#efe8da")
add("awning_blue", "Blue Striped Awning", "#345f9a", "awning", 0.4, None, 0, line="#efe8da")
add("paper_lantern", "Paper Lantern", "#ff7a4a", "lantern", 0.4, None, 0, light=13)
add("street_lantern", "Street Lantern", "#ffc46b", "lantern", 0.6, None, 0, light=14)
add("hay_bale", "Hay Bale", "#d2ab4c", "thatch", 0.5, None, 0)
# second planet and moons
add("violet_polished", "Polished Violet Stone", "#7a62a0", "ashlar")
add("crimson_bricks", "Shell Bricks", "#a63a4e", "brick")
add("crimson_polished", "Polished Shell", "#b8485a", "ashlar")
add("black_iron", "Black Iron", "#2f2e36", "sheet", 2.6, tier=2)
add("frost_glass", "Frost Glass", "#9fe4ff", "glass", 0.4, None, 0, clear=True)
# growing over it all
add("ivy_block", "Ivy", "#4c7d37", "leaves", 0.2, None, 0, clear=True)
add("moss_block", "Moss", "#50692f", "noise", 0.4, "shovel", 0)
add("hanging_vines", "Hanging Vines", "#4f8238", "vines", 0, None, 0, clear=True, shape="cross", solid=False)

if __name__ == "__main__":
    json.dump({"version": 1, "blocks": B}, open(OUT, "w"), separators=(",", ":"), sort_keys=True)
    print(len(B), "blocks")
