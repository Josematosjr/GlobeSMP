"""The offices of Meridian Transport on Earth, in and beside towns. Each was built by the people who live there, out of what they had.
What an office needs: a counter (desk), somebody behind it (comes with it), a place to wait, and level ground for a ship (deck)."""
from house import *


def riviera():
    """An ochre villa on the shore: a loggia with three arches, a red hipped roof, a square tower with a view."""
    h = House("earth_meridian_riviera_town", "Meridian Riviera", 44, 24, 46, "Short hops along the coast, and long ones for people who missed the short ones."); a = h.a
    h.ground("sand"); h.deck(22, 33, 10, "polished_limestone", "terracotta_tiles", "pad_lamp", "round", "blue_concrete"); h.path(20, 18, 24, 23, "terracotta_tiles")
    a.room(8, G, 4, 34, F + 5, 14, "plaster_ochre", "checker_tiles"); a.box(8, F + 5, 4, 34, F + 5, 14, "plaster_white"); a.box(8, F, 4, 34, F, 4, "worn_limestone"); a.box(8, G, 15, 34, G, 18, "terracotta_tiles"); a.box(8, F, 15, 34, F + 4, 18, "air")
    for x in (10, 18, 26):                                                  # the loggia
        for q in range(7): a.box(x + q, F + (2 if q in (0, 6) else 3 if q in (1, 5) else 4), 18, x + q, F + 4, 18, "plaster_ochre")
    [a.box(x, F, 18, x, F + 4, 18, "polished_limestone") for x in (9, 17, 25, 33)]; a.box(8, F + 5, 14, 34, F + 5, 18, "plaster_white"); a.hip(8, F + 6, 4, 34, 18, "roof_tile_red", 1)
    a.room(29, F, 1, 35, F + 13, 7, "plaster_ochre"); a.box(30, F + 9, 2, 34, F + 9, 6, "oak_planks"); [a.box(*q, "air") for q in ((31, F + 10, 1, 33, F + 12, 1), (31, F + 10, 7, 33, F + 12, 7), (29, F + 10, 3, 29, F + 12, 5), (35, F + 10, 3, 35, F + 12, 5))]; a.hip(29, F + 14, 1, 35, 7, "roof_tile_red", 1); a.box(31, F, 7, 33, F + 2, 7, "air")
    a.box(19, F, 14, 23, F + 2, 14, "air"); [a.put(x, F + 1, 14, "blue_curtain", "s") for x in ()]; a.windows(8, F + 1, 14, 17, F + 2, 14, "cottage_window_lit", 2, 2, 2); a.windows(25, F + 1, 14, 34, F + 2, 14, "cottage_window_lit", 2, 2, 2); a.windows(8, F + 1, 4, 28, F + 3, 4, "glass", 2, 2, 3)
    h.sign(30, F + 5, 7, "s", "white_concrete", None); h.sign(20, F + 6, 19, "s", "yellow_concrete", "blue_concrete", "white_concrete")
    a.box(18, F, 7, 24, F, 7, "polished_limestone"); h.desk(21, 7); [a.put(x, F + 1, 7, n) for x, n in ((18, "goods_flowers"), (24, "desk_globe"))]; a.put(20, F, 5, "bookcase"); a.put(23, F, 5, "wall_cabinet"); a.box(18, F + 2, 4, 24, F + 4, 4, "mosaic_blue")
    [h.chair(x, 12, "blue_sofa", "s") for x in (10, 13)]; a.put(9, F, 9, "aquarium", "w"); a.put(33, F, 12, "tall_plant"); [h.chair(x, 9, "blue_armchair", "n", guest=x == 28) for x in (26, 28)]; a.put(27, F, 11, "coffee_table"); [a.put(x, F + 4, 10, "ceiling_light", on=True) for x in (13, 21, 29)]
    [h.chair(x, 16, "bench", "n", guest=x == 13) for x in (12, 13, 29, 30)]; a.cypress(4, F, 16, 10); a.cypress(39, F, 16, 12); a.palm(5, F, 26, 8); h.home((32, 3)); h.look("gaze", (22, 21, "s"), (16, 20, "s")); h.look("wait", (21, 11, "n"), (16, 11, "e")); return h


