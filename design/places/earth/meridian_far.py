"""More offices of Meridian Transport on Earth: the northern and mountain towns, and the lonely ones between everything."""
from house import *


def little_harrow():
    """A thatched cottage with roses at the door. The telephone box outside is the waiting room."""
    h = House("earth_meridian_little_harrow", "Meridian Little Harrow", 44, 20, 44, "Punctual to the minute. The minute is agreed on in advance, over tea."); a = h.a
    h.ground("grass_block", plants=("daisy", "clover", "bluebell")); h.deck(30, 31, 10, "cobblestone", "limestone_bricks", "pad_lamp", "round", "grass_block"); h.path(15, 17, 17, 40, "path_stones"); h.path(17, 26, 22, 28, "path_stones")
    a.room(6, G, 5, 27, F + 3, 15, "limestone_bricks", "oak_planks"); a.box(6, F + 4, 5, 27, F + 4, 15, "limestone_bricks"); a.box(7, F + 4, 6, 26, F + 4, 14, "air"); [a.box(x, F + 4, 6, x, F + 4, 14, "dark_beam") for x in range(8, 27, 4)]
    for v in range(-2, 13):
        q = min(v + 2, 12 - v + 0); y = F + 4 + q; a.box(4, y, 5 + v, 29, y + 1, 5 + v, "thatch"); [a.box(e, F + 5, 5 + v, e, y - 1, 5 + v, "limestone_bricks") for e in (6, 27) if 0 <= v < 11 and q > 1]
    a.box(5, F + 12, 10, 28, F + 12, 10, "hay_bale"); a.box(28, F, 8, 29, F + 14, 11, "cobblestone"); a.put(26, F, 9, "fireplace", "e", on=True); a.box(16, F, 15, 16, F + 1, 15, "air"); a.put(16, F, 15, "oak_door", "n", on=True); a.box(15, F + 3, 16, 17, F + 3, 16, "thatch")
    [a.box(x, F + 1, z, x + 1, F + 2, z, "cottage_window_lit") for x in (9, 12, 20, 23) for z in (5, 15)]; [a.box(6, F + 1, z, 6, F + 2, z, "cottage_window_lit") for z in (8, 11)]; [a.box(x, F, 17, x, F + e, 17, "berry_bush") for x, e in ((13, 1), (14, 0), (18, 0), (19, 1))]
    a.box(4, F, 27, 6, F + 4, 29, "red_concrete"); a.box(5, F, 28, 5, F + 2, 28, "air"); a.box(5, F, 29, 5, F + 2, 29, "air"); [a.box(x, F + 1, z, x, F + 2, z, "red_glass") for x, z in ((4, 28), (6, 28), (5, 27))]; a.box(5, F + 4, 28, 5, F + 4, 28, "lantern"); a.box(4, F + 5, 27, 6, F + 5, 29, "red_lacquer"); a.put(5, F, 28, "radio", "n") if False else None
    a.box(12, F, 8, 20, F, 8, "oak_planks"); h.desk(16, 8); a.put(13, F + 1, 8, "tea_set"); a.put(19, F + 1, 8, "goods_books"); [a.put(x, F, 6, "bookcase") for x in (13, 14, 19)]; a.put(16, F + 2, 6, "wall_clock")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((23, 7, "red_armchair", "n", False), (23, 12, "green_armchair", "s", True), (9, 13, "brown_sofa", "s", False))]; a.put(23, F, 10, "coffee_table"); [a.put(x, F, z, "red_rug") for x in (20, 21) for z in (10, 11)]; a.put(7, F, 7, "dresser", "w"); [a.put(x, F + 3, 11, "pendant_lamp", on=True) for x in (11, 21)]
    h.sign(20, F + 5, 18, "s", "yellow_concrete", "green_concrete", "white_concrete") if False else h.sign(8, F, 21, "s", "yellow_concrete", "green_concrete"); h.home((8, 9)); h.look("gaze", (18, 22, "s"), (14, 24, "s")); h.look("wait", (16, 12, "n"), (13, 11, "n")); a.tree(36, F, 14, 1.3, "oak_log", "oak_leaves"); [a.box(x, F, 41, x, F, 41, "oak_leaves") for x in range(6, 38) if not 14 <= x <= 18]; return h


def caravan_town():
    """A keep of sun-baked brick with four stubby towers and a blue dome, and a striped tent for those who came by camel."""
    h = House("earth_meridian_caravan_town", "Meridian Caravan Town", 44, 26, 46, "The camels were faster to refuel. Nothing else about them was faster."); a = h.a
    h.ground("sand"); h.deck(30, 34, 10, "smooth_sandstone", "mosaic_blue", "pad_lamp", "soft", "mosaic_gold"); a.room(8, G, 3, 30, F + 6, 17, "sandstone_bricks", "terracotta_tiles", "sandstone_bricks"); a.walls(8, F + 7, 3, 30, F + 7, 17, "sandstone_bricks"); [a.box(x, F + 7, z, x, F + 7, z, "air") for x in range(9, 30, 2) for z in (3, 17)]
    for x in (8, 30):
        for z in (3, 17): a.cyl(x, F, z, 2.5, F + 9, "sandstone_bricks"); a.cyl(x, F + 8, z, 2.5, F + 8, "mosaic_blue"); a.dome(x, F + 10, z, 2.4, "gold_block")
    a.box(10, F, 5, 28, F + 5, 15, "air"); a.cyl(19, F + 6, 10, 6, F + 8, "mosaic_blue"); a.dome(19, F + 9, 10, 6, "azurite" if "azurite" in opaque() else "mosaic_blue"); a.cyl(19, F + 5, 10, 4.6, F + 8, "air"); a.dome(19, F + 9, 10, 4.6, "air"); a.box(19, F + 15, 10, 19, F + 16, 10, "gold_block"); [a.box(x, F + 7, z, x, F + 7, z, "yellow_glass") for x, z in ((13, 10), (25, 10), (19, 4), (19, 16))]
    a.box(15, F, 17, 23, F + 8, 18, "mosaic_blue"); a.arch("z", 17, 2, 19, F, 2, "air", 2); a.box(15, F + 8, 17, 23, F + 8, 18, "mosaic_gold"); h.sign(9, F, 20, "s", "mosaic_gold", "mosaic_blue") if False else h.sign(2, F + 1, 22, "s", "gold_block", "azurite" if "azurite" in opaque() else "mosaic_blue", "sandstone_bricks"); a.box(1, F, 22, 7, F, 22, "sandstone_bricks")
    for x, c in enumerate(("red_wool", "wool", "red_wool", "wool", "red_wool", "wool", "red_wool")): y = F + 3 + min(x, 6 - x) // 2 + 0; a.box(3 + x, y, 27, 3 + x, y, 33, c)
    [a.box(x, F, z, x, F + 2, z, "acacia_log") for x in (3, 9) for z in (27, 33)]; [a.put(x, F, z, "red_rug") for x in range(4, 9) for z in range(28, 33)]; a.put(6, F, 30, "tea_set") if False else a.put(6, F, 30, "coffee_table"); [h.chair(x, z, "orange_bean_bag", b, guest=g) for x, z, b, g in ((4, 30, "w", True), (8, 30, "e", False), (6, 28, "n", True))]
    a.box(15, F, 7, 23, F, 7, "marble_inlay"); h.desk(19, 7); a.put(16, F + 1, 7, "goods_gems"); a.put(22, F + 1, 7, "tea_set"); a.put(17, F, 5, "wall_shelf"); a.put(21, F, 5, "bookcase"); [h.chair(x, z, "purple_sofa", b) for x, z, b in ((11, 12, "w"), (27, 11, "e"))]; h.table(26, 7, "acacia", "we", top="goods_fruit", guest=True); [a.put(x, F, z, "purple_rug") for x in (18, 19, 20) for z in (10, 11, 12)]; a.put(19, F + 8, 10, "chandelier", on=True) if False else a.box(19, F + 6, 10, 19, F + 6, 10, "lantern"); [a.put(x, F + 5, 7, "pendant_lamp", on=True) for x in (12, 26)]
    h.home((11, 6)); h.look("gaze", (17, 21, "s"), (24, 21, "s")); h.look("wait", (18, 12, "n"), (21, 11, "n")); a.palm(40, F, 14, 8, 1); a.palm(38, F, 18, 6, 2); return h


