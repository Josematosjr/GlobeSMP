"""Laurel Hollow: one road, one creek and a covered bridge between two ridges in autumn. A coal train stopped on the trestle over the village;
the mill still turns when the pond is high. Behind the falls somebody kept a still, and did not mention it to the preacher."""
from land import *

p = Place("earth_laurel_hollow", "Laurel Hollow", "earth", lat=40.4, lon=-75.9, shift=(-10, 78), r=125, kind="settlement", loot="settlement", lights=14,
          text="Supper is at six. The bell will ring. If the bell does not ring, supper is still at six.")
W, D, H, S = 210, 190, 86, 16
a = p.piece("hollow", W, H, D, sit="fixed", y=102 - S, base="stone"); a.either = True
V, r = p.num, rng("laurel"); n1 = noise2(W, D, 34, "lh") * 9 + noise2(W, D, 13, "lh2") * 4
creek = lambda z: 92 + 9 * np.sin(z / 24.0) + 4 * np.sin(z / 9.0)
def hills(X, Z):
    e = np.abs(X - 101 - 6 * np.sin(Z / 30.0)); side = 23 * ease((e - 30) / 52) + n1 * ease((e - 22) / 25)
    return np.maximum(side, 24 * ease((Z - 146) / 17) + n1 * ease((Z - 146) / 20))
