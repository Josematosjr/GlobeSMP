"""Beijing: a city inside the city. Red walls, golden roofs one behind another, a moat with towers at its corners, a hill made from the earth that came out
of the moat, grey lanes of courtyard houses, and a round blue hall where someone once talked to the sky."""
from town import *
from city import Ground, street_things

p = Place("earth_beijing", "Beijing", "earth", lat=39.91, lon=116.4, shift=(-150, 44), r=225, kind="city", loot="ancient", lights=20,
          text="Nine hundred and ninety-nine and a half rooms. Nobody ever found out what the half was for.")
W, D, H, S = 336, 372, 72, 12
a = p.piece("city", W, H, D, sit="fixed", y=98 - S, base="stone")
a.either = True
V = p.num
g = Ground(p, a, S, "beijing", edge=13)
X, Z, r = g.X, g.Z, rng("beijing")
RED, YEL, M, GR, BE = "red_lacquer", "ochre_bricks", "white_marble", "slate_bricks", "dark_beam"
AX, x0, x1, z0, z1 = 112, 34, 190, 84, 324             # the axis and the wall
out = (X > x0 - 16) & (X < x1 + 16) & (Z > z0 - 16) & (Z < z1 + 16); moat = out & ~((X > x0 - 6) & (X < x1 + 6) & (Z > z0 - 6) & (Z < z1 + 6)); inn = (X > x0) & (X < x1) & (Z > z0) & (Z < z1)
tx, tz = 266, 262                                     # the round hall
park = np.hypot(X - tx, Z - tz) < 54
hill = np.hypot((X - AX) / 52, (Z - 38) / 27)
road = (np.abs(X - 213) < 3.4) | (np.abs(Z - 346) < 3.4) | (np.abs(Z - 72) < 2) & (X > 206) | (np.abs(Z - 198) < 3) & (X > 206) | (np.abs(X - 318) < 2.4) | (np.abs(X - AX) < 5) & (Z > 338)
lane = np.zeros((W, D), bool)
for z in (24, 46, 98, 124, 150, 174, 222): lane |= (np.abs(Z - z - 2 * np.sin(X / 17 + z)) < 1.3) & (X > 206)
for x in (240, 268, 294): lane |= (np.abs(X - x - 2 * np.sin(Z / 15 + x)) < 1.3) & (Z < 200)
road &= ~park & ~out & (hill > 1.1); lane &= ~park
g.streets(road, "asphalt", 2, "pavement"); g.road |= lane & g.town; g.lay(lane & ~road, "stone_bricks"); g.taken |= lane | out | park | (hill < 1.15)

# ---- moat, wall, corner towers
for y in range(S - 3, S + 1): a.v[:, y][moat & g.town] = V("water" if y < S else "air")
lip = moat & ~(np.roll(moat, 1, 0) & np.roll(moat, -1, 0) & np.roll(moat, 1, 1) & np.roll(moat, -1, 1)); a.v[:, S - 1][lip & g.town] = V("stone_bricks")
a.walls(x0 - 3, S, z0 - 3, x1 + 3, S + 10, z1 + 3, "plum_bricks" if False else RED, 4); a.walls(x0 - 3, S, z0 - 3, x1 + 3, S + 1, z1 + 3, GR, 4); a.walls(x0 - 3, S + 11, z0 - 3, x1 + 3, S + 11, z1 + 3, GR)
g.lay(inn, "stone_bricks"); g.lay(inn & (noise2(W, D, 6, "bp") > 0.55), "path_stones"); g.lay(inn & (np.abs(X - AX) < 3), M)


