"""Checks that a player can walk or swim to every chest of a place and back out again, without breaking or placing a block.
python3 design/places/worlds/_walk.py"""
import gzip, json, os, sys
from collections import deque
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.normpath(os.path.join(HERE, "../../../game/project/data"))
soft = {}
for f in ("blocks.json", "blocks.places.json", "blocks.loot.json"):
    if os.path.exists(os.path.join(DATA, f)):
        for b in json.load(open(os.path.join(DATA, f)))["blocks"]:
            soft[b["id"]] = 2 if b.get("shape") == "liquid" else 1 if b.get("shape") == "cross" or not b.get("solid", True) else 0


def unpack(p):
    raw = gzip.decompress(open(os.path.join(DATA, "places", p["id"] + ".place"), "rb").read())
    q, at = p["pieces"][0], 4
    n = q["w"] * q["d"]
    ln = np.frombuffer(raw, "<u2", n, at); at += 2 * n
    k = int(ln.sum())
    run, pal = np.frombuffer(raw, np.uint8, k, at), np.frombuffer(raw, np.uint8, k, at + k)
    v = np.zeros((n, q["h"]), np.uint8)
    i = 0
    for c in range(n):
        y = 0
        for _ in range(ln[c]):
            v[c, y:y + run[i]] = pal[i]; y += run[i]; i += 1
    return v.reshape(q["d"], q["w"], q["h"]).transpose(1, 2, 0)


def surroundings(v, names, down, sea):
    """0 solid, 1 free, 2 water, with a strip of open land around the place."""
    kind = np.array([9, 1] + [soft.get(n, 0) for n in names[2:]], np.uint8)[v]
    y = np.arange(v.shape[1])[None, :, None]
    kind = np.where(kind == 9, np.where(y <= down, 0, 2 if sea else 1), kind)
    kind = np.pad(kind, ((1, 1), (0, 3), (1, 1)), constant_values=0)
    kind[:, -3:] = 1
    kind[[0, -1], down + 1:] = 2 if sea else 1; kind[:, down + 1:, [0, -1]] = 2 if sea else 1
    return kind


def explore(kind, down, fall=3):
    """Every spot a player can get to from outside, and the ones they can also get home from. fall: how far they dare to drop."""
    room = (kind[:, :-1] > 0) & (kind[:, 1:] > 0)
    W, H, D = room.shape
    wet = kind[:, :-1] == 2
    hold = np.zeros_like(room); hold[:, 1:] = kind[:, :H - 1] == 0
    stand = room & (hold | wet)
    start = (0, down + 1, 0)
    def steps(x, y, z):
        for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = x + dx, z + dz
            if not (0 <= a < W and 0 <= b < D): continue
            if room[a, y, b]:
                t = y
                while t > 0 and not stand[a, t, b]: t -= 1
                if y - t <= fall or wet[a, t, b]: yield a, t, b
            elif y + 1 < H - 1 and room[a, y + 1, b] and room[x, y + 1, z] and stand[a, y + 1, b]: yield a, y + 1, b
        if wet[x, y, z] or (y and wet[x, y - 1, z]):
            for t in (y + 1, y - 1):
                if 0 <= t < H and room[x, t, z] and (wet[x, t, z] or wet[x, y, z]): yield x, t, z
    ways, back = {}, {}
    todo = deque([start]); ways[start] = None
    while todo:
        s = todo.popleft()
        for t in steps(*s):
            back.setdefault(t, []).append(s)
            if t not in ways: ways[t] = s; todo.append(t)
    home = {start}
    todo = deque([start])
    while todo:
        for s in back.get(todo.popleft(), []):
            if s not in home: home.add(s); todo.append(s)
    return ways, home


def pockets(kind, down):
    """Spots somebody can fall into, from any height, and never climb out of."""
    ways, home = explore(kind, down, 999)
    return [s for s in ways if s not in home]


def check(p):
    q = p["pieces"][0]
    v = unpack(p)
    down = -q["y"]
    kind = surroundings(v, p["palette"], down, "seabed" in p["pads"][0].get("flags", ""))
    ways, home = explore(kind, down)
    bad = 0
    for i, c in enumerate(p["chests"]):
        near = [(c["x"] + 1 + a, c["y"] + e, c["z"] + 1 + b) for a in range(-2, 3) for b in range(-2, 3) for e in (-2, -1, 0, 1)]
        ok = any(n in ways and n in home for n in near)
        go = any(n in ways for n in near)
        if not ok: bad += 1; print("  ", p["id"], "chest", i, (c["x"] - q["w"] // 2, c["y"] - down, c["z"] - q["d"] // 2), "can be reached but not left" if go else "can't be reached")
    trap = pockets(kind, down)
    print(p["id"], "chests", len(p["chests"]), "bad", bad, " trap cells", len(trap), )
    left, spots = set(trap), []
    while left:
        s = left.pop(); todo = [s]; n = 1
        while todo:
            x, y, z = todo.pop()
            for a in (-1, 0, 1):
                for e in (-1, 0, 1):
                    for b in (-1, 0, 1):
                        t = (x + a, y + e, z + b)
                        if t in left: left.remove(t); todo.append(t); n += 1
        spots.append((n, tuple(int(v) for v in np.array(s) - (q["w"] // 2 + 1, down, q["d"] // 2 + 1))))
    print("     holes nobody gets out of:", sorted(spots, reverse=True)[:6]) if spots else None
    return bad, trap


if __name__ == "__main__":
    for p in json.load(open(os.path.join(DATA, "places.worlds.json")))["places"]:
        if len(sys.argv) < 2 or p["id"] in sys.argv[1:]: check(p)
