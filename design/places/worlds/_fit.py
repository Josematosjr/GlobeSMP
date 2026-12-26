"""Puts a drawing (_draw.Canvas) into the shared format of kit.py: its blocks, chests, level ground and protected circle."""
import numpy as np
from kit import Place
from worlds import _draw, _walk


def stand(c, near):
    """The nearest spot to `near` where a chest can stand: on something solid, with room in front for a person."""
    a = c.a_
    clear = np.isin(a, [_draw.block(n) for n in ("water",)])
    free = (a == 1) | ((a == 0) & (np.arange(a.shape[1])[None, :, None] > c.down))
    solid = (a > 1) & ~clear
    solid |= (a == 0) & (np.arange(a.shape[1])[None, :, None] <= c.down)
    floor = np.zeros_like(free)
    floor[:, 1:-1] = free[:, 1:-1] & free[:, 2:] & solid[:, :-2]
    side = np.zeros(floor.shape, int)
    side[1:] += floor[:-1]; side[:-1] += floor[1:]; side[:, :, 1:] += floor[:, :, :-1]; side[:, :, :-1] += floor[:, :, 1:]
    x, y, z = np.nonzero(floor & (side >= 1) & (side <= 3))  # with something behind it
    d = (x - c.rx - near[0]) ** 2 + 4 * (y - c.down - near[1]) ** 2 + (z - c.rz - near[2]) ** 2
    k = int(np.argmin(d))
    far = float(np.sqrt(d[k]))
    if far > 6:
        print("   chest moved", round(far, 1), "blocks from", near)
    return int(x[k]), int(y[k]), int(z[k])


def sunk(c, near):
    """The same under water: on the floor of a flooded room."""
    a, w = c.a_, _draw.block("water")
    wet = (a == w)
    solid = (a > 1) & ~wet
    solid |= (a == 0) & (np.arange(a.shape[1])[None, :, None] <= c.down)
    ok = np.zeros_like(wet)
    ok[:, 1:-1] = wet[:, 1:-1] & wet[:, 2:] & solid[:, :-2]
    x, y, z = np.nonzero(ok)
    d = (x - c.rx - near[0]) ** 2 + 4 * (y - c.down - near[1]) ** 2 + (z - c.rz - near[2]) ** 2
    k = int(np.argmin(d))
    return int(x[k]), int(y[k]), int(z[k])


def firm(c, x, y, z):
    """A solid block that already stands right beside this spot, the one below first."""
    for a, e, b in ((0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, -2, 0), (2, 0, 0), (-2, 0, 0), (0, 0, 2), (0, 0, -2)):
        i, j, k = x + a, y + e, z + b
        if 0 <= i < c.a_.shape[0] and 0 <= j < c.a_.shape[1] and 0 <= k < c.a_.shape[2]:
            m = c.a_[i, j, k]
            if m > 1 and _walk.soft.get(_draw.NAMES[m], 0) == 0 and not _draw.NAMES[m].startswith("loot_"): return m
    n = np.bincount(c.a_.ravel(), minlength=2); n[:2] = 0  # nothing built near: the block this place uses most
    n[[i for i, name in enumerate(_draw.NAMES[:len(n)]) if _walk.soft.get(name, 0) or name.startswith("loot_")]] = 0
    return int(np.argmax(n)) if n.any() else 0


def climb(c, group, sea):
    """Cuts the shortest stair out of a pit, up through its wall to ground from which people can walk home."""
    ways, home = _walk.explore(_walk.surroundings(c.a_, _draw.NAMES, c.down, sea), c.down)
    best = None
    for x, y, z in group:
        for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            for i in range(1, best[0] if best else 24):
                t = (x + i * dx, y + i, z + i * dz)
                if t in home: best = (i, x, y, z, dx, dz); break
    if not best:
        print("   no way out of a pit near", group[0]); return 0
    n, x, y, z, dx, dz = best
    W, H, D = c.a_.shape
    for i in range(0, n + 1):
        for s in (0, 1):
            a, h, b = x - 1 + i * dx + s * abs(dz), y + i, z - 1 + i * dz + s * abs(dx)
            if not (0 <= a < W and 0 <= b < D): continue
            if i == 0 and s: continue
            if c.a_[a, h - 1, b] == 1 or (c.a_[a, h - 1, b] == 0 and h - 1 > c.down): c.a_[a, h - 1, b] = firm(c, a, h - 1, b) or c.a_[a, h - 1, b]
            for k in range(h, min(H, h + 4)):
                if c.a_[a, k, b] != 0 or k <= c.down: c.a_[a, k, b] = 1
    print("   cut a stair of", n, "steps")
    return 1


def close(c, sea=False, most=60):
    """Nobody can dig inside a protected place, so small holes without a way out are filled with whatever lies under them."""
    for _ in range(12):
        left, n = set(_walk.pockets(_walk.surroundings(c.a_, _draw.NAMES, c.down, sea), c.down)), 0
        while left:
            s = left.pop(); group, todo = [s], [s]
            while todo:
                x, y, z = todo.pop()
                for t in ((x + a, y + e, z + b) for a in (-1, 0, 1) for e in (-1, 0, 1) for b in (-1, 0, 1)):
                    if t in left: left.remove(t); todo.append(t); group.append(t)
            if len(group) > most:
                n += climb(c, group, sea); continue
            for x, y, z in sorted(group, key=lambda t: t[1]):
                x, z = x - 1, z - 1
                if not (0 <= x < c.a_.shape[0] and 0 <= z < c.a_.shape[2]): continue
                m = firm(c, x, y, z)
                if m: c.a_[x, y, z] = m; n += 1
        if not n: break
        print("   filled", n, "blocks of holes")


def fit(id, name, planet, x, z, c, kind, text, lights=0, chests=(), edge=26, sit="ground", pad_y=0, flags="", radius=None, turn=0, wet=False, pads=None, **more):
    if not wet: close(c)
    X, Z = np.nonzero((c.a_ > 0).any(axis=1))
    far = int(np.ceil(np.sqrt((X - c.rx) ** 2.0 + (Z - c.rz) ** 2.0).max()))  # the protected circle holds everything built
    p = Place(id, name, planet, x=x, z=z, r=far + 8, kind=kind, text=text, lights=lights, turn=turn, **more)
    a = p.piece("all", 2 * c.rx + 1, c.up + c.down + 1, 2 * c.rz + 1, at=(-c.rx, -c.rz), sit=sit, y=-c.down)
    used = np.unique(c.a_)
    to = np.zeros(int(used.max()) + 1, np.uint8)
    for n in sorted(used, key=lambda n: (n > 1, _draw.NAMES[n] if n > 1 else str(n))):  # by name, so a place bakes the same whether or not other worlds are baked with it
        to[n] = 0 if n == 0 else 1 if n == 1 else p.num(_draw.NAMES[n])
    a.v[:] = to[c.a_]
    for near, table, grade in chests:
        s = (sunk if wet else stand)(c, near)
        p.chest(a, *s, table, grade)
        c.a_[s] = _draw.block("loot_" + grade)
    if chests and not wet:  # a chest can close off a corner
        was = c.a_.copy()
        close(c)
        new = c.a_ != was
        a.v[new] = to[c.a_[new]]
    if pads:  # (x, z, radius, edge) circles, for places that must leave part of the land or sea alone
        for px, pz, pr, pe in pads:
            p.pad(pr, pe, pad_y, flags, at=(px, pz))
    else:
        p.pad(radius or far + 3, edge, pad_y, flags)
    return p.bake()
