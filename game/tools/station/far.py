"""The outside of the station for open space: a simple shape with a painted-on picture of the real blocks.

near: about 40,000 triangles, used while the blocks are not loaded. far: about 3,000, beyond 3 km.
Every texel of the picture is the first block found looking straight in at the shape.
"""
import numpy as np
from numba import njit
from plan import *

COLOR = {"station_hull": "B9B4B2", "station_hull_mid": "8E8A94", "station_hull_dark": "5A5762", "station_deep": "2F2E3A", "station_glow_window": "FFC46B", "station_window": "FFC46B",
         "station_blue": "4FA8FF", "station_violet": "8B5CF6", "station_lantern": "FFB95A", "station_light": "FFF1D6", "station_tile": "8D8A99", "station_tile_dark": "66647A",
         "station_floor": "5B626E", "station_trim": "E07A2C", "exchange_terminal": "38C6B8", "station_leaves": "4A8A42", "station_blossom": "A864E8", "station_bark": "5A4038",
         "station_soil": "4A3A30", "water": "3F9BE6", "station_wood": "7A5236", "station_wall": "DFE3E8", "station_vine": "4A8A3F", "station_amber": "FFA63D", "station_grate": "4A4A58",
         "station_moss": "5C8A45", "crafting_table": "9A6B3C", **{n: "B08350" for n in PALETTE if n.startswith("game_table")}}
GLOW = {"station_glow_window": 1.0, "station_window": 0.8, "station_blue": 1.0, "station_violet": 1.0, "station_lantern": 1.0, "station_light": 1.0, "station_amber": 1.0, "station_blossom": 0.35, "exchange_terminal": 0.5}


@njit(cache=True)
def outside_air(V, solid):
    """1 where air can be reached from open space without passing a window or a door."""
    Hh, Nn, _ = V.shape
    E = np.zeros(V.shape, np.uint8)
    st = np.empty((Hh * Nn * Nn, 3), np.int16)
    n = 1
    st[0] = (0, 0, 0)
    E[0, 0, 0] = 1
    while n:
        n -= 1
        y, z, x = int(st[n, 0]), int(st[n, 1]), int(st[n, 2])
        for d in range(6):
            Y, Z, X = y + (d == 0) - (d == 1), z + (d == 2) - (d == 3), x + (d == 4) - (d == 5)
            if Y < 0 or Z < 0 or X < 0 or Y >= Hh or Z >= Nn or X >= Nn or E[Y, Z, X] or solid[V[Y, Z, X]]: continue
            r2 = (X - 255.5) ** 2 + (Z - 255.5) ** 2
            if 107 < Y < 118 and 150.0 ** 2 < r2 < 188.0 ** 2: continue      # gatehouse doors
            if 66 < Y < 90 and r2 < 43.0 ** 2: continue                       # hangar mouth
            E[Y, Z, X] = 1
            st[n] = (Y, Z, X)
            n += 1
    return E


@njit(cache=True)
def greedy(S, face, out):
    """Largest rectangles of the visible sides of a solid shape. Rows of slice, a, b, width, height."""
    dims = (S.shape[2], S.shape[0], S.shape[1])
    ax, sg = face // 2, -1 if face & 1 else 1
    u, v = 2 if ax == 0 else 0, 2 if ax == 1 else 1
    nu, nv = dims[u], dims[v]
    m = np.zeros((nv, nu), np.bool_)
    p = np.zeros(3, np.int64)
    n = 0
    for s in range(dims[ax]):
        for b in range(nv):
            for a in range(nu):
                p[ax] = s; p[u] = a; p[v] = b
                on = S[p[1], p[2], p[0]] != 0
                p[ax] = s + sg
                if on and 0 <= p[ax] < dims[ax]: on = S[p[1], p[2], p[0]] == 0
                m[b, a] = on
        for b in range(nv):
            a = 0
            while a < nu:
                if not m[b, a]: a += 1; continue
                w = 1
                while a + w < nu and m[b, a + w]: w += 1
                h = 1
                while b + h < nv and m[b + h, a:a + w].all(): h += 1
                m[b:b + h, a:a + w] = False
                out[n] = (face, s, a, b, w, h)
                n += 1
                a += w
    return n


