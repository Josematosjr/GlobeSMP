"""Easter Island: rows of great stone heads on their platforms, a quarry where some were never finished, a few boat-shaped houses."""
from kit import *

p = Place("earth_easter_island", "Easter Island", "earth", lat=-27.12, lon=-109.35, r=78, kind="ruin", shift=(-6, 10),
          text="They look inland, as if they were waiting for somebody to come home.")
W, D, H, G = 150, 84, 34, 5
a = p.piece("island", W, H, D, sit="sea", y=-G + 2, base="stone")
V = p.num
r = rng("moai")
X, Z = np.arange(W)[:, None] + 0.0, np.arange(D)[None, :] + 0.0
n1, n2_ = noise2(W, D, 18, "e1"), noise2(W, D, 5, "e2")


def moai(x, y, z, s=1.0, face="n", hat=False, sunk=0, lean=0, m="stone", lying=False):
    """One statue, about ten blocks tall at size 1. face: where it looks."""
    q = Piece(p, "m", 11, 30, 11, None, "ground", 0, None, None)
    S = lambda v: int(round(v * s))
    w = max(1, S(2))
    q.box(4 - w, 0, 3, 4 + w, S(5), 6, m)                                    # body, back to the south
    q.box(4 - w, S(1), 2, 4 + w, S(1) + 0, 2, m)                              # hands on the belly
    hw = max(1, S(1.7)); y0, y1 = S(5) + 1, S(10)
    q.box(4 - hw, y0, 3, 4 + hw, y1, 5, m)                                    # long head
    q.box(4 - hw, y1 - 1, 2, 4 + hw, y1, 2, m)                                # heavy brow
    q.box(4, y0 + S(1.5), 2, 4, y1 - 2, 2, m)                                 # nose
    for e in (-1, 1): q.box(4 + e * max(1, hw - 1), y1 - 2, 3, 4 + e * max(1, hw - 1), y1 - 2, 3, "basalt")  # deep eyes
    q.box(4 - max(0, hw - 1), y0, 2, 4 + max(0, hw - 1), y0, 2, m)            # chin
    q.box(4 - hw - 1, y0 + 1, 4, 4 - hw - 1, y1 - 2, 4, m); q.box(4 + hw + 1, y0 + 1, 4, 4 + hw + 1, y1 - 2, 4, m)  # ears
    if hat: q.box(4 - hw, y1 + 1, 3, 4 + hw, y1 + S(1.6), 5, "red_rock")
    if lying:
        t = Piece(p, "l", 11, 11, 30, None, "ground", 0, None, None); t.v[:] = np.transpose(q.v, (0, 2, 1))[:, ::-1]; t.v[:, :3] = 0; t.v[:, :8] = t.v[:, 3:].copy(); t.v[:, 8:] = 0; q = t
    a.paste(q, x - 4, y - sunk, z - 4 if not lying else z, {"n": 0, "e": 1, "s": 2, "w": 3}[face])


# ---- a low volcano in the west: the quarry
vx, vz = 30, 40
d = np.hypot(X - vx, (Z - vz) * 1.15) + (n1 - 0.5) * 7
hill = np.where(d < 25, np.clip((25 - d) * 0.85, 0, 13) - np.where(d < 9, (9 - d) * 1.5, 0), 0) + (n2_ - 0.5) * 1.2
hill = np.where(d < 25, np.round(hill), 0).astype(int)
for y in range(1, 16): a.v[:, G + y][hill >= y] = V("basalt" if y < 5 else "ash_rock")
for x, z in zip(*np.nonzero(hill > 0)): a.v[x, G + hill[x, z], z] = V("grass_block" if n2_[x, z] > 0.3 else "ash_rock")
core = d < 5.5
a.v[:, G + 3][core & (hill < 3)] = V("water") if False else a.v[:, G + 3][core & (hill < 3)]
for k in range(10):  # heads standing in the slope, sunk to the shoulders
    b = 0.1 + k * 0.45
    q = 17 + (k * 5) % 9
    x, z = int(vx + math.cos(b) * q), int(vz + math.sin(b) * q / 1.15)
    moai(x, G + max(0, int(hill[x, z])) + 1, z, [1.4, 1.2, 1.7, 1.3][k % 4], ["e", "s", "e", "n"][k % 4], sunk=int(r.integers(5, 9)), m="stone" if k % 3 else "andesite" if "andesite" in colors() else "stone")
