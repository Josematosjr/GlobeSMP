#!/usr/bin/env python3
"""Builds biome + height maps for Earth and Oruna and 100 crash sites each.
usage: make_maps.py <land-10m.json from npm world-atlas (Natural Earth, public domain)> <design dir>"""
import json, sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
W, H = 4096, 2048
K = W // 2048  # tuning numbers below are in 2048-wide pixels
SEA = 96  # height value at the waterline; 0 = deepest sea, 255 = highest peak
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out + "/maps", exist_ok=True); os.makedirs(out + "/data", exist_ok=True)
lon = (np.arange(W) + .5) / W * 360 - 180
lat = 90 - (np.arange(H) + .5) / H * 180
LON, LAT = np.meshgrid(lon, lat)

def noise(seed, base=4, octaves=6, gain=.5):
    """Fractal noise sampled on a cylinder, so it is seamless east to west."""
    rng = np.random.default_rng(seed); tot = np.zeros((H, W)); amp = 1; s = 0
    for o in range(octaves):
        f = base * 2 ** o
        g = rng.random((f // 2 + 3, f)); g = np.concatenate([g, g[:, :1]], 1)
        x = np.arange(W) / W * f; y = np.arange(H) / H * (f / 2)
        xi = x.astype(int); yi = y.astype(int); tx = x - xi; ty = y - yi
        tx = tx * tx * (3 - 2 * tx); ty = (ty * ty * (3 - 2 * ty))[:, None]
        a = g[np.ix_(yi, xi)]; b = g[np.ix_(yi, xi + 1)]; c = g[np.ix_(yi + 1, xi)]; d = g[np.ix_(yi + 1, xi + 1)]
        tot += amp * ((a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty); s += amp; amp *= gain
    tot /= s
    return (tot - tot.min()) / (tot.max() - tot.min())

def dist(mask):
    """Distance (2048-wide pixels) to the nearest False, wrapping east to west. Exact up to 200, which is all that is used."""
    p = 200 * K
    return ndi.distance_transform_edt(np.concatenate([mask[:, -p:], mask, mask[:, :p]], 1))[:, p:p + W].astype(np.float32) / K

def ell(cx, cy, rx, ry):
    dx = (LON - cx + 180) % 360 - 180
    return 1 - np.sqrt((dx / rx) ** 2 + ((LAT - cy) / ry) ** 2)

def ridge(pts, width):
    d = np.full((H, W), 1e9)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        vx, vy = x1 - x0, y1 - y0; L = vx * vx + vy * vy
        t = np.clip(((LON - x0) * vx + (LAT - y0) * vy) / L, 0, 1)
        d = np.minimum(d, np.hypot(LON - x0 - t * vx, LAT - y0 - t * vy))
    return np.exp(-(d / width) ** 2)

def smooth(a, s): return ndi.gaussian_filter(a, s, mode=("nearest", "wrap"))

# ---------- Earth ----------
topo = json.load(open(src)); sc, tr = topo["transform"]["scale"], topo["transform"]["translate"]
arcs = []
for a in topo["arcs"]:
    p = np.cumsum(np.array(a), 0); arcs.append((p * sc + tr).tolist())
def ring(ids):
    r = []
    for i in ids:
        a = arcs[i] if i >= 0 else arcs[~i][::-1]; r += a[1:] if r else a
    if min(y for _, y in r) > -80:                       # unwrap rings that cross the 180 degree line
        q = [r[0]]
        for x, y in r[1:]: q.append((x + 360 * round((q[-1][0] - x) / 360), y))
        r = q
    return [((x + 180) / 360 * W, (90 - y) / 180 * H) for x, y in r]
im = Image.new("L", (W, H), 0); dr = ImageDraw.Draw(im)
def geoms(g):
    if g["type"] == "GeometryCollection":
        for x in g["geometries"]: yield from geoms(x)
    elif g["type"] == "MultiPolygon": yield from g["arcs"]
    elif g["type"] == "Polygon": yield g["arcs"]
for poly in geoms(topo["objects"]["land"]):
    for k, r in enumerate(poly):
        pts = ring(r)
        if len(pts) > 2:
            for o in (-W, 0, W): dr.polygon([(x + o, y) for x, y in pts], fill=0 if k else 1)
land = np.array(im) > 0
for e in [(-87.5, 47.6, 4, 1.1), (-87, 43.8, 1, 2.2), (-82.3, 44.8, 1.6, 1.5), (-81, 42.2, 2, .6), (-77.8, 43.6, 1.9, .5),
          (33, -1, 1.5, 1.5), (29.6, -6, .5, 2.4), (108, 53.5, 1.6, 1.6), (-114, 61.5, 2.5, .8), (-121, 66, 2, .8)]:
    land &= ell(*e) < 0
n1, n2, n3 = noise(11), noise(12, 8), noise(13, 16, 5)
R = [([(-150, 63), (-135, 60), (-122, 52), (-114, 45), (-107, 39), (-105, 32), (-101, 24), (-97, 18)], 4.2, 1.0),
     ([(-122, 48), (-121, 41), (-118, 36)], 1.6, .7), ([(-84, 34), (-79, 39), (-72, 44)], 2, .4),
     ([(-75, 9), (-78, 0), (-76, -10), (-68, -18), (-69, -30), (-71, -42), (-73, -51)], 2.6, 1.15),
     ([(-1, 42.7), (2, 42.5)], 1, .6), ([(6, 45), (10, 46.6), (15, 47)], 1.6, .95), ([(20, 49), (25, 46)], 1.4, .5),
     ([(8, 60), (14, 65), (20, 69)], 2.2, .6), ([(59, 52), (60, 60), (65, 67)], 1.7, .5), ([(40, 43.5), (48, 41)], 1.4, .8),
     ([(-8, 31), (0, 34), (8, 35.5)], 1.7, .6), ([(38, 13), (39, 8)], 3.3, .75), ([(35, 0), (36, -4), (33, -10)], 1.8, .55),
     ([(28, -30), (30, -27)], 1.8, .55), ([(34, 38), (46, 37), (52, 32)], 2.6, .6),
     ([(70, 35), (77, 34), (84, 29), (92, 28), (97, 28)], 2.8, 1.35), ([(80, 34), (90, 34), (98, 34)], 4.8, .95),
     ([(70, 41), (78, 42), (88, 44)], 2, .85), ([(87, 49), (98, 51), (110, 54)], 2.4, .5), ([(125, 63), (140, 65), (155, 64)], 3.5, .5),
     ([(137, 35), (139, 37)], 1.2, .7), ([(146, -37), (149, -34), (151, -28)], 1.4, .35), ([(168, -45), (171, -43)], 1.1, .75),
     ([(137, -4), (145, -6)], 1.5, .8), ([(98, 2), (102, -3)], 1, .5), ([(46, -22), (48, -16)], 1.1, .4)]
m = np.zeros((H, W))
for pts, w, a in R: m = np.maximum(m, a * ridge(pts, w))
inl = dist(land); off = dist(~land)
m *= .6 + .8 * n3
hl = SEA + 3 + 14 * np.clip(inl / 60, 0, 1) + 26 * np.clip(n2 - .35, 0, 1) * np.clip(inl / 15, 0, 1) + 112 * m * np.clip(inl / 8, .15, 1)
greenland = ell(-41, 73, 20, 13) > 0; ant = LAT < -61
hl = np.where(land & (greenland | ant), hl + 45 * np.clip(inl / 60, 0, 1), hl)
hs = SEA - 4 - 26 * np.clip(off / 22, 0, 1) - 58 * np.clip((off - 14) / 70, 0, 1) * (.5 + .7 * n1)
he = np.clip(np.where(land, np.maximum(hl, SEA + 1), np.minimum(hs, SEA - 2)), 2, 255)
al = np.abs(LAT + (n2 - .5) * 9)
E = ["ocean", "deep_ocean", "coral_reef", "beach", "grassland", "temperate_forest", "taiga", "tundra", "ice_cap", "desert", "savanna", "rainforest", "wetland", "mountains", "red_outback"]
ix = {b: i for i, b in enumerate(E)}
be = np.full((H, W), ix["grassland"])
be[al < 23] = ix["savanna"]
fo = (al >= 27) & (al < 54) & (n1 + .25 * n3 > .52); be[fo] = ix["temperate_forest"]
be[al >= 52] = ix["taiga"]; be[al >= 66] = ix["tundra"]
def paint(b, es, j=.35):
    for e in es: be[ell(*e) + (n3 - .5) * j > 0] = ix[b]
paint("temperate_forest", [(-78, 40, 13, 9), (10, 50, 17, 7), (115, 27, 9, 7), (138, 37, 6, 6), (-122, 46, 4, 7), (147, -37, 6, 4), (172, -42, 6, 6), (-72, -42, 4, 7), (40, 55, 20, 4)])
paint("grassland", [(-100, 43, 8, 10), (62, 49, 22, 4), (-62, -35, 8, 6), (108, 47, 12, 3)])
paint("rainforest", [(-62, -4, 15, 11), (-84, 11, 6, 5), (20, 0, 12, 6), (-5, 6, 9, 2.6), (103, 14, 9, 8), (113, 0, 24, 8), (143, -6, 9, 5), (49, -17, 2.2, 7), (75, 12, 2.5, 6), (-49, -22, 4, 8), (145, -16, 2, 5), (94, 25, 5, 4)])
paint("desert", [(8, 23, 30, 9.5), (45, 24, 14, 10), (58, 32, 9, 5), (71, 27, 5, 4), (84, 39, 8, 3.2), (103, 42, 11, 3.6), (16, -23, 4, 7), (-70, -23, 2.5, 7), (-67, -45, 4, 6), (62, 41, 8, 3.5)])
paint("red_outback", [(133, -25, 14, 7), (-111, 36, 6, 4)])
paint("wetland", [(-81, 27, 2, 2.5), (-91, 30.5, 3, 1.6), (-57, -18, 3, 3.5), (30, 7.5, 4, 2.4), (23, -19, 3, 2), (89.5, 23, 3, 1.8), (73, 61, 8, 3)])
be[al >= 66] = ix["tundra"]
be[(m > .5) & (LAT > -60)] = ix["mountains"]
be[greenland | ant | (al > 79)] = ix["ice_cap"]
edge = (inl <= 1.5) & (np.abs(LAT) < 55) & (n3 > .42); be[edge] = ix["beach"]
be[~land] = np.where(he[~land] < 48, ix["deep_ocean"], ix["ocean"])
be[(~land) & (np.abs(LAT) < 26) & (off < 6) & (n1 > .52)] = ix["coral_reef"]
be[(~land) & (np.abs(LAT) > 80)] = ix["ice_cap"]

# ---------- Oruna: one belt continent, two smaller lands, round inland seas ----------
o1, o2, o3, o4 = noise(41, 4, 7, .52), noise(42, 6), noise(43, 16, 5), noise(44, 8)
f = o1 + .30 * np.exp(-((LAT - 14 * np.sin(np.radians(LON * 2))) / 24) ** 2) - .10
rng = np.random.default_rng(7)
for _ in range(9):
    x, y, r = rng.uniform(-180, 180), rng.uniform(-35, 45), rng.uniform(5, 11)
    f -= .45 * np.clip(ell(x, y, r, r) * 3, 0, 1)
thr = np.quantile(f, .42); lo = f > thr              # 58% land: dry world
inl2, off2 = dist(lo), dist(~lo)
rid = np.clip(1 - np.abs(o2 - .5) * 9, 0, 1) * np.clip(inl2 / 14, 0, 1)
ho = np.where(lo, SEA + 3 + 20 * np.clip(inl2 / 50, 0, 1) + 22 * o4 + 78 * rid * (.5 + .7 * o3), SEA - 3 - 40 * np.clip(off2 / 45, 0, 1) - 14 * o3 * np.clip(off2 / 20, 0, 1))
O = ["shallow_sea", "teal_deep", "salt_shore", "amber_plains", "goldleaf_forest", "violet_highlands", "crystal_fields", "rust_desert", "domelands", "pale_cap"]
oi = {b: i for i, b in enumerate(O)}
bo = np.full((H, W), oi["amber_plains"]); alo = np.abs(LAT + (o3 - .5) * 10)
bo[(o4 > .52) & (alo < 62)] = oi["goldleaf_forest"]
bo[(alo < 24) & (o1 > np.quantile(o1, .6)) & (o4 < .5)] = oi["rust_desert"]
bo[(rid > .55)] = oi["violet_highlands"]
bo[(noise(45, 14, 4) > .70) & (alo < 66)] = oi["crystal_fields"]
domes = []
for _ in range(4000):
    if len(domes) == 26: break
    x, y = int(rng.integers(2048)) * K, int(rng.integers(260, 760)) * K
    if inl2[y, x] > 22 and all(np.hypot((x - a + W / 2) % W - W / 2, y - b) > 95 * K for a, b, _ in domes): domes.append((x, y, int(rng.integers(7, 13)) * K))
X, Y = np.meshgrid(np.arange(W), np.arange(H))
for x, y, r in domes:
    d = np.hypot((X - x + W / 2) % W - W / 2, Y - y)
    bo[d < r * 2.4 + 6 * K * (o3 - .5)] = oi["domelands"]
    # the domes themselves are placed by the game, from the biome's features field
bo[alo > 70] = oi["pale_cap"]
bo[(inl2 <= 1.5) & (alo < 66)] = oi["salt_shore"]
ho = np.clip(np.where(lo, np.maximum(ho, SEA + 1), np.minimum(ho, SEA - 2)), 2, 255)
bo[~lo] = np.where(ho[~lo] < 56, oi["teal_deep"], oi["shallow_sea"]); bo[(~lo) & (np.abs(LAT) > 78)] = oi["pale_cap"]

# ---------- crash sites ----------
def sites(b, h, landmask, names, ok, seed, gap):
    okm = np.isin(b, [names.index(k) for k in ok]) & landmask
    okm &= (ndi.minimum_filter(okm.astype(np.uint8), 8 * K + 1, mode=("nearest", "wrap")) > 0)   # no shore or biome edge within 4 px
    slope = ndi.maximum_filter(h, 4 * K + 1, mode=("nearest", "wrap")) - ndi.minimum_filter(h, 4 * K + 1, mode=("nearest", "wrap"))
    okm &= (slope < 9) & (np.abs(LAT) < 62)
    ys, xs = np.nonzero(okm); r = np.random.default_rng(seed); order = r.permutation(len(ys)); g = gap
    while True:
        got = []
        for k in order:
            x, y = int(xs[k]), int(ys[k])
            if all(np.hypot((x - a + W / 2) % W - W / 2, y - c) >= g * K for a, c in got): got.append((x, y))
            if len(got) == 100: break
        if len(got) == 100: break
        g -= 2
    got.sort()
    return g, [{"id": i + 1, "u": round((x + .5) / W, 6), "v": round((y + .5) / H, 6), "biome": names[b[y, x]]} for i, (x, y) in enumerate(got)]
ge, se = sites(be, he, land, E, ["grassland", "temperate_forest", "taiga", "savanna", "rainforest"], 5, 60)
go, so = sites(bo, ho, lo, O, ["amber_plains", "goldleaf_forest"], 6, 60)

COL = {"ocean": "2f6fb0", "deep_ocean": "1d4a80", "coral_reef": "3fb7c0", "beach": "ead9a0", "grassland": "8fc25a", "temperate_forest": "3f8a3a", "taiga": "2f6650", "tundra": "b7c4b0", "ice_cap": "f2f7fb", "desert": "ecd08a", "savanna": "c3b256", "rainforest": "1f6e2c", "wetland": "5b7d52", "mountains": "8d8a86", "red_outback": "c8622f",
       "shallow_sea": "3fb3ac", "teal_deep": "1c6f78", "salt_shore": "f0dcc8", "amber_plains": "e08a3c", "goldleaf_forest": "e8b93a", "violet_highlands": "6b4a9a", "crystal_fields": "b04be8", "rust_desert": "c4502a", "domelands": "9c2f45", "pale_cap": "efe6f5"}
def save(name, b, h, names):
    h = np.where(h > SEA, np.maximum(SEA + 1, SEA + (h - SEA) * .84), h)   # keep peaks below y=230
    p = Image.fromarray(b.astype(np.uint8), "P"); pal = []
    for n in names: pal += [int(COL[n][i:i + 2], 16) for i in (0, 2, 4)]
    p.putpalette(pal + [0] * (768 - len(pal))); p.convert("RGB").save(f"{out}/maps/{name}_biomes.png")
    Image.fromarray(np.round(h).astype(np.uint8), "L").save(f"{out}/maps/{name}_height.png")
    p.convert("RGB").save(f"/tmp/{name}_preview.png")
save("earth", be, he, E); save("oruna", bo, ho, O)
json.dump({"version": 1, "size": [W, H], "sea_level": SEA, "metres_per_unit": 1, "source": "Earth coastline: Natural Earth (public domain)", "biome_index": {"earth": E, "oruna": O}, "biome_colors": COL}, open(out + "/data/maps.json", "w"), indent=1)
json.dump({"version": 1, "protect_radius_blocks": 24, "starter_ring": {"from_blocks": 24, "to_blocks": 64, "trees": 6, "exposed_ore_blocks": {"iron_ore": 12, "copper_ore": 8, "coal_like_ore": 8}, "food_plants": 6, "regrow_minutes": 10}, "sites": {"earth": se, "oruna": so}}, open(out + "/data/crash_sites.json", "w"), indent=1)
for n, b, names in (("earth", be, E), ("oruna", bo, O)):
    c = np.bincount(b.ravel(), minlength=len(names)) / b.size * 100; print(n, {k: round(float(v), 1) for k, v in zip(names, c)})
print("site gap px", ge, go)
