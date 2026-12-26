"""Stonehenge in high grass, with its ditch, the avenue and the heel stone. Quiet place, one small crate."""
from kit import *

p = Place("earth_stonehenge", "Stonehenge", "earth", lat=51.1789, lon=-1.8262, r=78, kind="ruin",
          text="Nobody remembers who raised the stones. On the longest day the sun still finds the gap.")
W, H = 150, 14
G = 3
a = p.piece("stones", W, H, W, sit="ground", y=-G, base="dirt")
c = W // 2
X, Z = np.arange(W)[:, None] - c, np.arange(W)[None, :] - c
d = np.hypot(X, Z)
n = noise2(W, W, 9, "bank")
gate = np.abs(np.arctan2(Z, X) + 0.87) < 0.13
bank = (np.abs(d - 58) < 3.4 + n * 1.5) & ~gate
ditch = (np.abs(d - 64) < 3 + n) & ~gate
a.v[:, G + 1][bank] = p.num("grass_block")
a.v[:, G + 2][bank & (np.abs(d - 58) < 1.8) & (n > 0.35)] = p.num("grass_block")
a.v[:, G][ditch] = 1
a.v[:, G - 1][ditch] = p.num("grass_block")
r = rng("henge")


def stone(ang, rad, wide, thick, tall, lean=0.0, m="grey_ashlar"):
    """One rough upright, turned to face the middle."""
    cx, cz, u = c + math.cos(ang) * rad, c + math.sin(ang) * rad, (-math.sin(ang), math.cos(ang))
    for y in range(-1, tall):
        k = 1 - 0.12 * (y / tall)
        ox, oz = math.cos(ang) * lean * y, math.sin(ang) * lean * y
        q, w = (X + c - cx - ox) * u[0] + (Z + c - cz - oz) * u[1], (X + c - cx - ox) * u[1] - (Z + c - cz - oz) * u[0]
        a.v[:, G + 1 + y][(np.abs(q) <= wide * k / 2) & (np.abs(w) <= thick / 2)] = p.num(m)


R, N = 25, 30
up = [k for k in range(N) if k not in (3, 7, 8, 12, 13, 14, 17, 21, 22)]
for k in up: stone(k / N * 6.2832, R, 3.6, 2.4, 7 + (k * 7 % 3 == 0), 0.03 if k % 5 == 0 else 0)
for k in up:  # lintels where both neighbours still stand
    if (k + 1) % N in up and k not in (0, 10, 19, 25):
        for t in np.linspace(k, k + 1, 9): stone_at = t / N * 6.2832; a.box(int(c + math.cos(stone_at) * R - 1), G + 9, int(c + math.sin(stone_at) * R - 1), int(c + math.cos(stone_at) * R + 1), G + 10, int(c + math.sin(stone_at) * R + 1), "grey_ashlar")
for k, t in enumerate([0.55, 1.6, 2.6, 3.7, 4.75]):  # five great trilithons in a horseshoe
    if k == 3: stone(t - 0.17, 14, 4.2, 3, 5); continue
    for s in (-0.17, 0.17): stone(t + s, 14, 4.0, 3, 10)
    for q in np.linspace(-0.26, 0.26, 7): x, z = c + math.cos(t + q) * 14, c + math.sin(t + q) * 14; a.box(int(x - 1), G + 11, int(z - 1), int(x + 1), G + 12 - (k == 1), int(z + 1), "mossy_ashlar")
for k in range(24): stone(k / 24 * 6.2832 + 0.1, 19.5, 1.6, 1.4, int(r.integers(1, 4)), 0, "stone")
for x, z, w, q in [(c - 32, c + 6, 9, 3), (c + 8, c + 30, 3, 8), (c - 12, c - 24, 8, 3), (c + 22, c - 3, 4, 7), (c - 4, c + 2, 6, 3), (c + 30, c + 16, 6, 3)]:
    a.box(x, G + 1, z, x + w, G + 2, z + q, "mossy_ashlar")
a.box(c - 2, G + 1, c + 9, c + 3, G + 1, c + 11, "stone")
hx, hz = c + math.cos(-0.87) * 70, c + math.sin(-0.87) * 70
for y in range(1, 7): a.box(int(hx - 2 + y // 3), G + y, int(hz - 1), int(hx + 1 + y // 3), G + y, int(hz + 1), "mossy_ashlar")
a.swap("grey_ashlar", "mossy_ashlar", 0.24, 4, 1)
a.swap("grey_ashlar", "stone", 0.2, 5, 2)
path = (np.abs(X * math.sin(-0.87) - Z * math.cos(-0.87)) < 2.2 + n) & (d > 30) & (X > 0) & (Z < 0)
a.v[:, G][path & (a.v[:, G] == 0) & (noise2(W, W, 3, "path") > 0.35)] = p.num("gravel")
a.turf(G, 80, "grass_block", plants=("tall_grass",) * 9 + ("wildflower", "fern", "fern"), share=0.24)
for k, (x, z) in enumerate([(10, 118), (18, 126), (132, 120), (126, 14)]): a.tree(x, G + 1, z, 1.1 + 0.2 * (k % 3), seed=k)
p.chest(a, c - 6, G + 1, c + 4, "ruin_common", "crate")
p.pad(82, 60, flags="keep_plants")
