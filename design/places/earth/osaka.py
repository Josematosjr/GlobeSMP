"""Osaka: a white castle with green roofs on walls no cart could carry, and south of it a canal where every house shouts:
a crab as wide as the shop, an octopus, a runner who has been winning the same race for a century. Two towers share one garden in the sky."""
from town import *
from city import Building, Ground, front, street_things

p = Place("earth_osaka", "Osaka", "earth", lat=34.69, lon=135.5, shift=(30, 8), r=205, kind="city", loot="city", lights=60,
          text="Eat until you drop. The signs still agree on that.")
W, D, H, S = 330, 288, 140, 16
a = p.piece("city", W, H, D, sit="fixed", y=101 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "osaka", edge=13, rough=32)
X, Z, r = g.X, g.Z, rng("osaka")
XS, ZS = [132, 176, 220, 264, 304], [30, 72, 116, 156, 206, 250]
CZ = lambda x: 180 + 2 * np.sin(x / 40.0)
castle = (X < 126) & (Z < 148); canal = (np.abs(Z - CZ(X)) < 6) & (X > 128) & (X < 306); quay = (np.abs(Z - CZ(X)) < 11) & (X > 122) & (X < 312); shrine = (X < 122) & (Z > 168) & (Z < 258); steel = (X > 238) & (X < 262) & (Z > 212) & (Z < 244)
road = np.zeros((W, D), bool)
for c in XS: road |= np.abs(X - c) < 3.4
for c in ZS: road |= np.abs(Z - c) < 3.2
road &= ~castle & ~quay & ~shrine; ar = (np.abs(X - 220) < 5) & (Z > 192) & (Z < 262); road &= ~ar
g.streets(road, "asphalt", 2, "pavement"); g.taken |= castle | quay | shrine | ar | steel; g.lay(ar, "polished_marble"); g.lay(ar & (((X + Z) % 6) < 3), "polished_limestone"); g.lay(steel, "path_stones")
g.lay(road & (((np.abs(X[:, :, None] - np.array(XS)) < 0.6).any(axis=2) & (Z % 6 < 3)) | ((np.abs(Z[:, :, None] - np.array(ZS)) < 0.6).any(axis=2) & (X % 6 < 3))), "asphalt_line")

# ---- the castle: moat, leaning walls, five roofs
cx, cz = 72, 86
sq = lambda R: np.maximum(np.abs(X - cx), np.abs(Z - cz) * 1.06) < R
moat = sq(48) & ~sq(35) & g.town
g.lay(castle, "grass_block"); wall = sq(35)
for y in range(S - 6, S + 1): a.v[:, y][moat] = V("mud" if y == S - 6 else "water" if y < S - 1 else "air")
edge = moat & ~(np.roll(moat, 1, 0) & np.roll(moat, -1, 0) & np.roll(moat, 1, 1) & np.roll(moat, -1, 1))
for y in range(S - 5, S - 1): a.v[:, y][edge] = V("cobblestone")
for k in range(16):                                                # the big stones lean back as they rise
    y = S - 5 + k; a.v[:, y][sq(35 - 0.45 * k + 0.012 * k * k)] = V("granite_bricks" if (k * 7) % 5 else "cobblestone")
