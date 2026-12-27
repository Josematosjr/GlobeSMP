"""Stalls and workplaces for living towns: which blocks they are made of and where people stand, sit and look.

A plan is drawn as if the customers come from the south (+z). x runs from 0 to w-1, z from 0 (the back) to d-1 (the front).
blocks: [x, y, z, name, back] as in Piece.put. spots: [kind, x, z, looks], looks is n, e, s or w; x and z are the middles of
cells and may be fractions. game/tools/folk/plan.py finds a place for each plan and writes them to market.json; kit.py puts
them into the town when it is baked."""

#        shop        cloth      sign      on the counter                what stands behind
SHOPS = {
    "baker": ("orange", "bread", ["goods_bread", None, "goods_bread"], ["furnace~on", "barrel", None]),
    "cook": ("red", "mug", ["goods_greens", None, "goods_fish"], ["furnace~on", "crate", None]),
    "grocer": ("green", "apple", ["goods_fruit", None, "goods_greens"], ["crate", "barrel", None]),
    "fisher": ("light_blue", "fish", ["goods_fish", None, "goods_fish"], ["barrel", "barrel", None]),
    "farmer": ("lime", "apple", ["goods_greens", None, "goods_fruit"], ["hay_bale", "hay_bale", None]),
    "miner": ("grey", "pick", ["goods_ore", None, "goods_ore"], ["crate", "barrel", None]),
    "gems": ("purple", "gem", ["goods_gems", None, "goods_gems"], ["bookcase", "barrel", None]),
    "scholar": ("blue", "book", ["goods_books", None, "desk_globe"], ["bookcase", "bookcase", None]),
    "carpenter": ("brown", "saw", ["vase", None, "goods_flowers"], ["crafting_table", "crate", None]),
    "outfitter": ("cyan", "coin", ["goods_parts", None, "goods_bread"], ["crate", "barrel", None]),
    "mechanic": ("light_grey", "gear", ["goods_parts", None, "goods_parts"], ["crate", "crate", None]),
}


def roof(b, w, d, cloth, y=2):
    for x in range(w):
        for z in range(d): b.append([x, y, z, cloth + "_awning", "n"])


def posts(b, wood, at):
    for x, z in at:
        for y in (0, 1): b.append([x, y, z, wood + "_fence", "n"])


def stall(shop, wood, wide=5):
    cloth, sign, goods, back = SHOPS[shop]
    w, d, b = wide, 3, []
    roof(b, w, d, cloth)
    posts(b, wood, [(0, 0), (w - 1, 0), (0, 2), (w - 1, 2)])
    for x in range(1, w - 1): b.append([x, 0, 2, "market_counter", "n"])
    for x, g in zip(range(1, w - 1), goods):
        if g: b.append([x, 1, 2, g, "n"])
    for x, g in zip((1, 3, 2), back):
        if g: b.append([x, 0, 0, g, "n"])
    b.append([3, 1, 0, "lantern", "n"])
    b.append([0, 2, 3, "sign_" + sign, "n"])
    s = [["counter", 2, 1, "s"]] + [["browse", x, 3.55, "n"] for x in (1, 2.1, 3.2)]
    return {"w": w, "d": d, "blocks": b, "spots": s}


def smithy(wood):
    w, d, b = 6, 3, []
    roof(b, w, d, "black")
    posts(b, wood, [(0, 0), (5, 0), (0, 2), (5, 2)])
    for x, y, z, n in [(1, 0, 0, "furnace~on"), (2, 0, 0, "barrel"), (4, 0, 0, "grindstone"), (3, 0, 2, "anvil"), (1, 0, 2, "market_counter"), (1, 1, 2, "goods_ore"), (2, 1, 0, "lantern"), (0, 2, 3, "sign_anvil")]: b.append([x, y, z, n, "n"])
    return {"w": w, "d": d, "blocks": b, "spots": [["anvil", 3, 1, "s"], ["browse", 1.2, 3.55, "n"], ["browse", 4.2, 3.55, "n"]]}


def tailor(wood):
    w, d, b = 6, 3, []
    roof(b, w, d, "magenta")
    posts(b, wood, [(0, 0), (5, 0), (0, 2), (5, 2)])
    for x, y, z, n in [(1, 0, 0, "cloth_shelf"), (2, 0, 0, "cloth_shelf"), (4, 0, 0, "barrel"), (4, 1, 0, "lantern"), (1, 0, 2, "market_counter"), (2, 0, 2, "market_counter"), (3, 0, 2, "market_counter"), (1, 1, 2, "goods_cloth"), (3, 1, 2, "goods_cloth"),
                       (4, 0, 2, "tailor_dummy"), (0, 2, 3, "sign_needle")]: b.append([x, y, z, n, "n"])
    return {"w": w, "d": d, "blocks": b, "spots": [["counter", 2, 1, "s"], ["browse", 1, 3.55, "n"], ["browse", 2.2, 3.55, "n"], ["browse", 4, 3.55, "n"]]}