def mountain_village():
    """Raked gravel, a red gate, and a low hall with a wide roof whose paper walls glow in the evening."""
    h = House("earth_meridian_mountain_village", "Meridian Mountain Village", 44, 22, 46, "Please bow to the taxi. It is not required, but it runs better."); a = h.a
    h.ground("moss_block", plants=("fern",)); h.deck(22, 34, 10, "gravel", "stone_bricks", "stone_lantern" if "stone_lantern" in opaque() else "pad_lamp", "round", "polished_andesite"); Y = F + 1
    a.box(7, G, 3, 37, F, 18, "polished_andesite"); a.box(7, Y, 3, 37, Y + 10, 18, "air"); a.box(8, F, 4, 36, F, 17, "cherry_planks"); a.room(10, F, 5, 34, Y + 3, 14, "paper_lantern" if False else "wool", "cherry_planks"); a.box(11, Y, 6, 33, Y + 4, 13, "air")
    [a.box(x, Y, z, x, Y + 3, z, "dark_beam") for x in range(10, 35, 3) for z in (5, 14)]; [a.box(x, Y, z, x, Y + 3, z, "dark_beam") for x in (10, 34) for z in (8, 11)]; a.walls(10, Y + 3, 5, 34, Y + 3, 14, "dark_beam"); a.windows(11, Y + 1, 14, 33, Y + 2, 14, "yellow_glass", 2, 2, 1); a.windows(11, Y + 1, 5, 33, Y + 2, 5, "yellow_glass", 2, 2, 1)
    for k in range(4): a.walls(6 + k * 2, Y + 4 + k, 1 + k * 2, 38 - k * 2, Y + 4 + k, 18 - k * 2, "roof_slate", 2)
    a.box(14, Y + 7, 9, 30, Y + 8, 10, "roof_slate"); a.box(13, Y + 9, 9, 31, Y + 9, 10, "dark_beam"); [a.box(x, Y + 5, z, x, Y + 5, z, "roof_slate") for x in (6, 38) for z in (1, 18)]; [a.box(x, Y, 17, x, Y + 3, 17, "red_lacquer") for x in (8, 16, 28, 36)]; a.box(20, Y, 14, 24, Y + 2, 14, "air"); a.box(20, G, 19, 24, G, 23, "path_stones"); a.put(21, F, 19, "stone_brick_stairs", "n") if "stone_brick_stairs" in furniture() else a.box(20, F, 19, 24, F, 19, "air")
    [a.put(x, F, 19, "cherry_stairs", "n") for x in range(20, 25)]
    for x in (17, 27): a.box(x, F, 22, x, F + 6, 22, "red_lacquer")
    a.box(15, F + 7, 22, 29, F + 7, 22, "red_lacquer"); a.box(14, F + 8, 22, 30, F + 8, 22, "black_iron"); a.box(17, F + 5, 22, 27, F + 5, 22, "red_lacquer")
    h.sign(32, F, 21, "s", "white_concrete", "red_lacquer", "dark_beam") if False else h.sign(20, Y + 5, 17, "s", "gold_block", "black_iron"); a.box(18, Y, 8, 26, Y, 8, "cherry_planks"); h.desk(22, 8, y=Y); a.put(19, Y + 1, 8, "tea_set"); a.put(25, Y + 1, 8, "vase"); a.put(17, Y, 6, "wall_shelf"); a.put(22, Y + 2, 6, "picture_mountains"); a.put(28, Y, 6, "bookcase")
    [a.put(x, Y, z, "green_rug") for x in range(12, 16) for z in range(9, 13)]; h.table(14, 11, "cherry", "wens", Y, "tea_set", chair=None); [h.chair(x, 12, "cherry_chair", "s", Y, x == 29) for x in (29, 31)]; a.put(32, Y, 7, "potted_plant"); [a.put(x, Y + 3, 10, "pendant_lamp", on=True) for x in (14, 22, 30)]
    [h.chair(x, 16, "bench", "n", Y, x == 12) for x in (12, 13, 31)]; h.spot("home", 12, 7, y=Y); h.spot("gaze", 18, 16, "s", Y); h.spot("gaze", 26, 16, "s", Y); h.spot("wait", 22, 12, "n", Y); h.spot("wait", 25, 11, "n", Y); a.tree(4, F, 22, 0.9, "cherry_log", "cherry_leaves"); a.tree(39, F, 24, 1.0, "cherry_log", "cherry_leaves", 3); return h