T0 = S + 10; a.v[:, T0][sq(29)] = V("gravel"); a.v[:, T0][sq(28) & (noise2(W, D, 8, "yd") > 0.55)] = V("grass_block")
for y in range(T0 + 1, T0 + 80): a.v[:, y][sq(48)] = 1
par = sq(29.5) & ~sq(28.4); [a.v.__setitem__((slice(None), T0 + y), np.where(par, V("plaster_white"), a.v[:, T0 + y])) for y in (1, 2)]; a.v[:, T0 + 3][sq(30.3) & ~sq(27.6)] = V("roof_slate"); a.v[:, T0 + 2][par & (((X + Z) % 5) < 1)] = 1
a.box(cx - 4, S - 6, cz + 27, cx + 4, S, cz + 47, "stone"); a.box(cx - 4, S, cz + 27, cx + 4, S, cz + 47, "path_stones"); a.box(cx - 4, S + 1, cz + 27, cx + 4, S + 20, cz + 47, "air")        # the causeway and a stair through the wall
for j in range(11): z = cz + 36 - j; a.box(cx - 3, S - 4, z, cx + 3, S + j, z, "granite_bricks"); a.box(cx - 3, S + j + 1, z, cx + 3, S + j + 7, z, "air")
a.box(cx - 3, T0 + 1, cz + 24, cx + 3, T0 + 6, cz + 30, "air"); a.box(cx - 3, T0, cz + 22, cx + 3, T0, cz + 26, "path_stones")
for s in (-1, 1): a.box(cx + s * 6, S + 1, cz + 38, cx + s * 4, S + 8, cz + 42, "plaster_white"); a.box(cx + s * 6, S + 1, cz + 38, cx + s * 4, S + 3, cz + 42, "granite_bricks")
a.box(cx - 6, S + 7, cz + 38, cx + 6, S + 11, cz + 42, "plaster_white"); a.windows(cx - 6, S + 8, cz + 38, cx + 6, S + 10, cz + 42, "dark_beam", 1, 2, 2, 9); a.hip(cx - 6, S + 12, cz + 38, cx + 6, cz + 42, "roof_slate", 2, 1); a.box(cx - 3, S + 1, cz + 38, cx + 3, S + 5, cz + 42, "air"); a.box(cx - 3, S + 6, cz + 38, cx + 3, S + 6, cz + 42, "dark_beam")
kz = cz - 4; y = T0 + 1; a.box(cx - 19, T0 - 2, kz - 16, cx + 19, T0 + 3, kz + 16, "cobblestone"); y = T0 + 4; GC = "green_copper"; levels = []
for f, (u, v, h) in enumerate(((17, 14, 9), (14, 11, 8), (11, 9, 8), (8, 7, 7), (6, 5, 6))):
    a.room(cx - u, y - 1, kz - v, cx + u, y + h - 1, kz + v, "plaster_white" if f < 4 else "black_iron", "spruce_planks"); a.box(cx - u, y, kz - v, cx + u, y, kz - v, "dark_beam"); a.box(cx - u, y, kz + v, cx + u, y, kz + v, "dark_beam"); a.windows(cx - u, y + 2, kz - v, cx + u, y + 3, kz + v, "cottage_window" if f < 4 else "cottage_window_lit", 1, 2, 2, 9, "cottage_window_lit", 0.3, f); a.box(cx - u + 1, y, kz - v + 1, cx + u - 1, y + h - 2, kz + v - 1, "air"); levels.append((y, u, v))
    for j in range(3): a.walls(cx - u - 2 + j, y + h - 2 + j, kz - v - 2 + j, cx + u + 2 - j, y + h - 2 + j, kz + v + 2 - j, GC)
    for e in (-1, 1):                                              # little gables on every roof, gold at the tips
        zz = kz + e * (v + 2); [a.box(cx - 4 + j, y + h + j, zz, cx + 4 - j, y + h + j, zz, "plaster_white" if j else GC) for j in range(5)] if f < 3 else None; [a.box(cx + s * (5 - j), y + h + j, zz - e, cx + s * (5 - j), y + h + j, zz + e, GC) for j in range(6) for s in (-1, 1)] if f < 3 else None; a.box(cx, y + h + 3, zz, cx, y + h + 3, zz, "gold_block") if f < 3 else None
        [a.box(cx + e * (u + 2), y + h - 1, kz + q * (v + 2), cx + e * (u + 2), y + h - 1, kz + q * (v + 2), "gold_block") for q in (-1, 1)]
    y += h
a.box(cx - 6, y - 1, kz - 5, cx + 6, y - 1, kz + 5, "spruce_planks"); a.gable(cx - 6, y, kz - 5, cx + 6, kz + 5, GC, "plaster_white", "x", 2, 1); [a.box(cx + s * 8, y + 5, kz, cx + s * 8, y + 8, kz, "gold_block") for s in (-1, 1)]; [a.box(cx + s * 7, y + 6, kz, cx + s * 7, y + 6, kz, "gold_block") for s in (-1, 1)]
a.box(cx - 2, T0 + 1, kz + 14, cx + 2, T0 + 7, kz + 16, "air"); a.box(cx - 2, T0 + 4, kz + 14, cx + 2, T0 + 7, kz + 14, "air"); [a.box(cx - 2, T0, kz + 21 - j, cx + 2, T0 + j, kz + 21 - j, "granite_bricks") for j in range(1, 4)]; [a.box(cx - 2, T0 + j + 1, kz + 21 - j, cx + 2, T0 + 8, kz + 21 - j, "air") for j in range(1, 4)]; a.box(cx - 2, T0 + 1, kz + 15, cx + 2, T0 + 3, kz + 17, "granite_bricks"); a.box(cx - 2, T0 + 4, kz + 13, cx + 2, T0 + 7, kz + 17, "air"); a.box(cx - 2, T0 + 3, kz + 13, cx + 2, T0 + 3, kz + 14, "spruce_planks")
for f in range(4):                                                 # stairs, one corner and then the other
    y, u, v = levels[f]; n = levels[f + 1][0] - y; s = 1 if f % 2 else -1; zz = kz + 1 if f % 2 else kz - 3
    for j in range(n): xx = cx - s * 3 + s * j; a.box(xx, y, zz, xx, y + j, zz + 1, "spruce_planks"); a.box(xx, y + j + 1, zz, xx, y + j + 4, zz + 1, "air")
    a.box(cx - s * 3 + s * n, y + n, zz, cx - s * 3 + s * n, y + n + 2, zz + 1, "air")
    a.box(cx + 2 * s, y, kz - v + 1, cx - 4 * s, y + 1, kz - v + 1, ("bookshelf", "crate", "gold_block", "red_lacquer")[f]) if f in (0, 3) else [a.box(cx + q, y, kz + v - 2, cx + q, y + 2, kz + v - 2, "black_iron" if q % 2 else "red_lacquer") for q in (-4, -2, 2, 4)]
    a.box(cx, y + n - 2, kz - 1, cx, y + n - 2, kz - 1, "paper_lantern")
