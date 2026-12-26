"""Pictures of the records, see music.py. Used by make_items.py --part music."""


def items(M):
    """Adds the models to make_items.py."""
    def record(m, c):                        # a black disc half out of its sleeve
        m.box(1, 2, 7, 11, 12, 2, c, 0.1); m.box(2, 3, 9, 9, 10, 1, c, 0.45, 0); m.box(3, 9, 10, 5, 1, 1, "#f6efdd", 0, 0); m.box(3, 7, 10, 3, 1, 1, "#f6efdd", 0, 0)
        for y in range(16):
            for x in range(16):
                r = ((x + .5 - 10) ** 2 + (y + .5 - 8) ** 2) ** .5
                if x >= 12 and r < 5.6: m.cell(x, y, 7, "#25242e", 0.4 if 3.4 < r < 4.2 else 0); m.cell(x, y, 8, "#25242e", 0.4 if 3.4 < r < 4.2 else 0)
    import json
    M.ITEMS.update({i["id"]: record for i in json.load(open(f"{M.ROOT}/../game/project/data/items.music.json"))["items"] if i["id"].startswith("record_")})
