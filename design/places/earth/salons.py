"""Barber shops and salons as houses of their own, one drawing each. Those of the other worlds: worlds/salons.py. A chair looks at its mirror, the barber stands beside it.
Stands in the markets come from market.py."""
from house import *


def riviera():
    """A pink pavilion of the coast's golden years: round ends, long white lines, a terrace with loungers."""
    h = House("earth_salon_riviera_town", "Salon Riviera", 36, 14, 36, "Everybody leaves looking like a film star, or at least like somebody who has met one."); a = h.a
    a.box(3, G, 6, 32, G, 26, "polished_rose_marble"); a.box(8, F, 7, 27, F + 4, 19, "plaster_rose"); a.cyl(8, F, 13, 6, F + 4, "plaster_rose"); a.cyl(27, F, 13, 6, F + 4, "plaster_rose"); a.box(8, F, 8, 27, F + 4, 18, "air"); a.cyl(8, F, 13, 5, F + 4, "air"); a.cyl(27, F, 13, 5, F + 4, "air"); a.box(8, G, 8, 27, G, 18, "checker_tiles")
    for y, n in ((F + 5, "white_concrete"), (F + 7, "white_concrete"), (F + 6, "plaster_rose")): q = 1 if y != F + 6 else 0; a.box(8, y, 7 - q, 27, y, 19 + q, n); a.cyl(8, y, 13, 6 + q, y, n); a.cyl(27, y, 13, 6 + q, y, n)
    [a.box(x, F + 1, 19, x + 2, F + 3, 19, "glass") for x in (9, 24)]; a.box(2, F + 1, 11, 2, F + 3, 15, "glass"); a.box(33, F + 1, 11, 33, F + 3, 15, "glass"); a.box(16, F, 19, 19, F + 3, 19, "air"); [a.box(x, F, 20, x, F + 10, 20, "white_concrete") for x in (14, 21)]; a.box(14, F + 4, 20, 21, F + 4, 22, "white_concrete"); a.box(15, F + 8, 20, 20, F + 10, 20, "pink_concrete"); a.put(17, F + 5, 21, "sign_scissors", "n")
    for x in (11, 15, 20, 24): h.barber(x, 10, "s"); a.put(x, F + 1, 8, "wall_mirror"); a.put(x, F, 8, "vanity_table")
    h.keeper("barber", 13, 10, "w"); h.keeper("barber", 22, 10, "w"); h.chair(6, 11, "pink_sofa", "w", guest=False); h.chair(6, 15, "pink_armchair", "w", guest=True); h.chair(29, 11, "pink_sofa", "e"); h.chair(29, 15, "pink_armchair", "e", guest=True); a.put(6, F, 13, "coffee_table"); a.put(29, F, 13, "tall_plant"); [a.put(x, F + 4, 14, "ceiling_light", on=True) for x in (8, 13, 18, 23, 28)]
    for x in (6, 28): a.put(x, F, 23, "sun_lounger", "n"); a.put(x + 2, F, 24, "parasol"); a.put(x, F, 26, "potted_plant")
    pole(a, 12, F, 21, 5); pole(a, 23, F, 21, 5); h.path(16, 19, 19, 30, "polished_rose_marble"); h.look("wait", (17, 13, "n"), (18, 15, "n")); h.look("gaze", (10, 24, "s")); h.home((26, 16)); return h