def north_village():
    """A long house under a boat's roof with grass on it, dragon beams at both ends and a hearth down the middle."""
    h = House("earth_meridian_north_village", "Meridian North Village", 46, 20, 46, "Closed for one hour every winter, when the door has to be found."); a = h.a
    h.ground("packed_snow"); h.deck(28, 34, 10, "slate_bricks", "spruce_log", "pad_lamp", "round", "white_concrete"); n = 34
    for i in range(n + 1):                                                  # widest in the middle, like a hull
        x = 5 + i; t = 1 - ((i - n / 2) / (n / 2 + 4)) ** 2; w = round(3 + 4 * t); top = F + 4 + round(4 * t); z0, z1 = 10 - w, 10 + w
        a.box(x, G, z0, x, G, z1, "spruce_planks"); a.box(x, F, z0, x, F + 2, z1, "spruce_log" if i in (0, n) else "spruce_planks"); a.box(x, F, z0 + 1, x, top + 2, z1 - 1, "air") if 0 < i < n else None
        for v in range(-w - 1, w + 2): y = top - round(abs(v) * (top - F - 1) / (w + 1)) + 1; a.box(x, y, 10 + v, x, y + 1, 10 + v, "moss_block" if (i * 7 + v * 5) % 6 else "grass_block"); a.box(x, F + 3 if abs(v) <= w else F + 9, 10 + v, x, y - 1, 10 + v, "spruce_planks") if i in (0, n) else None
    for x, s in ((4, -1), (40, 1)):
        for k in range(5): a.line((x, F + 3 + k, 10 - 5 + k), (x, F + 3 + k, 10 - 5 + k), "dark_beam"); a.line((x, F + 3 + k, 15 - k), (x, F + 3 + k, 15 - k), "dark_beam")
        a.box(x, F + 7, 10, x + s, F + 9, 10, "dark_beam"); a.box(x + s, F + 9, 10, x + 2 * s, F + 9, 10, "dark_beam")
    a.box(21, F, 15, 23, F + 2, 19, "air"); a.box(20, F, 17, 20, F + 3, 18, "spruce_log"); a.box(24, F, 17, 24, F + 3, 18, "spruce_log"); a.box(19, F + 4, 16, 25, F + 4, 18, "moss_block"); a.box(21, F + 3, 17, 23, F + 3, 18, "spruce_planks"); h.path(21, 19, 23, 24, "slate_bricks"); h.sign(20, F + 5, 18, "s", "white_concrete", "red_brick_old") 
    [a.box(x, F, 10, x + 1, F, 10, "cobblestone") for x in (14,)]; a.put(16, F, 10, "fire_pit", on=True); a.box(16, F + 9, 10, 16, F + 11, 10, "air"); a.box(29, F, 8, 29, F, 13, "spruce_planks"); h.desk(29, 10, "w"); a.put(29, F + 1, 8, "goods_fish", "e"); a.put(29, F + 1, 13, "goods_cloth", "e"); a.put(34, F, 8, "bookcase", "n"); a.put(34, F, 12, "cloth_shelf", "s")
    [h.chair(x, z, "bench", b, guest=g) for x, z, b, g in ((14, 5, "n", False), (15, 5, "n", True), (17, 5, "n", False), (14, 15, "s", False), (15, 15, "s", True))]; [a.put(x, F, z, "red_rug") for x in (19, 20) for z in (9, 10, 11)]; h.chair(9, 10, "brown_armchair", "w"); [a.box(x, F + 6, 10, x, F + 6, 10, "lantern") for x in (12, 24, 33)]; a.put(26, F, 4, "keg") if "keg" in furniture() else None
    h.home((36, 10)); h.look("gaze", (18, 21, "s"), (26, 21, "s")); h.look("wait", (25, 10, "e"), (24, 12, "e")); a.pine(42, F, 24, 9); a.pine(5, F, 25, 11); a.pine(9, F, 30, 7); return h


def qorimarka():
    """Three terraces of fitted stone, a straw roof as steep as the hill, and a wall of woven colors."""
    h = House("earth_meridian_qorimarka", "Meridian Qorimarka", 44, 24, 46, "Thin air costs nothing extra. Thick blankets are under the seats."); a = h.a
    h.ground("grass_block", plants=("tall_grass", "poppy")); h.deck(22, 34, 10, "andesite_bricks", "granite_bricks", "pad_lamp", "square", "gold_block"); Y = F + 2
    a.box(5, 1, 2, 39, F, 20, "granite_bricks"); a.box(7, F, 2, 37, F + 1, 18, "andesite_bricks"); a.box(5, F + 1, 2, 39, F + 14, 20, "air") if False else None; a.box(5, F + 2, 2, 39, F + 15, 20, "air"); [a.box(x, F + 1, 19 if x % 2 else 20, x, F + 1, 19 if x % 2 else 20, "wild_wheat" if x % 3 else "poppy") for x in range(5, 40) if not 19 <= x <= 25]
    a.room(10, Y - 1, 4, 34, Y + 4, 14, "granite_bricks", "polished_andesite"); a.gable(10, Y + 5, 4, 34, 14, "roof_thatch", "granite_bricks", "x", 1, 1, 2); [a.box(x, Y + 11, 9, x, Y + 12, 9, "dark_beam") for x in range(9, 36, 3)]
    for x in (13, 19, 25, 31): a.box(x - 1, Y + 1, 14, x, Y + 2, 14, "yellow_glass") if x not in (19, 25) else None
    a.box(19, Y, 14, 25, Y + 3, 14, "granite_bricks"); a.box(20, Y, 14, 24, Y + 1, 14, "air"); a.box(21, Y + 2, 14, 23, Y + 2, 14, "air"); a.flight(22, G, 23, 0, -1, 5, "polished_granite", 2, under=G) ; a.box(20, F, 18, 24, F + 1, 18, "andesite_bricks"); a.box(20, Y, 15, 24, Y + 3, 18, "air")
    for i, c in enumerate(("red_wool", "orange_wool", "yellow_wool", "magenta_wool", "cyan_wool", "red_wool")): a.box(11, Y + 1, 6 + i, 11, Y + 3, 6 + i, c) if False else a.box(27 + i, Y, 4, 27 + i, Y + 3, 4, c)
    h.sign(35, F + 2, 19, "s", "yellow_concrete", "red_wool") if False else h.sign(12, Y + 5, 15, "s", "gold_block", "crimson_bricks" if "crimson_bricks" in opaque() else "red_brick_old") if False else h.sign(31, Y, 17, "s", "gold_block", "red_brick_old")
    a.box(18, Y, 7, 26, Y, 7, "polished_granite"); a.box(18, Y, 7, 18, Y, 7, "gold_block"); a.box(26, Y, 7, 26, Y, 7, "gold_block"); h.desk(22, 7, y=Y); a.put(20, Y + 1, 7, "goods_cloth"); a.put(25, Y + 1, 7, "goods_gems"); a.put(20, Y, 5, "wall_shelf"); a.put(24, Y, 5, "bookcase")
    [h.chair(x, z, n, b, Y, g) for x, z, n, b, g in ((12, 7, "red_bean_bag", "w", False), (12, 10, "yellow_bean_bag", "w", True), (15, 12, "magenta_bean_bag", "s", False), (30, 12, "orange_sofa", "s", False))]; [a.put(x, Y, z, c) for x, c in ((21, "red_rug"), (22, "yellow_rug"), (23, "red_rug")) for z in (10, 11, 12)]; a.put(32, Y, 9, "fireplace", "e", on=True); [a.put(x, Y + 4, 9, "pendant_lamp", on=True) for x in (15, 29)] if False else [a.box(x, Y + 5, 9, x, Y + 5, 9, "lantern") for x in (15, 22, 29)]
    h.spot("home", 32, 6, y=Y); h.spot("gaze", 16, 16, "s", Y); h.spot("gaze", 28, 16, "s", Y); h.spot("wait", 22, 11, "n", Y); h.spot("wait", 19, 11, "n", Y); [h.chair(x, 16, "bench", "n", Y, x == 13) for x in (12, 13)]; return h


