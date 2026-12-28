"""Measurements of Meridian Station that the builder, the decorations and the game share.

Station coordinates are blocks in a 512 x 256 x 512 world. The centre is at x = z = 256.
Angles are compass degrees: 0 north (-Z, where Earth hangs), 90 east (+X), 180 south, 270 west.
"""
import math

N, H, C = 512, 256, 256.0
FLOOR = 108          # height of a walker's feet on the main deck (ring, spokes, docks, concourse)
RING = 168.0         # middle of the ring
RING_HALF = 14.0
PIERS = [15 + 30 * i for i in range(12)]
PAD_AT = [(199.0, -18.0), (199.0, 18.0), (226.0, -18.0), (226.0, 18.0)]  # along and across a pier
PAD_R = 13.0
DECK_HALF = 8.5      # degrees either side of north taken by the observation deck
NO_PAD = {(0, 0), (11, 1)}  # (pier, place): the deck's windows are there
HANGAR_FLOOR = 67
ATRIUM_FLOOR = 150
DOOR_HALF = 6.0      # nothing stands this far to either side of the way in from a pier
STAGE = 300.0        # the stage on the promenade, halfway between docks J and K
BLACK_FLOOR = 90     # the black market, see black.py

# block name in the game for every number the builder uses
PALETTE = ["air", "station_hull", "station_hull_mid", "station_hull_dark", "station_deep", "station_glow_window", "station_window",
           "station_blue", "station_violet", "station_lantern", "station_light", "station_tile", "station_tile_dark", "station_floor", "station_trim",
           "station_barrier", "exchange_terminal", "station_leaves", "station_blossom", "station_bark", "station_soil", "water", "station_wood",
           "station_wall", "station_vine", "station_amber", "station_grate", "station_moss", "crafting_table",
           "game_table", "game_table~part1", "game_table~part2", "game_table~part3"]
B = {n: i for i, n in enumerate(PALETTE)}


def at(ang, r, lat=0.0):
    """World x, z of a point r blocks out at a compass angle, moved lat blocks clockwise."""
    a = math.radians(ang)
    ox, oz = math.sin(a), -math.cos(a)
    return C + ox * r - oz * lat, C + oz * r + ox * lat


def out(ang):
    a = math.radians(ang)
    return math.sin(a), -math.cos(a)


def pads():
    l = []
    for i, ang in enumerate(PIERS):
        for j, (u, v) in enumerate(PAD_AT):
            if (i, j) in NO_PAD: continue
            x, z = at(ang, u, v)
            ox, oz = out(ang)
            ex, ez = at(ang, u, 3.5 if v > 0 else -3.5)      # where the pilot stands afterwards, on the pier
            l.append({"id": len(l), "pier": i, "exit": [round(ex, 2), FLOOR, round(ez, 2)], "pos": [round(x, 2), FLOOR, round(z, 2)], "yaw": round(math.atan2(-ox, -oz), 5), "dir": [round(ox, 5), round(oz, 5)]})
    return l
