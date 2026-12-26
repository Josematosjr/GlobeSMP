"""Aircraft and ships."""
from kit import *


def jet(p, size, col, stripe, wings=(1, 1), engines=2, tail=True, gear=True, nose=True, tee=False, seed=0):
    """An aircraft along z, nose at the low end. wings: how much of each is left, 0 to 1."""
    L, span, rad = {"big": (48, 23, 3.0), "mid": (35, 17, 2.4), "small": (20, 10, 1.5)}[size]
    w = span * 2 + 5; c = w // 2; q = Piece(p, "jet", w, 22, L + 2, None, "ground", 0, None, None); q.either = True
    base = 3 if gear else 0; y = base + rad
    for z in range(L):
        k = 1.0
        if z < rad * 2.2: k = math.sqrt(max(0.12, z / (rad * 2.2)))
        if z > L * 0.72: k = max(0.28, 1 - (z - L * 0.72) / (L * 0.28) * 0.75)
        if not nose and z < rad * 2.4: continue
        lift = (1 - k) * rad if z > L * 0.72 else (k - 1) * rad * 0.3
        xx, yy = np.ogrid[:w, :22]; d = ((xx - c) ** 2 + (yy - y - lift) ** 2)
        q.v[:, :, z][d <= (rad * k + 0.35) ** 2] = p.num(col)
        if rad > 2 and k > 0.9: q.v[:, :, z][d <= (rad - 0.75) ** 2] = 1; q.v[:, int(round(y - rad + 1)), z][(np.abs(np.arange(w) - c) <= rad - 0.8)] = p.num("metal_panel")
        if k > 0.55:
            for s in (-1, 1): x = int(round(c + s * math.sqrt(max(0, (rad + 0.35) ** 2 - 1)))); q.v[x, int(round(y + 1)), z] = p.num("tower_glass" if z % 3 == 0 and rad > 2 and k > 0.9 else stripe)
    if nose: z = int(rad * 1.6); yt = int(round(y + rad * 0.5)); q.box(c - int(rad * 0.6), yt, z - 1, c + int(rad * 0.6), yt + 1, z, "tower_glass")
    for s, on in zip((-1, 1), wings):
        if not on: continue
        for k in range(int(rad), int(span * on) + 1):
            z0 = L * 0.36 + k * 0.52; ch = max(2.0, L * 0.21 * (1 - k / span * 0.72)); yy = int(round(y - rad * 0.55 + k * 0.05))
            q.box(c + s * k, yy, int(z0), c + s * k, yy, int(z0 + ch), col if k % 9 else stripe)
        if on == 1 and size != "small": q.box(c + s * span, int(y - rad * 0.55 + span * 0.05) + 1, int(L * 0.36 + span * 0.52), c + s * span, int(y + span * 0.05) + 1, int(L * 0.36 + span * 0.52) + 2, stripe)
        for e in range(engines // 2):
            k = int(span * (0.36 + 0.3 * e))
            if k < span * on: z0 = int(L * 0.36 + k * 0.52) - 3; q.box(c + s * k - 1, int(y - rad * 0.55) - 2, z0, c + s * k + (rad > 2.5), int(y - rad * 0.55) - 1, z0 + 5, "container_blue" if stripe == "container_blue" else "old_steel"); q.box(c + s * k - 1, int(y - rad * 0.55) - 2, z0, c + s * k + (rad > 2.5), int(y - rad * 0.55) - 1, z0, "black_iron")
    if tail:
        for k in range(int(rad * 2.6)):
            z0 = L - L * 0.17 + k * 0.7; q.box(c, int(y + rad * 0.7) + k, int(z0), c, int(y + rad * 0.7) + k, int(min(L + 1, z0 + L * 0.13 - k * 0.3)), stripe if k > 1 else col)
        yy = int(y + rad * 2.6) if tee else int(y + rad * 0.6)
        for s in (-1, 1):
            for k in range(1, int(span * 0.36)): q.box(c + s * k, yy, int(L * 0.86 + k * 0.5), c + s * k, yy, int(min(L + 1, L * 0.95 + k * 0.3)), col)
    if gear:
        for x, z in ((c, int(L * 0.12)), (c - 3, int(L * 0.5)), (c + 3, int(L * 0.5))): q.box(x, 0, z, x, base, z, "black_iron")
    return q


def ship(p, L, wood="oak_planks", rib="dark_beam", masts=2, sail="wool", keep=1.0, seed=0):
    """A wooden sailing ship along x, bow at the high end. keep: how much of its length is left."""
    r = rng("ship", p.id, seed)
    B = max(3, L // 7); w = B * 2 + 7; c = w // 2
    q = Piece(p, "ship", L + 8, 34, w, None, "ground", 0, None, None); q.either = True
    for x in range(int(L * keep)):
        t = x / L; half = B * min(1.0, 0.72 + t * 1.2) if t < 0.3 else B * max(0.0, 1 - max(0, t - 0.55) / 0.45) ** 0.6
        rise = int(3.2 * (t - 0.5) ** 2 * 4 * 0.6); deck = 5 + rise + (3 if t < 0.24 else 0) + (1 if t > 0.82 else 0)
        for y in range(0, deck + 2):
            h = half * min(1.0, 0.35 + y * 0.2) if y < 5 else half
            h = int(round(h)); q.box(x, y, c - h, x, y, c + h, wood if x % 6 else rib)
            if h > 1 and y > 0: q.box(x, y, c - h + 1, x, y, c + h - 1, "air")
        h = int(round(half))
        if h > 0: q.box(x, deck, c - h + 1, x, deck, c + h - 1, wood)
    for k in range(5):
        if keep > 0.95: q.box(L - 1 + k, 8 + k // 2, c, L - 1 + k, 8 + k // 2, c, rib)
    for m in range(masts):
        x = int(L * (0.36 + 0.32 * m))
        if x > L * keep - 2: continue
        h = 24 - m * 3 if r.random() < 0.6 else int(r.integers(8, 14)); q.box(x, 1, c, x, 5 + h, c, "spruce_log")
        for y in (12, 19):
            if y < h + 2: q.box(x, y + 2, c - B - 1, x, y + 2, c + B + 1, rib); q.box(x, y - 3, c - B, x, y + 1, c + B, sail); q.holes(0.35, 3, seed + y + m, (slice(x, x + 1), slice(y - 3, y + 2), slice(None)), (sail,)); q.box(x, 1, c, x, 5 + h, c, "spruce_log")
    q.box(int(L * 0.5) - 1, 5, c, int(L * 0.5) + 1, 7, c + 1, "air")
    return q
