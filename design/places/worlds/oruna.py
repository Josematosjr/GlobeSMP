"""Built places of Oruna, first set. The drawings are in _oruna_old.py (Domewrights) and _oruna_new.py (the Namers)."""
from worlds._fit import fit
from worlds import _oruna_old as old, _oruna_new as new

fit("oruna_silent_gate", "The Silent Gate", "oruna", 226964, 20318, old.silent_gate(), "ruin",
    "A ring on the shore that frames the moons. Whatever it opened to, it is closed.",
    chests=[((34, 1, 8), "ancient", "chest"), ((-34, 1, 8), "ruin_common", "crate")])
fit("oruna_first_landing", "First Landing", "oruna", 308252, 19130, new.first_landing(), "town",
    "The first town of the Namers. Their ship never left, so it became the town hall.", lights=3,
    chests=[((0, 1, -2), "settlement", "chest"), ((-44, 1, 10), "settlement", "crate"), ((36, 1, 6), "city", "crate"),
            ((45, 1, 42), "farm", "crate"), ((-14, 1, -40), "farm", "crate"), ((16, 1, -38), "industrial", "chest")])
fit("oruna_broken_crown", "The Broken Crown", "oruna", 61819, 81204, old.broken_crown(), "ruin",
    "Eleven arms around a hilltop. They held a dome, and no one has found the rest of it.", edge=34,
    chests=[((8, -6, 0), "ancient", "chest"), ((-40, 1, 6), "ruin_common", "chest")])
fit("oruna_sunken_city", "The Sunken City", "oruna", 89893, 113386, old.sunken_city(), "underwater",
    "The sea came later. One dome still holds the air of the people who built it.", lights=1, sit="floor", pad_y=54, flags="seabed", edge=60, wet=True,
    chests=[((0, 1, 8), "undersea", "vault"), ((31, 1, -14), "undersea", "chest"), ((-52, 1, 38), "undersea", "chest"), ((62, 1, 16), "ancient", "chest"), ((4, 1, -60), "undersea", "crate")])
fit("oruna_violet_deep", "Violet Deep", "oruna", 235906, 63814, new.terrace_mine(), "mine",
    "They followed the light down in steps. The pit is shaped like greed: wide at first, then narrow.", lights=1,
    chests=[((-60, 1, -8), "industrial", "chest"), ((54, -17, 0), "industrial", "chest"), ((-52, -23, 4), "industrial", "crate"), ((66, 1, -30), "settlement", "crate")])