def ski_town():
    """A steep A of dark wood and glass, with a cabin of the old lift still hanging beside it on its rope."""
    h = House("earth_meridian_ski_town", "Meridian Kaltenhorn", 46, 26, 46, "Up is by taxi. Down is your own business."); a = h.a
    h.ground("snow_block"); h.deck(30, 34, 10, "packed_snow", "red_concrete", "pad_lamp", "round", "blue_concrete"); a.box(8, G, 4, 28, G, 19, "spruce_planks")
    for k in range(15):                                                     # the A
        x0, x1 = 7 + k * 3 // 4, 29 - k * 3 // 4; y = F + k; a.box(x0 + 1, y, 5, x1 - 1, y, 17, "air"); [a.box(x0 + 1, y, z, x1 - 1, y, z, "glass" if k % 5 != 4 else "spruce_log") for z in (5, 17)]; [a.box(x, y, 3, x, y, 20, "roof_slate" if k % 6 else "snow_block") for x in (x0, x0 + 1, x1 - 1, x1)] if x0 < x1 else None
    a.box(17, F + 14, 3, 19, F + 15, 20, "snow_block"); a.box(18, F, 5, 18, F + 13, 5, "spruce_log"); a.box(18, F + 4, 17, 18, F + 13, 17, "spruce_log"); a.box(11, F + 6, 6, 25, F + 6, 10, "spruce_planks"); [a.put(x, F + 7, 10, "spruce_fence") for x in range(13, 24)]; a.box(16, F, 17, 20, F + 2, 17, "air"); a.box(15, F, 17, 15, F + 3, 17, "spruce_log"); a.box(21, F, 17, 21, F + 3, 17, "spruce_log"); a.box(15, F + 3, 17, 21, F + 3, 17, "spruce_log")
    a.box(23, F, 9, 24, F + 16, 11, "cobblestone") if False else None; a.box(24, F, 10, 25, F + 13, 12, "cobblestone"); a.put(23, F, 11, "fireplace", "e", on=True)
    h.sign(16, F + 5, 21, "s", "white_concrete", "red_concrete") if False else h.sign(16, F + 5, 18, "s", "white_concrete", "red_concrete")
    [a.box(x, F, 9, x, F + 13, 9, "girder_red") for x in (35, 41)]; a.box(33, F + 13, 9, 43, F + 14, 9, "red_concrete"); a.line((32, F + 15, 1), (32, F + 15, 26), "black_iron", 0.5); a.line((44, F + 15, 1), (44, F + 15, 26), "black_iron", 0.5); a.box(33, F + 15, 9, 43, F + 15, 9, "girder_red"); a.box(43, F + 9, 15, 45, F + 13, 19, "yellow_concrete"); a.box(43, F + 11, 15, 45, F + 12, 19, "glass"); a.box(44, F + 14, 17, 44, F + 14, 17, "black_iron")
    a.box(14, F, 9, 22, F, 9, "spruce_log"); h.desk(18, 9); a.put(15, F + 1, 9, "goods_bread"); a.put(21, F + 1, 9, "tea_set"); a.put(16, F, 6, "bookcase"); a.put(20, F, 6, "bookcase"); [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((21, 14, "brown_sofa", "s", False), (11, 13, "red_armchair", "w", True), (11, 10, "red_armchair", "w", False))]; [a.put(x, F, z, "brown_rug") for x in (20, 21, 22) for z in (11, 12)]
    [a.box(x, F, 21, x, F + 3, 21, c) for x, c in ((9, "blue_concrete"), (10, "blue_concrete"), (26, "orange_concrete"), (27, "orange_concrete"))]; [a.put(x, F + 5, 8, "pendant_lamp", on=True) for x in (14, 22)]; a.box(18, F + 9, 12, 18, F + 9, 12, "lantern"); h.home((23, 7)); h.look("gaze", (22, 22, "s"), (14, 23, "s")); h.look("wait", (18, 13, "n"), (15, 13, "n")); a.pine(4, F, 26, 13); a.pine(8, F, 34, 10); a.pine(3, F, 8, 9); return h


