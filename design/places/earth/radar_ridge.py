"""Radar Ridge: three white balls on an alpine shoulder, two walls of wire that used to talk over the horizon, and under them, behind a door as thick
as a bus, the room where forty people watched a map for thirty years and nothing ever happened on it. Except once."""
from land import *

p = Place("earth_radar_ridge", "Radar Ridge", "earth", lat=46.5, lon=8.0, shift=(-40, 12), r=92, kind="industrial", loot="military", lights=12,
          text="Contact 1, bearing 000, altitude: up. Speed: none. Still there.")
W, D, H, S = 150, 140, 78, 36
a = p.piece("ridge", W, H, D, sit="fixed", y=134 - S, base="stone"); a.either = True
V, r = p.num, rng("radar"); CO, GS, WC, OC = "grey_concrete", "steel_beam", "white_concrete", "old_concrete"
hill = lambda X, Z: 10 * ease(1.35 - np.hypot((X - 66) / 46, (Z - 58) / 36)) + 5 * noise2(W, D, 22, "rr")
g = Land(p, a, S, "radar", hill, edge=8, rough=20, soft=20, corner=42); X, Z = g.X, g.Z
AS = "path_stones"
g.trail([(74, 136), (80, 120), (104, 108), (112, 86), (100, 68), (82, 62), (62, 66)], 2.3, AS, most=0.4); g.trail([(82, 62), (76, 46), (60, 40)], 1.6, AS); g.trail([(62, 66), (44, 60), (36, 52)], 1.6, AS); g.trail([(104, 108), (88, 106), (70, 104)], 1.8, AS)
g.trail([(110, 88, 1), (106, 85, 1), (98, 82, 1)], 2, AS, blend=3)
domes = [(56, 52, 11, 5), (84, 38, 8, 9), (34, 44, 7, 3)]; dy = [g.plot(x - R - 2, z - R - 2, 2 * R + 5, 2 * R + 5, 0, name="gravel") for x, z, R, h in domes]
wy = g.plot(20, 72, 46, 14, 1, name="gravel"); by = g.plot(44, 96, 28, 14, 2, (76, 106)); gy = g.plot(110, 40, 22, 20, 1, name=CO)
dx, dz = 92, 82; g.plot(84, 74, 18, 14, 0, y=S + 1)
g.done(grass="cold_grass", clear=44); steep = g.town & ~g.road & ~g.taken & (g.H - np.minimum.reduce([np.roll(g.H, s, k) for k in (0, 1) for s in (-1, 1)]) >= 2); g.top(steep | (noise2(W, D, 6, "rk") > 0.72) & g.town & ~g.taken & ~g.road, "granite"); g.top((g.H > S + 9) & g.town & ~g.taken & ~g.road & (noise2(W, D, 9, "sn") > 0.5), "snow_block")
def ball(x, z, R, h, y, k):
    a.cyl(x, y, z, R + 1, y, CO); a.cyl(x, y + 1, z, R - 1.5, y + h, CO if k else "red_concrete"); a.cyl(x, y + 1, z, R - 3, y + h, "air"); a.cyl(x, y + h, z, R + 0.6, y + h, "metal_grate"); a.cyl(x, y + h + 1, z, R + 0.6, y + h + 1, "yellow_concrete", inner=R - 0.2) if k != 1 else None
    cy = y + h + round(R * 0.6); s, X3, Y3, Z3 = a.near(x, cy, z, R + 1); d = np.sqrt((X3 - x) ** 2 + (Y3 - cy) ** 2 + (Z3 - z) ** 2); m = (d <= R) & (Y3 > y + h); t = np.degrees(np.arctan2(Z3 - z, X3 - x)); sh = m & (d > R - 1.3); a.v[s][m] = 1; a.v[s][sh] = V(WC); a.v[s][sh & ((np.abs((t + Y3 * 9) % 36) < 5) | (np.abs((t - Y3 * 9) % 36) < 5))] = V("light_grey_concrete")
    if k == 1: a.v[s][sh & (noise3(W, H, D, 5, "ripped")[s] > 0.6) & (Y3 > cy - 3)] = 1                      # the torn one
    reflector(a, (x + 0.5, y + h + 3 + R * 0.42, z), ((0.9, 0.5, 0.3), (-0.5, 0.8, 0.4), (0.2, 0.3, 1))[k], R * 0.55, skin="aluminium_block", back="orange_concrete"); a.cyl(x, y + h + 1, z, 1.3, y + h + 2 + R // 3, GS)
    a.spiral(x - (4 if R > 9 else 3), z, y, y + h, "metal_grate", 1, GS); f = z + 1; a.box(x - 1, y + 1, z + int(R - 4), x + 1, y + 3, z + R, "air"); a.box(x - 1, y, z + R - 3, x + 1, y, z + R + 2, "concrete_tiles"); a.box(x, y + h - 1, z, x, y + h - 1, z, "lamp")
for k, ((x, z, R, h), y) in enumerate(zip(domes, dy)): ball(x, z, R, h, y, k)
# two walls of wire, one bent by a storm
for k, x0 in enumerate((22, 46)):
    for i in range(18):
        z0 = 78 + round(2.4 * ((i - 8.5) / 9) ** 2); top = 19 if not (k and i > 11) else 19 - (i - 11) * 2
        for h in range(3, top): bend = round(max(0, h - 9) ** 1.5 / 16) if k else 0; a.box(x0 + i, wy + h, z0 + bend, x0 + i, wy + h, z0 + bend, "red_concrete" if i in (0, 17) or h in (3, 18) else GS if (i + h) % 3 == 0 else "metal_grate")
        if i % 5 == 1: a.line((x0 + i, wy, 84), (x0 + i, wy + min(top - 2, 15), z0 + 1), GS, 0.4); a.box(x0 + i, wy, z0, x0 + i, wy + 3, z0, GS)
    a.line((x0 + 8, wy, 73), (x0 + 8, wy + 9, 73), GS, 0.4); a.box(x0 + 7, wy + 9, 73, x0 + 9, wy + 10, 74, "white_concrete")
# barracks under a steep roof, boots still in a row
x, z, y = 44, 96, by; a.room(x, y, z, x + 27, y + 5, z + 13, "granite_bricks", "spruce_planks"); a.box(x + 1, y + 5, z + 1, x + 26, y + 5, z + 12, "air"); a.gable(x, y + 6, z, x + 27, z + 13, "spruce_planks", "spruce_planks", "x", 2, 1); a.box(x + 27, y + 1, z + 8, x + 27, y + 3, z + 10, "air"); [a.box(u, y + 2, e, u + 1, y + 3, e, "cottage_window_lit" if u % 3 else "cottage_window") for u in range(x + 3, x + 25, 5) for e in (z, z + 13)]
[(a.box(u, y + 1, z + 1, u, y + 1, z + 2, "green_wool"), a.box(u, y + 2, z + 1, u, y + 2, z + 1, "white_concrete")) for u in range(x + 2, x + 15, 3)]; a.box(x + 17, y + 1, z + 5, x + 21, y + 1, z + 7, "spruce_planks"); a.box(x + 1, y + 1, z + 10, x + 1, y + 1, z + 11, "furnace"); a.box(x + 24, y + 1, z + 1, x + 26, y + 2, z + 1, "crate"); [a.box(u, y + 5, z + 7, u, y + 5, z + 7, "lantern") for u in (x + 6, x + 19)]
x, z, y = 121, 50, gy; a.cyl(x, y + 0, z, 8, y, "yellow_concrete", inner=7); [a.box(x + e, y, z - 3, x + e, y, z + 3, WC) for e in (-2, 2)]; a.box(x - 2, y, z, x + 2, y, z, WC); [a.box(x + i * 9, y + 1, z + j * 8, x + i * 9, y + 1, z + j * 8, "amber_lamp") for i in (-1, 1) for j in (-1, 1)]; a.line((x + 9, y + 1, z - 8), (x + 9, y + 6, z - 8), GS, 0.3); a.box(x + 9, y + 6, z - 7, x + 9, y + 7, z - 4, "orange_wool")
g2 = [(110 - j, z) for j in range(12)]; [a.box(u, min(gy, max(g.y(u, z), gy - j)) , z - 1, u, max(g.y(u, z), gy - j) if g.town[u, z] else gy, z + 1, "path_stones") for j, (u, _) in enumerate(g2) if g.y(u, z) < gy - j] 
# the door in the mountain
y = S + 1; x, z = 84, 80; a.box(x - 4, y, z - 6, x + 1, y + 8, z + 6, CO); a.box(x - 30, y - 1, z - 3, x + 1, y + 5, z + 3, CO); a.box(x - 30, y + 1, z - 2, x + 2, y + 4, z + 2, "air"); [a.box(u, y + 5, z, u, y + 5, z, "lamp") for u in range(x - 28, x, 6)]; a.box(x - 30, y, z - 2, x + 2, y, z + 2, "concrete_tiles"); a.box(x + 1, y + 1, z + 3, x + 2, y + 4, z + 7, "steel_block"); [a.box(x + 2, y + 1 + h, z + 4 + h, x + 2, y + 1 + h, z + 4 + h, "yellow_concrete") for h in range(4)]; a.box(x + 1, y + 6, z - 3, x + 1, y + 6, z + 3, "hazard_stripe"); a.box(x + 3, y, z - 3, x + 12, y, z + 3, "concrete_tiles")
B = y - 14; sx, sz = x - 26, z; a.box(sx - 4, B - 1, sz - 4, sx + 4, y, sz + 4, CO); a.box(sx - 3, B + 1, sz - 3, sx + 3, y + 4, sz + 3, "air"); a.box(sx - 3, B, sz - 3, sx + 3, B, sz + 3, "concrete_tiles"); a.spiral(sx, sz, B, y, "metal_grate", 2, GS); a.box(sx + 3, y, sz - 2, sx + 4, y, sz + 2, "concrete_tiles"); [a.box(sx - 3, y, sz + s * 3, sx + 3, y, sz + s * 3, "metal_grate") for s in (-1, 1)]; a.box(sx + 3, y + 1, sz - 2, sx + 4, y + 4, sz + 2, "air"); [a.box(sx - 3, yy, sz - 3, sx - 3, yy, sz - 3, "lamp") for yy in (B + 4, B + 10)]
mx, mz = 38, 24; ww, dd = 36, 30                                      # the map room, two floors high
a.room(mx, B - 1, mz, mx + ww, B + 11, mz + dd, CO, "checker_tiles", CO); a.box(mx, B, mz, mx + ww, B, mz + dd, "checker_tiles"); a.walls(mx, B - 1, mz, mx + ww, B + 11, mz + dd, CO)
a.box(sx - 2, B, mz + dd - 1, sx + 2, B + 5, sz - 4, CO); a.box(sx - 1, B + 1, mz + dd - 1, sx + 1, B + 4, sz - 3, "air"); a.box(sx - 1, B, mz + dd - 1, sx + 1, B, sz - 3, "concrete_tiles")
WORLD = ("                                   ", "    ####   ###      ## #########   ", "  ########  ##   #### ############ ", "   #######       ################  ", "    ######      ### ############   ", "     ####       ####  ##########   ", "      ##        #######  ### ##    ", "       ####     #######   #   #    ", "        #####     #####     ## #   ", "        ####       ###       ####  ", "        ###        ##       #####  ", "        #                          ")
for j, row in enumerate(WORLD[1:]):
    for i, c in enumerate(row): a.box(mx + 1 + i, B + 11 - j, mz, mx + 1 + i, B + 11 - j, mz, "lime_concrete" if c == "#" else "black_concrete" if (i % 6 and j % 4) else "blue_concrete")
a.box(mx + 1, B + 11, mz, mx + ww - 1, B + 11, mz, "black_concrete"); a.box(mx + 21, B + 8, mz, mx + 21, B + 8, mz, "red_glass"); a.box(mx + 21, B + 8, mz + 1, mx + 21, B + 8, mz + 1, "red_glass"); [a.box(u, B + 11, v, u, B + 11, v, "azure_lamp") for u in range(mx + 5, mx + ww, 9) for v in (mz + 8, mz + 20)]
[a.box(u, B + 11, mz + 3, u, B + 11, mz + 3, "lamp") or a.box(u + 2, B, mz + 2, u + 2, B, mz + 2, "lamp") for u in range(mx + 2, mx + ww, 4)]
for k, v in enumerate((mz + 8, mz + 13, mz + 18)): a.box(mx + 5, B + 1, v - 1, mx + ww - 5, B + k, v + 3, "smooth_stone") if k else None; a.box(mx + 7, B + 1 + k, v, mx + ww - 7, B + 1 + k, v, "light_grey_concrete"); [a.box(u, B + 2 + k, v, u, B + 2 + k, v, "exchange_terminal") for u in range(mx + 8, mx + ww - 7, 4)]; [a.box(u, B + 1 + k, v + 2, u, B + 1 + k, v + 2, "red_wool") for u in range(mx + 8, mx + ww - 7, 4)]; a.box(mx + ww // 2 - 1, B + 1 + k, v, mx + ww // 2 + 1, B + 2 + k, v, "air")
a.box(mx + 2, B + 1, mz + dd - 7, mx + 8, B + 5, mz + dd - 1, WC); a.box(mx + 3, B + 1, mz + dd - 6, mx + 7, B + 4, mz + dd - 1, "air"); a.box(mx + 8, B + 1, mz + dd - 4, mx + 8, B + 3, mz + dd - 3, "air"); a.box(mx + 3, B + 3, mz + dd - 7, mx + 7, B + 4, mz + dd - 7, "light_blue_glass"); a.box(mx + 3, B + 1, mz + dd - 2, mx + 3, B + 1, mz + dd - 1, "green_wool"); a.box(mx + 5, B + 5, mz + dd - 4, mx + 5, B + 5, mz + dd - 4, "lamp")
def alp(x, y, z, k):
    if k % 3 == 0: a.pine(x, y, z, 7 + k % 5)
    elif k % 3 == 1: a.cyl(x, y, z, 1.3, y + k % 2, "granite")
    else: a.box(x, y, z, x, y, z, "berry_bush")
g.scatter(50, alp, gap=2, where=(g.H < S + 7)); [a.v.__setitem__((u, g.H[u, v] + 1, v), V(("daisy", "tall_grass", "bluebell", "dry_grass")[(u + v) % 4])) for u, v in zip(*np.nonzero(g.town & ~g.road & (r.random((W, D)) < 0.13))) if a.v[u, g.H[u, v] + 1, v] == 1 and a.v[u, g.H[u, v], v] == V("cold_grass")]
for u, v in ((84, 122), (108, 100), (104, 72), (72, 68)): a.lamp(u, g.y(u, v) + 1, v, 3, GS, "street_lantern") if a.v[u, g.y(u, v) + 1, v] < 2 and not g.road[u, v] else None

p.chest(a, mx + 6, B + 1, mz + dd - 5, "military", "vault"); p.chest(a, 56 + 4, dy[0] + 5 + 1, 52 + 4, "science", "chest"); p.chest(a, 44 + 25, by + 1, 96 + 3, "military", "chest"); p.chest(a, mx + ww - 2, B + 1, mz + 2, "military", "crate")
p.pad(58, 28, y=134, at=(0, 0))
