"""Built places of Mirel, first set: the Listeners, last of the Namers, who came to the ice because it sings. Drawings in _mirel.py."""
from worlds._fit import fit
from worlds import _mirel as d, _mirel2 as e, _mirel3 as f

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

# ---- second set
fit("mirel_warm_hollow", "The Warm Hollow", "mirel", 32666, 18213, e.warm_hollow(), "underground",
    "Forty blocks down the water is hot enough to bathe in. In the long dark most of the moon lived here.", lights=1,
    chests=[((25, -43, 9), "settlement", "crate"), ((-27, -43, 4), "settlement", "chest"), ((-16, -43, 22), "wild", "crate")])
fit("mirel_aurora_house", "Aurora House", "mirel", 42878, 2620, e.aurora_house(), "settlement",
    "They stopped listening for one season and looked up instead.", lights=2,
    chests=[((6, 25, 4), "science", "chest"), ((-34, 3, 12), "science", "crate"), ((6, 1, 34), "settlement", "crate")])
fit("mirel_drowned_choir", "The Drowned Choir", "mirel", 29106, 16351, e.drowned_choir(), "ruin",
    "Pipes of violet stone, standing in the lake since before it froze. Put your ear to one.", pads=[(0, 0, 32, 6)],
    chests=[((0, 2, -3), "ancient", "chest")])
fit("mirel_halfway_hut", "Halfway Hut", "mirel", 13904, 12797, e.halfway_hut(), "settlement",
    "A stove, a bed and a rope of flags. Leave one more log than you found.", lights=1)
fit("mirel_blue_cut", "The Blue Cut", "mirel", 45419, 14829, f.blue_cut(), "mine",
    "Every window on Mirel was sawn out of this hole. They stopped digging when the ice looked back.", lights=1,
    chests=[((18, -20, -8), "wild", "chest"), ((24, 1, 38), "settlement", "crate"), ((-20, -9, -14), "industrial", "crate")])
fit("mirel_rib_hall", "The Rib Hall", "mirel", 4006, 13303, f.rib_hall(), "settlement",
    "They found it lying on the ice and built inside. It still hums when the horns do.", lights=2,
    chests=[((-20, 1, 6), "settlement", "chest"), ((4, 7, 15), "settlement", "crate"), ((-44, 1, 18), "wild", "crate")])
