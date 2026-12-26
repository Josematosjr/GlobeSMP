"""Built places of Ashka, first set: the Black Works of the Namers' smiths, and the kiln of the Domewrights. Drawings in _ashka.py."""
from worlds._fit import fit
from worlds import _ashka as d

fit("ashka_the_foundry", "The Foundry", "ashka", 44352, 10645, d.the_foundry(), "industrial",
    "The smiths came for tungsten and heat, and stopped writing home.", lights=3,
    chests=[((10, 1, -14), "industrial", "chest"), ((38, 1, 8), "industrial", "crate"), ((-40, 1, 30), "settlement", "crate")])
fit("ashka_dome_kiln", "The Dome Kiln", "ashka", 41326, 32558, d.dome_kiln(), "ruin",
    "The shells of Oruna's domes were fired here. The last one is still in the kiln, half done.", lights=1,
    chests=[((0, -20, 22), "ancient", "chest"), ((50, 1, 0), "ruin_common", "crate")])
fit("ashka_deepcore", "Deepcore", "ashka", 63451, 27558, d.deepcore(), "underground",
    "They drilled until the drill came up wet with light. Then they pulled the ladders up.", lights=1,
    chests=[((10, -48, 8), "industrial", "vault"), ((-14, 15, 4), "science", "chest"), ((11, 4, -11), "industrial", "crate")])
