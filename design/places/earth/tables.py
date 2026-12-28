"""Restaurants: a kitchen with a cook, tables, and somebody who brings what was ordered. One drawing each; the other worlds: worlds/tables.py."""
from house import *


def kitchen(a, xs, z, top="n"):
    """A row along a wall: one name for each block."""
    [a.put(x, F, z, n, top, on=n == "stove") for x, n in xs]


def ski_town():
    """A chalet with a roof down to the snow, a fire in the middle, and the smell of cheese as far as the lift."""
    h = House("earth_table_ski_town", "The Melted Horn", 36, 19, 36, "There are two dishes here, and both of them are cheese."); a = h.a
    a.box(5, G, 4, 30, G, 28, "spruce_planks"); a.room(7, G, 5, 28, F + 4, 20, "spruce_planks", "parquet", "spruce_planks"); a.box(7, F, 5, 28, F + 1, 20, "granite_bricks"); a.box(8, F, 6, 27, F + 5, 19, "air"); [a.box(x, F, z, x, F + 4, z, "spruce_log") for x in (7, 28) for z in (5, 20)]
    for k in range(12): y = F + 3 + k; a.box(4 + k, y, 3, 5 + k, y, 23, "slate_roof"); a.box(30 - k, y, 3, 31 - k, y, 23, "slate_roof"); [a.box(8 + max(0, k - 3), y, z, 27 - max(0, k - 3), y, z, "spruce_planks") if k > 1 and 8 + max(0, k - 3) <= 27 - max(0, k - 3) else None for z in (5, 20)]
    [a.box(x, F + 8 + d, 20, x, F + 9 + d, 20, "cottage_window_lit") for x, d in ((14, 0), (17, 2), (18, 2), (21, 0))]; [a.box(x, F + 1, 20, x + 2, F + 2, 20, "cottage_window_lit") for x in (9, 24)]; [a.box(x, F + 1, z, x, F + 2, z + 2, "cottage_window_lit") for x in (7, 28) for z in (10, 15)]
    a.box(16, F, 20, 19, F + 2, 20, "air"); a.box(25, F, 7, 27, F + 15, 9, "granite_bricks"); a.box(26, F + 13, 8, 26, F + 16, 8, "air"); a.put(24, F, 8, "fireplace", "e", on=True); a.box(11, F, 9, 20, F, 9, "spruce_planks"); a.put(12, F + 1, 9, "goods_bread"); a.put(18, F + 1, 9, "keg")
    kitchen(a, ((10, "fridge"), (11, "kitchen_counter"), (12, "stove"), (13, "stove"), (14, "kitchen_counter"), (15, "kitchen_sink"), (17, "wall_cabinet"), (18, "bookcase")), 6); h.keeper("cook", 13, 7, "s"); h.keeper("waiter", 21, 9, "s")
    h.table(11, 13, "spruce"); h.table(11, 17, "spruce", guest=True); h.table(17, 13, "spruce", "wens"); h.table(24, 13, "spruce"); h.table(24, 17, "spruce"); [a.box(x, F + 6, 13, x, F + 6, 13, "lantern") for x in (11, 24)]; a.put(18, F + 5, 13, "chandelier", on=True)
    a.box(6, G, 24, 29, G, 28, "spruce_planks"); h.table(9, 25, "spruce"); h.table(26, 25, "spruce", guest=True); [a.put(x, F, 28, "spruce_fence") for x in range(6, 30) if x < 15 or x > 20]; a.put(14, F, 25, "fire_pit", on=True); h.path(16, 21, 19, 31, "spruce_planks"); h.look("wait", (15, 11, "n"),); h.look("gaze", (22, 27, "s"),); h.home((14, 8), (20, 7)); return h


