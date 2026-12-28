"""Everything in the station finer than a block: stalls, benches, lamps, signs, banners, transit gates.

Boxes are baked into a few meshes, one per part of the station, with the light of the blocks around them.
Solid furniture also leaves invisible barrier blocks, so nobody walks through a counter.
"""
import math
import numpy as np
from plan import *


def rgb(s): return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


LIGHT_HULL, MID_HULL, DARK_HULL, DEEP = rgb("B9B4B2"), rgb("8E8A94"), rgb("5A5762"), rgb("2F2E3A")
ORANGE, WOODC, WOOD2, AMBERL, WARM, BLUEL, CYAN = rgb("E07A2C"), rgb("7A5236"), rgb("5A3B28"), rgb("FFA63D"), rgb("FFC46B"), rgb("4FA8FF"), rgb("5CE1FF")
NAVY, GOLD, VIOLETL = rgb("1D2463"), rgb("E3B04B"), rgb("8B5CF6")


DIGITS = [("###", "#.#", "#.#", "#.#", "###"), (".#.", "##.", ".#.", ".#.", "###"), ("###", "..#", "###", "#..", "###"), ("###", "..#", "###", "..#", "###"), ("#.#", "#.#", "###", "..#", "..#"),
          ("###", "#..", "###", "..#", "###"), ("###", "#..", "###", "#.#", "###"), ("###", "..#", "..#", "..#", "..#"), ("###", "#.#", "###", "#.#", "###"), ("###", "#.#", "###", "..#", "###")]


SHOPS = {37.5: ("clothes", 0), 42.5: ("clothes", 1), 52.5: ("clothes", 2), 57.5: ("accessories", 3)}     # compass angle in the market
SALON = 67.5
STALLS = {32.5: ("TRADER", "Sell what you found"), 62.5: ("BAKERY", "Food for the trip")}     # the stalls that do business
_M, _H, _T, _P = ("THE MARKET", "Clothes, barber, food and trade"), ("RESIDENCES", "Homes and gardens"), ("TRANSIT HALL", "Departures and gates to everywhere"), ("PROMENADE", "Games, music and a place to sit")
# what the signs at each dock say: the part of the station, what is there, what comes to the left and to the right of somebody who walks in
DOORS = [(*_M, "MARKET", "OBSERVATION DECK"), (*_M, "THE COMMONS", "OBSERVATION DECK"), (*_M, "THE COMMONS", "MARKET"),
         (*_H, "RESIDENCES", "THE COMMONS"), (*_H, "TRANSIT HALL", "THE COMMONS"), (*_H, "TRANSIT HALL", "RESIDENCES"),
         (*_T, "WORKSHOPS", "RESIDENCES"), (*_T, "WORKSHOPS", "RESIDENCES"), (*_T, "WORKSHOPS", "RESIDENCES"),
         (*_P, "PROMENADE", "WORKSHOPS"), (*_P, "OBSERVATION DECK", "WORKSHOPS"), (*_P, "OBSERVATION DECK", "PROMENADE")]