@njit(cache=True)
def paint(V, sky, lamp, E, rects, place, k, step, col, glow, solid, img):
    """Fills the picture. step = blocks per texel. One texel of edge around each rectangle stops bleeding."""
    p = np.zeros(3, np.int64)
    for i in range(len(rects)):
        face, s, a, b, w, h = rects[i]
        ax, sg = face // 2, -1 if face & 1 else 1
        u, v = 2 if ax == 0 else 0, 2 if ax == 1 else 1
        W, Hh = w * k // step, h * k // step
        for ty in range(-1, Hh + 1):
            for tx in range(-1, W + 1):
                U = a * k + (min(max(tx, 0), W - 1) * 2 + 1) * step // 2
                Q = b * k + (min(max(ty, 0), Hh - 1) * 2 + 1) * step // 2
                start = (s + 1) * k - 1 if sg > 0 else s * k
                p[u] = U; p[v] = Q
                r = g = bl = 60.0; e = 0.0; lit = 1.0
                glass = 0
                for d in range(-3, 60):
                    p[ax] = start - sg * d
                    if p[0] < 0 or p[1] < 0 or p[2] < 0 or p[0] > 511 or p[1] > 255 or p[2] > 511: continue
                    id = V[p[1], p[2], p[0]]
                    if d > k + 2 and not glass: break
                    if not solid[id]: continue
                    if id == 6 and p[1] >= 153 and d < 58: glass += 1; continue       # look through the dome at the tree
                    r, g, bl, e = col[id, 0], col[id, 1], col[id, 2], glow[id]
                    p[ax] += sg
                    if 0 <= p[ax] < (256 if ax == 1 else 512) and e == 0:
                        sk, la = sky[p[1], p[2], p[0]] / 15.0, lamp[p[1], p[2], p[0]] / 15.0
                        lit = 0.45 + 0.55 * sk if not glass else 0.8
                        e = 0.55 * la * la
                        r += (255 - r) * la * 0.2
                    elif glass: e = max(e, 0.3)
                    break
                n = ((U * 73856093) ^ (Q * 19349663) ^ (s * 83492791)) & 255
                j = lit * (0.94 + 0.12 * n / 255.0)
                y, x = place[i, 1] + ty, place[i, 0] + tx
                img[y, x, 0] = min(255.0, r * j); img[y, x, 1] = min(255.0, g * j); img[y, x, 2] = min(255.0, bl * j); img[y, x, 3] = min(255.0, e * 255)


def coarse(S, k, share):
    h, n = S.shape[0] // k, S.shape[1] // k
    c = S[:h * k, :n * k, :n * k].reshape(h, k, n, k, n, k).sum((1, 3, 5), dtype=np.int32)
    return (c >= share * k ** 3).astype(np.uint8)


def shape(V, sky, lamp, E, k, share, step, width):
    solid = np.array([n not in ("air", "station_barrier") for n in PALETTE])
    S = coarse(1 - E, k, share)
    rects = np.zeros((400000, 6), np.int64)
    n = 0
    for f in range(6): n += greedy(S, f, rects[n:])
    rects = rects[:n]
    # shelves, tallest first
    W, Hh = rects[:, 4] * k // step + 2, rects[:, 5] * k // step + 2
    place = np.zeros((n, 2), np.int64)
    x = y = shelf = 0
    for i in np.lexsort((-W, -Hh)):
        if x + W[i] > width: x, y, shelf = 0, y + shelf, 0
        shelf = max(shelf, Hh[i])
        place[i] = x + 1, y + 1
        x += W[i]
    height = 1
    while height < y + shelf: height *= 2
    img = np.zeros((height, width, 4), np.uint8)
    col = np.array([[int(COLOR.get(p, "000000")[i:i + 2], 16) for i in (0, 2, 4)] for p in PALETTE], np.float64)
    glow = np.array([GLOW.get(p, 0.0) for p in PALETTE])
    paint(V, sky, lamp, E, rects, place, k, step, col, glow, solid, img)
    pos, uv = np.zeros((n, 4, 3), np.float32), np.zeros((n, 4, 2), np.float32)
    nor = np.zeros((n, 4), np.uint8)
    for f in range(6):
        q = rects[:, 0] == f
        ax, sg = f // 2, -1 if f & 1 else 1
        u, v = 2 if ax == 0 else 0, 2 if ax == 1 else 1
        for c in range(4):
            cc = 3 - c if (sg > 0) != (ax == 2) else c
            du, dv = cc in (1, 2), cc >= 2
            pos[q, c, ax] = (rects[q, 1] + (sg > 0)) * k
            pos[q, c, u] = (rects[q, 2] + du * rects[q, 4]) * k
            pos[q, c, v] = (rects[q, 3] + dv * rects[q, 5]) * k
            uv[q, c, 0] = (place[q, 0] + du * rects[q, 4] * k / step) / width
            uv[q, c, 1] = (place[q, 1] + dv * rects[q, 5] * k / step) / height
            nor[q, c] = f
    idx = (np.arange(n)[:, None] * 4 + np.array([0, 2, 1, 0, 3, 2])).astype(np.int32).ravel()
    print("far view, %d blocks a step: %d triangles, picture %dx%d, %d%% used" % (k, n * 2, width, height, 100 * (y + shelf) / height))
    return np.array([n * 4, len(idx), width, height], np.uint32).tobytes() + pos.tobytes() + uv.tobytes() + idx.tobytes() + img.tobytes()


def build(V, sky, lamp):
    solid = np.array([n not in ("air", "station_barrier") for n in PALETTE])
    E = outside_air(V, solid)
    return shape(V, sky, lamp, E, 3, 0.45, 1, 1024) + shape(V, sky, lamp, E, 12, 0.42, 4, 256)