def maple_court():
    """Chrome, tiles and a striped pole as high as the house, which is also what holds up the corner."""
    h = House("earth_salon_maple_court", "Maple Court Barbers", 36, 22, 36, "Four chairs, one opinion about hats, and a pole you can see from the bridge."); a = h.a
    a.box(4, G, 5, 31, G, 27, "pavement"); a.room(6, G, 6, 29, F + 5, 20, "white_concrete", "checker_tiles", "dark_concrete"); a.box(7, F + 2, 20, 28, F + 3, 20, "glass"); a.box(6, F, 20, 29, F, 20, "red_concrete"); a.box(6, F + 1, 20, 29, F + 1, 20, "steel_block"); a.walls(5, F + 5, 5, 30, F + 5, 21, "steel_block"); a.walls(5, F + 6, 5, 30, F + 6, 21, "red_concrete"); a.box(29, F + 2, 9, 29, F + 3, 17, "glass"); a.box(17, F, 20, 18, F + 2, 20, "air"); a.box(16, F, 20, 16, F + 3, 20, "steel_block"); a.box(19, F, 20, 19, F + 3, 20, "steel_block")
    pole(a, 6, F, 21, 14, 2.2); a.cyl(6, F + 14, 21, 2.7, F + 14, "steel_block"); a.dome(6, F + 15, 21, 2.2, "lamp"); a.cyl(6, G, 21, 2.7, F, "steel_block")
    for x in (10, 14, 21, 25): h.barber(x, 9, "s"); a.put(x, F + 1, 7, "wall_mirror"); a.put(x, F, 7, "basin")
    h.keeper("barber", 12, 9, "w"); h.keeper("barber", 23, 9, "w"); a.box(8, F, 17, 11, F, 17, "red_concrete"); a.put(9, F + 1, 17, "radio"); a.put(27, F, 18, "arcade", "e"); [h.chair(x, 18, "red_sofa" if x != 25 else "black_armchair", "s", guest=x == 25) for x in (13, 21, 25)]; a.put(23, F, 18, "nightstand"); a.put(8, F, 13, "locker", "w"); [a.put(x, F + 4, z, "ceiling_light", on=True) for x in (12, 18, 24) for z in (10, 16)]; a.put(28, F, 12, "record_player", "e")
    [a.put(x, F + 4, 21, "red_awning", "n") for x in (10, 11, 12, 13, 14, 22, 23, 24, 25, 26)]; h.chair(24, 23, "bench", "n"); h.chair(12, 23, "bench", "n", guest=True); [a.put(x, F, 23, "potted_plant") for x in (15, 20)]; h.path(16, 21, 19, 30, "concrete_tiles"); h.look("wait", (17, 13, "n"), (18, 16, "n")); h.look("gaze", (22, 25, "s")); h.home((27, 15)); return h


def caravan_town():
    """A bath house of clay with a blue dome full of small round lights; one gets the hair done beside the pool."""
    h = House("earth_salon_caravan_town", "Hammam of the Caravans", 36, 20, 36, "First the dust comes off, then the hair. The camels wait outside."); a = h.a
    a.box(4, G, 4, 31, G, 24, "smooth_sandstone"); a.room(5, G, 5, 30, F + 5, 21, "mud_plaster", "mosaic_blue", "smooth_sandstone"); a.walls(5, F + 7, 5, 30, F + 7, 21, "mud_plaster"); [a.box(x, F + 8, z, x, F + 8, z, "mud_plaster") for x in range(5, 31, 2) for z in (5, 21)]; a.cyl(18, F + 6, 13, 6.5, F + 7, "sandstone_bricks"); a.dome(18, F + 8, 13, 6.4, "mosaic_blue", ry=6); a.cyl(18, F + 6, 13, 5.3, F + 7, "air"); a.dome(18, F + 8, 13, 5.2, "air", ry=5); a.box(18, F + 14, 13, 18, F + 15, 13, "gold_block")
    for k in range(10): t = k * math.pi / 5; a.box(round(18 + 5.4 * math.cos(t)), F + 10, round(13 + 5.4 * math.sin(t)), round(18 + 5.4 * math.cos(t)), F + 10, round(13 + 5.4 * math.sin(t)), "yellow_glass")
    a.cyl(18, G, 13, 3.4, G, "water"); a.cyl(18, 2, 13, 3.6, 2, "mosaic_blue"); a.cyl(18, G, 13, 4.4, G, "mosaic_gold", inner=3.4); [a.cyl(x, F, z, 0.6, F + 5, "marble_pillar") for x in (12, 24) for z in (8, 18)]
    for q, w in ((15, 0), (16, 1), (17, 2), (18, 2), (19, 1), (20, 0)): a.box(q, F, 21, q, F + 2 + w, 21, "air")
    a.box(13, F, 22, 22, F + 7, 22, "sandstone_bricks"); [a.box(q, F, 22, q, F + 2 + w, 22, "air") for q, w in ((15, 0), (16, 1), (17, 2), (18, 2), (19, 1), (20, 0))]; a.box(14, F + 6, 22, 21, F + 6, 22, "mosaic_gold")
    for z in (9, 13, 17): h.barber(8, z, "e"); a.put(6, F + 1, z, "wall_mirror", "w"); a.put(6, F, z, "basin", "w")
    h.keeper("barber", 8, 11, "n"); h.keeper("barber", 27, 9, "w"); h.barber(27, 7, "s"); a.put(27, F + 1, 6, "wall_mirror"); [h.chair(28, z, "orange_sofa" if z != 16 else "red_bean_bag", "e", guest=z == 16) for z in (12, 14, 16)]; a.put(26, F, 13, "coffee_table"); a.put(26, F + 1, 13, "tea_set"); [a.put(x, F, z, "red_rug") for x in (26, 27) for z in (15, 16)]
    [a.box(x, F + 4, z, x, F + 4, z, "lantern") for x, z in ((9, 11), (27, 11), (9, 17), (27, 18))]; [a.put(x, F, 24, "vase") for x in (13, 22)]; a.tree(4, F, 28, 0.7, "palm_log", "palm_leaves"); pole(a, 12, F, 23, 4); h.path(15, 21, 20, 30, "smooth_sandstone"); h.look("wait", (22, 17, "n"), (14, 18, "n")); h.look("gaze", (24, 12, "w"), (11, 25, "s")); h.home((14, 7)); return h


