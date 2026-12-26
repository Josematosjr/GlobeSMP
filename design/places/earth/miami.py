"""Miami: pastel hotels with fins and rounded corners looking at the sea, towers of glass round a bay, a cruise ship that came all the way up the beach,
a pink villa with its own grotto, a club with a floor that still lights up. The tide comes in through the drains and has stopped going out."""
from town import *
from city import Building, Ground, street_things

p = Place("earth_miami", "Miami", "earth", lat=25.77, lon=-80.18, shift=(-90, -130), r=225, kind="city", loot="city", lights=50,
          text="High tide is at six. So is happy hour. Both kept going without us.")
W, D, H, S = 372, 312, 130, 12
a = p.piece("city", W, H, D, sit="fixed", y=98 - S, base="sand")
a.either = True
V = p.num
g = Ground(p, a, S, "miami", edge=12, rough=36)
X, Z, r = g.X, g.Z, rng("miami")
BX = lambda z: 322 + 6 * np.sin(z / 41.0)                       # where the town ends and the beach begins
beach = X > BX(Z)
bay = np.abs(X - 214 - 14 * np.sin(Z / 48.0)) < 20; key = (np.hypot((X - 212) / 0.8, Z - 236) < 17); bay &= ~key
swamp = (X < 62 + 16 * np.sin(Z / 33.0)); quay = np.zeros((W, D), bool)
for u in (-3, -1, 1, 3): quay |= np.roll(bay, u, 0)
quay &= ~bay & ~key
DR = lambda z: BX(z) - 12
road = (np.abs(X - DR(Z)) < 4) | (np.abs(X - 262) < 3.4) & ~bay | (np.abs(X - 172) < 3) & ~bay | (np.abs(X - 128) < 3.4) | (np.abs(X - 86) < 3)
for z in (44, 92, 140, 190, 262): road |= (np.abs(Z - z) < 3.2) & (X > 82) & (X < DR(Z))
cause = (np.abs(Z - 92) < 5) | (np.abs(Z - 190) < 5); road &= ~swamp & ~key & ~beach & (~bay | cause)
g.streets(road & ~bay, "asphalt", 3, "pavement"); g.lay(road & (np.abs(X - DR(Z)) < 0.6) & (Z.astype(int) % 6 < 3), "asphalt_line")
g.taken |= bay | quay | key | swamp | beach
# ---- water where it belongs
for y in range(S - 6, S + 1): a.v[:, y][bay & g.town] = V("sand" if y == S - 6 else "water" if y <= S - 2 else "air")
lip = bay & ~(np.roll(bay, 1, 0) & np.roll(bay, -1, 0) & np.roll(bay, 1, 1) & np.roll(bay, -1, 1))
for y in range(S - 5, S - 1): a.v[:, y][lip & g.town] = V("old_concrete")
g.lay(quay, "limestone")
for z in range(20, D - 18, 22):
    for s in (-1, 1): x = int(round(214 + 14 * np.sin(z / 48.0) + s * 19.2)); (a.box(x, S - 5, z, x, S - 2, z, "old_concrete"), a.box(x, S - 5, z + 1, x, S - 1, z + 1, "old_concrete"), a.box(x, S, z + 1, x, S + 3, z + 2, "air"), a.box(x, S - 5, z + 2, x, S, z + 2, "old_concrete"), a.box(x, S - 1, z, x, S + 3, z, "air")) if g.town[x, z] and bay[x, z] else None
dep = X - BX(Z)
g.lay(beach, "sand")
for lim, k in ((18, 1), (28, 2)):
    m = beach & (dep > lim) & g.town
    for y in range(S - k + 1, S + 1): a.v[:, y][m] = 1
    a.v[:, S - k][m] = V("sand")
for z in (92, 190):                                               # the causeways
    x0, x1 = 184, 246; a.box(x0, S, z - 5, x1, S, z + 5, "old_concrete"); a.box(x0, S, z - 3, x1, S, z + 3, "asphalt"); [a.box(x0, S + 1, z + s * 5, x1, S + 1, z + s * 5, "limestone") for s in (-1, 1)]; [a.box(x, S - 5, z - 4, x + 1, S - 1, z + 4, "old_concrete") for x in range(x0 + 8, x1, 12)]
