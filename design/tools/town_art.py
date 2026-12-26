"""Faces of the blocks that ruins, towns and landmarks are built from (game/project/data/blocks.places.json),
painted with the brushes of make_textures.py. A block may name a second colour (line, frame) and moss."""
import numpy as np
from make_textures import EDGE, N, X, Y, bevel, cells, polished, rgb, rng, smooth, stone, tones


def streaks(T, k=0.7, share=0.25):
    for x in range(16):
        if T.r.random() < share: n = int(T.r.integers(4, 13)); T.t[1:n, x] -= k

def slab(T, b): smooth(T, 0.7); T.t[0] += 0.7; T.t[15] -= 1.3; T.t[:, 15] -= 0.8; streaks(T, 0.5); [T.t.__setitem__((y, x), T.t[y, x] - 1.2) for x, y in ((3, 3), (12, 3), (3, 12), (12, 12))]
def asphalt(T, b):
    stone(T, 0.6, 0.35); T.t[T.r.random((N, N)) < 0.07] += 0.8
    if "line" in b: T.put(((X == 7) | (X == 8)) & (T.r.random((N, N)) < 0.88), b["line"], np.where(X == 7, 0.3, -0.3))
def paving(T, b):
    o = np.where(Y < 8, 0, 4); ids = (Y // 8) * 2 + (X + o) // 8 % 2
    T.t += np.array([0.4, -0.3, -0.1, 0.5])[ids]; T.t[Y % 8 == 0] += 0.6; T.t[(Y % 8 == 7) | ((X + o) % 8 == 7)] -= 1.6; streaks(T, 0.3, 0.1)
def ashlar(T, b):
    """Two courses of large cut stones."""
    o = np.where(Y < 8, 0, 6); bx = (X + o) % 16; ids = (Y // 8) * 2 + (bx > 9)
    pid, _ = cells(T.r, 4, 4); T.t += np.array([0.35, -0.35, -0.15, 0.45])[ids] + tones(T.r, 16, [-0.4, 0, 0, 0.35])[pid]
    T.t[Y % 8 == 0] += 0.8; T.t[(bx == 0) | (bx == 10)] += 0.35; T.t[(Y % 8 == 7) | (bx == 9) | (bx == 15)] -= 1.6
    if "worn" in b["id"] or "temple" in b["id"]: T.t[T.r.random((N, N)) < 0.10] -= 1.2
def banded(T, b):
    pid, _ = cells(T.r, 3, 3); wob = np.round(tones(T.r, 9, [0, 1, 0, 1])[pid]).astype(int); band = np.array([0.8, 0.8, 0, -0.4, -0.4, -0.9, 0.3, 0.3, 0.3, 1.0, 0, -0.7, -0.7, 0.2, 0.5, -0.2]); T.t += band[(Y + wob) % 16]
def carved(T, b):
    q = np.hypot(X % 8 - 3.5, Y % 8 - 3.5); T.t += np.where((q > 2.2) & (q < 3.6), -1.5, np.where(q < 1.2, 0.9, 0.2)); T.t[(q > 2.2) & (q < 3.6) & (Y % 8 > 4)] += 1.0; T.t[0] = 1.1; T.t[15] = -1.6
def marble(T, b): from make_textures import vein; smooth(T, 0.4); vein(T, "#a9a4b2" if "worn" in b["id"] else "#bdb8c4", 2); T.t[0] += 0.6; T.t[15] -= 1.0; T.t[:, 15] -= 0.7
def inlay(T, b): smooth(T, 0.4); q = np.abs(X - 7.5) + np.abs(Y - 7.5); T.put((q > 4) & (q < 6.5) | (EDGE == 0), b["line"], np.where((X + Y) % 5 == 0, 0.5, 0)); T.put(q < 2, b["line"], 0.4)
def sheet(T, b):
    polished(T); streaks(T, 0.5, 0.2)
    for x in (2, 7, 12): T.t[2, x] += 1.2; T.t[3, x] -= 0.9; T.t[12, x] += 1.2; T.t[13, x] -= 0.9
def rust(T, b): pid, seam = cells(T.r, 5, 5, 0.95); lv = tones(T.r, 25, [-1.4, -0.6, 0, 0.5, 1.2])[pid]; T.t += lv; T.put(lv > 1, "#b56a34", -0.2); T.t[15] -= 0.8
def ribbed(T, b):
    T.t += np.choose(X % 4, [0.9, 0.2, -1.4, -0.4]); T.t[0] -= 1.2; T.t[15] -= 1.6; pid, _ = cells(T.r, 5, 5); T.put(np.isin(pid, [3, 17]) & (EDGE > 0), "#74452a", np.choose(X % 4, [0.6, 0, -1.2, -0.3]))
def lattice(T, b):
    T.clear(); m = (EDGE < 2) | (np.abs(X - Y) < 2) | (np.abs(15 - X - Y) < 2); T.put(m, T.c, np.where(EDGE == 0, 0.8, np.where(EDGE == 1, -0.8, np.where((X - Y == 1) | (15 - X - Y == 1), -0.8, 0.4))))
    for x in (1, 14):
        for y in (1, 14): T.px(x, y, T.c, 1.6)

def window(T, b, small=False):
    lit = b.get("light", 0); c = T.c.copy(); T.keep = False; f = b["frame"]
    pane = (X // 8) + 2 * ((Y // 8) if small else (Y > 10)); d = np.where(small, Y % 8, np.where(Y > 10, Y - 11, Y)) / 8.0
    lv = np.array([0.5, -0.3, -0.5, 0.3])[pane]
    if lit: T.put(X >= 0, c, 0.9 - d * 1.1 + lv * 0.6, 0.95); T.put((pane == 2) & (Y > (12 if small else 13)) & (X % 5 < 3), "#7a4a2c", 0, 0.3)
    else:
        T.put(X >= 0, c, 0.7 - d * 1.2 + lv, 0.0); T.put(((X + Y) % 8 == 5) | ((X + Y) % 8 == 6) & (pane == 0), c, 1.9, 0.0)
    w = (X == 0) | (X == 15) | (X == 7) | (X == 8) | (Y == 0) | (Y == 15) | ((Y == 7) | (Y == 8) if small else (Y == 10))
    T.put(w, f, np.where((Y == 0) | (X == 0) | (X == 8), 0.8, -0.5), 0.0)
def pane(T, b): window(T, b, True)
def solar(T, b): T.t += 1.0 - (X % 8 + Y % 8) / 7.0; T.put((X % 8 == 0) | (Y % 8 == 0), b["line"], 0.0); T.t[(X % 8 == 2) & (Y % 8 == 2)] += 1.5
def hazard(T, b): T.put(((X + Y) // 4) % 2 == 0, b["line"], np.where(Y == 0, 0.8, 0)); T.t[0] += 0.8; T.t[15] -= 1.2
def tiles(T, b):
    """Round roof tiles, each row half a tile further."""
    o = np.where((Y // 4) % 2 == 0, 0, 2); ids = (Y // 4) * 4 + (X + o) // 4 % 4
    T.t += tones(T.r, 16, [-0.7, -0.2, 0.2, 0.7])[ids] + np.array([0.4, 0.8, 0.0, -1.0])[(X + o) % 4]; T.t[Y % 4 == 3] -= 1.6; T.t[Y % 4 == 0] += 0.3
def thatch(T, b): T.t += tones(T.r, 64, [-1.1, -0.5, 0, 0.5, 1.0])[(X * 7 + (Y // 4) * 13 + X // 3) % 64]; T.t[Y % 8 == 7] -= 1.6; T.t[Y % 8 == 0] += 0.7
def plaster(T, b):
    smooth(T, 0.7); pid, _ = cells(T.r, 5, 5); chip = np.isin(pid, [6, 18]); T.t[chip] -= 1.1; T.t[np.roll(chip, 1, 0) & ~chip] += 0.6; streaks(T, 0.3, 0.12)
def timber(T, b):
    smooth(T, 0.6); m = (EDGE < 3); T.put(m, b["line"], np.where((X == 0) | (Y == 0), 0.8, np.where(EDGE == 2, -1.0, 0.1)) + np.where((X + Y * 3) % 7 == 0, -0.5, 0)); T.t[3, 3:13] -= 0.9
def awning(T, b): T.put((X // 4) % 2 == 0, b["line"], np.where(Y > 12, -0.7, 0.1)); T.t[X % 4 == 0] += 0.5; T.t[Y > 12] -= 0.8; T.t[0] += 0.5
def lantern(T, b):
    from make_textures import lantern as street
    if b["id"] == "street_lantern": street(T); return
    c = T.c.copy(); T.keep = False; T.put(X >= 0, c, np.array([1.3, 0.6, -0.3, 0.4])[Y % 4] - np.abs(X - 7.5) * 0.12, 0.9); T.put((Y < 2) | (Y > 13), "#4a2a22", np.where((Y == 0) | (Y == 14), 0.8, -0.3), 0.0); T.put((np.abs(X - 7.5) < 2) & (Y > 4) & (Y < 11), "#ffd9a0", 0.4, 1.0)

PAINT = {f.__name__: f for f in (slab, asphalt, paving, ashlar, banded, carved, marble, inlay, sheet, rust, ribbed, lattice, window, pane, solar, hazard, tiles, thatch, plaster, timber, awning, lantern)}
PAINT["asphalt_line"] = asphalt


def moss(T, b):
    r = rng(b["id"], "moss"); pid, _ = cells(r, 5, 5, 0.95); on = r.random(25) < 0.34; on[:5] |= r.random(5) < 0.5
    T.put(on[pid], b["moss"], tones(r, 25, [-0.9, -0.2, 0.4, 0.9])[pid]); m = on[pid]; T.t[np.roll(m, 1, 0) & ~m] -= 0.8
