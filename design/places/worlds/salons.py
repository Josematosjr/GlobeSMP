"""Barber shops and salons of the other worlds, one drawing each. Earth's are in earth/salons.py."""
from house import *


def first_landing():
    """A flower grown to the size of a house: petals of rose marble around a round room of glass."""
    h = House("oruna_salon_first_landing", "Salon Star Bloom", 36, 20, 36, "The petals close when it rains. The barber says they also close for bad manners."); a = h.a; x0, z0 = 18, 14
    h.ground("goldleaf_turf", plants=("star_bloom", "silkbloom"), share=0.05); a.cyl(x0, G, z0, 11, G, "polished_rose_marble"); a.cyl(x0, F, z0, 9.4, F + 4, "pink_glass", inner=8.3); a.cyl(x0, F, z0, 8.3, F + 4, "air"); a.dome(x0, F + 5, z0, 9.4, "pink_glass", ry=5, shell=1); a.cyl(x0, F + 5, z0, 1.5, F + 11, "gold_block"); a.dome(x0, F + 11, z0, 2, "amber_lamp")
    for k in range(8):                                                      # petals: they rise from the wall and bend outwards
        t = k * math.pi / 4 + math.pi / 8
        for j in range(12):
            q = 9.6 + (j / 11) ** 2 * 4.2; y = F + j if j < 9 else F + 9; w = 3.3 * math.sin(math.pi * (j + 1.5) / 14)
            for s in np.arange(-w, w + 0.1, 0.5): u, v = round(x0 + q * math.cos(t) - s * math.sin(t)), round(z0 + q * math.sin(t) + s * math.cos(t)); a.box(u, y, v, u, y, v, "rose_marble" if j < 8 else "pink_concrete" if j < 11 else "magenta_concrete") if 0 <= u < a.w and 0 <= v < a.d else None
    a.box(16, F, 21, 20, F + 2, 26, "air"); a.box(16, F + 3, 22, 20, F + 3, 24, "gold_block")
    for x, b, u, w in ((13, "e", 11, 0), (23, "w", 25, 0)):
        for z in (11, 15): h.barber(x, z, b); a.put(u, F, z, "standing_mirror", "w" if b == "e" else "e")
    h.keeper("barber", 13, 13, "n"); h.keeper("barber", 23, 13, "n"); [h.chair(x, 8, "magenta_bean_bag" if x != 20 else "pink_bean_bag", "n", guest=x == 20) for x in (16, 18, 20)]; a.put(14, F, 19, "tall_plant"); a.put(22, F, 19, "tall_plant"); [a.put(x, F, z, "pink_rug") for x in (17, 18, 19) for z in (12, 13, 14)]; [a.box(x, F + 4, z, x, F + 4, z, "lantern") for x, z in ((11, 13), (25, 13), (18, 7))]
    h.path(16, 24, 20, 31, "polished_rose_marble"); pole(a, 14, F, 27, 4); pole(a, 22, F, 27, 4); h.look("wait", (18, 16, "n"), (18, 11, "w")); h.look("gaze", (15, 29, "s"), (23, 29, "s")); h.home((18, 9)); return h


