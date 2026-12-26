"""The Opera House on its point: white shells one behind another, a red stair as wide as a street, the harbour all round."""
from kit import *

p = Place("earth_sydney_opera", "Sails of Sydney", "earth", lat=-33.857, lon=151.215, shift=(112, 0), r=118, kind="ruin",
          text="The last programme is still on the wall. The second act never started.")
W, D, H, G = 210, 176, 76, 14
a = p.piece("point", W, H, D, sit="sea", y=-G, base="stone")
a.either = True
V = p.num
r = rng("syd")
F = G + 7                                     # floor of the halls
B, S, T, T2 = "polished_granite", "granite_bricks", "white_marble", "polished_marble"
X, Y, Z = np.arange(W)[:, None, None] + 0.0, np.arange(H)[None, :, None] + 0.0, np.arange(D)[None, None, :] + 0.0
# ---- the quay and the red base
xx, zz = X[:, 0, :], Z[:, 0, :]
quay = (xx > 20) & (xx < 186) & (zz > 22) & (zz < 154) & (xx - 186 + np.clip(np.abs(zz - 88) - 34, 0, None) * 1.4 < 0)
for y in range(0, G + 1): a.v[:, y][quay] = V("stone_bricks")
a.v[:, G + 1][quay] = V("path_stones")
inner = np.roll(quay, 2, 0) & np.roll(quay, -2, 0) & np.roll(quay, 2, 1) & np.roll(quay, -2, 1)
a.v[:, G + 1][quay & ~inner] = V("granite_bricks")
a.v[:, G + 2:][np.broadcast_to(quay[:, None, :], (W, H - G - 2, D))] = 1
base = (xx > 58) & (xx < 172) & (zz > 36) & (zz < 140) & (xx - 172 + np.clip(np.abs(zz - 88) - 30, 0, None) * 1.2 < 0)
for y in range(G + 2, F): a.v[:, y][base] = V(S if y < F - 1 else B)
for k in range(5):                            # the wide stair on the land side
    a.box(58 - (F - 1 - G - 1) * 2 + k * 2, G + 2, 44, 58, G + 2 + k, 132, B)
# ---- shells: each opens to one side and leans out over it
def shell(xf, zc, L, hh, w, e, lean=0.42):
    """xf: foot of the open side, e: which way it opens. Gives the outside, the inside and the distance from the open side."""
    def body(cut):
        y = Y - F; hc, wc, lc = hh - cut * 1.25, w - cut, L - cut
        s = (xf - X) * e + np.clip(y, 0, None) * lean * (0.55 + 0.45 * np.clip(y / hh, 0, 1))
        u = np.clip(s / (lc + hh * lean * 0.55), 0, 1)
        top = hc * np.clip(1 - u ** 1.9, 0, 1) ** 0.75 + 0.01; ww = wc * (1 - 0.4 * u ** 2)
        return (s >= 0) & (u < 1) & (y >= 0) & ((np.clip(y, 0, None) / top) ** 1.25 + (np.abs(Z - zc) / ww) ** 1.55 <= 1), s
    o, s = body(0); i, _ = body(1.7)
    return o, i, s


halls = {
    "concert": [(152, 64, 20, 25, 13, 1), (134, 64, 30, 38, 17, 1), (110, 64, 34, 48, 19, 1), (72, 64, 26, 34, 17, -1)],
    "opera": [(148, 110, 17, 21, 11, 1), (131, 110, 26, 31, 14, 1), (110, 110, 30, 40, 16, 1), (76, 110, 23, 28, 14, -1)],
    "table": [(72, 131, 11, 13, 7, -1), (88, 131, 11, 12, 7, 1)],
}
for name, group in halls.items():
    parts = [shell(*g) for g in group]
    out, ins = np.zeros(a.v.shape, bool), np.zeros(a.v.shape, bool)
    for o, i, s in parts: out |= o; ins |= i
    skin = out & ~ins
    a.v[ins] = 1
    line = ((X + Y * 0.5).astype(int) % 7 == 0)
    a.v[skin] = np.where(np.broadcast_to(line, a.v.shape), V(T2), V(T))[skin]
    for k, (o, i, s) in enumerate(parts):     # glass set back inside every opening
        other = np.zeros(a.v.shape, bool)
        for j, (_, i2, s2) in enumerate(parts):
            if j != k: other |= i2 & (s2 > 4)
        pane = i & (s >= 3) & (s < 4.4) & ~other
        mull = (Z.astype(int) % 4 == 0) | (Y.astype(int) % 9 == 5)
        a.v[pane] = np.where(np.broadcast_to(mull, a.v.shape), V("girder_brown"), V("glass"))[pane]