top = levels[4][0]; g.taken[castle] = True
for q in range(60):
    x, z = int(r.integers(10, 124)), int(r.integers(12, 146))
    if g.town[x, z] and a.v[x, S, z] == V("grass_block") and not moat[x - 2:x + 3, z - 2:z + 3].any() and not sq(38)[x, z] and (a.v[x - 3:x + 4, S + 2:S + 9, z - 3:z + 4] < 2).all() and abs(x - cx) > 5: a.tree(x, S + 1, z, 0.8 + r.random() * 0.4, "cherry_log", "cherry_leaves", q); [a.box(x + int(u), S + 1, z + int(v), x + int(u), S + 1, z + int(v), "cherry_petals") for u, v in r.integers(-4, 5, (9, 2)) if a.v[x + int(u), S + 1, z + int(v)] == 1 and a.v[x + int(u), S, z + int(v)] == V("grass_block")]
for s in (-20, 20): a.tree(cx + s, T0 + 1, cz + 21, 0.9, "cherry_log", "cherry_leaves", s)

# ---- the canal and the houses that shout
g.lay(quay & ~canal, "polished_granite")
for y in range(S - 5, S + 1): a.v[:, y][canal & g.town] = V("mud" if y == S - 5 else "water" if y < S - 1 else "air")
lip = canal & ~(np.roll(canal, 1, 0) & np.roll(canal, -1, 0) & np.roll(canal, 1, 1) & np.roll(canal, -1, 1))
for y in range(S - 4, S - 1): a.v[:, y][lip] = V("old_concrete")
rail = quay & ~canal & np.roll(canal, 1, 1) | quay & ~canal & np.roll(canal, -1, 1); a.v[:, S + 1][rail & (X.astype(int) % 9 > 1)] = V("white_steel")
for x in range(140, 300, 36):
    for s in (-1, 1): z = int(round(CZ(x) + s * 4.4)); [(a.box(x + j, S - 4, z, x + j, S - 2 + j, z, "old_concrete"), a.box(x + j, S - 1 + j, z, x + j, S + 4, z, "air")) for j in range(3)]; a.box(x + 2, S - 4, min(z, z + s * 2), x + 3, S, max(z, z + s * 2), "old_concrete"); a.box(x + 2, S + 1, min(z, z + s * 3), x + 3, S + 4, max(z, z + s * 3), "air")
for bx in (154, 220, 264):                                         # bridges, one of them for standing still on
    w = 5 if bx == 220 else 3; zc = int(round(CZ(bx))); [a.box(bx - w, S + h, zc + k, bx + w, S + h, zc + k, "path_stones") for k in range(-9, 10) for h in ((2 if abs(k) < 5 else 1 if abs(k) < 8 else 0),)]
    for k in range(-9, 10): h = 2 if abs(k) < 5 else 1 if abs(k) < 8 else 0; a.box(bx - w, S + h + 1, zc + k, bx + w, S + h + 5, zc + k, "air"); a.box(bx - w, S + h + 1, zc + k, bx - w, S + h + 1, zc + k, "black_iron"); a.box(bx + w, S + h + 1, zc + k, bx + w, S + h + 1, zc + k, "black_iron")
    [a.box(bx + s * w, S + 4, zc + k, bx + s * w, S + 4, zc + k, "paper_lantern") or a.box(bx + s * w, S + 3, zc + k, bx + s * w, S + 3, zc + k, "black_iron") for s in (-1, 1) for k in (-4, 0, 4)]
