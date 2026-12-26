"""The Golden Gate at just under half size: red towers, sagging cables, a deck with one span fallen into the strait."""
from kit import *

p = Place("earth_golden_gate", "Golden Gate Bridge", "earth", lat=37.8199, lon=-122.4783, shift=(30, 240), r=300, kind="ruin", loot="city",
          text="The middle of the road is gone. The towers do not seem to have noticed.")
W, D, H = 200, 610, 128
G = 24  # layer of the water surface
a = p.piece("bridge", W, H, D, sit="sea", y=-G - 1, base="stone")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
r = rng("gg")
cx = 100
# ---- the strait and its two headlands
n1, n2_ = noise2(W, D, 34, "h1"), noise2(W, D, 9, "h2")
shore_n, shore_s = 92 + n1 * 34 - np.abs(X - cx) * 0.15, D - 100 - n1 * 30 + np.abs(X - cx) * 0.12
rise = np.where(Z < D / 2, (shore_n - Z) * 0.62, (Z - shore_s) * 0.42)
land = G + np.minimum(rise + (n2_ - 0.5) * 7 * np.clip(rise / 12, 0, 1), np.where(Z < D / 2, 46 + n1 * 14, 26 + n1 * 12))
floor = np.clip(land, 3 + n1 * 3, 200)
fade = np.clip(np.minimum(np.minimum(X, W - 1 - X) / 22, np.minimum(Z, D - 1 - Z) / 22), 0, 1)  # ease down to the land around
floor = np.where(floor > G + 2, G + 2 + (floor - G - 2) * fade, floor)
h = floor.astype(int)
Y = np.arange(H)[None, :, None]
a.v[Y <= h[:, None, :]] = p.num("stone")
a.v[(Y > h[:, None, :]) & (Y <= G)] = p.num("water")
a.v[(Y > h[:, None, :]) & (Y > G) & (Y < h[:, None, :] + 30)] = 1
sl = np.maximum(np.abs(np.gradient(h.astype(float), axis=0)), np.abs(np.gradient(h.astype(float), axis=1)))
for dy, m in ((0, "grass_block"), (1, "dirt"), (2, "dirt")):
    k = (h > G + 1) & (sl < 1.6)
    xs, zs = np.nonzero(k); a.v[xs, h[xs, zs] - dy, zs] = p.num(m)
k = (h <= G + 1) & (h > G - 5)
xs, zs = np.nonzero(k); a.v[xs, h[xs, zs], zs] = p.num("sand")
red, lat = "bridge_red", "girder_red"
DECK = G + 32
T1, T2 = 160, 450
TOP = G + 98


def tower(z):
    for x in (cx - 11, cx + 8):  # legs step in as they rise
        for k, (y0, y1, g) in enumerate([(4, G + 6, 2), (G + 7, DECK + 6, 1), (DECK + 7, DECK + 34, 0), (DECK + 35, TOP, 0)]):
            a.box(x - g, y0, z - 4 - g, x + 3 + g, y1, z + 4 + g, "old_concrete" if k == 0 else red)
            if k > 1:
                a.box(x + 1, y0, z - 4, x + 2, y1, z - 4, lat); a.box(x + 1, y0, z + 4, x + 2, y1, z + 4, lat)
                if k == 3: a.box(x, y0, z - 4, x + 3, y1, z - 4, "air"); a.box(x, y0, z + 4, x + 3, y1, z + 4, "air")
    a.box(cx - 17, 3, z - 9, cx + 16, G + 3, z + 9, "old_concrete")
    a.box(cx - 15, G + 4, z - 7, cx + 14, G + 5, z + 7, "mossy_concrete")
    for y in (DECK + 14, DECK + 32, DECK + 48, TOP - 4):  # portal beams
        a.box(cx - 8, y, z - 3, cx + 7, y + 5, z + 3, red)
        a.box(cx - 6, y + 1, z - 3, cx + 5, y + 3, z - 3, lat); a.box(cx - 6, y + 1, z + 3, cx + 5, y + 3, z + 3, lat)
        for s in range(3): a.box(cx - 8 + s, y - 3 + s, z - 2, cx - 8 + s, y, z + 2, red); a.box(cx + 7 - s, y - 3 + s, z - 2, cx + 7 - s, y, z + 2, red)
    for k in range(5):  # cross bracing under the road
        a.line((cx - 9, G + 7 + k * 5, z), (cx + 8, G + 12 + k * 5, z), red); a.line((cx + 8, G + 7 + k * 5, z), (cx - 9, G + 12 + k * 5, z), red)
    for x in (cx - 10, cx + 9): a.box(x, TOP + 1, z - 1, x + 1, TOP + 2, z + 1, red); a.box(x, TOP + 3, z, x, TOP + 3, z, "lamp")