def riviera_town():
    """White steps down to a terrace of blue parasols; the house itself is hardly more than a kitchen with a view."""
    h = House("earth_table_riviera_town", "Terrazza Blu", 36, 13, 36, "The view is on the menu. The fish changes daily, the view doesn't."); a = h.a
    a.box(3, G, 4, 32, G, 31, "polished_limestone"); a.room(6, G, 4, 29, F + 4, 12, "plaster_white", "terracotta_tiles", "roof_tile_red"); a.box(7, F, 5, 28, F + 3, 11, "air"); a.box(5, F + 4, 3, 30, F + 4, 13, "roof_tile_red"); a.box(6, F + 5, 5, 29, F + 5, 11, "roof_tile_red"); a.box(8, F + 6, 7, 27, F + 6, 9, "roof_tile_red")
    for x in (9, 14, 19, 24): a.box(x, F, 12, x + 2, F + 2, 12, "air"); a.box(x + 1, F + 3, 12, x + 1, F + 3, 12, "air")
    a.box(8, F, 9, 22, F, 9, "mosaic_blue"); a.put(10, F + 1, 9, "goods_fish"); a.put(14, F + 1, 9, "goods_fruit"); a.put(19, F + 1, 9, "keg"); kitchen(a, ((9, "kitchen_counter"), (10, "stove"), (11, "stove"), (12, "kitchen_counter"), (13, "kitchen_sink"), (15, "fridge"), (17, "wall_cabinet"), (20, "bookcase"), (27, "tall_plant")), 5); h.keeper("cook", 11, 6, "s"); h.keeper("waiter", 24, 9, "s")
    for x, z, g in ((8, 17, False), (15, 17, False), (21, 17, True), (28, 17, False), (8, 23, True), (14, 24, False), (22, 24, False), (28, 23, False)): h.table(x, z, "birch", "we" if z < 20 else "ns", guest=g, table="round_table")
    for x, z in ((8, 20), (15, 20), (21, 20), (28, 20)): a.box(x, F, z, x, F + 4, z, "birch_log"); [a.box(x - w, F + 4 + (w < 2), z - 4, x + w, F + 4 + (w < 2), z + 4, "awning_blue") for w in (3, 1)]
    [a.box(x, F, 30, x, F, 30, "white_concrete") for x in range(4, 32) if x < 16 or x > 20]; [a.box(x, F + 1, 30, x, F + 1, 30, "lavender") for x in (5, 9, 13, 23, 27, 31)]; [a.box(x, F, 30, x, F, 30, "mosaic_blue") for x in (4, 15, 21, 31)]; h.path(16, 21, 20, 32, "polished_limestone"); [a.box(x, F + 3, 10, x, F + 3, 10, "lantern") for x in (10, 18, 26)]
    h.look("wait", (18, 14, "n")); h.look("gaze", (11, 28, "s"), (25, 28, "s")); h.home((25, 7), (27, 7)); a.tree(3, F, 32, 0.6, "cypress_log", "cypress_leaves"); a.tree(32, F, 32, 0.6, "cypress_log", "cypress_leaves", 2); return h


