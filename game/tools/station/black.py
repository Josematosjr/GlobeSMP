"""The black market: a dark hall hung under the ring below the market, and the stair that leads down to it.

Straight along x and z, unlike the ring above it, so its walls are smooth. The way in is a gap between crates behind the
stalls, near compass 52. hall(V) makes the blocks, Black furnishes them, INFO goes to station.json for the bounties.
"""
import math
import numpy as np
from plan import *
import decor
from decor import rgb, DEEP, DARK_HULL, MID_HULL, LIGHT_HULL, WOODC, WOOD2, GOLD

X0, X1, Z0, Z1 = 377, 407, 147, 175        # the inside, both ends included
Y0, Y1 = BLACK_FLOOR, 98                   # feet, highest air
STAIR = 395                                # x of the first step down, towards -x, three wide from Z0
CRIMSON, MAGENTA, VIOLET, EMBER, EYES = rgb("E6085C"), rgb("E81CA8"), rgb("9A45FF"), rgb("FF6A2B"), rgb("FFE34D")
CLOTH, CLOTH2, INK, IRON, RUST, BONE = rgb("4A1A3C"), rgb("6E1F3E"), rgb("241C33"), rgb("4B465E"), rgb("7A3B32"), rgb("D8CBB8")
HULL, MID, DARK, DEEPB, TILE2, GRATE, VIOLETB, LANTERN = (B[n] for n in ("station_hull", "station_hull_mid", "station_hull_dark", "station_deep", "station_tile_dark", "station_grate", "station_violet", "station_lantern"))
COUNTER = (392.5, 171.6)
BOARDS = [(406.2, 155.0), (406.2, 162.0), (406.2, 169.0)]      # the terminals on the east wall
STALLS = [(379.2, 155.5), (379.2, 162.5), (379.2, 169.5)]      # the dealers on the west wall
INFO = {"hall": [X0, Y0 - 1, Z0, X1 + 1, Y1 + 1, Z1 + 1], "boards": [[x - 1.6, Y0, z, round(-math.pi / 2, 4)] for x, z in BOARDS], "way_in": [396.8, FLOOR, 148.5]}


def step(x): return FLOOR - max(0, STAIR + 1 - x)              # feet height on the stair


