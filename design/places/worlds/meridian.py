"""The offices of Meridian Transport on the other worlds. Earth's are in earth/meridian.py and earth/meridian_far.py."""
from house import *

OP = opaque()


def tube(a, x0, x1, cy, cz, r, shell, inside="air", t=1.2):
    """A lying cylinder along x with a hollow inside."""
    for x in range(x0, x1 + 1):
        for y in range(max(0, int(cy - r) - 1), int(cy + r) + 2):
            for z in range(int(cz - r) - 1, int(cz + r) + 2):
                e = math.hypot(y - cy, z - cz)
                if e <= r + 0.3: a.box(x, y, z, x, y, z, shell if e > r + 0.3 - t else inside)


def first_landing():
    """A piece of the ship that brought everybody: a grey hull on its belly, cut open and given a door mat."""
    h = House("oruna_meridian_first_landing", "Meridian First Landing", 46, 22, 46, "The first office on Oruna. The sign is older than most of the town."); a = h.a
    h.ground("goldleaf_turf"); h.deck(23, 34, 10, "metal_panel", "orange_trim", "pad_lamp", "round", "white_concrete"); tube(a, 6, 38, F + 3, 11, 7, "hull_panel"); a.box(6, G, 4, 38, G, 18, "metal_panel"); a.box(5, 1, 3, 39, G - 1, 19, "metal_panel")
    for x in (6, 14, 22, 30, 38): tube(a, x, x, F + 3, 11, 7.8, "white_steel", "keep", 1.2)
    a.box(7, F, 5, 37, F + 2, 17, "air")
    for k in range(5): tube(a, 39 + k, 39 + k, F + 3, 11, 6.5 - k * 1.1, "white_steel", "white_steel", 9)
    for y, z in ((F + 1, 7), (F + 1, 15), (F + 6, 11)): tube(a, 1, 5, y, z, 2.2, "steel_beam", "orange_trim" if y > F + 4 else "energy_block", 1)
    a.box(6, F + 1, 9, 6, F + 5, 13, "hull_panel"); a.box(20, F, 16, 25, F + 3, 20, "air"); a.box(19, F, 17, 19, F + 4, 19, "orange_trim"); a.box(26, F, 17, 26, F + 4, 19, "orange_trim"); a.box(19, F + 4, 17, 26, F + 4, 19, "orange_trim"); a.box(20, G, 17, 25, G, 23, "metal_panel")
    [a.box(x, F + 2, 17, x + 2, F + 4, 18, "tower_glass") for x in (9, 32)]; [a.box(x, F + 2, 4, x + 2, F + 4, 5, "tower_glass") for x in (9, 17, 26, 32)]; h.sign(9, F + 9, 14, "s", "white_concrete", "orange_concrete"); a.box(8, F + 8, 14, 14, F + 8, 14, "orange_concrete")
    a.box(18, F, 9, 27, F, 9, "steel_block"); h.desk(23, 9); a.put(19, F + 1, 9, "holo_globe"); a.put(26, F + 1, 9, "radio"); [a.put(x, F, 6, n) for x, n in ((19, "locker"), (20, "suit_locker"), (26, "bookcase"))]; [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((9, 14, "orange_sofa", "s", False), (13, 15, "orange_sofa", "s", False), (34, 14, "grey_armchair", "e", True), (32, 7, "bench", "n", False))]
    a.put(10, F, 11, "coffee_table"); a.put(35, F, 8, "tall_plant"); a.put(9, F, 8, "aquarium", "w"); [a.put(x, F + 8, 11, "ceiling_light", on=True) for x in (11, 19, 27, 35)]; h.home((30, 6)); h.look("gaze", (17, 21, "s"), (29, 21, "s")); h.look("wait", (23, 13, "n"), (26, 13, "n")); return h


def amber_harbor():
    """A boat turned over and set on a wall of round stones. The oars hold up the porch."""
    h = House("oruna_meridian_amber_harbor", "Meridian Amber Harbor", 46, 20, 46, "Where the boats stop, the taxis start."); a = h.a
    h.ground("goldleaf_turf"); h.deck(24, 34, 10, "goldleaf_planks", "dark_beam", "pad_lamp", "soft", "azure_lamp"); n = 32
    for i in range(n + 1):
        x = 7 + i; t = max(0.05, 1 - abs((i - 13) / (n * 0.62)) ** 2.4); w = max(1, round(7 * t)); a.box(x, G, 11 - w, x, G, 11 + w, "goldleaf_planks"); a.box(x, F, 11 - w, x, F + 2, 11 + w, "cobblestone"); a.box(x, F, 11 - w + 1, x, F + 9, 11 + w - 1, "air") if w > 1 else None
        for v in range(-w - 1, w + 2): y = F + 3 + round(6.5 * t * math.sqrt(max(0, 1 - (v / (w + 1.6)) ** 2))); a.box(x, y, 11 + v, x, y + 1, 11 + v, "goldleaf_planks" if (y % 3) else "dark_beam"); a.box(x, F + 3, 11 + v, x, y, 11 + v, "goldleaf_planks") if abs(v) >= w or i in (0, n) else None
        a.box(x, F + 4 + round(6.5 * t), 11, x, F + 5 + round(6.5 * t), 11, "dark_beam")
    a.box(18, F, 17, 22, F + 2, 19, "air"); a.box(17, F, 18, 17, F + 3, 18, "cobblestone"); a.box(23, F, 18, 23, F + 3, 18, "cobblestone"); [a.line((x, F, 22), (x + s, F + 7, 18), "goldleaf_log", 0.5) for x, s in ((15, 2), (25, -2))]; a.box(14, F + 4, 18, 26, F + 4, 21, "goldleaf_planks"); a.box(16, G, 18, 24, G, 24, "goldleaf_planks")
    h.sign(18, F + 5, 21, "s", "amber_lamp", "navy_panel"); [a.box(x, F + 1, z, x + 1, F + 2, z, "yellow_glass") for x in (11, 27) for z in (4, 5, 17, 18) if a.v[x, F + 1, z] > 1 and a.v[x + 1, F + 1, z] > 1]
    a.box(15, F, 9, 25, F, 9, "goldleaf_planks"); h.desk(20, 9); a.put(16, F + 1, 9, "goods_fish"); a.put(24, F + 1, 9, "desk_globe"); a.put(18, F, 6, "bookcase"); a.put(23, F, 6, "keg"); [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((12, 14, "blue_sofa", "s", False), (30, 13, "blue_armchair", "e", True), (28, 14, "bench", "s", False))]; a.put(28, F, 8, "aquarium", "n"); [a.put(x, F, z, "cyan_rug") for x in (19, 20, 21) for z in (12, 13)]
    [a.box(x, F + 7, 11, x, F + 7, 11, "lantern") for x in (13, 20, 27)]; h.home((30, 9)); h.look("gaze", (17, 23, "s"), (27, 22, "s")); h.look("wait", (20, 13, "n"), (17, 12, "n")); a.tree(6, F, 26, 1.0, "goldleaf_log", "goldleaf_leaves"); return h