def pillar_town():
    """A cave in a cooled lava bubble. The hair dryer is a crack in the floor."""
    h = House("ashka_salon_pillar_town", "The Singed Lock", 36, 16, 36, "Hot towels are free. So are hot chairs, hot scissors and hot gossip."); a = h.a
    s, X, Yy, Z = a.near(18, F, 13, 16.5, 11.5); n3 = noise3(a.w, a.h, a.d, 5, "singed")[s]; m = ((X - 18) / 15) ** 2 + ((Yy - F) / 10.5) ** 2 + ((Z - 13) / 11) ** 2 <= 0.86 + 0.3 * n3; a.v[s][m & (Yy >= G)] = a._i("scoria")
    crack = m & (Yy > G) & (np.abs(noise3(a.w, a.h, a.d, 7, "crack")[s] - 0.5) < 0.018); a.v[s][crack] = a._i("magma_rock"); s, X, Yy, Z = a.near(18, F, 13, 13, 8.4); m = ((X - 18) / 11.6) ** 2 + ((Yy - F) / 7) ** 2 + ((Z - 13) / 7.6) ** 2 <= 1; a.v[s][m & (Yy >= F)] = 1; a.cyl(18, G, 13, 12, G, "polished_scoria", squash=2.6)
    a.box(16, F, 18, 20, F + 2, 26, "air"); a.box(17, F + 3, 18, 19, F + 3, 26, "air"); [a.box(x, F, 24, x, F + 3, 24, "polished_basalt") for x in (15, 21)]; a.box(15, F + 4, 24, 21, F + 4, 24, "polished_basalt"); a.box(17, F + 5, 24, 19, F + 5, 24, "amber_lamp"); [a.box(x, G, z, x, G, z, "magma_rock") for x, z in ((9, 13), (10, 14), (26, 13), (27, 12), (26, 14))]
    for x in (13, 17, 21): h.barber(x, 9, "s"); a.box(x, F, 7, x, F, 7, "polished_basalt"); a.put(x, F + 1, 7, "mirror")
    h.keeper("barber", 15, 9, "w"); h.keeper("barber", 19, 9, "e"); [h.chair(x, z, "red_bean_bag" if g else "orange_armchair", b, guest=g) for x, z, b, g in ((11, 15, "w", False), (12, 17, "s", True), (24, 15, "e", False), (23, 17, "s", True))]; [a.box(x, F + 5, z, x, F + 5, z, "amber_lamp") for x, z in ((13, 12), (23, 12), (18, 14))]; a.box(8, F, 11, 8, F, 11, "ember_glass") if a.v[8, F, 11] == 1 else None; a.put(25, F, 10, "keg")
    pole(a, 13, F, 26, 5); h.path(16, 19, 20, 31, "polished_scoria"); h.look("wait", (18, 13, "n"), (20, 14, "n")); h.look("gaze", (14, 28, "s"), (23, 28, "s")); h.home((24, 11)); return h


def bluehaven():
    """A tent of felt on a ring of ice: outside it glitters, inside one takes off three coats and sits down."""
    h = House("mirel_salon_bluehaven", "The Warm Comb", 36, 17, 36, "They warm the comb before they start. It is the small things."); a = h.a; x, z = 18, 13
    a.cyl(x, G, z, 11.4, G, "ice_bricks"); a.cyl(x, G, z, 9, G, "birch_planks"); a.cyl(x, F, z, 11.2, F + 2, "clear_ice", inner=9.6); [a.box(round(x + 11 * math.cos(t)), F, round(z + 11 * math.sin(t)), round(x + 11 * math.cos(t)), F + 5, round(z + 11 * math.sin(t)), "blue_ice") for t in [k * math.pi / 6 + math.pi / 12 for k in range(12)]]
    for k in range(11): r = 9.4 if k < 3 else 9.4 * (1 - ((k - 2) / 9) ** 1.5); a.cyl(x, F + k, z, max(1, r), F + k, "wool" if k % 4 else "blue_wool"); a.cyl(x, F + k, z, max(0.5, r - 1.2), F + k, "air")
    a.cyl(x, F + 11, z, 1.4, F + 11, "red_wool"); a.box(x - 2, F, z + 7, x + 2, F + 2, z + 12, "air"); [a.box(x + s * 3, F, z + 9, x + s * 3, F + 3, z + 11, "ice_bricks") for s in (-1, 1)]; a.box(x - 3, F + 3, z + 9, x + 3, F + 3, z + 11, "ice_bricks"); a.box(x - 1, F + 4, z + 11, x + 1, F + 4, z + 11, "azure_lamp")
    for u, b in ((-5, "e"), (5, "w")):
        for w in (-2, 2): h.barber(x + u, z + w, b); a.put(x + u + (-2 if u < 0 else 2), F, z + w, "standing_mirror", "w" if u < 0 else "e")
    h.keeper("barber", x - 5, z, "n"); h.keeper("barber", x + 5, z, "n"); a.put(x, F, z, "stove", "n", on=True); a.box(x, F + 1, z, x, F + 9, z, "black_iron"); [h.chair(x + u, z - 6, "light_blue_sofa" if u else "white_armchair", "n", guest=u == 0) for u in (-3, 0, 3)]; [a.put(x + u, F, z + w, "light_blue_rug") for u in (-2, -1, 1, 2) for w in (2, 3)]
    [a.box(x + u, F + 5, z + w, x + u, F + 5, z + w, "lantern") for u, w in ((-4, 0), (4, 0), (0, -4))]; pole(a, x - 5, F, z + 13, 5); h.path(x - 2, z + 9, x + 2, z + 18, "ice_bricks"); h.look("wait", (x - 1, z + 3, "n"), (x + 2, z + 4, "n")); h.look("gaze", (x - 6, z + 15, "s"), (x + 6, z + 14, "s")); h.home((x + 2, z - 4)); return h


