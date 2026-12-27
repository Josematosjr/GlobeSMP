"""Restaurants of the other worlds, one drawing each. Earth's are in earth/tables.py."""
from house import *


def kitchen(a, xs, z, top="n"):
    """A row along a wall: one name for each block."""
    [a.put(x, F, z, n, top, on=n == "stove") for x, n in xs]


def amber_harbor():
    """A fish house on tall legs over nothing: the harbour was here before the sand came. A net is the roof of the terrace."""
    h = House("oruna_table_amber_harbor", "The Golden Net", 36, 18, 36, "What came in this morning goes out this evening."); a = h.a; Y = F + 2
    h.ground("goldleaf_turf"); [a.box(x, G, z, x, Y - 1, z, "goldleaf_log") for x in (5, 12, 19, 26, 31) for z in (4, 11, 18, 23)]; a.box(4, Y - 1, 3, 32, Y - 1, 24, "goldleaf_planks"); a.box(4, Y, 3, 32, a.h - 1, 24, "air")
    a.room(5, Y - 1, 4, 31, Y + 4, 13, "teal_rock_bricks", "goldleaf_planks", None); a.box(6, Y, 5, 30, Y + 5, 12, "air")
    for k in range(6): a.box(4, Y + 5 + k, 3 + k, 32, Y + 5 + k, 3 + k, "tide_bricks"); a.box(4, Y + 5 + k, 14 - k, 32, Y + 5 + k, 14 - k, "tide_bricks"); [a.box(x, Y + 5 + k, 4 + k, x, Y + 5 + k, 13 - k, "teal_rock_bricks") for x in (5, 31) if 4 + k <= 13 - k]
    [a.box(x, Y + 1, 13, x + 3, Y + 3, 13, "air") for x in (7, 25)]; a.box(16, Y, 13, 20, Y + 3, 13, "air"); [a.box(x, Y + 1, 4, x + 2, Y + 2, 4, "yellow_glass") for x in (22, 26)]
    a.box(8, Y, 9, 22, Y, 9, "goldleaf_planks"); [a.put(x, Y + 1, 9, n) for x, n in ((9, "goods_fish"), (11, "goods_fish"), (15, "goods_greens"), (20, "keg"))]; [a.put(x, Y, 5, n, on=n == "stove") for x, n in ((8, "fridge"), (9, "kitchen_counter"), (10, "stove"), (11, "stove"), (12, "kitchen_counter"), (13, "kitchen_sink"), (17, "aquarium"), (20, "bookcase"))]; h.keeper("cook", 11, 7, "s", Y); h.keeper("waiter", 24, 9, "s", Y)
    for x, z, s, g in ((28, 8, "ns", False), (8, 17, "we", False), (14, 17, "we", True), (22, 17, "we", False), (28, 17, "we", False), (8, 21, "we", True), (28, 21, "we", False)): h.table(x, z, "goldleaf", s, Y, guest=g)
    [a.box(x, Y, z, x, Y + 3, z, "goldleaf_log") for x in (5, 31) for z in (18, 23)]; [a.box(x, Y + 4, z, x, Y + 4, z, "azure_lamp" if (x + z) % 9 == 0 else "goldleaf_log") for x in range(5, 32, 2) for z in range(15, 24, 1) if x % 4 == 1 or z % 4 == 0]; [a.put(x, Y, 24, "goldleaf_fence") for x in range(4, 33) if x < 16 or x > 20]
    a.flight(18, G, 27, 0, -1, 3, "goldleaf_planks", 2); a.box(16, Y, 24, 20, Y + 3, 25, "air"); [a.box(x, Y + 5, 9, x, Y + 5, 9, "lantern") for x in (9, 18, 27)]; h.spot("wait", 18, 11, "n", Y); h.spot("gaze", 12, 23, "s", Y); h.spot("gaze", 24, 23, "s", Y); h.spot("home", 15, 7, y=Y); h.spot("home", 18, 7, y=Y); return h


