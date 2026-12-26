"""The Cold Library: an arctic outpost, and under it a vault full of seeds."""
from kit import *
from craft import jet

p = Place("earth_arctic_outpost", "The Cold Library", "earth", lat=78.223, lon=15.65, shift=(0, 20), r=104, kind="science", lights=1,
          text="One of every seed there is, asleep at minus eighteen. Whoever filled the shelves expected to be needed later.")
G = 30; F = G + 1; c = 64
a = p.piece("outpost", 144, 66, 128, sit="fixed", y=101 - G, base="stone")
r = rng("arctic")
p.pad(58, 26, y=101, at=(0, 0)); p.pad(44, 22, y=101, at=(-34, 34)); p.pad(44, 22, y=101, at=(34, 34)); p.pad(40, 22, y=101, at=(40, -26))
a.turf(G, 56, "packed_snow", 70, 58, 1, 0.5)


def module(x, z, L, col, along="x", y=5, seed=0):
    """A cabin on legs, so that the snow blows through under it."""
    w, d = (L, 7) if along == "x" else (7, L); b = F + y - 2
    for u in range(x, x + w, 5 if along == "x" else 6):
        for v in range(z, z + d, 6 if along == "x" else 5): a.box(u, G - 1, v, u, b - 1, v, "old_steel")
    a.room(x, b, z, x + w - 1, b + 5, z + d - 1, col, "metal_panel", "white_steel"); a.walls(x, b + 4, z, x + w - 1, b + 4, z + d - 1, "white_steel")
    if along == "x": [a.box(u, b + 2, v, u + 1, b + 3, v, "cottage_window_lit" if rng(seed, u).random() < 0.5 else "glass") for u in range(x + 2, x + w - 3, 4) for v in (z, z + d - 1)]; a.box(x + w // 2, b + 4, z + 3, x + w // 2, b + 4, z + 3, "lamp")
    else: [a.box(u, b + 2, v, u, b + 3, v + 1, "cottage_window_lit" if rng(seed, v).random() < 0.5 else "glass") for v in range(z + 2, z + d - 3, 4) for u in (x, x + w - 1)]; a.box(x + 3, b + 4, z + d // 2, x + 3, b + 4, z + d // 2, "lamp")
    return b


b = module(48, 40, 26, "container_red", "x", seed=1); module(48, 60, 26, "container_blue", "x", seed=2); module(76, 40, 27, "container_yellow", "z", seed=3); module(38, 40, 27, "container_green", "z", seed=4)
for x, z in ((74, 42), (74, 62), (45, 42), (45, 62)): a.room(x, b, z, x + 3, b + 4, z + 3, "white_steel", "metal_panel", "white_steel"); a.box(x - 1, b + 1, z + 1, x + 4, b + 2, z + 2, "air")
a.flight(61, b, 68, 0, 1, b - G, "metal_grate", 1, -1); a.box(60, b, 67, 62, b, 67, "metal_grate"); a.box(61, b + 1, 66, 61, b + 2, 66, "air")          # the way in, from the south
a.flight(61, b, 38, 0, -1, b - G, "metal_grate", 1, -1); a.box(60, b, 39, 62, b, 39, "metal_grate"); a.box(61, b + 1, 40, 61, b + 2, 40, "air")
# inside: beds, a mess room, instruments, a small jungle under lamps
for u in range(50, 72, 3): a.box(u, b + 1, 41, u, b + 1, 42, "bed") if abs(u - 61) > 1 else None
for u in range(51, 72, 5): a.box(u, b + 1, 62, u + 2, b + 1, 62, "spruce_planks") if abs(u - 61) > 3 else None
a.box(49, b + 1, 65, 54, b + 1, 65, "furnace")
for v in range(47, 60, 2): a.box(81, b + 1, v, 81, b + 1, v, "metal_panel"); a.box(81, b + 2, v, 81, b + 2, v, "station_glow_window")
for v in range(45, 62): a.box(39, b + 1, v, 39, b + 1, v, ("wheat_crop", "big_fern", "tulip", "sunflower_stem")[v % 4]); a.box(39, b, v, 39, b, v, "coarse_dirt"); a.box(43, b + 1, v, 43, b + 1, v, ("fern", "berry_bush", "wheat_crop")[v % 3]); a.box(43, b, v, 43, b, v, "coarse_dirt"); a.box(41, b + 4, v, 41, b + 4, v, "lamp") if v % 5 == 0 else None
# a white ball for the radar, fuel, a snow tractor, a mast
a.cyl(98, G, 34, 7, F + 3, "white_steel"); a.cyl(98, F, 34, 6, F + 3, "air"); a.dome(98, F + 11, 34, 10, "wool", 10); a.dome(98, F + 11, 34, 10, "wool", 8, up=False); a.dome(98, F + 11, 34, 9, "air", 9); a.dome(98, F + 11, 34, 9, "air", 7, up=False); a.cyl(98, F + 4, 34, 6, F + 4, "metal_grate"); a.spiral(98, 34, G, F + 4, "old_steel", 1, "girder_steel", floors=(F + 4,)); a.box(98, F, 26, 98, F + 1, 29, "air"); a.box(98, F, 40, 98, F + 1, 42, "air")
a.line((100, F + 5, 34), (100, F + 9, 34), "old_steel", 0.5); a.dome(100, F + 12, 34, 4, "white_steel", 3, 1, up=False)
for k in range(3): a.cyl(112, F, 52 + k * 10, 4, F + 6, ("white_steel", "container_red", "white_steel")[k]); a.cyl(112, F + 7, 52 + k * 10, 3, F + 7, "old_steel"); a.box(107, F, 52 + k * 10, 107, F + 1, 60 if k < 2 else 72, "rusty_steel") if k < 2 else None
a.box(88, F, 74, 96, F, 75, "black_iron"); a.box(88, F, 78, 96, F, 79, "black_iron"); a.box(88, F + 1, 74, 96, F + 1, 79, "container_red"); a.box(93, F + 2, 74, 96, F + 4, 79, "container_red"); a.box(96, F + 3, 75, 96, F + 3, 78, "glass"); a.box(97, F, 73, 97, F + 1, 80, "old_steel")
for y in range(F, F + 26, 1): a.walls(29, y, 30, 31, y, 32, "girder_red" if (y // 4) % 2 else "white_steel") if y % 2 == 0 else [a.box(u, y, v, u, y, v, "girder_red") for u in (29, 31) for v in (30, 32)]
a.box(30, F + 26, 31, 30, F + 30, 31, "white_steel"); a.box(30, F + 31, 31, 30, F + 31, 31, "lamp"); a.box(30, F, 31, 30, F + 25, 31, "air")
# landing strip with a small aircraft, half drifted over
a.box(8, G, 86, 136, G, 97, "packed_snow"); a.swap("packed_snow", "asphalt", 0.45, 9, 3, (slice(8, 137), slice(G, G + 1), slice(86, 98)))
for u in range(10, 136, 9): a.box(u, F, 85, u, F, 85, "container_red"); a.box(u, F, 98, u, F, 98, "container_red")
q = jet(p, "small", "container_yellow", "black_iron", engines=2).v; q = np.rot90(q, 1, (0, 2)); a.paste(q, 98, F, 92 - q.shape[2] // 2)
for u, v in ((84, 100), (120, 84), (46, 82), (92, 24), (20, 76)): a.dome(u, F, v, 5 + u % 3, "snow_block", 2)

# the library: a blade of concrete out of a hill, and a tunnel down
a.dome(20, G, 54, 18, "snow_block", 11); a.dome(13, G, 54, 14, "packed_snow", 14); a.dome(12, G - 1, 54, 12, "stone", 12)
a.box(14, G, 51, 40 - 6, F + 9, 57, "old_concrete"); a.box(26, F, 53, 34, F + 3, 55, "air"); a.box(34, F + 4, 52, 34, F + 8, 56, "azure_lamp"); a.box(18, F + 9, 52, 33, F + 9, 56, "blue_ice"); a.box(35, F, 51, 40, F + 9, 57, "air"); a.box(35, G, 52, 40, G, 56, "metal_grate")
D = 22; y = G
a.box(8, G - D - 7, 14, 33, G - D + 2, 57, "dark_concrete")
for k in range(D + 1):               # down along x, turning into the vault
    x = 33 - k; a.box(x, G - k - 1, 51, x, G - k + 5 if k > 3 else G, 57, "old_concrete"); a.box(x, G - k, 52, x, G - k, 56, "metal_grate"); a.box(x, G - k + 1, 53, x, G - k + 4, 55, "air")
    if k % 6 == 3: a.box(x, G - k + 4, 54, x, G - k + 4, 54, "azure_lamp")
f = G - D
a.box(4, f - 1, 44, 10, f + 6, 57, "old_concrete"); a.box(5, f + 1, 45, 9, f + 4, 56, "air"); a.box(5, f, 45, 9, f, 56, "metal_grate"); a.box(7, f + 4, 50, 7, f + 4, 50, "azure_lamp"); a.box(9, f + 1, 53, 11, f + 4, 55, "air")
a.box(4, f - 2, 12, 36, f + 8, 45, "dark_concrete"); a.box(5, f + 1, 42, 9, f + 3, 46, "air"); a.box(5, f, 42, 9, f, 46, "metal_grate"); a.box(5, f, 13, 35, f, 41, "polished_slate"); a.box(5, f + 1, 13, 35, f + 6, 41, "air")
for i, u in enumerate(range(8, 34, 5)):   # the shelves
    for v in range(15, 38):
        if v % 8 == 7: continue
        for h in range(1, 6): a.box(u, f + h, v, u + 1, f + h, v, ("crate", "barrel", "spruce_planks", "container_blue", "container_green", "bookshelf")[int(r.integers(0, 6))] if r.random() < 0.9 else "metal_grate")
    for v in (18, 27, 36): a.box(u + 3, f + 6, v, u + 3, f + 6, v, "azure_lamp") if u < 32 else None
a.box(5, f + 1, 13, 35, f + 1, 13, "frost_glass"); a.swap("dark_concrete", "ice", 0.12, 5, 5)
p.chest(a, 20, f + 1, 40, "science", "vault"); p.chest(a, 80, b + 1, 64, "science", "chest"); p.chest(a, 102, F + 5, 33, "science", "crate"); p.chest(a, 70, b + 1, 64, "settlement", "crate")