# ---- the swamp at the back door
for y in (S - 1, S): a.v[:, y][swamp & g.town] = V("mud")
wet = swamp & (noise2(W, D, 13, "sw") > 0.44) & g.town & (g.edge > 20); a.v[:, S][wet] = V("water"); a.v[:, S - 1][wet] = V("mud"); g.lay(swamp & ~wet, "grass_block")
for k in range(70):
    x, z = int(r.integers(8, 74)), int(r.integers(10, D - 10))
    if not (swamp[x, z] and g.town[x, z]) or (a.v[x - 2:x + 3, S + 1:S + 6, z - 2:z + 3] > 1).any(): continue
    if k % 3: a.tree(x, S + 1, z, 0.8 + r.random() * 0.4, "mangrove_log", "mangrove_leaves", k); [a.box(x + u, S, z + v, x + u, S + 1, z + v, "mangrove_log") for u, v in ((1, 0), (-1, 0), (0, 1))]
    else: a.palm(x, S + 1, z, int(r.integers(7, 12)), k)
for k in range(260):
    x, z = int(r.integers(8, 74)), int(r.integers(10, D - 10)); a.box(x, S + 1, z, x, S + 1, z, "lily_pad" if wet[x, z] else "tall_grass") if swamp[x, z] and g.town[x, z] and a.v[x, S + 1, z] < 2 else None
hx, hz = 44, 150                                                  # a hut on legs with a fan boat
a.box(hx - 8, S - 1, hz - 8, hx + 8, S - 1, hz + 8, "mud"); a.box(hx - 7, S, hz - 7, hx + 7, S, hz + 7, "water"); [a.box(hx + u, S - 1, hz + v, hx + u, S + 3, hz + v, "mangrove_log") for u in (-5, 0, 5) for v in (-4, 4)]; a.box(hx - 6, S + 3, hz - 6, hx + 6, S + 3, hz + 6, "driftwood"); a.room(hx - 5, S + 3, hz - 5, hx + 3, S + 8, hz + 4, "mangrove_planks", "driftwood"); a.gable(hx - 5, S + 8, hz - 5, hx + 3, hz + 4, "rusty_steel", "mangrove_planks", "x", 1, 1); a.box(hx + 3, S + 4, hz - 1, hx + 3, S + 5, hz, "air"); a.box(hx - 1, S + 5, hz + 4, hx, S + 6, hz + 4, "cottage_window_lit"); a.box(hx - 2, S + 7, hz, hx - 2, S + 7, hz, "lantern")
for k in range(4): a.box(hx + 7 + k, S - 1, hz - 1, hx + 7 + k, S + 3 - k, hz + 1, "driftwood")
a.box(hx + 11, S - 1, hz - 1, 90, S, hz + 1, "driftwood"); a.box(hx + 11, S + 1, hz - 1, 90, S + 4, hz + 1, "air")
bx, bz = hx - 1, hz + 12; a.box(bx - 4, S, bz - 1, bx + 3, S + 1, bz + 1, "metal_panel"); a.box(bx - 3, S + 1, bz, bx + 2, S + 1, bz, "air"); a.box(bx, S + 2, bz, bx, S + 2, bz, "container_red"); [a.box(bx - 4, S + 4 + v, bz + u, bx - 4, S + 4 + v, bz + u, "old_steel") for u in range(-2, 3) for v in range(-2, 3) if 1.6 < np.hypot(u, v) < 2.6]; a.box(bx - 4, S + 2, bz, bx - 4, S + 6, bz, "old_steel")

