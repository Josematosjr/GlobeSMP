#!/usr/bin/env python3
"""Where things in the station may move and fall: makes game/project/data/station_life.json from the finished blocks.
Run it after build.py. Everything here is only to look at, see client/station_life.gd."""
import gzip, json, math, os
import numpy as np
from plan import *

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../project/data/")


def blocks():
    """The station's blocks again, V[y, z, x], from the file the game reads."""
    raw = gzip.open(DATA + "station.map").read()
    k = N // 32
    offs = np.frombuffer(raw, np.uint32, k * k + 1)
    body = np.frombuffer(raw, np.uint8, offset=4 * (k * k + 1))
    V = np.zeros((H, N, N), np.uint8)
    for i in range(k * k):
        r = body[offs[i]:offs[i + 1]].reshape(-1, 3)
        c = np.repeat(r[:, 2], r[:, 0].astype(int) + r[:, 1].astype(int) * 256).reshape(H, 32, 32)
        V[:, (i // k) * 32:(i // k) * 32 + 32, (i % k) * 32:(i % k) * 32 + 32] = c
    return V


def petals(V):
    """Blossom with air below it, and how far down the floor is. Evenly thinned out, one for about every 5 blocks."""
    b = V == B["station_blossom"]
    y, z, x = np.nonzero(b[1:] & (V[:-1] == 0))
    pick, seen = [], set()
    for i in np.random.default_rng(4).permutation(len(y)):
        key = (x[i] // 5, y[i] // 12, z[i] // 5)
        if key in seen: continue
        seen.add(key)
        h = y[i]
        while h > 0 and V[h, z[i], x[i]] == 0: h -= 1
        if y[i] - h >= 2: pick.append([int(x[i]), int(y[i]) + 1, int(z[i]), int(y[i] - h)])
    return sorted(pick)


def tops(V):
    """Flat roofs high up, at least 5 blocks wide, with nothing taller close by: places for dishes that turn."""
    top = np.where(V.any(0), H - 1 - np.argmax(V[::-1] != 0, 0), 0)
    found = []
    for z in range(16, N - 16):
        for x in range(16, N - 16):
            h, r = top[z, x], math.hypot(x - C, z - C)
            if h < 134 or r < 140 or not (top[z - 1:z + 2, x - 1:x + 2] == h).all() or top[z - 3:z + 4, x - 3:x + 4].max() > h: continue
            if all(math.hypot(x - f[0], z - f[2]) > 60 for f in found): found.append([int(x), int(h) + 1, int(z)])
    return found


if __name__ == "__main__":
    V = blocks()
    d = {"petals": petals(V), "tops": tops(V)}
    with open(DATA + "station_life.json", "w") as f: json.dump(d, f, separators=(",", ":"))
    print({k: len(v) for k, v in d.items()}, d["tops"])