def canopy_station():
    """The dispatcher sits in a tree: a round platform around a giant trunk, with rope lights and a lift that is a stair."""
    h = House("earth_meridian_canopy_station", "Meridian Canopy Station", 46, 34, 46, "Watch your step. Then watch the next one, it is further down."); a = h.a; Y = F + 6
    h.ground("jungle_grass", plants=("fern", "big_fern", "tall_grass")); h.deck(30, 34, 10, "mangrove_planks", "moss_block", "pad_lamp", "round", "lime_concrete"); x, z = 18, 13
    a.cyl(x, 1, z, 3.3, F + 24, "mangrove_log"); [a.cyl(x + u, 1, z + w, 1.6, F + 2, "mangrove_log") for u, w in ((-4, 0), (3, 3), (0, -4), (4, -2))]
    for u, w, y, r in ((0, 0, 26, 8), (-7, 3, 21, 5), (6, -4, 22, 6), (5, 6, 20, 4.5), (-5, -6, 23, 5)): a.line((x, F + y - 4, z), (x + u, F + y - 1, z + w), "mangrove_log", 1.0); s, X, Yy, Z = a.near(x + u, F + y, z + w, r); m = ((X - x - u) / r) ** 2 + ((Yy - F - y) / (r * 0.55)) ** 2 + ((Z - z - w) / r) ** 2 <= 1; m &= (a.v[s] < 2) & (((X * 7 + Yy * 13 + Z * 5) % 11) > 0); a.v[s][m] = a._i("mangrove_leaves")
    a.cyl(x, Y - 1, z, 11.4, Y - 1, "mangrove_planks"); a.cyl(x, Y - 2, z, 11.4, Y - 2, "mangrove_log", inner=10); a.cyl(x, Y, z, 11.4, Y + 6, "air"); a.cyl(x, Y, z, 3.3, Y + 6, "mangrove_log"); a.cone(x, Y + 5, z, 11, Y + 10, "roof_thatch", 3.4); a.cone(x, Y + 5, z, 9.6, Y + 9, "air", 2.2); a.cyl(x, Y, z, 3.3, Y + 10, "mangrove_log")
    for k in range(16):
        t = k * math.pi / 8; u, w = round(x + 10.6 * math.cos(t)), round(z + 10.6 * math.sin(t)); a.box(u, Y, w, u, Y + 4, w, "mangrove_log") if k % 2 == 0 else a.put(u, Y, w, "mangrove_fence")
        a.box(u, Y + 4, w, u, Y + 4, w, "lantern") if k % 4 == 2 else None
    [a.box(q, 1, w, q, Y - 2, w, "mangrove_log") for q, w in ((9, 6), (27, 6), (9, 20), (27, 20))]; a.box(x - 1, Y, z + 10, x + 1, Y + 3, z + 12, "air"); a.flight(x, G, z + 17, 0, -1, 7, "mangrove_planks", 1, under=None); [a.box(q, F, z + 15, q, F + 3, z + 15, "air") for q in (x - 1, x, x + 1) if False]; h.path(x - 1, z + 17, x + 1, z + 20, "path_stones")
    a.box(x - 3, Y, z + 5, x + 3, Y, z + 5, "mangrove_planks") if False else a.box(x + 6, Y, z - 3, x + 6, Y, z + 3, "bamboo_planks"); h.desk(x + 6, z, "w", y=Y) if False else None; a.box(x + 6, Y, z - 3, x + 6, Y, z + 3, "air"); a.box(x - 3, Y, z + 5, x + 3, Y, z + 5, "bamboo_planks"); a.box(x - 3, Y, z + 4, x - 3, Y, z + 4, "bamboo_planks"); h.desk(x, z + 5, y=Y); a.put(x - 2, Y + 1, z + 5, "goods_books"); a.put(x + 2, Y + 1, z + 5, "radio")
    h.sign(x - 2, Y + 7, z + 9, "s", "yellow_concrete", "green_concrete", "mangrove_log"); a.box(x - 2, Y + 5, z + 9, x + 2, Y + 5, z + 9, "mangrove_log"); [h.chair(q, w, "hanging_chair", b, Y, g) for q, w, b, g in ((x - 8, z, "w", False), (x + 8, z, "e", True))]; [a.box(q, Y + 3, z, q, Y + 5, z, "mangrove_planks") for q in (x - 8, x + 8)]; [h.chair(q, w, "green_bean_bag", b, Y) for q, w, b in ((x - 5, z - 6, "n"), (x + 5, z - 6, "n"))]; a.put(x, Y, z - 8, "telescope", "s"); a.put(x - 7, Y, z + 5, "potted_plant"); a.put(x + 4, Y, z + 3, "bookcase", "w") if False else None
    h.spot("home", x - 5, z - 2, y=Y); h.spot("gaze", x + 7, z + 5, "s", Y); h.spot("gaze", x - 2, z - 9, "n", Y); h.spot("wait", x, z + 8, "n", Y); h.spot("wait", x - 3, z + 8, "n", Y); return h


def red_centre():
    """Dug into red earth like the houses of opal miners: a curved wall of rammed ground, cool rooms, a sail against the sun."""
    h = House("earth_meridian_red_centre", "Meridian Red Centre Halt", 46, 18, 44, "Nearest neighbour: four hundred kilometres. Nearest coffee: here."); a = h.a
    h.ground("red_sand"); h.deck(30, 31, 10, "red_clay", "rusty_steel", "pad_lamp", "round", "white_concrete"); s, X, Yy, Z = a.near(19, F - 1, 8, 17, 9); m = ((X - 19) / 17) ** 2 + ((Yy - F + 1) / 8.5) ** 2 + ((Z - 6) / 11) ** 2 <= 1; a.v[s][m & (Z < 17)] = a._i("red_sand")
    for k, c in enumerate(("red_claystone", "ochre_bricks", "red_claystone", "terracotta", "red_claystone", "ochre_bricks")): a.box(7, F + k, 14, 31, F + k, 15, c)
    a.box(5, F, 16, 33, F + 9, 18, "air"); a.room(9, G, 4, 29, F + 4, 14, "red_claystone", "polished_granite"); a.box(17, F, 14, 21, F + 2, 15, "air"); a.box(18, F + 3, 14, 20, F + 3, 15, "air"); [a.cyl(x, F + 2, 15, 1.3, F + 2, "glass") or a.box(x, F + 1, 14, x + 1, F + 2, 15, "yellow_glass") for x in (11, 25)]
    [a.cyl(x, F + 4, z, 1.4, F + 9, "white_steel") or a.cyl(x, F + 4, z, 0.6, F + 9, "air") or a.box(x, F + 9, z, x, F + 9, z, "glass") for x, z in ((13, 8), (25, 8))]; a.box(14, F, 7, 23, F, 7, "terracotta"); a.box(14, F, 5, 14, F, 6, "terracotta"); h.desk(19, 7); a.put(16, F + 1, 7, "goods_gems"); a.put(22, F + 1, 7, "radio"); a.put(17, F, 5, "fridge"); a.put(21, F, 5, "bookcase"); a.put(24, F, 5, "locker")
    [a.box(x, F, z, x, F + 5 + e, z, "white_steel") for x, z, e in ((4, 24, 3), (17, 26, 0), (10, 19, 1))]
    for u in range(4, 18):                                                  # the sail
        for w in range(18, 28):
            k = (u - 4) / 13; lo, hi = 18 + k * 6, 25 + k * 2
            if lo <= w <= hi: a.box(u, F + 8 - round(k * 3), w, u, F + 8 - round(k * 3), w, "white_concrete" if (u + w) % 7 else "orange_trim")
    h.sign(23, F + 5, 16, "s", "amber_lamp", None) if False else h.sign(22, F + 6, 13, "s", "white_concrete", "red_brick_old", "rusty_steel"); [h.chair(x, z, "sun_lounger", b, guest=g) for x, z, b, g in ((8, 21, "n", False), (12, 21, "n", True))] if furniture().get("sun_lounger", {}).get("seat") else [h.chair(x, 21, "bench", "n", guest=x == 8) for x in (8, 9, 12)]
    [h.chair(x, 12, "cyan_sofa", "s") for x in (11,)]; h.chair(26, 12, "cyan_armchair", "s", guest=True); a.put(26, F, 10, "coffee_table"); a.put(28, F, 7, "aquarium", "e"); [a.put(x, F + 3, 10, "ceiling_light", on=True) for x in (12, 19, 26)]; a.cyl(38, F, 9, 3, F + 6, "corrugated_metal"); a.cone(38, F + 7, 9, 3.4, F + 9, "corrugated_metal"); h.home((11, 6)); h.look("gaze", (22, 20, "s"), (15, 24, "s")); h.look("wait", (19, 11, "n"), (16, 11, "n")); return h


