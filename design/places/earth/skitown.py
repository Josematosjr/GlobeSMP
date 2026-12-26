"""Kaltenhorn: a ski town, its slope, and a cable car up to the ridge."""
from kit import *
from town import house, rope_lights, fountain

p = Place("earth_ski_town", "Kaltenhorn", "earth", lat=46.02, lon=7.749, shift=(25, 8), r=156, kind="settlement", lights=2,
          text="The lifts stopped in the middle of a run. There are still skis standing in the snow outside the inn, in pairs.")
Y0, B, TOP = 138, 7, 74                 # world height of layer 0, the town's ground, the ridge
G = B; F = B + 1
a = p.piece("town", 280, 104, 112, sit="fixed", y=Y0, base="stone")
m = 56
r = rng("kalten")
p.pad(46, 24, y=Y0 + B, at=(92, 0)); p.pad(40, 22, y=Y0 + B, at=(100, -22)); p.pad(40, 22, y=Y0 + B, at=(100, 24)); p.pad(15, 12, y=Y0 + TOP, at=(-122, 0))
a.turf(G, 54, "snow_block", 230, m, 1, 0.3)


def snowy(x0, z0, x1, z1, y, share=0.8):
    """Snow on every roof."""
    for u in range(x0, x1 + 1):
        for v in range(z0, z1 + 1):
            k = np.nonzero(a.v[u, y:, v] > 1)[0]
            if len(k) and a.v[u, y + k[-1], v] in ROOFS and r.random() < share: a.v[u, min(103, y + k[-1] + 1), v] = p.num("snow_block")


ROOFS = {p.num("roof_slate"), p.num("spruce_planks"), p.num("roof_tile_brown")}


def chalet(x, z, w, d, floors, seed, door):
    """Stone below, dark wood above, balconies and a roof far out over both."""
    col = ("spruce_planks", "redwood_planks", "dark_beam")[seed % 3]
    y = house(a, x, F, z, w, d, floors, col, "roof_slate" if seed % 2 else "roof_tile_brown", seed, door, 0.6, "dark_beam", over=2, base="cobblestone")
    for f in range(1, floors):
        yy = F + f * 4 - 1
        for v, s in ((z - 1, 1), (z + d, -1)): a.box(x, yy, v, x + w - 1, yy, v, "spruce_planks"); a.box(x, yy + 1, v, x + w - 1, yy + 1, v, "dark_beam")
    snowy(x - 3, z - 3, x + w + 3, z + d + 3, F + floors * 4 - 1)


