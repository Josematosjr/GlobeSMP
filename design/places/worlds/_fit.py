"""Puts a drawing (_draw.Canvas) into the shared format of kit.py: its blocks, chests, level ground and protected circle."""
import numpy as np
from kit import Place
from worlds import _draw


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


def fit(id, name, planet, x, z, c, kind, text, lights=0, chests=(), edge=26, sit="ground", pad_y=0, flags="", radius=None, turn=0, wet=False, **more):
    X, Z = np.nonzero((c.a_ > 0).any(axis=1))
    far = int(np.ceil(np.sqrt((X - c.rx) ** 2.0 + (Z - c.rz) ** 2.0).max()))  # the protected circle holds everything built
    p = Place(id, name, planet, x=x, z=z, r=far + 8, kind=kind, text=text, lights=lights, turn=turn, **more)
    a = p.piece("all", 2 * c.rx + 1, c.up + c.down + 1, 2 * c.rz + 1, at=(-c.rx, -c.rz), sit=sit, y=-c.down)
    used = np.unique(c.a_)
    to = np.zeros(int(used.max()) + 1, np.uint8)
    for n in used:
        to[n] = 0 if n == 0 else 1 if n == 1 else p.num(_draw.NAMES[n])
    a.v[:] = to[c.a_]
    for near, table, grade in chests:
        s = (sunk if wet else stand)(c, near)
        p.chest(a, *s, table, grade)
        c.a_[s] = _draw.block("loot_" + grade)
    p.pad(radius or far + 3, edge, pad_y, flags)
    return p.bake()