def north_village():
    """Three great barrels lie side by side in the snow. In one is steam, in one are chairs, in one it is quiet."""
    h = House("earth_salon_north_village", "The Barrel Barbers", 36, 14, 36, "Hot steam, cold roll in the snow, beard trim. In that order."); a = h.a
    a.box(3, G, 5, 32, G, 23, "spruce_planks")
    for cx, r in ((8, 4.6), (18, 5.8), (28, 4.6)):
        cy = F + round(r) - 2
        for z in range(6, 21):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                for y in range(F, int(cy + r) + 2):
                    e = math.hypot(x - cx, y - cy)
                    if e <= r + 0.3: a.box(x, y, z, x, y, z, ("black_iron" if z in (8, 18) else "redwood_planks" if (x + y) % 2 else "maple_planks") if e > r - 0.8 else "spruce_planks" if z == 6 else "air")
        a.box(round(cx - r + 1), F, 7, round(cx + r - 1), F + 1, 19, "air")
    for cx, r in ((8, 4.6), (18, 5.8), (28, 4.6)):                         # the fronts
        cy = F + round(r) - 2
        for x in range(int(cx - r), int(cx + r) + 2):
            for y in range(F, int(cy + r) + 1):
                if math.hypot(x - cx, y - cy) <= r - 0.6: a.box(x, y, 19, x, y, 19, "glass" if y > F + 2 else "spruce_planks")
        w = 1 if cx == 18 else 0; a.box(cx - w, F, 19, cx + w, F + 2, 20, "air")
    a.box(12, F, 11, 13, F + 2, 13, "air"); a.box(23, F, 11, 24, F + 2, 13, "air"); a.box(11, G, 11, 25, G, 13, "spruce_planks"); [a.box(x, F + 3, 11, x + 1, F + 3, 13, "spruce_planks") for x in (12, 23)]
    for x in (15, 18, 21): h.barber(x, 9, "s"); a.put(x, F + 1, 7, "wall_mirror"); a.put(x, F, 7, "spruce_slab")
    h.keeper("barber", 17, 10, "n"); h.keeper("barber", 20, 11, "n"); a.put(8, F, 8, "fire_pit", on=True); [h.chair(6, z, "bench", "w", guest=z == 10) for z in (10, 13, 16)]; [h.chair(26, z, "rocking_chair", "w", guest=z == 9) for z in (9, 16)]; a.put(29, F, 9, "bookcase"); a.put(29, F, 15, "keg"); [a.put(x, F, z, "red_rug") for x in (17, 18, 19) for z in (14, 15, 16)]; [a.box(18, F + 7, z, 18, F + 7, z, "lantern") for z in (10, 16)]; a.box(8, F + 5, 13, 8, F + 5, 13, "lantern"); a.box(28, F + 5, 13, 28, F + 5, 13, "lantern")
    pole(a, 13, F, 21, 5); pole(a, 23, F, 21, 5); a.box(5, F, 24, 9, F, 27, "snow_block"); h.path(16, 20, 20, 30, "spruce_planks"); h.look("wait", (18, 13, "n"), (15, 14, "n")); h.look("gaze", (11, 24, "s")); h.home((28, 8)); a.tree(33, F, 28, 0.7, "spruce_log", "spruce_leaves"); return h