PIC = {"runner": (["....WWW....", "W..WBBBW..W", "WW.WWWWW.WW", ".WWWRRRWWW.", "..WWRRRWW..", "....RRR....", "....BBB....", "...WW.WW...", "..WW...WWW.", "..W......W.", ".WW........"], "container_blue"),
       "crab": (["R.R.....R.R", "RRR.R.R.RRR", ".R..RRR..R.", ".RRRRRRRRR.", "..RWRRRWR..", ".RRRRRRRRR.", "R.RRRRRRR.R", "R..R.R.R..R", "...R...R..."], "plaster_cream"),
       "octopus": (["...RRRRR...", "..RRRRRRR..", "..RWRRRWR..", "..RRRRRRR..", "...RRYRR...", "..RRRRRRR..", ".RR.R.R.RR.", "RR.RR.RR.RR", "R..R...R..R"], "yellow_wool"),
       "fish": (["....YYY....", "..YYYYYYY.Y", ".YWBYYYYYYY", ".YWWYYYYYY.", ".YYYYWWWYYY", "..WWWWWWW.Y", "....WWW...."], "container_blue"),
       "ramen": (["..O..O..O..", "...O..O..O.", "..O..O..O..", "RRRRRRRRRRR", "RYYWWYYGGYR", ".RRRRRRRRR.", "..RRRRRRR..", "...RRRRR..."], "black_iron"),
       "drum": (["...RRRRR...", "..RWWWWWR..", ".RWWRRRWWR.", ".RWRRWRRWR.", ".RWWRRRWWR.", "..RWWWWWR..", "...RRRRR...", "...D...D..."], "gold_awning")}
