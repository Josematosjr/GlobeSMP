"""Pictures of the geodes and the rock finder, see miner.py. Used by make_items.py --part miner."""


def items(M):
    """Adds the models to make_items.py."""
    def geode(inside, glint):
        def f(m, c):                        # a round stone with a corner broken off, so one sees what may be inside
            for x in range(16):
                for y in range(16):
                    for z in range(16):
                        a, b, d = (x + .5 - 8) / 6.6, (y + .5 - 7.4) / 6.0, (z + .5 - 8) / 6.2
                        r = (a * a + b * b + d * d) ** .5
                        if r > 1: continue
                        cut = a * .55 + b * .6 + d * .75
                        if cut > .52: continue
                        if cut > .38 and r < .82: m.cell(x, y, z, glint if (x * 7 + y * 5 + z * 3) % 5 == 0 else inside, .25)
                        else: m.cell(x, y, z, c, .22 if (x * 5 + y * 3 + z * 7) % 6 == 0 else 0)
        return f

    def finder(m, c):                       # two brass rods on a handle, a glowing stone between their tips
        m.box(7, 0, 7, 2, 6, 2, "#6b4430", 0, 0); m.box(6, 6, 6, 4, 2, 4, "#5a5762", .3, 0)
        for x in (3, 11): m.box(x, 8, 7, 2, 7, 2, c, .35, 0)
        m.box(3, 7, 7, 10, 2, 2, c, .1, 0); m.box(6, 11, 6, 4, 4, 4, "#54e0d2", .45, 0); m.box(7, 12, 5, 2, 2, 6, "#c8fff6", .5, 0)
    M.ITEMS.update({"geode": geode("#b48ae8", "#e6d4ff"), "deep_geode": geode("#e0566e", "#ffc0c8"), "star_geode": geode("#54e0d2", "#d6fff6"), "rock_finder": finder})