def nine_mouths():
    """A long green boat on dry land, under a woven roof, with paper lanterns from bow to stern."""
    h = House("earth_salon_nine_mouths", "The Long Boat Salon", 36, 15, 36, "It used to come to its customers. Then it liked one of them and stayed."); a = h.a
    a.cyl(18, G, 13, 15, G, "mud", squash=3); n = 31
    for i in range(n + 1):
        x = 2 + i; t = (i - n / 2) / (n / 2); w = round(6 * math.sqrt(max(0, 1 - abs(t) ** 2.6))); lift = round(max(0, abs(t) - 0.62) * 8)
        a.box(x, G, 13 - w, x, G, 13 + w, "mangrove_planks"); a.box(x, F + lift, 13 - w, x, F + lift, 13 + w, "mangrove_planks") if lift else None
        for v in (13 - w, 13 + w): a.box(x, F, v, x, F + lift, v, "green_concrete"); a.box(x, F + 1 + lift, v, x, F + 1 + lift, v, "red_lacquer")
        if w > 1 and not lift: a.box(x, F, 14 - w, x, F + 5, 12 + w, "air")
        if 6 <= i <= 25: [a.box(x, F + 4 + round(3.2 * math.cos(v / 8 * 1.45)), 13 + v, x, F + 4 + round(3.2 * math.cos(v / 8 * 1.45)), 13 + v, "roof_thatch" if i % 5 else "bamboo_log") for v in range(-8, 9)]
        if i in (6, 12, 19, 25): [a.box(x, F, 13 + s * w, x, F + 5, 13 + s * w, "bamboo_log") for s in (-1, 1)]
    a.box(16, F, 17, 20, F + 2, 20, "air"); a.box(16, G, 18, 20, G, 24, "bamboo_planks")
    for x in (12, 16, 20, 24): h.barber(x, 10, "s"); a.put(x, F + 1, 8, "wall_mirror"); a.box(x, F, 8, x, F, 8, "bamboo_planks")
    h.keeper("barber", 14, 10, "w"); h.keeper("barber", 22, 10, "w"); [h.chair(x, 17, "green_bean_bag" if x < 18 else "yellow_bean_bag", "s", guest=x == 25) for x in (10, 13, 23, 25)]; a.put(28, F, 13, "bookcase", "e") if a.v[29, F, 13] > 1 else a.put(27, F, 13, "tall_plant"); a.put(9, F, 12, "aquarium", "w")
    for x in (9, 14, 22, 27): a.box(x, F + 3, 21, x, F + 3, 21, "paper_lantern")
    [a.box(x, F + 4, 21, x, F + 4, 21, "bamboo_log") for x in (9, 14, 22, 27)]; [a.box(x, F + 5, 13, x, F + 5, 13, "paper_lantern") for x in (11, 18, 25)]; pole(a, 15, F, 21, 3); pole(a, 21, F, 21, 3); h.path(16, 21, 20, 30, "bamboo_planks"); h.look("wait", (18, 14, "n"), (20, 14, "n")); h.look("gaze", (12, 24, "s")); h.home((10, 14)); return h


for f in (riviera, maple_court, caravan_town, north_village, nine_mouths): f().done()