def first_landing():
    """A round garden under a dome of glass, eight tables around a tree that is older than the town."""
    h = House("oruna_table_first_landing", "Under the First Tree", 36, 19, 36, "The first settlers ate here on boxes. The boxes were the starter."); a = h.a; x, z = 18, 15
    h.ground("goldleaf_turf"); a.cyl(x, G, z, 13.4, G, "white_concrete"); a.cyl(x, G, z, 12.4, G, "goldleaf_planks"); a.cyl(x, F, z, 13.4, F + 2, "glass", inner=12.3); a.cyl(x, F, z, 12.3, F + 2, "air"); a.dome(x, F + 3, z, 13.4, "glass", ry=10, shell=1); a.dome(x, F + 3, z, 12.3, "air", ry=9)
    for k in range(6):
        t = k * math.pi / 3 + math.pi / 6
        for q in range(0, 91, 4): u = 13 * math.cos(math.radians(q)); a.box(round(x + u * math.cos(t)), round(F + 3 + 10 * math.sin(math.radians(q))), round(z + u * math.sin(t)), round(x + u * math.cos(t)), round(F + 3 + 10 * math.sin(math.radians(q))), round(z + u * math.sin(t)), "white_steel") if k != 1 or q > 24 else None
        a.box(round(x + 13 * math.cos(t)), F, round(z + 13 * math.sin(t)), round(x + 13 * math.cos(t)), F + 3, round(z + 13 * math.sin(t)), "white_steel") if k != 1 else None
    a.cyl(x, G, z, 3.2, F, "white_concrete"); a.cyl(x, F, z, 2.3, F, "goldleaf_turf"); a.box(x, F + 1, z, x, F + 6, z, "goldleaf_log"); a.dome(x, F + 5, z, 5, "goldleaf_leaves", ry=3.4); a.box(x, F + 1, z, x, F + 6, z, "goldleaf_log"); [a.box(x + u, F + 4, z + w, x + u, F + 4, z + w, "lantern") for u, w in ((3, 2), (-3, 2), (3, -2), (-3, -2))]
    a.box(x - 2, F, 26, x + 2, F + 3, 30, "air"); a.box(x - 3, F, 28, x - 3, F + 4, 28, "white_steel"); a.box(x + 3, F, 28, x + 3, F + 4, 28, "white_steel"); a.box(x - 3, F + 4, 28, x + 3, F + 4, 28, "gold_block")
    kitchen(a, ((13, "fridge"), (14, "kitchen_counter"), (15, "stove"), (16, "stove"), (17, "kitchen_counter"), (18, "kitchen_sink"), (21, "bookcase")), 5); a.box(13, F, 8, 22, F, 8, "goldleaf_planks"); a.put(14, F + 1, 8, "goods_greens"); a.put(18, F + 1, 8, "goods_fruit"); a.put(21, F + 1, 8, "tea_set"); h.keeper("cook", 16, 6, "s"); h.keeper("waiter", 24, 9, "s")
    for u, w, s, g in ((9, 14, "ns", False), (10, 19, "we", True), (27, 14, "ns", False), (26, 19, "we", False), (14, 22, "we", False), (22, 22, "we", True)): h.table(u, w, "goldleaf", s, guest=g, table="round_table")
    [a.box(u, F, w, u, F, w, "star_bloom") for u, w in ((17, 14), (19, 16)) if a.v[u, F, w] == 1]; h.path(x - 2, 27, x + 2, 32, "goldleaf_planks"); h.look("wait", (18, 10, "n")); h.look("gaze", (13, 31, "s"), (24, 31, "s")); h.home((19, 6), (12, 9)); return h