# ---- road with a truss below, sagging where the hangers snapped, and the gap
def sag(z): return int(round(-3.4 * math.exp(-((z - 262) / 16.0) ** 2) - 6 * math.exp(-((z - 348) / 13.0) ** 2)))


for z in range(18, D - 18):
    if 270 < z + (r.random() - 0.5) * 7 < 340: continue
    y = DECK + sag(z)
    ragged = 1 if not (258 < z < 352) else int(r.integers(0, 7))
    a.box(cx - 7 + (ragged if z < 300 else 0), y, z, cx + 6 - (ragged if z > 300 else 0), y, z, "asphalt")
    a.box(cx - 1, y, z, cx - 1, y, z, "asphalt_line" if z % 6 < 3 else "asphalt")
    for x in (cx - 9, cx + 8): a.box(x, y, z, x, y, z, "pavement"); a.box(x, y + 1, z, x, y + 1, z, lat if z % 3 else red)
    for x in (cx - 8, cx + 7): a.box(x, y - 4, z, x, y, z, lat); a.box(x, y - 4, z, x, y - 4, z, red); a.box(x, y, z, x, y, z, red)
    if z % 6 == 0: a.box(cx - 8, y - 4, z, cx + 7, y - 4, z, red); a.line((cx - 8, y - 4, z), (cx + 7, y - 4, min(D - 1, z + 6)), red)
    if z % 24 == 0:
        for x in (cx - 8, cx + 7): a.box(x, y + 1, z, x, y + 6, z, red); a.box(x + (1 if x < cx else -1), y + 6, z, x + (1 if x < cx else -1), y + 6, z, "old_steel")
tower(T1); tower(T2)
for z0, z1, y in ((20, 46, 2), (60, 66, 0), (100, 106, 0), (D - 66, D - 60, 0), (D - 106, D - 100, 0)):  # piers of the approaches
    for x in (cx - 7, cx + 4): a.box(x, 4, z0, x + 3, DECK - 5, min(z1, z0 + 6), "old_concrete")
# steel arch over the old fort on the south shore
for k in range(61):
    t = k / 60
    z, y = D - 158 + int(t * 50), G + 8 + int(18 * (1 - (2 * t - 1) ** 2))
    for x in (cx - 8, cx + 7): a.box(x, y, z, x, y + 1, z, red); a.box(x, y + 2, z, x, DECK - 5, z, lat if k % 5 == 0 else "keep") if k % 5 == 0 else None


# ---- main cables and hangers
def cable(z):
    if z < T1: return DECK + 3 + (TOP + 1 - DECK - 3) * ((z - 30) / (T1 - 30)) ** 1.25 if z >= 30 else DECK + 3
    if z > T2: return DECK + 3 + (TOP + 1 - DECK - 3) * ((D - 30 - z) / (D - 30 - T2)) ** 1.25 if z <= D - 30 else DECK + 3
    m = (T1 + T2) / 2
    return DECK + 5 + (TOP - DECK - 4) * ((z - m) / (T2 - m)) ** 2


for x, cut in ((cx - 10, None), (cx + 9, (286, 330))):
    last = None
    for z in range(30, D - 29):
        y = int(round(cable(z)))
        if cut and cut[0] < z < cut[1]: last = None; continue
        a.box(x, min(y, last if last is not None else y), z, x + 1, max(y, last if last is not None else y) + 1, z, red)
        last = y
        deck_y = DECK + sag(z)
        if z % 6 == 3 and y - deck_y > 3:
            if 262 < z < 346: a.box(x, y - int(r.integers(3, 9)), z, x, y, z, "girder_red")  # snapped
            else: a.box(x, deck_y + 1, z, x, y, z, "girder_red")
    if cut:
        for k, z in ((0, cut[0]), (1, cut[1])): y = int(cable(z)); a.box(x, y - 26, z, x, y, z, red)