def mountain_village():
    """A tea house of red lacquer that stands in its own pond; one crosses a small bridge and lowers the voice."""
    h = House("earth_table_mountain_village", "House of the Nine Dumplings", 36, 18, 36, "The ninth dumpling is for the carp. It is their pond."); a = h.a
    a.cyl(18, 1, 15, 15.4, G, "stone"); a.cyl(18, 2, 15, 14.2, G, "water"); a.cyl(18, G, 15, 15.6, G, "mossy_cobblestone", inner=14.2); a.box(7, 1, 5, 29, G, 23, "stone_bricks"); a.box(7, G, 5, 29, G, 23, "cherry_planks"); a.box(9, F, 6, 27, F, 6, "red_lacquer")
    for x in (8, 13, 23, 28): [a.box(x, F, z, x, F + 4, z, "red_lacquer") for z in (6, 14, 22)]
    a.box(8, F, 6, 28, F + 3, 6, "plaster_white"); a.box(8, F, 6, 8, F + 3, 12, "plaster_white"); a.box(28, F, 6, 28, F + 3, 12, "plaster_white"); [a.box(x, F + 1, 6, x + 1, F + 2, 6, "white_glass") for x in (11, 17, 23)]
    for k in range(7): a.box(5 + k, F + 5 + k, 3 + k, 31 - k, F + 5 + k, 25 - k, "roof_slate"); a.box(6 + k, F + 5 + k, 4 + k, 30 - k, F + 5 + k, 24 - k, "cherry_planks" if k == 0 else "roof_slate")
    [a.box(x, F + 6, z, x, F + 7, z, "red_lacquer") for x in (5, 31) for z in (3, 25)]; a.box(13, F + 12, 13, 23, F + 12, 15, "red_lacquer"); a.box(12, F + 13, 14, 12, F + 14, 14, "gold_block"); a.box(24, F + 13, 14, 24, F + 14, 14, "gold_block")
    a.box(10, F, 10, 22, F, 10, "cherry_planks"); a.put(12, F + 1, 10, "tea_set"); a.put(20, F + 1, 10, "goods_greens"); kitchen(a, ((10, "kitchen_counter"), (11, "stove"), (12, "stove"), (13, "kitchen_counter"), (14, "kitchen_sink"), (20, "bookcase"), (22, "wall_cabinet")), 7); h.keeper("cook", 12, 8, "s"); h.keeper("waiter", 24, 10, "s")
    for x, z, g in ((11, 14, False), (18, 14, False), (25, 14, True), (11, 19, True), (25, 19, False)): h.table(x, z, "cherry", "we", guest=g)
    for x, z in ((8, 24), (28, 24), (18, 24)): a.box(x, F + 4, z, x, F + 4, z, "paper_lantern")
    [a.box(x, F + 4, z, x, F + 4, z, "paper_lantern") for x in (15, 21) for z in (12, 17)]; a.box(16, G, 23, 20, G, 32, "cherry_planks"); a.box(16, F, 23, 20, F + 3, 32, "air"); [a.put(x, F, z, "cherry_fence") for x in (15, 21) for z in range(24, 30)]; a.box(15, G, 24, 15, G, 30, "cherry_planks"); a.box(21, G, 24, 21, G, 30, "cherry_planks"); [a.box(x, F, z, x, F, z, "lily_pad") for x, z in ((6, 25), (10, 27), (27, 27), (31, 14), (4, 13))]
    h.look("wait", (18, 12, "n")); h.look("gaze", (15, 22, "s"), (21, 22, "s")); h.home((17, 8), (25, 8)); return h


def last_chance():
    """A dining car of steel that ran out of rails, with red seats and a sign that counts the miles."""
    h = House("earth_table_last_chance", "The Last Plate", 36, 17, 36, "Next food in 300 kilometres. We checked. It is also ours."); a = h.a
    a.box(2, G, 4, 33, G, 25, "asphalt"); a.box(4, F, 7, 31, F, 17, "steel_block"); a.box(4, F, 7, 31, F + 4, 17, "steel_block"); a.box(5, F, 8, 30, F + 4, 16, "air"); a.box(5, G, 8, 30, G, 16, "checker_tiles"); a.box(4, F + 1, 7, 31, F + 1, 7, "red_concrete"); a.box(4, F + 1, 17, 31, F + 1, 17, "red_concrete"); a.box(6, F + 2, 17, 29, F + 3, 17, "glass"); a.box(6, F + 2, 7, 29, F + 3, 7, "glass"); [a.box(x, F + 2, z, x, F + 3, z, "steel_block") for x in (11, 24) for z in (7, 17)]
    a.box(4, F + 5, 8, 31, F + 5, 16, "steel_block"); a.box(5, F + 6, 10, 30, F + 6, 14, "steel_block"); [a.box(x, F + 1, 9, x, F + 3, 15, "glass") for x in (4, 31)]; a.box(16, F, 17, 19, F + 2, 17, "air"); [a.box(x, F, z, x + 1, F, z, "black_concrete") for x in (6, 28) for z in (6, 18)]
    a.box(8, F, 10, 27, F, 10, "red_concrete"); a.put(9, F + 1, 10, "goods_bread"); a.put(17, F + 1, 10, "radio"); a.put(26, F + 1, 10, "keg"); kitchen(a, ((9, "fridge"), (10, "kitchen_counter"), (11, "stove"), (12, "stove"), (13, "kitchen_counter"), (14, "kitchen_sink"), (22, "wall_cabinet"), (24, "bookcase")), 8); h.keeper("cook", 12, 9, "s"); h.keeper("waiter", 28, 10, "s")
    for x, g in ((7, False), (12, True), (23, False), (28, False)): h.table(x, 14, "oak", "we", guest=g, chair="red_armchair", table="painted_red_table")
    a.put(5, F, 9, "record_player", "w"); [a.put(x, F + 4, 13, "ceiling_light", on=True) for x in (8, 15, 21, 27)]
    a.box(5, F, 22, 5, F + 11, 22, "steel_beam"); a.box(6, F + 6, 22, 14, F + 10, 22, "red_concrete"); a.box(5, F + 5, 22, 15, F + 5, 22, "amber_lamp"); a.box(5, F + 11, 22, 15, F + 11, 22, "amber_lamp")
    for j, row in enumerate(("#.#.#.#", "#.#.#.#", "###.#.#", ".#..#.#", ".#..###")): [a.box(7 + i, F + 10 - j, 22, 7 + i, F + 10 - j, 22, "amber_lamp") for i, q in enumerate(row) if q == "#"]
    h.table(25, 22, "oak", "we", table="round_table"); a.put(27, F, 23, "parasol"); h.path(16, 18, 19, 31, "asphalt_line"); h.look("wait", (18, 13, "n")); h.look("gaze", (13, 24, "s"), (22, 26, "s")); h.home((20, 9), (25, 9)); return h