def pillar_town():
    """An open grill over a crack in the ground. The roof is held by four black pillars, the fire by nobody."""
    h = House("ashka_table_pillar_town", "The Slow Volcano", 36, 16, 36, "Rare, medium, well done, or fetched out with tongs."); a = h.a
    a.cyl(18, G, 14, 15, G, "polished_basalt", squash=5); a.box(10, 1, 7, 26, G, 9, "basalt"); a.box(11, G, 8, 25, G, 8, "magma_rock"); a.box(10, F, 7, 26, F, 9, "black_iron"); a.box(12, F, 8, 24, F, 8, "magma_rock"); a.box(6, F, 4, 30, F + 5, 4, "crimson_bricks"); a.box(6, F, 4, 6, F + 5, 10, "crimson_bricks"); a.box(30, F, 4, 30, F + 5, 10, "crimson_bricks"); [a.box(x, F + 2, 4, x + 1, F + 3, 4, "ember_glass") for x in (9, 14, 21, 26)]
    for x in (6, 30):
        for z in (11, 24): a.cyl(x, F, z, 1.7, F + 6, "basalt"); a.cyl(x, F + 6, z, 2.4, F + 6, "polished_basalt")
    a.box(4, F + 7, 3, 32, F + 7, 26, "crimson_planks"); a.box(5, F + 8, 4, 31, F + 8, 25, "polished_basalt"); a.box(11, F + 7, 6, 25, F + 8, 10, "air"); a.box(10, F + 7, 5, 26, F + 11, 11, "crimson_bricks"); a.box(11, F + 6, 6, 25, F + 11, 10, "air")
    kitchen(a, ((8, "fridge"), (9, "kitchen_counter"), (10, "kitchen_sink"), (12, "stove"), (13, "stove"), (24, "wall_cabinet"), (26, "keg"), (28, "bookcase")), 5); h.keeper("cook", 18, 6, "s"); h.keeper("waiter", 28, 11, "s"); a.put(10, F + 1, 9, "goods_bread"); a.put(26, F + 1, 9, "goods_greens")
    for x, z, s, g in ((11, 14, "we", False), (18, 14, "we", False), (25, 14, "we", True), (11, 20, "we", False), (18, 20, "we", True), (25, 20, "we", False)): h.table(x, z, "crimson", s, guest=g)
    [a.box(x, F + 6, z, x, F + 6, z, "amber_lamp") for x in (14, 22) for z in (14, 20)]; [a.box(x, F, 27, x, F, 27, "ember_vent") for x in (11, 25)]; a.box(10, F, 28, 12, F, 28, "polished_basalt"); a.box(24, F, 28, 26, F, 28, "polished_basalt"); h.path(16, 25, 20, 32, "polished_basalt"); h.look("wait", (18, 11, "n"), (22, 11, "n")); h.look("gaze", (14, 26, "s"), (22, 26, "s")); h.home((15, 6), (21, 6)); return h


def aurora_house():
    """A long hall of clear ice with a black floor, so that the lights of the sky lie on the tables twice."""
    h = House("mirel_table_aurora_house", "Two Skies", 36, 15, 36, "Dinner starts when the lights do. The kitchen closes when they stop."); a = h.a
    a.box(4, G, 3, 31, G, 26, "ice_bricks"); a.box(5, G, 4, 30, G, 25, "polished_black_marble")
    for z in range(3, 26):
        rib = z % 5 == 3
        for q in range(0, 181, 2):
            t = math.radians(q); x, y = round(17.5 + 13.4 * math.cos(t)), F + round(9.5 * math.sin(t))
            a.box(x, y, z, x, y, z, "blue_ice" if rib else "clear_ice" if q % 60 > 8 else "azure_lamp" if z % 5 == 1 and 20 < q < 160 else "clear_ice")
    for z in (3, 25):
        for x in range(5, 31):
            top = F + round(9.5 * math.sqrt(max(0, 1 - ((x - 17.5) / 13.4) ** 2))); a.box(x, F, z, x, top, z, "ice_bricks" if z == 3 else "frost_glass")
    a.box(15, F, 25, 20, F + 3, 27, "air"); [a.box(x, F, 26, x, F + 3, 26, "ice_bricks") for x in (14, 21)]; a.box(14, F + 4, 26, 21, F + 4, 26, "azure_lamp")
    kitchen(a, ((11, "fridge"), (12, "kitchen_counter"), (13, "stove"), (14, "stove"), (15, "kitchen_counter"), (16, "kitchen_sink"), (20, "bookcase"), (22, "wall_cabinet")), 4); a.box(10, F, 8, 23, F, 8, "ice_bricks"); a.put(12, F + 1, 8, "goods_fish"); a.put(17, F + 1, 8, "tea_set"); a.put(22, F + 1, 8, "goods_bread"); h.keeper("cook", 14, 6, "s"); h.keeper("waiter", 25, 8, "s")
    for x, z, s, g in ((9, 13, "we", False), (17, 13, "we", False), (26, 13, "we", True), (9, 18, "we", True), (26, 18, "we", False), (12, 22, "we", False), (23, 22, "we", False)): h.table(x, z, "glowcap", s, guest=g)
    a.put(17, F, 17, "fire_pit", on=True); [a.box(x, F, 28, x, F + 1, 28, "blue_ice") for x in (10, 25)]; h.path(15, 26, 20, 32, "ice_bricks"); h.look("wait", (18, 10, "n")); h.look("gaze", (12, 29, "s"), (23, 29, "s")); h.home((18, 6), (10, 10)); return h


