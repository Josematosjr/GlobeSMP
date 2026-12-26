"""Built places of Oruna, first set. The drawings are in _oruna_old.py (Domewrights) and _oruna_new.py (the Namers)."""
from worlds._fit import fit
from worlds import _oruna_old as old, _oruna_new as new, _oruna_old2 as old2, _oruna_new2 as new2, _oruna3 as f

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

# ---- second set
fit("oruna_silent_colossus", "The Silent Colossus", "oruna", 220738, 137206, old2.silent_colossus(), "ruin",
    "It sits with a bowl in its lap and waits for the moons. The bowl has never been empty.", edge=34,
    chests=[((6, 6, -14), "ancient", "chest"), ((-30, 3, 14), "ruin_common", "crate")])
fit("oruna_sky_chambers", "The Sky Chambers", "oruna", 26206, 49347, old2.sky_chambers(), "ruin",
    "Three rooms on rocks that never came down. After the stair you have to trust the bridges.",
    chests=[((16, 43, -8), "ruin_common", "crate"), ((-20, 51, -18), "ancient", "chest"), ((-26, 60, 18), "ancient", "chest")])
fit("oruna_lost_library", "The Lost Library", "oruna", 205029, 86561, old2.lost_library(), "underground",
    "You walk down along the shelves. Near the bottom the books are still blank.",
    chests=[((-34, -61, 0), "ancient", "vault"), ((0, -61, -16), "ancient", "chest"), ((19, -20, 0), "science", "crate")])
fit("oruna_amber_harbor", "Amber Harbor", "oruna", 309927, 45936, new2.amber_harbor(), "town",
    "Everything that ever left Oruna by sea left from here. Nobody remembers who feeds the light.", lights=3, turn=3, pad_y=98,
    pads=[(-36, -26, 40, 22), (0, -28, 40, 22), (36, -26, 40, 22), (-4, 18, 36, 8), (-42, 20, 20, 8), (36, 20, 20, 8)],
    chests=[((14, 38, 56), "shipwreck", "chest"), ((-34, 1, -20), "city", "chest"), ((25, 1, -20), "settlement", "crate"), ((8, 1, -20), "farm", "crate"), ((46, 1, -14), "city", "crate")])
fit("oruna_glasshouses", "The Glasshouses", "oruna", 242769, 19852, new2.glasshouses(), "settlement",
    "Bread for three worlds grew here. The harvest went on without anybody.", lights=2,
    chests=[((0, 1, -18), "farm", "chest"), ((-16, 1, -42), "farm", "crate"), ((11, 1, 38), "settlement", "crate")])
# moved after a release: the new id makes every save look for player builds at the new spot first (place_guard.gd)
fit("oruna_spiral_tower", "The Long Spiral", "oruna", 280660, 114765, f.long_spiral(), "ruin",
    "A shell as tall as a hill. The path winds up between its ribs to a light that nobody lit.",
    chests=[((8, 1, 7), "ancient", "chest"), ((-6, 67, 3), "ancient", "chest")])
fit("oruna_bottle_kilns", "The Bottle Kilns", "oruna", 299935, 30405, f.bottle_kilns(), "industrial",
    "Every window on Oruna was blown here. The shapes behind the shed are the ones nobody ordered.", lights=2,
    chests=[((14, 1, 4), "industrial", "chest"), ((17, 1, 34), "settlement", "crate"), ((-42, 1, 12), "settlement", "crate")])