def long_road():
    """A log cabin at kilometre something, with a mast taller than the trees and a bell to ring when the fog is in."""
    h = House("earth_meridian_long_road", "Meridian Long Road Halt", 44, 32, 44, "Halfway. Nobody agrees on what it is halfway between."); a = h.a
    h.ground("cold_grass" if "cold_grass" in opaque() else "grass_block", plants=("fern",)); h.deck(29, 31, 10, "coarse_dirt", "spruce_log", "pad_lamp", "soft", "yellow_concrete"); a.room(7, G, 5, 25, F + 4, 16, "spruce_log", "spruce_planks"); [a.box(x, y, z, x, y, z, "spruce_log") for y in range(F, F + 5, 2) for x in (6, 26) for z in (5, 16)]; [a.box(x, y, z, x, y, z, "spruce_log") for y in range(F + 1, F + 5, 2) for x in (7, 25) for z in (4, 17)]
    a.gable(7, F + 5, 5, 25, 16, "moss_block", "spruce_planks", "z", 2, 1); a.box(16, F, 16, 16, F + 1, 16, "air"); a.put(16, F, 16, "spruce_door", "n", on=True); [a.box(x, F + 1, 16, x + 1, F + 2, 16, "cottage_window_lit") for x in (10, 20)]; [a.box(x, F + 1, z, x, F + 2, z + 1, "cottage_window_lit") for x in (7, 25) for z in (9, 12)]; a.box(8, F, 6, 24, F + 4, 15, "air")
    a.box(14, G, 17, 18, G, 20, "spruce_planks"); [a.box(x, F, 20, x, F + 3, 20, "spruce_log") for x in (13, 19)]; a.box(12, F + 4, 17, 20, F + 4, 21, "spruce_planks"); a.box(24, F, 8, 26, F + 13, 10, "cobblestone"); a.put(23, F, 9, "stove", "e", on=True)
    for k in range(26):                                                     # the mast
        q = 2 if k < 12 else 1; [a.box(35 + u * q, F + k, 10 + w * q, 35 + u * q, F + k, 10 + w * q, "girder_red" if k // 4 % 2 else "girder_steel") for u in (-1, 1) for w in (-1, 1)]; a.walls(35 - q, F + k, 10 - q, 35 + q, F + k, 10 + q, "girder_red" if k // 4 % 2 else "girder_steel") if k % 6 == 5 else None
    a.box(35, F + 24, 10, 35, F + 26, 10, "red_concrete"); a.box(35, F + 27, 10, 35, F + 27, 10, "lamp"); [a.cyl(35 + u, F + 19, 10 + w, 1.6, F + 20, "white_steel") for u, w in ((3, 0), (0, 3))]
    h.sign(4, F + 4, 23, "s", "amber_lamp", "spruce_planks", "spruce_log"); [a.box(x, F, 23, x, F + 3, 23, "spruce_log") for x in (4, 8)]; a.box(11, F, 9, 20, F, 9, "spruce_planks"); h.desk(16, 9); a.put(12, F + 1, 9, "radio"); a.put(19, F + 1, 9, "goods_books"); a.put(12, F, 6, "bookcase"); a.put(20, F, 6, "locker"); a.put(16, F + 2, 6, "picture_mountains")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((9, 13, "green_sofa", "w", False), (22, 13, "brown_armchair", "s", True), (20, 13, "brown_armchair", "s", False))]; [a.put(x, F, z, "green_rug") for x in (11, 12) for z in (12, 13)]; a.put(9, F, 7, "blue_bed", "n"); [a.put(x, F + 4, 11, "pendant_lamp", on=True) for x in (12, 20)] if False else [a.box(x, F + 5, 11, x, F + 5, 11, "lantern") for x in (13, 19)]
    h.chair(11, 19, "bench", "n"); h.home((11, 7)); h.look("gaze", (20, 22, "s"), (12, 22, "s")); h.look("wait", (16, 13, "n"), (13, 13, "n")); [a.box(3, F, z, 4, F + 1, z, "spruce_log") for z in range(9, 14)]; a.pine(4, F, 32, 14); a.pine(9, F, 38, 11); a.pine(40, F, 18, 12); return h


def windy_end():
    """Painted iron at the bottom of the world: a red roof, a yellow wall, three windmills that never rest."""
    h = House("earth_meridian_windy_end", "Meridian Windy End", 46, 24, 44, "Hold on to your hat. The last three are still in the air."); a = h.a
    h.ground("grass_block", plants=("tall_grass",)); h.deck(16, 31, 10, "cobblestone", "yellow_concrete", "pad_lamp", "soft", "red_concrete"); a.room(5, G, 4, 26, F + 3, 14, "yellow_concrete", "oak_planks"); a.room(20, G, 9, 33, F + 3, 20, "yellow_concrete", "oak_planks"); a.box(6, F, 5, 25, F + 3, 13, "air"); a.box(21, F, 10, 32, F + 3, 19, "air")
    a.gable(5, F + 4, 4, 26, 14, "container_red", "yellow_concrete", "x"); a.gable(20, F + 4, 9, 33, 20, "container_red", "yellow_concrete", "z"); a.box(21, F, 10, 25, F + 4, 13, "air"); [a.box(x, F, z, x, F + 3, z, "white_concrete") for x, z in ((5, 4), (26, 4), (5, 14), (20, 14), (20, 20), (33, 20), (33, 9))]; [a.box(x, F + 1, z, x + 1, F + 2, z, "cottage_window_lit") for x, z in ((8, 14), (15, 14), (8, 4), (15, 4), (22, 4), (23, 20), (30, 20))]; [a.box(33, F + 1, z, 33, F + 2, z + 1, "cottage_window_lit") for z in (12, 16)]
    a.box(26, F, 20, 28, F + 2, 20, "air"); a.box(25, F, 21, 25, F + 2, 22, "white_concrete"); a.box(29, F, 21, 29, F + 2, 22, "white_concrete"); a.box(25, F + 3, 21, 29, F + 3, 22, "container_red"); a.box(5, F + 4, 8, 6, F + 11, 9, "brick_block")
    for x, z, y in ((38, 8, 13), (41, 20, 10), (36, 28, 12)):
        a.box(x, F, z, x, F + y, z, "white_steel"); a.box(x, F + y, z + 1, x, F + y, z + 1, "orange_trim")
        for t in (0.4 + x, 2.49 + x, 4.59 + x): a.line((x, F + y, z + 1), (x + 5 * math.cos(t), F + y + 5 * math.sin(t), z + 1), "white_concrete", 0.5)
    h.sign(25, F + 5, 21, "s", "white_concrete", "blue_concrete"); a.box(10, F, 8, 18, F, 8, "blue_concrete"); h.desk(14, 8); a.put(11, F + 1, 8, "radio"); a.put(17, F + 1, 8, "tea_set"); a.put(11, F, 5, "bookcase"); a.put(18, F, 5, "wall_shelf"); a.put(14, F + 2, 5, "wall_clock"); a.put(6, F, 8, "fireplace", "w", on=True)
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((8, 12, "red_armchair", "s", True), (11, 12, "red_armchair", "s", False), (31, 14, "blue_sofa", "e", False), (22, 18, "bench", "s", False))]; h.table(29, 11, "oak", "we", top="goods_bread"); [a.put(x, F, z, "blue_rug") for x in (26, 27, 28) for z in (15, 16, 17)]; [a.put(x, F + 3, z, "ceiling_light", on=True) for x, z in ((14, 10),)] if False else [a.box(x, F + 5, z, x, F + 5, z, "lantern") for x, z in ((14, 9), (27, 14))]
    h.home((24, 6)); h.look("gaze", (31, 22, "s"), (23, 22, "s")); h.look("wait", (14, 11, "n"), (17, 12, "n")); [a.put(x, F, 24, "oak_fence") for x in range(29, 40)]; return h