def roof(cx, cz, hw, hd, y, tiers=1, tile=YEL):
    """A swept roof: steep above, flat at the eaves, corners turned up, gold along the ridge."""
    a.box(cx - hw - 1, y, cz - hd - 1, cx + hw + 1, y, cz + hd + 1, "green_copper"); y += 1
    k = 0; u, v = hw + 3, hd + 3
    while v >= 0 and u >= 0:
        a.box(cx - u, y + k, cz - v, cx + u, y + k, cz + v, tile)
        if k == 0: [a.box(cx + s * u, y + 1, cz + t * v, cx + s * u, y + 1, cz + t * v, "gold_block") for s in (-1, 1) for t in (-1, 1)]
        q = 2 if k < 2 else 1; u -= q; v -= q; k += 1
    a.box(cx - u - 1, y + k, cz, cx + u + 1, y + k, cz, "gold_block"); [a.box(cx + s * (u + 1), y + k + 1, cz, cx + s * (u + 1), y + k + 1, cz, "gold_block") for s in (-1, 1)]
    return y + k


def hall(cx, cz, hw, hd, base, h=7, double=False, tile=YEL, open_=True, wall=RED, plat=M, inside=True):
    """A timber hall on a stone platform. base: how many steps up. The open side looks south."""
    y = S + base; a.box(cx - hw - 3, S + 1, cz - hd - 3, cx + hw + 3, y, cz + hd + 3, plat) if base else None
    if base: a.flight(cx, y, cz + hd + 4, 0, 1, base, plat, 2, -1, S + 1); a.walls(cx - hw - 3, y + 1, cz - hd - 3, cx + hw + 3, y + 1, cz + hd + 3, plat); a.box(cx - 2, y + 1, cz + hd + 3, cx + 2, y + 1, cz + hd + 3, "air"); a.box(cx - 2, y + 1, cz - hd - 3, cx + 2, y + 1, cz - hd - 3, "air") if base < 2 else None
    a.box(cx - hw, y, cz - hd, cx + hw, y, cz + hd, "polished_granite"); a.box(cx - hw, y + 1, cz - hd, cx + hw, y + h, cz + hd, wall)
    if inside: a.box(cx - hw + 1, y + 1, cz - hd + 1, cx + hw - 1, y + h, cz + hd - 1, "air")
    for x in range(cx - hw + 1, cx + hw, 4):
        if inside and x + 2 < cx + hw: a.box(x + 1, y + 2, cz + hd, x + 2, y + h - 2, cz + hd, "timber_frame" if (x // 4) % 2 else "gold_block" if h > 8 else "timber_frame")
    if open_: a.box(cx - 1, y + 1, cz + hd, cx + 1, y + 4, cz + hd, "air")
    a.walls(cx - hw, y + h, cz - hd, cx + hw, y + h, cz + hd, "blue_wool")
    if double:
        t = roof(cx, cz, hw, hd, y + h + 1) if False else y + h + 1; a.box(cx - hw - 3, t, cz - hd - 3, cx + hw + 3, t, cz + hd + 3, tile); a.box(cx - hw - 1, t + 1, cz - hd - 1, cx + hw + 1, t + 1, cz + hd + 1, tile); [a.box(cx + s * (hw + 3), t + 1, cz + e * (hd + 3), cx + s * (hw + 3), t + 1, cz + e * (hd + 3), "gold_block") for s in (-1, 1) for e in (-1, 1)]
        a.box(cx - hw + 2, t + 2, cz - hd + 2, cx + hw - 2, t + 4, cz + hd - 2, wall); return roof(cx, cz, hw - 2, hd - 2, t + 5, tile=tile)
    return roof(cx, cz, hw, hd, y + h + 1, tile=tile)


for x in (x0 - 1, x1 + 1):                    # corner towers, roofs on roofs
    for z in (z0 - 1, z1 + 1): a.box(x - 4, S, z - 4, x + 4, S + 11, z + 4, GR); a.box(x - 3, S + 12, z - 3, x + 3, S + 15, z + 3, RED); a.windows(x - 3, S + 13, z - 3, x + 3, S + 14, z + 3, "timber_frame", 2, 2, 1, 9); a.box(x - 5, S + 16, z - 5, x + 5, S + 16, z + 5, YEL); a.box(x - 6, S + 17, z - 2, x + 6, S + 17, z + 2, YEL); a.box(x - 2, S + 17, z - 6, x + 2, S + 17, z + 6, YEL); a.box(x - 2, S + 17, z - 2, x + 2, S + 19, z + 2, RED); roof(x, z, 1, 1, S + 20)


def gate(z, hw, hd, h, holes, side=0):
    """A gate tower through the wall, with a hall on top."""
    a.box(AX - hw, S, z - hd, AX + hw, S + h, z + hd, RED); a.box(AX - hw, S, z - hd, AX + hw, S + 1, z + hd, GR); a.walls(AX - hw, S + h + 1, z - hd, AX + hw, S + h + 1, z + hd, M)
    for q in holes: a.arch("z", z - hd, 2 * hd + 1, AX + q, S + 1, 2, "air", 2); a.box(AX + q - 2, S + 1, z - hd, AX + q + 2, S + 4, z + hd, "air")
    y = S + h; w = hw - 5; a.box(AX - w, y + 1, z - hd + 2, AX + w, y + 7, z + hd - 2, RED); a.box(AX - w + 1, y + 1, z - hd + 3, AX + w - 1, y + 7, z + hd - 3, "air"); a.windows(AX - w, y + 2, z + hd - 2, AX + w, y + 5, z + hd - 2, "timber_frame", 2, 3, 2, 9); a.box(AX - 1, y + 1, z + hd - 2, AX + 1, y + 3, z + hd - 2, "air"); a.box(AX - w - 3, y + 8, z - hd, AX + w + 3, y + 8, z + hd, YEL); a.box(AX - w + 2, y + 9, z - hd + 3, AX + w - 2, y + 11, z + hd - 3, RED); roof(AX, z, w - 2, hd - 3, y + 12)


for z in (z1 + 3, z0 - 3):                        # causeways over the moat
    s = 1 if z > 200 else -1; a.box(AX - 6, S - 3, min(z, z + s * 16), AX + 6, S, max(z, z + s * 16), "stone_bricks"); [a.box(AX + q, S + 1, min(z, z + s * 14), AX + q, S + 1, max(z, z + s * 14), M) for q in (-6, 6)]
gate(z1, 26, 8, 13, (-12, 0, 12)); gate(z0, 16, 6, 11, (0,))
for s in (-1, 1):                                 # the two arms of the great south gate
    a.box(AX + s * 26 - 4, S, z1 + 0, AX + s * 26 + 4, S + 13, z1 + 14, RED); a.box(AX + s * 26 - 3, S + 14, z1 + 7, AX + s * 26 + 3, S + 18, z1 + 13, RED); roof(AX + s * 26, z1 + 10, 3, 3, S + 19); a.box(AX + s * 26 - 4, S, z1, AX + s * 26 + 4, S + 1, z1 + 14, GR)
    a.flight(AX + s * 38, S + 1, z1 - 6, -s, 0, 13, GR, 1, 1, S + 1)
    a.box(min(AX + s * 26, AX + s * 24), S + 14, z1 - 7, max(AX + s * 26, AX + s * 24), S + 14, z1 - 5, "air")

# ---- the first court: a bent stream under five bridges
st = np.abs(Z - 292 - 5 * np.cos((X - AX) / 22.0)) < 3; st &= inn & (X > x0 + 5) & (X < x1 - 5)
a.v[:, S][st] = 1; a.v[:, S - 1][st] = V("water"); a.v[:, S - 2][st] = V("water"); a.v[:, S - 3][st] = V(M); e = st & ~(np.roll(st, 1, 1) & np.roll(st, -1, 1)); a.v[:, S - 1][e] = V(M)
for q in (-24, -12, 0, 12, 24):
    zc = round(292 + 5 * np.cos(q / 22.0))
    for k in range(-5, 6): t = S + (1 if abs(k) < 3 else 0); a.box(AX + q - 2, t, zc + k, AX + q + 2, t, zc + k, M); [a.box(AX + q + w, t + 1, zc + k, AX + q + w, t + 1, zc + k, M) for w in (-2, 2)]
hall(AX, 262, 18, 6, 2, 7); [a.box(AX + s * 9, S + 1, 274, AX + s * 9 + 1, S + 2, 276, M) for s in (-1, 1)]
for s in (-1, 1): a.box(AX + s * 9, S + 3, 274, AX + s * 9 + 1, S + 5, 276, "gold_block"); a.box(AX + s * 9, S + 6, 276, AX + s * 9 + 1, S + 7, 277, "gold_block")      # lions
a.box(x0 + 2, S + 1, 260, AX - 22, S + 7, 262, RED); a.box(x0 + 1, S + 8, 259, AX - 22, S + 8, 263, YEL); a.box(AX + 22, S + 1, 260, x1 - 2, S + 7, 262, RED); a.box(AX + 22, S + 8, 259, x1 - 1, S + 8, 263, YEL); [a.box(AX + s * 40 - 2, S + 1, 260, AX + s * 40 + 2, S + 5, 262, "air") for s in (-1, 1)]

# ---- three halls on three floors of white marble
for k in range(3): a.box(AX - 36 + k * 4, S + 1 + k * 2, 146 + k * 4, AX + 36 - k * 4, S + 2 + k * 2, 236 - k * 4, M); a.walls(AX - 36 + k * 4, S + 3 + k * 2, 146 + k * 4, AX + 36 - k * 4, S + 3 + k * 2, 236 - k * 4, M)
T = S + 6
for zf, s in ((228, 1), (154, -1)):                # stairs up, with the carved ramp between them
    for k in range(6):
        z = zf + s * (1 + (5 - k) * 2); a.box(AX - 5, S + 1, min(z, z + s), AX + 5, S + 1 + k, max(z, z + s), M); a.box(AX - 5, S + 2 + k, min(z, z + s), AX + 5, T + 5, max(z, z + s), "air"); a.box(AX - 1, S + 1 + k, min(z, z + s), AX + 1, S + 1 + k, max(z, z + s), "temple_carving")
        [a.box(AX + q, S + 2 + k, min(z, z + s), AX + q, S + 2 + k, max(z, z + s), M) for q in (-6, 6)]
def throne(cx, cz, hw, hd, h, dbl):
    global S
    keep = S; S = T; t = hall(cx, cz, hw, hd, 1 if False else 0, h, dbl); S = keep; return t
throne(AX, 206, 25, 11, 12, True)
for x in range(AX - 20, AX + 21, 8): [a.box(x, T + 1, z, x, T + 12, z, "gold_block" if abs(x - AX) < 9 else RED) for z in (200, 211)]
a.box(AX - 5, T + 1, 198, AX + 5, T + 1, 203, "red_wool"); a.box(AX - 3, T + 2, 198, AX + 3, T + 2, 201, "red_wool"); a.box(AX - 1, T + 3, 199, AX + 1, T + 3, 200, "gold_block"); a.box(AX - 2, T + 3, 198, AX + 2, T + 6, 198, "gold_block"); a.box(AX, T + 7, 198, AX, T + 7, 198, "gold_block"); [a.box(AX + q, T + 9, 205, AX + q, T + 9, 205, "paper_lantern") for q in (-16, -4, 4, 16)]
a.box(AX - 1, T + 1, 195, AX + 1, T + 4, 195, "air"); throne(AX, 180, 9, 8, 8, False); a.box(AX - 1, T + 1, 172, AX + 1, T + 4, 172, "air"); throne(AX, 164, 18, 6, 9, True); a.box(AX - 1, T + 1, 158, AX + 1, T + 4, 158, "air"); a.box(AX, T + 7, 180, AX, T + 7, 180, "paper_lantern"); a.box(AX, T + 8, 164, AX, T + 8, 164, "paper_lantern")
for s in (-1, 1): a.cyl(AX + s * 20, T + 1, 223, 1.4, T + 3, "gold_block"); a.cyl(AX + s * 14, T + 1, 223, 1, T + 2, "green_copper"); a.box(AX + s * 26, T + 1, 221, AX + s * 26, T + 4, 221, "copper_block")
for s in (-1, 1):                                  # long side wings and corner pavilions
    for z in (246, 224, 198, 172, 148): hall(AX + s * 62, z, 7, 9 if z in (224, 198, 172) else 6, 1, 6, z in (198,), inside=True); a.box(AX + s * 62 - s * 7, S + 2, z - 1, AX + s * 62 - s * 7, S + 4, z + 1, "air"); a.box(AX + s * 62 - s * 10, S + 2, z - 1, AX + s * 62 - s * 10, S + 2, z + 1, "air"); a.box(AX + s * 62 - s * 11, S + 1, z - 1, AX + s * 62 - s * 11, S + 1, z + 1, M)

# ---- behind: the lived-in part, courts inside courts, and the garden
a.box(x0 + 2, S + 1, 136, x1 - 2, S + 7, 137, RED); a.box(x0 + 1, S + 8, 135, x1 - 1, S + 8, 138, YEL); [a.box(AX + q - 2, S + 1, 135, AX + q + 2, S + 5, 138, "air") for q in (-50, 0, 50)]
hall(AX, 122, 13, 5, 2, 7); hall(AX, 106, 7, 4, 1, 6) if False else None
for s in (-1, 1):
    for i in range(3):
        cx = AX + s * (30 + i * 18)
        for cz in (126, 108):
            if cx - 8 < x0 + 2 or cx + 8 > x1 - 2: continue
            a.walls(cx - 8, S + 1, cz - 8, cx + 8, S + 4, cz + 8, RED); a.walls(cx - 8, S + 5, cz - 8, cx + 8, S + 5, cz + 8, YEL); a.box(cx - 5, S + 1, cz - 6, cx + 5, S + 5, cz - 3, RED); a.box(cx - 4, S + 1, cz - 5, cx + 4, S + 5, cz - 4, "air"); a.box(cx, S + 1, cz - 3, cx, S + 3, cz - 3, "air"); roof(cx, cz - 5, 5, 1, S + 6); a.box(cx - 1, S + 1, cz + 8, cx + 1, S + 3, cz + 8, "air"); [a.box(cx + q, S + 1, cz + 2, cx + q, S + 1, cz + 2, "azure_crystal" if False else "clay") for q in (-5, 5)]; (a.tree(cx + 3, S + 1, cz + 3, 0.6, "cherry_log", "cherry_leaves", i + cz) if (i + cz) % 2 else a.cypress(cx - 3, S + 1, cz + 3, 8))
g.lay(inn & (Z < 100) & (np.abs(X - AX) < 30), "grass_block"); g.lay(inn & (Z < 118) & (np.abs(X - AX) < 1.6), "pebbles")
for k in range(9): x = AX + int(r.integers(-26, 27)); a.cypress(x, S + 1, 93 + k % 3 * 3, int(r.integers(8, 13))) if abs(x - AX) > 3 else None
for s in (-1, 1): a.cyl(AX + s * 16, S + 1, 104, 3.6, S + 1, M); [a.box(AX + s * 16 + q[0] * 2, S + 2, 104 + q[1] * 2, AX + s * 16 + q[0] * 2, S + 5, 104 + q[1] * 2, RED) for q in ((-1, -1), (1, -1), (-1, 1), (1, 1))]; roof(AX + s * 16, 104, 2, 2, S + 6)

# ---- the hill of earth, with a pavilion looking down on all the roofs
hh = np.where(hill < 1, 17 * (np.cos(np.clip(hill, 0, 1) * np.pi) + 1) / 2 + (noise2(W, D, 9, "hi") - 0.5) * 2.5 * (hill < 0.9) * (hill > 0.25), 0)
for y in range(1, 20): a.v[:, S + y][(hh >= y) & g.town] = V("dirt"); 
tp = np.round(hh).astype(int)
for x in range(50, 176):
    for z in range(8, 70):
        if tp[x, z] > 0 and g.town[x, z]: a.box(x, S + tp[x, z], z, x, S + tp[x, z], z, "grass_block")
HT = S + 17; a.cyl(AX, HT - 2, 38, 8, HT, "stone_bricks"); a.box(AX - 6, HT + 1, 32, AX + 6, HT + 9, 44, "air"); hs = HT
def pav(cx, cz, y):
    for q in ((-4, -4), (4, -4), (-4, 4), (4, 4), (-4, 0), (4, 0), (0, -4), (0, 4)): a.box(cx + q[0], y, cz + q[1], cx + q[0], y + 5, cz + q[1], RED)
    a.box(cx - 6, y + 6, cz - 6, cx + 6, y + 6, cz + 6, YEL); a.box(cx - 3, y + 7, cz - 3, cx + 3, y + 8, cz + 3, RED); roof(cx, cz, 3, 3, y + 9)
pav(AX, 38, HT + 1)
for z in range(39, 70):                          # the path up, one step at a time
    k = max(0, int(round(hh[AX, z]))); y = S + k
    if z > 46: a.box(AX - 1, S, z, AX + 1, y, z, "path_stones"); a.box(AX - 1, y + 1, z, AX + 1, y + 6, z, "air")
for k in range(60): x, z = int(r.integers(62, 164)), int(r.integers(12, 66)); (a.cypress(x, S + tp[x, z] + 1, z, int(r.integers(8, 14))) if k % 3 else a.pine(x, S + tp[x, z] + 1, z, int(r.integers(10, 15)))) if 0.2 < hill[x, z] < 0.98 and abs(x - AX) > 3 and g.town[x, z] and (a.v[x - 1:x + 2, S + tp[x, z] + 1:S + tp[x, z] + 8, z - 1:z + 2] < 2).all() else None

# ---- the round hall of the sky: three marble rings, three blue roofs, no nails
g.lay(park, "grass_block"); g.lay(park & ((np.abs(X - tx) < 3) | (np.abs(Z - tz) < 2)), "path_stones")
for k in range(3): R = 27 - k * 5; a.cyl(tx, S + 1 + k * 2, tz, R, S + 2 + k * 2, M); a.cyl(tx, S + 3 + k * 2, tz, R, S + 3 + k * 2, M, inner=R - 1)
for q in ((1, 0), (-1, 0), (0, 1), (0, -1)):
    for k in range(6):
        for w in (-2, -1, 0, 1, 2): d = 17 + (5 - k) * 2; [a.box(tx + q[0] * (d + e) + q[1] * w, S + 1, tz + q[1] * (d + e) + q[0] * w, tx + q[0] * (d + e) + q[1] * w, S + 1 + k, tz + q[1] * (d + e) + q[0] * w, M) or a.box(tx + q[0] * (d + e) + q[1] * w, S + 2 + k, tz + q[1] * (d + e) + q[0] * w, tx + q[0] * (d + e) + q[1] * w, S + 11, tz + q[1] * (d + e) + q[0] * w, "air") for e in (0, 1)]
Y = S + 6; a.cyl(tx, Y, tz, 12, Y, "polished_marble"); a.cyl(tx, Y + 1, tz, 11, Y + 8, RED); a.cyl(tx, Y + 1, tz, 9.6, Y + 24, "air")
for k in range(24): c, s = np.cos(k * np.pi / 12), np.sin(k * np.pi / 12); a.box(round(tx + 10.6 * c), Y + 2, round(tz + 10.6 * s), round(tx + 10.6 * c), Y + 6, round(tz + 10.6 * s), "timber_frame") if k % 2 else a.box(round(tx + 11 * c), Y + 1, round(tz + 11 * s), round(tx + 11 * c), Y + 7, round(tz + 11 * s), "gold_block")
[a.box(tx - 1 + q[0] * 11 * 1 - abs(q[0]) * 0, Y + 1, tz - 1 + q[1] * 11, tx + 1 + q[0] * 11, Y + 5, tz + 1 + q[1] * 11, "air") for q in ((1, 0), (-1, 0), (0, 1), (0, -1))]
for k, (R, y, h) in enumerate(((14, 9, 4), (11, 15, 4), (8, 21, 8))):
    for j in range(h): a.cyl(tx, Y + y + j, tz, R * (1 - (j / h) ** 0.8 * (0.35 if k < 2 else 0.95)), Y + y + j, "blue_wool" if j % 2 or k != 1 else "container_blue", inner=(R * 0.5 - 1.5 if k < 2 else 0))
    a.cyl(tx, Y + y - 1, tz, R - 1, Y + y - 1, "gold_block", inner=R - 3.4) if k else None
    if k < 2: a.cyl(tx, Y + y + h - 1, tz, (8.4, 6.2)[k], Y + y + 5, RED, inner=(7, 5)[k])
a.cyl(tx, Y + 1, tz, 6.4, Y + 21, "air"); a.box(tx, Y + 29, tz, tx, Y + 31, tz, "gold_block")
for q in ((1, 1), (-1, 1), (1, -1), (-1, -1)): a.box(tx + q[0] * 4, Y + 1, tz + q[1] * 4, tx + q[0] * 4, Y + 20, tz + q[1] * 4, "gold_block")
a.box(tx, Y + 18, tz, tx, Y + 18, tz, "lamp"); a.box(tx - 4, Y + 18, tz, tx + 4, Y + 18, tz, "dark_beam") ; a.box(tx, Y + 18, tz, tx, Y + 18, tz, "lamp"); a.box(tx - 1, Y + 1, tz - 5, tx + 1, Y + 2, tz - 4, "gold_block")
for k in range(70):
    t, d = r.random() * 6.28, 32 + r.random() * 20; x, z = round(tx + d * np.cos(t)), round(tz + d * np.sin(t))
    if g.town[min(W - 1, x), min(D - 1, z)] and x < W - 6 and abs(x - tx) > 5 and abs(z - tz) > 4 and (a.v[x - 1:x + 2, S + 1:S + 8, z - 1:z + 2] < 2).all(): a.cypress(x, S + 1, z, int(r.integers(9, 15)))

# ---- the lanes: grey houses round square courts, red doors, a bicycle nobody came back for
def court(x, z, w, d, f, k):
    s = rng("hu", k); a.walls(x, S + 1, z, x + w - 1, S + 3, z + d - 1, GR); g.lay((X >= x) & (X < x + w) & (Z >= z) & (Z < z + d), "stone_bricks" if k % 2 else "path_stones")
    for q in (("n", x, z, w, 5), ("s", x, z + d - 5, w, 5), ("w", x, z + 5, 5, d - 10), ("e", x + w - 5, z + 5, 5, d - 10)):
        if q[0] != "n" and s.random() < 0.28 or min(q[3], q[4]) < 4: continue
        X0, Z0, X1, Z1 = q[1], q[2], q[1] + q[3] - 1, q[2] + q[4] - 1; a.box(X0, S + 1, Z0, X1, S + 4, Z1, GR); a.box(X0 + 1, S + 1, Z0 + 1, X1 - 1, S + 4, Z1 - 1, "air"); a.gable(X0, S + 5, Z0, X1, Z1, "roof_slate", GR, "x" if q[3] > q[4] else "z", 0 if q[0] in "we" else 1, 1)
        m = {"n": (X0 + q[3] // 2, Z1), "s": (X0 + q[3] // 2, Z0), "w": (X1, Z0 + q[4] // 2), "e": (X0, Z0 + q[4] // 2)}[q[0]]; a.box(m[0], S + 1, m[1], m[0], S + 2, m[1], "air"); [a.box(m[0] + (e if q[0] in "ns" else 0), S + 2, m[1] + (0 if q[0] in "ns" else e), m[0] + (e if q[0] in "ns" else 0), S + 2, m[1] + (0 if q[0] in "ns" else e), "cottage_window_lit" if s.random() < 0.15 else "timber_frame") for e in (-2, 2)]
    m = {"n": (x + w // 2, z, x + w // 2, z + 4), "s": (x + w // 2, z + d - 5, x + w // 2, z + d - 1), "w": (x, z + d // 2, x + 4, z + d // 2), "e": (x + w - 5, z + d // 2, x + w - 1, z + d // 2)}[f]; a.box(m[0], S + 1, m[1], m[2], S + 3, m[3], "air")
    o = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}[f]; dx, dz = (m[0], m[1]) if f in "nw" else (m[2], m[3]); [a.box(dx + (e if f in "ns" else 0), S + 1, dz + (0 if f in "ns" else e), dx + (e if f in "ns" else 0), S + 3, dz + (0 if f in "ns" else e), RED) for e in (-1, 1)]; a.box(dx - (f in "ns"), S + 4, dz - (f in "we"), dx + (f in "ns"), S + 4, dz + (f in "we"), RED); [a.box(dx + o[0] + (e if f in "ns" else 0), S + 3, dz + o[1] + (0 if f in "ns" else e), dx + o[0] + (e if f in "ns" else 0), S + 3, dz + o[1] + (0 if f in "ns" else e), "paper_lantern") for e in (-1, 1) if s.random() < 0.6]
    if w > 14 and d > 14 and s.random() < 0.8: a.tree(x + w // 2 + 1, S + 1, z + d // 2 + 1, 0.7, "oak_log", ("oak_leaves", "goldleaf_leaves", "cherry_leaves")[k % 3], k)
print("   ", g.lots(9000, 60, (17, 23), (17, 22), court, gap=0) + g.lots(9000, 60, (12, 18), (12, 18), court, gap=0) + g.lots(6000, 60, (11, 13), (11, 13), court, gap=0), "courts")
for k in range(8): (lambda q: stall(a, 206 if k % 2 else 219, S + 1, q, ("awning_red", "awning_blue")[k % 2], "z") if g.walk[208, q] else None)(100 + k * 12)
for k in range(110):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if (a.v[x - 2:x + 3, S + 1:S + 9, z - 2:z + 3] > 1).any() or a.v[x, S, z] != V("grass_block") or out[x, z]: continue
    a.tree(x, S + 1, z, 0.7 + r.random() * 0.5, "oak_log", ("oak_leaves", "goldleaf_leaves")[k % 2], k)
sky = (a.v[:, S + 1:S + 30] < 2).all(axis=1); street_things(a, S, g.road & road & sky, g.walk & sky, 5, 12, 18, 20)
a.swap("stone_bricks", "mossy_bricks", 0.22, 6, 3, (slice(0, W), slice(S - 1, S + 1), slice(0, D))); a.swap("path_stones", "grass_block", 0.10, 5, 4, (slice(0, W), slice(S, S + 1), slice(0, D))); a.swap(M, "worn_marble", 0.15, 5, 8); a.swap(RED, "red_brick_old", 0.06, 5, 9); a.swap(YEL, "moss_block", 0.02, 4, 2); a.vines(0.003, 5, 6, (slice(0, W), slice(S + 1, H), slice(0, D))); a.grow(0.012, 6, (slice(0, W), slice(S, H), slice(0, D)))

p.chest(a, AX - 21, T + 1, 198, "ancient", "vault"); p.chest(a, AX - 3, S + 14, z1 - 4, "ancient", "chest"); p.chest(a, tx + 7, Y + 1, tz, "ancient", "chest"); p.chest(a, AX + 2, HT + 1, 38, "ancient", "crate"); p.chest(a, AX + 9, S + 3, 119, "ancient", "chest"); p.chest(a, AX - 62, S + 2, 143, "ancient", "crate")
p.pad(150, 45, y=98, at=(0, -50)); p.pad(150, 45, y=98, at=(0, 50))
