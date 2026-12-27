#!/usr/bin/env python3
"""Where a player can walk on the station, for the trail of light that leads to a place: makes game/project/data/station_ways.map.
Run it after build.py (needs numpy, numba, scipy; about 40 seconds). One picture of 512 x 512 for each floor, a byte for each block:
0 closed, 1 tight, 2 enough room, 3 plenty. scripts/guide.gd reads it; the floors are in the order of Guide.LEVELS."""
import os
import numpy as np
import aliens
import black
import build
from plan import *

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../project/data/")
LEVELS = [HANGAR_FLOOR, BLACK_FLOOR, FLOOR, ATRIUM_FLOOR]


def main():
    V = build.blocks()
    d = aliens.Notes(V)
    d.all()
    out = np.zeros((len(LEVELS), N, N), np.uint8)
    for i, y in enumerate(LEVELS):
        D = aliens.walkable(V, d.low, y)                       # half blocks
        D = D.reshape(N, 2, N, 2).min((1, 3))
        out[i] = np.select([D >= 2.0, D >= 1.0, D >= 0.5], [3, 2, 1], 0)
    k = LEVELS.index(BLACK_FLOOR)                              # the stair down belongs to the black market, its side is closed
    out[k, black.Z0 + 3, black.X0 + 2:black.STAIR + 3] = 0
    out[k, black.Z0:black.Z0 + 3, black.X0 + 2:black.STAIR + 3] = 1
    out[k, black.Z0 + 1, black.X0 + 2:black.STAIR + 3] = 2
    build.gz(DATA + "station_ways.map", out.tobytes())
    print("free blocks on each floor:", [(y, int((o > 0).sum())) for y, o in zip(LEVELS, out)])


if __name__ == "__main__": main()