def salt_road():
    """Blocks of white salt and a tower that catches the wind, around a square pool that nobody drinks from."""
    h = House("earth_meridian_salt_road", "Meridian Salt Road Halt", 46, 26, 46, "Forty days by camel. Eleven minutes by taxi, twelve with a camel."); a = h.a
    h.ground("sand"); h.deck(30, 34, 10, "salt_block", "sandstone_bricks", "pad_lamp", "square", "orange_trim"); a.room(5, G, 3, 31, F + 4, 20, "salt_block", "smooth_sandstone", "salt_block"); a.box(12, F, 10, 24, F + 5, 20, "air"); a.box(12, G, 10, 24, G, 20, "sandstone_bricks"); a.walls(11, F, 9, 25, F + 4, 20, "salt_block"); a.box(12, F, 20, 24, F + 5, 20, "air"); a.walls(5, F + 5, 3, 31, F + 5, 20, "sandstone_bricks"); a.box(12, F + 5, 20, 24, F + 5, 20, "air")
    a.box(15, G, 13, 21, G, 17, "mosaic_blue"); a.box(16, G - 1, 14, 20, G - 1, 16, "mosaic_blue"); a.box(16, G, 14, 20, G, 16, "water"); [a.box(x, F, 9, x + 1, F + 2, 9, "air") for x in (14, 17, 18, 21)]; [a.box(11, F, z, 11, F + 2, z + 1, "air") for z in (15,)]; [a.box(25, F, z, 25, F + 2, z + 1, "air") for z in (15,)]
    a.room(23, F, 2, 29, F + 14, 8, "sandstone_bricks"); [a.box(x, F + 9, z, x, F + 13, z, "air") for x in (24, 26, 28) for z in (2, 8)]; [a.box(x, F + 9, z, x, F + 13, z, "air") for x in (23, 29) for z in (3, 5, 7)]; a.box(22, F + 14, 1, 30, F + 14, 9, "salt_block"); a.box(24, F, 3, 28, F + 12, 7, "air"); a.box(23, F, 4, 23, F + 2, 6, "air"); a.box(24, F, 8, 28, F + 2, 8, "air"); [a.box(x, F + 11, 5, x, F + 11, 5, "dark_beam") for x in (21, 22, 30, 31)]
    a.box(13, F, 6, 21, F, 6, "salt_block"); a.box(13, F, 6, 13, F, 6, "sandstone_bricks"); a.box(21, F, 6, 21, F, 6, "sandstone_bricks"); h.desk(17, 6); a.put(14, F + 1, 6, "goods_gems"); a.put(20, F + 1, 6, "tea_set"); a.put(15, F, 4, "bookcase"); a.put(19, F, 4, "cloth_shelf")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((7, 12, "orange_sofa", "w", False), (7, 17, "purple_bean_bag", "w", True), (9, 18, "yellow_bean_bag", "s", False), (29, 12, "red_sofa", "e", False), (29, 17, "red_bean_bag", "e", True))]; [a.put(x, F, z, c) for z, c in ((13, "orange_rug"), (14, "purple_rug"), (15, "orange_rug")) for x in (8, 9)]; a.put(26, F, 5, "tall_plant"); [a.put(x, F + 3, z, "pendant_lamp", on=True) for x, z in ((8, 6), (17, 5), (8, 15), (28, 15))]
    h.sign(26, F + 6, 21, "s", "white_concrete", "blue_concrete") if False else h.sign(6, F + 6, 20, "s", "orange_trim", "salt_block"); h.home((7, 5)); h.look("gaze", (13, 16, "e"), (23, 14, "w")); h.look("wait", (17, 8, "n"), (15, 8, "n")); a.palm(38, F, 10, 9, 1); a.palm(14, F, 19, 7, 2); a.palm(40, F, 16, 6, 4); return h


