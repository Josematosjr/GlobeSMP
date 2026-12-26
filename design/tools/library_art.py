"""Paints the block library (library.py) in the official art style. make_textures.py asks here first."""
import numpy as np


def painters(m):
    """m: the module make_textures, for its brushes."""
    X, Y, N, EDGE = m.X, m.Y, m.N, m.EDGE
    cells, tones, bevel, stone, boulder, strata, speckle, vein, smooth, soil, gravel, sand, snow, ice, crystal, polished, tiles, brick, metal, coral = (getattr(m, k) for k in
        "cells tones bevel stone boulder strata speckle vein smooth soil gravel sand snow ice crystal polished tiles brick metal coral".split())

    CLOD, CHIP, SPOT, DASH, FLECK, marks = m.CLOD, m.CHIP, m.SPOT, m.DASH, m.FLECK, m.marks
    def soft(T, c, k=0.6): return T.c + (m.rgb(c) - T.c) * k   # a second colour stays close to the first, so a whole wall of it is calm

    def blobs(T, col, n, sizes=(), t=0.0, glow=None, rim=0.0):
        """A few bold chips lying in the block."""
        marks(T, max(2, round(n * .55)), CHIP if len(sizes) > 2 or not sizes else CLOD, 0, 1, m.rgb(col) if glow else soft(T, col, .75), glow)

    def wavy(T, amp, cols, wide=3.0):
        """One or two stepped bands across a flat block, as in stone that was once soft."""
        m.patches(T, 0.2 * amp, 3, 4, 1.6); marks(T, 3, DASH, -0.45 * amp, 1)
        up = np.array([0, 0, 0, 1, 1, 2, 2, 2, 2, 2, 2, 1, 1, 0, 0, 0])
        for k, (_, c) in enumerate(cols): q = (Y + up[(X + 7 * k) % 16] - (3, 11)[k % 2]) % 16; T.put(q < (3, 2)[k % 2], soft(T, c, .55), 0)
        if not cols: T.t[(Y + up - 4) % 16 < 2] = -0.4 * amp; T.t[(Y + up - 12) % 16 < 2] = 0.4 * amp

    def vein(T, col, n=2, width=1):
        """A bold line that climbs in steps from edge to edge."""
        for k in range(min(n, 2)):
            x = int(T.r.integers(0, 16)); d = 1 if (k + len(col)) % 2 else -1
            if n < 2 and T.r.random() < .5: d = -d
            for y in range(16):
                for w in range(2 if y % 4 == 1 else 1): T.px((x + d * w) % 16, y, soft(T, col, .7))
                if y % 4 == 1: x += d
                if y % 8 == 5: x += d

    def holes(T, n=9, amp=0.7): m.patches(T, 0.25); marks(T, 3, CLOD[3:4], -0.9 * amp, 1); marks(T, max(3, n // 3), SPOT, -1.1 * amp, 1)

    def pebbles(T, cols, base=-1.5):
        ids, seam = cells(T.r, 4, 4, 0.8, 1.15); which = tones(T.r, 16, range(len(cols) + 1))[ids]
        for i, c in enumerate(cols): T.put(which == i, soft(T, c, .55))
        T.over[seam] = np.nan; T.t[seam] = -1.0

    def facets(T, amp=1.0):
        ids, seam = cells(T.r, 3, 3, 0.95, 0.9); T.t += tones(T.r, 9, [-0.45, 0, 0.4, 0.15, -0.2])[ids] * amp; T.t[seam & (tones(T.r, 9, [1, 1, 0])[ids] > 0)] = 0.9 * amp

    def rings(T, col, spots, glow=None):
        for x, y, q in spots[:1]:
            d = np.maximum(np.abs(X - 7 - 0 * x), np.abs(Y - 7)); T.put((d < 6) & (d % 2 == 1), soft(T, col, .5), 0, glow)

    def thin(T, amp=1.0): T.t += np.array([0, 0, 0, -0.6, 0.35, 0.35, 0, 0, -0.6, 0, 0, 0.35, 0.35, 0.35, -0.6, 0])[Y] * amp

    def litter(T, cols, needles=False):
        for k, c in enumerate(cols[:3]): marks(T, 3, DASH[3:4] + CLOD[3:4] if needles else CLOD[:3], 0, 1, soft(T, c, .75))
        marks(T, 2, CLOD, -0.7, 1)

    def moss(T, dots=None, glow=None):
        marks(T, 2, CLOD[3:5], 0, 3, m.rgb(dots), glow * .5) if dots else None; m.turf(T, 0, 1.0)

    def cap(T, spot=None):
        m.patches(T, 0.4); marks(T, 4, CLOD, -0.55, 1); marks(T, 3, DASH[3:4], 0.6, 1)
        if spot:
            for x, y, w, h in ((2, 2, 4, 3), (10, 5, 4, 4), (4, 10, 4, 4)): T.put((X >= x) & (X < x + w) & (Y >= y) & (Y < y + h), spot)

    def concrete(T): m.patches(T, 0.13); marks(T, 3, DASH[3:4], -0.3, 2); T.t[0] = 0.3; T.t[15] = -0.55; T.depth = 0.5

    def carve(T, disc=True):
        polished(T); f = EDGE == 2; T.t[f] -= 1.5; T.t[EDGE == 3] += 0.5
        d = np.abs(X - 7.5) + np.abs(Y - 7.5); T.t[(d < 5) & (d >= 3)] -= 1.4; T.t[(d < 3)] += 0.6

    def mosaic(T, cols):
        k = np.maximum(np.abs(X - 7.5), np.abs(Y - 7.5)).astype(int) // 2 + ((X // 4 + Y // 4) % 2) * 2
        for i, c in enumerate(cols): T.put(k % len(cols) == i, c)
        T.t[:] = 0

    def crack(T, base=brick):
        base(T); x, y = 4, 0
        while y < 16:
            T.t[y, x % 16] -= 2.0; T.t[y, (x + 1) % 16] += 0.5; y += 1; x += int(T.r.integers(-1, 2))

    def striped(T):
        q = (X // 2 + Y) % 8; T.t[q < 2] = 1.0; T.t[q == 4] = -0.35

    def fossil(T):
        stone(T, 0.6, 0.2)
        for cx, cy, q in ((7, 7, 5.2),):
            d = np.hypot(X - cx, Y - cy); a = np.arctan2(Y - cy, X - cx); s = (d - (a + np.pi) / (2 * np.pi) * 2) % 2
            T.put((d < q) & (s < 1), "#f0e4c6", 0.2); T.t[(d < q) & (s >= 1)] = -0.9

    def dots_glow(T, col, n=10, base=lambda T: stone(T, 0.8, 0.3)): marks(T, 3, SPOT + CLOD[:3], 0, 2, col, 0.7); base(T)

    def shell(T):
        smooth(T, 0.5)
        for cx, cy in ((4, 6), (12, 4), (8, 13)):
            d = np.hypot(X - cx, (Y - cy) * 1.2); f = (np.arctan2(Y - cy - 3, X - cx) * 5).astype(int) % 2 == 0
            T.put((d < 3.4) & (Y <= cy + 1), "#ffeee4", np.where(f, 0.4, -0.7))

    def bricks_of(base): return lambda T: (base(T), setattr(T, "t", T.t * 0.35), brick(T))
    def polish_of(base): return lambda T: (base(T), setattr(T, "t", T.t * 0.45), polished(T))

    P = {
        "andesite": lambda T: speckle(T, 0.7, -0.8), "diorite": lambda T: (stone(T, 0.4, 0.1), blobs(T, "#5a5c62", 7, ((1, 1), (2, 1), (1, 2)), 0.2), blobs(T, "#f2f0ec", 5, ((2, 1), (2, 2)), 0.3)),
        "rhyolite": lambda T: wavy(T, 0.8, [(2, "#d8aa9c"), (4, "#8f6860")]), "gneiss": lambda T: wavy(T, 0.9, [(1, "#5d585c"), (3, "#c9beb4")], 2.7), "shale": thin, "chalk": lambda T: smooth(T, 0.7),
        "tuff": lambda T: (soil(T, 0.7), blobs(T, "#5e584c", 5, ((1, 1), (2, 1)), 0)), "quartzite": facets, "serpentine": lambda T: (stone(T, 0.9, 0.2), vein(T, "#8fd09a", 2), vein(T, "#2c4f3e", 1)), "conglomerate": lambda T: pebbles(T, ["#b9a68c", "#6e6a66", "#a0705a"]),
        "rose_marble": lambda T: (stone(T, 0.35, 0.0, 3, 3), vein(T, "#f6e2dc", 2), vein(T, "#b0766e", 1)), "black_marble": lambda T: (stone(T, 0.5, 0.0, 3, 3), vein(T, "#d8d4dc", 2)), "jadestone": lambda T: (stone(T, 0.8, 0.1, 3, 3), vein(T, "#a8ecc8", 2), bevel(T, 0.5)), "pumice": holes,
        "dripstone": lambda T: (m.bark(T), setattr(T, "t", T.t * 0.6)), "flowstone": lambda T: wavy(T, 0.8, [(2, "#f1e2c0"), (5, "#c0a478")], 2.4),
        "teal_rock": lambda T: boulder(T, 0.9, -1.3), "ribbon_stone": lambda T: wavy(T, 1.0, [(1, "#d8864a"), (4, "#5c3a78")], 2.6), "whorl_stone": lambda T: marks(T, 5, m.drawn("XXXX/X..X/XX.X", "XXX/X.X/X.."), 0.6, 1), "bubble_rock": lambda T: holes(T, 12, 0.9),
        "anorthosite": lambda T: facets(T, 0.6), "breccia": lambda T: pebbles(T, ["#c2c1c6", "#5e5c64"], -1.0), "scoria": lambda T: holes(T, 13, 0.8), "brimstone": lambda T: (boulder(T, 0.9, -1.3), blobs(T, "#ecd23c", 7, ((2, 1), (1, 2), (2, 2)), 0.2)), "iron_crust": lambda T: (boulder(T, 1.0, -1.4), blobs(T, "#c0683c", 6)),
        "frost_rock": lambda T: (stone(T, 0.8, 0.35), blobs(T, "#eef8ff", 6, ((3, 1), (2, 1), (2, 2)), 0.2)), "malachite": lambda T: (stone(T, 0.5, 0.0), rings(T, "#6fe0a8", ((5, 5, 5), (13, 12, 4))), rings(T, "#1c6f50", ((5, 5, 4),))), "azurite": lambda T: (facets(T, 1.0), blobs(T, "#7fb0ff", 6, ((1, 1), (2, 1)), 0.3)),
        "banded_iron": lambda T: (thin(T, 0.5), T.put((Y % 6 == 1) | (Y % 6 == 2), "#4a4a54", np.where(Y % 6 == 1, 0.5, -0.4))), "fossil_rock": fossil,
        "shell_sand": lambda T: (sand(T), blobs(T, "#fff4ec", 5, ((2, 2), (2, 1)), 0.2, None, 0.8), blobs(T, "#e8a898", 3, ((2, 1), (1, 1)))), "river_stones": lambda T: pebbles(T, ["#a7a49c", "#6d727a"]), "peat": lambda T: (soil(T, 0.9), blobs(T, "#6b5138", 6, ((3, 1), (2, 1)))),
        "silt": sand, "cracked_mud": lambda T: boulder(T, 0.35, -2.0), "permafrost": lambda T: (soil(T, 0.8), blobs(T, "#cfe6f4", 6, ((2, 1), (3, 1), (1, 1)), 0.2)), "leaf_litter": lambda T: litter(T, ["#c87c30", "#d8a23c", "#8f4a28", "#b45a2a"]), "pine_litter": lambda T: litter(T, ["#96703c", "#544028", "#7f8a44"], True),
        "golden_moss": moss, "red_moss": moss, "star_moss": lambda T: moss(T, "#bfe4ff", 0.8), "spore_soil": lambda T: (soil(T, 1.0), blobs(T, "#d89ae0", 7, ((1, 1), (2, 1)), 0.2)), "titan_dust": lambda T: m.craters(T, 2), "sparkle_snow": lambda T: (snow(T), blobs(T, "#ffffff", 7, ((1, 1),), 0.8, 0.25), blobs(T, "#c4def4", 4, ((1, 1), (2, 1)))),
        "red_clay": smooth, "white_clay": smooth, "blue_clay": smooth,
        "lichen_rock": lambda T: (stone(T, 0.8, 0.3), blobs(T, "#a8b06a", 7, ((2, 2), (3, 2), (2, 1)), 0.1), blobs(T, "#d0a850", 3, ((2, 1), (1, 1)))), "glow_moss_block": lambda T: moss(T, "#c0ffdc", 0.9), "glowworm_rock": lambda T: (marks(T, 1, CLOD[:3], 0, 2, "#5ce6f0", 0.45), m.ROCK["slate"](T)), "lumen_rock": lambda T: dots_glow(T, "#ffd884", 14, lambda T: boulder(T, 0.9, -1.3)),
        "root_block": lambda T: (soil(T, 0.6), vein(T, "#a8835a", 4), vein(T, "#4a3422", 2)), "red_mushroom_block": lambda T: cap(T, "#f4e8dc"), "brown_mushroom_block": lambda T: cap(T), "geode_shell": lambda T: (boulder(T, 0.8, -1.0), blobs(T, "#8a84a0", 5)),
        "tide_stone": lambda T: (stone(T, 0.9, 0.3), blobs(T, "#8fd0c4", 6, ((2, 1), (1, 2), (2, 2)), 0.1)), "barnacle_rock": lambda T: (stone(T, 0.8, 0.2), [T.put((np.hypot(X - x, Y - y) < q) & (np.hypot(X - x, Y - y) >= q - 1.1), "#e2ddce", np.where(Y < y, 0.4, -0.4)) for x, y, q in ((4, 4, 2.4), (11, 6, 2.0), (6, 12, 2.2), (13, 13, 1.8))]),
        "sea_moss_rock": lambda T: (stone(T, 0.8, 0.3), m.mossy(T, "#4f9a48")), "shell_block": shell, "vent_rock": lambda T: (boulder(T, 0.9, -1.2), blobs(T, "#d0a040", 4, ((1, 1), (2, 1)))), "kelp_mat": lambda T: (T.t.__iadd__(tones(T.r, 8, [-1.0, -0.2, 0.5, 0.9])[((X + Y // 3) // 2) % 8]), blobs(T, "#7f9a38", 6, ((1, 3), (2, 2)), 0.1)),
        "brain_coral": lambda T: (smooth(T, 0.4), vein(T, "#b04a70", 4), vein(T, "#ffb8cc", 2)), "striped_ice": striped, "rock_salt": lambda T: facets(T, 1.3), "glow_sponge": m.sponge,
        "smooth_stone": polished, "carved_stone": carve, "carved_sandstone": carve, "smooth_sandstone": polished, "quartz_block": polished, "cracked_bricks": crack, "terracotta": lambda T: concrete(T), "terracotta_tiles": tiles, "concrete_tiles": tiles, "copper_roof": m.shingles, "quartz_pillar": lambda T: T.t.__iadd__(np.choose(X % 4, [0.6, 0.2, -0.2, -0.9])),
        "checker_tiles": lambda T: (T.put((X // 8 + Y // 8) % 2 == 0, "#e4e0d8", np.where((X % 8 == 0) | (Y % 8 == 0), 0.5, np.where((X % 8 == 7) | (Y % 8 == 7), -0.6, 0))), T.put((X // 8 + Y // 8) % 2 == 1, "#34343c", np.where((X % 8 == 0) | (Y % 8 == 0), 0.7, 0))),
        "mosaic_blue": lambda T: mosaic(T, ["#2f5fa8", "#4f98d0", "#e8e2d0", "#2a4a80", "#6fc0c8"]), "mosaic_gold": lambda T: mosaic(T, ["#d8a83c", "#f2d070", "#8a3a2c", "#e8e2d0", "#b8802c"]),
        "cinder_block": lambda T: (concrete(T), [T.put((X >= x) & (X < x + 4) & (Y > 3) & (Y < 12), "#3c3d42", np.where(Y == 4, -0.8, 0.2)) for x in (3, 9)], T.t.__setitem__(EDGE == 0, -0.8)), "reinforced_concrete": lambda T: (concrete(T), [T.put((np.abs(X - x) < 1.1) & (np.abs(Y - y) < 1.1), "#5a4238", 0.2) for x in (3, 12) for y in (3, 12)], T.t.__setitem__(EDGE == 1, -0.7)),
        "corrugated_metal": lambda T: T.t.__iadd__(np.choose(X % 4, [1.0, 0.3, -0.5, -1.3])), "steel_beam": lambda T: (T.t.__iadd__(np.where(Y < 3, 0.9, np.where(Y > 12, -0.6, -1.0))), T.t.__setitem__(Y == 3, -2.0), T.t.__setitem__(Y == 12, 0.6), [T.px(x, y, "#a8b0ba", 0.4) for x in (2, 7, 12) for y in (1, 14)]),
        "parquet": lambda T: (T.t.__iadd__(np.where((X // 8 + Y // 8) % 2 == 0, np.array([0.5, -0.3])[(X // 4) % 2], np.array([0.2, -0.5])[(Y // 4) % 2])), T.t.__setitem__(((X // 8 + Y // 8) % 2 == 0) & (X % 4 == 3) | ((X // 8 + Y // 8) % 2 == 1) & (Y % 4 == 3), -1.6)),
    }
    for g in ("ruby", "sapphire", "emerald", "diamond", "sunstone", "fire_opal"):
        P[g + "_block"] = lambda T, g=g: (T.t.__iadd__(np.where(EDGE == 0, np.where((X == 0) | (Y == 0), 1.0, -1.4), np.where(EDGE < 4, np.where(X + Y < 15, 0.7, -0.9), np.where(X + Y < 15, 1.6, 0.2)))), T.t.__setitem__((np.abs(X - Y) < 1) & (EDGE < 4) | (np.abs(X + Y - 15) < 1) & (EDGE < 4), 0.2), T.glow.__setitem__(slice(None), 0.45 if g in ("sunstone", "fire_opal") else 0.05))
    base = dict(P)
    for k in ("andesite diorite rhyolite gneiss chalk quartzite serpentine rose_marble black_marble jadestone dripstone teal_rock ribbon_stone whorl_stone anorthosite scoria brimstone frost_rock").split():
        P["polished_" + k] = polish_of(base[k]); P[k + "_bricks"] = bricks_of(base[k])
    P["concrete"] = concrete
    def cut(T):
        """Whole walls are made of these, so: few, large faces."""
        ids, seam = cells(T.r, 3, 3, 0.95, 0.75); lv = tones(T.r, 9, [-0.8, 0, 0.55, 0.2, -0.35]); T.t += lv[ids]; T.t[~seam & np.roll(seam, -1, 0)] -= 0.3; seam &= tones(T.r, 9, [1, 1, 0])[ids] > 0; T.t[seam] = 1.1
        T.glow[:] = np.clip(0.06 + lv[ids] * 0.05 + seam * 0.15, 0.02, 1)
    for k in ("rose_quartz", "citrine", "peridot", "smoky_crystal", "amber_block", "ember_glass", "moon_glass"): P[k] = cut
    return P