def qorimarka():
    """High walls of fitted stone without mortar, a thatched roof, and a kitchen fire that has not gone out in years."""
    h = House("earth_table_qorimarka", "Mama Illari's Kitchen", 36, 18, 36, "Eat first. Then you may say that you are not hungry."); a = h.a
    r = rng("illari"); a.box(4, G, 4, 31, G, 28, "path_stones"); a.room(6, G, 5, 29, F + 4, 20, "andesite_bricks", "polished_granite", None); a.box(7, F, 6, 28, F + 5, 19, "air")
    for x in range(6, 30):
        for z in (5, 20):
            for y in range(F, F + 5):
                if r.random() < 0.35: a.box(x, y, z, x, y, z, "andesite" if r.random() < 0.6 else "grey_ashlar")
    for k in range(9): a.box(4, F + 5 + k, 3 + k, 31, F + 5 + k, 4 + k, "roof_thatch"); a.box(4, F + 5 + k, 21 - k, 31, F + 5 + k, 22 - k, "roof_thatch"); [a.box(x, F + 5 + k, 5 + k, x, F + 5 + k, 20 - k, "ochre_bricks") if 5 + k <= 20 - k else None for x in (6, 29)]
    for x0 in (9, 24): [a.box(x0 + (y > F + 2), y, 20, x0 + 2 - (y > F + 2), y, 20, "air") for y in range(F + 1, F + 4)]; 
    [a.box(16, y, 20, 19, y, 20, "air") for y in range(F, F + 3)]; a.box(17, F + 3, 20, 18, F + 3, 20, "air"); a.box(15, F + 4, 21, 20, F + 4, 21, "gold_block"); [a.box(x, F, 21, x, F + 3, 21, "andesite_bricks") for x in (15, 20)]
    a.box(9, F, 9, 21, F, 9, "andesite_bricks"); a.put(11, F + 1, 9, "goods_greens"); a.put(15, F + 1, 9, "stew_pot"); a.put(19, F + 1, 9, "goods_fruit"); kitchen(a, ((9, "kitchen_counter"), (10, "stove"), (11, "furnace"), (12, "stove"), (13, "kitchen_counter"), (15, "kitchen_sink"), (20, "bookcase")), 6); h.keeper("cook", 12, 7, "s"); h.keeper("waiter", 23, 9, "s")
    for x, z, s, g in ((10, 13, "we", False), (17, 13, "wens", False), (25, 13, "we", False), (10, 17, "we", True), (25, 17, "we", False)): h.table(x, z, "acacia", s, guest=g)
    [a.box(x, F + 4, z, x, F + 4, z, "lantern") for x in (9, 26) for z in (11, 16)]; [a.box(x, F + 9, 12, x, F + 9, 12, "lantern") for x in (13, 22)]; [a.box(x, F, z, x, F + 1, z, "red_wool" if x % 2 else "yellow_wool") for x, z in ((7, 11), (28, 11))]; a.box(5, F, 24, 9, F, 27, "farmland"); [a.box(x, F + 1, z, x, F + 1, z, "corn_crop" if x < 7 else "potato_crop") for x in range(5, 10) for z in range(24, 28)]; h.table(26, 25, "acacia"); h.path(16, 21, 19, 31, "path_stones"); h.look("wait", (15, 11, "n")); h.look("gaze", (12, 26, "s"), (22, 27, "s")); h.home((17, 7), (26, 7)); return h