INK = {"W": "plaster_white", "B": "black_iron", "R": "container_red", "Y": "yellow_wool", "O": "plaster_white", "G": "green_wool", "D": "dark_beam"}
NEON = ("station_violet", "azure_lamp", "amber_lamp", "lamp", "red_glass", "lumite_lamp")
def shout(x, z, face, k, w=15, d=13, pic=None):
    """A house on the canal: a lit shop, floors above, and a picture as big as the front."""
    s = rng("dot", k); b, T = front(a, x, z, w, d, face); n = int(s.integers(4, 8)); c = ("old_concrete", "plaster_cream", "black_iron", "metal_panel")[k % 4]; top = S + 1 + n * 4
    b(0, S, 0, w - 1, S, d - 1, "polished_granite"); b(0, S + 1, 0, w - 1, top, d - 1, c); b(1, S + 1, 1, w - 2, S + 4, d - 2, "air"); b(2, S + 1, 0, w - 3, S + 3, 0, "air"); b(1, S + 1, d - 1, 2, S + 3, d - 1, "air"); b(0, S + 5, -1, w - 1, S + 5, -1, ("container_red", "container_yellow", "container_blue", "red_lacquer")[k % 4]); [b(u, S + 4, -1, u, S + 4, -1, "paper_lantern") for u in range(1, w - 1, 3)]
    b(3, S + 1, 5, w - 4, S + 1, 5, "spruce_planks"); [b(u, S + 1, 3, u, S + 1, 3, "red_lacquer") for u in range(3, w - 3, 2)]; b(3, S + 1, 9, w - 4, S + 2, 9, ("barrel", "furnace", "crate", "bookshelf")[k % 4]); b(w // 2, S + 4, 6, w // 2, S + 4, 6, "lamp")
    for f in range(1, n): [b(u, S + 2 + f * 4, d - 1, u + 1, S + 3 + f * 4, d - 1, "office_window") for u in range(1, w - 2, 3)]
    if pic:
        rows_, bg = PIC[pic]; y0 = S + 8; hh = len(rows_); b(1, y0 - 1, -1, w - 2, y0 + hh, -1, bg); b(0, y0 - 2, -1, w - 1, y0 - 2, -1, NEON[k % 6]); b(0, y0 + hh + 1, -1, w - 1, y0 + hh + 1, -1, NEON[(k + 2) % 6]); [b(q, y, -1, q, y, -1, NEON[k % 6]) for q in (0, w - 1) for y in range(y0 - 2, y0 + hh + 2, 2)]
        for i, line in enumerate(rows_): [b(2 + j, y0 + hh - 1 - i, -2, 2 + j, y0 + hh - 1 - i, -2, INK[ch]) for j, ch in enumerate(line) if ch != "."]
    else:
        for f in range(1, n): b(1, S + 2 + f * 4, 0, w - 2, S + 3 + f * 4, 0, "office_window_lit" if s.random() < 0.4 else "office_window")
        for u in (0, w - 1, w // 2): m = NEON[int(s.integers(0, 6))]; b(u, S + 7, -2, u, top - 2 - int(s.integers(0, 5)), -1, ("container_red", "plaster_white", "container_blue", "container_yellow")[int(s.integers(0, 4))]); [b(u, y, -2, u, y, -2, m) for y in range(S + 8, top - 6, 2)]
    b(0, top + 1, 0, w - 1, top + 1, 0, c); b(2, top + 1, 4, 5, top + 3, 7, "metal_panel"); (b(w - 4, top + 1, 1, w - 3, top + 6, 1, "white_steel"), b(1, top + 4, 1, w - 2, top + 8, 1, ("container_red", "container_blue", "plaster_white")[k % 3]), [b(u, top + 6, 0, u, top + 6, 0, NEON[(k + 1) % 6]) for u in range(2, w - 2, 2)]) if k % 3 == 0 else None
    g.take(x, z, w, d, 0); return T(w - 3, d - 3)
shops, k, names = [], 0, ["runner", None, "crab", "octopus", None, "ramen", "drum", None, "fish", None, "octopus", None]
for x in range(134, 300, 16):
    for face, z in (("s", int(round(CZ(x + 7))) - 11 - 13), ("n", int(round(CZ(x + 7))) + 12)):
        if any(abs(x + 7 - b_) < 8 + (5 if b_ == 220 else 3) for b_ in (176, 220, 264)): continue
        shops.append(shout(x, z, face, k, pic=names[k] if k < len(names) else None)); k += 1
for x in (146, 190, 236, 282): boat(a, x, S - 2, int(CZ(x)), 12, "x", ("container_yellow", "red_lacquer", "plaster_white", "container_blue")[x % 4]); a.box(x + 3, S, int(CZ(x)) - 1, x + 8, S, int(CZ(x)) + 1, "gold_awning"); [a.box(x + u, S - 1, int(CZ(x)) + v, x + u, S - 1, int(CZ(x)) + v, "dark_beam") for u in (3, 8) for v in (-1, 1)]

# ---- the roofed street
for z in range(194, 260):
    if not g.town[220, z]: continue
    for u in range(-6, 7): y = S + 9 + int(round(3.4 * np.sqrt(max(0, 1 - (u / 6.6) ** 2)))); a.box(220 + u, y, z, 220 + u, y, z, "white_steel" if z % 6 == 0 else "glass")
    if z % 6 == 0: [a.box(220 + s * 6, S + 1, z, 220 + s * 6, S + 9, z, "white_steel") for s in (-1, 1)]
    if z % 6 == 3: a.box(220, S + 11, z, 220, S + 11, z, "lamp"); a.box(220 + (3 if z % 4 else -3), S + 8, z, 220 + (3 if z % 4 else -3), S + 9, z, ("container_red", "yellow_wool", "container_blue", "pink_wool")[z // 6 % 4])

# ---- the steel tower that lights the old quarter, and its lucky fellow
tx, tz = 250, 228
for e in (-1, 1):
    for f in (-1, 1): a.line((tx + e * 9, S + 1, tz + f * 9), (tx + e * 4, S + 26, tz + f * 4), "white_steel", 1.1); a.line((tx + e * 4, S + 26, tz + f * 4), (tx + e * 3, S + 56, tz + f * 3), "white_steel", 0.9)
for y in range(S + 6, S + 56, 5):
    R = 9 - (y - S) / 26 * 5 if y < S + 26 else 4 - (y - S - 26) / 30; R = int(round(R)); a.walls(tx - R, y, tz - R, tx + R, y, tz + R, "white_steel")
for y in range(S + 28, S + 54): [a.box(tx + e * 4 * (q == 0) + (q == 1) * u, y, tz + e * 4 * (q == 1) + (q == 0) * u, tx + e * 4 * (q == 0) + (q == 1) * u, y, tz + e * 4 * (q == 1) + (q == 0) * u, ("azure_lamp", "station_violet", "amber_lamp")[(y - S) // 9 % 3]) for e in (-1, 1) for q in (0, 1) for u in (-1, 1)] if y % 2 else None
a.box(tx - 5, S + 26, tz - 5, tx + 5, S + 26, tz + 5, "polished_granite"); a.room(tx - 6, S + 56, tz - 6, tx + 6, S + 61, tz + 6, "white_steel", "polished_granite"); a.box(tx - 6, S + 58, tz - 5, tx + 6, S + 59, tz + 5, "tower_glass"); a.box(tx - 5, S + 58, tz - 6, tx + 5, S + 59, tz + 6, "tower_glass"); a.box(tx - 5, S + 57, tz - 5, tx + 5, S + 60, tz + 5, "air"); a.cyl(tx, S + 62, tz, 5, S + 64, "tower_glass_lit"); a.cone(tx, S + 65, tz, 4, S + 68, "white_steel", 1); a.box(tx, S + 69, tz, tx, S + 76, tz, "container_red")
a.box(tx - 2, S + 1, tz - 2, tx + 2, S + 56, tz + 2, "white_steel"); a.box(tx - 1, S + 1, tz - 1, tx + 1, S + 56, tz + 1, "air"); a.cyl(tx, S, tz, 11, S, "polished_marble"); a.spiral(tx, tz, S, S + 56, "metal_grate", 1, "old_steel", floors=(S + 56,)); a.box(tx, S + 1, tz + 2, tx, S + 3, tz + 2, "air")
a.box(tx - 4, S + 57, tz - 4, tx - 3, S + 57, tz - 3, "red_lacquer"); a.box(tx - 4, S + 58, tz - 4, tx - 3, S + 59, tz - 3, "gold_block"); a.box(tx - 4, S + 60, tz - 4, tx - 4, S + 60, tz - 4, "gold_block")

# ---- two towers and the garden between them
bx, bz = 242, 94; C = "tower_glass"
for s in (-1, 1): x = bx + s * 11; b = Building(p, 13, 17, 17, "glass", 40 + s, 1, 0.05, 0.09); b.set(a, x - 6, S + 1, bz - 8); a.box(x - 6, S, bz - 8, x + 6, S, bz + 8, "polished_granite")
R0 = S + 75; a.box(bx - 18, R0, bz - 9, bx + 18, R0 + 4, bz + 9, "white_steel"); a.box(bx - 18, R0 + 2, bz - 9, bx + 18, R0 + 3, bz + 9, C); a.box(bx - 17, R0 + 1, bz - 8, bx + 17, R0 + 4, bz + 8, "air"); a.box(bx - 17, R0 + 5, bz - 8, bx + 17, R0 + 5, bz + 8, "polished_granite"); a.walls(bx - 18, R0 + 5, bz - 9, bx + 18, R0 + 6, bz + 9, "white_steel"); a.box(bx - 18, R0 + 7, bz - 9, bx + 18, R0 + 40, bz + 9, "air")
for y in range(R0 - 3, R0 + 6): a.cyl(bx, y, bz, 6.4, y, "white_steel", inner=5.4); a.cyl(bx, y, bz, 5.4, y, "air")
a.cyl(bx, R0 + 6, bz, 6.4, R0 + 6, "white_steel", inner=5.4); a.box(bx - 16, S, bz + 9, bx - 12, S, bz + 14, "pavement")
ux, uz = bx - 11, bz                                                # up through the west tower
a.box(ux - 3, S + 1, uz - 3, ux + 3, R0 + 4, uz + 3, "old_concrete"); a.box(ux - 2, S + 1, uz - 2, ux + 2, R0 + 4, uz + 2, "air"); a.spiral(ux, uz, S, R0 + 5, "metal_grate", 1, "old_steel", floors=(R0 + 5,)); a.box(ux - 6, S + 1, uz - 1, ux - 2, S + 4, uz + 1, "air"); a.box(ux - 6, S + 1, uz - 1, ux - 3, S + 4, uz + 1, "air"); a.box(ux - 3, R0 + 6, uz - 3, ux + 3, R0 + 9, uz + 3, "air")
for q in range(16): t = q * np.pi / 8; x, z = round(bx + 8 * np.cos(t)), round(bz + 7.6 * np.sin(t)); a.box(x, R0 + 5, z, x, R0 + 5, z, "azure_lamp")
for x, z in ((bx + 13, bz - 5), (bx + 14, bz + 5), (bx - 4, bz + 7)): a.box(x - 1, R0 + 6, z - 1, x + 1, R0 + 6, z + 1, "moss_block"); a.tree(x, R0 + 7, z, 0.4, "cherry_log", "cherry_leaves", x)
g.take(bx - 19, bz - 10, 39, 21, 1)

# ---- a red wheel on top of a shop
wx, wz = 154, 50
if g.free(wx - 12, wz - 13, 18, 26):
    a.box(wx - 9, S, wz - 12, wx + 5, S + 22, wz + 12, "container_red"); a.windows(wx - 9, S + 3, wz - 12, wx + 5, S + 20, wz + 12, "office_window", 3, 2, 1, 2, "office_window_lit", 0.3, 4); a.box(wx - 8, S + 1, wz - 11, wx + 4, S + 5, wz + 11, "air"); a.box(wx - 9, S + 1, wz - 2, wx - 9, S + 4, wz + 2, "air"); a.box(wx + 5, S + 1, wz - 2, wx + 5, S + 4, wz + 2, "air"); a.walls(wx - 9, S + 23, wz - 12, wx + 5, S + 23, wz + 12, "plaster_white"); wy, R = S + 43, 17
    for q in range(72): t = q * np.pi / 36; [a.box(wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t)), wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t)), "container_red") for e in (-2, 2)]
    for q in range(10):
        t = q * np.pi / 5 + 0.3; [a.line((wx + e, wy, wz), (wx + e, round(wy + R * np.sin(t)), round(wz + R * np.cos(t))), "container_red", 0.4) for e in (-2, 2)]; y, z = round(wy + R * np.sin(t)), round(wz + R * np.cos(t)); a.box(wx - 1, y - 2, z - 1, wx + 1, y, z + 1, "tower_glass"); a.box(wx - 1, y - 3, z - 1, wx + 1, y - 3, z + 1, "container_red")
    for e in (-3, 3): a.line((wx + e, S + 23, wz - 8), (wx + e, wy, wz), "white_steel", 0.8); a.line((wx + e, S + 23, wz + 8), (wx + e, wy, wz), "white_steel", 0.8)
    g.take(wx - 10, wz - 13, 17, 27, 1)

# ---- the shrine with the round red bridge
hx, hz = 64, 214; g.lay(shrine, "grass_block"); pond = (np.hypot((X - 64) / 1.5, Z - 190) < 13) & shrine & g.town; g.lay(shrine & (np.abs(X - 64) < 3) & (Z > 170), "gravel"); g.lay(shrine & (np.hypot((X - 64) / 1.2, Z - 228) < 17), "gravel")
for y in range(S - 3, S + 1): a.v[:, y][pond] = V("mud" if y == S - 3 else "water" if y < S else "air")
for k in range(-14, 15): h = S + int(round(8.4 * (1 - (k / 14.6) ** 2) ** 0.8)); h0 = S + int(round(8.4 * (1 - (min(14, abs(k) + 1) / 14.6) ** 2) ** 0.8)); a.box(61, min(h, h0), 190 + k, 67, h, 190 + k, "red_lacquer"); a.box(61, h + 1, 190 + k, 67, h + 6, 190 + k, "air"); [a.box(x, h + 1, 190 + k, x, h + 1, 190 + k, "red_lacquer") for x in (61, 67)]; [a.box(x, S - 3, 190 + k, x, h, 190 + k, "red_lacquer") for x in (61, 67)] if k in (-9, -4, 4, 9) else None
for z in (174, 208):                                                # gates
    for s in (-1, 1): a.box(64 + s * 5, S + 1, z, 64 + s * 5, S + 8, z, "red_lacquer")
    a.box(57, S + 7, z, 71, S + 7, z, "red_lacquer"); a.box(56, S + 9, z, 72, S + 9, z, "red_lacquer"); a.box(55, S + 10, z, 73, S + 10, z, "roof_slate")
halls = []
for i, (x, z) in enumerate(((56, 230), (36, 216), (82, 216))):      # raised halls with crossed beams on the ridge
    w, d = (17, 13) if i == 0 else (11, 9); a.box(x, S + 1, z, x + w, S + 1, z + d, "granite_bricks"); a.room(x + 1, S + 2, z + 1, x + w - 1, S + 7, z + d - 1, "plaster_white", "spruce_planks"); [a.box(q, S + 2, v, q, S + 7, v, "red_lacquer") for q in range(x + 1, x + w, 4) for v in (z + 1, z + d - 1)]; a.box(x + w // 2 - 1, S + 3, z + 1, x + w // 2 + 1, S + 5, z + 1, "air"); a.box(x + w // 2 - 1, S + 2, z, x + w // 2 + 1, S + 2, z, "granite_bricks"); a.box(x + w // 2 - 1, S + 1, z - 1, x + w // 2 + 1, S + 1, z - 1, "granite_bricks"); a.box(x + w // 2 - 1, S + 3, z, x + w // 2 + 1, S + 6, z, "air"); a.gable(x + 1, S + 8, z + 1, x + w - 1, z + d - 1, "thatch" if i else "roof_tile_brown", "plaster_white", "x", 2, 1); yy = S + 8 + d // 2; [a.box(q + s * j, yy + j, z + d // 2, q + s * j, yy + j, z + d // 2, "gold_block") for q in (x + 1, x + w - 1) for s in (-1, 1) for j in range(3)]; a.box(x + w // 2, S + 6, z + d // 2, x + w // 2, S + 6, z + d // 2, "paper_lantern"); a.box(x + w // 2 - 1, S + 3, z + d - 3, x + w // 2 + 1, S + 3, z + d - 3, "red_lacquer"); halls.append((x + w - 3, S + 3, z + d - 3))
for q in range(8): s = -1 if q % 2 else 1; x, z = 64 + s * 5, 212 + (q // 2) * 4; a.box(x, S + 1, z, x, S + 2, z, "granite_bricks"); a.box(x, S + 3, z, x, S + 3, z, "lantern"); a.box(x, S + 4, z, x, S + 4, z, "roof_slate")

# ---- the rest of town: thin houses with standing signs, towers further off
def tower(x, z, w, d, f, k): s = rng("ot", k); b = Building(p, w, d, int(s.integers(7, 18)), ("slab", "glass", "slab", "stone")[k % 4], k, 1, float(s.choice([0.12, 0.25, 0.4])), 0.08); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "old_concrete")
def thin(x, z, face, k, w, d):
    """A narrow house: shop below, rooms above, a lit board standing out over the street."""
    s = rng("thin", k); b, T = front(a, x, z, w, d, face); old = s.random() < 0.4; n = int(s.integers(2, 3 if old else 6)); c = ("spruce_planks", "plaster_white", "plaster_cream", "old_concrete", "metal_panel", "plaster_blue", "brick_block")[int(s.integers(0, 2 if old else 7))]; top = S + 1 + n * 4; G = "cottage_window" if old else "office_window"
    b(0, S, 0, w - 1, S, d - 1, "old_concrete"); b(0, S + 1, 0, w - 1, top, d - 1, c); b(1, S + 1, 1, w - 2, S + 3, d - 2, "air"); b(1, S + 1, 0, 2, S + 3, 0, "air"); b(3, S + 2, 0, w - 2, S + 3, 0, G + ("_lit" if k % 3 == 0 else "")); b(1, S + 4, -1, w - 2, S + 4, -1, ("container_red", "container_blue", "container_yellow", "red_lacquer", "container_green")[k % 5])
    for f in range(1, n): b(1, S + 2 + f * 4, 0, w - 2, S + 3 + f * 4, 0, G + ("_lit" if s.random() < 0.3 else "")); b(1, S + 2 + f * 4, d - 1, w - 2, S + 3 + f * 4, d - 1, G); (b(0, S + 1 + f * 4, -1, w - 1, S + 1 + f * 4, -1, "dark_beam" if old else "old_steel") if k % 2 else None)
    if old: b(0, top + 1, 0, w - 1, top + 1, d - 1, "roof_slate"); b(0, top + 2, 2, w - 1, top + 2, d - 3, "roof_slate"); b(0, top + 3, 4, w - 1, top + 3, d - 5, "roof_slate"); b(0, top + 1, -1, w - 1, top + 1, -1, "roof_slate"); b(1, S + 3, -1, 2, S + 3, -1, "blue_wool")
    else: b(0, top + 1, 0, w - 1, top + 1, 0, c); b(2, top + 1, 3, 3, top + 2, 4, "metal_panel"); (b(0, S + 6, -2, 0, top - 1, -1, ("plaster_white", "container_red", "yellow_wool", "container_blue")[k % 4]), [b(0, y, -2, 0, y, -2, NEON[k % 6]) for y in range(S + 7, top - 1, 2)]) if k % 3 != 1 else None
    g.take(x, z, w if face in "ns" else d, d if face in "ns" else w, 0); return T(w - 2, d - 2)
rows, k = [], 0
for z in range(194, 256, 7):
    for face, x in (("e", 214 - 13), ("w", 227)):
        if g.free(x, z, 13, 7): rows.append(thin(x, z, face, k, 7, 13)); k += 1
n = g.lots(5000, 12, (15, 20), (15, 20), tower)
for q in range(9000):
    w, d = int(r.integers(6, 9)), int(r.integers(10, 14)); hor = r.random() < 0.6; x, z = int(r.integers(124, W - 18)), int(r.integers(14, D - 18)); q2 = (w, d) if hor else (d, w)
    if not g.free(x, z, *q2): continue
    f = [e for e in g.faces(x, z, *q2, far=4) if e in ("ns" if hor else "we")]
    if f: rows.append(thin(x, z, f[0], k, w, d)); k += 1
print("   ", len(shops), "shouting", n, "towers", k, "thin houses")
for q in range(140):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if a.v[x, S, z] != V("grass_block") or castle[x, z] or (a.v[x - 2:x + 3, S + 1:S + 40, z - 2:z + 3] > 1).any(): continue
    a.tree(x, S + 1, z, 0.6 + r.random() * 0.5, ("cherry_log", "oak_log")[q % 2], ("cherry_leaves", "oak_leaves")[q % 2], q) if q % 4 else a.pine(x, S + 1, z, 10)
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1)

street_things(a, S, g.road & sky, g.walk & sky, 5, 36, 26, 6)
a.swap("asphalt", "grass_block", 0.08, 7, 3); a.swap("pavement", "mossy_pavement", 0.3, 6, 4); a.vines(0.004, 5, 8, (slice(128, W), slice(S + 1, S + 60), slice(0, D)))
a.spiral(tx, tz, S, S + 56, "metal_grate", 1, "old_steel", floors=(S + 56,)); a.spiral(ux, uz, S, R0 + 5, "metal_grate", 1, "old_steel", floors=(R0 + 5,))

p.chest(a, cx + 3, top, kz + 2, "ancient", "vault"); p.chest(a, tx + 4, S + 57, tz + 3, "city", "chest"); p.chest(a, bx + 16, R0 + 6, bz, "city", "chest"); p.chest(a, *halls[0], "ancient", "chest"); (x, z) = shops[2]; p.chest(a, x, S + 1, z, "city", "chest"); (x, z) = rows[3]; p.chest(a, x, S + 1, z, "city", "crate"); p.chest(a, cx + 10, levels[1][0], kz + 6, "military", "crate")
p.pad(130, 34, y=101, at=(-30, 0)); p.pad(130, 34, y=101, at=(35, 0))