def underlight():
    """A capsule of white shell with a stripe of violet light all the way round, sunk one step into the dust."""
    h = House("luna_salon_underlight", "Zero G Hair", 36, 14, 36, "In this gravity every haircut has volume."); a = h.a
    s, X, Yy, Z = a.near(18, F + 3, 13, 15.5, 8.4)
    e = (np.abs((X - 18) / 14.6) ** 3 + np.abs((Yy - F - 2) / 6.2) ** 3 + np.abs((Z - 13) / 8.4) ** 3); a.v[s][(e <= 1) & (Yy >= G)] = a._i("white_concrete"); e2 = (np.abs((X - 18) / 13.4) ** 3 + np.abs((Yy - F - 2) / 5) ** 3 + np.abs((Z - 13) / 7.2) ** 3); a.v[s][(e2 <= 1) & (Yy >= F)] = 1; band = (e <= 1) & (e2 > 1); a.v[s][band & (Yy == F + 4)] = a._i("violet_bricks"); a.v[s][band & (Yy == F + 1)] = a._i("station_violet")
    a.v[s][band & (Yy >= F + 2) & (Yy <= F + 3) & (np.broadcast_to(np.abs(X - 18), e.shape) > 6)] = a._i("purple_glass"); a.box(6, G, 7, 30, G, 19, "station_tile"); a.box(16, F, 18, 20, F + 2, 24, "air"); [a.box(x, F, 21, x, F + 3, 23, "white_concrete") for x in (15, 21)]; a.box(15, F + 3, 21, 21, F + 3, 23, "white_concrete"); a.box(16, F + 3, 23, 20, F + 3, 23, "azure_lamp")
    for x in (10, 14, 22, 26): h.barber(x, 10, "s"); a.put(x, F + 1, 7, "wall_mirror") if a.v[x, F + 1, 6] > 1 else a.put(x, F, 8, "standing_mirror")
    h.keeper("barber", 12, 10, "w"); h.keeper("barber", 24, 10, "w"); a.cyl(18, F, 12, 1.4, F, "azure_lamp"); a.put(18, F + 1, 12, "holo_globe"); [h.chair(x, 17, "purple_sofa" if x in (10, 26) else "magenta_bean_bag", "s", guest=x == 13) for x in (10, 13, 23, 26)]; a.put(7, F, 13, "aquarium", "w"); a.put(28, F, 13, "tall_plant"); [a.box(x, F + 6, 13, x, F + 6, 13, "azure_lamp") for x in (11, 18, 25)]
    pole(a, 14, F, 25, 5); pole(a, 22, F, 25, 5); h.path(16, 19, 20, 31, "metal_panel"); h.look("wait", (18, 15, "n"), (16, 14, "n")); h.look("gaze", (12, 27, "s"), (25, 27, "s")); h.home((20, 9)); return h


for f in (first_landing, pillar_town, bluehaven, underlight): f().done()
