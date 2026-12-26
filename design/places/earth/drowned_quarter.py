"""The Drowned Quarter: the harbour side of an old city that slid under the sea off Alexandria. The foot of a great
lighthouse still stands out of the waves with a dry stair inside. Below lie an avenue of sphinxes, a temple with air caught
under its roof, houses with picture floors and a harbour wall. Somebody was busy lifting a stone queen out of the water."""
from kit import *

p = Place("earth_drowned_quarter", "The Drowned Quarter", "earth", lat=31.47, lon=29.9, r=106, kind="ruin", loot="ancient", lights=6,
          text="Slate on the raft: 41 lifted, one to go. She does not want to leave.")
W, D, G, DEEP = 196, 190, 9, 19   # G: the lowest sea floor. The surface lies DEEP above it
SURF = G + DEEP; H = SURF + 36
a = p.piece("bay", W, H, D, sit="sea", y=-SURF, base="stone")
V = p.num
r = rng("drowned")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
cx, cz = W / 2, D / 2
R = np.sqrt((X - cx) ** 2 + ((Z - cz) * 1.04) ** 2)
n1, n2_ = noise2(W, D, 24, "dq"), noise2(W, D, 6, "dq2")
g = G + np.clip((R - 52) / 4.0, 0, 10) + (n1 - 0.5) * 3 + (n2_ - 0.5) * 1.3
g = np.where(R > 84, G + 10 + (g - G - 10) * np.clip((94 - R) / 10, 0, 1), g)
flat = np.zeros((W, D), bool); used = np.zeros((W, D), bool)
def level(x0, z0, x1, z1, y, soft=5):
    """Even sea floor for a building, running out softly into the sand around it."""
    global g
    d = np.maximum(np.maximum(x0 - X, X - x1), np.maximum(z0 - Z, Z - z1)); k = np.clip(1 - d / soft, 0, 1); g = g * (1 - k) + y * k
    used[max(0, x0):x1 + 1, max(0, z0):z1 + 1] = True
LX, LZ = 46, 44            # lighthouse
TX, TZ = 134, 92           # temple
level(LX - 16, LZ - 16, LX + 16, LZ + 16, G + 1, 8); level(TX - 24, TZ - 17, TX + 26, TZ + 17, G, 8); level(62, 118, 124, 156, G + 2, 8)
def along(x0, z0, x1, z1):
    L = math.hypot(x1 - x0, z1 - z0); ux, uz = (x1 - x0) / L, (z1 - z0) / L
    return (X - x0) * ux + (Z - z0) * uz, (X - x0) * -uz + (Z - z0) * ux, L
al, ac, AL = along(LX + 14, LZ + 13, TX - 26, TZ)          # the avenue
way = (al > -3) & (al < AL + 4) & (np.abs(ac) < 6.5); g = np.where(way, G + (g - G) * 0.12, g); used |= way
g = np.round(g).astype(int); disc = R < 92 + n2_ * 4
top = np.where(n2_ > 0.66, V("shell_sand"), np.where(n1 > 0.66, V("gravel"), np.where(n1 < 0.34, V("white_sand"), V("sand")))).astype(np.uint8)
for y in range(SURF): a.v[:, y][disc & (g >= y)] = V("sandstone" if y < 5 else "sand"); a.v[:, y][disc & (g < y)] = V("water")
ix, iz = np.nonzero(disc); a.v[ix, g[ix, iz], iz] = top[ix, iz]
WA = V("water"); gy = lambda x, z: int(g[int(x), int(z)])
def wet(x0, y0, z0, x1, y1, z1): a.box(x0, y0, z0, x1, y1, z1, "water"); 
def dry(x, y, z, name):
    if y >= SURF and name == "water": name = "air"
    a.box(x, y, z, x, y, z, name)