def boca_do_sol():
    """Four posts, a roof of palm leaves, a fire, and the sand for a floor."""
    h = House("earth_table_boca_do_sol", "Brasa da Praia", 36, 14, 36, "No walls, no shoes, no hurry."); a = h.a
    h.ground("sand"); a.cyl(18, G, 13, 10.5, G, "palm_planks"); [a.box(x, F, z, x, F + 5, z, "palm_log") for x, z in ((10, 7), (26, 7), (10, 19), (26, 19))]; a.cone(18, F + 5, 13, 13.4, F + 10, "roof_thatch", 1.5); a.cone(18, F + 5, 13, 11.8, F + 8, "air", 1.5); [a.box(x, F + 5, z, x, F + 5, z, "palm_log") for x, z in ((10, 7), (26, 7), (10, 19), (26, 19))]
    a.cyl(18, F, 11, 4.4, F, "driftwood", inner=3.4); a.box(14, F, 6, 22, F, 8, "air"); a.put(17, F, 8, "stove", "n", on=True); a.put(18, F, 8, "stove", "n", on=True); a.put(16, F, 8, "kitchen_counter"); a.put(19, F, 8, "kitchen_sink"); a.put(20, F, 8, "fridge"); a.box(15, F, 7, 21, F, 7, "driftwood"); a.put(15, F + 1, 12, "goods_fish") if a.v[15, F, 12] > 1 else None; a.put(20, F + 1, 14, "goods_fruit") if a.v[20, F, 14] > 1 else a.put(21, F + 1, 13, "goods_fruit") if a.v[21, F, 13] > 1 else None; a.put(18, F + 1, 15, "keg") if a.v[18, F, 15] > 1 else None
    h.keeper("cook", 18, 10, "s"); h.keeper("waiter", 24, 11, "s")
    for x, z, s, g in ((12, 16, "we", False), (24, 16, "we", False), (18, 18, "we", False), (7, 23, "ns", True), (13, 26, "we", False), (25, 25, "we", True), (30, 21, "ns", False)): h.table(x, z, "palm", s, guest=g, table="round_table" if z > 20 else None)
    [a.put(x, F, z, "parasol") for x, z in ((8, 24), (13, 27), (25, 26), (31, 22))]; a.box(18, F + 8, 13, 18, F + 8, 13, "lantern"); [a.box(x, F + 4, z, x, F + 4, z, "lantern") for x, z in ((10, 8), (26, 8), (10, 18), (26, 18))]; a.put(19, F, 29, "fire_pit", on=True); a.tree(4, F, 12, 0.8, "palm_log", "palm_leaves"); a.tree(32, F, 9, 0.9, "palm_log", "palm_leaves", 3); h.path(16, 21, 20, 24, "palm_planks"); h.look("wait", (21, 17, "n")); h.look("gaze", (16, 30, "s"), (22, 30, "s")); h.home((17, 11), (19, 11)); return h


for f in (ski_town, riviera_town, mountain_village, last_chance, qorimarka, boca_do_sol): f().done()
