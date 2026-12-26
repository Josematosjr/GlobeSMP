"""The outside of the station as one mesh, for open space, the intro and anywhere the blocks are not loaded."""
import numpy as np
from numba import njit, prange
from plan import *


@njit(cache=True)
def outside_air(V, stop):
    """1 where air can be reached from open space. Dome glass lets the view in, other windows do not."""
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
            if Y < 0 or Z < 0 or X < 0 or Y >= Hh or Z >= Nn or X >= Nn or E[Y, Z, X]: continue
            v = V[Y, Z, X]
            if v == 7 or stop[v] and not (v == 6 and Y >= 153 and (X - 256) ** 2 + (Z - 256) ** 2 < 2600): continue
            # gatehouse doors and the hangar mouth are closed off, so rooms stay out of the mesh
            r2 = (X - 255.5) ** 2 + (Z - 255.5) ** 2
            if 107 < Y < 118 and r2 < 188.0 ** 2 and r2 > 150.0 ** 2: continue
            if 66 < Y < 90 and r2 < 43.0 ** 2: continue
            E[Y, Z, X] = 1
            st[n] = (Y, Z, X)
            n += 1
    return E


@njit(cache=True)
def greedy(V, E, sky, lamp, solid, glow, face, out_pos, out_a):
    """Merges equal neighbouring faces into large rectangles. Returns how many were written."""
    ax = face // 2                       # 0 x, 1 y, 2 z
    sg = -1 if face & 1 else 1
    dims = (512, 256, 512)
    u = 2 if ax == 0 else 0
    v = 2 if ax == 1 else 1
    nu, nv = dims[u], dims[v]
    m = np.zeros((nv, nu), np.int32)
    n = 0
    p = np.zeros(3, np.int64)
    for s in range(dims[ax]):
        got = False
        for b in range(nv):
            for a in range(nu):
                p[ax] = s; p[u] = a; p[v] = b
                m[b, a] = 0
                id = V[p[1], p[2], p[0]]
                if not solid[id]: continue
                p[ax] = s + sg
                if p[ax] < 0 or p[ax] >= dims[ax]: continue
                if not E[p[1], p[2], p[0]]: continue
                sk = 0 if glow[id] else (sky[p[1], p[2], p[0]] + 1) // 3
                la = 0 if glow[id] else (lamp[p[1], p[2], p[0]] + 1) // 3
                m[b, a] = 1 | id << 1 | sk << 8 | la << 12
                got = True
        if not got: continue
        for b in range(nv):
            a = 0
            while a < nu:
                k = m[b, a]
                if not k: a += 1; continue
                w = 1
                while a + w < nu and m[b, a + w] == k: w += 1
                h = 1
                ok = True
                while ok and b + h < nv:
                    for q in range(w):
                        if m[b + h, a + q] != k: ok = False; break
                    if ok: h += 1
                m[b:b + h, a:a + w] = 0
                pos = s + (1 if sg > 0 else 0)
                fl = (sg > 0) != (ax == 2)
                for c in range(4):
                    cc = 3 - c if fl else c
                    out_pos[n * 4 + c, ax] = pos
                    out_pos[n * 4 + c, u] = a + (w if cc in (1, 2) else 0)
                    out_pos[n * 4 + c, v] = b + (h if cc >= 2 else 0)
                    out_a[n * 4 + c, 0] = (k >> 1) & 127
                    out_a[n * 4 + c, 1] = face << 2 | 3 << 5
                    out_a[n * 4 + c, 2] = min(15, ((k >> 8) & 15) * 3) * 17
                    out_a[n * 4 + c, 3] = min(15, ((k >> 12) & 15) * 3) * 17
                n += 1
                a += w
    return n


def mesh(V, sky, lamp):
    names = PALETTE
    stop = np.array([n not in ("air", "station_barrier") for n in names])
    solid = np.array([n not in ("air", "station_barrier") for n in names])
    glow = np.array([n in ("station_glow_window", "station_blue", "station_violet", "station_amber", "station_light", "station_lantern") for n in names])
    E = outside_air(V, stop)
    W = V.copy()
    g = V == B["station_window"]
    W[g] = B["station_glow_window"]      # ordinary windows glow from afar
    W[153:] = np.where(g[153:], 0, W[153:])
    pos = np.zeros((1600000, 3), np.float32)
    a = np.zeros((1600000, 4), np.uint8)
    n = 0
    for f in range(6): n += greedy(W, E, sky, lamp, solid, glow, f, pos[n * 4:], a[n * 4:])
    idx = (np.arange(n)[:, None] * 4 + np.array([0, 2, 1, 0, 3, 2])).astype(np.int32).ravel()
    return pos[:n * 4], a[:n * 4], idx