def glasshouses():
    """A pyramid of glass with an orchard inside. The counter is somewhere behind the tomatoes."""
    h = House("oruna_meridian_glasshouses", "Meridian Glasshouses", 46, 24, 46, "Fresh air, fresh fruit, fresh excuses for being late."); a = h.a
    h.ground("goldleaf_turf", plants=("star_bloom",)); h.deck(33, 34, 10, "white_concrete", "lime_concrete", "pad_lamp", "square", "lime_concrete"); a.box(5, G, 2, 29, G, 26, "white_concrete"); a.box(6, G, 3, 28, G, 25, "oruna_soil")
    for k in range(13): a.box(5 + k, F + k, 2 + k, 29 - k, F + k, 26 - k, "air"); a.walls(5 + k, F + k, 2 + k, 29 - k, F + k, 26 - k, "glass"); [a.box(x, F + k, z, x, F + k, z, "white_steel") for x in (5 + k, 17, 29 - k) for z in (2 + k, 26 - k)]; [a.box(x, F + k, 14, x, F + k, 14, "white_steel") for x in (5 + k, 29 - k)]
    a.box(17, F + 13, 14, 17, F + 15, 14, "white_steel"); a.box(15, F, 23, 19, F + 3, 27, "air"); [a.box(x, F, 24, x, F + 3, 27, "white_steel") for x in (14, 20)]; a.box(14, F + 4, 24, 20, F + 4, 27, "white_steel"); a.box(15, G, 5, 19, G, 30, "path_stones"); a.box(8, G, 13, 26, G, 16, "path_stones")
    a.box(12, F, 10, 22, F, 10, "birch_planks"); a.box(11, G, 6, 23, G, 12, "path_stones"); h.desk(17, 10); a.put(13, F + 1, 10, "goods_greens"); a.put(21, F + 1, 10, "goods_fruit"); a.put(14, F, 7, "bookcase"); a.put(20, F, 7, "crate") if "crate" in furniture() else a.box(20, F, 7, 20, F, 7, "crate")
    for x, z, n in ((9, 9, "tomato_crop"), (9, 10, "tomato_crop"), (9, 11, "sungrain_crop"), (25, 9, "sungrain_crop"), (25, 10, "tomato_crop"), (25, 11, "sungrain_crop"), (10, 19, "star_bloom"), (24, 19, "star_bloom"), (12, 21, "star_bloom"), (22, 21, "star_bloom")):
        if n in colors(): a.box(x, F, z, x, F, z, n)
    a.tree(10, F, 21, 0.6, "goldleaf_log", "goldleaf_leaves"); a.tree(24, F, 21, 0.6, "skyblossom_log", "skyblossom_leaves", 2); [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((9, 15, "green_sofa", "w", False), (25, 15, "lime_armchair", "e", True), (13, 17, "bench", "s", False), (21, 17, "bench", "s", False))]
    [a.box(x, F + 6, z, x, F + 6, z, "lamp") for x, z in ((17, 8), (17, 20))]; [a.box(x, F + 7, z, x, F + 12 if x == 17 and z == 14 else F + 7, z, "white_steel") for x, z in ((17, 8), (17, 20))]; h.sign(15, F + 5, 27, "s", "white_concrete", "lime_concrete"); h.home((12, 8)); h.look("gaze", (12, 28, "s"), (22, 28, "s")); h.look("wait", (17, 14, "n"), (15, 13, "n")); return h


def amber_steppe():
    """A ring of white stone stands on its edge, and the office hangs in it like a drop of amber."""
    h = House("oruna_meridian_amber_steppe", "Meridian Ring Halt", 46, 34, 46, "Nobody knows who built the ring. It was exactly the right size for an office."); a = h.a
    h.ground("goldleaf_turf"); h.deck(23, 34, 10, "polished_moonstone", "gold_block", "pad_lamp", "round", "amber_lamp"); cy = F + 10
    for x in range(46):
        for y in range(1, 34):
            e = math.hypot(x - 23, y - cy)
            if 12.6 <= e <= 15.4: a.box(x, y, 9, x, y, 13, "whorl_stone_bricks" if 13.2 <= e <= 14.8 else "gold_block" if (x + y) % 5 == 0 else "polished_whorl_stone")
    a.cyl(23, G, 11, 11, G, "polished_moonstone"); a.cyl(23, F, 11, 9.6, F + 4, "orange_glass"); a.dome(23, F + 5, 11, 9.6, "orange_glass", ry=6, shell=1); a.cyl(23, F, 11, 8.6, F + 4, "air"); a.dome(23, F + 5, 11, 8.5, "air", ry=5)
    for k in range(12): t = k * math.pi / 6; u, w = round(23 + 9.2 * math.cos(t)), round(11 + 9.2 * math.sin(t)); a.box(u, F, w, u, F + 5, w, "gold_block") if k != 3 else None
    a.box(21, F, 18, 25, F + 2, 21, "air"); a.box(20, F, 20, 20, F + 3, 20, "gold_block"); a.box(26, F, 20, 26, F + 3, 20, "gold_block"); a.box(20, F + 3, 20, 26, F + 3, 20, "gold_block"); h.path(21, 20, 25, 23, "polished_moonstone")
    a.cyl(23, F, 8, 4.4, F, "polished_whorl_stone", inner=3.2); a.box(18, F, 3, 28, F, 7, "air"); a.box(19, F, 8, 19, F, 8, "polished_whorl_stone"); h.desk(23, 12) if a.v[23, F, 12] > 1 else h.desk(23, 11); a.box(23, F, h.more["desk"][2], 23, F, h.more["desk"][2], "polished_whorl_stone"); a.put(20, F + 1, 10, "holo_globe"); a.put(26, F + 1, 10, "vase"); a.put(23, F, 4, "bookcase")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((16, 12, "yellow_bean_bag", "w", False), (17, 15, "orange_bean_bag", "w", True), (30, 12, "yellow_bean_bag", "e", False))]; a.box(23, F + 9, 11, 23, F + 9, 11, "amber_lamp"); a.put(29, F, 8, "tall_plant"); h.sign(5, F + 1, 22, "s", "gold_block", "whorl_stone_bricks"); a.box(5, F, 22, 9, F, 22, "whorl_stone_bricks"); h.home((26, 5)); h.look("gaze", (18, 22, "s"), (29, 22, "s")); h.look("wait", (23, 15, "n"), (25, 15, "n")); return h


