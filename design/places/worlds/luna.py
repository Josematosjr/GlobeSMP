"""Built places of Luna, first set: the Quiet Works, where Meridian Station was made. Drawings in _luna.py."""
from worlds._fit import fit
from worlds import _luna as d, _luna2 as e, _luna3 as f

fit("luna_tranquility_base", "Tranquility Base", "luna", 46108, 18787, d.tranquility_base(), "settlement",
    "The heart of the Quiet Works. Every chair faces Earth.", lights=2,
    chests=[((0, 1, 6), "science", "chest"), ((50, 1, 8), "industrial", "chest"), ((-52, 1, 0), "farm", "crate"), ((-34, 1, 38), "settlement", "crate"), ((0, 1, -39), "science", "crate")])
fit("luna_first_steps", "First Steps", "luna", 44565, 19565, d.first_steps(), "monument",
    "Somebody was here long before the Namers, and they came from Earth.")
fit("luna_helion_field", "Helion Field", "luna", 24684, 16763, d.helion_field(), "industrial",
    "The harvester stopped in the middle of a row. Its log ends with one word: enough.", lights=1,
    chests=[((20, 4, -6), "industrial", "chest"), ((66, 1, 20), "industrial", "crate")])
fit("luna_unlit_door", "The Unlit Door", "luna", 65114, 7962, d.unlit_door(), "underground",
    "The dig that ended everything. They found a door under the dust, older than the dust.",
    chests=[((0, -53, -10), "ancient", "vault"), ((-15, -53, 7), "science", "chest"), ((-34, 1, -30), "science", "crate")])

# ---- second set
fit("luna_quiet_dish", "The Quiet Dish", "luna", 76543, 25180, e.quiet_dish(), "industrial",
    "On the side that never sees Earth. They wanted to hear something else for once.", lights=1,
    chests=[((8, 2, 56), "science", "chest")])
fit("luna_underlight", "Underlight", "luna", 28781, 15912, e.underlight(), "settlement",
    "A street under forty blocks of stone, with a sky made of lamps.", lights=1,
    chests=[((-57, -39, -24), "settlement", "crate"), ((34, -39, 25), "settlement", "crate"), ((60, -39, 24), "science", "chest"), ((-18, -39, -24), "industrial", "crate")])
fit("luna_boneyard", "The Boneyard", "luna", 51949, 16754, e.boneyard(), "industrial",
    "Ships that came home and were never fixed. Every piece has a number.", lights=1,
    chests=[((-48, 2, -26), "shipwreck", "chest"), ((40, 1, -34), "science", "crate"), ((-8, 1, 46), "industrial", "crate")])
fit("luna_last_light", "Last Light", "luna", 43764, 39271, e.last_light(), "industrial",
    "The sun never climbs over the rim here, so they built something tall enough to reach it.", lights=2,
    chests=[((-26, -16, -16), "science", "chest"), ((-6, 1, 6), "farm", "crate")])
fit("luna_long_throw", "The Long Throw", "luna", 47765, 23112, f.long_throw(), "industrial",
    "No engine and no fuel: a sled on magnets, and at the end of the track nothing but sky.", lights=2,
    chests=[((-26, 1, -18), "science", "chest"), ((82, 55, 1), "industrial", "crate"), ((-58, 1, 20), "industrial", "crate")])
fit("luna_small_garden", "The Small Garden", "luna", 45486, 17401, f.small_garden(), "monument",
    "Twenty-four stones for the first crew who stayed. The last one has no name on it.", lights=1)