g = Land(p, a, S, "laurel", hills, edge=10, rough=30, soft=20); X, Z = g.X, g.Z
wet = (np.abs(X - creek(Z)) < 3.4) & (Z < 146) | (np.hypot((X - 86) / 1.5, Z - 44) < 11) | (np.hypot((X - 95) / 1.5, Z - 142) < 8)
road = g.trail([(118, 8), (116, 40), (114, 70), (112, 92), (116, 118), (122, 138), (140, 146)], 2.4, "gravel")
br = [(114, 84), (104, 84), (84, 84), (74, 84), (62, 92), (56, 110), (44, 122), (34, 140)]; g.trail(br, 2, "path_stones"); g.trail([(114, 104), (136, 108), (150, 98), (164, 92), (176, 78)], 1.8, "path_stones"); g.trail([(74, 84), (60, 72), (56, 54), (42, 44), (32, 30)], 1.8, "path_stones")
g.pond(wet, -1, 3, "gravel"); g.road &= ~wet
spots = [("store", 119, 58, 15, 14, "w"), ("church", 121, 24, 13, 24, "w"), ("mill", 100, 36, 14, 14, "e"), ("cabin", 120, 84, 13, 10, "w"), ("cabin", 126, 112, 12, 11, "n"), ("cabin", 142, 84, 11, 13, "s"), ("cabin", 62, 96, 12, 10, "w"), ("cabin", 44, 100, 11, 10, "e"), ("cabin", 40, 56, 13, 10, "n"), ("cabin", 62, 56, 12, 10, "w"), ("cabin", 152, 104, 12, 11, "n"), ("cabin", 166, 62, 13, 11, "s"), ("school", 60, 26, 17, 11, "s"), ("cabin", 124, 124, 11, 11, "w"), ("barn", 24, 100, 16, 21, "s"), ("cabin", 30, 144, 12, 10, "n")]
DOOR = {"n": (0, -3), "s": (0, 3), "w": (-3, 0), "e": (3, 0)}
at = []
for n, x, z, w, d, f in spots:
    W1, D1 = (w, d) if f in "ns" else (d, w); W1, D1 = w, d; dx, dz = DOOR[f]; q = (min(W - 2, max(1, x + w // 2 + (dx and (dx // 3) * (w // 2 + 3)))), min(D - 2, max(1, z + d // 2 + (dz and (dz // 3) * (d // 2 + 3))))); at.append((n, x, z, w, d, f, g.plot(x, z, w, d, 3, q, wall="mossy_cobblestone")))
gy = g.plot(138, 24, 18, 20, 1, wall="mossy_stone"); py = g.plot(134, 58, 22, 16, 0, (133, 66)); fy = g.plot(20, 72, 26, 22, 0, (45, 84))
g.done()
g.top(wet & (noise2(W, D, 6, "bed") > 0.6), "mossy_stone")

def cabin(x, z, w, d, f, y, k):
    """Logs or boards, a stone chimney on the outside, a porch with a chair. No two of the same wood, roof and height."""
    if f in "we": w, d = d, w
    b, T = front(a, x, z, w, d, f); y -= 0; h = 4 if k % 3 else 5; wood = ("spruce_log", "oak_planks", "redwood_planks", "driftwood", "maple_planks", "dark_beam", "plaster_white")[k % 7]; roof = ("roof_tile_brown", "roof_slate", "thatch", "container_red", "mossy_cobblestone")[k % 5]
    b(0, y, 0, w - 1, y, d - 1, "mossy_cobblestone"); b(0, y + 1, 0, w - 1, y + h, d - 1, wood); b(1, y + 1, 1, w - 2, y + h, d - 2, "air"); b(1, y, 1, w - 2, y, d - 2, "spruce_planks")
    [b(u, y + 1, v, u, y + h, v, "spruce_log") for u in (0, w - 1) for v in (0, d - 1)]; m = w // 2; b(m, y + 1, 0, m, y + 2, 0, "air"); [b(u, y + 2, 0, u + 1, y + 3, 0, "cottage_window_lit" if (k + u) % 2 else "cottage_window") for u in (2, w - 4) if abs(u + 0.5 - m) > 1.6]; b(3, y + 2, d - 1, 4, y + 3, d - 1, "cottage_window"); [b(e, y + 2, d // 2, e, y + 3, d // 2, "cottage_window") for e in (0, w - 1)]
    for v in range(-1, d + 1): up_ = min(v + 1, d - v); b(-1, y + h + up_ - 0, v, w, y + h + up_, v, roof); (b(0, y + h + 1, v, 0, y + h + up_ - 1, v, wood), b(w - 1, y + h + 1, v, w - 1, y + h + up_ - 1, v, wood)) if up_ > 1 else None
    b(0, y, -3, w - 1, y, -1, "driftwood"); b(-1, y + h, -4, w, y + h, -2, roof); [b(u, y + 1, -3, u, y + h - 1, -3, "spruce_log") for u in (0, w - 1)]; [b(u, y + 1, -3, u, y + 1, -3, "dark_beam") for u in range(1, w - 1) if abs(u - m) > 1]; b(m - 1, y, -4, m + 1, y, -4, "driftwood"); b(1, y + 1, -1, 1, y + 1, -1, ("barrel", "crate", "redwood_planks")[k % 3]); b(w - 2, y + 1, -1, w - 2, y + 1, -1, "spruce_planks"); b(m + 1, y + h - 1, -2, m + 1, y + h - 1, -2, "lantern")
    s = w if k % 2 else -1; b(s, y, d // 2 - 1, s, y + h + d // 2 + 3, d // 2 + 1, "cobblestone"); i = w - 2 if k % 2 else 1; b(i, y + 1, d // 2, i, y + 1, d // 2, "furnace"); j = 1 if k % 2 else w - 2; b(j, y + 1, d - 3, j, y + 1, d - 2, ("red_wool", "blue_wool", "green_wool", "yellow_wool")[k % 4]); b(j, y + 1, 2, j, y + 1, 2, "bookshelf"); b(m, y + 1, d - 3, m, y + 1, d - 3, "crafting_table"); b(m, y + h, d // 2, m, y + h, d // 2, "lamp") if k % 2 else None
    return b, T, y, h, w, d

for k, (n, x, z, w, d, f, y) in enumerate(at):
    if n == "cabin": cabin(x, z, w, d, f, y, k)
    elif n == "church":                                              # white boards, one bell
        a.room(x, y, z, x + w - 1, y + 9, z + d - 1, "plaster_white", "spruce_planks"); a.box(x + 1, y + 9, z + 1, x + w - 2, y + 9, z + d - 2, "air"); a.gable(x, y + 10, z, x + w - 1, z + d - 1, "roof_slate", "plaster_white", "z", 1, 1); [a.box(e, y + 3, v, e, y + 7, v + 1, ("yellow_glass", "red_glass", "blue_glass", "green_glass")[(v // 5) % 4]) for e in (x, x + w - 1) for v in range(z + 5, z + d - 3, 5)]
        t = z + d // 2 - 3; a.box(x - 6, y - 2, t, x, y + 22, t + 6, "plaster_white"); a.box(x - 5, y + 1, t + 1, x, y + 21, t + 5, "air"); a.box(x - 5, y, t + 1, x, y, t + 5, "spruce_planks"); a.box(x - 6, y + 1, t + 2, x - 6, y + 4, t + 4, "air"); a.walls(x - 7, y + 15, t - 1, x + 1, y + 15, t + 7, "plaster_white"); [a.box(x - 6 + u, y + 17, t + v, x - 6 + u, y + 20, t + v, "air") for u, v in [(e, q) for e in (0, 6) for q in (2, 3, 4)] + [(q, e) for e in (0, 6) for q in (2, 3, 4)]]
        a.cone(x - 3, y + 23, t + 3, 4, y + 37, "roof_slate", 0.3, True); a.box(x - 3, y + 38, t + 3, x - 3, y + 41, t + 3, "gold_block"); a.box(x - 3, y + 39, t + 2, x - 3, y + 39, t + 4, "gold_block"); a.spiral(x - 3, t + 3, y, y + 16, "spruce_planks", 1, "dark_beam", floors=(y + 16,)); a.box(x - 4, y + 20, t + 3, x - 2, y + 20, t + 3, "dark_beam"); a.box(x - 5, y + 18, t + 1, x - 5, y + 19, t + 1, "gold_block"); a.box(x, y + 1, t + 2, x, y + 4, t + 4, "air"); a.box(x - 8, y, t + 1, x - 7, y, t + 5, "path_stones")
        [(a.box(x + 2 + 0, y + 1, v, x + 4, y + 1, v, "spruce_planks"), a.box(x + 8, y + 1, v, x + 10, y + 1, v, "spruce_planks")) for v in range(z + 3, z + d - 5, 3) if abs(v - z - d // 2) > 2]; a.box(x + 5, y + 1, z + d - 3, x + 7, y + 1, z + d - 3, "polished_marble"); a.box(x + 6, y + 8, z + 8, x + 6, y + 8, z + 8, "lantern"); a.box(x + 6, y + 8, z + 17, x + 6, y + 8, z + 17, "lantern")
        belfry = (x - 1, y + 17, t + 1)
    elif n == "store":                                              # a front taller than the shop, one pump, everything on credit
        a.room(x, y, z, x + w - 1, y + 7, z + d - 1, "container_green", "oak_planks", "roof_slate"); a.box(x, y + 8, z, x, y + 11, z + d - 1, "container_green"); a.box(x - 1, y + 9, z + 2, x - 1, y + 10, z + d - 3, "plaster_cream"); a.box(x, y + 1, z + 6, x, y + 3, z + 7, "air"); [a.box(x, y + 2, v, x, y + 3, v + 2, "glass") for v in (z + 2, z + 9)]; a.box(x - 4, y, z, x - 1, y, z + d - 1, "driftwood"); a.box(x - 4, y + 5, z, x - 1, y + 5, z + d - 1, "container_red"); [a.box(x - 4, y + 1, v, x - 4, y + 4, v, "spruce_log") for v in (z, z + 5, z + 8, z + d - 1)]
        a.box(x + 9, y + 1, z + 2, x + 9, y + 1, z + 9, "dark_beam"); a.box(x + 13, y + 1, z + 1, x + 13, y + 4, z + 12, "bookshelf"); [a.box(x + 13, y + 1 + (v + q) % 4, z + v, x + 13, y + 1 + (v + q) % 4, z + v, ("crate", "barrel", "yellow_wool", "red_wool")[(v + q) % 4]) for v in range(1, 13, 2) for q in (0, 2)]; a.box(x + 3, y + 1, z + 11, x + 6, y + 2, z + 12, "crate"); a.box(x + 5, y + 6, z + 6, x + 5, y + 7, z + 6, "lamp"); a.box(x - 3, y + 1, z + 2, x - 3, y + 1, z + 2, "barrel"); a.box(x - 3, y + 1, z + 3, x - 3, y + 1, z + 3, "crate"); a.box(x - 3, y + 1, z - 3, x - 3, y + 3, z - 3, "container_red"); a.box(x - 3, y + 4, z - 3, x - 3, y + 4, z - 3, "lamp"); store = (x + 11, y + 1, z + 3)
    elif n == "mill":                                               # stone, three floors, a wheel in the pond
        a.room(x, y, z, x + w - 1, y + 14, z + d - 1, "cobblestone", "spruce_planks"); a.walls(x, y + 9, z, x + w - 1, y + 14, z + d - 1, "redwood_planks"); [a.box(x + 1, y + q, z + 1, x + w - 2, y + q, z + d - 2, "spruce_planks") for q in (5, 10)]; a.gable(x, y + 15, z, x + w - 1, z + d - 1, "roof_tile_brown", "redwood_planks", "z", 1, 1); a.windows(x, y + 1, z, x + w - 1, y + 14, z + d - 1, "cottage_window", 1, 2, 3, 3, "cottage_window_lit", 0.3, 7); a.box(x + w - 1, y + 1, z + 6, x + w - 1, y + 3, z + 7, "air"); a.spiral(x + 3, z + 3, y, y + 10, "spruce_planks", 1, "dark_beam", floors=(y + 5, y + 10))
        wx, wy, wz = x - 2, y + 3, z + 7
        for q in range(60): t = q * np.pi / 30; a.box(wx - 1, round(wy + 7 * np.sin(t)), round(wz + 7 * np.cos(t)), wx, round(wy + 7 * np.sin(t)), round(wz + 7 * np.cos(t)), "dark_beam" if q % 5 else "spruce_planks")
        [a.line((wx, wy, wz), (wx, round(wy + 7 * np.sin(q * np.pi / 4)), round(wz + 7 * np.cos(q * np.pi / 4))), "spruce_planks", 0.4) for q in range(8)]; a.box(wx - 1, wy, wz, x + 5, wy, wz, "spruce_log"); a.cyl(x + 8, y + 1, z + 8, 2.4, y + 1, "polished_granite"); a.cyl(x + 8, y + 2, z + 8, 1.4, y + 2, "granite"); a.box(x + 8, y + 3, z + 8, x + 8, y + 4, z + 8, "dark_beam"); [a.box(x + 9 + q % 3, y + 6, z + 2 + q, x + 9 + q % 3, y + 6 + q % 2, z + 2 + q, "wool") for q in range(8)]; a.box(x + 4, y + 9, z + 8, x + 4, y + 9, z + 8, "lantern"); a.box(x + 7, y + 4, z + 4, x + 7, y + 4, z + 4, "lantern"); mill = (x + 10, y + 11, z + 11)
    elif n == "school":
        a.room(x, y, z, x + w - 1, y + 6, z + d - 1, "container_red", "oak_planks"); a.gable(x, y + 7, z, x + w - 1, z + d - 1, "roof_slate", "container_red", "x", 1, 1); a.windows(x + 2, y + 2, z, x + w - 3, y + 4, z + d - 1, "cottage_window", 1, 3, 3, 4); a.box(x + 8, y + 1, z + d - 1, x + 9, y + 3, z + d - 1, "air"); a.box(x + 7, y + 10, z + 4, x + 9, y + 14, z + 6, "plaster_white"); a.box(x + 7, y + 12, z + 4, x + 9, y + 13, z + 6, "air"); a.box(x + 8, y + 13, z + 5, x + 8, y + 13, z + 5, "gold_block"); a.hip(x + 7, y + 15, z + 4, x + 9, z + 6, "roof_slate", 1); a.box(x + 1, y + 2, z + 3, x + 1, y + 4, z + 7, "slate"); a.box(x + 1, y + 3, z + 4, x + 1, y + 3, z + 4, "plaster_white"); [a.box(x + u, y + 1, z + v, x + u + 1, y + 1, z + v, "oak_planks") for u in (5, 8, 11) for v in (2, 5, 8)]; a.box(x + 14, y + 5, z + 5, x + 14, y + 5, z + 5, "lamp")
    elif n == "barn":
        a.room(x, y, z, x + w - 1, y + 7, z + d - 1, "container_red", "coarse_dirt"); a.gable(x, y + 8, z, x + w - 1, z + d - 1, "roof_slate", "container_red", "z", 1, 1); a.box(x + 5, y + 1, z + d - 1, x + 10, y + 6, z + d - 1, "air"); [a.box(x + u, y + 1, z + d - 1, x + u, y + 7, z + d - 1, "plaster_white") for u in (4, 11)]; a.box(x + 4, y + 7, z + d - 1, x + 11, y + 7, z + d - 1, "plaster_white"); a.box(x + 6, y + 10, z + d - 1, x + 9, y + 12, z + d - 1, "plaster_white"); a.box(x + 7, y + 10, z + d - 1, x + 8, y + 11, z + d - 1, "air"); [a.box(x + 1 + q % 4, y + 1, z + 1 + q // 4 * 2, x + 1 + q % 4, y + 1 + (q * 7) % 3, z + 2 + q // 4 * 2, "hay_bale") for q in range(14)]; a.box(x + 11, y + 1, z + 3, x + 13, y + 2, z + 8, "container_green"); a.box(x + 11, y + 3, z + 6, x + 13, y + 4, z + 8, "container_green"); a.box(x + 8, y + 7, z + 10, x + 8, y + 7, z + 10, "lantern"); barn = (x + 13, y + 1, z + 15)

# the covered bridge
y = g.y(108, 84); y = max(y, S + 1)
for x in range(80, 106): a.box(x, y, 81, x, y, 87, "spruce_planks"); a.box(x, y + 1, 81, x, y + 6, 81, "container_red"); a.box(x, y + 1, 87, x, y + 6, 87, "container_red"); a.box(x, y + 1, 82, x, y + 8, 86, "air"); [a.box(x, y + 7 + q, 80 + q, x, y + 7 + q, 80 + q, "roof_slate") or a.box(x, y + 7 + q, 88 - q, x, y + 7 + q, 88 - q, "roof_slate") for q in range(5)]; (a.box(x, y + 3, 81, x + 1, y + 4, 81, "air"), a.box(x, y + 3, 87, x + 1, y + 4, 87, "air")) if x % 6 == 3 else None; a.box(x, y + 7, 84, x, y + 7, 84, "lantern") if x % 8 == 5 else None
for x in (80, 105): a.box(x, y + 7, 82, x, y + 10, 86, "container_red"); a.box(x, y + 8, 83, x, y + 8, 85, "plaster_white")
[a.box(x, 1, 80, x + 2, y - 1, 88, "mossy_cobblestone") for x in (79, 104)]
for s, x0 in ((-1, 79), (1, 106)):
    for j in range(8): x = x0 + s * j; yy = y - j; (a.box(x, g.y(x, 84), 81, x, yy, 87, "gravel"), a.box(x, yy + 1, 81, x, yy + 5, 87, "air")) if yy >= g.y(x, 84) else None

# the trestle and the coal train that never got to the bottom
ty = S + 21; tz = 128
for x in range(12, W - 12):
    if not g.town[x, tz]: continue
    gr = g.y(x, tz)
    if gr < ty + 1:
        a.box(x, ty, tz - 2, x, ty, tz + 2, "dark_beam"); [a.box(x, ty + 1, tz + e, x, ty + 1, tz + e, "old_steel") for e in (-1, 1)]; [a.box(x, ty + 1, tz + e, x, ty + 1, tz + e, "spruce_log") for e in (-3, 3) if x % 4 == 0]
        if x % 9 == 0 and not wet[x, tz] :
            for q in range(ty - gr): e = 2 + q // 5; [a.box(x, ty - 1 - q, tz + s * e, x, ty - 1 - q, tz + s * e, "spruce_log") for s in (-1, 1)]; a.box(x, ty - 1 - q, tz - e, x, ty - 1 - q, tz + e, "dark_beam") if q % 6 == 5 else None
    else: a.box(x, ty, tz - 3, x, ty + 6, tz + 3, "mossy_stone"); a.box(x, ty + 1, tz - 2, x, ty + 5, tz + 2, "air"); a.box(x, ty, tz - 2, x, ty, tz + 2, "gravel"); [a.box(x, ty + 1, tz + e, x, ty + 1, tz + e, "old_steel") for e in (-1, 1) if x % 7]; a.box(x, ty + 6, tz, x, ty + 6, tz, "lamp") if x % 12 == 0 else None
def wagon(x, load, k): a.box(x, ty + 2, tz - 1, x + 9, ty + 2, tz + 1, "black_iron"); a.box(x, ty + 3, tz - 2, x + 9, ty + 5, tz + 2, ("roof_tile_brown", "old_steel", "container_red")[k % 3]); a.box(x + 1, ty + 5, tz - 1, x + 8, ty + 5, tz + 1, load); [a.box(x + u, ty + 1, tz + e, x + u + 1, ty + 1, tz + e, "black_iron") for u in (1, 7) for e in (-1, 1)]
for k in range(5): wagon(104 + k * 11, "coal_ore" if k != 3 else "forest_floor", k)
x = 84; a.box(x + 2, ty + 2, tz - 2, x + 18, ty + 3, tz + 2, "black_iron"); a.box(x + 2, ty + 4, tz - 1, x + 12, ty + 6, tz + 1, "black_iron"); a.box(x + 2, ty + 5, tz - 2, x + 12, ty + 5, tz + 2, "black_iron"); a.box(x + 13, ty + 4, tz - 2, x + 18, ty + 8, tz + 2, "container_red"); a.box(x + 14, ty + 4, tz - 1, x + 18, ty + 7, tz + 1, "air"); a.box(x + 12, ty + 9, tz - 3, x + 19, ty + 9, tz + 3, "black_iron"); a.box(x + 4, ty + 7, tz, x + 4, ty + 10, tz, "black_iron"); a.box(x + 3, ty + 11, tz - 1, x + 5, ty + 11, tz + 1, "black_iron"); a.box(x + 8, ty + 7, tz, x + 9, ty + 8, tz, "gold_block"); a.box(x + 1, ty + 5, tz, x + 1, ty + 5, tz, "lamp"); a.box(x, ty + 2, tz - 2, x + 1, ty + 2, tz + 2, "container_red"); [a.box(x + 14 + u, ty + 6, tz + e, x + 15 + u, ty + 7, tz + e, "glass") for u in (0, 3) for e in (-2, 2)]; [a.box(x + u, ty + 1, tz + e, x + u + 1, ty + 1, tz + e, "polished_slate") for u in (3, 7, 11, 16) for e in (-1, 1)]

# the falls, and what is behind them
fx = 95; top = max(S + 12, max(g.y(fx, z) for z in range(150, 172)))
a.box(fx - 7, S - 1, 150, fx + 7, top, 153, "mossy_stone"); a.box(fx - 5, S, 154, fx + 5, S + 6, 166, "stone"); a.box(fx - 4, S, 151, fx + 4, S, 165, "gravel"); a.box(fx - 4, S + 1, 154, fx + 4, S + 5, 165, "air"); a.box(fx + 3, S + 1, 148, fx + 5, S + 4, 154, "air"); a.box(fx + 3, S, 143, fx + 6, S, 154, "mossy_cobblestone"); a.box(fx - 2, S - 2, 149, fx + 1, top, 149, "water"); a.box(fx - 2, top, 149, fx + 1, top, 160, "water"); a.box(fx - 3, top - 1, 149, fx + 2, top - 1, 160, "mossy_stone"); a.box(fx - 2, S - 1, 147, fx + 1, S - 1, 149, "water"); a.box(fx - 2, S - 1, 149, fx + 1, S - 1, 149, "water")
a.cyl(fx - 2, S + 1, 160, 1.6, S + 3, "copper_block"); a.box(fx - 2, S + 4, 160, fx - 2, S + 4, 160, "copper_block"); a.box(fx - 2, S + 4, 161, fx - 2, S + 4, 163, "copper_block"); a.box(fx - 2, S + 1, 163, fx - 2, S + 3, 163, "copper_block"); [a.box(fx + 3 + q % 2, S + 1, 157 + q, fx + 3 + q % 2, S + 1 + q % 2, 157 + q, "barrel") for q in range(7)]; a.box(fx, S + 5, 158, fx, S + 5, 158, "lantern")
# graves, pumpkins, washing, the mountain's own weather
[a.box(140 + i * 3, gy + 1, 27 + j * 4, 140 + i * 3, gy + 1 + (i * j) % 2, 27 + j * 4, ("mossy_stone", "polished_slate", "worn_limestone")[(i + 2 * j) % 3]) for i in range(6) for j in range(4) if (i * 5 + j * 3) % 7]
for x in range(135, 155): [a.box(x, py + 1, z, x, py + 1, z, "orange_wool" if (x * 3 + z) % 5 == 0 else "air") for z in range(60, 73, 2)]; [a.box(x, py, z, x, py, z, "coarse_dirt") for z in range(60, 73, 2)]
a.box(145, py + 1, 65, 145, py + 3, 65, "dark_beam"); a.box(144, py + 3, 65, 146, py + 3, 65, "hay_bale"); a.box(145, py + 4, 65, 145, py + 4, 65, "orange_wool"); a.box(145, py + 5, 65, 145, py + 5, 65, "roof_tile_brown")
for x in range(21, 45): [a.box(x, fy, z, x, fy, z, "coarse_dirt") or a.box(x, fy + 1, z, x, fy + 1, z, "wild_wheat") for z in range(73, 93) if z % 3 and (x, z) != (30, 80) and g.town[x, z]]
for x0, z0, y0 in ((136, 88, g.y(136, 88)), (58, 100, g.y(58, 100)), (160, 58, g.y(160, 58))): a.box(x0, y0 + 1, z0, x0, y0 + 3, z0, "spruce_log"); a.box(x0, y0 + 1, z0 + 6, x0, y0 + 3, z0 + 6, "spruce_log"); [a.box(x0, y0 + 2, z0 + q, x0, y0 + 3, z0 + q, ("red_wool", "wool", "blue_wool", "yellow_wool", "wool")[(q + x0) % 5]) for q in range(1, 6)]
def leafy(x, y, z, k):
    c = ("maple_leaves", "maple_leaves", "goldleaf_leaves", "maple_leaves", "oak_leaves")[k % 5]
    a.pine(x, y, z, 11 + k % 7) if k % 6 == 0 else a.tree(x, y, z, 0.8 + (k * 7 % 10) / 14, "maple_log", c, k)
g.scatter(105, leafy, gap=3); g.scatter(30, lambda x, y, z, k: a.box(x, y, z, x, y, z, "berry_bush"), gap=1, seed=1); g.plants(0.16, ("fallen_leaves", "fallen_leaves", "fern", "fallen_leaves", "brown_mushroom", "tall_grass"))
for x, z in ((121, 50), (108, 74), (121, 78), (110, 108), (68, 88), (126, 100), (121, 16)): a.lamp(x, g.y(x, z) + 1, z, 4, "spruce_log")
a.vines(0.003, 2, 6)

p.chest(a, fx + 3, S + 1, 165, "settlement", "vault"); p.chest(a, *store, "settlement", "chest"); p.chest(a, *mill, "farm", "chest"); p.chest(a, *barn, "farm", "crate"); p.chest(a, 102, ty + 4, tz, "industrial", "chest")
p.pad(70, 26, y=102, at=(5, 0)); p.pad(60, 26, y=102, at=(-5, 20)); p.pad(55, 26, y=102, at=(5, -30)); p.pad(26, 14, y=102, at=(18, -72)); p.pad(26, 14, y=102, at=(-22, -72))
a.homely("spruce", kitchen=True)