def far_coast():
    """A snail shell the size of a house, washed up or grown here; a lamp burns where the snail was."""
    h = House("oruna_meridian_far_coast", "Meridian Far Coast Halt", 46, 26, 46, "It was empty when we found it. We checked twice."); a = h.a
    h.ground("goldleaf_turf"); h.deck(30, 34, 10, "shell_sand" if "shell_sand" in OP else "sand", "pink_concrete", "pad_lamp", "round", "white_concrete")
    for k in range(120):                                                    # the shell winds up and in
        t = k / 119; q = t * 5.2 * math.pi - 0.6; R = 9.5 * (1 - t) ** 0.8; r = 6.4 * (1 - t) ** 0.75 + 0.9; x, z, y = 19 + R * math.cos(q), 12 + R * math.sin(q) * 0.75, F + 2 + t * 14
        s, X, Yy, Z = a.near(x, y, z, r); m = (X - x) ** 2 + ((Yy - y) * 1.05) ** 2 + (Z - z) ** 2 <= r * r; a.v[s][m & (Yy >= G)] = a._i("rose_marble" if k % 12 < 9 else "white_concrete")
    a.cyl(19, G, 12, 10, G, "polished_rose_marble"); a.dome(19, F, 12, 9.3, "air", ry=7.4); a.box(17, F, 18, 22, F + 3, 25, "air"); a.box(18, F + 4, 18, 21, F + 4, 25, "air"); a.box(16, G, 19, 23, G, 24, "polished_rose_marble")
    for x, z in ((15, 22), (24, 22)): a.cyl(x, F, z, 1.4, F + 3, "white_concrete"); a.dome(x, F + 4, z, 1.5, "pink_concrete")
    a.box(14, F, 9, 24, F, 9, "polished_rose_marble"); h.desk(19, 9); a.put(15, F + 1, 9, "goods_fish"); a.put(23, F + 1, 9, "vase"); a.put(17, F, 6, "bookcase")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((13, 14, "magenta_bean_bag", "w", False), (25, 13, "cyan_bean_bag", "e", True), (14, 16, "white_bean_bag" if "white_bean_bag" in furniture() else "yellow_bean_bag", "w", False))]; a.box(19, F + 7, 12, 19, F + 7, 12, "amber_lamp"); a.put(25, F, 10, "aquarium", "e"); [a.put(x, F, z, "magenta_rug") for x in (18, 19, 20) for z in (13, 14)]
    h.sign(4, F + 1, 24, "s", "pink_concrete", "white_concrete", "rose_marble"); a.box(3, F, 24, 9, F, 24, "rose_marble"); h.home((23, 7)); h.look("gaze", (13, 26, "s"), (26, 24, "s")); h.look("wait", (19, 13, "n"), (22, 12, "n")); [a.box(x, F, z, x, F + e, z, "pink_fan" if "pink_fan" in colors() else "brain_coral") for x, z, e in ((40, 14, 0), (38, 10, 0), (5, 14, 0))]; return h


def tranquility():
    """A landing craft on four legs, wrapped in gold, that never took off again. One climbs up a wide ramp."""
    h = House("luna_meridian_tranquility_base", "Meridian Luna", 46, 26, 46, "No air, no weather, no excuses for being late."); a = h.a; Y = F + 4
    h.deck(23, 34, 10, "metal_panel", "white_steel", "pad_lamp", "round", "hazard_stripe"); [a.line((23 + u * 7, Y + 1, 11 + w * 6), (23 + u * 12, F, 11 + w * 9), "gold_block", 0.5) or a.cyl(23 + u * 12, F, 11 + w * 9, 1.6, F, "white_steel") for u in (-1, 1) for w in (-1, 1)]
    a.cyl(23, Y - 1, 11, 10, Y + 4, "gold_block", squash=5); a.cyl(23, Y, 11, 9, Y + 4, "air", squash=5); a.cyl(23, Y - 1, 11, 9, Y - 1, "white_concrete", squash=5); a.cyl(23, Y + 5, 11, 8.6, Y + 9, "hull_panel", squash=4); a.cyl(23, Y + 5, 11, 7.6, Y + 8, "air", squash=4); a.cyl(23, Y + 5, 11, 10, Y + 5, "white_steel", inner=8, squash=5)
    a.cyl(23, Y + 10, 11, 3, Y + 11, "white_steel"); a.box(16, Y + 10, 9, 16, Y + 14, 9, "white_steel"); a.cyl(16, Y + 14, 9, 2, Y + 14, "white_concrete"); a.cyl(23, G, 11, 3, Y - 2, "steel_beam"); a.windows(14, Y + 6, 3, 32, Y + 7, 3, "tower_glass", 3, 2, 3)
    [a.box(x, Y + 1, z, x, Y + 3, z + 3, "tower_glass") for x in (13, 33) for z in (6, 13)]; a.box(21, Y, 19, 25, Y + 2, 22, "air"); a.flight(23, G, 27, 0, -1, 5, "metal_panel", 2, under=None); a.box(21, Y - 1, 20, 25, Y - 1, 22, "metal_panel"); [a.box(x, Y - 1 - k, 22 + k, x, Y - k, 22 + k, "white_steel") for x in (20, 26) for k in range(5)]
    h.sign(21, Y + 5, 20, "s", "white_concrete", "navy_panel"); a.box(17, Y, 9, 29, Y, 9, "white_concrete"); h.desk(23, 9, y=Y); a.put(18, Y + 1, 9, "holo_globe"); a.put(28, Y + 1, 9, "radio"); [a.put(x, Y, 4, n) for x, n in ((19, "suit_locker"), (21, "suit_locker"), (25, "bookcase"), (27, "locker"))]
    [h.chair(x, z, n, b, Y, g) for x, z, n, b, g in ((15, 13, "light_grey_sofa", "w", False), (31, 13, "light_blue_armchair", "e", True), (18, 17, "bench", "s", False), (28, 17, "bench", "s", False))]; a.put(31, Y, 7, "potted_plant"); [a.box(x, Y + 9, 11, x, Y + 9, 11, "lamp") for x in (18, 28)]; a.box(23, Y + 9, 11, 23, Y + 9, 11, "lamp"); h.spot("home", 29, 6, y=Y); h.spot("wait", 23, 13, "n", Y); h.spot("wait", 26, 13, "n", Y); h.spot("gaze", 20, 15, "w", Y); return h