def black_beach():
    """A lighthouse in red and white on black sand. The keeper also sells tickets."""
    h = House("earth_meridian_black_beach", "Meridian Black Beach Light", 44, 40, 44, "The light turns for ships at sea and ships in the sky. Neither ever waves back."); a = h.a
    h.ground("black_sand"); h.deck(30, 31, 10, "basalt_bricks", "white_concrete", "pad_lamp", "round", "red_concrete"); x, z = 12, 12
    for k in range(26): r = 5.6 - k * 0.09; a.cyl(x, F + k, z, r, F + k, "red_concrete" if k // 5 % 2 else "white_concrete"); a.cyl(x, F + k, z, r - 1.3, F + k, "air")
    a.cyl(x, G, z, 6.4, G, "basalt_bricks"); a.cyl(x, F + 25, z, 5, F + 25, "white_concrete"); a.spiral(x, z, G, F + 25, "white_concrete", 1, "steel_beam", floors=(F + 25,)); a.cyl(x, F + 26, z, 4.9, F + 26, "black_iron", inner=4.1); a.cyl(x, F + 26, z, 2.8, F + 29, "glass", inner=2); a.box(x, F + 27, z, x, F + 28, z, "lamp"); a.cone(x, F + 30, z, 3.8, F + 33, "red_concrete"); a.box(x, F + 26, z + 3, x, F + 27, z + 3, "air")
    a.room(15, G, 6, 34, F + 4, 17, "white_concrete", "oak_planks"); a.gable(15, F + 5, 6, 34, 17, "red_roof", "white_concrete", "x"); a.cyl(x, F, z, 4.2, F + 4, "air"); a.spiral(x, z, G, F + 25, "white_concrete", 1, "steel_beam", floors=(F + 25,)); a.box(16, F, 7, 33, F + 4, 16, "air"); a.box(15, F, 11, 16, F + 2, 13, "air"); a.box(24, F, 17, 26, F + 2, 17, "air"); [a.box(q, F + 1, w, q + 1, F + 2, w, "cottage_window_lit") for q in (19, 29) for w in (6, 17)]; [a.box(34, F + 1, w, 34, F + 2, w + 1, "cottage_window_lit") for w in (9, 13)]
    h.sign(23, F + 6, 18, "s", "red_concrete", "white_concrete") ; a.box(21, F, 9, 29, F, 9, "driftwood"); h.desk(25, 9); a.put(22, F + 1, 9, "goods_fish"); a.put(28, F + 1, 9, "lantern") if "lantern" in furniture() else a.box(28, F + 1, 9, 28, F + 1, 9, "lantern"); a.put(23, F, 7, "bookcase"); a.put(27, F, 7, "bookcase"); a.put(25, F + 2, 7, "picture_ship"); a.put(31, F, 15, "stove", "s", on=True)
    [h.chair(q, w, n, b, guest=g) for q, w, n, b, g in ((32, 11, "blue_sofa", "e", False), (20, 15, "red_armchair", "s", True), (18, 15, "red_armchair", "s", False))]; [a.put(q, F, w, "blue_rug") for q in (28, 29) for w in (12, 13)]; [a.box(q, F + 6, 11, q, F + 6, 11, "lantern") for q in (20, 25, 30)]; h.home((32, 8)); h.look("gaze", (20, 20, "s"), (28, 20, "s")); h.look("wait", (25, 13, "n"), (22, 12, "n")); [a.box(q, F, w, q + e, F + e, w + 1, "basalt") for q, w, e in ((3, 24, 1), (7, 28, 2), (38, 8, 1), (39, 13, 0))]; return h


def high_plain():
    """Three white felt tents with blue bands, joined by short tunnels, and a pole of flags."""
    h = House("earth_meridian_high_plain", "Meridian High Plain Halt", 46, 18, 46, "The office moves twice a year. The door always faces south."); a = h.a
    h.ground("steppe_grass", plants=("tall_grass",)); h.deck(23, 34, 10, "coarse_dirt", "white_concrete", "pad_lamp", "round", "blue_concrete"); R = ((23, 11, 8), (9, 13, 5.4), (37, 13, 5.4))
    for x, z, r in R: a.cyl(x, G, z, r, G, "oak_planks"); a.cyl(x, F, z, r, F + 3, "wool"); a.cyl(x, F + 2, z, r, F + 2, "blue_wool"); a.cone(x, F + 4, z, r + 0.6, F + 4 + int(r * 0.6), "wool", 1.4); a.cyl(x, F + 4 + int(r * 0.6), z, 1.5, F + 4 + int(r * 0.6), "orange_wool")
    for x, z, r in R: a.cyl(x, F, z, r - 1.2, F + 3, "air"); a.cone(x, F + 4, z, r - 0.9, F + 3 + int(r * 0.6), "air", 0.6)
    a.box(14, G, 12, 16, G, 14, "oak_planks"); a.box(13, F, 11, 17, F + 3, 15, "wool"); a.box(12, F, 12, 18, F + 2, 14, "air"); a.box(30, G, 12, 32, G, 14, "oak_planks"); a.box(29, F, 11, 33, F + 3, 15, "wool"); a.box(28, F, 12, 34, F + 2, 14, "air"); a.box(22, F, 18, 24, F + 2, 20, "air"); [a.box(x, F, 19, x, F + 2, 19, "orange_wool") for x in (21, 25)]; a.box(21, F + 3, 19, 25, F + 3, 19, "orange_wool")
    [a.box(23 + u, F, 11 + w, 23 + u, F + 6, 11 + w, "painted_red_planks") for u, w in ((-3, 3), (3, 3))]; a.box(19, F, 8, 27, F, 8, "painted_red_planks"); h.desk(23, 8); a.put(20, F + 1, 8, "tea_set"); a.put(26, F + 1, 8, "goods_cloth"); a.put(22, F, 4, "bookcase") if True else None; a.put(24, F, 4, "cloth_shelf"); a.put(9, F, 13, "stove", on=True); a.box(9, F + 1, 13, 9, F + 8, 13, "black_iron")
    [h.chair(x, z, n, b, guest=g) for x, z, n, b, g in ((6, 13, "orange_bean_bag", "w", True), (9, 16, "blue_bean_bag", "s", False), (9, 10, "red_bean_bag", "n", False), (18, 14, "bench", "w", False), (28, 10, "blue_armchair", "e", True))]; h.table(37, 13, "oak", "wens", top="tea_set"); [a.put(x, F, z, "orange_rug") for x in (22, 23, 24) for z in (11, 12, 13, 14)]; [a.box(x, F + 5, z, x, F + 5, z, "lantern") for x, z in ((23, 11), (37, 13))]
    a.box(40, F, 23, 40, F + 10, 23, "oak_log"); [a.box(40 - k, F + 9 - k // 2, 23, 40 - k, F + 9 - k // 2, 23, c) for k, c in enumerate(("blue_wool", "wool", "red_wool", "green_wool", "yellow_wool", "blue_wool", "wool", "red_wool"), 1)]; h.sign(3, F, 22, "s", "yellow_concrete", "blue_concrete", "oak_planks") if False else h.sign(4, F + 1, 22, "s", "yellow_concrete", "blue_concrete", "oak_log"); a.box(3, F, 22, 9, F, 22, "oak_log"); h.home((23, 6)) if False else h.home((25, 5)); h.look("gaze", (19, 21, "s"), (28, 21, "s")); h.look("wait", (23, 12, "n"), (21, 12, "n")); return h


for f in (little_harrow, caravan_town, mountain_village, north_village, qorimarka, ski_town, canopy_station, red_centre, long_road, windy_end, salt_road, black_beach, high_plain): f().done()
