"""Built places of Mirel, first set: the Listeners, last of the Namers, who came to the ice because it sings. Drawings in _mirel.py."""
from worlds._fit import fit
from worlds import _mirel as d

fit("mirel_bluehaven", "Bluehaven", "mirel", 41753, 19543, d.bluehaven(), "settlement",
    "The village of the Listeners. The doors have felt on them, so the ice can be heard.", lights=3,
    chests=[((-6, 3, -40), "settlement", "chest"), ((44, 1, 38), "farm", "crate"), ((30, 2, 14), "settlement", "crate")])
fit("mirel_listening_horns", "The Listening Horns", "mirel", 7682, 16247, d.listening_horns(), "monument",
    "Eleven horns in the ice, and one seat. Wait for the wind, and the ground answers.",
    chests=[((-4, 1, 36), "science", "chest")])
fit("mirel_quiet_dome", "The Quiet Dome", "mirel", 23950, 21860, d.quiet_dome(), "underground",
    "Under the ice something keeps time. They built a room to count it.", lights=1,
    chests=[((8, -45, 8), "science", "vault"), ((-10, -45, -4), "science", "crate")])
fit("mirel_ilvani_wreck", "The Frozen Ship", "mirel", 51312, 21017, d.frozen_ship(), "wreck",
    "The letters on the hull are Ilvani. No ship left Ilvane before yours.",
    chests=[((0, 2, 0), "shipwreck", "chest"), ((-30, 1, 0), "shipwreck", "chest"), ((-5, 1, 26), "settlement", "crate")])