def underlight():
    """A tunnel under a heap of moon dust, with a round window at each end like a pair of eyes."""
    h = House("luna_meridian_underlight", "Meridian Underlight", 46, 18, 46, "Down here nobody asks what time it is. Up there nobody answers."); a = h.a
    h.deck(16, 34, 10, "polished_anorthosite" if "polished_anorthosite" in OP else "anorthosite_bricks", "azure_lamp", "pad_lamp", "soft", "azure_lamp"); s, X, Yy, Z = a.near(23, F, 11, 21, 9); m = ((X - 23) / 20) ** 2 + ((Yy - F) / 10.4) ** 2 + ((Z - 11) / 11) ** 2 <= 1; a.v[s][m] = a._i("regolith"); tube(a, 6, 40, F + 2, 11, 6, "anorthosite_bricks"); a.box(6, G, 6, 40, G, 16, "metal_panel"); a.box(7, F, 6, 39, F + 1, 16, "air")
    for x in (6, 40): tube(a, x, x, F + 2, 11, 6, "white_steel", "tower_glass", 1.4); a.box(x, F, 6, x, F, 16, "white_steel")
    a.box(0, F, 4, 5, F + 9, 18, "air"); a.box(41, F, 4, 45, F + 9, 18, "air"); [a.box(x, F + 7, 9, x, F + 7, 13, "azure_lamp") for x in (12, 18, 28, 34)]
    a.box(20, F, 15, 26, F + 5, 24, "white_steel"); a.box(21, F, 15, 25, F + 3, 24, "air"); a.box(21, G, 15, 25, G, 26, "metal_panel"); a.box(21, F + 4, 24, 25, F + 4, 24, "azure_lamp"); h.sign(21, F + 6, 24, "s", "azure_lamp", "navy_panel", "white_steel")
    a.box(16, F, 9, 30, F, 9, "white_concrete"); a.box(16, F, 9, 16, F, 9, "azure_lamp"); a.box(30, F, 9, 30, F, 9, "azure_lamp"); h.desk(23, 9); a.put(19, F + 1, 9, "goods_parts"); a.put(27, F + 1, 9, "holo_globe"); a.put(20, F, 7, "bookcase"); a.put(26, F, 7, "locker"); [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((9, 9, "blue_sofa", "n", False), (9, 14, "blue_sofa", "s", False), (37, 14, "cyan_armchair", "s", True), (36, 9, "cyan_armchair", "n", False))]; a.put(9, F, 11, "coffee_table"); a.put(34, F, 14, "arcade", "s"); a.put(12, F, 8, "tall_plant")
    h.home((33, 8)); h.look("gaze", (8, 11, "w"), (38, 11, "e")); h.look("wait", (23, 13, "n"), (20, 13, "n")); return h


def farside():
    """Under the great dish. The antenna listens to the stars, and the window beside it sells taxi rides."""
    h = House("luna_meridian_farside", "Meridian Farside Halt", 46, 36, 46, "The quietest place in the system, apart from the queue."); a = h.a
    h.deck(31, 34, 10, "titanium_block", "azure_lamp", "pad_lamp", "round", "white_concrete"); a.cyl(20, G, 11, 9.4, F + 5, "moonstone_bricks"); a.cyl(20, F, 11, 8.2, F + 4, "air"); a.cyl(20, F + 1, 11, 9.4, F + 2, "tower_glass", inner=8.2); [a.box(x, F, z, x, F + 5, z, "moonstone_bricks") for x, z in ((11, 11), (29, 11), (20, 2), (14, 4), (26, 4), (14, 18), (26, 18))]; a.cyl(20, F + 6, 11, 10, F + 6, "white_steel")
    a.cyl(20, F + 7, 11, 2.4, F + 12, "steel_beam")
    for x in range(4, 37):                                                  # the dish, tipped back a little
        for z in range(0, 24):
            e = math.hypot(x - 20, z - 11)
            if e <= 14.4: y = F + 13 + round(e * e / 32 - (z - 11) * 0.22); a.box(x, y, z, x, y, z, "white_concrete" if e < 13.4 else "azure_lamp" if (x + z) % 4 == 0 else "white_steel")
    a.line((20, F + 13, 11), (20, F + 23, 13), "steel_beam", 0.5); a.cyl(20, F + 23, 13, 1.5, F + 24, "red_concrete"); a.box(18, F, 18, 22, F + 2, 21, "air"); a.box(17, F, 20, 17, F + 3, 21, "white_steel"); a.box(23, F, 20, 23, F + 3, 21, "white_steel"); a.box(17, F + 3, 19, 23, F + 3, 21, "white_steel"); h.path(18, 19, 22, 24, "metal_panel"); h.sign(5, F + 1, 25, "s", "azure_lamp", "navy_panel", "white_steel"); a.box(4, F, 25, 10, F, 25, "white_steel")
    a.box(15, F, 9, 25, F, 9, "titanium_block"); h.desk(20, 9); a.put(16, F + 1, 9, "holo_globe"); a.put(24, F + 1, 9, "radio"); a.put(18, F, 5, "bookcase"); a.put(22, F, 5, "suit_locker"); a.put(26, F, 13, "telescope", "e"); [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((14, 14, "purple_armchair", "w", False), (15, 16, "purple_armchair", "s", True), (25, 16, "purple_sofa", "s", False))]; [a.box(x, F + 4, z, x, F + 4, z, "lamp") for x, z in ((15, 11), (25, 11), (20, 15))]; a.put(20, F, 13, "purple_rug")
    h.home((25, 6)); h.look("gaze", (13, 11, "w"),); h.look("wait", (20, 13, "n"), (17, 13, "n")); return h