def tranquility():
    """Half a bubble of glass on the grey plain, turned so that every table sees the Earth rise."""
    h = House("luna_table_tranquility_base", "Earthrise", 36, 18, 36, "The best table is all of them. Please hold on to the soup."); a = h.a; x, z = 18, 14
    a.cyl(x, G, z, 13.4, G, "titanium_block"); a.cyl(x, G, z, 12, G, "white_concrete"); a.cyl(x, G, z, 7.4, G, "blue_concrete"); a.cyl(x, G, z, 6.4, G, "white_concrete"); a.cyl(x, F, z, 13.4, F + 1, "white_steel", inner=12.2); a.dome(x, F + 2, z, 13.4, "tower_glass", ry=11, shell=1.1); a.cyl(x, F, z, 12.2, F + 2, "air"); a.dome(x, F + 2, z, 12, "air", ry=9.8)
    s, X, Yy, Z = a.near(x, F + 6, z, 15, 13); shell = a.v[s] == a._i("tower_glass"); a.v[s][shell & (np.broadcast_to(Z, shell.shape) < z - 3)] = a._i("white_concrete"); ang = np.broadcast_to(np.round(np.degrees(np.arctan2(Z - z, X - x))) % 36 < 5, shell.shape); a.v[s][shell & ang] = a._i("white_steel")
    a.box(x - 2, F, z + 10, x + 2, F + 2, z + 16, "air"); [a.box(x + q, F, z + 11, x + q, F + 3, z + 15, "white_steel") for q in (-3, 3)]; a.box(x - 3, F + 3, z + 11, x + 3, F + 3, z + 15, "white_steel"); a.box(x - 2, F + 3, z + 15, x + 2, F + 3, z + 15, "azure_lamp")
    kitchen(a, ((13, "fridge"), (14, "kitchen_counter"), (15, "stove"), (16, "stove"), (17, "kitchen_counter"), (18, "kitchen_sink"), (21, "wall_cabinet"), (22, "bookcase")), 4); a.box(12, F, 7, 23, F, 7, "titanium_block"); a.put(13, F + 1, 7, "goods_greens"); a.put(18, F + 1, 7, "holo_globe"); a.put(22, F + 1, 7, "keg"); h.keeper("cook", 16, 5, "s"); h.keeper("waiter", 25, 8, "s")
    for u, w, q, g in ((9, 12, "ns", False), (9, 18, "ns", False), (27, 12, "ns", True), (27, 18, "ns", False), (14, 21, "we", False), (22, 21, "we", True), (15, 13, "we", False), (21, 14, "we", False)): h.table(u, w, "birch", q, guest=g, table="round_table")
    a.cyl(x, F, z + 3, 1.2, F, "blue_concrete"); a.dome(x, F + 1, z + 3, 1.6, "mosaic_blue"); [a.box(u, F + 9, w, u, F + 9, w, "azure_lamp") for u, w in ((14, 12), (22, 12), (18, 18))]; h.path(x - 2, z + 12, x + 2, z + 18, "metal_panel"); h.look("wait", (18, 9, "n")); h.look("gaze", (10, 31, "s"), (26, 31, "s")); h.home((20, 5), (11, 9)); return h


for f in (amber_harbor, first_landing, pillar_town, aurora_house, tranquility): f().done()
