"""Built places of Luna, first set: the Quiet Works, where Meridian Station was made. Drawings in _luna.py."""
from worlds._fit import fit
from worlds import _luna as d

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