def maple_court():
    """A travel agency of the sixties: a roof like a gull's wings, one long pane of glass, a stone chimney wall and a sign as tall as a tree."""
    h = House("earth_meridian_maple_court", "Meridian Maple Court", 46, 20, 44, "Commuters, mostly. They know the way and will tell you."); a = h.a
    h.ground("grass_block", plants=("clover", "tall_grass")); h.deck(31, 31, 10, "asphalt", "white_concrete", "pad_lamp", "soft", "orange_trim"); h.path(8, 19, 34, 21, "pavement"); h.path(8, 22, 18, 40, "asphalt"); [a.box(x, G, 26, x, G, 36, "asphalt_line") for x in (11, 15)]
    a.room(6, G, 5, 36, F + 7, 18, "birch_planks", "parquet"); a.box(6, F + 4, 5, 36, F + 7, 18, "air"); a.box(8, F, 18, 35, F + 3, 18, "glass"); a.box(6, F, 5, 6, F + 5, 18, "cobblestone"); a.box(36, F, 5, 36, F + 4, 18, "brick_block")
    for x in range(4, 40):                                                  # both wings rise from the middle
        y = F + 4 + round(abs(x - 19) * 0.24); a.box(x, y, 3, x, y, 20, "white_concrete"); a.box(x, y + 1, 3, x, y + 1, 20, "roof_slate"); a.box(x, y, 20, x, y, 20, "orange_trim"); [a.box(x, F + 4, z, x, y - 1, z, "glass" if z == 18 else "birch_planks") for z in (5, 18) if 6 < x < 36]
    a.box(5, F, 8, 7, F + 11, 11, "cobblestone"); a.put(8, F, 9, "fireplace", "w", on=True); a.box(20, F, 18, 22, F + 2, 18, "air"); [a.box(x, F, 18, x, F + 4, 18, "white_steel") for x in (13, 19, 23, 29)]
    a.box(41, F, 14, 41, F + 11, 15, "white_steel"); h.sign(39, F + 9, 16, "s", "yellow_concrete", "orange_concrete", "white_concrete")
    a.box(15, F, 9, 24, F, 9, "red_concrete"); a.box(15, F, 7, 15, F, 9, "red_concrete"); h.desk(19, 9); a.put(16, F + 1, 9, "table_lamp"); a.put(22, F + 1, 9, "radio"); [a.put(x, F, 6, "bookcase") for x in (17, 21)]; a.put(19, F + 2, 6, "wall_clock"); a.put(23, F + 2, 6, "picture_ship"); a.put(14, F + 2, 6, "picture_planet")
    [h.chair(x, z, n, b) for x, z, n, b in ((29, 9, "orange_bean_bag", "n"), (32, 11, "yellow_bean_bag", "e"), (10, 9, "lime_armchair", "e"))]; a.put(30, F, 12, "coffee_table"); [a.put(x, F, 14, "orange_rug") for x in (29, 30, 31)]; h.chair(26, 16, "cyan_sofa", "s", guest=True); h.chair(34, 8, "arcade", "n") if False else a.put(34, F, 7, "arcade"); [a.put(x, F + 4, 12, "pendant_lamp", on=True) for x in (12, 20, 28)]
    a.put(9, F, 16, "tall_plant"); a.tree(41, F, 26, 1.0, "maple_log", "maple_leaves"); a.car(9, F, 29, "z", "container_blue"); h.home((34, 6)); h.look("wait", (19, 14, "n"), (24, 13, "w")); h.look("gaze", (18, 21, "s"), (10, 13, "w")); return h