stone = lambda x, y, z, s=0: ["limestone_block", "worn_limestone", "limestone_block", "travertine", "worn_travertine", "worn_limestone", "barnacle_rock"][int((x * 7 + y * 13 + z * 5 + (x // 3) * (z // 2) + s) % 7)]


def block(x0, y0, z0, x1, y1, z1, f=None, chance=1.0):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                if chance >= 1 or r.random() < chance: a.v[x, y, z] = V(f if isinstance(f, str) else stone(x, y, z))


# ---- the avenue: worn paving, sphinxes facing one another, columns of which half stand
for x, z in zip(*np.nonzero(way & disc)):
    q = abs(ac[x, z])
    if n2_[x, z] < 0.74: a.v[x, gy(x, z), z] = V("worn_marble" if q > 5.4 else ("mosaic_gold" if q < 0.8 and (int(al[x, z]) // 3) % 2 == 0 else stone(x, 0, z)))
def column(x, z, y, h, rr=1.5, m="white_marble", cap=True):
    a.cyl(x, y, z, rr + 0.8, y, "worn_marble")
    for k in range(1, h + 1): a.cyl(x, y + k, z, rr, y + k, m if (k * 7 + x) % 5 else "worn_marble")
    if cap: a.cyl(x, y + h + 1, z, rr + 0.5, y + h + 1, "mosaic_gold" if m == "white_marble" else "worn_marble"); a.box(x - 2, y + h + 2, z - 2, x + 2, y + h + 2, z + 2, "white_marble")
def sphinx(x, z, y, s, m="worn_limestone", head=True):
    """A lying lion with a human head, 9 long, looking along s * z."""
    a.box(x - 2, y, z - 5, x + 2, y, z + 5, "limestone_block")
    a.box(x - 1, y + 1, z - 3, x + 1, y + 3, z + 3, m); a.box(x - 2, y + 1, z - 4 * s - (0 if s > 0 else 0), x + 2, y + 2, z - 3 * s, m) if s < 0 else a.box(x - 2, y + 1, z - 4, x + 2, y + 2, z - 3, m)
    for u in (-2, 2): a.box(x + u, y + 1, min(z + 3 * s, z + 5 * s), x + u, y + 1, max(z + 3 * s, z + 5 * s), m)
    if head:
        a.box(x - 1, y + 4, min(z + 2 * s, z + 4 * s), x + 1, y + 6, max(z + 2 * s, z + 4 * s), m); a.box(x - 2, y + 3, min(z + 2 * s, z + 3 * s), x + 2, y + 6, max(z + 2 * s, z + 3 * s), "mosaic_blue"); a.box(x - 1, y + 6, z + 3 * s, x + 1, y + 6, z + 3 * s, "mosaic_gold")
    else: a.box(x + 3, y, z + 6 * s, x + 5, y + 2, z + 6 * s + 1, m)
ux, uz = math.cos(math.atan2(TZ - LZ - 13, TX - 26 - LX - 14)), math.sin(math.atan2(TZ - LZ - 13, TX - 26 - LX - 14))
for k in range(8):
    t = 5 + k * 8.4
    for s in (-1, 1):
        x, z = int(round(LX + 14 + ux * t - uz * s * 10)), int(round(LZ + 13 + uz * t + ux * s * 10)); y = gy(x, z)
        used[x - 4:x + 5, z - 6:z + 7] = True
        if k % 2 == 0:
            if (k, s) != (4, 1): sphinx(x, z, y, -s, head=(k * 3 + s) % 5 != 0)
        else:
            h = [13, 6, 16, 3, 13, 20, 9, 13][(k * 2 + (s > 0)) % 8]; column(x, z, y, h, cap=h >= 13)
            if h < 9:
                an = r.random() * 6.28
                a.line((x + 3 * math.cos(an), y + 2, z + 3 * math.sin(an)), (x + 12 * math.cos(an), y + 1.5, z + 12 * math.sin(an)), "white_marble", 1.5)
# ---- the temple: a platform, two rows of columns all round, half its roof, two seated giants by the door, trapped air at the back
y0 = G + 3
for k in range(3): block(TX - 22 + k, G + k + 1, TZ - 15 + k, TX + 24 - k, G + k + 1, TZ + 15 - k)
for x in range(TX - 19, TX + 23):
    for z in range(TZ - 12, TZ + 13):
        a.v[x, y0, z] = V("checker_tiles" if abs(z - TZ) < 3 and x < TX + 6 else ("mosaic_blue" if (x + z) % 7 == 0 else "worn_marble"))
tops = {}
for x in range(TX - 17, TX + 22, 6):
    for z in (TZ - 11, TZ + 11): tops[x, z] = [10, 10, 10, 4, 10, 10, 7][(x // 6 + (z > TZ) * 3) % 7] if x < TX + 1 else 10
for z in (TZ - 5, TZ + 5): tops[TX - 17, z] = 10; tops[TX - 9, z] = 10; tops[TX - 3, z] = 10 if z > TZ else 5
for (x, z), h in tops.items(): column(x, z, y0, h, 1.3, "rose_sandstone" if abs(z - TZ) == 5 else "white_marble", h == 10)
ry = y0 + 13
for x in range(TX - 19, TX + 25):
    for z in range(TZ - 13, TZ + 14):
        e = abs(z - TZ) > 9
        if (x > TX - 1) or (e and n2_[x, z] < 0.62) or (x < TX - 13 and n1[x, z] < 0.6):
            for q in range(2 if not e else 3): a.v[x, ry + q, z] = V(stone(x, q, z) if q < 2 else "mosaic_gold" if x % 4 < 2 else "mosaic_blue")
# sanctuary: a closed room, a way in under water through the front, a dry gallery above with air under the roof
sx0, sx1 = TX + 3, TX + 20
a.walls(sx0, y0 + 1, TZ - 9, sx1, ry, TZ + 9, "limestone_block", 1); a.walls(sx0 + 1, y0 + 1, TZ - 8, sx1 - 1, ry - 1, TZ + 8, "rose_carving", 1)
wet(sx0 + 2, y0 + 1, TZ - 7, sx1 - 2, y0 + 5, TZ + 7); a.box(sx0 + 2, y0 + 6, TZ - 7, sx1 - 2, ry - 1, TZ + 7, "air")
wet(sx0, y0 + 1, TZ - 2, sx0 + 1, y0 + 4, TZ + 2); a.box(sx0 - 1, y0 + 5, TZ - 3, sx0 - 1, y0 + 5, TZ + 3, "mosaic_gold")
a.box(sx1 - 7, y0 + 1, TZ - 7, sx1 - 2, y0 + 5, TZ + 7, "limestone_block"); a.box(sx1 - 7, y0 + 5, TZ - 7, sx1 - 2, y0 + 5, TZ + 7, "checker_tiles")
for k in range(4): a.box(sx1 - 8 - k, y0 + 1, TZ - 2, sx1 - 8 - k, y0 + 5 - k, TZ + 2, "worn_marble")
a.box(sx1 - 3, y0 + 6, TZ - 1, sx1 - 2, y0 + 6, TZ + 1, "black_marble"); a.dome(sx1 - 2, y0 + 9, TZ, 2, "gold_block"); a.box(sx1 - 2, y0 + 7, TZ - 3, sx1 - 2, y0 + 11, TZ - 3, "mosaic_blue"); a.box(sx1 - 2, y0 + 7, TZ + 3, sx1 - 2, y0 + 11, TZ + 3, "mosaic_blue")
for z in (-6, 6): a.box(sx1 - 3, y0 + 6, TZ + z, sx1 - 3, y0 + 7, TZ + z, "bronze_block"); a.box(sx1 - 3, y0 + 8, TZ + z, sx1 - 3, y0 + 8, TZ + z, "torch"); a.box(sx0 + 3, ry - 1, TZ + z, sx0 + 3, ry - 1, TZ + z, "glow_moss_block")
for z in (-4, 0, 4): a.box(sx0 + 5, ry - 1, TZ + z, sx0 + 5, ry - 1, TZ + z, "glow_moss_block")
p.chest(a, sx1 - 4, y0 + 6, TZ + 4, "ancient", "chest")
# seated giants: one whole, one that has lost its head
def giant(x, z, y, head=True, m="granite", hx=None):
    a.box(x - 3, y, z - 4, x + 5, y + 1, z + 4, "black_marble"); a.box(x - 2, y + 2, z - 3, x + 1, y + 6, z + 3, m); a.box(x - 3, y + 2, z - 3, x - 2, y + 11, z + 3, "black_marble")
    for s in (-2, 2): a.box(x + 2, y + 6, z + s - 1, x + 4, y + 7, z + s, m); a.box(x + 4, y + 2, z + s - 1, x + 4, y + 7, z + s, m); a.box(x + 5, y + 2, z + s - 1, x + 5, y + 2, z + s, m)
    a.box(x - 1, y + 7, z - 3, x + 1, y + 12, z + 3, m); a.box(x + 1, y + 11, z - 2, x + 1, y + 12, z + 2, "mosaic_gold")
    for s in (-4, 4): a.box(x - 1, y + 8, z + s, x + 1, y + 12, z + s, m); a.box(x + 1, y + 8, z + s, x + 4, y + 8, z + s, m)
    if head: a.box(x - 1, y + 13, z - 1, x + 1, y + 16, z + 1, m); a.box(x - 1, y + 13, z - 2, x, y + 17, z + 2, "mosaic_blue"); a.box(x - 1, y + 17, z - 1, x + 1, y + 19, z + 1, "mosaic_gold"); a.box(x + 2, y + 14, z, x + 2, y + 14, z, m)
def face_west(fn, x, z, y, **k):
    t = Piece(p, "t", 24, 30, 24, None, "ground", 0, None, None); global a; keep = a; a = t; fn(12, 12, 0, **k); a = keep
    a.paste(t.v[::-1], x - 11, y, z - 12)
face_west(giant, TX - 26, TZ - 12, G + 1); face_west(giant, TX - 26, TZ + 12, G + 1, head=False)
for q in range(4): a.cyl(TX - 38 + q, gy(TX - 38, TZ + 20) + 2, TZ + 20, 2.4, gy(TX - 38, TZ + 20) + 3, "granite") if q == 0 else None
a.box(TX - 40, G + 1, TZ + 17, TX - 37, G + 3, TZ + 20, "granite"); a.box(TX - 41, G + 1, TZ + 16, TX - 40, G + 4, TZ + 21, "mosaic_blue"); a.box(TX - 36, G + 2, TZ + 18, TX - 36, G + 2, TZ + 19, "mosaic_gold")
used[TX - 44:TX - 20, TZ - 20:TZ + 24] = True
# ---- the lighthouse: a great square foot in the water, its middle storey broken off, a dry stair inside down to the lamp room that fell in
for y in range(G - 2, SURF + 13):
    t = (y - G) / (DEEP + 12); half = int(round(14 - 2.4 * t))
    for x in range(LX - half, LX + half + 1):
        for z in range(LZ - half, LZ + half + 1):
            e = max(abs(x - LX), abs(z - LZ))
            if e < half - 3: continue
            hi = SURF + 6 + n2_[x, z] * 9 - max(0, (x - LX) + (z - LZ)) * 0.45
            if y > hi: continue
            c = y in (G + 10, SURF + 1, SURF + 2) and e == half
            a.v[x, y, z] = V(("mosaic_blue" if (x + z) % 3 else "mosaic_gold") if c and y != SURF + 2 else ("white_marble" if e == half and (x * z) % 9 < 6 else stone(x, y, z)))
iw = 9
a.box(LX - iw, G + 1, LZ - iw, LX + iw, SURF + 14, LZ + iw, "air"); block(LX - iw, G, LZ - iw, LX + iw, G, LZ + iw, "worn_marble")
for y in range(G - 2, SURF + 13):   # the hollow stays inside the walls, whatever the slope
    for x in range(LX - iw - 1, LX + iw + 2):
        for z in (LZ - iw - 1, LZ + iw + 1):
            if y < SURF + 5 and a.v[x, y, z] in (WA, 1, 0): a.v[x, y, z] = V("limestone_block")
    for z in range(LZ - iw - 1, LZ + iw + 2):
        for x in (LX - iw - 1, LX + iw + 1):
            if y < SURF + 5 and a.v[x, y, z] in (WA, 1, 0): a.v[x, y, z] = V("limestone_block")
# a broad stair round the inner walls from the door at the waterline to the floor
x, z, y = LX + iw, LZ + iw, SURF + 1; path = []
side = [(-1, 0), (0, -1), (1, 0), (0, 1)]; k = 0; cur = (LX + iw - 1, LZ + iw - 1)
u, w = cur; d = 0
while y > G:
    path.append((u, y, w)); nu, nw = u + side[d][0], w + side[d][1]
    if max(abs(nu - LX), abs(nw - LZ)) > iw - 1: d = (d + 1) % 4; nu, nw = u + side[d][0], w + side[d][1]
    u, w = nu, nw; y -= 1 if len(path) > 2 and len(path) % 2 else 0
for u, y, w in path:
    for q in range(-1, 2):
        for t in range(-1, 2):
            if a.v[u + q, y, w + t] == 1 and max(abs(u + q - LX), abs(w + t - LZ)) <= iw: a.v[u + q, y, w + t] = V("worn_travertine")
    a.box(u - 1, y + 1, w - 1, u + 1, y + 3, w + 1, "air")
for u, y, w in path[::-1]:
    for q in range(-1, 2):
        for t in range(-1, 2):
            if max(abs(u + q - LX), abs(w + t - LZ)) <= iw and a.v[u + q, y, w + t] == 1 and (q == 0 or t == 0): a.v[u + q, y, w + t] = V("travertine")
# the door: in the lee, a landing with steps into the sea
half = 12
a.box(LX + iw - 2, SURF + 2, LZ + iw - 2, LX + iw, SURF + 5, LZ + iw, "air"); a.box(LX + iw - 2, SURF + 1, LZ + iw - 2, LX + iw, SURF + 1, LZ + iw, "worn_marble")
a.box(LX + iw - 2, SURF + 2, LZ + iw + 1, LX + iw, SURF + 5, LZ + half + 3, "air"); a.box(LX + iw - 5, SURF - 2, LZ + iw + 1, LX + iw + 2, SURF + 1, LZ + half + 3, "worn_limestone")
a.box(LX + iw - 2, SURF + 2, LZ + iw + 1, LX + iw, SURF + 5, LZ + half + 3, "air")
for k in range(5): a.box(LX + iw - 2, SURF - 3, LZ + half + 4 + k, LX + iw, SURF + 1 - k, LZ + half + 4 + k, "worn_marble") if k < 3 else None
for k in range(3): a.box(LX + iw - 2, SURF + 2 - k, LZ + half + 4 + k, LX + iw, SURF + 6, LZ + half + 4 + k, "air")
# in the well: the great bronze mirror, fallen, and lamps somebody hung up
s, SX, SY, SZ = a.near(LX, G + 6, LZ, 6); q = np.sqrt((SX - LX) ** 2 + (SY - G - 6) ** 2 + (SZ - LZ) ** 2); pl = (SX - LX) * 0.5 + (SY - G - 6) * 0.75 + (SZ - LZ) * 0.2
m = (q <= 5.4) & (np.abs(pl) < 0.75); v = a.v[s]; v[m] = V("gold_block"); v[m & (q > 4.4)] = V("bronze_block")
a.box(LX + 3, G + 1, LZ - 1, LX + 5, G + 2, LZ + 1, "worn_limestone"); a.box(LX - 4, G + 1, LZ + 2, LX - 3, G + 1, LZ + 4, "worn_marble")
for u, w in ((-7, -7), (7, -7), (-7, 7)): a.box(LX + u, G + 1, LZ + w, LX + u, G + 1, LZ + w, "crate"); a.box(LX + u, G + 2, LZ + w, LX + u, G + 2, LZ + w, "lantern")
for y in range(G + 6, SURF + 2, 7):
    for u, w in ((0, -iw), (-iw, 0), (iw, 0), (0, iw)): a.box(LX + u, y, LZ + w, LX + u, y, LZ + w, "lantern") if a.v[LX + u, y, LZ + w] == 1 else None
p.chest(a, LX - 2, G + 1, LZ - 6, "ancient", "vault")
used[LX - 18:LX + 19, LZ - 18:LZ + 26] = True
# where the tower fell: drums and corner stones in a long line south
for k in range(9):
    x, z = LX - 6 + int(r.integers(-4, 5)) + k * 2, LZ + 28 + k * 9
    if z > D - 20: break
    y = gy(x, z); w = int(r.integers(3, 6)); hgt = int(r.integers(3, 7))
    block(x - w, y - 1, z - w + 1, x + w, y + hgt, z + w - 1, None, 0.94); wet(x - w + 2, y + 1, z - w + 2, x + w - 2, y + hgt, z + w - 2) if w > 3 else None
    used[max(0, x - w - 1):x + w + 2, z - w - 1:z + w + 2] = True
# ---- the house quarter: rooms without roofs, picture floors, doorways one can swim through
q0 = G + 2
pics = [("mosaic_blue", "mosaic_gold"), ("checker_tiles", "red_sandstone"), ("mosaic_gold", "white_marble"), ("terracotta_tiles", "mosaic_blue"), ("white_marble", "black_marble")]
for i, (x0, z0, w, d) in enumerate(((64, 120, 15, 13), (82, 119, 11, 16), (96, 121, 17, 12), (65, 137, 12, 15), (81, 139, 19, 14), (103, 137, 14, 16))):
    c0, c1 = pics[i % 5]; mx, mz = x0 + w / 2, z0 + d / 2
    for x in range(x0, x0 + w + 1):
        for z in range(z0, z0 + d + 1):
            e = x in (x0, x0 + w) or z in (z0, z0 + d); qd = math.hypot(x - mx, (z - mz) * w / d)
            if e:
                hh = int(2 + n2_[x, z] * 7 - (x * 3 + z) % 3 * 0.6)
                if abs(x - mx) < 1.6 and z == z0 + d or abs(z - mz) < 1.6 and x == x0: hh = 0
                for y in range(q0, q0 + hh + 1): a.v[x, y, z] = V("plaster_rose" if y == q0 + 1 and i % 2 else stone(x, y, z, i))
            else: a.v[x, q0, z] = V(c1 if int(qd) in (2, 5) or i == 4 and (x + z) % 4 == 0 else (c0 if qd < 6.6 else "worn_marble")) if n2_[x, z] < 0.72 else V("sand")
    for _ in range(3): x, z = int(r.integers(x0 + 2, x0 + w - 1)), int(r.integers(z0 + 2, z0 + d - 1)); a.v[x, q0 + 1, z] = V(["terracotta", "red_clay", "worn_marble"][int(r.integers(0, 3))])
p.chest(a, 108, q0 + 1, 149, "ancient", "crate")
# ---- the harbour: a mole of great blocks in the east that still breaks the waves, bollards, and a grain ship beside it
for z in range(22, 74):
    x = 158 + int(round(5 * math.sin(z / 17))); 
    for u in range(-4, 5):
        hh = SURF + (0 if n2_[x + u, z] < 0.55 else -2 - int(n2_[x + u, z] * 5)) - (1 if abs(u) == 4 else 0)
        for y in range(gy(x + u, z) - 1, min(hh, SURF) + 1): a.v[x + u, y, z] = V(stone(x + u, y, z) if y < SURF else ("worn_limestone" if (x + u + z) % 3 else "sea_moss_rock"))
    used[x - 6:x + 7, z] = True
    if z % 13 == 6: a.box(x - 3, SURF, z, x - 3, SURF + 1, z, "worn_marble")
bx, bz = 134, 40
for k in range(40):
    t = k / 39; hw = int(round(5.2 * min(1, (t + 0.1) * 3.4) * min(1, (1.03 - t) * 3.4) ** 0.7)); x = bx - 20 + k; y = gy(bx, bz) - 1
    for h in range(8):
        w = hw - max(0, 2 - h) + (1 if h > 6 else 0)
        if w < 0: continue
        for s in (-1, 1):
            if (k * 5 + h * 11) % 13 > (1 if h < 5 else 5): a.v[x, y + h, bz + s * w + (h > 5)] = V("driftwood" if h % 3 else "dark_beam")
        if h == 0: a.box(x, y, bz - w, x, y, bz + w, "dark_beam")
    used[x, bz - 8:bz + 9] = True
    if 8 < k < 32 and k % 2 == 0:
        for w in range(-3, 4):
            if r.random() < 0.55: a.v[x, y + 1 + int(r.random() < 0.3), bz + w] = V("terracotta")
a.line((bx + 2, gy(bx, bz), bz), (bx - 6, gy(bx, bz) + 15, bz - 3), "dark_beam", 0.7)
p.chest(a, bx + 14, gy(bx, bz) + 1, bz, "shipwreck", "chest"); a.v[bx + 14, gy(bx, bz) + 2, bz] = WA; a.box(bx + 13, gy(bx, bz), bz - 1, bx + 15, gy(bx, bz), bz + 1, "driftwood")
# ---- the raft of the people who came to dig: deck, tent, compressor, crane, and the stone queen on its hook, half out of the water
fx, fz = 92, 78; dk = SURF
a.box(fx - 13, dk - 1, fz - 8, fx + 13, dk - 1, fz + 8, "container_blue"); a.box(fx - 13, dk, fz - 8, fx + 13, dk, fz + 8, "oak_planks"); a.box(fx + 2, dk - 1, fz - 3, fx + 8, dk, fz + 3, "water"); a.box(fx + 2, dk, fz - 3, fx + 8, dk, fz + 3, "air")
a.box(fx + 1, dk, fz - 4, fx + 9, dk, fz - 4, "hazard_stripe"); a.box(fx + 1, dk, fz + 4, fx + 9, dk, fz + 4, "hazard_stripe")
for x in range(fx - 12, fx - 4):   # tent
    for z in range(fz - 7, fz + 1): 
        h = 5 - abs(z - (fz - 3))
        if h >= 1: a.v[x, dk + h, z] = V("yellow_concrete" if x % 3 else "orange_concrete")
for x in (fx - 12,): a.box(x, dk + 1, fz - 5, x, dk + 3, fz - 2, "yellow_concrete")
a.put(fx - 10, dk + 1, fz - 4, "bed", "w"); a.put(fx - 7, dk + 1, fz - 5, "oak_table")
a.box(fx - 6, dk + 1, fz - 3, fx - 6, dk + 1, fz - 3, "lantern")
for x, m in ((fx - 11, "crate"), (fx - 10, "crate"), (fx - 8, "barrel"), (fx - 5, "crate")): a.box(x, dk + 1, fz + 6, x, dk + 1, fz + 6, m)
a.box(fx - 11, dk + 2, fz + 6, fx - 11, dk + 2, fz + 6, "crate"); a.box(fx - 3, dk + 1, fz + 6, fx - 1, dk + 2, fz + 7, "container_red"); a.box(fx - 2, dk + 3, fz + 7, fx - 2, dk + 4, fz + 7, "black_iron")
for x in (fx - 10, fx - 8): a.box(x, dk + 1, fz + 3, x, dk + 1, fz + 3, "worn_marble")
p.chest(a, fx - 10, dk + 1, fz + 1, "science", "chest")
a.box(fx + 11, dk + 1, fz - 1, fx + 12, dk + 10, fz + 1, "bridge_red"); a.line((fx + 11, dk + 11, fz), (fx + 5, dk + 16, fz), "bridge_red", 0.8); a.box(fx + 12, dk + 11, fz, fx + 13, dk + 12, fz, "steel_block")
qh = dk - 6                         # the queen: 14 tall, turning slowly on her rope
qx, qz = fx + 5, fz
a.box(qx, qh + 14, qz, qx, dk + 15, qz, "black_iron")
a.box(qx - 1, qh, qz - 1, qx + 1, qh + 4, qz + 1, "black_marble"); a.box(qx - 1, qh + 5, qz - 2, qx + 1, qh + 8, qz + 2, "black_marble"); a.box(qx - 1, qh + 2, qz - 2, qx - 1, qh + 7, qz + 2, "black_marble")
a.box(qx - 1, qh + 9, qz - 1, qx, qh + 11, qz + 1, "black_marble"); a.box(qx + 1, qh + 9, qz - 1, qx + 1, qh + 11, qz - 1, "mosaic_blue"); a.box(qx + 1, qh + 9, qz + 1, qx + 1, qh + 11, qz + 1, "mosaic_blue"); a.box(qx - 1, qh + 12, qz - 1, qx + 1, qh + 12, qz + 1, "gold_block"); a.box(qx, qh + 13, qz, qx, qh + 13, qz, "gold_block")
a.box(qx + 1, qh + 8, qz - 1, qx + 1, qh + 8, qz + 1, "gold_block"); a.box(qx - 1, qh + 3, qz - 1, qx + 1, qh + 3, qz + 1, "gold_block")
for t in range(3): a.box(fx - 14 - t, dk - t, fz + 3, fx - 14 - t, dk - t, fz + 5, "metal_grate")   # steps into the water
for x, z in ((fx - 12, fz - 8), (fx + 12, fz + 8)):          # anchor ropes
    a.line((x, dk - 2, z), (x + (8 if x > fx else -8), gy(x, z), z + (10 if z > fz else -10)), "driftwood", 0.4)
for x, z in ((fx - 13, fz - 8), (fx - 13, fz + 8), (fx + 13, fz - 8)): a.box(x, dk + 1, z, x, dk + 3, z, "white_steel"); a.box(x, dk + 4, z, x, dk + 4, z, "street_lantern")
# her empty place below, with a measuring grid of yellow poles
for x in range(fx - 2, fx + 13, 5):
    for z in range(fz - 6, fz + 9, 5): 
        if not way[x, z]: a.box(x, gy(x, z) + 1, z, x, gy(x, z) + 2, z, "container_yellow")
# ---- obelisks: one stands out of the sea, one lies in three pieces
ox, oz = 118, 58
for y in range(gy(ox, oz), SURF + 9): q = 2 if y < SURF - 6 else 1; a.box(ox - q, y, oz - q, ox + q, y, oz + q, "rose_carving" if y % 5 == 0 else "rose_sandstone")
a.box(ox, SURF + 9, oz, ox, SURF + 10, oz, "gold_block")
for k, (x, z) in enumerate(((30, 88), (24, 98), (30, 110))): y = gy(x, z); a.line((x - 3, y + 2, z - 4), (x + 3, y + 1, z + 4), "rose_sandstone", 1.7)
# ---- time and the sea: weed, coral, sponges, sand over the corners
kinds = ["coral_block", "yellow_coral", "red_coral", "orange_coral", "sponge", "pale_coral", "white_coral"]
for k in range(120):
    x, z = int(r.integers(8, W - 8)), int(r.integers(8, D - 8))
    if used[x, z] or not disc[x, z]: continue
    q = 1.0 + r.random() * 1.9; s, SX, SY, SZ = a.near(x, gy(x, z), z, q + 1); f = ((SX - x) / q) ** 2 + ((SY - gy(x, z)) / q) ** 2 + ((SZ - z) / q) ** 2 + (((SX * 5 + SY * 3 + SZ * 7) % 4) - 1.5) * 0.12 <= 1
    a.v[s][f & (a.v[s] == WA)] = V(kinds[int(r.integers(0, 7))])
soft = ["sand", "shell_sand", "white_sand", "gravel", "worn_marble", "worn_limestone", "travertine", "barnacle_rock"]; softn = [V(q) for q in soft]
for k in range(2600):
    x, z = int(r.integers(3, W - 3)), int(r.integers(3, D - 3))
    if not disc[x, z]: continue
    col = a.v[x, :SURF, z]; y = SURF - 1
    if col[y] != WA: continue
    while y > 0 and col[y - 1] == WA: y -= 1
    if col[y - 1] not in softn or y >= SURF - 2: continue
    q = r.random()
    if n1[x, z] > 0.6 and q < 0.5 and not used[x, z]:
        for j in range(int(r.integers(3, 9))):
            if y + j < SURF - 2: a.v[x, y + j, z] = V("kelp")
        a.v[x, min(SURF - 2, y + j), z] = V("kelp_tip")
    elif q < 0.8 or not used[x, z]: a.v[x, y, z] = V(["seaweed", "sea_grass", "sea_grass", "pink_fan", "anemone", "gold_fan"][int(r.integers(0, 6))])
for k in range(22):
    b = k * 2.4; x, z = int(cx + math.cos(b) * (20 + k * 2.6)), int(cz + math.sin(b) * (20 + k * 2.6))
    if disc[x, z] and a.v[x, gy(x, z) + 1, z] == WA: a.v[x, gy(x, z) + 1, z] = V("sea_lantern_weed")
p.pad(91, 8, y=97 - DEEP + 10, flags="seabed")