# the main street runs from the lift to the church
a.box(196, G, m - 3, 270, G, m + 3, "path_stones"); a.box(228, G, 20, 233, G, 94, "path_stones"); a.swap("path_stones", "packed_snow", 0.35, 4, 2)
spots = [(203, 38, 13, 11, 2, "s"), (217, 40, 10, 9, 3, "s"), (236, 39, 12, 11, 2, "s"), (203, 64, 11, 10, 3, "n"), (216, 64, 11, 12, 2, "n"), (236, 65, 13, 10, 2, "n"), (212, 22, 13, 10, 2, "e"), (237, 22, 11, 11, 3, "w"), (213, 82, 12, 9, 2, "e"), (237, 82, 12, 10, 2, "w"), (252, 26, 10, 9, 2, "s")]
for i, (x, z, w, d, f, o) in enumerate(spots): chalet(x, z, w, d, f, i, o)
# the church, with a spire like a needle
x, z = 253, 62
a.box(x, G, z, x + 19, G, z + 11, "cobblestone"); a.walls(x, F, z, x + 19, F + 8, z + 11, "plaster_white"); a.box(x + 1, F, z + 1, x + 18, F + 9, z + 10, "air"); a.gable(x, F + 9, z, x + 19, z + 11, "roof_slate", "plaster_white", "x", 1); a.windows(x + 3, F + 2, z, x + 17, F + 5, z + 11, "blue_glass", 1, 4, 3)
a.box(x - 5, G, z + 3, x, F + 19, z + 8, "plaster_white"); a.box(x - 4, F, z + 4, x + 1, F + 18, z + 7, "air"); a.box(x - 5, F, z + 5, x - 5, F + 2, z + 6, "air"); a.cone(x - 2.5, F + 20, z + 5.5, 4, F + 40, "roof_slate", 0.4, True); a.box(x - 3, F + 41, z + 5, x - 3, F + 43, z + 5, "gold_block"); [a.box(u, F + 14, v, u, F + 16, v, "air") for u, v in ((x - 5, z + 5), (x - 5, z + 6), (x - 3, z + 3), (x - 3, z + 8))]; a.box(x - 3, F + 17, z + 5, x - 3, F + 17, z + 5, "gold_block")
for u in range(x + 5, x + 16, 3): a.box(u, F, z + 2, u, F, z + 4, "spruce_planks"); a.box(u, F, z + 7, u, F, z + 9, "spruce_planks")
a.box(x + 17, F, z + 4, x + 17, F, z + 7, "polished_marble"); a.box(x + 9, F + 8, z + 5, x + 9, F + 8, z + 5, "lamp"); snowy(x - 1, z - 2, x + 21, z + 13, F + 8)
# the old grand hotel closes the street
x, z = 252, 38
a.room(x, G, z, x + 20, F + 20, z + 12, "plaster_cream", "polished_marble", "spruce_planks"); [a.box(x + 1, F + k * 4 - 1, z + 1, x + 19, F + k * 4 - 1, z + 11, "spruce_planks") for k in range(1, 5)]; a.windows(x, F + 1, z, x + 20, F + 19, z + 12, "cottage_window", 1, 2, 2, 2, "cottage_window_lit", 0.4, 3); a.hip(x, F + 21, z, x + 20, z + 12, "roof_slate", 1, 1, 4); a.walls(x - 1, F + 19, z - 1, x + 21, F + 19, z + 13, "dark_beam")
for u in (x, x + 17): a.box(u - 1, G, z + 10, u + 4, F + 25, z + 14, "plaster_cream"); a.box(u, F, z + 11, u + 3, F + 24, z + 13, "air"); a.cone(u + 1.5, F + 26, z + 12, 3.5, F + 34, "verdigris", 0.4, True); a.windows(u - 1, F + 1, z + 10, u + 4, F + 24, z + 14, "cottage_window", 1, 2, 1, 2, "cottage_window_lit", 0.4, 4)
a.box(x + 9, F, z + 12, x + 11, F + 3, z + 12, "air"); a.box(x + 7, F + 4, z + 13, x + 13, F + 4, z + 16, "dark_beam"); [a.box(u, F, z + 16, u, F + 3, z + 16, "dark_beam") for u in (x + 7, x + 13)]; a.spiral(x + 3, z + 3, G, F + 15, "spruce_planks", 1, "dark_beam", floors=[F + k * 4 - 1 for k in range(1, 5)]); [a.box(u, F + 4 * k, z + 2, u, F + 4 * k, z + 3, "bed") for u in range(x + 8, x + 19, 4) for k in range(1, 5)]; [a.box(x + 10, F + 4 * k + 2, z + 6, x + 10, F + 4 * k + 2, z + 6, "lantern") for k in range(5)]; a.box(x + 14, F, z + 3, x + 14, F, z + 8, "polished_marble"); snowy(x - 2, z - 2, x + 23, z + 17, F + 20)
# the frozen rink, strings of lights, a fire
a.cyl(222, G, 100, 9, G, "ice", rz=6); [a.lamp(u, F, v, 4) for u, v in ((211, 96), (233, 96), (228, 34), (233, 76), (200, 51), (246, 51), (200, 61), (246, 61))]; rope_lights(a, (211, F + 5, 96), (233, F + 5, 96)); rope_lights(a, (203, F + 9, 50), (203, F + 9, 63)); rope_lights(a, (219, F + 9, 50), (219, F + 9, 63)); rope_lights(a, (238, F + 9, 50), (238, F + 9, 63)); fountain(a, 230, G, m, 4, "granite_bricks"); a.swap("water", "ice", 1.0, 3, 1, (slice(224, 237), slice(G, F + 4), slice(50, 63)))
for u in range(205, 212): a.box(u, F, 62, u, F + 1 + u % 2, 62, ("container_red", "container_blue", "container_yellow")[u % 3]) if u % 2 else None
for u, v, h in ((198, 24, 14), (204, 18, 11), (226, 14, 13), (248, 16, 12), (262, 22, 15), (199, 80, 12), (205, 92, 15), (252, 88, 14), (262, 84, 12), (243, 100, 13), (270, 80, 11), (194, 34, 13)): a.pine(u, F, v, h); a.box(u, F + h, v, u, min(F + h + 1, 103), v, "snow_block")