def valle_florido():
    """A white hacienda round a small court: an arcade on wooden posts, a bell in the gable, flowers in every corner."""
    h = House("earth_meridian_valle_florido", "Meridian Valle Florido", 44, 20, 46, "Mountains on one side, forest on the other, and somebody always wants to go to both."); a = h.a
    h.ground("coarse_dirt"); h.deck(22, 34, 10, "ochre_bricks", "red_brick_old", "pad_lamp", "square", "plaster_white"); a.room(5, G, 3, 39, F + 4, 9, "plaster_white", "terracotta"); a.room(5, G, 9, 12, F + 4, 21, "plaster_white", "terracotta"); a.room(32, G, 9, 39, F + 4, 21, "plaster_white", "terracotta")
    a.gable(5, F + 5, 3, 39, 9, "roof_tile_brown", "plaster_white", "x"); a.gable(5, F + 5, 9, 12, 21, "roof_tile_brown", "plaster_white", "z"); a.gable(32, F + 5, 9, 39, 21, "roof_tile_brown", "plaster_white", "z"); a.box(6, F, 8, 11, F + 3, 10, "air"); a.box(33, F, 8, 38, F + 3, 10, "air")
    a.box(13, G, 10, 31, G, 22, "path_stones"); a.box(13, F, 10, 31, F + 3, 22, "air"); [a.box(x, F, 12, x, F + 2, 12, "acacia_log") for x in range(13, 32, 3) if x != 22]; [a.box(13, F + 4 - (z == 12), z, 31, F + 4 - (z == 12), z, "roof_tile_brown") for z in (10, 11, 12)]
    a.box(18, F, 2, 26, F + 11, 3, "plaster_white"); a.box(18, F + 10, 2, 19, F + 11, 3, "air"); a.box(25, F + 10, 2, 26, F + 11, 3, "air"); a.box(20, F + 11, 2, 24, F + 12, 3, "plaster_white"); a.box(21, F + 8, 2, 23, F + 10, 3, "air"); a.box(22, F + 9, 2, 22, F + 10, 2, "gold_block")
    from town import fountain; fountain(a, 22, F, 17, 3, "ochre_bricks"); [a.box(x, F, z, x, F, z, "rose_marble") or a.box(x, F + 1, z, x, F + 1, z, n) for x, z, n in ((14, 14, "tulip"), (30, 14, "sunflower"), (14, 21, "poppy"), (30, 21, "lavender"))]
    [h.door(x, z, "acacia", k) for x, z, k in ((12, 16, "w"), (32, 16, "w"))]; a.box(20, F, 9, 24, F + 2, 9, "air"); [a.box(x, F + 1, 9, x + 1, F + 2, 9, "cottage_window_lit") for x in (15, 28)]; [a.box(x, F + 1, z, x, F + 2, z + 1, "cottage_window_lit") for x in (5, 39) for z in (12, 17)]
    a.box(18, F, 6, 26, F, 6, "painted_red_planks"); h.desk(22, 6); a.put(19, F + 1, 6, "goods_flowers"); a.put(25, F + 1, 6, "vase"); a.put(20, F, 4, "bookcase"); a.put(24, F, 4, "barrel") if "barrel" in furniture() else a.box(24, F, 4, 24, F, 4, "barrel"); h.sign(20, F + 5, 10, "s", "red_concrete", "plaster_white", "ochre_bricks")
    h.table(9, 14, "acacia", "we", top="tea_set"); [h.chair(6, z, "red_armchair", "w", guest=z == 19) for z in (17, 19)]; a.put(35, F, 12, "dresser", "n"); h.chair(37, 15, "yellow_sofa", "e"); a.put(34, F, 19, "potted_plant"); [a.put(x, F + 3, z, "pendant_lamp", on=True) for x, z in ((8, 14), (22, 7), (36, 15))]
    [h.chair(x, 11, "bench", "n", guest=x == 16) for x in (15, 16, 28)]; h.home((37, 5)); h.look("gaze", (22, 13, "s"), (18, 17, "e")); h.look("wait", (21, 11, "n"), (17, 7, "e")); return h