def pillar_town():
    """Six-sided pillars of black stone, high and low, with one room cut into the thickest."""
    h = House("ashka_meridian_pillar_town", "Meridian Ashka", 46, 34, 46, "Please knock the ash off your boots. The taxi's floor is white."); a = h.a
    h.deck(28, 34, 10, "basalt_bricks", "ember_glass" if "ember_glass" in OP else "crimson_polished", "pad_lamp", "soft", "crimson_polished"); hexa = lambda x, z, r, y0, y1, n: [a.box(x - w, y0, z + v, x + w, y1, z + v, n) for v in range(-r, r + 1) for w in (round(r * 1.12 - abs(v) * 0.56),)]
    for x, z, r, y in ((8, 8, 5, 14), (17, 4, 4, 22), (31, 5, 5, 18), (38, 12, 4, 11), (4, 17, 3, 7), (39, 20, 3, 6), (24, 3, 3, 27)): hexa(x, z, r, 1, F + y, "basalt"); hexa(x, z, r - 1, F + y, F + y, "polished_basalt")
    hexa(22, 12, 9, 1, F + 7, "basalt"); hexa(22, 12, 9, F + 8, F + 8, "polished_basalt"); hexa(22, 12, 7, F, F + 5, "air"); hexa(22, 12, 7, G, G, "polished_black_marble"); a.box(19, F, 18, 25, F + 3, 22, "air"); a.box(20, F + 4, 18, 24, F + 4, 22, "air"); h.path(20, 21, 24, 24, "polished_basalt"); [a.box(x, F, 21, x, F + 4, 21, "crimson_polished") for x in (18, 26)]; [a.box(x, F + 5, 21, x, F + 5, 21, "amber_lamp") for x in (18, 26)]
    [a.box(x, F + 1, z, x, F + 3, z + 1, "ember_glass") for x, z in ((15, 14), (29, 14))]; h.sign(20, F + 6, 22, "s", "amber_lamp", "polished_black_marble"); a.box(20, F + 6, 21, 24, F + 8, 21, "basalt"); a.box(17, F, 10, 27, F, 10, "crimson_polished"); h.desk(22, 10); a.put(18, F + 1, 10, "goods_ore"); a.put(26, F + 1, 10, "goods_gems"); a.put(20, F, 6, "bookcase"); a.put(24, F, 6, "locker")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((16, 13, "red_sofa", "w", False), (28, 13, "red_armchair", "e", True), (27, 16, "black_armchair", "e", False), (17, 16, "black_armchair", "w", False))]; [a.box(x, F + 5, z, x, F + 5, z, "amber_lamp") for x, z in ((18, 11), (26, 11), (22, 16))]; [a.put(x, F, z, "red_rug") for x in (21, 22, 23) for z in (13, 14, 15)]; [a.box(x, F, z, x, F, z, "ember_vent") for x, z in ((8, 24), (12, 28), (42, 26)) if "ember_vent" in colors()]
    h.home((26, 7)); h.look("gaze", (17, 23, "s"), (27, 24, "s")); h.look("wait", (22, 13, "n"), (19, 13, "n")); return h


