"""Parts for villages and small towns: houses with rooms, market stalls, boats, fountains, wells and lights."""
from kit import *


def house(a, x, y, z, w, d, floors=2, wall="plaster_white", roof="roof_tile_red", seed=0, door="s", lit=0.5, beam=None, base="cobblestone",
          shape="gable", window="cottage_window", lamp="cottage_window_lit", floor="oak_planks", trim=None, chimney=True, fh=4, over=1, inside=True, steep=1, thick=1):
    """A house you can walk into. x, z: north-west corner. y: the first layer above the ground. Returns the height of the eaves."""
    r = rng("house", a.p.id, seed, x, z)
    X1, Z1, top = x + w - 1, z + d - 1, y + floors * fh
    a.box(x, y - 1, z, X1, y - 1, Z1, base)
    a.room(x, y, z, X1, top - 1, Z1, wall)
    a.walls(x, y, z, X1, y, Z1, base)
    if beam:
        for q in ((x, z), (X1, z), (x, Z1), (X1, Z1)): a.box(q[0], y, q[1], q[0], top - 1, q[1], beam)
        for f in range(1, floors + 1): a.walls(x, y + f * fh - 1, z, X1, y + f * fh - 1, Z1, beam)
    if trim: a.walls(x, top - 1, z, X1, top - 1, Z1, trim)
    for f in range(floors):  # floors and windows
        b = y + f * fh
        if f: a.box(x + 1, b - 1, z + 1, X1 - 1, b - 1, Z1 - 1, floor)
        for side, n in (("n", w), ("s", w), ("w", d), ("e", d)):
            c = 2 + (n - 5) % 3 // 2
            while c < n - 2:
                g = lamp if r.random() < lit else window
                if r.random() < 0.88:
                    q = {"n": (x + c, z), "s": (x + c, Z1), "w": (x, z + c), "e": (X1, z + c)}[side]
                    a.box(q[0], b + 1, q[1], q[0], b + 2 if fh > 3 else b + 1, q[1], g)
                c += 3
    m = {"n": (x + w // 2, z, 0, -1), "s": (x + w // 2, Z1, 0, 1), "w": (x, z + d // 2, -1, 0), "e": (X1, z + d // 2, 1, 0)}[door]
    a.box(m[0], y, m[1], m[0], y + 1, m[1], "air"); a.box(m[0], y - 1, m[1], m[0], y - 1, m[1], base)
    a.box(m[0], y + 2, m[1], m[0], y + 2, m[1], trim or beam or wall)
    if inside and w > 5 and d > 5:
        for f in range(1, floors):  # a stair along one wall to each floor
            b = y + (f - 1) * fh
            back = door == "n"
            zz = Z1 - 1 if back else z + 1
            for k in range(fh):
                xx = x + 1 + k + (0 if f % 2 else w - 2 - fh)
                xx = x + 1 + k if f % 2 else X1 - 1 - k
                if xx >= X1 or xx <= x: break
                a.box(xx, b, zz, xx, b + k, zz, floor); a.box(xx, b + k + 1, zz, xx, b + k + 3, zz, "air")
            xe = x + 1 + fh if f % 2 else X1 - 1 - fh
        put = [(X1 - 1, Z1 - 1 if door != "s" else z + 2, "crafting_table"), (X1 - 1, z + d // 2, "furnace")]
        for q in put:
            if (q[0], q[1]) != (m[0], m[1]) and a.v[q[0], y, q[1]] == 1 and r.random() < 0.7: a.box(q[0], y, q[1], q[0], y, q[1], q[2])
    if shape == "gable":
        along = "x" if w >= d else "z"
        a.gable(x, top, z, X1, Z1, roof, wall, along, over, steep, thick)
    elif shape == "hip": a.hip(x, top, z, X1, Z1, roof, over, steep)
    elif shape == "flat":
        a.box(x, top, z, X1, top, Z1, floor); a.walls(x, top + 1, z, X1, top + 1, Z1, wall)
    if chimney and shape != "flat":
        cx, cz = x + 2 + int(r.integers(0, max(1, w - 4))), z + (1 if r.random() < 0.5 else d - 2)
        a.box(cx, top, cz, cx, top + min(w, d) // 2 + 2, cz, base)
    return top


def solar(a, x, y, z, w, d):
    """Panels on a flat roof, tilted to the south."""
    for k in range(d): a.box(x, y + (d - 1 - k) // 2, z + k, x + w - 1, y + (d - 1 - k) // 2, z + k, "solar_glass")


def stall(a, x, y, z, color="awning_red", along="x", goods=("hay_bale", "oak_planks")):
    w, d = (5, 3) if along == "x" else (3, 5)
    for q in ((x, z), (x + w - 1, z), (x, z + d - 1), (x + w - 1, z + d - 1)): a.box(q[0], y, q[1], q[0], y + 2, q[1], "oak_planks")
    a.box(x, y + 3, z, x + w - 1, y + 3, z + d - 1, color)
    if along == "x": a.box(x + 1, y, z + 1, x + w - 2, y, z + 1, goods[0]); a.box(x + 2, y, z + 1, x + 2, y, z + 1, goods[-1])
    else: a.box(x + 1, y, z + 1, x + 1, y, z + d - 2, goods[0]); a.box(x + 1, y, z + 2, x + 1, y, z + 2, goods[-1])


def boat(a, x, y, z, l=9, along="x", hull="plaster_blue", mast=0, sail="plaster_white"):
    """y: the layer of the water surface."""
    for k in range(l):
        w = 1 if 0 < k < l - 1 else 0
        if along == "x": a.box(x + k, y, z - w, x + k, y + 1, z + w, hull); (a.box(x + k, y + 1, z, x + k, y + 1, z, "air") if 0 < k < l - 1 else None)
        else: a.box(x - w, y, z + k, x + w, y + 1, z + k, hull); (a.box(x, y + 1, z + k, x, y + 1, z + k, "air") if 0 < k < l - 1 else None)
    if mast:
        q = (x + l // 2, z) if along == "x" else (x, z + l // 2)
        a.box(q[0], y + 1, q[1], q[0], y + mast, q[1], "dark_beam")
        for k in range(2, mast - 1):
            n = (mast - k) // 2
            if along == "x": a.box(q[0] + 1, y + k, z, q[0] + n, y + k, z, sail)
            else: a.box(x, y + k, q[1] + 1, x, y + k, q[1] + n, sail)


def fountain(a, cx, y, cz, r=5, stone="worn_limestone"):
    a.cyl(cx, y, cz, r, y, stone); a.cyl(cx, y, cz, r - 1, y, "water"); a.cyl(cx, y - 1, cz, r, y - 1, stone)
    a.cyl(cx, y, cz, 1, y + 2, stone); a.cyl(cx, y + 3, cz, 2.2, y + 3, stone); a.box(cx, y + 4, cz, cx, y + 4, cz, stone); a.box(cx, y + 5, cz, cx, y + 5, cz, "water")
    for q in ((1, 0), (-1, 0), (0, 1), (0, -1)): a.box(cx + q[0] * 3, y + 1, cz + q[1] * 3, cx + q[0] * 3, y + 2, cz + q[1] * 3, "water"); a.box(cx + q[0] * 3, y + 3, cz + q[1] * 3, cx + q[0] * 3, y + 3, cz + q[1] * 3, "water")


def rope_lights(a, p0, p1, sag=2, every=3):
    """Lanterns hanging on a line between two points."""
    n = max(abs(p1[0] - p0[0]), abs(p1[2] - p0[2]))
    for k in range(0, n + 1):
        t = k / max(1, n)
        x, z = round(p0[0] + (p1[0] - p0[0]) * t), round(p0[2] + (p1[2] - p0[2]) * t)
        y = round(p0[1] + (p1[1] - p0[1]) * t - sag * 4 * t * (1 - t))
        if a.v[x, y, z] < 2 and k % every == every // 2: a.box(x, y, z, x, y, z, "paper_lantern")


def tower_house(a, x, y, z, w, h, wall, roof, trim, bell=True):
    """Square bell tower."""
    a.room(x, y, z, x + w - 1, y + h, z + w - 1, wall, trim)
    for k in range(0, h, 8): a.walls(x, y + k + 7, z, x + w - 1, y + k + 7, z + w - 1, trim) if k + 7 <= h else None
    m = w // 2
    for q in ((x + m, z - 0), (x + m, z + w - 1)): a.box(q[0] - 1, y + h - 5, q[1], q[0] + 1, y + h - 2, q[1], "air")
    for q in ((x, z + m), (x + w - 1, z + m)): a.box(q[0], y + h - 5, q[1] - 1, q[0], y + h - 2, q[1] + 1, "air")
    a.box(x + 1, y + h - 6, z + 1, x + w - 2, y + h - 6, z + w - 2, trim)
    if bell: a.box(x + m, y + h - 3, z + m, x + m, y + h - 1, z + m, "gold_block" if "gold_block" in colors() else "container_yellow")
    a.hip(x, y + h + 1, z, x + w - 1, z + w - 1, roof, 1, 2)
