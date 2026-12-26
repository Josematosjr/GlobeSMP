"""Built places of Ashka, first set: the Black Works of the Namers' smiths, and the kiln of the Domewrights. Drawings in _ashka.py."""
from worlds._fit import fit
from worlds import _ashka as d, _ashka2 as e, _ashka3 as f

fit("ashka_the_foundry", "The Foundry", "ashka", 44352, 10645, d.the_foundry(), "industrial",
    "The smiths came for tungsten and heat, and stopped writing home.", lights=3,
    chests=[((10, 1, -14), "industrial", "chest"), ((38, 1, 8), "industrial", "crate"), ((-40, 1, 30), "settlement", "crate")])
fit("ashka_dome_kiln", "The Dome Kiln", "ashka", 41326, 32558, d.dome_kiln(), "ruin",
    "The shells of Oruna's domes were fired here. The last one is still in the kiln, half done.", lights=1,
    chests=[((0, -20, 22), "ancient", "chest"), ((50, 1, 0), "ruin_common", "crate")])
fit("ashka_deepcore", "Deepcore", "ashka", 63451, 27558, d.deepcore(), "underground",
    "They drilled until the drill came up wet with light. Then they pulled the ladders up.", lights=1,
    chests=[((10, -48, 8), "industrial", "vault"), ((-14, 15, 4), "science", "chest"), ((11, 4, -11), "industrial", "crate")])

# ---- second set
fit("ashka_pillar_town", "Pillar Town", "ashka", 59746, 35911, e.pillar_town(), "town",
    "The ground is too hot to sleep on, so they built on the columns and tied them together.", lights=2,
    chests=[((0, 37, 0), "city", "chest"), ((22, 25, -8), "settlement", "crate"), ((-37, 15, 14), "settlement", "crate"), ((-8, 19, -40), "industrial", "crate")])
fit("ashka_sulfur_pans", "The Sulfur Pans", "ashka", 77440, 7988, e.sulfur_pans(), "industrial",
    "They boiled the lake down in steps. The smell kept everybody honest, they said.", lights=2,
    chests=[((-8, 7, -36), "industrial", "chest"), ((58, 1, -32), "industrial", "crate"), ((-46, 1, -34), "settlement", "crate")])
fit("ashka_breathing_house", "The Breathing House", "ashka", 76285, 25759, e.breathing_house(), "industrial",
    "Water goes down cold and comes back as breath. The two towers breathe a little out of step.", lights=2,
    chests=[((38, 1, 4), "industrial", "chest"), ((50, 1, 38), "settlement", "crate")])
fit("ashka_procession", "The Procession", "ashka", 71320, 8460, e.procession(), "ruin",
    "Nine of them, walking toward the fire. The last is whole. The first is only feet.")
fit("ashka_last_stop", "Last Stop", "ashka", 45403, 12765, f.last_stop(), "industrial",
    "The ore line ended here. One engine still has its lamp on and waits for a signal.", lights=2,
    chests=[((8, 2, 27), "city", "chest"), ((3, 3, 1), "industrial", "crate"), ((-20, 1, -29), "settlement", "crate")])
fit("ashka_the_bell", "The Bell", "ashka", 19460, 25786, f.the_bell(), "industrial",
    "Lowered on four chains to see what the fire is standing on. It came back up empty.", lights=1,
    chests=[((3, -8, 1), "science", "chest"), ((-33, 1, 8), "industrial", "crate"), ((31, 1, 8), "settlement", "crate")])