def the_foundry():
    """A furnace house: two chimneys, a saw-tooth roof of glass and rust, and a counter cast in one piece."""
    h = House("ashka_meridian_the_foundry", "Meridian Foundry", 46, 32, 46, "Everything here is hot, including the seats. Bring a towel."); a = h.a
    h.deck(16, 34, 10, "dark_concrete", "hazard_stripe", "pad_lamp", "square", "container_red"); a.room(6, G, 4, 34, F + 6, 18, "crimson_bricks", "metal_grate" if "metal_grate" in OP else "metal_panel"); a.box(7, F, 5, 33, F + 6, 17, "air"); [a.box(x, F, z, x, F + 6, z, "rusty_steel") for x in range(6, 35, 7) for z in (4, 18)]
    for k in range(4):
        x0 = 6 + k * 7
        for q in range(8): a.box(x0 + q, F + 7 + (q // 2 if q < 7 else 0), 3, x0 + q, F + 7 + (q // 2 if q < 7 else 0), 19, "corrugated_metal") if x0 + q < 35 else None
        a.box(x0 + 7, F + 7, 3, x0 + 7, F + 10, 19, "ember_glass") if x0 + 7 < 36 else None; [a.box(x0 + q, F + 7, z, x0 + q, F + 6 + q // 2, z, "crimson_bricks") for q in range(2, 7) for z in (4, 18)]
    for x, z, y in ((39, 7, 24), (39, 15, 19)): a.cyl(x, G, z, 3.2, F + y, "crimson_bricks"); a.cyl(x, F + 6, z, 3.4, F + 6, "black_iron"); a.cyl(x, F + y - 2, z, 3.4, F + y - 1, "black_iron"); a.cyl(x, F + y - 3, z, 2, F + y, "air"); a.cyl(x, F + y - 4, z, 2, F + y - 4, "magma_rock")
    a.box(34, F + 1, 10, 37, F + 3, 12, "black_iron"); a.box(33, F, 9, 33, F + 3, 13, "crimson_bricks"); a.box(33, F + 1, 10, 33, F + 2, 12, "magma_rock"); a.box(18, F, 18, 23, F + 3, 18, "air"); a.box(17, F, 19, 17, F + 4, 19, "hazard_stripe"); a.box(24, F, 19, 24, F + 4, 19, "hazard_stripe"); a.box(17, F + 4, 19, 24, F + 4, 19, "hazard_stripe"); h.path(18, 19, 23, 24, "metal_panel"); [a.box(x, F + 2, 18, x + 2, F + 4, 18, "ember_glass") for x in (8, 26, 30)]
    h.sign(27, F + 1, 21, "s", "amber_lamp", "black_iron", "container_red"); a.box(26, F, 21, 32, F, 21, "container_red"); a.box(13, F, 9, 25, F, 9, "black_iron"); a.box(14, F, 9, 14, F, 9, "magma_rock"); h.desk(19, 9); a.put(16, F + 1, 9, "goods_parts"); a.put(23, F + 1, 9, "goods_ore"); a.put(16, F, 5, "tool_rack"); a.put(19, F, 5, "locker"); a.put(22, F, 5, "bookcase")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((9, 8, "orange_armchair", "w", False), (9, 11, "orange_armchair", "w", True), (28, 15, "grey_sofa", "s", False), (13, 16, "bench", "s", False))]; a.put(10, F, 14, "barrel") if "barrel" in furniture() else a.box(8, F, 15, 8, F + 1, 15, "barrel"); [a.box(x, F + 6, 12, x, F + 6, 12, "amber_lamp") for x in (12, 20, 28)]
    h.home((29, 6)); h.look("gaze", (30, 11, "e"), (15, 21, "s")); h.look("wait", (19, 12, "n"), (22, 13, "n")); return h


def glass_field():
    """A splinter of black glass out of the plain. Somebody found that it was hollow, and put in a bench."""
    h = House("ashka_meridian_glass_field", "Meridian Glass Field Halt", 46, 36, 46, "Sharp edges outside, soft seats inside."); a = h.a
    h.deck(23, 34, 10, "obsidian_tiles", "purple_glass" if "purple_glass" in OP else "purple_concrete", "pad_lamp", "round", "purple_concrete")
    for cx, cz, r, y, lx, lz in ((23, 11, 11, 30, 0.22, 0.05), (10, 8, 5, 15, -0.25, 0.0), (37, 9, 5, 19, 0.2, -0.05), (6, 17, 3, 8, -0.2, 0.1), (40, 18, 3, 7, 0.2, 0.1)):
        for k in range(y):
            q = r * (1 - k / y) ** 0.8; x, z = cx + k * lx, cz + k * lz
            for v in range(-int(q), int(q) + 1): w = q - abs(v) * 0.7; a.box(round(x - w), F + k, round(z + v), round(x + w), F + k, round(z + v), "obsidian" if (k + v) % 9 else "purple_concrete" if k > 12 else "obsidian")
    a.cyl(23, G, 11, 11, G, "obsidian_tiles", squash=1.3); a.cone(23, F, 11, 9, F + 9, "air", 4); a.box(21, F, 17, 25, F + 3, 24, "air"); a.box(22, F + 4, 17, 24, F + 4, 24, "air"); h.path(21, 21, 25, 23, "obsidian_tiles"); [a.box(x, F, z, x, F + e, z, "amethyst_crystal" if "amethyst_crystal" in colors() else "purple_glass") for x, z, e in ((18, 22, 0), (28, 22, 0), (14, 21, 0), (33, 21, 0))]
    h.sign(35, F + 1, 24, "s", "white_concrete", "purple_concrete", "obsidian_tiles"); a.box(34, F, 24, 40, F, 24, "obsidian_tiles"); a.box(18, F, 9, 28, F, 9, "purple_concrete"); h.desk(23, 9); a.put(19, F + 1, 9, "goods_gems"); a.put(27, F + 1, 9, "goods_gems"); a.put(21, F, 6, "bookcase"); a.put(25, F, 6, "locker")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((17, 12, "purple_bean_bag", "w", False), (18, 15, "magenta_bean_bag", "w", True), (29, 12, "purple_bean_bag", "e", False), (28, 15, "magenta_bean_bag", "e", False))]; [a.put(x, F, z, "purple_rug") for x in (22, 23, 24) for z in (12, 13)]; a.box(23, F + 8, 11, 23, F + 8, 11, "lumite_lamp" if "lumite_lamp" in OP else "lamp"); [a.box(x, F + 3, z, x, F + 3, z, "lamp") for x, z in ((15, 8), (31, 8))]
    h.home((27, 7)); h.look("gaze", (19, 24, "s"), (29, 24, "s")); h.look("wait", (23, 13, "n"), (20, 12, "n")); return h


def bluehaven():
    """Four snow houses that grew together, blue light in the walls, furs on the benches."""
    h = House("mirel_meridian_bluehaven", "Meridian Mirel", 46, 18, 46, "Heated seats are not a luxury here. They are the reason people pay."); a = h.a
    h.deck(27, 34, 10, "ice_bricks", "azure_lamp", "pad_lamp", "round", "blue_ice"); R = ((22, 11, 9.5, 9), (9, 9, 6, 6), (36, 10, 6.6, 7), (15, 20, 4, 5))
    for x, z, r, q in R: a.cyl(x, G, z, r, G, "birch_planks"); a.dome(x, F, z, r + 0.4, "snow_block", ry=q); [a.cyl(x, F + k, z, r * math.sqrt(1 - (k / q) ** 2) + 0.4, F + k, "blue_ice") for k in (2,)]
    for x, z, r, q in R: a.dome(x, F, z, r - 1, "air", ry=q - 1.4)
    a.box(12, F, 9, 15, F + 2, 11, "air"); a.box(29, F, 10, 33, F + 2, 12, "air"); a.box(15, F, 16, 17, F + 2, 19, "air"); a.box(14, F, 22, 16, F + 2, 25, "air"); a.box(12, G, 9, 15, G, 11, "birch_planks"); a.box(29, G, 10, 33, G, 12, "birch_planks"); a.box(14, G, 16, 17, G, 25, "birch_planks"); a.box(12, F, 23, 13, F + 3, 24, "snow_block"); a.box(17, F, 23, 18, F + 3, 24, "snow_block"); a.box(12, F + 3, 23, 18, F + 4, 24, "snow_block")
    h.sign(34, F + 1, 20, "s", "white_concrete", "blue_concrete", "ice_bricks"); a.box(33, F, 20, 39, F, 20, "ice_bricks"); a.box(17, F, 9, 27, F, 9, "ice_bricks"); h.desk(22, 9); a.put(18, F + 1, 9, "tea_set"); a.put(26, F + 1, 9, "goods_cloth"); a.put(20, F, 5, "bookcase"); a.put(24, F, 5, "cloth_shelf"); a.put(28, F, 13, "stove", "e", on=True)
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((7, 9, "light_blue_sofa", "w", False), (10, 6, "white_armchair" if "white_armchair" in furniture() else "grey_armchair", "n", True), (36, 7, "light_blue_armchair", "n", False), (39, 10, "light_blue_armchair", "e", False), (25, 15, "bench", "s", True))]; a.put(36, F, 10, "coffee_table"); [a.put(x, F, z, "light_blue_rug") for x in (9, 10) for z in (9, 10)]; [a.box(x, F + y, z, x, F + y, z, "azure_lamp") for x, z, y in ((22, 11, 7), (9, 9, 4), (36, 10, 5))]
    h.home((26, 6)); h.look("gaze", (20, 24, "s"), (11, 26, "s")); h.look("wait", (22, 13, "n"), (19, 12, "n")); return h


def rib_hall():
    """Seven ribs of something enormous, with skins of frosted glass stretched between them."""
    h = House("mirel_meridian_rib_hall", "Meridian Rib Hall", 46, 24, 46, "It has been dead for a million years. It still feels rude to stamp."); a = h.a
    h.deck(23, 34, 10, "frost_rock_bricks", "bone_block", "pad_lamp", "soft", "azure_lamp"); a.box(5, G, 4, 41, G, 18, "glowcap_planks")
    for i in range(37):
        x = 5 + i; t = 1 - ((i - 20) / 24) ** 2; w = 5 + 4.5 * t; top = 6 + 9 * t; rib = i % 6 == 0
        for k in range(0, 91, 3):
            q = math.radians(k); y, v = F + top * math.sin(q), w * math.cos(q)
            for s in (-1, 1): zz = round(11 + s * v); a.box(x, round(y), zz, x, round(y) + (1 if rib else 0), zz, "bone_block" if rib else "blue_ice" if k < 12 else "frost_glass")
            if not rib: a.box(x, F, round(11 - v) + 1, x, F, round(11 + v) - 1, "air")
        a.box(x, F + round(top), 11, x, F + round(top) + 1, 11, "bone_block")
    a.box(3, F, 9, 5, F + 3, 13, "bone_block"); a.dome(3, F + 2, 11, 4, "bone_block"); [a.box(1, F + 3, z, 1, F + 4, z, "azure_lamp") for z in (9, 13)]; a.box(20, F, 17, 25, F + 3, 22, "air"); [a.box(x, F, 20, x, F + 3, 21, "bone_block") for x in (19, 26)]; a.box(19, F + 4, 20, 26, F + 4, 21, "bone_block"); h.path(20, 19, 25, 23, "glowcap_planks")
    h.sign(20, F + 5, 21, "s", "azure_lamp", "bone_block"); a.box(18, F, 9, 28, F, 9, "bone_block"); h.desk(23, 9); a.put(19, F + 1, 9, "goods_cloth"); a.put(27, F + 1, 9, "goods_books"); a.put(21, F, 6, "bookcase"); a.put(25, F, 6, "bookcase"); a.put(12, F, 11, "fire_pit", on=True)
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((12, 8, "bench", "n", False), (12, 14, "bench", "s", True), (9, 11, "bench", "w", False), (34, 9, "cyan_sofa", "n", False), (34, 14, "cyan_sofa", "s", False))]; a.put(34, F, 11, "coffee_table"); [a.box(x, F + 8, 11, x, F + 8, 11, "azure_lamp") for x in (17, 23, 29)]; h.home((31, 7)); h.look("gaze", (17, 22, "s"), (29, 22, "s")); h.look("wait", (23, 13, "n"), (20, 13, "n")); return h


