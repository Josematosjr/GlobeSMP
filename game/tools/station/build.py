"""Builds the blocks of Meridian Station.  python3 build.py  (needs numpy, numba, scipy, Pillow)

Order: solid shapes, outer skin, rooms cut out, windows, furniture. The result goes to
game/project/data/station.map, the decorations and the far view to station_*.bin (see decor.py and far.py).
"""
import gzip
import json
import math
import os
import time
import numpy as np
from numba import njit, prange
from plan import *
import black

A = 0
for _n in PALETTE:
    globals()[_n.upper()] = B[_n]
HULL, MID, DARK, DEEP, GLOW, GLASS = STATION_HULL, STATION_HULL_MID, STATION_HULL_DARK, STATION_DEEP, STATION_GLOW_WINDOW, STATION_WINDOW
BLUE, VIOLET, LANTERN, LIGHT, TILE, TILE2, METAL, TRIM = STATION_BLUE, STATION_VIOLET, STATION_LANTERN, STATION_LIGHT, STATION_TILE, STATION_TILE_DARK, STATION_FLOOR, STATION_TRIM
BARRIER, LEAF, BLOSSOM, BARK, SOIL, WATER, WOOD, WALL = STATION_BARRIER, STATION_LEAVES, STATION_BLOSSOM, STATION_BARK, STATION_SOIL, WATER, STATION_WOOD, STATION_WALL
VINE, AMBER, GRATE, MOSS = STATION_VINE, STATION_AMBER, STATION_GRATE, STATION_MOSS
TERMINAL = EXCHANGE_TERMINAL


@njit(cache=True)
def h2(a, b, s=0):
    n = (int(a) * 374761393 + int(b) * 668265263 + s * 974711 + 12345) & 0x7FFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


@njit(cache=True)
def polar(x, z):
    dx, dz = x + 0.5 - 256.0, z + 0.5 - 256.0
    return math.sqrt(dx * dx + dz * dz), math.degrees(math.atan2(dx, -dz)) % 360.0


@njit(cache=True)
def wrapd(a, b):
    """Signed degrees from b to a, -180 to 180."""
    return (a - b + 180.0) % 360.0 - 180.0


@njit(cache=True)
def core_r(y):
    """Outer radius of the middle body at a height."""
    if y < 6: return 1.2
    if y < 14: return 2.6
    if y < 26: return 5.2
    if y < 30: return 8.2
    if y < 44: return 10.5
    if y < 48: return 17.0
    if y < 54: return 25.0
    if y < 62: return 35.0
    if y < 64: return 44.0
    if y < 90: return 46.5
    if y < 93: return 49.0
    if y < 100: return 57.0
    if y < 107: return 65.0
    if y < 112: return 69.0
    if y < 122: return 73.0
    if y < 125: return 70.0
    if y < 133: return 66.0
    if y < 141: return 62.0
    if y < 149: return 57.0
    if y < 152: return 54.0
    if y < 166: return 49.0
    if y < 168: return 50.0
    if y < 170: return 47.0
    return 0.0


@njit(cache=True)
def panel(u, y, w, hh, s):
    """Big hull plates: mostly light, some mid, a few dark, with a dark joint now and then."""
    a, b = math.floor(u / w), math.floor(y / hh)
    k = h2(a, b, s)
    if k < 0.46: return HULL
    if k < 0.88: return MID
    return DARK