# ---- doors through the glass on the land side and to the sea
for zc, xs in ((64, (66, 80)), (110, (70, 84)), (131, (66, 76))): a.box(xs[0], F, zc - 2, xs[1], F + 4, zc + 2, "air")
for zc, x0 in ((64, 144), (110, 141)): a.box(x0, F, zc - 1, x0 + 12, F + 3, zc + 1, "air")
# ---- inside: foyer, rows of seats going down to the stage, the organ
for zc, xs, xe, w in ((64, 94, 118, 10), (110, 94, 114, 8)):
    n = xe - xs
    for k in range(n):                        # rows rise towards the land side
        h = max(0, 7 - k // 3); a.box(xs + k, F, zc - w, xs + k, F + h - 1, zc + w, "dark_beam") if h else None
        if k % 3 == 1 and h: a.box(xs + k, F + h, zc - w + 1, xs + k, F + h, zc + w - 1, "red_wool" if zc == 64 else "purple_wool"); a.box(xs + k, F + h, zc, xs + k, F + h, zc, "air")
    for k in range(8): a.box(xs - 8 + k, F, zc - 1, xs - 8 + k, F + k - 1, zc + 1, "dark_beam") if k else None
    a.box(xe + 3, F, zc - w + 1, xe + 12, F + 1, zc + w - 1, "oak_planks"); a.box(xe + 2, F, zc - 1, xe + 2, F, zc + 1, "oak_planks")
    for q in range(-w + 2, w - 1): a.box(xe + 13, F + 1, zc + q, xe + 13, F + 12 - abs(q) // 2 - (q % 3), zc + q, "old_steel" if q % 2 else "gold_block") if abs(q) > 1 else None
    for q in (-w + 2, w - 2): a.box(xe + 5, F + 2, zc + q, xe + 5, F + 2, zc + q, "lantern")
a.box(119, F + 2, 70, 121, F + 3, 72, "obsidian"); a.box(122, F + 2, 71, 122, F + 2, 71, "oak_planks")   # the piano
for z in (127, 131, 135): a.box(80, F, z, 81, F, z, "oak_planks"); a.box(80, F + 1, z, 80, F + 1, z, "torch") if z == 131 else None
# ---- what time did: broken tiles, one shell torn open, weeds in the paving
sea = (slice(100, 168), slice(F + 10, None), slice(92, 128))
a.holes(0.1, 6, 3, sea, (T, T2, "glass")); a.holes(0.05, 4, 5, None, (T, T2)); a.holes(0.3, 3, 6, None, ("glass",))
a.swap(T, "worn_marble", 0.2, 7, 1, rough=0.1); a.swap(T2, "worn_marble", 0.12, 7, 2, rough=0.1); a.swap("path_stones", "moss_block", 0.07, 7, 3, (slice(None), slice(0, G + 2), slice(None)), rough=0.1); a.swap(S, "mossy_bricks", 0.08, 6, 4, rough=0.1)
a.rubble([T, T2], 0.12, F, 4, (140, 94, 166, 126), 3)
for k in range(26):                           # figs on the land side, palms on the quay
    x, z = int(r.integers(24, 48)), int(r.integers(28, 150))
    if a.v[x - 2:x + 3, G + 2:G + 9, z - 2:z + 3].max() > 1 or 78 < z < 98: continue
    a.box(x - 1, G + 1, z - 1, x + 1, G + 1, z + 1, "grass_block"); a.palm(x, G + 2, z, 8 + k % 5, k) if k % 2 else a.tree(x, G + 2, z, 0.9, "oak_log", "oak_leaves", k)
for x in range(30, 180, 14):
    for z in (26, 150): a.lamp(x, G + 2, z, 4) if a.v[x, G + 1, z] > 1 else None
# steps into the water, a ferry that came to rest at the quay
for z in (20, 156):
    s = -1 if z < 88 else 1
    for k in range(4): a.box(96, G - 2, z - s * 2 + s * k, 104, G + 1 - k, z - s * 2 + s * k, "granite_bricks"); a.box(96, G + 2 - k, z - s * 2 + s * k, 104, G + 6, z - s * 2 + s * k, "air")
fx, fz = 126, 12
for k in range(34):
    w = min(4, 1 + min(k, 33 - k) // 2); x = fx - 17 + k
    a.box(x, G - 4, fz - max(0, w - 1), x, G - 2, fz + max(0, w - 1), "dark_green_copper"); a.box(x, G - 1, fz - w, x, G + 1, fz + w, "dark_green_copper"); a.box(x, G, fz - w + 1, x, G + 1, fz + w - 1, "air") if w > 1 else None; a.box(x, G - 1, fz - w + 1, x, G - 1, fz + w - 1, "oak_planks") if w > 1 else None
a.room(fx - 9, G - 1, fz - 3, fx + 9, G + 4, fz + 3, "plaster_cream", "oak_planks", "plaster_cream")
for x in range(fx - 7, fx + 8, 3): a.box(x, G + 1, fz - 3, x + 1, G + 2, fz - 3, "glass"); a.box(x, G + 1, fz + 3, x + 1, G + 2, fz + 3, "glass")
a.box(fx - 9, G, fz, fx - 9, G + 1, fz, "air"); a.box(fx - 2, G + 5, fz - 2, fx + 2, G + 8, fz + 2, "plaster_cream"); a.cyl(fx + 6, G + 5, fz, 1.5, G + 9, "container_yellow")
a.box(fx - 12, G + 2, fz + 4, fx - 10, G + 2, 22, "oak_planks"); a.box(fx - 12, G + 1, fz + 3, fx - 10, G + 1, fz + 3, "oak_planks"); a.box(fx - 12, G, fz + 2, fx - 10, G, fz + 2, "oak_planks")
p.chest(a, 128, F + 2, 58, "city", "vault"); p.chest(a, 122, F + 2, 115, "city", "chest"); p.chest(a, fx + 7, G, fz + 1, "shipwreck", "crate")
p.pad(74, 40, y=98, at=(-78, 0)); p.pad(96, 40, y=84, flags="seabed", at=(46, 0))