def aurora_house():
    """An observatory cut from ice, whose dome is split for the telescope; people come for tickets and stay for the sky."""
    h = House("mirel_meridian_aurora_house", "Meridian Aurora", 46, 26, 46, "The show in the sky is free. The ride to it costs extra."); a = h.a
    h.deck(30, 34, 10, "polished_frost_rock" if "polished_frost_rock" in OP else "frost_rock_bricks", "violet_bricks", "pad_lamp", "round", "cyan_concrete"); a.cyl(17, G, 11, 10, F + 5, "frost_rock_bricks"); a.cyl(17, F, 11, 8.9, F + 5, "air"); a.cyl(17, G, 11, 9, G, "polished_marble"); a.dome(17, F + 6, 11, 10, "copper_roof", ry=9, shell=1.2); a.dome(17, F + 5, 11, 8.7, "air", ry=8.5); a.box(16, F + 6, 11, 18, F + 16, 22, "frost_glass"); a.dome(17, F + 5, 11, 8.7, "air", ry=8.5)
    s, X, Yy, Z = a.near(17, F + 6, 11, 10.6, 9.6); e = ((X - 17) / 10) ** 2 + ((Yy - F - 6) / 9) ** 2 + ((Z - 11) / 10) ** 2; a.v[s][(e > 1) & (Yy >= F + 6) & (a.v[s] == a._i("frost_glass"))] = 1
    a.put(17, F, 14, "telescope", "n"); a.room(26, G, 6, 40, F + 4, 16, "frost_rock_bricks", "polished_marble", "violet_bricks"); a.box(24, F, 10, 27, F + 2, 12, "air"); [a.box(x, F + 1, z, x + 2, F + 3, z, "cyan_glass") for x in (29, 35) for z in (6, 16)]; a.box(40, F + 1, 9, 40, F + 3, 13, "cyan_glass"); a.box(15, F, 19, 19, F + 2, 21, "air"); a.box(14, F, 21, 14, F + 3, 21, "violet_bricks"); a.box(20, F, 21, 20, F + 3, 21, "violet_bricks"); a.box(14, F + 3, 20, 20, F + 3, 21, "violet_bricks"); h.path(15, 20, 19, 24, "polished_marble")
    h.sign(30, F + 6, 16, "s", "cyan_concrete", "purple_concrete"); a.box(12, F, 8, 22, F, 8, "polished_marble"); h.desk(17, 8); a.put(13, F + 1, 8, "desk_globe"); a.put(21, F + 1, 8, "goods_books"); a.put(15, F, 5, "bookcase"); a.put(19, F, 5, "bookcase"); [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((29, 14, "purple_sofa", "s", False), (33, 14, "purple_sofa", "s", False), (37, 9, "cyan_armchair", "n", True), (34, 8, "cyan_armchair", "n", False), (11, 14, "blue_bean_bag", "w", False))]; a.put(36, F, 12, "coffee_table")
    [a.put(x, F, z, "purple_rug") for x in (30, 31, 32) for z in (10, 11, 12)]; [a.put(x, F + 3, 11, "ceiling_light", on=True) for x in (30, 36)]; [a.box(x, F + 4, z, x, F + 4, z, "azure_lamp") for x, z in ((9, 11), (25, 9))]; a.put(28, F, 8, "tall_plant"); h.home((20, 6)); h.look("gaze", (23, 23, "s"), (12, 23, "s")); h.look("wait", (17, 12, "n"), (14, 11, "n")); return h