def nine_mouths():
    """A river house on stilts under two curved roofs, with paper lanterns all around."""
    h = House("earth_meridian_nine_mouths", "Meridian Nine Mouths", 44, 24, 46, "The river has nine mouths and no bridge. Business is good."); a = h.a
    h.deck(22, 34, 10, "bamboo_planks", "red_lacquer", "paper_lantern", "soft", "gold_block"); Y = F + 3
    a.box(9, Y - 1, 3, 35, Y - 1, 19, "mangrove_planks"); [a.box(x, 1, z, x, Y - 2, z, "mangrove_log") for x in (9, 18, 26, 35) for z in (3, 11, 19)]; a.box(9, Y, 3, 35, Y + 12, 19, "air"); a.room(12, Y - 1, 5, 32, Y + 3, 14, "bamboo_planks", "mangrove_planks")
    [a.box(x, Y, z, x, Y + 3, z, "red_lacquer") for x in (12, 19, 25, 32) for z in (5, 14)]; a.box(13, Y + 4, 6, 31, Y + 4, 13, "bamboo_planks"); [a.box(x, Y, 17, x, Y + 2, 17, "red_lacquer") for x in (12, 32)]
    for k in range(3): a.walls(9 + k * 2, Y + 4 + k, 2 + k * 2, 35 - k * 2, Y + 4 + k, 18 - k * 2, "roof_slate", 2)
    [a.box(x, Y + 5, z, x, Y + 5, z, "gold_block") for x in (9, 35) for z in (2, 18)]; a.room(16, Y + 5, 7, 28, Y + 8, 12, "red_lacquer"); a.windows(16, Y + 6, 7, 28, Y + 7, 12, "yellow_glass", 2, 2, 2)
    for k in range(3): a.walls(14 + k * 2, Y + 9 + k, 5 + k * 1, 30 - k * 2, Y + 9 + k, 14 - k * 1, "roof_slate", 2)
    a.box(19, Y + 11, 8, 25, Y + 11, 11, "roof_slate"); a.box(18, Y + 12, 9, 26, Y + 12, 10, "roof_slate"); [a.box(x, Y + 12, 9, x, Y + 13, 9, "gold_block") for x in (17, 27)]
    a.flight(22, G, 23, 0, -1, 4, "mangrove_planks", 2, under=G); a.box(20, Y, 14, 24, Y + 2, 14, "air"); [a.put(x, Y, 19, "mangrove_fence") for x in range(9, 36) if not 20 <= x <= 24]; [a.box(x, Y + 3, z, x, Y + 3, z, "paper_lantern") for x in (10, 14, 18, 26, 30, 34) for z in (18,)]
    [a.box(x, Y + 1, 14, x + 1, Y + 2, 14, "yellow_glass") for x in (14, 17, 26, 29)]; [a.box(x, Y + 1, z, x, Y + 2, z + 1, "yellow_glass") for x in (12, 32) for z in (7, 10)]
    a.box(18, Y, 8, 26, Y, 8, "mangrove_planks"); h.desk(22, 8, y=Y); a.put(19, Y + 1, 8, "tea_set"); a.put(25, Y + 1, 8, "goods_fish"); a.put(16, Y, 6, "bookcase"); a.put(28, Y, 6, "bookcase"); a.put(22, Y + 2, 6, "picture_abstract")
    h.sign(20, Y + 5, 13, "s", "gold_block", "red_lacquer"); [h.chair(x, 12, "bamboo_chair", "s", Y, x == 14) for x in (14, 16, 28, 30)]; a.put(15, Y, 11, "coffee_table"); a.put(31, Y, 6, "tall_plant"); [a.box(x, Y + 3, 10, x, Y + 3, 10, "paper_lantern") for x in (15, 22, 29)]
    [h.chair(x, 16, "bench", "n", Y, x == 27) for x in (16, 27)]; h.spot("home", 13, 6, y=Y); [h.spot("gaze", x, 18, "s", Y) for x in (14, 30)]; h.spot("wait", 22, 12, "n", Y); h.spot("wait", 25, 11, "n", Y)
    [a.box(x, F, z, x, F, z, "bamboo_log") or a.box(x, F + 1, z, x, F + 5, z, "bamboo_log") or a.box(x, F + 5, z, x + 1, F + 7, z, "bamboo_leaves") for x, z in ((3, 10), (5, 14), (4, 18), (40, 8), (38, 13))]; return h