# ---- the pastel hotels along the front
PA = ("plaster_rose", "plaster_blue", "plaster_cream", "pink_wool", "plaster_white", "azure_lamp", "yellow_wool", "lilac_wool")
def deco(x0, z, w, d, k):
    s = rng("oc", k); h = int(s.integers(3, 8)); c1, c2 = PA[k % 5], ("plaster_white", "plaster_rose", "plaster_blue", "plaster_cream")[(k * 3 + 1) % 4]; c2 = "plaster_white" if c1 == c2 else c2; x1 = x0 + d - 1; top = S + 1 + h * 4 + 1; m = z + w // 2; glow = ("station_violet", "azure_lamp", "amber_lamp", "red_glass", "lumite_lamp")[k % 5]
    a.box(x0, S, z, x1, top, z + w - 1, c1)
    for q in (z, z + w - 1): a.box(x1, S + 1, q, x1, top, q, "air"); a.box(x1 - 1, S + 1, q, x1 - 1, top, q, "air") if h > 4 else None
    a.box(x0 + 1, S + 1, z + 1, x1 - 1, S + 4, z + w - 2, "air"); a.box(x0, S, z, x1, S, z + w - 1, "polished_granite" if k % 2 else "polished_marble")
    for f in range(h):
        y = S + 2 + f * 4
        for q in range(z + 2, z + w - 3, 4):
            if abs(q + 0.5 - m) < 2: continue
            lit = "cottage_window_lit" if s.random() < 0.12 else "tower_glass"; a.box(x1, y, q, x1, y + 1, q + 1, lit if f else "glass"); a.box(x0, y, q, x0, y + 1, q + 1, "tower_glass")
        if f: a.box(x1 + 1, y + 2, z + 1, x1 + 1, y + 2, z + w - 2, c2) if k % 3 != 2 else a.box(x1 + 1, y - 1, z + 2, x1 + 1, y - 1, z + w - 3, c2)         # a brow over every row
        for e in (z, z + w - 1): [a.box(q, y, e, q + 1, y + 1, e, "tower_glass") for q in range(x0 + 2, x1 - 3, 4)]
    a.box(x1, S + 1, m - 1, x1, S + 3, m + 1, "air"); a.box(x1 + 1, S + 5, z + 2, x1 + 3, S + 5, z + w - 3, c2); [a.box(x1 + 3, S + 1, q, x1 + 3, S + 4, q, c2) for q in (z + 2, z + w - 3)]
    fin = top + int(s.integers(4, 11)); a.box(x1 - 1, S + 6, m, x1 + 2, fin, m, c2); a.box(x1 - 1, S + 6, m - 1, x1, fin - 3, m + 1, c2); [a.box(x1 + 2, y, m, x1 + 2, y, m, glow) for y in range(S + 7, fin, 2) if s.random() < 0.75]; a.box(x0, top + 1, z, x0, top + 1, z + w - 1, c2); a.box(x0, top + 1, z, x1 - 1, top + 1, z, c2); a.box(x0, top + 1, z + w - 1, x1 - 1, top + 1, z + w - 1, c2)
    if k % 4 == 1: a.cyl(x1 - 4, top + 1, m, 3, top + 6, c2); a.box(x1 - 4, top + 7, m, x1 - 4, top + 12, m, glow)
    if k % 4 == 2: a.box(x0 + 3, top, z + 3, x1 - 4, top, z + w - 4, "water"); a.walls(x0 + 2, top + 1, z + 2, x1 - 3, top + 1, z + w - 3, "spruce_planks")
    a.box(x0 + 3, S + 1, z + 3, x0 + 3, S + 1, z + w - 4, "spruce_planks"); a.box(x0 + d // 2, S + 4, m, x0 + d // 2, S + 4, m, "lamp"); g.take(x0, z, d + 3, w, 0); return x0 + 2, S + 1, z + 1
z, k, lobbies = 20, 0, []
while z < D - 34:
    w = int(r.integers(14, 22)); d = int(r.integers(16, 24)); x0 = int(min(DR(z), DR(z + w))) - 8 - d - 2
    if g.town[x0:x0 + d + 4, z:z + w].all() and not g.road[x0:x0 + d + 2, z:z + w].any(): lobbies.append(deco(x0, z, w, d, k)); k += 1; z += w + (1 if k % 3 else 3)
    else: z += 2
# ---- the beach: huts on legs in every colour, umbrellas, and the ship
for i, z in enumerate(range(34, 200, 32)):
    x = int(BX(z)) + 13; c = ("container_yellow", "pink_wool", "container_blue", "container_red", "lilac_wool", "container_green")[i % 6]; e = ("plaster_white", "container_blue", "yellow_wool", "plaster_white", "orange_wool", "pink_wool")[i % 6]
    if not g.town[x + 5, z]: continue
    [a.box(x + u, S, z + v, x + u, S + 2, z + v, "white_steel") for u in (-2, 2) for v in (-2, 2)]; a.box(x - 3, S + 3, z - 3, x + 3, S + 3, z + 3, e); a.room(x - 2, S + 3, z - 2, x + 1, S + 6, z + 2, c); a.box(x + 1, S + 4, z - 1, x + 1, S + 5, z + 1, "air"); a.box(x - 3, S + 7, z - 3, x + 3, S + 7, z + 3, e); a.box(x - 1, S + 8, z - 1, x + 1, S + 8, z + 1, c) if i % 2 else a.cyl(x, S + 8, z, 2, S + 8, c); a.box(x + 3, S + 4, z - 3, x + 3, S + 4, z + 3, "air"); a.flight(x, S + 3, z + 4, 0, 1, 3, e, 0, -1, S + 1)
for k in range(50):
    z = int(r.integers(16, 210)); x = int(BX(z)) + int(r.integers(3, 17))
    if g.town[min(W - 4, x + 3), z] and x < W - 5 and (a.v[x - 2:x + 3, S + 1:S + 5, z - 2:z + 3] < 2).all(): c = ("red_wool", "blue_wool", "yellow_wool", "plaster_white", "green_wool")[k % 5]; (a.box(x, S + 1, z, x, S + 3, z, "white_steel"), a.box(x - 1, S + 4, z, x + 1, S + 4, z, c), a.box(x, S + 4, z - 1, x, S + 4, z + 1, c)) if k % 3 else a.box(x, S + 1, z, x + 1, S + 1, z, c)
sz = 254; L0, L1 = 250, 366                                         # the ship lies across the road
def hullw(x): t = (x - L0) / (L1 - L0); return 9 * min(1, (1 - t) * 4.5) ** 0.6 * min(1, 0.7 + t * 3)
g.town[L0:L1 + 1, sz - 11:sz + 12] |= False
for x in range(L0, L1 + 1):
    w = int(round(hullw(x)))
    for y in range(0, 15): q = max(0, w - max(0, 5 - y) // 2); a.box(x, S - 2 + y, sz - q, x, S - 2 + y, sz + q, "container_red" if y < 5 else "plaster_white" if y != 12 else "container_blue"); (a.box(x, S - 2 + y, sz - q + 1, x, S - 2 + y, sz + q - 1, "spruce_planks" if y in (6, 10, 14) else "air") if y > 5 and q > 1 and x < L1 - 3 else None)
    if x % 4 < 2 and w > 5: [a.box(x, S + y, sz + s * w, x, S + y, sz + s * w, "glass") for s in (-1, 1) for y in (6, 7)]
    if w > 4: [a.box(x, S + 13, sz + s * w, x, S + 13, sz + s * w, "white_steel") for s in (-1, 1)]
for f, (x0, x1, w) in enumerate(((262, 336, 7), (266, 330, 7), (270, 324, 6), (274, 318, 6))):
    y = S + 13 + f * 4; a.box(x0, y, sz - w, x1, y + 3, sz + w, "plaster_white"); a.box(x0 + 1, y, sz - w + 1, x1 - 1, y + 2, sz + w - 1, "air"); a.box(x0 - 1, y + 3, sz - w - 1, x1 + 1, y + 3, sz + w + 1, "plaster_white"); [a.box(x, y + 1, sz + s * w, x + 1, y + 1, sz + s * w, "glass") for s in (-1, 1) for x in range(x0 + 2, x1 - 1, 4)]; [a.box(x, y, sz - w + 1, x, y + 2, sz - 2, "plaster_cream") or a.box(x, y, sz + 2, x, y + 2, sz + w - 1, "plaster_cream") for x in range(x0 + 6, x1 - 2, 6)]; a.box(x1, y, sz - 1, x1, y + 1, sz + 1, "air"); a.box(x0, y, sz - 1, x0, y + 1, sz + 1, "air")
y = S + 29; a.box(306, y, sz - 7, 316, y + 4, sz + 7, "plaster_white"); a.box(307, y, sz - 6, 315, y + 3, sz + 6, "air"); a.box(316, y + 1, sz - 6, 316, y + 2, sz + 6, "tower_glass"); a.box(306, y, sz - 1, 306, y + 1, sz + 1, "air"); a.box(313, y, sz - 1, 313, y + 1, sz + 1, "dark_beam"); a.box(282, y, sz - 3, 292, y, sz + 3, "azure_lamp"); a.walls(281, y, sz - 4, 293, y, sz + 4, "plaster_white"); a.box(282, y, sz - 3, 292, y, sz + 3, "water"); a.box(282, y - 1, sz - 3, 292, y - 1, sz + 3, "azure_lamp")
a.box(296, y, sz - 2, 302, y + 9, sz + 2, "container_blue"); a.box(296, y + 6, sz - 2, 302, y + 7, sz + 2, "plaster_white"); a.box(310, y + 5, sz, 310, y + 12, sz, "white_steel")
for f in range(5):                                                 # one stairwell through every deck
    y0 = S + 9 + f * 4
    X0 = 276 + f * 8; [a.box(X0 + j, y0, sz, X0 + j, y0 + j, sz, "spruce_planks") for j in range(4)]; [a.box(X0 + j, y0 + j + 1, sz, X0 + j, y0 + j + 4, sz, "air") for j in range(4)]; a.box(X0 + 4, y0 + 4, sz, X0 + 4, y0 + 6, sz, "air")
a.box(300, S + 1, sz - 9, 304, S + 6, sz - 8, "air"); a.box(300, S + 4, sz - 9, 304, S + 6, sz - 8, "air")                  # the hole the reef made
a.box(299, S, sz - 9, 305, S + 3, sz - 1, "air"); a.box(299, S - 1, sz - 9, 305, S - 1, sz - 1, "sand"); [a.box(301 + j, S - 1, sz - 2, 301 + j, S + j, sz - 1, "crate") for j in range(5)]; [a.box(301 + j, S + 1 + j, sz - 2, 301 + j, S + 7, sz - 1, "air") for j in range(5)]; [a.box(276 + j, S + 5, sz + 3, 276 + j, S + 5 + j, sz + 4, "spruce_planks") for j in range(4)]; [a.box(276 + j, S + 6 + j, sz + 3, 276 + j, S + 8 + j + (j > 0), sz + 4, "air") for j in range(4)]; a.box(280, S + 9, sz + 3, 280, S + 11, sz + 4, "air")
for q, y in ((300, S + 7), (290, S + 11), (300, S + 15), (290, S + 19), (300, S + 23), (290, S + 27)): a.box(q, y, sz + 5, q, y, sz + 5, "lantern")
g.taken[L0 - 2:, sz - 13:sz + 14] = True

# ---- the pink villa on its own island, a pool shaped like a kidney
for y in range(S - 5, S + 1): a.v[:, y][key & g.town] = V("sand" if y < S else "grass_block")
vx, vz = 204, 230; a.box(vx, S, vz, vx + 17, S, vz + 11, "polished_marble"); a.room(vx, S, vz, vx + 17, S + 9, vz + 11, "plaster_rose", "polished_marble"); a.box(vx + 1, S + 5, vz + 1, vx + 16, S + 5, vz + 10, "polished_marble"); a.windows(vx, S + 2, vz, vx + 17, S + 8, vz + 11, "cottage_window", 2, 2, 2, 2, "cottage_window_lit", 0.2, 3); a.hip(vx, S + 10, vz, vx + 17, vz + 11, "roof_tile_red", 1, 1); a.box(vx + 7, S + 1, vz + 11, vx + 10, S + 4, vz + 11, "air"); a.flight(vx + 2, S + 1, vz + 2, 1, 0, 5, "polished_marble", 0, 1, S + 1); a.box(vx + 2, S + 5, vz + 2, vx + 5, S + 5, vz + 2, "air"); a.box(vx + 4, S + 6, vz + 2, vx + 8, S + 8, vz + 2, "air"); [a.cyl(vx + q, S + 1, vz + 13, 0.8, S + 8, "white_marble") for q in (4, 7, 10, 13)]; a.box(vx + 3, S + 9, vz + 11, vx + 14, S + 9, vz + 14, "plaster_white")
pl = (np.hypot((X - 211) / 1.7, Z - 247.5) < 3.4) & key; a.v[:, S][pl] = V("water"); a.v[:, S - 1][pl] = V("azure_lamp"); a.box(vx + 8, S + 4, vz + 5, vx + 8, S + 4, vz + 5, "lamp"); [a.palm(q[0], S + 1, q[1], 9, q[0]) for q in ((199, 226), (223, 240), (201, 246), (218, 224))]
a.box(211, S - 5, 255, 213, S - 1, 268, "driftwood") ; a.box(226, S, 236, 246, S, 238, "driftwood"); [a.box(q, S - 5, 237, q, S - 1, 237, "driftwood") for q in range(228, 246, 5)]
for x, z, al in ((206, 262, "x"), (196, 120, "z"), (228, 60, "z"), (199, 170, "z")): boat(a, x, S - 2, z, 13, al, "plaster_white", 0); (a.box(x + 4, S, z - 1, x + 9, S + 1, z + 1, "tower_glass") if al == "x" else a.box(x - 1, S, z + 4, x + 1, S + 1, z + 9, "tower_glass"))

# ---- the club: a black box, a floor of light
def club(x, z, w, d, f, k):
    a.box(x, S, z, x + w - 1, S + 10, z + d - 1, "black_iron"); a.box(x + 1, S + 1, z + 1, x + w - 2, S + 8, z + d - 2, "air"); a.box(x + 1, S, z + 1, x + w - 2, S, z + d - 2, "polished_slate"); [a.box(u, S, v, u, S, v, ("station_violet", "azure_lamp", "pink_wool", "black_iron", "lumite_lamp")[(u // 2 * 3 + v // 2 * 5) % 5]) for u in range(x + 5, x + w - 5) for v in range(z + 5, z + d - 5)]
    m = {"n": (x + w // 2, z), "s": (x + w // 2, z + d - 1), "w": (x, z + d // 2), "e": (x + w - 1, z + d // 2)}[f]; a.box(m[0] - (f in "ns"), S + 1, m[1] - (f in "we"), m[0] + (f in "ns"), S + 3, m[1] + (f in "we"), "air"); a.box(x + 2, S + 1, z + 2, x + 6, S + 2, z + 2, "dark_beam"); a.cyl(x + w // 2, S + 7, z + d // 2, 1, S + 8, "iron_block"); [a.box(u, S + 11, v, u, S + 12, v, ("station_violet", "pink_wool")[(u + v) % 2]) for u in range(x, x + w) for v in (z, z + d - 1)]
    global cl; cl = (x + w - 4, S + 1, z + 2)
cl = None; print("   ", g.lots(4000, 1, (20, 24), (18, 22), club), "club")
def tower(x, z, w, d, f, k):
    s = rng("mt", k); fl = int(np.clip(24 - abs(x - 165) / 9 + s.normal(0, 4), 7, 25)); b = Building(p, w, d, fl, ("glass", "slab", "glass", "slab")[k % 4], k, 1, float(s.choice([0.1, 0.25, 0.35])), 0.06); b.set(a, x, S + 1, z); a.box(x, S, z, x + w - 1, S, z + d - 1, "polished_granite"); q2 = a.v[x:x + w, S + 1:S + 112, z:z + d]; q2[q2 == V("old_concrete")] = V(("plaster_white", "plaster_cream", "white_steel", "plaster_blue")[k % 4])
print("   ", g.lots(5000, 18, (16, 24), (16, 24), tower), "towers")
def villa(x, z, w, d, f, k): s = rng("mv", k); house(a, x, S + 1, z, w, d, 1 + k % 2, ("plaster_rose", "plaster_ochre", "plaster_blue", "plaster_cream", "yellow_wool", "plaster_white")[k % 6], ("roof_tile_red", "roof_tile_brown", "plaster_white")[k % 3], k, f, 0.12, None, "limestone", "hip" if k % 2 else "gable", trim="plaster_white", chimney=False)
print("   ", g.lots(6000, 46, (8, 14), (8, 13), villa), "houses")
for z in range(18, D - 60, 11): x = int(DR(z)) + 6; a.palm(x, S + 1, z, 9 + z % 5, z) if g.town[x, z] and (a.v[x, S + 1:S + 10, z] < 2).all() else None
for k in range(120):
    x, z = int(r.integers(70, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 30, z - 2:z + 3] > 1).any() or a.v[x, S, z] not in (V("grass_block"), V("limestone"), V("sand")): continue
    a.palm(x, S + 1, z, int(r.integers(8, 13)), k)
sky = (a.v[:, S + 1:S + 60] < 2).all(axis=1); street_things(a, S, g.road & sky, g.walk & sky, 5, 40, 20, 0)
fl = (noise2(W, D, 16, "fl") > 0.60) & (g.road | g.walk | (a.v[:, S] == V("grass_block"))) & sky & (a.v[:, S + 1] < 2) & g.town & (g.edge > 22) & ~swamp & ~beach & ~quay & ~key       # the tide in the streets
for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1)): fl &= (a.v[:, S] != 1) & np.roll(sky, (u, v), (0, 1))
a.v[:, S - 1][fl] = np.where(g.road[fl], V("asphalt"), V("sand")); a.v[:, S][fl] = V("water")
a.swap("asphalt", "sand", 0.08, 7, 3); a.swap("pavement", "mossy_pavement", 0.25, 6, 4); up = (slice(66, W), slice(S + 1, H), slice(0, D)); a.vines(0.004, 5, 8, up)

p.chest(a, 310, S + 29, sz + 5, "shipwreck", "vault"); p.chest(a, 264, S + 13, sz - 4, "shipwreck", "chest"); p.chest(a, vx + 15, S + 6, vz + 3, "city", "chest"); p.chest(a, hx - 3, S + 4, hz + 2, "settlement", "crate")
if cl: p.chest(a, *cl, "city", "chest")
p.chest(a, *lobbies[2], "city", "crate")
p.pad(150, 45, y=98, at=(-30, 0)); p.pad(110, 30, y=98, at=(40, 0))
