"""Pictures for the plants and items of Aeris (aeris.py), added to plant_art.py and make_items.py."""
import plant_art as p, farm_art

def windgrass(T, c, b): p.tuft(T, c, [8, 12, 9, 14, 10, 7])
def sunreed(T, c, b):
    p.tuft(T, c, [10, 14, 11, 15, 13, 9], 1, -0.2)
    for x, y in ((2, 4), (6, 1), (10, 2), (13, 5)): p.box(T, x, y, 2, 4, "#fff0a8", 0.2) # ears full of light
def skybell(T, c, b):
    p.tuft(T, p.GREEN, [5, 4, 6, 4], 2, -0.3)
    for x, top in ((3, 3), (8, 1), (12, 5)):          # bells that hang from a bent stem
        for k in range(top, 14): T.px(x, k, p.GREEN, -0.3)
        T.px(x + 1, top, p.GREEN, 0.3)
        p.box(T, x + 1, top + 1, 3, 3, c, 0.3); T.px(x + 2, top + 4, "#fff0c0", 0.4)
def puffbloom(T, c, b):
    p.tuft(T, p.GREEN, [4, 5, 3, 5, 4], 2, -0.3)
    for x, y, s in ((2, 3, 5), (9, 6, 4)):
        for k in range(y + s, 15): T.px(x + s // 2, k, p.GREEN, -0.4)
        p.box(T, x, y, s, s, c, 0.2)
        for q in ((x, y), (x + s - 1, y), (x, y + s - 1), (x + s - 1, y + s - 1)): T.hole[q[1], q[0]] = True
        T.px(x + 1, y + s - 2, "#ffb8dc", 0.0); T.px(x + s - 2, y + 1, "#ffb8dc", 0.3)
def tendril(T, c, b):
    p.strands(T, c)
    for x, y in ((3, 4), (10, 9), (6, 13)): p.box(T, x, y, 2, 2, "#ffc0e4", 0.2)

p.PLANTS.update({"windgrass": windgrass, "sunreed": sunreed, "skybell": skybell, "puffbloom": puffbloom, "sky_tendril": tendril,
                 "skyblossom_sapling": farm_art.sapling("round"),
                 "silkbloom": farm_art.shrub("#5f9a86", "#ffd6ee"), "silkbloom_bare": farm_art.shrub("#5f9a86", None)})

def items(M):
    """Adds the models to make_items.py: a folded bolt of shining cloth."""
    def silk(m, c):
        for k, (y, h) in enumerate(((2, 3), (5, 3), (8, 2))): m.box(2 + k, y, 4 + k % 2, 12 - k * 2, h, 9 - k, c, (0.0, 0.35, 0.7)[k])
        m.box(6, 2, 3, 3, 8, 11, "#ff9ed0", 0.2)
    M.ITEMS.update({"skysilk": silk})