def mbuyuni():
    """Three round houses with grass roofs, grown into each other like bubbles, and a fire pit where people wait."""
    h = House("earth_meridian_mbuyuni", "Meridian Mbuyuni", 46, 22, 46, "Research crews, travellers, and a goat that has its own account."); a = h.a
    h.ground("savanna_grass", plants=("dry_grass",) if "dry_grass" in colors() else ()); h.deck(30, 34, 10, "red_clay", "ochre_bricks", "pad_lamp", "round", "chalk")
    R = ((14, 13, 7.6, "ochre_bricks"), (28, 10, 6.6, "mud_plaster"), (39, 17, 4.6, "red_claystone"))
    for x, z, r, w in R: a.cyl(x, G, z, r, G, "polished_granite"); a.cyl(x, F, z, r, F + 3, w); a.cyl(x, F + 1, z, r, F + 1, "chalk_bricks")
    for x, z, r, w in R: a.cyl(x, F, z, r - 1.1, F + 3, "air")
    for x, z, r, w in R: a.cone(x, F + 4, z, r + 2, F + 4 + int(r + 2), "roof_thatch", 0.4); a.cone(x, F + 4, z, r - 1, F + 1 + int(r), "air", 0.2)
    a.box(20, F, 11, 23, F + 2, 13, "air"); a.box(33, F, 12, 36, F + 2, 14, "air"); a.box(13, F, 19, 16, F + 2, 21, "air"); a.box(27, F, 15, 29, F + 2, 17, "air")
    a.cyl(14, F, 10, 2.4, F, "acacia_log", inner=1.3); a.box(12, F, 8, 16, F, 9, "air"); a.box(12, F, 10, 16, F, 10, "acacia_planks"); h.desk(14, 10); a.put(12, F + 1, 10, "goods_fruit"); a.put(16, F + 1, 10, "vase"); a.put(14, F, 7, "bookcase") if False else a.put(13, F, 7, "wall_shelf")
    h.sign(38, F, 26, "s", "red_clay", None) if False else h.sign(3, F + 1, 24, "s", "yellow_concrete", "acacia_planks", "acacia_log"); a.box(2, F, 24, 2, F, 24, "acacia_log"); a.box(8, F, 24, 8, F, 24, "acacia_log")
    [h.chair(x, z, "orange_bean_bag", b, guest=g) for x, z, b, g in ((9, 13, "w", False), (10, 16, "w", True), (18, 16, "e", False))]; h.table(28, 9, "acacia", "wen", top="goods_bread"); a.put(31, F, 7, "tall_plant"); a.put(25, F, 7, "barrel") if "barrel" in furniture() else a.box(25, F, 7, 25, F, 7, "barrel"); a.put(39, F, 16, "red_bed", "n"); h.home((40, 19)); [a.box(x, F + 5, z, x, F + 5, z, "lantern") for x, z in ((14, 13), (28, 10))]
    a.put(9, F, 32, "fire_pit", on=True); [h.chair(x, z, "bench", b, guest=g) for x, z, b, g in ((9, 29, "n", False), (6, 32, "w", True), (12, 32, "e", False), (9, 35, "s", True))]; h.look("gaze", (20, 24, "s"), (16, 25, "w")); h.look("wait", (14, 14, "n"), (17, 13, "n")); a.tree(42, F, 7, 1.0, "acacia_log", "acacia_leaves"); return h