def cloud_dock():
    """An airship that is always about to leave: a striped balloon on ropes above a round wooden dock."""
    h = House("aeris_meridian_cloud_dock", "Meridian Cloud Dock", 46, 34, 46, "Boarding from the top step. Do not look for the bottom step."); a = h.a
    h.deck(30, 34, 10, "skyblossom_planks", "white_concrete", "pad_lamp", "round", "light_blue_concrete"); a.cyl(18, G, 12, 11, G, "skyblossom_planks"); a.cyl(18, G, 12, 11, G, "skyblossom_log", inner=9.8); a.room(9, G, 7, 27, F + 4, 17, "skyblossom_planks", "birch_planks", "skyblossom_planks"); a.box(10, F + 1, 7, 26, F + 2, 7, "glass"); a.windows(9, F + 1, 17, 27, F + 2, 17, "glass", 2, 2, 1); a.box(9, F + 1, 9, 9, F + 2, 15, "glass"); a.box(27, F + 1, 9, 27, F + 2, 15, "glass"); a.walls(8, F + 4, 6, 28, F + 4, 18, "white_concrete")
    s, X, Yy, Z = a.near(18, F + 17, 12, 17, 8); e = ((X - 18) / 16.5) ** 2 + ((Yy - F - 17) / 7) ** 2 + ((Z - 12) / 8) ** 2; stripe = np.broadcast_to((X // 4) % 3, e.shape)
    for k, c in enumerate(("white_concrete", "light_blue_concrete", "yellow_concrete")): a.v[s][(e <= 1) & (stripe == k)] = a._i(c)
    [a.line((x, F + 5, z), (x + (x - 18) // 3, F + 12, z), "birch_log", 0.5) for x in (10, 26) for z in (8, 16)]; a.box(34, F + 14, 12, 38, F + 20, 12, "yellow_concrete"); a.box(34, F + 17, 9, 38, F + 17, 15, "yellow_concrete"); a.box(16, F, 17, 20, F + 2, 17, "air"); h.path(16, 18, 20, 25, "skyblossom_planks"); [a.put(x, F, 22, "birch_fence") for x in (12, 13, 14, 15, 21, 22, 23, 24)]
    h.sign(4, F + 1, 25, "s", "yellow_concrete", "light_blue_concrete", "skyblossom_log"); a.box(3, F, 25, 9, F, 25, "skyblossom_log"); a.box(13, F, 11, 23, F, 11, "birch_planks"); h.desk(18, 11); a.put(14, F + 1, 11, "desk_globe"); a.put(22, F + 1, 11, "goods_parts"); a.put(16, F, 8, "bookcase"); a.put(20, F, 8, "bookcase")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((11, 15, "yellow_armchair", "s", False), (13, 15, "yellow_armchair", "s", True), (25, 15, "light_blue_sofa", "s", False), (25, 9, "light_blue_armchair", "n", False))]; [a.put(x, F + 3, 13, "pendant_lamp", on=True) for x in (13, 23)]; a.put(10, F, 9, "tall_plant"); h.home((24, 10)); h.look("gaze", (14, 21, "s"), (23, 21, "s")); h.look("wait", (18, 14, "n"), (21, 14, "n")); return h


def windward():
    """A mill whose sails are sails, on a tower of pale stone, with a garden that leans the way the wind does."""
    h = House("aeris_meridian_windward", "Meridian Windward Halt", 46, 36, 46, "The mill grinds nothing. It just likes the wind."); a = h.a
    h.ground("cloudgrass" if "cloudgrass" in OP else "grass_block"); h.deck(31, 34, 10, "aerolith_bricks", "pale_aerolith_bricks", "pad_lamp", "soft", "yellow_concrete"); x, z = 17, 11
    for k in range(20): r = 9.4 - k * 0.2; a.cyl(x, F + k, z, r, F + k, "pale_aerolith_bricks" if k % 7 else "aerolith_bricks"); a.cyl(x, F + k, z, r - 1.2, F + k, "air") if k < 6 or k > 6 else a.cyl(x, F + k, z, r - 1.2, F + k, "skyblossom_planks")
    a.cyl(x, G, z, 9.4, G, "polished_marble"); a.cone(x, F + 20, z, 7, F + 27, "blue_roof", 0.5); a.box(x, F + 28, z, x, F + 29, z, "gold_block"); a.box(x, F + 16, z + 4, x, F + 16, z + 9, "dark_beam"); y, zz = F + 16, z + 9
    for t in range(4):                                                      # four sails, each a triangle of cloth
        q = t * math.pi / 2 + 0.5
        for k in range(2, 14): u, v = math.cos(q), math.sin(q); a.box(round(x + k * u), round(y + k * v), zz, round(x + k * u), round(y + k * v), zz, "birch_log"); [a.box(round(x + k * u - j * v), round(y + k * v + j * u), zz, round(x + k * u - j * v), round(y + k * v + j * u), zz, "wool") for j in range(1, 1 + (14 - k) // 2)]
    a.box(x - 2, F, z + 7, x + 2, F + 2, z + 10, "air"); a.box(x - 3, F, z + 9, x - 3, F + 3, z + 9, "aerolith_bricks"); a.box(x + 3, F, z + 9, x + 3, F + 3, z + 9, "aerolith_bricks"); a.box(x - 3, F + 3, z + 8, x + 3, F + 3, z + 9, "aerolith_bricks"); h.path(x - 2, z + 9, x + 2, z + 13, "polished_marble"); [a.box(x + s * 8, F + 1, z + w, x + s * 9, F + 2, z + w + 1, "cyan_glass") for s in (-1, 1) for w in (-3, 2)]
    h.sign(5, F + 1, 25, "s", "gold_block", "blue_concrete", "aerolith_bricks"); a.box(4, F, 25, 10, F, 25, "aerolith_bricks"); a.box(x - 5, F, z - 2, x + 5, F, z - 2, "skyblossom_planks"); h.desk(x, z - 2); a.put(x - 4, F + 1, z - 2, "vase"); a.put(x + 4, F + 1, z - 2, "desk_globe"); a.put(x - 2, F, z - 6, "bookcase"); a.put(x + 2, F, z - 6, "bookcase")
    [h.chair(q, w, n, b, guest=g) for q, w, n, b, g in ((x - 6, z + 1, "cyan_sofa", "w", False), (x + 6, z + 1, "cyan_armchair", "e", True), (x + 5, z + 4, "yellow_bean_bag", "e", False), (x - 5, z + 4, "yellow_bean_bag", "w", False))]; [a.put(q, F, w, "light_blue_rug") for q in (x - 1, x, x + 1) for w in (z + 1, z + 2, z + 3)]; [a.box(q, F + 5, z, q, F + 5, z, "lantern") for q in (x - 4, x + 4)]; h.home((x + 4, z - 5)); h.look("gaze", (x - 4, z + 11, "s"), (x + 6, z + 11, "s")); h.look("wait", (x, z + 1, "n"), (x + 3, z + 1, "n")); return h


for f in (first_landing, amber_harbor, glasshouses, amber_steppe, far_coast, tranquility, underlight, farside, pillar_town, the_foundry, glass_field, bluehaven, rib_hall, aurora_house, cloud_dock, windward): f().done()