# the cable car: valley station, pylons, ridge station
def station(x, y, along):
    a.box(x, y - 1, m - 6, x + 15, y - 1, m + 6, "old_concrete"); a.box(x, y, m - 6, x + 15, y + 11, m + 6, "air")
    a.walls(x, y, m - 6, x + 15, y + 10, m + 6, "spruce_planks"); a.box(x, y, m - 6, x + 15, y + 2, m + 6, "granite_bricks"); a.box(x + 1, y, m - 5, x + 14, y + 10, m + 5, "air"); a.gable(x, y + 11, m - 6, x + 15, m + 6, "roof_slate", "spruce_planks", "x", 1); o = x if along < 0 else x + 15; i = x + 15 if along < 0 else x
    a.box(o, y + 4, m - 4, o, y + 10, m + 4, "air"); a.box(i, y, m - 1, i, y + 2, m + 1, "air"); a.box(x + 6, y + 9, m - 3, x + 9, y + 9, m + 3, "girder_steel"); a.cyl(x + 7, y + 8, m, 3, y + 8, "rusty_steel"); a.windows(x + 2, y + 4, m - 6, x + 13, y + 6, m + 6, "glass", 2, 3, 1); a.box(x + 7, y + 6, m, x + 7, y + 6, m, "lamp"); a.box(x + 2, y, m - 5, x + 5, y, m - 5, "metal_panel"); snowy(x - 1, m - 8, x + 17, m + 8, y + 10)


pts = [(188, F + 8), (148, 47), (118, 66), (80, 80), (32, TOP + 9)]
for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
    for s in (-3, 3): a.curve(lambda t, s=s: (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - 3 * 4 * t * (1 - t) * abs(x1 - x0) / 60, m + s), "black_iron", 160, 0.5, False)
for x, y in pts[1:-1]:
    for s in (-1, 1): a.line((x + s * 3, max(0, y - 30), m), (x + s, y, m), "girder_steel", 0.5); a.line((x, max(0, y - 30), m + s * 3), (x, y, m + s), "girder_steel", 0.5)
    for k in range(4, 30, 5): w = 1 + k // 10; a.walls(x - w, y - k, m - w, x + w, y - k, m + w, "girder_steel")
    a.box(x, y, m - 4, x, y, m + 4, "old_steel")
station(188, F, -1); station(17, TOP + 1, 1)
for x, s, c, d in ((166, -3, "container_red", 0), (100, 3, "container_blue", 0), (60, -3, "container_red", 0)):
    k = np.nonzero(a.v[x, :, m + s] == p.num("black_iron"))[0]
    if not len(k): continue
    y = int(k[-1]); a.box(x, y - 2, m + s, x, y - 1, m + s, "old_steel"); a.box(x - 2, y - 6, m + s - 1, x + 2, y - 3, m + s + 1, c); a.box(x - 2, y - 5, m + s - 1, x + 2, y - 4, m + s + 1, "glass"); a.box(x - 1, y - 5, m + s, x + 1, y - 4, m + s, "air")
a.box(10, TOP, m - 10, 18, TOP, m + 10, "spruce_planks"); [a.box(u, TOP + 1, v, u, TOP + 1, v, "dark_beam") for u in range(10, 19) for v in (m - 10, m + 10)]; [a.box(10, TOP + 1, v, 10, TOP + 1, v, "dark_beam") for v in range(m - 10, m + 11)]; [a.box(u, TOP + 1, v, u, TOP + 1, v + 1, "spruce_planks") for u, v in ((12, m - 7), (15, m - 6), (13, m + 5))]; a.box(33, TOP + 1, m - 6, 33, TOP + 3, m - 6, "container_red")
p.chest(a, 254 + 17, F + 16, 40 + 8, "settlement", "vault"); p.chest(a, 28, TOP + 1, m + 4, "wild", "chest"); p.chest(a, 253 + 18, F, 62 + 9, "settlement", "crate"); p.chest(a, 201, F, m - 4, "industrial", "crate")