def boca_do_sol():
    """A wooden house on posts, every wall another color, with a tin roof, a porch and hanging chairs for the hours when it rains."""
    h = House("earth_meridian_boca_do_sol", "Meridian Boca do Sol", 44, 20, 46, "Flights at eight, at noon and whenever the rain stops."); a = h.a; Y = F + 3
    h.ground("jungle_grass", plants=("fern", "big_fern")); h.deck(27, 34, 10, "palm_planks", "blue_concrete", "pad_lamp", "square", "yellow_concrete")
    [a.box(x, 1, z, x, Y - 2, z, "palm_log") for x in range(6, 33, 6) for z in (4, 10, 16, 20)]; a.box(5, Y - 1, 3, 32, Y - 1, 21, "palm_planks"); a.box(5, Y, 3, 32, Y + 8, 21, "air"); a.room(6, Y - 1, 4, 31, Y + 3, 16, "plaster_blue", "palm_planks"); a.box(6, Y, 4, 14, Y + 3, 4, "plaster_rose"); a.box(6, Y, 4, 6, Y + 3, 16, "plaster_rose"); a.box(31, Y, 4, 31, Y + 3, 16, "yellow_concrete"); a.box(15, Y, 16, 22, Y + 3, 16, "yellow_concrete"); a.box(6, Y, 16, 14, Y + 3, 16, "plaster_rose")
    [a.box(x, Y, z, x, Y + 3, z, "white_concrete") for x in (6, 14, 23, 31) for z in (4, 16)]
    for k in range(10): a.box(4, Y + 4 + k // 2, 2 + k, 33, Y + 4 + k // 2, 2 + k, "corrugated_metal"); a.box(4, Y + 4 + k // 2, 21 - k, 33, Y + 4 + k // 2, 21 - k, "corrugated_metal"); [a.box(e, Y + 4, 2 + k, e, Y + 3 + k // 2, 21 - k, "plaster_blue") for e in (6, 31) if 1 < k]
    [a.put(x, Y, 21, "palm_fence") for x in range(5, 33) if not 17 <= x <= 20]; [a.box(x, Y, 21, x, Y + 3, 21, "palm_log") for x in (5, 16, 21, 32)]; a.flight(18, G, 25, 0, -1, 4, "palm_planks", 1, under=G); a.box(17, Y, 16, 19, Y + 2, 16, "air"); [a.box(x, Y + 1, z, x + 1, Y + 2, z, "glass") for x in (8, 11, 25, 28) for z in (4, 16)]
    a.box(15, Y, 8, 22, Y, 8, "yellow_concrete"); h.desk(18, 8, y=Y); a.put(16, Y + 1, 8, "goods_fruit"); a.put(21, Y + 1, 8, "radio"); a.put(15, Y, 5, "bookcase"); a.put(20, Y, 5, "fridge"); h.sign(16, Y + 5, 21, "s", "yellow_concrete", "blue_concrete", "white_concrete"); a.box(15, Y + 4, 21, 21, Y + 4, 21, "white_concrete")
    [h.chair(x, 19, "hanging_chair", "n", Y, x == 8) for x in (8, 11, 25)]; [a.box(x, Y + 3, 19, x, Y + 4, 19, "palm_planks") for x in (8, 11, 25)]; [h.chair(x, 14, n, "s", Y) for x, n in ((9, "green_sofa"), (27, "yellow_armchair"), (29, "yellow_armchair"))]; a.put(28, Y, 11, "tall_plant"); a.put(8, Y, 7, "aquarium", "w"); [a.put(x, Y + 3, 11, "ceiling_light", on=True) for x in (10, 18, 27)]
    h.spot("home", 29, 6, y=Y); h.spot("gaze", 29, 20, "s", Y); h.spot("gaze", 14, 20, "s", Y); h.spot("wait", 18, 12, "n", Y); h.spot("wait", 21, 11, "n", Y); a.palm(38, F, 14, 9, 1); a.palm(4, F, 30, 10, 2); return h


def last_chance():
    """The old stage depot: a false front of boards, a porch roof on posts, a water tower, and a sign that was painted over twice."""
    h = House("earth_meridian_last_chance", "Meridian Last Chance", 46, 24, 46, "The last seat before the desert. The one after that is on foot."); a = h.a
    h.ground("coarse_dirt"); h.deck(30, 34, 10, "old_steel", "rusty_steel", "pad_lamp", "soft", "hazard_stripe"); a.room(10, G, 4, 32, F + 5, 15, "driftwood", "oak_planks", "oak_planks"); [a.box(x, F, 16, x, F, 18, "air") for x in range(9, 34)]; a.box(9, G, 16, 33, G, 19, "oak_planks")
    a.box(9, F, 15, 33, F + 9, 15, "painted_red_planks"); a.box(13, F + 10, 15, 29, F + 11, 15, "painted_red_planks"); a.box(9, F + 9, 15, 33, F + 9, 15, "white_concrete"); a.box(13, F + 12, 15, 29, F + 12, 15, "white_concrete"); a.box(10, F + 6, 4, 32, F + 6, 14, "corrugated_metal"); a.box(11, F, 5, 31, F + 4, 14, "air")
    a.box(9, F + 4, 16, 33, F + 4, 19, "corrugated_metal"); [a.box(x, F, 19, x, F + 3, 19, "oak_log") for x in (9, 15, 27, 33)]; [a.put(x, F, 19, "oak_fence") for x in (10, 11, 12, 13, 14, 28, 29, 30, 31, 32)]; a.box(20, F, 15, 22, F + 2, 15, "air"); [a.box(x, F + 1, 15, x + 1, F + 2, 15, "cottage_window_lit") for x in (12, 16, 25, 29)]; [a.box(x, F + 1, 4, x + 1, F + 2, 4, "cottage_window") for x in (14, 27)]
    h.sign(19, F + 5, 16, "s", "white_concrete", "painted_red_planks"); [a.box(x, F, z, x, F + 8, z, "oak_log") for x in (37, 42) for z in (6, 11)]; a.cyl(39.5, F + 9, 8.5, 4, F + 14, "oak_planks"); a.cyl(39.5, F + 10, 8.5, 2.8, F + 13, "water"); a.cone(39.5, F + 15, 8.5, 4.6, F + 18, "corrugated_metal"); a.cyl(39.5, F + 11, 8.5, 4, F + 11, "black_iron", inner=3); a.box(40, F, 8, 40, F + 8, 8, "rusty_steel")
    a.box(15, F, 8, 26, F, 8, "oak_planks"); a.box(26, F, 5, 26, F, 8, "oak_planks"); a.box(26, F, 6, 26, F, 6, "air"); h.desk(20, 8); a.put(16, F + 1, 8, "goods_ore"); a.put(24, F + 1, 8, "lantern") if "lantern" in furniture() else a.box(24, F + 1, 8, 24, F + 1, 8, "lantern"); [a.put(x, F, 5, "keg") for x in (17, 18)]; a.put(22, F, 5, "bookcase"); a.put(20, F + 2, 5, "war_banner")
    h.table(13, 12, "oak", "wen", top="tea_set"); h.chair(29, 13, "brown_sofa", "s"); a.put(30, F, 8, "stove", "e", on=True); a.box(30, F + 1, 8, 30, F + 6, 8, "black_iron"); a.put(28, F, 11, "game_table") if False else a.put(12, F, 6, "locker", "w"); [a.put(x, F + 4, 11, "pendant_lamp", on=True) for x in (14, 21, 28)]
    [h.chair(x, 17, "bench", "n", guest=x == 13) for x in (12, 13, 29)]; h.look("gaze", (17, 18, "s"), (25, 18, "s")); h.look("wait", (20, 12, "n"), (23, 12, "n")); h.home((30, 6)); [a.box(x, F, z, x, F + e, z, "cactus") for x, z, e in ((5, 22, 3), (6, 9, 2), (15, 36, 2))]; a.box(12, F, 28, 14, F + 1, 29, "barrel"); return h


def laurel_hollow():
    """A red barn whose hay now has to share: gambrel roof, white crosses on the doors, a silo with a stair inside."""
    h = House("earth_meridian_laurel_hollow", "Meridian Laurel Hollow", 46, 26, 46, "Ask for the cheese run. It leaves on Fridays, and people fight over it."); a = h.a
    h.ground("autumn_grass", plants=("tall_grass", "daisy")); h.deck(16, 34, 10, "gravel", "cobblestone", "pad_lamp", "round", "hay_bale"); a.room(6, G, 3, 26, F + 5, 19, "painted_red_planks", "spruce_planks"); a.walls(6, F, 3, 26, F, 19, "cobblestone")
    prof = [(5, 6), (6, 8), (7, 9), (7, 10), (8, 11), (9, 12), (10, 13)]     # steep below, flat above
    for x in range(5, 28):
        d = min(x - 5, 27 - x); y = F + 5 + (d * 2 if d < 4 else 8 + (d - 4) // 2 + 0); a.box(x, y, 2, x, y + 1, 20, "roof_slate")
        for z in (3, 19): a.box(x, F + 5, z, x, y - 1, z, "painted_red_planks") if 5 < x < 27 else None
    a.box(7, F, 4, 25, F + 5, 18, "air"); a.box(7, F + 6, 4, 25, F + 6, 9, "spruce_planks"); [a.box(x, F, 9, x, F + 5, 9, "spruce_log") for x in (7, 13, 19, 25)]; a.box(14, F, 19, 18, F + 3, 19, "air"); a.box(13, F, 20, 13, F + 4, 20, "white_concrete"); a.box(19, F, 20, 19, F + 4, 20, "white_concrete"); a.box(13, F + 4, 20, 19, F + 4, 20, "white_concrete")
    for e in (9, 23): a.walls(e - 2, F, 19, e + 2, F + 4, 19, "white_concrete") ; [a.box(e - 2 + k, F + k, 20, e - 2 + k, F + k, 20, "white_concrete") or a.box(e + 2 - k, F + k, 20, e + 2 - k, F + k, 20, "white_concrete") for k in range(5)]
    h.sign(14, F + 6, 20, "s", "white_concrete", None); a.box(14, F + 6, 3, 18, F + 8, 3, "yellow_glass"); [a.box(x, F + 1, z, x, F + 2, z + 1, "cottage_window_lit") for x in (6, 26) for z in (6, 11, 15)]
    a.cyl(34, G, 10, 5.2, F + 14, "limestone_bricks"); a.cyl(34, F, 10, 4.1, F + 13, "air"); a.dome(34, F + 15, 10, 5.4, "metal_panel", shell=1); a.spiral(34, 10, G, F + 9, "spruce_planks", 1, "spruce_log", floors=(F + 9,)); a.box(26, F, 9, 29, F + 2, 11, "air"); a.box(27, G, 9, 29, G, 11, "cobblestone"); a.cyl(34, F + 11, 10, 5.2, F + 12, "glass", inner=4.2)
    a.box(11, F, 8, 21, F, 8, "hay_bale"); a.box(13, F, 8, 19, F, 8, "spruce_planks"); h.desk(16, 8); a.put(13, F + 1, 8, "goods_greens"); a.put(19, F + 1, 8, "goods_bread"); a.put(12, F, 4, "bookcase"); a.put(20, F, 4, "cloth_shelf"); a.box(7, F, 4, 9, F + 2, 6, "hay_bale"); a.box(8, F + 3, 4, 8, F + 3, 5, "hay_bale")
    [h.chair(x, z, "spruce_chair", b, guest=g) for x, z, b, g in ((8, 13, "w", False), (8, 15, "w", True), (24, 13, "e", False))]; a.put(9, F, 17, "brown_rug"); h.chair(23, 17, "green_sofa", "s"); a.put(21, F, 14, "spruce_table"); a.put(21, F + 1, 14, "berry_cake"); [a.put(x, F + 5, 13, "chandelier", on=True) for x in (16,)]
    h.home((23, 5)); h.look("gaze", (20, 22, "s"), (28, 20, "s")); h.look("wait", (16, 13, "n"), (13, 12, "n")); [a.box(x, F, z, x + 1, F + 1, z + 1, "hay_bale") for x, z in ((29, 22), (31, 23), (30, 26))]; a.tree(38, F, 30, 1.2, "maple_log", "maple_leaves"); return h


for f in (riviera, maple_court, valle_florido, nine_mouths, mbuyuni, boca_do_sol, last_chance, laurel_hollow): f().done()