moai(vx + 3, G + 11, vz + 9, 1.8, "e", lying=True)
# ---- the great platform: seven in a row, one fallen
px0, pz0 = 74, 56
a.box(px0 - 3, G, pz0 - 4, px0 + 60, G, pz0 + 6, "path_stones" if "path_stones" in colors() else "gravel")
a.box(px0 - 2, G + 1, pz0, px0 + 58, G + 2, pz0 + 5, "grey_ashlar"); a.box(px0, G + 3, pz0 + 1, px0 + 56, G + 3, pz0 + 5, "basalt")
for k in range(9): a.box(px0 - 2 + k * 7, G + 1, pz0 - 1, px0 + 1 + k * 7, G + 1, pz0 - 1, "pebbles" if k % 2 else "grey_ashlar")
for k in range(6):
    if k == 4: moai(px0 + 5 + k * 10, G + 1, pz0 - 17, 1.5, "n", lying=True); continue
    moai(px0 + 5 + k * 10, G + 4, pz0 + 3, [1.5, 1.75, 1.4, 1.9, 1, 1.6][k], "n", hat=k in (1, 3, 5))
a.box(px0 + 34, G + 1, pz0 - 21, px0 + 37, G + 2, pz0 - 18, "red_rock")  # a lost hat
# a pair on the north shore, one alone in the grass
for x, z, s, f in ((82, 16, 1.6, "s"), (93, 15, 1.3, "s"), (118, 26, 2.0, "w")): a.box(x - 4, G + 1, z - 3, x + 4, G + 1, z + 3, "grey_ashlar"); moai(x, G + 2, z, s, f)
# ---- boat houses: an oval of stones, a low roof of reeds
for k, (x, z) in enumerate([(66, 26), (60, 58), (124, 40)]):
    a.cyl(x, G + 1, z, 8.4, G + 1, "basalt", inner=7.2, rz=3.6); a.cyl(x, G + 1, z, 7.2, G + 2, "air", rz=2.4)
    if k != 1:
        for y in range(4):
            a.cyl(x, G + 1 + y, z, 8 - y * 0.9, G + 1 + y, "roof_thatch", rz=3.6 - y * 0.45)
        a.cyl(x, G + 1, z, 6.6, G + 2, "air", rz=2.1); a.box(x - 1, G + 1, z - 4, x, G + 2, z - 1, "air")
a.box(66, G, 26, 66, G, 26, "stone")
a.swap("stone", "mossy_stone", 0.22, 4, 1, (slice(None), slice(G + 1, H), slice(None))); a.swap("stone", "worn_limestone", 0.10, 3, 5, (slice(None), slice(G + 4, H), slice(None))); a.swap("grey_ashlar", "mossy_ashlar", 0.3, 4, 2)
free = (a.v[:, G] == 0) & (a.v[:, G + 1] == 0) & (((X - 75) / 72) ** 2 + ((Z - 42) / 36) ** 2 + (n1 - 0.5) * 0.3 < 0.94)
a.v[:, G][free] = V("grass_block")
a.v[:, G + 1][free & (r.random((W, D)) < 0.24)] = V("tall_grass"); a.v[:, G + 1][free & (r.random((W, D)) < 0.015)] = V("poppy")
for y in range(1, 4): a.v[:, G - y][free] = V("dirt")
for x, z in ((104, 66), (52, 16), (132, 24), (134, 27)): a.palm(x, G + 1, z, 7 + x % 4, x)
p.chest(a, 66, G + 1, 27, "wild", "crate")
cy = G + max(0, int(hill[vx, vz])) + 1
a.box(vx - 1, cy, vz - 1, vx + 1, cy + 3, vz + 1, "air")
p.chest(a, vx, cy, vz, "ancient", "chest")
p.pad(80, 34, y=99, flags="keep_plants")