# ---- the fallen span in the water, lying on its side
for k in range(58):
    z, x, y = 276 + k, cx + 6 + int(k * 0.35), 6 + int(12 * abs(math.sin(k * 0.09)))
    a.box(x - 8, y, z, x + 3, y, z, "asphalt" if k % 9 else "rusty_steel"); a.box(x - 9, y - 1, z, x - 9, y + 3, z, lat); a.box(x + 4, y - 1, z, x + 4, y + 4, z, lat)
    if k % 6 == 0: a.box(x - 9, y + 3, z, x + 4, y + 3, z, red)
for z in (190, 206, 232, 372, 396, 420, 470, 512, 60, 84, 118): a.car(cx - 5 + int(r.integers(0, 8)), DECK + 1 + sag(z), z, "z", ["container_blue", "container_yellow", "rusty_steel", "white_steel"][int(r.integers(0, 4))], z)
a.box(cx - 5, DECK + 1, 214, cx - 3, DECK + 4, 224, "container_yellow"); a.box(cx - 5, DECK + 3, 215, cx - 5, DECK + 3, 223, "office_window"); a.box(cx - 4, DECK + 2, 215, cx - 4, DECK + 3, 223, "air")
# ---- fort on the south shore
fx, fz, fy = cx - 14, D - 146, G + 2
a.box(fx, G - 8, fz, fx + 28, G + 1, fz + 24, "old_concrete")
a.box(fx, fy, fz, fx + 28, fy + 11, fz + 24, "red_brick_old"); a.box(fx + 6, fy, fz + 6, fx + 22, fy + 12, fz + 18, "air")
for k in range(3):
    a.box(fx + 1, fy + k * 4, fz + 1, fx + 5, fy + 2 + k * 4, fz + 23, "air"); a.box(fx + 23, fy + k * 4, fz + 1, fx + 27, fy + 2 + k * 4, fz + 23, "air")
    for z in range(fz + 3, fz + 23, 4): a.box(fx, fy + 1 + k * 4, z, fx, fy + 1 + k * 4, z, "air"); a.box(fx + 5, fy + k * 4, z, fx + 5, fy + 2 + k * 4, z + 1, "air"); a.box(fx + 23, fy + k * 4, z, fx + 23, fy + 2 + k * 4, z + 1, "air")
a.box(fx + 12, fy, fz + 18, fx + 15, fy + 3, fz + 24, "air")
p.chest(a, fx + 3, fy, fz + 3, "military", "chest")
a.swap(red, "rusty_steel", 0.13, 9, 1, (slice(None), slice(DECK - 6, H), slice(None)))
a.swap("asphalt", "moss_block", 0.13, 7, 2, (slice(None), slice(DECK - 8, DECK + 4), slice(None)))
s = (slice(70, 130), slice(DECK - 5, DECK + 3), slice(0, D))
a.vines(0.05, 3, 11, s); a.grow(0.10, 4, s, what=("moss_block",), plants=("tall_grass", "wildflower"))
p.chest(a, cx + 3, TOP + 2, T1, "city", "vault") if False else None
a.box(cx - 8, TOP + 2, T1 - 2, cx + 7, TOP + 2, T1 + 2, "girder_red")
p.chest(a, cx, TOP + 3, T1, "city", "chest")
for y in range(DECK + 1, TOP + 3): a.box(cx - 7, y, T1 + (y % 4) - 1, cx - 7, y, T1 + (y % 4) - 1, "old_steel")  # rungs to climb
# ---- trees and scrub on the headlands
for k in range(150):
    x, z = int(r.integers(4, W - 4)), int(r.integers(4, D - 4))
    if h[x, z] > G + 3 and sl[x, z] < 1.4 and abs(x - cx) > 13:
        if k % 3 == 0: a.pine(x, h[x, z] + 1, z, int(r.integers(7, 14)))
        else: a[x, h[x, z] + 1, z] = ["tall_grass", "fern", "berry_bush", "wildflower"][k % 4]
for x in (-175, 175):
    for z in (-90, 60): p.pad(85, 40, y=84, flags="seabed", at=(x, z))
p.pad(100, 40, y=86, flags="seabed", at=(300, -110))  # the bay behind it
p.pad(95, 50, y=97, at=(0, -290)); p.pad(95, 50, y=97, at=(0, 290))