class Decor:
    def __init__(self, V):
        self.V = V
        self.g = {}           # part -> list of (corners 8x3, colour, glow)
        self.part = ""
        self.banners, self.signs, self.fields, self.gates, self.shops, self.spots = [], [], [], [], [], []
        self.rng = np.random.default_rng(11)

    def frame(self, part, x, y, z, yaw=0.0):
        """Following boxes are placed around this point. At yaw 0, +z is towards the front."""
        self.part, self.o, self.c, self.s = part, np.array([x, y, z], float), math.cos(yaw), math.sin(yaw)

    def polar(self, part, ang, r, y, lat=0.0, face=0):
        """Frame at a compass angle. Front points outwards, or inwards with face = 180."""
        x, z = at(ang, r, lat)
        ox, oz = out(ang + face)
        self.frame(part, x, y, z, math.atan2(ox, oz))
        return self

    def world(self, p):
        return np.array([self.o[0] + p[0] * self.c + p[2] * self.s, self.o[1] + p[1], self.o[2] - p[0] * self.s + p[2] * self.c])

    def box(self, x, y, z, w, h, d, col, glow=0.0, tilt=0.0, solid=False, roll=0.0):
        """Centre of the base, size, colour. tilt leans it forward, roll sideways, in radians."""
        q = []
        for i in range(8):
            a, b, c = (w / 2 if i & 1 else -w / 2), (h if i & 2 else 0.0), (d / 2 if i & 4 else -d / 2)
            if tilt: b, c = b * math.cos(tilt) - c * math.sin(tilt), b * math.sin(tilt) + c * math.cos(tilt)
            if roll: a, b = a * math.cos(roll) - b * math.sin(roll), a * math.sin(roll) + b * math.cos(roll)
            q.append(self.world((x + a, y + b, z + c)))
        self.g.setdefault(self.part, []).append((np.array(q), col, glow))
        if solid: self.block(x, y, z, w, h, d)

    def block(self, x, y, z, w, h, d):
        nx, nz = max(2, int(w * 2.5)), max(2, int(d * 2.5))
        for i in range(nx):
            for k in range(nz):
                p = self.world((x + (i + 0.5) / nx * w - w / 2, y, z + (k + 0.5) / nz * d - d / 2))
                for j in range(max(1, int(round(h)))):
                    Y, Z, X = int(p[1] + 0.05) + j, int(p[2]), int(p[0])
                    if self.V[Y, Z, X] == 0: self.V[Y, Z, X] = B["station_barrier"]

    def lantern(self, x, y, z, s=0.42):
        self.box(x, y, z, s, s * 1.15, s, WARM, 1.0)
        self.box(x, y + s * 1.15, z, s * 1.25, s * 0.18, s * 1.25, WOOD2)
        self.box(x, y - s * 0.16, z, s * 1.25, s * 0.18, s * 1.25, WOOD2)

    def banner(self, part, ang, r, y, w, h, face=180, lat=0.0, big=False):
        self.polar(part, ang, r, y, lat, face)
        self.box(0, 0, 0, w * 1.12, 0.35 * (2 if big else 1), 0.35, GOLD)
        self.banners.append([round(float(v), 3) for v in self.o] + [round(math.atan2(self.s, self.c), 4), w, h])

    def sign(self, text, size, y=0.0, z=0.0, x=0.0, col="EAF0FF"):
        p = self.world((x, y, z))
        self.signs.append({"t": text, "p": [round(float(v), 2) for v in p], "yaw": round(math.atan2(self.s, self.c), 4), "size": size, "c": col})

    def spot(self, use, x, z, turn=0.0):
        """A place for people: feet position and the way they look, in the same meaning as a player's yaw."""
        p, s, c = self.world((x, 0, z)), self.s * math.cos(turn) + self.c * math.sin(turn), self.c * math.cos(turn) - self.s * math.sin(turn)
        return {"use": use, "x": round(float(p[0]), 2), "y": round(float(p[1]), 2), "z": round(float(p[2]), 2), "yaw": round(math.atan2(-s, -c), 4)}

    # -------------------------------------------------------------- furniture
    def bench(self, x=0.0, z=0.0, w=2.6):
        self.box(x, 0.42, z, w, 0.16, 0.75, WOODC)
        self.box(x, 0.5, z - 0.34, w, 0.6, 0.12, WOODC, tilt=-0.15)
        for s in (-1, 1):
            self.box(x + s * w * 0.4, 0, z, 0.2, 0.42, 0.62, DARK_HULL)
            self.spots.append(self.spot("sit", x + s * w * 0.23, z + 0.05))
        self.block(x, 0, z, w, 1, 0.5)

    def table(self, x, z, chairs=4, turn=0.4):
        self.box(x, 0.8, z, 1.5, 0.14, 1.5, WOODC)
        self.box(x, 0.8, z, 1.12, 0.145, 1.9, WOODC)
        self.box(x, 0.8, z, 1.9, 0.145, 1.12, WOODC)
        self.box(x, 0, z, 0.3, 0.8, 0.3, WOOD2)
        self.lantern(x, 1.02, z, 0.34)
        self.block(x, 0, z, 1.2, 1, 1.2)
        for i in range(chairs):
            a = turn + i * math.tau / chairs
            cx, cz = x + math.sin(a) * 1.6, z + math.cos(a) * 1.6
            self.box(cx, 0.42, cz, 0.62, 0.1, 0.62, WOODC)
            self.box(cx, 0, cz, 0.5, 0.42, 0.5, WOOD2)
            self.spots.append(self.spot("sit", cx, cz, a + math.pi))
            self.box(cx + math.sin(a) * 0.3, 0.5, cz + math.cos(a) * 0.3, 0.62, 0.62, 0.62 if abs(math.sin(a)) < 0 else 0.12, WOODC)

    def game_table(self):
        """A real Game Table of four blocks, where the frame stands or up to three blocks beside it, with room for the stools."""
        X, Y, Z = (int(round(float(v))) for v in self.o)
        free = lambda x, z: not self.V[Y:Y + 3, z - 2:z + 2, x - 2:x + 2].any() and self.V[Y - 1, z - 2:z + 2, x - 2:x + 2].all()
        x, z = min(((x, z) for x in range(X - 3, X + 4) for z in range(Z - 3, Z + 4) if free(x, z)), key=lambda p: math.hypot(p[0] - X, p[1] - Z))
        for i in range(4): self.V[Y, z - 1 + i // 2, x - 1 + i % 2] = B["game_table" + ("~part%d" % i if i else "")]

    def crate(self, x, y, z, s, col=WOODC, solid=True):
        self.box(x, y, z, s, s, s, col, solid=solid and y < 1.5)
        for sx in (-1, 1):
            for sz in (-1, 1): self.box(x + sx * s * 0.46, y - 0.01, z + sz * s * 0.46, s * 0.14, s * 1.03, s * 0.14, tuple(int(c * 0.7) for c in col))
        self.box(x, y + s * 0.44, z, s * 1.04, s * 0.12, s * 1.04, tuple(int(c * 0.78) for c in col))

    def stall(self, k):
        """A market stall with a striped roof, a counter full of goods and lanterns."""
        stripes = [(rgb("8A5CC2"), rgb("E8D8F2")), (rgb("C24E7A"), rgb("F2D8E0")), (rgb("D9662C"), rgb("F2E0C8")), (rgb("7B4BA0"), rgb("D98AA8")), (rgb("3E6FB0"), rgb("DCE6F2"))][k % 5]
        W, D = 6.2, 3.2
        self.spots.append(self.spot("sell", 0, -0.3)); self.spots.append(self.spot("shop", 0.8 if k % 2 else -0.8, 2.9, math.pi))
        for sx in (-1, 1):
            self.box(sx * W * 0.47, 0, D * 0.42, 0.24, 3.0, 0.24, WOOD2)
            self.box(sx * W * 0.47, 0, -D * 0.45, 0.24, 3.9, 0.24, WOOD2)
            self.lantern(sx * W * 0.40, 2.3, D * 0.5)
        for i in range(8):
            c = stripes[i % 2]
            x = (i - 3.5) * (W + 0.8) / 8
            self.box(x, 3.02, D * 0.62, (W + 0.8) / 8, 0.12, 4.3, c, tilt=0.22)
            self.box(x, 2.28, D * 1.22, (W + 0.8) / 8, 0.5 - 0.12 * (i % 2), 0.1, c)
        self.box(0, 0, D * 0.36, W, 0.95, 1.0, WOODC, solid=True)
        self.box(0, 0.95, D * 0.36, W + 0.2, 0.12, 1.25, WOOD2)
        for i in range(7): self.box((i - 3) * W / 7, 0.1, D * 0.36 + 0.51, 0.08, 0.8, 0.06, WOOD2)
        goods = [[rgb("D9482E"), rgb("E8A33A"), rgb("7FAE3C")], [rgb("5CE1FF"), rgb("8B5CF6"), rgb("D35CFF")], [rgb("C9A36B"), rgb("8E8A94"), rgb("D9A066")], [rgb("E3B04B"), rgb("B5483C"), rgb("EADFC8")]][k % 4]
        for i in range(6):
            x = (i - 2.5) * 1.0
            self.box(x, 1.07, D * 0.38, 0.84, 0.22, 0.9, WOOD2, tilt=0.12)
            for j in range(5):
                gx, gz = self.rng.uniform(-0.28, 0.28, 2)
                s = self.rng.uniform(0.2, 0.32)
                self.box(x + gx, 1.24, D * 0.38 + gz, s, s * self.rng.uniform(0.8, 1.7 if k % 4 == 1 else 1.1), s, goods[(i + j // 4) % 3], 0.55 if k % 4 == 1 and i % 3 != 1 else 0.0)
        self.box(0, 0, -D * 0.5, W * 0.92, 2.6, 0.14, WOOD2)
        for y in (0.9, 1.7):
            self.box(0, y, -D * 0.42, W * 0.88, 0.08, 0.5, WOODC)
            for i in range(8): self.box((i - 3.5) * 0.66, y + 0.08, -D * 0.42, 0.36, self.rng.uniform(0.25, 0.5), 0.32, goods[int(self.rng.integers(3))])
        self.crate(-W * 0.62, 0, D * 0.3, 0.9)
        self.crate(-W * 0.60, 0.9, D * 0.32, 0.6)
        self.crate(W * 0.63, 0, D * 0.1, 1.0, rgb("8C7A5E"))

    def mannequin(self, x, z, dress):
        """A plain figure without a face, wearing a dress or a coat."""
        skin, c, c2 = rgb("D6D6DE"), *((rgb("E85A8C"), rgb("F7B4CC")) if dress else (rgb("3E6FB0"), rgb("F2D06B")))
        self.box(x, 0, z, 1.0, 0.18, 1.0, MID_HULL, solid=True)
        if dress:
            self.box(x, 0.18, z, 0.34, 0.5, 0.3, skin)
            self.box(x, 0.62, z, 0.86, 0.34, 0.62, c2); self.box(x, 0.92, z, 0.68, 0.32, 0.5, c); self.box(x, 1.2, z, 0.52, 0.5, 0.34, c)
        else:
            for s in (-1, 1): self.box(x + s * 0.14, 0.18, z, 0.24, 0.6, 0.28, rgb("4A4560"))
            self.box(x, 0.66, z, 0.62, 1.04, 0.42, c); self.box(x, 0.68, z + 0.2, 0.1, 1.0, 0.06, c2); self.box(x, 1.5, z, 0.5, 0.24, 0.5, c2)
        for s in (-1, 1): self.box(x + s * (0.38 if dress else 0.42), 0.98 if dress else 0.9, z, 0.2, 0.72, 0.26, skin if dress else c)
        self.box(x, 1.7, z, 0.18, 0.14, 0.18, skin); self.box(x, 1.82, z, 0.46, 0.46, 0.46, skin)

    def wardrobe(self, x, z):
        """Where one puts on what was just bought. The game finds it by its place, see at_wardrobe() in scripts/wear.gd."""
        self.box(x, 0, z, 1.7, 0.16, 0.8, DARK_HULL)
        self.box(x, 0.16, z, 1.8, 2.2, 0.9, WOOD2, solid=True)
        self.box(x, 2.36, z + 0.03, 2.0, 0.16, 1.06, WOODC)
        for s in (-1, 1):
            self.box(x + s * 0.44, 0.26, z + 0.45, 0.82, 2.0, 0.08, WOODC)
            for y, h in ((0.38, 0.78), (1.28, 0.86)): self.box(x + s * 0.44, y, z + 0.49, 0.56, h, 0.04, WOOD2)
            self.box(x + s * 0.09, 1.05, z + 0.51, 0.07, 0.4, 0.08, GOLD)
        self.box(x, 2.26, z + 0.5, 1.5, 0.07, 0.07, rgb("FFE2A8"), 0.9)

    def shop(self, kind, look):
        """A shop where the look can be changed. Its place goes to station.json: who sells stands behind the counter."""
        main, light = [(rgb("E0527E"), rgb("FBE3EA")), (rgb("2FA59A"), rgb("E2F6F0")), (rgb("7A55D6"), rgb("ECE4FB")), (rgb("F0A02E"), rgb("FFF1D2"))][look]
        W, D, wear = 8.4, 3.2, kind == "clothes"
        for sx in (-1, 1):
            self.box(sx * W * 0.48, 0, 0.6, 0.26, 3.6, 0.26, WOOD2, solid=True)
            self.box(sx * W * 0.48, 0, -D * 0.45, 0.26, 4.4, 0.26, WOOD2)
            self.lantern(sx * W * 0.3, 2.75, 1.9)
        for i in range(9):
            x, c = (i - 4) * (W + 0.6) / 9, (main, light)[i % 2]
            self.box(x, 3.52, 1.0, (W + 0.6) / 9, 0.14, 4.4, c, tilt=0.2)
            self.box(x, 2.66, 3.1, (W + 0.6) / 9, 0.6 - 0.16 * (i % 2), 0.12, c)
        self.box(0, 4.15, 1.2, 5.6, 1.1, 0.3, main); self.box(0, 4.05, 1.2, 5.9, 0.12, 0.4, GOLD); self.box(0, 5.25, 1.2, 5.9, 0.12, 0.4, GOLD)
        self.sign("CLOTHES" if wear else "ACCESSORIES", 44, 4.7, 1.4, col="FFFFFF")
        # counter, and shelves with folded things behind it
        cw = 3.0 if wear else 5.0
        self.box(0, 0, 1.15, cw, 0.95, 0.9, light, solid=True); self.box(0, 0.95, 1.15, cw + 0.2, 0.12, 1.1, main); self.box(0, 0.42, 1.61, cw, 0.12, 0.04, main)
        self.box(0, 0, -D * 0.5, W * 0.94, 2.9, 0.14, WOODC)
        tones = [rgb(c) for c in ("E8574A", "F2B63C", "5BB36A", "3F8FD9", "8E5BD6", "F28CB4", "F4EFE6")]
        for j, y in enumerate((0.8, 1.55, 2.3)):
            self.box(0, y, -D * 0.41, W * 0.9, 0.08, 0.52, WOOD2)
            for i in range(9):
                c, x = tones[(i * 3 + j * 2 + look) % 7], (i - 4) * 0.8
                self.box(x, y + 0.08, -D * 0.41, 0.56, 0.18, 0.4, c); self.box(x, y + 0.26, -D * 0.41, 0.54, 0.14, 0.38, tones[(i + j + 3) % 7])
        if wear:
            for s in (-1, 1): self.box(-2.75 + s * 0.95, 0, 1.3, 0.12, 1.95, 0.12, MID_HULL)
            self.box(-2.75, 1.9, 1.3, 2.1, 0.1, 0.1, LIGHT_HULL); self.block(-2.75, 0, 1.3, 2.0, 1, 0.5)
            for i in range(6):
                x, c, long = -3.5 + i * 0.3, tones[(i * 2 + look) % 7], 0.9 + 0.3 * (i % 2)
                self.box(x, 1.8 - long, 1.3, 0.2, long, 0.7, c); self.box(x, 1.62, 1.3, 0.21, 0.12, 0.9, c)
            self.mannequin(2.35, 1.35, True); self.mannequin(3.5, 1.35, False)
            self.wardrobe(-5.2, 0.8)
        else:
            for i, c in enumerate((tones[0], tones[3], tones[1], tones[4])):      # hats on stands
                x = -1.95 + i * 0.75
                self.box(x, 1.07, 1.15, 0.1, 0.34, 0.1, DARK_HULL); self.box(x, 1.4, 1.15, 0.62, 0.08, 0.62, c); self.box(x, 1.46, 1.15, 0.38, 0.28, 0.38, c); self.box(x, 1.47, 1.15, 0.4, 0.07, 0.4, light)
            for i in range(3):                                                    # jewels on cushions
                x = 1.0 + i * 0.55
                self.box(x, 1.07, 1.2, 0.42, 0.12, 0.42, NAVY); self.box(x, 1.19, 1.2, 0.16, 0.16, 0.16, (CYAN, rgb("FF7AB8"), GOLD)[i], 0.6, roll=0.78)
            for i, c in enumerate((tones[5], tones[2], tones[0])):                # scarves and bags at the side
                self.box(3.1 + 0.36 * i, 0.9, 1.3, 0.24, 1.1 - 0.2 * (i % 2), 0.12, c); self.box(3.1 + 0.36 * i, 0.8, 1.3, 0.24, 0.1, 0.1, light)
            self.box(3.46, 2.0, 1.3, 1.3, 0.1, 0.1, LIGHT_HULL)
            for s in (-1, 1): self.box(3.46 + s * 0.6, 0, 1.3, 0.1, 2.0, 0.1, MID_HULL)
            for i in range(2): self.box(-3.2 - 0.5 * i, 0.55 * i, 1.2, 0.7, 0.5, 0.36, tones[(i * 4 + 1) % 7]); self.box(-3.2 - 0.5 * i, 0.55 * i + 0.24, 1.39, 0.2, 0.1, 0.04, GOLD)
            self.box(-3.7, 0, 1.2, 0.8, 0.55, 0.5, WOODC, solid=True)
            self.wardrobe(-5.2, 0.8)
        p = self.spot(kind, 0, -0.35)
        self.shops.append({"kind": kind, **{k: p[k] for k in ("x", "y", "z", "yaw")}})

    def salon(self):
        """Barber and salon: two chairs in front of lit mirrors. Whoever cuts the hair stands between them."""
        main, light, red, blue = rgb("2F8F8A"), rgb("E9F5F2"), rgb("E8574A"), rgb("3F6FD0")
        W, D = 8.4, 3.2
        for sx in (-1, 1):
            self.box(sx * W * 0.48, 0, -D * 0.45, 0.26, 4.4, 0.26, WOOD2)
            x = sx * W * 0.48                                    # striped poles hold the roof
            self.box(x, 0, 1.6, 0.62, 0.5, 0.62, DARK_HULL, solid=True)
            for i in range(9): self.box(x, 0.5 + i * 0.27, 1.6, 0.42, 0.27, 0.42, (light, red, light, blue)[i % 4], 0.35)
            self.box(x, 2.93, 1.6, 0.6, 0.6, 0.6, DARK_HULL)
            self.lantern(sx * W * 0.3, 2.75, 1.9)
        for i in range(9):
            x, c = (i - 4) * (W + 0.6) / 9, (main, light)[i % 2]
            self.box(x, 3.52, 1.0, (W + 0.6) / 9, 0.14, 4.4, c, tilt=0.2)
            self.box(x, 2.66, 3.1, (W + 0.6) / 9, 0.6 - 0.16 * (i % 2), 0.12, c)
        self.box(0, 4.15, 1.2, 5.6, 1.1, 0.3, main); self.box(0, 4.05, 1.2, 5.9, 0.12, 0.4, GOLD); self.box(0, 5.25, 1.2, 5.9, 0.12, 0.4, GOLD)
        self.sign("BARBER & SALON", 40, 4.7, 1.4, col="FFFFFF")
        self.box(0, 0, -D * 0.5, W * 0.94, 2.9, 0.14, WOODC); self.block(0, 0, -D * 0.5, W * 0.94, 3, 0.4)
        self.box(0, 0, 0.6, W * 0.92, 0.05, 4.0, light)
        for s in (-1, 1):
            x = s * 2.3
            self.box(x, 0.85, -1.15, 2.6, 0.12, 0.7, WOOD2, solid=True); self.box(x, 0, -1.2, 2.4, 0.85, 0.5, main)       # shelf, mirror and its lamps
            self.box(x, 1.15, -1.47, 1.9, 1.5, 0.08, GOLD); self.box(x, 1.25, -1.42, 1.7, 1.3, 0.06, rgb("BFE6F2"), 0.25)
            for q in (-1, 1): self.box(x + q * 1.1, 1.3, -1.4, 0.16, 1.2, 0.12, rgb("FFE9BE"), 1.0)
            for i, c in enumerate((red, GOLD, blue, light, rgb("8E5BD6"))): self.box(x - 0.95 + i * 0.45, 0.97, -1.15, 0.16, 0.24 + 0.08 * (i % 2), 0.16, c)
            self.box(x, 0, 0.35, 0.9, 0.12, 0.9, DARK_HULL); self.box(x, 0.12, 0.35, 0.26, 0.38, 0.26, LIGHT_HULL)             # the chair looks at the mirror
            self.box(x, 0.5, 0.35, 0.95, 0.2, 0.95, red); self.box(x, 0.7, 0.78, 0.9, 1.0, 0.18, red); self.box(x, 1.7, 0.78, 0.5, 0.26, 0.16, red)
            for q in (-1, 1): self.box(x + q * 0.55, 0.88, 0.35, 0.14, 0.1, 0.8, LIGHT_HULL)
            self.box(x, 0.3, -0.35, 0.6, 0.07, 0.3, LIGHT_HULL); self.block(x, 0, 0.35, 1.0, 1, 1.0)
        self.spots.append(self.spot("sell", 0, 0.5))

    def gate(self, name, part):
        """A transit gate: stand in it and choose where to go."""
        for s in (-1, 1):
            self.box(s * 1.75, 0, 0, 0.6, 3.6, 0.9, MID_HULL, solid=True)
            self.box(s * 1.42, 0.2, 0, 0.12, 3.2, 0.5, BLUEL, 1.0)
            self.box(s * 1.75, 0, 0, 0.8, 0.4, 1.2, DARK_HULL)
            self.box(s * 1.35, 3.35, 0, 1.3, 0.4, 0.8, MID_HULL, roll=-s * 0.5)
        self.box(0, 3.7, 0, 2.6, 0.55, 0.95, MID_HULL)
        self.box(0, 3.62, 0, 2.0, 0.1, 0.5, BLUEL, 1.0)
        self.box(0, 3.82, 0.5, 2.3, 0.32, 0.06, DEEP)
        self.box(0, 0.0, 0, 2.6, 0.06, 1.6, DARK_HULL)
        self.box(0, 0.05, 0, 2.2, 0.04, 1.2, BLUEL, 0.8)
        self.sign("TRANSIT", 26, 3.98, 0.56, col="5CE1FF")
        p = self.world((0, 0, 1.4))
        self.gates.append({"place": name, "pos": [round(float(v), 2) for v in p]})
        q = self.world((0, 1.8, 0))
        self.fields.append([round(float(v), 2) for v in q] + [round(math.atan2(self.s, self.c), 4), 2.7, 3.5, 1])

    def rail(self, w, z=0.0, posts=3, glow=False):
        self.box(0, 0.95, z, w, 0.12, 0.16, LIGHT_HULL)
        self.box(0, 0.5, z, w, 0.07, 0.08, MID_HULL)
        if glow: self.box(0, 0.9, z, w * 0.96, 0.05, 0.1, BLUEL, 0.9)
        for i in range(posts): self.box((i / max(1, posts - 1) - 0.5) * (w - 0.15), 0, z, 0.16, 0.98, 0.16, MID_HULL)
        self.block(0, 0, z, w, 1, 0.3)

    # -------------------------------------------------------------- places
    def concourse(self):
        for ring, y, w, h, c in ((17.0, 133.0, 1.5, 0.9, BLUEL), (18.6, 133.4, 1.1, 1.5, MID_HULL), (12.5, 131.0, 0.8, 0.5, CYAN), (13.4, 131.0, 0.7, 0.9, DARK_HULL)):
            n = 40
            for i in range(n):
                self.polar("concourse", i * 360 / n, ring, y)
                self.box(0, 0, 0, ring * math.tau / n * 1.05, h, w, c, 1.0 if c in (BLUEL, CYAN) else 0.0)
        for i in range(8):
            self.polar("concourse", i * 45 + 22.5, 18, 133)
            self.box(0, 0, 0, 0.35, 8, 0.35, DARK_HULL)
            self.box(0, -2.2, -2.6, 0.3, 0.3, 6.6, MID_HULL, tilt=-0.3)
        for i in range(12):
            self.banner("concourse", i * 30 + 15, 39.9 if i % 2 else 39.9, 131.6, 3.6, 10.5)
        for i in range(16):
            self.polar("concourse", i * 22.5 + 11.25, 24, 108, 0, 180 if i % 2 else 0).bench()
        for i in range(4):
            self.polar("concourse", 45 + 90 * i, 50, 108, 0, 180).gate("concourse", "concourse")
        for i, (a, l, r) in enumerate(((0, "OBSERVATION DECK", "MARKET / PROMENADE"), (90, "MARKET", "RESIDENCES"), (180, "TRANSIT HALL", "DOCKS"), (270, "PROMENADE", "WORKSHOPS"))):
            self.polar("concourse", a, 42.2, 113.4, 0, 180)
            self.box(0, 0, 0, 9.6, 1.5, 0.3, DEEP)
            self.box(0, -0.08, 0.02, 9.8, 0.1, 0.34, BLUEL, 1.0)
            self.sign(l, 64, 0.95, 0.2)
            self.sign(r, 34, 0.35, 0.2, col="8FA3C8")
        for lev, y in ((1, 118), (2, 127)):     # rail on the gallery parapets
            for i in range(48):
                self.polar("concourse", i * 7.5 + 3.75, 43.0, y)
                self.box(0, 0.16, 0, 5.4, 0.14, 0.24, ORANGE if lev == 1 else LIGHT_HULL)

    def atrium(self):
        for i in range(12): self.banner("atrium", i * 30 + 7.5, 40.7, 165.5, 3.6, 10.0)
        for i in range(16):
            if i % 4: self.polar("atrium", i * 22.5, 23.4 if i % 2 else 36.4, 150, 0, 180 if i % 2 else 0).bench()
        for i in range(8):     # pillars of light round the pool
            self.polar("atrium", i * 45 + 22.5, 15, 149.6)
            self.box(0, 0, 0, 0.5, 5.2, 0.5, CYAN, 0.8)
            self.box(0, 0, 0, 0.9, 0.7, 0.9, MID_HULL)
        self.polar("atrium", 180, 38, 150, 0, 180).gate("atrium", "atrium")
        self.polar("atrium", 0, 38, 150, 0, 180).gate("atrium", "atrium")

    def arc(self, part): return "ring%d" % part

    def ring(self):
        k = 0
        for b in range(72):
            a, p = b * 5 + 2.5, self.arc(b // 6)
            if 12 < a < 78:
                near = any(abs((a - q + 180) % 360 - 180) < 3.6 for q in PIERS)
                if a == SALON: self.polar(p, a, 168 - 7.6, 108, 0, 0).salon()
                elif a in SHOPS: self.polar(p, a, 168 - 7.6, 108, 0, 0).shop(*SHOPS[a])
                elif b % 3 != 1 and a != 47.5:      # the transit gate stands at 47.5
                    self.polar(p, a, 168 - 7.0, 108, 0, 0).stall(k)
                    if a in STALLS:
                        self.box(0, 4.15, 0.2, 5.6, 1.5, 0.3, DEEP); self.box(0, 4.05, 0.2, 5.9, 0.12, 0.4, GOLD); self.box(0, 5.65, 0.2, 5.9, 0.12, 0.4, GOLD)
                        self.sign(STALLS[a][0], 44, 5.1, 0.4, col="FFFFFF"); self.sign(STALLS[a][1], 24, 4.5, 0.4, col="FFC46B")
                if b % 3 != 1:
                    k += 1
                    if not near:
                        self.polar(p, a, 168 + 7.0, 108, 0, 180).stall(k)
                        k += 1
                for side in (-1, 1):        # strings of lamps across the street
                    for j in range(4):
                        self.polar(p, a - 2.5, 168 + side * (1.6 + j * 2.4), 119.6 - 1.5 * math.sin(j * 0.9 + 0.2))
                        self.box(0, 0, 0, 0.36, 0.4, 0.36, (WARM, rgb("FF9AC8"), rgb("B79CFF"))[(j + b) % 3], 1.0)
            if 102 < a < 168 and b % 2 and abs(a - 137.5) > 2.5:
                self.polar(p, a, 158.6, 108, 0, 0).bench()
            if 282 < a < 348 and abs(a - STAGE) > 6:
                if b % 2: 
                    for v in (-3.2, 3.2):
                        self.polar(p, a, 172.5 if v > 0 else 164.5, 108, v)
                        if v > 0 and b % 4 == 1: self.game_table()  # Orbit is played here
                        else: self.table(0, 0, 4, b * 0.7)
                else: self.polar(p, a, 163.4, 108, 0, 0).bench()
            if 192 < a < 258:
                if b % 2 == 0:
                    self.polar(p, a, 168, 108, 0, 0)
                    self.box(0, 0, 0, 2.4, 1.1, 1.2, DARK_HULL, solid=True)
                    self.box(0, 1.1, 0, 2.6, 0.12, 1.4, LIGHT_HULL)
                    for s in (-1, 1): self.spots.append(self.spot("work", 0, s * 1.5, 0 if s < 0 else math.pi))
                    for s in (-1, 1): self.box(0, 1.2, s * 0.3, 1.8, 1.0, 0.1, BLUEL, 0.75, tilt=s * 0.25)
                else: self.polar(p, a, 161, 108, 0, 0).bench()
        for a in (201, 219, 231, 249):       # departures boards
            for f in (90, 270):
                x, z = at(a, 168)
                ox, oz = out(a + f)
                self.frame(self.arc(int(a // 30)), x, 116.4, z, math.atan2(ox, oz))
                self.box(0, 0, 0.12, 8.6, 5.2, 0.25, rgb("0A1024"))
                for y in (-0.12, 5.2): self.box(0, y, 0.12, 8.9, 0.14, 0.4, CYAN, 1.0)
                for s in (-1, 1): self.box(s * 4.38, 0, 0.12, 0.14, 5.2, 0.4, CYAN, 1.0)
                for s in (-1, 1): self.box(s * 3, 5.2, 0, 0.2, 4.2, 0.2, DARK_HULL)
                self.sign("@departures", 40, 2.6, 0.3)
        # stage
        self.polar(self.arc(10), STAGE, 176.4, 109, 0, 180)
        for i in range(9): self.box((i - 4) * 1.75, 0, -1.6, 1.0, 6.2, 0.4 + 0.25 * (i % 2), rgb("8E2B2B"))
        for s in (-1, 1):
            for j in range(3): self.box(s * (8.0 - j * 0.6), 0, 1.6 - j * 0.9, 0.5, 6.0, 0.8, rgb("A8342F"))
            self.lantern(s * 6.6, 0, 3.2, 0.7)
        self.box(0, 6.1, 0.8, 17.6, 0.5, 6.0, MID_HULL)
        self.box(0, 5.9, 3.7, 17.6, 0.9, 0.4, LIGHT_HULL)
        for i in range(6): self.lantern((i - 2.5) * 2.7, 5.0, 2.8, 0.45)
        for x in (-2.5, 2.5): self.box(x, 0, 0.6, 1.1, 0.5, 1.1, WOODC)
        self.box(0, 0, 1.8, 0.12, 1.5, 0.12, DEEP); self.box(0, 1.5, 1.9, 0.2, 0.2, 0.35, DEEP)
        for i in range(8):                   # pennants on the ribs of each arc
            for a in ((32.5 + 5 * i) if i < 4 else (112.5 + 10 * (i - 4)),):
                if a == 47.5: a = 57.5       # over the way in from dock B hangs a sign
                self.banner(self.arc(int(a // 30)), a - 2.5, 158.6, 120.5, 2.4, 6.5, 0)
        for a in (292.5, 300, 307.5, 330, 337.5): self.banner(self.arc(int(a // 30)), a, 158.6, 120.5, 2.4, 6.5, 0)
        for ang, name, title in ((90, "commons", "THE COMMONS"), (270, "workshops", "WORKSHOPS"), (180, "transit", "TRANSIT HALL")):
            for v in (-17, 17): self.polar("ring%d" % (ang // 30), ang, 156.5, 108, v, 0).gate(name, "")
            for v in (-9, -4, 4, 9): self.polar("ring%d" % (ang // 30), ang, 162, 108, v, 0).bench()
            if name == "commons":
                for v in (-9, 9): self.polar("ring3", ang, 174, 108, v, 0).game_table()  # out of the way of the sweepers
            self.polar("ring%d" % (ang // 30), ang, 153.9, 117.2, 0, 0)
            self.box(0, 0, 0, 11, 1.6, 0.3, DEEP); self.box(0, -0.1, 0.02, 11.2, 0.1, 0.34, BLUEL, 1.0); self.sign(title, 72, 0.8, 0.2)
        for a, name in ((45, "market"), (135, "homes"), (315, "promenade")): self.polar(self.arc(a // 30), a + (2.5 if a != 315 else 9), 158.2, 108, 0, 0).gate(name, "")
        # workshop benches
        for v in (-12.5, 12.5):
            self.polar("ring9", 270, 178, 108, v, 180)
            for i in range(3): self.crate((i - 1) * 1.7, 0, 0, 1.5, (ORANGE, MID_HULL, WOODC)[i])
            self.crate(-0.7, 1.5, 0, 1.3, DARK_HULL)
            self.spots.append(self.spot("work", 0, 1.8, math.pi))

    def deck(self):
        for row, r in enumerate((183.0, 189.0, 195.0)):
            for j in range(-4, 5):
                a = j * 1.75
                if j == 0: continue
                self.polar("deck", a, r, 108).bench(w=2.8)
                if (j + row) % 2:
                    self.polar("deck", a + 0.85, r, 108)
                    self.box(0, 0, 0, 0.7, 0.6, 0.7, DARK_HULL, solid=True); self.lantern(0, 0.62, 0, 0.36)
        for j in range(-9, 10): self.polar("deck", j * 0.84, 201.4, 108).rail(3.0, glow=True)
        self.polar("deck", 0, 157.6, 117.4, 0, 0)
        self.box(0, 0, 0, 12, 1.6, 0.3, DEEP); self.box(0, -0.1, 0.02, 12.2, 0.1, 0.34, BLUEL, 1.0); self.sign("OBSERVATION DECK", 68, 0.8, 0.2)
        for v in (-15, 15): self.polar("deck", 0, 158, 108, v, 0).gate("deck", "")
        for a in (-4, 4):                    # telescopes
            self.polar("deck", a, 199.4, 108)
            self.spots.append(self.spot("look", 0, -1.2))
            self.box(0, 0, 0, 0.3, 1.2, 0.3, MID_HULL, solid=True); self.box(0, 1.25, 0.2, 0.4, 0.4, 1.7, LIGHT_HULL, tilt=-0.25); self.box(0, 1.5, 1.1, 0.5, 0.5, 0.15, GOLD, tilt=-0.25)

    def hangar(self):
        r = self.rng
        for i, a in enumerate((150, 165, 180, 195, 210, 330, 345, 0, 15, 30, 240, 300)):
            self.polar("hangar", a, 37, 67, 0, 180)
            for j in range(3): self.crate((j - 1) * 2.0, 0, 0, float(r.uniform(1.3, 1.9)), (WOODC, MID_HULL, ORANGE, DARK_HULL)[int(r.integers(4))])
            self.crate(float(r.uniform(-1, 1)), 1.7, 0, 1.3, (WOODC, LIGHT_HULL)[i % 2], False)
            self.lantern(3.2, 0, 0.5, 0.6)
            self.spots.append(self.spot("work", 0, 2.0, math.pi))
        for z in (-22, 22):
            for x in (-24, -8, 8, 24):       # bays with service arms
                self.frame("hangar", C + x, 67, C + z * 1.08, 0 if z < 0 else math.pi)
                self.box(-6.2, 0, 0, 0.7, 0.5, 9, DARK_HULL); self.box(6.2, 0, 0, 0.7, 0.5, 9, DARK_HULL)
                for s in (-1, 1): self.box(s * 6.2, 0.5, 0, 0.3, 0.12, 8.6, AMBERL, 1.0)
        for x in (-20, 0, 20):               # overhead crane rails and hanging lamps
            for z in (-14, 14):
                self.frame("hangar", C + x, 80, C + z)
                self.box(0, 0, 0, 3.4, 0.5, 1.6, DARK_HULL); self.box(0, -0.1, 0, 3.0, 0.12, 1.2, WARM, 1.0); self.box(0, 0.5, 0, 0.12, 6.4, 0.12, DEEP)
        self.frame("hangar", C + 47.5, 67, C, math.pi / 2)
        self.fields.append([C + 46.6, 76.0, C, round(math.pi / 2, 4), 31, 19, 2])
        self.frame("hangar", C + 40.6, 85.4, C, -math.pi / 2)
        self.box(0, 0, 0, 14, 2, 0.4, DEEP); self.box(0, -0.12, 0.03, 14.2, 0.12, 0.44, AMBERL, 1.0); self.sign("STORAGE HANGAR", 90, 1.0, 0.26, col="FFC46B")
        for a in (270, 135, 45): self.polar("hangar", a, 33 if a == 270 else 38, 67, 0, 180).gate("hangar", "hangar")
        for a in (255, 285): self.banner("hangar", a, 40.0, 84.5, 3.6, 7.5)

    def spokes(self):
        for i in range(4):
            for u in range(66, 142, 12):
                self.polar("spoke%d" % i, 90 * i, u + 6, 118.4)
                self.box(0, 0, 0, 2.6, 0.16, 5.0, WARM, 0.9)
            for u in (78, 114, 138):
                for v in (-4.9, 4.9): self.polar("spoke%d" % i, 90 * i, u, 108, v, 90 if v < 0 else 270).bench(w=3)

    def welcome(self, p, i, ang):
        """What somebody reads who comes in from a pad: the part of the station behind the door and what is there, then what lies to the left and right."""
        name, what, left, right = DOORS[i]
        self.polar(p, ang, 183.0, 113.7, 0, 0)
        self.box(0, 0, 0, 10.4, 2.1, 0.3, DEEP); self.box(0, -0.1, 0.02, 10.6, 0.1, 0.36, BLUEL, 1.0); self.box(0, 2.1, 0.02, 10.6, 0.1, 0.36, BLUEL, 1.0)
        self.sign(name, 66, 1.4, 0.22); self.sign(what, 30, 0.5, 0.22, col="9FE8FF")
        # two signposts beside the door, where nothing hides them and no sweeper or courier passes
        p = self.arc(int(ang // 30))
        for s, text in ((-1, left), (1, right)):
            self.polar(p, ang, 170.0, 108, -s * 8.2, 0)
            self.box(0, 0, -0.2, 0.26, 1.9, 0.26, MID_HULL, solid=True); self.box(0, 1.9, -0.2, 0.26, 2.35, 0.26, MID_HULL); self.box(0, 0, -0.2, 0.7, 0.22, 0.7, DARK_HULL); self.box(0, 4.25, -0.2, 0.4, 0.4, 0.4, WARM, 1.0)
            self.box(-s * 2.4, 2.75, 0, 6.2, 1.5, 0.24, DEEP); self.box(-s * 2.4, 2.66, 0.02, 6.3, 0.1, 0.3, AMBERL, 1.0)
            self.sign(text, 34, 3.5, 0.2, -s * 2.8, col="FFC46B")
            for k in (0.8, math.pi - 0.8): self.box(s * 0.4, 3.5, 0.17, 0.17, 0.62, 0.06, AMBERL, 1.0, roll=s * k)     # an arrowhead
            self.polar(p, ang, 170.0, 108, -s * 8.2, 180).sign("DOCK " + "ABCDEFGHIJKL"[i] if s < 0 else "LANDING PADS", 34, 3.5, 0.2, s * 2.4, col="FFC46B")     # for whoever is on the way out

    def piers(self):
        for i, ang in enumerate(PIERS):
            p = "pier%d" % i
            self.polar(p, ang, 192.9, 113.6, 0, 0)
            self.box(0, 0, 0, 9, 1.3, 0.35, DEEP); self.box(0, -0.1, 0.02, 9.2, 0.1, 0.4, AMBERL, 1.0)
            self.sign("DOCK " + "ABCDEFGHIJKL"[i], 72, 0.68, 0.24, col="FFC46B")
            self.polar(p, ang, 183.1, 115.2, 0, 180)
            self.sign("DOCK " + "ABCDEFGHIJKL"[i], 40, 0.4, 0.4, col="FFC46B")
            self.polar(p, ang, 186.6, 108, -7.0, 90).gate("dock%d" % i, p)
            self.welcome(p, i, ang)
            x, z = at(ang, 191.2)
            ox, oz = out(ang)
            self.fields.append([round(x, 2), 111.4, round(z, 2), round(math.atan2(ox, oz), 4), 9.6, 6.6, 0])
            for u in (194.5, 212.5, 233.5):
                for v in (-5.0, 5.0):
                    self.polar(p, ang, u, 108, v)
                    self.box(0, 0, 0, 0.5, 2.6, 0.5, MID_HULL, solid=True); self.box(0, 2.6, 0, 0.6, 0.6, 0.6, WARM, 1.0); self.box(0, 3.2, 0, 0.75, 0.15, 0.75, DARK_HULL)
            self.polar(p, ang, 235.2, 108).rail(9, glow=True)
        for pad in pads():
            ang = PIERS[pad["pier"]]
            ox, oz = out(ang)
            self.frame("pier%d" % pad["pier"], pad["pos"][0], 108, pad["pos"][2], math.atan2(ox, oz))
            for k, ch in enumerate("%02d" % (pad["id"] + 1)):      # its number, in glowing tiles
                for row, bits in enumerate(DIGITS[int(ch)]):
                    a = 0
                    while a < 3:
                        n = 0
                        while a + n < 3 and bits[a + n] == "#": n += 1
                        if n: self.box((k * 4 + a + n / 2 - 3.5) * 0.62, 0.0, -10.4 + row * 0.62, n * 0.62, 0.05, 0.62, AMBERL, 0.9)
                        a += max(1, n)
            for q in range(4):               # arrows towards the middle
                a = q * math.pi / 2 + math.pi / 4
                self.box(math.sin(a) * 9, 0.0, math.cos(a) * 9, 0.5, 0.05, 0.5, AMBERL, 1.0)
        for i in range(12):                  # the great banners outside
            if i == 0: continue
            self.banner("out", i * 30, 187.4 if i % 3 == 0 else 184.6, 123, 11, 27, 0, big=True)

    def masts(self):
        """Thin aerials on the towers, beyond the height of the block world."""
        for x, z, y, h in ((0, -60, 250, 34), (-17, -57, 228, 20), (17, -57, 237, 24), (-31, -49, 209, 12), (31, -49, 215, 12)):
            self.frame("out", C + x + 0.5, y, C + z + 0.5)
            self.box(0, 0, 0, 0.7, h, 0.7, MID_HULL)
            for k in range(4): self.box(0, h * (0.3 + 0.17 * k), 0, 2.4 - 0.4 * k, 0.3, 2.4 - 0.4 * k, DARK_HULL)
            self.box(0, h, 0, 0.9, 0.9, 0.9, AMBERL, 1.0)
        self.frame("out", C, -26, C)
        self.box(0, 0, 0, 0.9, 32, 0.9, MID_HULL); self.box(0, -1, 0, 1.4, 1.4, 1.4, BLUEL, 1.0)
        for k in range(5): self.box(0, 6 + 5 * k, 0, 2 + 0.7 * k, 0.6, 2 + 0.7 * k, DARK_HULL)

    def all(self):
        self.concourse(); self.atrium(); self.ring(); self.deck(); self.hangar(); self.spokes(); self.piers(); self.masts()
        import black
        black.Black.furnish(self)
        self.spots = [p for p in self.spots if self.free(p)]

    def free(self, p):
        """Two blocks of air to stand in. Seats are inside their bench, which is invisible blocks, so only the head counts there."""
        X, Y, Z = int(p["x"]), int(p["y"] + 0.05), int(p["z"])
        return not self.V[Y + 1:Y + 3, Z, X].any() and (p["use"] == "sit" or (self.V[Y, Z, X] == 0 and self.V[Y - 1, Z, X] != 0))


FACES = [((1, 3, 7, 5), (1, 0, 0)), ((0, 4, 6, 2), (-1, 0, 0)), ((2, 6, 7, 3), (0, 1, 0)), ((0, 1, 5, 4), (0, -1, 0)), ((4, 5, 7, 6), (0, 0, 1)), ((0, 2, 3, 1), (0, 0, -1))]


def bake(boxes, sky, lamp):
    """Boxes to vertices (float32), rgba (glow in a), light (sky, lamp) and indices. Triangles wind clockwise, as Godot wants."""
    P = np.array([b[0] for b in boxes])
    col = np.array([(*b[1], int(b[2] * 255)) for b in boxes], np.uint8)
    mid = P.mean(1)
    pos, rgba, li = [], [], []
    for f, _ in FACES:
        q = P[:, f, :]
        n = np.cross(q[:, 1] - q[:, 0], q[:, 3] - q[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        flip = ((q.mean(1) - mid) * n).sum(1) < 0
        q = np.where(flip[:, None, None], q[:, ::-1], q)
        n = np.where(flip[:, None], -n, n)
        out_ = np.zeros((len(P), 4, 2), np.uint8)
        for k in range(4):
            s = q[:, k] * 0.9 + q.mean(1) * 0.1 + n * 0.55
            i = np.floor(s).astype(int)
            i = np.clip(i, 0, [N - 1, H - 1, N - 1])
            c = np.clip(np.floor(q.mean(1) + n * 0.55).astype(int), 0, [N - 1, H - 1, N - 1])
            for w, L in enumerate((sky, lamp)):
                v = L[i[:, 1], i[:, 2], i[:, 0]].astype(int)
                m = L[c[:, 1], c[:, 2], c[:, 0]].astype(int)
                out_[:, k, w] = np.maximum(v, m - 2) * 17
        pos.append(q); li.append(out_)
        rgba.append(np.repeat(col[:, None, :], 4, 1))
    pos = np.concatenate(pos).reshape(-1, 3).astype(np.float32)
    rgba = np.concatenate(rgba).reshape(-1, 4)
    li = np.concatenate(li).reshape(-1, 2)
    li = np.concatenate([li, np.full((len(li), 1), 255, np.uint8), np.zeros((len(li), 1), np.uint8)], 1)
    n = len(pos) // 4
    idx = (np.arange(n)[:, None] * 4 + np.array([0, 2, 1, 0, 3, 2])).astype(np.int32).ravel()
    return pos, rgba, li, idx