def barber(wood, style=0):
    """0: a pink tent with one chair. 1: two chairs under the open sky beside a parasol. 2: a long red and white awning, two chairs."""
    w, d, b = 5, 4, []
    if style == 0:
        roof(b, w, 3, "pink")
        posts(b, wood, [(0, 0), (4, 0), (0, 2), (4, 2)])
        for x, y, z, n, k in [(2, 0, 0, "vanity_table", "n"), (1, 0, 0, "barrel", "n"), (1, 1, 0, "lantern", "n"), (3, 0, 0, "crate", "n"), (2, 0, 1, "barber_chair", "s"), (4, 0, 3, "barber_pole", "n"), (0, 2, 3, "sign_scissors", "n")]: b.append([x, y, z, n, k])
        return {"w": w, "d": d, "blocks": b, "spots": [["counter", 1, 1.9, "e"], ["browse", 2.4, 3.6, "n"], ["wait", 1.2, 4.4, "n"]]}
    if style == 1:
        for x, y, z, n, k in [(0, 0, 0, "barber_pole", "n"), (2, 0, 0, "crate", "n"), (2, 1, 0, "lantern", "n"), (4, 0, 0, "parasol", "n"), (4, 0, 2, wood + "_chair", "e")]: b.append([x, y, z, n, k])
    else:
        for x in range(w):
            for z in range(3): b.append([x, 2, z, ("red" if x % 2 == 0 else "white") + "_awning", "n"])
        posts(b, wood, [(0, 0), (4, 0), (0, 2), (4, 2)])
        for x, y, z, n, k in [(2, 0, 0, "barrel", "n"), (2, 1, 0, "lantern", "n"), (4, 0, 3, "barber_pole", "n"), (0, 0, 3, "potted_plant", "n"), (2, 2, 3, "sign_scissors", "n")]: b.append([x, y, z, n, k])
    for x in (1, 3): b += [[x, 0, 0, "vanity_table", "n"], [x, 0, 1, "barber_chair", "s"]]
    return {"w": w, "d": d, "blocks": b, "spots": [["counter", 2, 1.3, "s"], ["browse", 2, 3.7, "n"], ["wait", 3.2, 4.4, "n"]]}


def tavern(wood):
    w, d, b = 8, 6, []
    roof(b, w, 3, "yellow")
    posts(b, wood, [(0, 0), (7, 0), (0, 2), (7, 2)])
    for x in (1, 2): b.append([x, 0, 0, "keg", "n"])
    for x in range(1, 6): b.append([x, 0, 2, "market_counter", "n"])
    for x, y, z, n, k in [(4, 0, 0, "furnace~on", "n"), (5, 0, 0, "barrel", "n"), (5, 1, 0, "lantern", "n"), (1, 1, 2, "goods_bread", "n"), (4, 1, 2, "tea_set", "n"), (0, 2, 3, "sign_mug", "n"),
                          (2, 0, 4, wood + "_table", "n"), (1, 0, 4, wood + "_chair", "w"), (3, 0, 4, wood + "_chair", "e"), (2, 1, 4, "lantern", "n"),
                          (6, 0, 4, wood + "_table", "n"), (5, 0, 4, wood + "_chair", "w"), (7, 0, 4, wood + "_chair", "e"), (6, 1, 4, "tea_set", "n")]: b.append([x, y, z, n, k])
    s = [["counter", 3, 1, "s"], ["browse", 2.6, 2.95, "n"], ["table", 1, 4, "e"], ["table", 3, 4, "w"], ["table", 5, 4, "e"], ["table", 7, 4, "w"]]
    return {"w": w, "d": d, "blocks": b, "spots": s}


def seats(wood):
    b = [[0, 0, 0, "bench", "n"], [1, 0, 0, "bench", "n"], [2, 0, 0, "goods_flowers", "n"]]
    return {"w": 3, "d": 1, "blocks": b, "spots": [["bench", 0, 0, "s"], ["bench", 1, 0, "s"]]}