def hall(V):
    # the hull round it, thinner towards the bottom, never over what is there already
    for y in range(83, 105):
        cut = 2 + max(0, 88 - y) * 2
        g = max(0, 88 - y)
        z0, z1, x0, x1 = Z0 - 2 + g * 2, Z1 + 3 - g * 2, X0 - 2 + g * 2, X1 + 3 - g * 2
        if y > 100: z1, x0 = Z0 + 5, X0 + 8                    # above the roof only the stairwell
        for z in range(z0, z1):
            for x in range(x0, x1):
                if min(x - x0, x1 - 1 - x) + min(z - z0, z1 - 1 - z) < cut: continue
                if V[y, z, x]: continue
                edge = x in (x0, x1 - 1) or z in (z0, z1 - 1)
                c = DARK if (x // 5 + y // 3 + z // 5) % 3 else MID
                if y in (88, 97) and edge: c = DEEPB
                if y in (92, 93) and edge and (x + z) % 9 in (3, 4) : c = DEEPB
                V[y, z, x] = c
    V[Y0 - 1:Y1 + 2, Z0 - 1:Z1 + 2, X0 - 1:X1 + 2] = DARK      # what of the station's keel hangs into it
    for z in range(Z0, Z1 + 1):
        for x in range(X0, X1 + 1):
            V[Y0 - 1, z, x] = TILE2 if (x // 2 + z // 2) % 2 else DARK
            if 390 <= x <= 394 and z > 151: V[Y0 - 1, z, x] = DEEPB if x in (390, 394) else GRATE      # a grating to the counter
            V[Y0:Y1 + 1, z, x] = 0
            V[Y1 + 1, z, x] = DEEPB if (x - X0) % 6 and (z - Z0) % 7 else DARK
    # ribs along the walls, a crossbeam every six
    for x in range(X0 + 6, X1, 6):
        V[Y1, Z0:Z1 + 1, x] = DARK
        V[Y0:Y1, Z1, x] = MID
    for z in range(Z0 + 4, Z1, 7):
        for x in (X0, X1): V[Y0:Y1, z, x] = MID
    # pillars
    for x in (384, 398):
        for z in (158, 165):
            V[Y0:Y1 + 1, z:z + 2, x:x + 2] = DARK
            V[Y0, z:z + 2, x:x + 2] = MID
            V[Y1 - 1, z:z + 2, x:x + 2] = VIOLETB
    # the stair: solid below, open to the hall on one side, a tunnel where it goes through the ring
    for x in range(X0, STAIR + 1):
        y = step(x)
        V[Y0:y, Z0:Z0 + 3, x] = DARK
        V[y - 1, Z0:Z0 + 3, x] = HULL if (y % 4) == 0 else MID
        V[y:max(y + 4, Y1 + 1 if x < 389 else 0), Z0:Z0 + 3, x] = 0
    V[104:108, Z0:Z0 + 3, STAIR - 5:STAIR + 1] = np.where(V[104:108, Z0:Z0 + 3, STAIR - 5:STAIR + 1] > 0, V[104:108, Z0:Z0 + 3, STAIR - 5:STAIR + 1], 0)
    for x in range(STAIR - 5, STAIR + 1): V[step(x):FLOOR, Z0:Z0 + 3, x] = 0
    for x, y in ((384, 101), (391, 106)): V[y, Z0 - 1, x] = LANTERN
    # lamps that light the hall itself
    for x, z in ((384, Z1 + 1), (400, Z1 + 1), (X1 + 1, 159), (X1 + 1, 166), (X0 - 1, 159), (X0 - 1, 166)): V[95, z, x] = LANTERN


SKULL = ["..#######..", ".#########.", "###########", "##..###..##", "#....#....#", "##..###..##", "#####.#####", ".####.####.", "..#######..", "..#.#.#.#..", "...#.#.#..."]
BLADES = ["#.........#", ".#.......#.", "..#.....#..", "...#...#...", "....#.#....", ".....#.....", "....#.#....", ".#.#...#.#.", "..#.....#..", ".#.#...#.#."]


class Black(decor.Decor):
    """Only a namespace: its functions are called with the station's own Decor, so everything lands in the same meshes."""

    def neon(self, rows, s, y, z, col, wide=1.0):
        """Letters and signs out of glowing tubes, one box per run of pixels."""
        for j, row in enumerate(rows):
            i = 0
            while i < len(row):
                n = 0
                while i + n < len(row) and row[i + n] == "#": n += 1
                if n: self.box((i + n / 2 - len(row) / 2) * s * wide, y + (len(rows) - 1 - j) * s, z, n * s * wide * 0.96, s * 0.86, 0.14, col, 1.0)
                i += max(1, n)

    def red_lamp(self, x, y, z, s=0.36, col=CRIMSON, cord=1.0):
        self.box(x, y, z, s, s, s, col, 1.0)
        self.box(x, y + s, z, s * 1.4, s * 0.25, s * 1.4, INK)
        if cord: self.box(x, y + s * 1.2, z, 0.06, cord, 0.06, INK)

    def curtain(self, x, y, z, w, h, col=CLOTH):
        n = max(3, int(w / 0.42))
        for i in range(n): self.box(x + (i + 0.5 - n / 2) * w / n, y + (0.12 if i % 3 == 1 else 0), z + (0.07 if i % 2 else -0.05), w / n * 1.02, h - (0.12 if i % 3 == 1 else 0), 0.14, col if i % 2 else tuple(int(c * 0.78) for c in col))

    def dealer(self, k):
        """A dealer's corner: low cloth roof, a counter with a few things on dark velvet, one lamp."""
        light, cloth = ((CRIMSON, CLOTH2), (VIOLET, rgb("36204F")), (EMBER, rgb("4F2A22")))[k]
        W = 5.6
        for s in (-1, 1):
            self.box(s * W / 2, 0, 1.5, 0.2, 3.0, 0.2, INK); self.box(s * W / 2, 0, -1.3, 0.2, 3.5, 0.2, INK)
            Black.curtain(self, s * W / 2, 0.4, 0.1, 0.4, 2.5, cloth)
        for i in range(7):
            x = (i - 3) * W / 7 * 1.08
            self.box(x, 2.95, 0.4, W / 7 * 1.08, 0.1, 3.9, cloth if i % 2 else INK, tilt=0.16)
            self.box(x, 2.3 - 0.14 * (i % 2), 2.32, W / 7 * 1.08, 0.5 + 0.14 * (i % 2), 0.08, cloth if i % 2 else INK)
        self.box(0, 0, 1.1, W - 0.5, 0.92, 0.9, INK, solid=True); self.box(0, 0.92, 1.1, W - 0.3, 0.1, 1.1, RUST); self.box(0, 1.02, 1.1, W - 0.9, 0.03, 0.8, cloth)
        self.box(0, 0.12, 1.57, W - 0.7, 0.07, 0.04, light, 0.9)
        self.box(0, 0, -1.35, W - 0.3, 2.9, 0.12, INK)
        for y in (1.0, 1.9): self.box(0, y, -1.1, W - 0.7, 0.07, 0.45, RUST)
        for i in range(6):                                 # things on the shelves, shapes in the dark
            x = (i - 2.5) * 0.8
            for y in (1.07, 1.97):
                h = float(self.rng.uniform(0.25, 0.55))
                self.box(x, y, -1.1, 0.34, h, 0.3, (IRON, RUST, BONE, INK)[int(self.rng.integers(4))])
                if (i + k) % 3 == 0: self.box(x, y + h * 0.3, -0.94, 0.12, 0.12, 0.05, light, 1.0)
        Black.red_lamp(self, 1.7, 2.0, 1.2, 0.34, light, 0.9); Black.red_lamp(self, -1.7, 1.05, 0.95, 0.24, light, 0)
        if k == 0:                                         # knives, a hook, a net
            for i in range(4): self.box(-1.0 + i * 0.5, 1.05, 1.15, 0.09, 0.05, 0.6, LIGHT_HULL); self.box(-1.0 + i * 0.5, 1.05, 1.5, 0.11, 0.07, 0.22, WOOD2)
            self.box(1.35, 1.05, 1.1, 0.5, 0.3, 0.5, IRON); self.box(1.35, 1.35, 1.1, 0.2, 0.1, 0.2, CRIMSON, 1.0)
        elif k == 1:                                       # masks on stands
            for i, c in enumerate((BONE, CRIMSON, VIOLET, INK)):
                x = -1.35 + i * 0.75
                self.box(x, 1.05, 1.1, 0.08, 0.3, 0.08, IRON); self.box(x, 1.32, 1.12, 0.46, 0.52, 0.2, c)
                for s in (-1, 1): self.box(x + s * 0.11, 1.58, 1.24, 0.1, 0.09, 0.03, EYES, 1.0)
        else:                                              # jars that glow, an egg, a little cage
            for i, c in enumerate((rgb("7CFF5E"), rgb("44E6FF"), MAGENTA)): self.box(-1.4 + i * 0.55, 1.05, 1.1, 0.32, 0.46, 0.32, c, 0.8); self.box(-1.4 + i * 0.55, 1.51, 1.1, 0.24, 0.1, 0.24, WOOD2)
            self.box(0.45, 1.05, 1.1, 0.4, 0.5, 0.4, BONE)
            for i in range(4): self.box(1.1 + 0.18 * i, 1.05, 1.36, 0.05, 0.62, 0.05, IRON)
            self.box(1.37, 1.05, 1.1, 0.7, 0.06, 0.6, IRON); self.box(1.37, 1.65, 1.1, 0.7, 0.06, 0.6, IRON); self.box(1.37, 1.12, 1.05, 0.28, 0.24, 0.28, rgb("7CFF5E"), 0.5)

    def terminal(self):
        """Where a bounty is placed: a leaning black slab with a red face."""
        self.box(0, 0, 0, 1.9, 0.3, 1.1, IRON, solid=True)
        self.box(0, 0.3, -0.1, 1.5, 0.9, 0.6, INK, solid=True)
        self.box(0, 1.1, 0.05, 2.1, 1.7, 0.22, INK, tilt=-0.14)
        self.box(0, 1.22, 0.17, 1.84, 1.42, 0.06, rgb("5E0F2C"), 0.55, tilt=-0.14)
        self.box(0, 2.78, -0.2, 2.2, 0.12, 0.3, CRIMSON, 1.0)
        for s in (-1, 1): self.box(s * 1.08, 1.1, 0.0, 0.1, 1.7, 0.3, CRIMSON, 1.0, tilt=-0.14)
        self.box(0, 1.0, 0.36, 1.5, 0.08, 0.5, IRON, tilt=0.3)
        for i in range(5): self.box(-0.52 + 0.26 * i, 1.09, 0.4, 0.17, 0.04, 0.2, (MAGENTA, CRIMSON)[i % 2], 0.8, tilt=0.3)
        for j, w in enumerate((1.0, 1.3, 0.8)): self.box(-0.1 * j, 1.5 - 0.13 * j, 0.24 - 0.02 * j, w, 0.06, 0.05, MAGENTA, 1.0)
        Black.neon(self, SKULL, 0.055, 1.78, 0.12, rgb("FFB3C7"))

    def furnish(self):
        n = lambda x, z, yaw: self.frame("black", x, Y0, z, yaw)
        # the sign over the counter, seen from the foot of the stair
        n(COUNTER[0], Z1 + 0.86, math.pi)
        Black.neon(self, SKULL, 0.46, 3.1, 0.02, CRIMSON); Black.neon(self, BLADES, 0.5, 2.9, -0.12, MAGENTA, 1.5)
        for s in (-1, 1):
            Black.curtain(self, s * 6.7, 0, 0.1, 3.2, 7.4, CLOTH2)
            self.box(s * 8.7, 0, 0.0, 0.16, 7.6, 0.2, MAGENTA, 1.0)
        self.box(0, 2.5, -0.1, 9.6, 0.1, 0.5, RUST); self.box(0, 1.4, -0.1, 9.6, 0.1, 0.5, RUST)
        for i in range(17):
            for y in (1.5, 2.6):
                if y > 2 and 4 < i < 12: continue
                h = float(self.rng.uniform(0.3, 0.6))
                self.box((i - 8) * 0.56, y, -0.05, 0.24, h, 0.24, (CRIMSON, VIOLET, EMBER, IRON, rgb("3E7F6A"), BONE)[int(self.rng.integers(6))], 0.45 if i % 3 == 0 else 0.0)
        # the counter
        n(COUNTER[0], COUNTER[1], math.pi)
        self.box(0, 0, 0, 12.4, 1.0, 1.0, INK, solid=True); self.box(0, 1.0, 0, 12.8, 0.12, 1.3, RUST)
        for s in (-1, 1): self.box(s * 6.9, 0, -1.2, 1.4, 1.0, 1.4, INK, solid=True); self.box(s * 6.9, 1.0, -1.2, 1.6, 0.12, 1.6, RUST)
        self.box(0, 0.86, 0.52, 12.4, 0.08, 0.06, CRIMSON, 1.0); self.box(0, 0.1, 0.52, 12.4, 0.06, 0.06, MAGENTA, 1.0)
        for i in range(8): self.box((i - 3.5) * 1.6, 0.2, 0.51, 0.1, 0.62, 0.06, RUST)
        for x in (-5.4, -1.9, 1.9, 5.4): Black.red_lamp(self, x, 3.0, 0.3, 0.42, CRIMSON, 5.2)
        for x, h, c in ((-4.6, 0.3, BONE), (-0.9, 0.24, EMBER), (0.9, 0.3, BONE), (4.4, 0.26, rgb("7CFF5E"))): self.box(x, 1.12, 0.1, 0.2, h, 0.2, c, 0.5 if c != BONE else 0.0)
        for x in (-3.0, 3.1):                              # ledgers and stacks of coins
            self.box(x, 1.12, 0, 0.8, 0.1, 0.55, WOODC); self.box(x, 1.22, 0, 0.74, 0.03, 0.5, BONE)
            for i in range(3): self.box(x + 0.7 + 0.2 * i, 1.12, 0.15, 0.15, 0.08 + 0.07 * i, 0.15, GOLD, 0.2)
        for i in range(5):                                 # stools
            x = (i - 2) * 2.3
            self.box(x, 0, 1.5, 0.14, 0.46, 0.14, IRON); self.box(x, 0.46, 1.5, 0.6, 0.12, 0.6, CLOTH2)
        # dealers and terminals
        for k, (x, z) in enumerate(STALLS):
            n(x, z, math.pi / 2); Black.dealer(self, k)
        for x, z in BOARDS:
            n(x, z, -math.pi / 2); Black.terminal(self)
        n(X1 - 0.1, 162.0, -math.pi / 2)
        self.box(0, 3.5, 0, 13.4, 1.3, 0.14, INK); self.box(0, 3.4, 0.04, 13.6, 0.1, 0.2, CRIMSON, 1.0); self.box(0, 4.8, 0.04, 13.6, 0.1, 0.2, CRIMSON, 1.0)
        self.sign("BOUNTIES", 88, 4.12, 0.12, col="FF6A95")
        for i in range(7):                                 # old notices on the wall
            x = -6 + 2 * i
            if i in (1, 3, 5): continue
            self.box(x, 1.4, 0.02, 0.8, 1.1, 0.04, BONE, roll=0.06 * (i % 3 - 1)); self.box(x, 1.95, 0.05, 0.46, 0.4, 0.03, RUST)
        # tables for people who don't want to be heard
        for x, z, t in ((390.2, 159.2, 0.4), (395.8, 163.6, 1.1), (402.6, 171.6, 0.2)):
            n(x, z, 0); self.table(0, 0, 4, t)
            self.box(0, 1.03, 0, 0.36, 0.4, 0.36, CRIMSON, 1.0)
            for i in range(5): self.box(0.55 * math.sin(i * 1.3), 0.95, 0.55 * math.cos(i * 1.3), 0.18, 0.02, 0.26, BONE)
        # crates, barrels, a cage with something in it, pipes
        for x, z, k in ((402.6, 149.6, 0), (405.6, 150.4, 1), (398.8, 149.2, 2), (386.6, 173.6, 3)):
            n(x, z, 0.2 * k)
            self.crate(0, 0, 0, 1.5, (RUST, IRON, WOODC, INK)[k]); self.crate(0.1, 1.5, 0, 1.05, (IRON, WOODC, INK, RUST)[k], False)
            self.box(0, 0.7, 0.78, 0.5, 0.12, 0.04, (CRIMSON, VIOLET, EMBER, MAGENTA)[k], 0.9)
        n(402.2, 153.2, 0)
        self.box(0, 0, 0, 2.6, 0.2, 2.2, IRON, solid=True); self.box(0, 2.3, 0, 2.6, 0.2, 2.2, IRON); self.block(0, 0, 0, 2.6, 2, 2.2)
        for i in range(7):
            for s in (-1, 1): self.box((i - 3) * 0.41, 0.2, s * 1.04, 0.08, 2.1, 0.08, IRON)
            if i < 6:
                for s in (-1, 1): self.box(s * 1.24, 0.2, (i - 2.5) * 0.4, 0.08, 2.1, 0.08, IRON)
        self.box(0, 0.2, 0, 1.3, 1.0, 1.1, INK)
        for s in (-1, 1): self.box(s * 0.24, 0.85, 0.56, 0.18, 0.13, 0.04, rgb("7CFF5E"), 1.0)
        self.frame("black", 0, 0, 0, 0)
        for z, y, r in ((152.4, 97.2, 0.34), (153.1, 97.5, 0.22), (174.2, 97.0, 0.4)): self.box(392.5, y, z, 31, r, r, RUST if r > 0.3 else IRON)
        for x in (379.0, 391.5, 404.5): self.box(x, 97.4, 161.5, 0.26, 0.26, 28, IRON)
        for i, x in enumerate((381, 388.5, 396, 403.5)):   # lamps that hang between the beams
            for j, z in enumerate((155.0, 161.5, 168.0)):
                if (i + j) % 2: Black.red_lamp(self, x, 94.6 + 0.35 * ((i * 3 + j) % 3), z, 0.44, (CRIMSON, MAGENTA, VIOLET)[(i + j * 2) % 3], 4.4 - 0.35 * ((i * 3 + j) % 3))
        for x in range(X0 + 2, STAIR - 4, 2):              # rail of the stair, a strip of light under each third step
            y = step(x)
            if x < 389: self.box(x, y, Z0 + 2.94, 0.12, 1.0, 0.12, IRON); self.box(x + 1, y + 1.45, Z0 + 2.94, 2.9, 0.12, 0.14, RUST, roll=math.pi / 4)
            self.box(x + 0.04, y - 0.72, Z0 + 1.5, 0.08, 0.1, 2.6, CRIMSON if x % 4 else MAGENTA, 0.9)
        self.box(X0 - 0.02, 92.2, Z0 + 1.5, 0.1, 1.6, 2.2, INK)
        Black.hidden(self)

    def hidden(self):
        """Up in the market: a dead corner behind crates and cloth. Only a red glimmer gives it away."""
        self.frame("black", 392.6, FLOOR, 150.45, 0)
        self.box(0, 2.7, 0.0, 7.4, 0.14, 0.2, WOOD2)
        for x in (-3.6, 0, 3.6): self.box(x, 0, 0, 0.2, 2.8, 0.2, WOOD2)
        Black.curtain(self, 0, 0.0, 0.02, 7.0, 2.7, CLOTH); self.block(0, 0, 0.0, 7.2, 2, 0.2)
        self.box(0, 2.84, -1.6, 7.6, 0.1, 3.5, CLOTH2, tilt=0.06)
        for x, s, c in ((-3.1, 1.2, WOODC), (-1.6, 1.0, IRON), (1.7, 1.3, RUST)): self.crate(x, 0, 0.95, s, c)
        self.crate(-3.0, 1.2, 0.95, 0.8, IRON, False)
        for i, row in enumerate(SKULL[:9]):                # scratched on a crate, barely there
            for j, p in enumerate(row):
                if p == "#": self.box(1.7 + (j - 5) * 0.07, 0.95 - i * 0.07, 1.62, 0.06, 0.06, 0.02, CRIMSON, 0.55)
        self.frame("black", 389.4, FLOOR, 148.5, math.pi / 2)
        self.crate(-0.8, 0, 0, 1.3, WOODC); self.crate(0.7, 0, 0, 1.4, INK); self.crate(0, 1.4, 0, 1.0, RUST, False); self.block(0, 0, 0, 3, 2, 0.8)
        self.frame("black", 392.9, FLOOR, 147.2, 0)
        Black.red_lamp(self, 0, 1.7, 0.2, 0.3, CRIMSON, 0)