@njit(parallel=True, cache=True)
def core(V):
    """The command core: stacked round tiers with window bands, light belts and buttresses."""
    for y in prange(2, 170):
        R = core_r(y)
        up, dn = core_r(y + 1), core_r(y - 1)
        for z in range(180, 332):
            for x in range(180, 332):
                r, a = polar(x, z)
                if r > R + 1.6: continue
                n = 48 if R > 40 else (24 if R > 20 else 12)
                bay = 360.0 / n
                f = (a % bay) / bay
                rib = min(f, 1 - f) * bay * math.pi / 180 * R < (1.3 if R > 40 else 0.8)
                if r > R:
                    # ribs stand out from the wall, except where a light belt runs round
                    if rib and R > 20 and r <= R + 1.2 and not (115 <= y <= 118) and y != 63: V[y, z, x] = HULL if y % 7 else MID
                    continue
                c = panel(a * 1.0, y, bay * 2, 4, 3)
                if r > R - 1.2:
                    if rib: c = HULL
                    elif R > 70 and 115 <= y <= 117: c = VIOLET if y != 116 else BLUE
                    elif R == 73.0 and y in (114, 118): c = DEEP
                    elif 63 <= y < 64: c = BLUE
                    else:
                        # window bands, two or three blocks high
                        band = (y in (95, 96, 97)) or (y in (102, 103, 104)) or (y in (128, 129, 130)) or (y in (137, 138, 139)) or (y in (145, 146)) \
                            or (y in (57, 58)) or (y in (34, 35, 36)) or (y in (50, 51)) or (y in (109, 110)) or (y in (70, 71, 78, 79, 80, 86))
                        if band:
                            g = h2(math.floor(a / bay), y // 6, 7)
                            c = GLOW if (0.12 < f < 0.88 and g < 0.74 and int(f * 9) % 3 != 0) else DEEP
                        elif 14 <= y < 26 and int(a / 30) % 2 == 0: c = BLUE
                        elif 150 <= y < 158: c = MID
                if y + 1 >= 170 or up < R - 0.5:
                    if r > up - 1: c = HULL if r > R - 2.2 else (MID if h2(math.floor(a / 5), int(r) // 5, 5) < 0.6 else DARK)
                elif dn < R - 0.5 and r > dn - 1:
                    c = DARK if h2(math.floor(a / 5), int(r) // 5, 6) < 0.6 else DEEP
                    if r > R - 1.2: c = MID
                V[y, z, x] = c


@njit(parallel=True, cache=True)
def ring(V):
    """The great ring: a chamfered tube of 72 bays with ribs, two rows of windows and machinery along the roof and keel."""
    for y in prange(94, 140):
        for z in range(60, 452):
            for x in range(60, 452):
                r, a = polar(x, z)
                q = r - 168.0
                aq = abs(q)
                if aq > 16.2: continue
                bay = int(a / 5.0)
                f = (a / 5.0) % 1.0
                e = min(f, 1 - f) * 5.0 * math.pi / 180.0 * r  # blocks to the nearest bay line
                rib = e < 1.6
                wide = 14.0 + (1.0 if rib else 0.0)
                cut = max(0, y - 125) * 1.0 + max(0, 107 - y) * 1.0
                lim = wide - cut
                if 104 <= y < 131 and aq <= lim:
                    c = panel(a / 5.0 * 3, y, 1.5, 5, 11)
                    skin = aq > lim - 1.1
                    if skin:
                        if rib: c = HULL if y % 6 else MID
                        elif y in (110, 111, 112, 113): c = GLOW if 0.17 < f < 0.83 and int(f * 14) % 4 != 0 else DEEP
                        elif y in (109, 114): c = DARK
                        elif y in (119, 120): c = (GLOW if h2(bay, int(f * 6), 4) < 0.55 else DEEP) if 0.2 < f < 0.8 else MID
                        elif y == 116: c = BLUE if (bay % 6 in (2, 3)) else DARK
                        elif y >= 125: c = HULL if h2(bay, y, 2) < 0.7 else MID
                    if y == 130: c = HULL if (rib or aq > 7.5) else (MID if h2(bay, int(q) // 4, 9) < 0.55 else DARK)
                    V[y, z, x] = c
                    continue
                # roof machinery
                if 131 <= y < 135 and aq < 6.6 and not rib:
                    k = h2(bay, int((q + 7) // 4.7), 21)
                    if y - 131 < int(k * 3.6) and 0.12 < f < 0.88: V[y, z, x] = MID if k < 0.7 else HULL
                if y == 131 and rib and aq < 9: V[y, z, x] = HULL
                if y == 131 and 7.9 < aq < 9.0 and bay % 3 == 1 and 0.2 < f < 0.8: V[y, z, x] = AMBER
                # keel
                if 100 <= y < 104 and aq < 6.0 - (103 - y) * 0.8: V[y, z, x] = DARK if not rib else MID
                if y < 100 and aq < 2.5 and h2(bay, 3, 31) < 0.3 and 0.3 < f < 0.7 and y > 94 + h2(bay, 4, 31) * 4: V[y, z, x] = DEEP


@njit(parallel=True, cache=True)
def spokes(V):
    """Four enclosed bridges between the core and the ring."""
    for y in prange(98, 130):
        for z in range(80, 432):
            for x in range(80, 432):
                dx, dz = x + 0.5 - 256.0, z + 0.5 - 256.0
                if abs(dx) < 11: lat, u = dx, abs(dz)
                elif abs(dz) < 11: lat, u = dz, abs(dx)
                else: continue
                if u < 60 or u > 156 or V[y, z, x]: continue
                al = abs(lat)
                e = abs((u - 60) % 12 - 6)  # 6 at the ribs
                rib = e > 5.0
                lim = 8.0 + (1.0 if rib else 0.0) - max(0, y - 119) - max(0, 105 - y)
                if 103 <= y < 123 and al < lim:
                    c = panel(u, y, 6, 5, 17)
                    if al > lim - 1.1:
                        if rib: c = HULL
                        elif 109 <= y <= 113 and e < 4.6: c = GLASS
                        elif y in (117, 118) and e < 3.6: c = GLOW if h2(u // 3, y, 3) < 0.7 else DEEP
                        elif y == 115: c = BLUE
                    if y == 122: c = HULL if rib or al > 3 else DARK
                    V[y, z, x] = c
                elif 123 <= y < 126 and al < 2.6 and h2(u // 6, 1, 5) * 3.5 > y - 122: V[y, z, x] = MID
                elif 99 <= y < 103 and al < 3.4: V[y, z, x] = DARK if not rib else MID


@njit(cache=True)
def tower(V, cx, cz, half, y0, y1, s, dn=False):
    """A square tower with fins, lit windows and a strip of blue light. dn builds it hanging down from y0 to y1."""
    L = abs(y1 - y0)
    for i in range(L + 1):
        y = y0 - i if dn else y0 + i
        if y < 1 or y > 254: continue
        k = i / L
        w = half
        if k > 0.55: w -= max(1, half // 4)
        if k > 0.78: w -= max(1, half // 4)
        if k > 0.9: w = min(w, max(1, half // 4))
        if k > 0.965: w = 0
        if w < 0: w = 0
        edge = (abs(k - 0.55) < 1.0 / L) or (abs(k - 0.78) < 1.0 / L) or i == 0
        for z in range(-w - 1, w + 2):
            for x in range(-w - 1, w + 2):
                ax, az = abs(x), abs(z)
                m, o = max(ax, az), min(ax, az)
                fin = m == w + 1 and o == w - 1 and w >= 3 and not edge
                if m > w and not fin and not (edge and m <= w + 1 and o <= w): continue
                if m == w and o == w and w > 1: continue
                X, Z = cx + x, cz + z
                if X < 0 or Z < 0 or X >= 512 or Z >= 512: continue
                c = MID
                if fin or edge: c = HULL
                elif w <= 1: c = HULL if (i // 4) % 2 else DARK
                elif m == w:
                    lev = i // 4
                    if o == 0 and h2(cx + (1 if ax > az else 0), cz, s) < 0.6: c = BLUE if i % 9 else HULL
                    elif i % 4 in (1, 2) and o % 3 != 0 and h2(lev * 7 + x, z * 3 + lev, s) < 0.55: c = GLOW
                    elif i % 4 == 3: c = DARK
                    else: c = HULL if h2(x + z, lev, s + 1) < 0.35 else MID
                V[y, Z, X] = c
    y = y1
    for i in range(3 + half):  # mast
        yy = y1 - i if dn else y1 + i
        if 1 <= yy <= 254: V[yy, cz, cx] = DARK if i % 5 else (AMBER if i else MID)


@njit(cache=True)
def drum(V, cx, cz, r0, y0, y1, s):
    """A round module, as hangs under the ring."""
    for y in range(min(y0, y1), max(y0, y1) + 1):
        for z in range(int(-r0 - 2), int(r0 + 3)):
            for x in range(int(-r0 - 2), int(r0 + 3)):
                X, Z = cx + x, cz + z
                d = math.sqrt(x * x + z * z)
                i = y0 - y
                rr = r0 if i > 2 else r0 + 1
                if d > rr or V[y, Z, X]: continue
                a = math.degrees(math.atan2(x, -z)) % 360
                c = MID
                if d > rr - 1.3:
                    c = GLOW if i % 6 in (3, 4) and int(a / 15) % 4 != 0 else (HULL if i % 6 == 0 else DARK if int(a / 45) % 2 else MID)
                V[y, Z, X] = c


def towers(V):
    # command towers stand behind the dome on the north side, lower ones circle it
    for x, z, w, y0, y1 in [(0, -60, 7, 130, 243), (-17, -57, 5, 128, 222), (17, -57, 5, 128, 231), (-31, -49, 4, 126, 204), (31, -49, 4, 126, 210),
                            (-9, -51, 3, 140, 212), (10, -51, 3, 140, 218)]:
        tower(V, 256 + x, 256 + z, w, y0, y1, 40 + x)
    for i, a in enumerate((68, 98, 128, 158, 202, 232, 262, 292)):
        x, z = at(a, 58)
        tower(V, int(x), int(z), 3 + (i % 2), 126, 168 + (i * 37) % 23, 90 + i)
    # hanging spires under the core
    for i in range(8):
        x, z = at(22.5 + 45 * i, 37)
        tower(V, int(x), int(z), 4 + i % 2, 62, 30 - (i * 13) % 14, 60 + i, True)
        x, z = at(45 * i, 54)
        tower(V, int(x), int(z), 3, 94, 66 - (i * 7) % 12, 70 + i, True)
    # ring stations: every 45 degrees, larger where a spoke meets the ring
    for i in range(8):
        a = 45 * i
        big = i % 2 == 0
        for (u, v, w, y1) in ([(162, -15, 5, 176), (174, -13, 4, 160), (161, 14, 5, 166), (174, 15, 4, 182)] if big else [(163, -5, 5, 168), (172, 4, 4, 158), (164, 8, 3, 150)]):
            if i == 0 and u > 170: continue
            x, z = at(a, u, v)
            tower(V, int(x), int(z), w, 128, y1 - (i * 11) % 9, 120 + i)
        x, z = at(a, 168)
        drum(V, int(x), int(z), 9 if big else 7, 102, 84, i)
        tower(V, int(x), int(z), 5 if big else 4, 84, 50 if big else 60, 150 + i, True)
        for v in (-16, 16):
            x, z = at(a, 166, v)
            tower(V, int(x), int(z), 3, 104, 76 - (i * 5) % 11, 170 + i, True)


@njit(parallel=True, cache=True)
def nodes(V):
    """Thicker blocks of the ring where the spokes arrive, and the observation deck reaching out to the north."""
    for y in prange(96, 150):
        for z in range(40, 472):
            for x in range(40, 472):
                r, a = polar(x, z)
                if r < 145 or r > 208: continue
                k = int((a + 45) // 90) % 4
                d = wrapd(a, k * 90.0)
                s = d * math.pi / 180 * 168  # blocks along the ring
                w = 25.0
                if abs(s) > w + 26: continue
                if k == 0 and r > 181 and abs(d) < 8.5:
                    # observation deck
                    lim = 206.0 - max(0, y - 118) * 0.7 - max(0, 106 - y) * 2
                    if 101 <= y < 127 and r < lim:
                        c = panel(d * 2, y, 6, 5, 23)
                        if r > lim - 1.6: c = HULL if (abs(d) % 1.7) < 0.3 or y in (106, 107, 123, 124) else MID
                        if y == 126: c = HULL if r > lim - 3 or int(d * 2) % 4 == 0 else MID
                        if y == 104 and r > lim - 1.6: c = BLUE
                        V[y, z, x] = c
                    continue
                if abs(s) > w: continue
                inr, outr = 150.0, 186.0
                top = 137 if abs(s) < 17 else 133
                bot = 99 if abs(s) < 17 else 102
                st = max(0, y - top + 4) + max(0, bot + 3 - y)
                if bot <= y < top and inr + st < r < outr - st and abs(s) < w - st:
                    skin = r < inr + st + 1.2 or r > outr - st - 1.2 or abs(s) > w - st - 1.2
                    c = panel(s, y, 5, 5, 29)
                    if skin:
                        g = (s + 100) % 6
                        if g < 1.2: c = HULL
                        elif y in (109, 110, 111, 112, 119, 120, 121, 127, 128): c = GLOW if h2(int((s + 100) // 6), y // 4, k) < 0.75 else DEEP
                        elif y == 116: c = BLUE
                    if y >= top - 1: c = HULL if int(r + s) % 7 else DARK
                    V[y, z, x] = c


@njit(parallel=True, cache=True)
def piers(V, angs, pu, pv, pr):
    """Twelve piers with four round landing pads each, a gatehouse at the ring and a beacon at the end."""
    for y in prange(92, 150):
        for z in range(4, 508):
            for x in range(4, 508):
                r, a = polar(x, z)
                if r < 178 or r > 250: continue
                i = int(a // 30.0)
                d = wrapd(a, angs[i]) * math.pi / 180
                u, v = r * math.cos(d), r * math.sin(d)
                av = abs(v)
                if u > 243 or av > 33 or V[y, z, x]: continue
                # gatehouse
                if 181 <= u < 192 and av < 10.5 - max(0, y - 119) and 103 <= y < 124:
                    c = panel(v, y, 4, 4, 41)
                    if av > 9.4 or u > 191:
                        c = HULL if int(av) % 5 == 4 or y in (107, 115, 119) else (GLOW if y in (117, 118) or (y in (110, 111, 112) and av > 6) else MID)
                    if y == 116: c = AMBER if av < 7 else HULL
                    V[y, z, x] = c
                    continue
                # walkway
                if 181 <= u < 241 and av < 5.6:
                    if y == 107: V[y, z, x] = (AMBER if (int(u) % 6 < 2) else DARK) if av > 4.6 else (TILE if int(u) % 12 else TILE2); continue
                    if 104 <= y < 107 and av < 5.0 - (106 - y) * 1.2: V[y, z, x] = MID if int(u) % 8 else HULL; continue
                    if 100 <= y < 104 and av < 1.8 and u < 236 - (103 - y) * 6: V[y, z, x] = DARK; continue
                # beacon at the end
                if 236 <= u < 242 and av < 3 and 102 <= y < 121 and (y < 111 or av < 1.6 and 238 <= u < 241):
                    V[y, z, x] = BLUE if y in (113, 114, 118) else HULL
                    if y == 120: V[y, z, x] = AMBER
                    continue
                for j in range(4):
                    if (i == 0 and j == 0) or (i == 11 and j == 1): continue
                    p = math.hypot(u - pu[j], v - pv[j])
                    if p < pr:
                        if y == 107:
                            c = METAL
                            if p > pr - 1.1: c = AMBER if int((math.degrees(math.atan2(u - pu[j], v - pv[j])) + 360) // 15) % 2 else HULL
                            elif p > pr - 2.4: c = DARK
                            elif 6.2 < p < 7.3: c = TRIM
                            elif p < 2.3: c = BLUE if p > 1.2 else HULL
                            V[y, z, x] = c
                        elif 103 <= y < 107 and p < pr - (107 - y) * 1.7: V[y, z, x] = DARK if y > 104 else DEEP
                        elif 96 <= y < 103 and p < 2.2 - (102 - y) * 0.12: V[y, z, x] = MID
                        break


def outside(V):
    core(V)
    ring(V)
    nodes(V)
    spokes(V)
    towers(V)
    piers(V, np.array(PIERS, float), np.array([p[0] for p in PAD_AT]), np.array([p[1] for p in PAD_AT]), PAD_R)


# ------------------------------------------------------------------ inside
@njit(cache=True)
def blob(V, x, y, z, rx, ry, id, s, hole=0.12):
    for j in range(-int(ry) - 1, int(ry) + 2):
        for k in range(-int(rx) - 1, int(rx) + 2):
            for i in range(-int(rx) - 1, int(rx) + 2):
                q = (i * i + k * k) / (rx * rx) + j * j / (ry * ry)
                X, Y, Z = int(x) + i, int(y) + j, int(z) + k
                if q <= 1.0 and V[Y, Z, X] == 0 and (q < 0.55 or h2(X * 31 + Y, Z, s) > hole): V[Y, Z, X] = id


@njit(cache=True)
def small_tree(V, x, y, z, h, rad, id, s):
    for i in range(h): V[y + i, z, x] = BARK
    blob(V, x, y + h, z, rad, rad * 0.72, id, s)
    blob(V, x + 1, y + h + 1, z - 1, rad * 0.7, rad * 0.7, id, s + 1)


@njit(parallel=True, cache=True)
def ring_rooms(V):
    """The walk round the ring. Market NE, homes SE, transit hall SW, promenade NW, with larger halls where the bridges arrive."""
    for y in prange(106, 134):
        for z in range(40, 472):
            for x in range(40, 472):
                r, a = polar(x, z)
                q = r - 168.0
                aq = abs(q)
                if aq > 40: continue
                k = int((a + 45) // 90) % 4
                d = wrapd(a, k * 90.0)
                s = d * math.pi / 180 * 168
                hall = abs(s) < 21.5
                bay = int(a / 5.0)
                f = (a / 5.0) % 1.0
                e = min(f, 1 - f) * 5.0 * math.pi / 180.0 * r
                if k == 0 and hall and q > 10:
                    # observation deck: one dark room behind a wall of glass
                    lim = 206.0 - max(0, y - 118) * 0.7
                    if abs(d) > 8.0 or r > lim: continue
                    if r > lim - 1.6:
                        if 108 <= y < 122: V[y, z, x] = HULL if (abs(d) % 1.7) < 0.3 or y == 108 else GLASS
                        continue
                    if y == 107: V[y, z, x] = TILE2 if (int(r) % 9 and abs(d) < 7.6) else MID; continue
                    if y == 106: continue
                    top = 124 - max(0.0, (r - 196) * 0.35)
                    if y < top:
                        V[y, z, x] = 0
                        if (abs(d) % 1.7) < 0.32 and y > top - 2.2: V[y, z, x] = MID
                        if (abs(d) % 1.7) < 0.2 and r > lim - 4 and y > 118: V[y, z, x] = HULL
                    elif y < top + 1.2 and int(r) % 12 == 4 and 0.5 < (abs(d) % 1.7) < 1.2 and r < 196: V[y, z, x] = LANTERN
                    continue
                wide = 14.4 if hall else 11.0
                topv = 130 if hall else 126
                door = not hall and q > 2.5 and abs(wrapd(a, 15.0 + 30.0 * int(a // 30.0))) * math.pi / 180 * r < DOOR_HALF   # the way in from a pier
                b = wide - max(0, y - (topv - 6)) - aq
                if aq > 15.2: continue
                if y == 107 and b > 0:
                    c = TILE if (int(q + 20) // 3 + int(f * 5)) % 2 else TILE2
                    if e < 0.7 or b < 1.4: c = MID
                    if abs(aq - 4.5) < 0.6: c = HULL
                    if 192 < a < 258 and abs(q + 3.0 * math.sin(a * 0.25)) < 0.75: c = AMBER if int(f * 10) % 2 else TRIM
                    V[y, z, x] = c
                    continue
                if y < 107: continue
                if b > 0 and y < topv:
                    c = A
                    if hall:
                        if e < 1.3 and b < 2.2: c = HULL
                        if e < 0.7 and 2.0 <= b < 3.2 and y == 113: c = LANTERN
                        if y == topv - 1 and int(aq) == 6 and int(s + 60) % 6 < 2: c = LIGHT
                    else:
                        if e < 1.2 and b < 1.7: c = HULL
                        if e < 1.6 and b < 2.6 and y < 110: c = MID
                        if e < 0.6 and 1.6 <= b < 2.8 and y == 113: c = LANTERN
                        if e < 0.6 and b < 1.7 and y in (118, 119): c = BLUE
                    # homes: two storeys of terraces along the outer side
                    if 102 <= a <= 168 and not hall and q > 0:
                        c = homes(q, y, a, f, e, bay, c)
                    # transit hall: tall panels of blue light between heavy ribs
                    if 192 <= a <= 258 and not hall:
                        if e < 2.2 and b < 3.0 - 0.12 * (y - 108): c = MID
                        elif b < 1.0 and 110 <= y <= 121 and (0.28 < f < 0.40 or 0.60 < f < 0.72): c = BLUE
                        elif y == 125 and 0.35 < f < 0.65 and aq < 3: c = AMBER
                    if door and y < 113: c = A          # nothing stands in it, the terraces of the homes go over it
                    if door and y == 113 and c == LANTERN: c = A
                    V[y, z, x] = c
                elif b > -3.6 and y < topv + 2 and not hall:
                    # window niches through the thick wall
                    if 109 <= y <= 114 and 0.17 < f < 0.83 and aq > 10.9 and bay % 2 == 0 and not (102 <= a <= 168 and q > 0) and not (192 <= a <= 258 and q > 0):
                        if y in (109, 114): continue
                        V[y, z, x] = GLASS if aq > 12.9 else 0
                        if aq > 12.9 and int(f * 14) % 4 == 0: V[y, z, x] = HULL
                    elif y >= 126 and aq < 4 and 0.3 < f < 0.7 and y == 126: V[y, z, x] = LIGHT
                    elif b > -1.0 and 109 <= y <= 113 and 0.2 < f < 0.8 and 12 < a < 78:
                        V[y, z, x] = GLOW if (y > 109 and int(f * 12) % 3) else WOOD   # shop fronts
                    elif b > -1.0 and y < 126: V[y, z, x] = MID if h2(bay, y // 3, 71) < 0.6 else (HULL if h2(bay, y // 3, 72) < 0.5 else DARK)
                elif hall and b > -1.0 and y < topv + 1: V[y, z, x] = GLOW if (y in (111, 112, 119, 120) and int(s + 60) % 5 in (1, 2, 3)) else (HULL if int(s + 60) % 5 == 0 else MID)


@njit(cache=True)
def homes(q, y, a, f, e, bay, c):
    stair = bay % 6 == 0        # between two docks, never in front of one
    if q > 7.5 and y <= 112: return front(f, y - 108, bay, 1)
    if q > 5.4 and y == 113: return HULL if q < 6.6 else MID
    if stair and 4.0 < q <= 5.4 and y < 114 and y - 108 < f * 12 - 2: return HULL
    if 5.4 < q < 6.5 and y == 114 and not (stair and f > 0.55): return MID if e > 1 else HULL
    if 4.4 < q <= 5.4 and 110 <= y <= 113 and h2(int(a * 3), 5, 6) < 0.34 and h2(int(a * 3), y, 8) < 0.8 and not stair: return VINE
    if 5.4 < q < 6.5 and y == 115 and h2(int(a * 2), 3, 8) < 0.45: return LEAF
    if q > 9.0 and 114 <= y <= 118: return front(f, y - 114, bay, 2)
    if q > 7.2 and y == 119: return HULL if q < 8.4 else MID
    if 7.2 < q < 8.3 and y == 120: return MID
    if 7.2 < q < 8.3 and y == 121 and h2(int(a * 2), 9, 8) < 0.5: return LEAF
    if 6.2 < q <= 7.2 and 116 <= y <= 119 and h2(int(a * 3), 11, 6) < 0.3 and h2(int(a * 3), y, 9) < 0.8: return VINE
    if q > 10.0 and y > 119: return GLOW if (y in (121, 122) and int(f * 10) % 3) else MID
    return c


@njit(cache=True)
def front(f, y, bay, s):
    """A house front: door, warm windows and a sill."""
    g = f * 15.0
    if h2(bay, s, 3) < 0.5: g = 15.0 - g
    if 3.0 < g < 5.0 and y < 3: return WOOD
    if y in (1, 2, 3) and (6.5 < g < 9.5 or 11 < g < 13): return GLOW if int(g * 2) % 3 else DARK
    if y == 4: return HULL
    return WALL if h2(bay, 7, s) < 0.35 else MID


@njit(parallel=True, cache=True)
def spoke_rooms(V):
    for y in prange(106, 121):
        for z in range(80, 432):
            for x in range(80, 432):
                dx, dz = x + 0.5 - 256.0, z + 0.5 - 256.0
                if abs(dx) < 7: lat, u = abs(dx), abs(dz)
                elif abs(dz) < 7: lat, u = abs(dz), abs(dx)
                else: continue
                if u < 41 or u > 158: continue
                e = abs((u - 60) % 12 - 6)
                if u < 61:
                    if lat < 6 and 108 <= y < 115: V[y, z, x] = 0
                    continue
                if u > 153 and lat > 5: continue
                if y == 107 and lat < 6: V[y, z, x] = LIGHT if (lat > 4.9 and int(u) % 6 == 0) else (BLUE if lat < 0.9 and int(u) % 12 in (0, 1) else (TILE if lat < 4 else TILE2))
                b = min(5.9, 5.9 - max(0, y - 115)) - lat
                if 108 <= y < 119 and b > 0:
                    c = A
                    if e > 5.2 and b < 1.2: c = HULL
                    if e > 5.5 and 1.0 <= b < 2.2 and y == 112: c = LANTERN
                    if u < 63 or u > 153: c = A
                    V[y, z, x] = c
                elif y == 119 and lat < 1.5 and e < 2: V[y, z, x] = LIGHT


@njit(parallel=True, cache=True)
def concourse(V):
    """The great hall under the dome: three floors of galleries round a floor with the hologram in the middle."""
    for y in prange(105, 146):
        for z in range(192, 320):
            for x in range(192, 320):
                r, a = polar(x, z)
                if r > 60: continue
                dx, dz = abs(x + 0.5 - 256.0), abs(z + 0.5 - 256.0)
                axis = min(dx, dz)
                f = ((a + 7.5) % 15.0) - 7.5                 # degrees from the nearest line between columns
                g = ((a) % 15.0) - 7.5                       # degrees from the nearest column
                lat = abs(g) * math.pi / 180 * r
                ceil = 142 - (r / 42.0) ** 2 * 7
                if r < 43:
                    if y == 107:
                        c = HULL if (int(r / 7) + int((a + 7.5) / 15)) % 2 else TILE
                        if abs(f) * math.pi / 180 * r < 0.6: c = TILE2
                        if 13.4 < r < 14.6: c = BLUE
                        if 14.6 <= r < 16 or 12.3 < r <= 13.4: c = DARK
                        if 27.2 < r < 28.4: c = TRIM
                        if r > 39: c = TILE2
                        V[y, z, x] = c
                    elif y >= 108:
                        if y < ceil:
                            c = A
                            if r < 8 and y == 108: c = HULL if r > 7 else MID
                            if r < 6.2 and y == 109: c = BLUE if r > 5.2 else DARK
                            if r < 2.4 and y == 110: c = BLUE
                            if lat < 1.6 and r > 40.2:
                                c = HULL
                                if r < 41.3 and lat < 0.6 and y > 109: c = BLUE if (y % 9) in (2, 3, 4, 5) else HULL
                            if 38.9 < r <= 40.2 and lat < 0.8 and y in (113, 122, 131): c = LANTERN
                            if lat < 0.8 and y > ceil - 2.4: c = HULL            # ribs of the ceiling
                            V[y, z, x] = c
                        elif y < ceil + 1.3:
                            c = MID if int(a / 7.5) % 2 else DARK
                            if 16 < r < 18.4 or 29 < r < 30.4: c = LIGHT if int(a / 3) % 5 else HULL
                            if r < 9: c = BLUE if r > 7.6 else DEEP
                            V[y, z, x] = c
                    continue
                # galleries
                if y == 107: V[y, z, x] = TILE2 if int(a / 3) % 5 else MID; continue
                if y < 108 or y > 133: continue
                road = axis < 6 and y < 115
                lev = 0 if y < 117 else (1 if y < 126 else 2)
                y0 = (108, 117, 126)[lev]
                h = y - y0
                slab = y in (116, 125, 133)
                c = A
                if slab: c = HULL if r < 44.2 else (LIGHT if 48 < r < 49.4 and int(a / 2.5) % 6 == 0 else MID)
                elif lat < 1.6 and r < 44.6: c = HULL
                elif r < 44.2 and lev > 0 and h == 0: c = HULL if lat < 3 or int(a) % 3 else GRATE
                elif r < 44.2 and h >= (6 if lev < 2 else 5) and lat < 3.4: c = HULL          # arches
                elif r < 44.2 and lev > 0 and h == 1 and h2(int(a), lev, 77) < 0.16: c = LEAF
                elif r > 55:
                    k = int(a / 15)
                    t = (a % 15.0) / 15.0
                    if h in (1, 2, 3, 4) and (0.16 < t < 0.42 or 0.62 < t < 0.88): c = GLOW if int(t * 30) % 4 else DARK
                    elif h < 4 and 0.46 < t < 0.58: c = WOOD
                    elif h == 5: c = (AMBER, BLUE, VIOLET)[int(h2(k, lev, 13) * 2.99)] if 0.2 < t < 0.84 else HULL
                    else: c = MID if h2(k, lev, 14) < 0.6 else WALL
                if road: c = A
                if axis < 6 and y == 115 and r > 44: c = LIGHT if int(r) % 4 == 0 and axis < 1 else HULL
                # stairs between the floors, four to a level
                sa = (a - (28 if lev == 0 else 48)) % 90.0
                st = sa * math.pi / 180 * 50
                if 47.5 < r < 51.5 and lev < 2 and 0 <= st < 13:
                    if y - y0 < st - 1 and y - y0 < 9 and st < 11 and not slab: c = HULL
                    elif slab: c = A if st < 9 else c
                elif 47.5 < r < 51.5 and slab and y < 130 and 0 <= st < 10: c = A
                V[y, z, x] = c


@njit(parallel=True, cache=True)
def atrium(V):
    for y in prange(144, 204):
        for z in range(204, 308):
            for x in range(204, 308):
                r, a = polar(x, z)
                dx, dz = abs(x + 0.5 - 256.0), abs(z + 0.5 - 256.0)
                axis = min(dx, dz)
                g = (a % 15.0) - 7.5
                lat = abs(g) * math.pi / 180 * r
                t = (r / 47.0) ** 2 + ((y - 168) / 31.0) ** 2
                if y >= 168 and t <= 1.0 and (r < 43 or y >= 170):
                    if t > 0.915:
                        m = abs(((a + 11.25) % 22.5) - 11.25) * math.pi / 180 * r
                        V[y, z, x] = HULL if m < 0.9 or y in (170, 171, 184) or r < 6 else GLASS
                        if r < 6 and y > 197: V[y, z, x] = HULL if r > 3 else BLUE
                    else: V[y, z, x] = 0
                    continue
                if y >= 170: continue
                if 43 <= r < 50 and 153 <= y <= 163 and abs(abs(g) - 7.5) < 4.6 and r < 49.2:
                    top = 163 - (1 if abs(abs(g) - 7.5) > 3.6 else 0)
                    if y <= top: V[y, z, x] = (GLASS if int((abs(g)) * 1.7) % 4 else HULL) if r > 47.9 else 0
                    if y == 158 and r > 47.9: V[y, z, x] = HULL
                    continue
                if r >= 43: continue
                if y == 149:
                    c = HULL if (int(r / 5) + int((a + 7.5) / 15)) % 2 else TILE
                    if 11.4 < r < 18.4 and axis >= 2.6: c = WATER
                    if 20.2 < r < 21.2: c = BLUE if int(a / 3) % 5 == 0 else TILE2
                    if r > 40: c = TILE2
                    V[y, z, x] = c
                elif y == 148: V[y, z, x] = BLUE if 13 < r < 14.2 or 16.6 < r < 17.6 else DARK
                elif y >= 150:
                    c = A
                    if r < 11.4:
                        hgt = 1 + (1 if r < 8.6 else 0) + (1 if r < 5.4 else 0)
                        if y - 150 < hgt: c = (HULL if r > 10.3 and axis > 2.6 else MOSS) if y - 150 == hgt - 1 or r > 10.3 else SOIL
                        if axis < 1.9 and r > 5.4 and y - 150 == hgt - 1: c = HULL
                        elif y - 150 == hgt and h2(x, z, 4) < 0.16 and axis > 2: c = LEAF
                    if 18.4 <= r < 19.6 and y == 150 and axis >= 2.6: c = HULL if int(a / 4) % 6 else BLUE
                    # garden beds
                    sg = abs(((a) % 45.0) - 22.5)
                    if 26 < r < 34 and sg < 13.5:
                        rim = r < 27.2 or r > 32.8 or sg > 11.6
                        if y == 150: c = HULL if rim else MOSS
                        elif y == 151 and not rim and h2(x, z, 9) < 0.42: c = LEAF
                        elif y == 151 and rim and sg > 12.2 and (r < 27.2 or r > 32.8): c = LANTERN
                    if lat < 1.5 and r > 41 and y < 168: c = HULL
                    if lat < 0.8 and 39.8 < r <= 41 and y in (154, 164): c = LANTERN
                    V[y, z, x] = c


def great_tree(V):
    """The tree in the middle of the atrium."""
    rng = np.random.default_rng(7)
    ends = []

    def limb(p, d, n, r0, r1):
        p, d = np.array(p, float), np.array(d, float)
        for i in range(n):
            r = r0 + (r1 - r0) * i / max(1, n - 1)
            q = int(math.ceil(r))
            for y in range(-q, q + 1):
                for z in range(-q, q + 1):
                    for x in range(-q, q + 1):
                        if x * x + z * z + y * y <= r * r + 0.3:
                            V[int(p[1]) + y, int(p[2]) + z, int(p[0]) + x] = BARK
            d += rng.normal(0, 0.09, 3)
            d /= np.linalg.norm(d)
            p += d * 0.8
        return p

    top = limb((255.5, 152, 255.5), (0.06, 1, -0.04), 16, 3.7, 2.4)
    for i in range(9):  # roots
        a = i * 40 + 11
        limb((255.5 + math.sin(math.radians(a)) * 2.5, 154, 255.5 + math.cos(math.radians(a)) * 2.5), (math.sin(math.radians(a)), -0.55, math.cos(math.radians(a))), 8, 1.5, 0.7)
    for i in range(9):
        a = i * 40 + rng.uniform(-9, 9)
        up = 0.5 + 0.4 * (i % 3)
        e = limb(top - np.array([0, (i % 3) * 1.6, 0]), (math.sin(math.radians(a)), up, math.cos(math.radians(a))), 13 + i % 3 * 2, 1.7, 0.7)
        ends.append((e, 6.4))
        for k in (-1, 1):
            b = math.radians(a + 26 * k)
            e2 = limb(e - np.array([math.sin(math.radians(a)) * 4, 1.5, math.cos(math.radians(a)) * 4]), (math.sin(b), 0.45, math.cos(b)), 7, 0.9, 0.5)
            ends.append((e2, 4.8))
    ends.append((top + np.array([0, 10, 0]), 7.5))
    for i, (e, r) in enumerate(ends):
        blob(V, e[0], e[1] + 1, e[2], r, r * 0.62, BLOSSOM, 200 + i, 0.3)


@njit(parallel=True, cache=True)
def hangar(V):
    for y in prange(65, 92):
        for z in range(204, 308):
            for x in range(204, 312):
                r, a = polar(x, z)
                dx, dz = x + 0.5 - 256.0, z + 0.5 - 256.0
                gate = dx > 30 and abs(dz) < 16 - max(0, y - 80) and r < 51
                if r >= 42 and not gate: continue
                lat = abs((a % 15.0) - 7.5) * math.pi / 180 * r
                if y == 66:
                    c = METAL if (int(dx + 64) // 4 + int(dz + 64) // 4) % 2 else DARK
                    if abs(abs(dz) - 15.0) < 0.8 and dx > -8: c = TRIM
                    if abs(dz) < 0.8 and dx > -30: c = AMBER if int(dx + 64) % 6 < 3 else TRIM
                    if gate and r > 42: c = AMBER if (int(dx) + int(dz + 64)) % 6 < 3 else DEEP
                    V[y, z, x] = c
                elif 67 <= y < 90:
                    if gate and r >= 42:
                        if y < 86: V[y, z, x] = 0
                        continue
                    c = A
                    if lat < 1.2 and r > 40 and not (dx > 30 and abs(dz) < 16): c = HULL
                    if y >= 86 and (int(dx + 64) % 12 < 2 or (y > 87 and int(dz + 64) % 12 < 2)): c = DARK
                    if y == 89 and int(dx + 64) % 12 in (6, 7) and int(dz + 64) % 12 in (5, 6, 7, 8): c = LIGHT
                    if y == 86 and int(dx + 64) % 12 == 1 and int(dz + 64) % 12 == 7: c = LANTERN
                    if y == 77 and r > 36.5 and dx < 28: c = GRATE if r > 37.6 else TRIM
                    if y == 78 and 36.5 < r < 37.7 and dx < 28 and int(a) % 6 == 0: c = HULL
                    if y in (76, 71) and lat < 0.8 and 38.8 < r <= 40: c = LANTERN if dx < 28 else A
                    V[y, z, x] = c
                elif y == 90 and r < 42: V[y, z, x] = DEEP


def pier_rooms(V):
    """The way from the ring through each gatehouse to the pads."""
    for i, ang in enumerate(PIERS):
        for u10 in range(1770, 1945, 4):
            for v10 in range(-85, 86, 4):
                u, v = u10 / 10, v10 / 10
                x, z = at(ang, u, v)
                x, z = int(x), int(z)
                wide = 5.0 if u < 183 or u > 190 else 8.0
                if abs(v) < wide:
                    V[108:115 if wide < 6 else 116, z, x] = 0
                    V[107, z, x] = AMBER if abs(abs(v) - 4.6) < 0.5 and int(u) % 4 < 2 else TILE
                    if 183 < u < 190: V[116, z, x] = LIGHT if abs(v) < 2 and 185 < u < 188 else MID
        for v, u in ((-7.4, 184.2), (7.4, 184.2), (-7.4, 189), (7.4, 189)):
            x, z = at(ang, u, v)
            V[108:111, int(z), int(x)] = HULL
            V[111, int(z), int(x)] = LANTERN
        x, z = at(ang, 186.6, 6.9)
        V[108, int(z), int(x)] = DARK
        V[109, int(z), int(x)] = TERMINAL
        V[110, int(z), int(x)] = HULL
        for u in (196, 208, 220, 232):     # low lights along the walkway
            for v in (-5.2, 5.2):
                x, z = at(ang, u, v)
                if V[107, int(z), int(x)]: V[107, int(z), int(x)] = LIGHT


def planting(V):
    """Trees, planters and other things made of blocks that stand on the floors."""
    def planter(x, z, y, half, id, h, rad, s):
        x, z = int(x), int(z)
        V[y, z - half:z + half + 1, x - half:x + half + 1] = HULL
        V[y, z - half + 1:z + half, x - half + 1:x + half] = MOSS
        for c in ((-half, -half), (half, half)): V[y + 1, z + c[0], x + c[1]] = LANTERN
        small_tree(V, x, y + 1, z, h, rad, id, s)

    for k in range(8):   # concourse
        planter(*at(22.5 + 45 * k, 31), 108, 2, LEAF, 5, 3.4, k)
        x, z = at(45 + 90 * (k // 2), 21, -2.5 if k % 2 else 2.5)
        if k % 2 == 0:
            V[108, int(z), int(x)] = DARK; V[109, int(z), int(x)] = TERMINAL; V[110, int(z), int(x)] = HULL
    for k in range(8):   # atrium
        x, z = at(22.5 + 45 * k, 30)
        small_tree(V, int(x), 151, int(z), 5, 3.6, BLOSSOM if k % 2 else LEAF, 20 + k)
    for b in range(72):  # ring
        a = b * 5 + 2.5
        if 12 < a < 78 and b % 3 == 1: planter(*at(a, 168), 108, 1, BLOSSOM, 5, 3.3, b)
        if 102 < a < 168 and b % 2 == 0:
            planter(*at(a, 159.5), 108, 1, LEAF if b % 4 else BLOSSOM, 4, 2.6, b)
        if 282 < a < 348 and b % 2 == 0 and abs(a - STAGE) > 6:
            planter(*at(a, 159.5), 108, 1, LEAF, 5, 3.2, b)
            planter(*at(a, 176.5), 108, 1, BLOSSOM, 4, 2.7, b + 100)
    for a, id in ((90, LEAF), (270, BLOSSOM)):   # halls
        x, z = at(a, 172)
        blob(V, x, 107, z, 5.4, 1.6, MOSS, 3, 0.0)
        for i in range(9): V[108 + i, int(z) - 1:int(z) + 1, int(x) - 1:int(x) + 1] = BARK
        blob(V, x, 118, z, 7.5, 4.6, id, 300 + a, 0.25)
    for v in (-14, -11, 11, 14):                 # workbenches in the west hall
        x, z = at(270, 158, v)
        V[108, int(z), int(x)] = CRAFTING_TABLE
    # stage on the promenade
    for s10 in range(-80, 81, 4):
        for u10 in range(1720, 1790, 4):
            x, z = at(STAGE, u10 / 10, s10 / 10)
            V[108, int(z), int(x)] = WOOD


def inside(V):
    ring_rooms(V)
    spoke_rooms(V)
    concourse(V)
    atrium(V)
    great_tree(V)
    hangar(V)
    pier_rooms(V)
    planting(V)
    black.hall(V)


def blocks():
    V = np.zeros((H, N, N), np.uint8)
    outside(V)
    inside(V)
    return V


@njit(parallel=True, cache=True)
def spread(L, op):
    """Light fades by one per block. The same rule as the game's mesher, over the whole station at once."""
    h, n, _ = L.shape
    for it in range(14):
        P = L.copy()
        for y in prange(1, h - 1):
            for z in range(1, n - 1):
                for x in range(1, n - 1):
                    if op[y, z, x]: continue
                    m = max(P[y - 1, z, x], P[y + 1, z, x], P[y, z - 1, x], P[y, z + 1, x], P[y, z, x - 1], P[y, z, x + 1])
                    if m > P[y, z, x] + 1: L[y, z, x] = m - 1


LIT = {"station_glow_window": 9, "station_blue": 8, "station_violet": 8, "station_lantern": 15, "station_light": 15, "station_amber": 10, "exchange_terminal": 8, "station_blossom": 5, "game_table": 11}


def lights(V):
    clear = np.array([p in ("air", "station_window", "station_barrier", "water", "station_vine", "station_leaves", "station_blossom") or p.startswith("game_table") for p in PALETTE])
    shade = np.array([p not in ("air", "station_window", "station_barrier", "water") and not p.startswith("game_table") for p in PALETTE])[V]
    sky = np.where(np.maximum.accumulate(shade[::-1], 0)[::-1], 0, 15).astype(np.uint8)
    lamp = np.array([LIT.get(p, 0) for p in PALETTE], np.uint8)[V]
    op = ~clear[V]
    spread(sky, op)
    spread(lamp, op)
    return sky, lamp


@njit(cache=True)
def pack(V, cx, cz, out):
    """Runs of equal blocks, x first, then z, then y: 16 bit length, 8 bit block."""
    n, last, run = 0, -1, 0
    for y in range(256):
        for z in range(cz * 32, cz * 32 + 32):
            for x in range(cx * 32, cx * 32 + 32):
                v = V[y, z, x]
                if v == last and run < 65535: run += 1; continue
                if run: out[n] = run & 255; out[n + 1] = run >> 8; out[n + 2] = last; n += 3
                last, run = v, 1
    out[n] = run & 255; out[n + 1] = run >> 8; out[n + 2] = last
    return n + 3


def gz(path, raw):
    with open(path, "wb") as f, gzip.GzipFile(fileobj=f, mode="wb", mtime=0, filename="") as g: g.write(raw)
    print("%-28s %8.1f KB" % (os.path.basename(path), os.path.getsize(path) / 1024))


def places():
    """Where people arrive: feet position and the way they look."""
    l = {}

    def put(id, name, ang, r, y=FLOOR, lat=0.0, look=0):
        x, z = at(ang, r, lat)
        ox, oz = out(ang + look)
        l[id] = {"name": name, "pos": [round(x, 2), y, round(z, 2)], "yaw": round(math.atan2(-ox, -oz), 4)}

    put("concourse", "Central Concourse", 180, 27, look=180)
    put("atrium", "The Atrium", 180, 34, ATRIUM_FLOOR, look=180)
    put("hangar", "Storage Hangar", 270, 28, HANGAR_FLOOR, look=180)
    put("deck", "Observation Deck", 0, 172)
    put("market", "The Market", 47.5, 168, look=-90)
    put("homes", "Residences", 137.5, 163, look=90)
    put("transit", "Transit Hall", 180, 160, look=0)
    put("promenade", "Promenade", 327, 168, look=-90)
    put("commons", "The Commons", 90, 158)
    put("workshops", "Workshops", 270, 158)
    for i, a in enumerate(PIERS): put("dock%d" % i, "Dock " + "ABCDEFGHIJKL"[i], a, 186.5)
    return l


def check_doors(V):
    """Every pier leads into the ring without a step, a wall or a piece of furniture in the way."""
    for i, ang in enumerate(PIERS):
        for u10 in range(1700, 2400, 4):
            for v10 in range(-44, 45, 4):
                x, z = (int(k) for k in at(ang, u10 / 10, v10 / 10))
                if u10 > 2340 or u10 > 1910 and abs(v10) > 38: continue       # the beacon, the posts along the edge
                assert V[107, z, x] and not V[108:112, z, x].any(), "dock %s is blocked %.1f out, %.1f aside, by %s" % ("ABCDEFGHIJKL"[i], u10 / 10, v10 / 10, [PALETTE[k] for k in V[107:112, z, x]])


def main():
    import decor, far
    t = time.time()
    V = blocks()
    d = decor.Decor(V)
    d.all()
    check_doors(V)
    for p in places().values():          # nobody arrives inside something
        x, y, z = int(p["pos"][0]), int(p["pos"][1]), int(p["pos"][2])
        assert not V[y:y + 2, z, x].any() and V[y - 1, z, x], "arrival point blocked: %s" % p
    sky, lamp = lights(V)
    print("blocks %.0f s, %d solid" % (time.time() - t, (V > 0).sum()))
    data = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../project/data/")
    buf = np.zeros(3 * 32 * 32 * 256 + 8, np.uint8)
    cols, offs = [], [0]
    for cz in range(N // 32):
        for cx in range(N // 32):
            n = pack(V, cx, cz, buf)
            cols.append(buf[:n].tobytes())
            offs.append(offs[-1] + n)
    gz(data + "station.map", np.array(offs, np.uint32).tobytes() + b"".join(cols))
    groups, blob = [], []
    gz(data + "station_far.map", far.build(V, sky, lamp))
    for name in d.g:
        p, c, l, i = decor.bake(d.g[name], sky, lamp)
        groups.append([name, len(p), len(i)])
        blob += [p.tobytes(), c.tobytes(), l.tobytes(), i.tobytes()]
    print("decorations: %d boxes in %d parts" % (sum(len(v) for v in d.g.values()), len(d.g)))
    gz(data + "station_decor.map", b"".join(blob))
    for b in d.banners:                 # light in front of each banner, for its shader
        x, y, z = b[0] + math.sin(b[3]) * 1.2, b[1] - b[5] * 0.4, b[2] + math.cos(b[3]) * 1.2
        b += [round(float(L[int(y), int(z), int(x)]) / 15, 2) for L in (sky, lamp)]
    js = {"width": N, "floor": FLOOR, "palette": PALETTE, "spawn": places()["concourse"], "places": places(), "pads": pads(), "gates": d.gates, "parts": groups,
          "banners": d.banners, "signs": d.signs, "shops": d.shops, "spots": d.spots, "fields": d.fields, "hologram": [C, 121.5, C, 8.5], "black": black.INFO}
    with open(data + "station.json", "w") as f: json.dump(js, f, separators=(",", ":"))
    np.savez("/tmp/station_debug.npz", V=V, s=sky, l=lamp)
    print("done in %.0f s" % (time.time() - t))


if __name__ == "__main__": main()