def rent(wood):
    """An empty stall that a player can rent, see game/project/scripts/server/part_stalls.gd."""
    w, d, b = 3, 3, []
    roof(b, w, d, "white")
    posts(b, wood, [(0, 0), (2, 0), (0, 2), (2, 2)])
    for x, y, z, n in [(1, 0, 2, "trade_counter"), (1, 0, 0, "crate"), (1, 1, 0, "lantern"), (0, 2, 3, "sign_coin")]: b.append([x, y, z, n, "n"])
    return {"w": w, "d": d, "blocks": b, "spots": []}


def table(wood):
    """A Game Table and the room its stools need, see game/project/scripts/server/game_seats.gd."""
    return {"w": 4, "d": 4, "blocks": [[1, 0, 1, "game_table", "n"]], "spots": []}


YARD = 25


def yard(deck, rim, box):
    """Where a ship is worked on: level ground of 25 by 25 under the open sky, open to the south. Everything that stands
    there stays in the outer two rows, so the ship has 21 by 21. y 0 is the first free block, the ground lies at -1."""
    b, n = [], YARD
    for x in range(n):
        for z in range(n):
            e = min(x, z, n - 1 - x, n - 1 - z)
            c = max(abs(x - 12), abs(z - 12))
            line = (c == 8 and (abs(x - 12) > 4 and abs(z - 12) > 4)) or (x == 12 and z in (3, 4, 5)) or (z == 4 and x in (11, 13)) or (z == 5 and x in (10, 14)) # corners, and an arrow for the nose
            b.append([x, -1, z, "pad_lamp" if e == 2 and (x - 2) % 5 == 0 and (z - 2) % 5 == 0 else rim if e == 1 else "hazard_stripe" if e == 2 else "orange_trim" if line else deck, "n"])
            for y in range(16): b.append([x, y, z, "air", "n"])
    put = lambda x, y, z, name, k="n": b.append([x, y, z, name, k])
    for x in (0, 24): # masts with lamps at the corners
        for z in (0, 24):
            for y in range(6): put(x, y, z, "girder_steel")
            put(x, 6, z, "amber_lamp")
    for x in range(3, 7):
        for y in range(2): put(x, y, 0, box); put(x, y, 1, box)      # a container and the parts beside it
    for x, y, name in [(8, 0, "crate"), (9, 0, "crate"), (8, 1, "goods_parts"), (10, 0, "barrel"), (15, 0, "market_counter"), (16, 0, "market_counter"), (17, 0, "market_counter"), (15, 1, "goods_parts"), (17, 1, "lantern"),
                       (19, 0, "barrel"), (20, 0, "barrel"), (21, 0, "crate")]: put(x, y, 0, name)
    for x in range(14, 19): put(x, 1, 0, "tool_rack") if x in (16,) else None
    for z, name in [(5, "crate"), (6, "barrel"), (13, "anvil"), (14, "grindstone")]: put(0, 0, z, name, "w")
    for z, name in [(7, "barrel"), (8, "barrel"), (16, "crate"), (17, "crate")]: put(24, 0, z, name, "e")
    put(24, 1, 16, "goods_parts", "e")
    return {"w": n, "d": n, "blocks": b, "spots": []}


def plan(shop, wood="oak", style=0):
    if shop == "barber": return barber(wood, style)
    if shop in SHOPS: return stall(shop, wood)
    return {"smith": smithy, "tailor": tailor, "tavern": tavern, "bench": seats, "rent": rent, "table": table}[shop](wood)


def turned(p, t):
    """The same plan turned t quarters, as Piece.put turns furniture: from the south to the east, the north, the west."""
    def go(x, z):
        for _ in range(t): x, z = z, -x
        return x, z
    side = lambda k: "nwse"[("nwse".index(k) + t) % 4]
    c = [go(x, z) for x in (0, p["w"] - 1) for z in (0, p["d"] - 1)]
    x0, z0 = min(q[0] for q in c), min(q[1] for q in c)
    at = lambda x, z: tuple(round(v - o, 2) for v, o in zip(go(x, z), (x0, z0)))
    w, d = (p["w"], p["d"]) if t % 2 == 0 else (p["d"], p["w"])
    sides = [] if p["d"] < 3 else [[int(v) for v in at(x, 1)] for x in (-1, p["w"])] # the ways in behind the counter
    return {"w": w, "d": d, "turn": t, "sides": sides, "blocks": [[int(at(x, z)[0]), y, int(at(x, z)[1]), n, side(k)] for x, y, z, n, k in p["blocks"]], "spots": [[s[0], *at(s[1], s[2]), side(s[3])] for s in p["spots"]]}
