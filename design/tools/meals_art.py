"""Pictures of the ingredients for cooking, see meals.py. Used by make_items.py --part meals."""


def items(M):
    """Adds the models to make_items.py."""
    def milk(m, c):                          # a small can with a handle
        m.box(5, 1, 5, 6, 8, 6, "#a3a8b2"); m.box(4, 2, 5, 8, 6, 6, "#a3a8b2", 0.1); m.box(5, 2, 4, 6, 6, 8, "#a3a8b2", 0.1); m.box(6, 9, 6, 4, 2, 4, "#8e8a94")
        m.box(5, 11, 5, 6, 2, 6, "#c3c8d0", 0.2); m.box(6, 12, 6, 4, 1, 4, c, 0.3, 0); m.box(5, 4, 12, 6, 3, 1, c, 0.2, 0)
    def cheese(m, c):                        # a wedge with holes
        for x in range(2, 14):
            deep = 3 + (x - 2) * 8 // 11
            m.box(x, 2, 8 - deep // 2, 1, 7, deep, c, 0.1, 0.1); m.box(x, 2, 8 - deep // 2, 1, 1, deep, "#e09a2c", 0, 0)
        for x, y in ((6, 5), (9, 3), (11, 6)): m.box(x, y, 8 - (3 + (x - 2) * 8 // 11) // 2 + 3 + (x - 2) * 8 // 11 - 1, 2, 2, 1, "#d08c26", 0, 0)
    def dough(m, c):
        m.ball(8, 6, 8, 5.8, 4.4, 5.8, c, 0.4); m.box(6, 9, 8, 4, 1, 1, "#d9bf86", 0, 0); m.box(6, 9, 6, 1, 1, 3, "#d9bf86", 0, 0)
    M.ITEMS.update({"milk": milk, "cheese": cheese, "dough": dough})
