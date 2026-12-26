#!/usr/bin/env python3
"""Builds biome + height maps for Earth and Oruna and 100 crash sites each.
usage: make_maps.py <land-10m.json> <earth-topology.png> <earth-blue-marble.jpg> <design dir>
Sources, all public domain: Natural Earth coastlines (npm world-atlas); NASA elevation and Blue Marble pictures
(npm three-globe, example/img). Real mountains, forests, deserts and ice end up where they are on Earth."""
import json, sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
W, H = 4096, 2048
K = W // 2048  # tuning numbers below are in 2048-wide pixels
SEA = 96  # height value at the waterline; 0 = deepest sea, 255 = highest peak
src, topo_png, marble_jpg, out = sys.argv[1:5]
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

def patch(cx, cy, rx, ry, much=1.0):
    """Like ell, with a coast of its own: bays, tongues and a few loose bits, so no patch looks like a stamp from space."""
    dx = (LON - cx + 180) % 360 - 180
    near = (np.abs(dx) < rx * 2.6) & (np.abs(LAT - cy) < ry * 2.6)
    out = np.full((H, W), -9.0)
    a, b, c = WARP[0][near] - .5, WARP[1][near] - .5, WARP[2][near] - .5
    big = np.clip(min(rx, ry) / 4, .45, 1.6)  # small patches bend less, or they would tear
    x = dx[near] / rx + a * 2.6 * big * much; y = (LAT[near] - cy) / ry + b * 2.6 * big * much
    out[near] = 1 - np.sqrt(x * x + y * y) + c * .9 * much
    return out

def ridge(pts, width):
    d = np.full((H, W), 1e9)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        vx, vy = x1 - x0, y1 - y0; L = vx * vx + vy * vy
        t = np.clip(((LON - x0) * vx + (LAT - y0) * vy) / L, 0, 1)
        d = np.minimum(d, np.hypot(LON - x0 - t * vx, LAT - y0 - t * vy))
    return np.exp(-(d / width) ** 2)

WARP = [noise(91, 22, 5, .55), noise(92, 22, 5, .55), noise(93, 60, 4, .6)]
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
land = np.array(im) > 0; lakes = np.zeros((H, W), bool)
for e in [(-87.5, 47.6, 4, 1.1), (-87, 43.8, 1, 2.2), (-82.3, 44.8, 1.6, 1.5), (-81, 42.2, 2, .6), (-77.8, 43.6, 1.9, .5),
          (33, -1, 1.5, 1.5), (29.6, -6, .5, 2.4), (108, 53.5, 1.6, 1.6), (-114, 61.5, 2.5, .8), (-121, 66, 2, .8)]:
    lake = ell(*e) >= 0; land &= ~lake; lakes |= lake
n1, n2, n3 = noise(11), noise(12, 8), noise(13, 16, 5)
inl = dist(land); off = dist(~land)
def load(f, mode): return np.asarray(Image.open(f).convert(mode).resize((W, H), Image.BICUBIC)).astype(np.float32)
el = load(topo_png, "L") * land                       # real elevation, 0 to 248
def band(a, s):
    """Mean over land only, so coasts are not dragged down by the sea."""
    return smooth(a * land, s) / np.maximum(smooth(land.astype(np.float32), s), .02)
broad = band(el, 5 * K)
relief = band(np.abs(el - broad), 5 * K)              # how broken the ground is: plateaus are high but calm
m = np.clip((relief - 3.5) / 13, 0, 1)
calm = np.clip(inl / 14, 0, 1)
hl = SEA + 3 + 7 * calm + 50 * (np.clip(broad, 0, 230) / 230) ** .62 * calm + 34 * np.clip((el - broad) / 40, -.5, 1.2) * calm + 9 * np.clip(n2 - .35, 0, 1) * calm
greenland = ell(-41, 73, 20, 13) > 0; ant = LAT < -61
hl = np.where(land & (greenland | ant), SEA + 6 + 46 * np.clip(inl / 60, 0, 1) + 20 * m, hl)
rgb = load(marble_jpg, "RGB")
sb = rgb.max(2); deep = smooth(sb, 3 * K)             # the picture shades shelves lighter than the abyss
shelf = np.clip((deep - 60) / 70, 0, 1)
ice_pic = np.abs(LAT) > 60
shelf = np.where(ice_pic, np.clip(1 - off / 50, 0, 1), shelf)
hs = SEA - 5 - 20 * np.clip(off / 9, 0, 1) - 52 * np.clip((off - 6) / 26, 0, 1) * (1 - shelf) * (.75 + .5 * n1)
he = np.clip(np.where(land, np.maximum(hl, SEA + 1), np.minimum(hs, SEA - 2)), 2, 255)
al = np.abs(LAT + (n2 - .5) * 9)
E = ["ocean", "deep_ocean", "coral_reef", "beach", "grassland", "temperate_forest", "taiga", "tundra", "ice_cap", "desert", "savanna", "rainforest", "wetland", "mountains", "red_outback",
     "cherry_grove", "autumn_forest", "redwood_forest", "karst_forest", "canyonlands", "mangrove", "flower_meadow", "volcanic", "kelp_forest", "steppe", "scrubland", "frozen_sea", "oasis", "salt_flat", "sea_shelf"]
ix = {b: i for i, b in enumerate(E)}
# Land cover from the satellite picture. Sea pixels are filled from the nearest land first, so coasts keep their colour.
fill = ndi.distance_transform_edt(~(land & (inl > 1.2)), return_distances=False, return_indices=True)
c = np.stack([smooth(rgb[..., i][fill[0], fill[1]], 1.1 * K) for i in range(3)], -1)
r_, g_, b_ = c[..., 0], c[..., 1], c[..., 2]
lum = c.mean(2) + (n3 - .5) * 16
green = (g_ - .5 * (r_ + b_)) / (lum + 8)              # green against red and blue
redness = (r_ - b_) / (lum + 8)
white = (c.min(2) > 105) & (redness < .32) & (al > 38)
dry = np.clip((lum - 62) / 60, 0, 1)
be = np.full((H, W), ix["grassland"])
trop = al < 24
be[trop] = ix["savanna"]
be[trop & (lum < 62) & (r_ < g_ * 1.12)] = ix["rainforest"]
mid = (al >= 24) & (al < 52)
be[mid & (lum < 68)] = ix["temperate_forest"]
be[mid & (lum >= 68) & (lum < 96)] = ix["grassland"]
be[mid & (lum >= 96)] = ix["steppe"]
be[(al < 50) & (lum > 128)] = ix["desert"]
be[(al < 36) & (lum > 112) & (redness > .45)] = ix["desert"]
be[al >= 50] = ix["temperate_forest"]
be[(al >= 50) & (lum > 78) & ~white] = ix["grassland"]
be[al >= 54] = ix["taiga"]
be[al >= 66] = ix["tundra"]
be[white & (al >= 54) & (lum > 170) & (al > 62)] = ix["tundra"]
def paint(b, es, j=.35, where=None):
    for e in es:
        k = patch(*e) + (n3 - .5) * j > 0
        be[k if where is None else k & where] = ix[b]
wood = np.isin(be, [ix["temperate_forest"], ix["taiga"], ix["grassland"]])
paint("grassland", [(-98, 42, 8, 8), (-62, -35, 7, 5), (35, 50, 12, 3)], where=wood)
paint("autumn_forest", [(-74, 44, 8, 4.5), (-84, 41, 5, 4), (-79, 37, 4, 4), (127, 43, 6, 4), (14, 49, 6, 2.5), (25, 46, 4, 2)], where=wood)
paint("redwood_forest", [(-123, 42, 3, 7), (-123, 48, 3, 3), (174, -39, 4, 3), (146.5, -42, 2.5, 2)], where=wood | (be == ix["steppe"]))
paint("cherry_grove", [(137, 36, 7, 5), (128, 36, 2.6, 2.6), (119, 30, 3, 2.4)], .5, where=lum < 110)
paint("karst_forest", [(108.5, 24, 6, 4), (105, 20, 3, 4), (99, 9.5, 2, 4), (113, 1, 4, 3), (-79.5, 21.5, 4, 1.4), (19, 44, 1.6, 2)], .5, where=lum < 105)
paint("scrubland", [(-5, 39, 5, 3.4), (12, 42, 4, 4), (22, 39, 3.6, 3.2), (33, 38, 5, 2), (4, 36, 7, 1.6), (-119, 35, 2.4, 4), (-71, -33, 1.6, 4), (19.5, -33, 3.4, 1.8), (117, -33, 3, 2.4), (139, -35, 3, 2), (35, 33, 1.6, 2.6)], .4)
paint("canyonlands", [(-111, 36.5, 5.4, 4), (36, 30, 2.4, 2.4), (17.5, -26, 2.6, 3.4), (127, -17, 4, 2.6), (15, 21, 6, 3.4), (-2, 14, 3, 1.6), (77, 41.5, 4, 1.4), (-66, -29, 1.8, 3)], .4)
paint("salt_flat", [(-67.5, -20.3, 1.5, 1.4), (-113.5, 40.8, 1, .8), (40.8, 14, .9, 1), (54, 34.5, 2.6, 1), (137, -29, 1.6, 1)], .25)
paint("wetland", [(-81, 27, 1.4, 2), (-91, 30.5, 3, 1.4), (-57, -18, 3, 3.5), (30, 7.5, 4, 2.4), (23, -19, 2.4, 1.6), (73, 61, 8, 3), (27, 52, 4, 1.4)])
paint("volcanic", [(-19, 65, 5, 1.7), (-155.5, 19.7, 1.4, 1.2), (160, 56, 2.6, 4), (36.5, -2.5, 1.6, 2), (110, -7.4, 4, .9), (-91, -.5, 1.4, 1.2), (15, 38, 1, 1), (-28, 38.6, 3, 1), (55.5, -21, 1, 1), (-121.5, 44.5, .8, 2.4), (-78, -1, .9, 1.6), (130.8, 32.5, 1, 1)], .3)
red = (ell(133, -25, 17, 9) + (n3 - .5) * .3 > 0) & (redness > .5) & (lum > 72) | (patch(133, -25, 11, 6) > 0)
be[red] = ix["red_outback"]
be[(al >= 66)] = ix["tundra"]
be[(m > .5) & (al > 40) | (m > .62)] = ix["mountains"]
paint("volcanic", [(-19, 65, 4, 1.5), (-155.5, 19.7, 1.2, 1)], .3)
be[greenland | ant | (al > 79)] = ix["ice_cap"]
edge = (inl <= 1.5) & (np.abs(LAT) < 55) & (n3 > .42); be[edge] = ix["beach"]
be[(inl <= 3.2) & (np.abs(LAT) < 25) & (n2 > .5) & (lum < 92)] = ix["mangrove"]
paint("mangrove", [(89.5, 22, 2.4, .9)], .3)
be[~land] = np.where(he[~land] < 56, ix["deep_ocean"], ix["ocean"])
near = (~land) & (off < 7) & (he > 66)
be[(~land) & (off >= 7) & (he > 66)] = ix["sea_shelf"]
be[near & (np.abs(LAT) < 28) & (n1 > .47)] = ix["coral_reef"]
be[(~land) & (he > 60) & (ell(148, -17.5, 5, 7) > 0)] = ix["coral_reef"]
be[near & (np.abs(LAT) > 30) & (np.abs(LAT) < 62) & (n1 > .47)] = ix["kelp_forest"]
be[lakes & ~land] = ix["ocean"]
be[(~land) & ((LAT > 74 + (n2 - .5) * 10) | (LAT < -60 + (n2 - .5) * 6))] = ix["frozen_sea"]
be[(~land) & (np.abs(LAT) > 84)] = ix["ice_cap"]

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
O = ["shallow_sea", "teal_deep", "salt_shore", "amber_plains", "goldleaf_forest", "violet_highlands", "crystal_fields", "rust_desert", "domelands", "pale_cap",
     "mesa_lands", "bloom_thicket", "glow_marsh", "sky_isles", "hex_barrens", "crimson_grove", "glow_reef"]
oi = {b: i for i, b in enumerate(O)}
bo = np.full((H, W), oi["amber_plains"]); alo = np.abs(LAT + (o3 - .5) * 10)
o5, o6 = noise(46, 7, 5), noise(47, 9, 5)
bo[(o4 > .56) & (alo < 62)] = oi["goldleaf_forest"]
bo[(o5 > .56) & (alo < 58)] = oi["mesa_lands"]
bo[(o6 > .66) & (alo < 60)] = oi["bloom_thicket"]
bo[(o6 < .33) & (alo < 56)] = oi["crimson_grove"]
bo[(alo < 24) & (o1 > np.quantile(o1, .6)) & (o4 < .5)] = oi["rust_desert"]
bo[(rid > .74)] = oi["violet_highlands"]
bo[(o5 < .27) & (alo < 60) & (inl2 > 6)] = oi["hex_barrens"]
bo[(noise(48, 10, 4) > .75) & (alo < 58) & (inl2 > 10)] = oi["sky_isles"]
bo[(inl2 < 9) & (noise(49, 12, 4) > .6) & (alo < 50)] = oi["glow_marsh"]
bo[(noise(45, 14, 4) > .77) & (alo < 66)] = oi["crystal_fields"]
domes = []
for _ in range(4000):
    if len(domes) == 26: break
    x, y = int(rng.integers(2048)) * K, int(rng.integers(260, 760)) * K
    if inl2[y, x] > 22 and all(np.hypot((x - a + W / 2) % W - W / 2, y - b) > 95 * K for a, b, _ in domes): domes.append((x, y, int(rng.integers(7, 13)) * K))
X, Y = np.meshgrid(np.arange(W), np.arange(H))
for x, y, r in domes:
    bo[patch((x + .5) / W * 360 - 180, 90 - (y + .5) / H * 180, r * 2.4 / W * 360, r * 2.4 / H * 180, .8) > 0] = oi["domelands"]
    # the domes themselves are placed by the game, from the biome's features field
bo[alo > 70] = oi["pale_cap"]
bo[(inl2 <= 1.5) & (alo < 66)] = oi["salt_shore"]
ho = np.clip(np.where(lo, np.maximum(ho, SEA + 1), np.minimum(ho, SEA - 2)), 2, 255)
bo[~lo] = np.where(ho[~lo] < 56, oi["teal_deep"], oi["shallow_sea"]); bo[(~lo) & (off2 < 9) & (np.abs(LAT) < 50) & (o4 > .5)] = oi["glow_reef"]; bo[(~lo) & (np.abs(LAT) > 78)] = oi["pale_cap"]

# ---------- crash sites ----------
def sites(b, h, landmask, names, ok, seed, gap):
    okm = np.isin(b, [names.index(k) for k in ok]) & landmask
    okm &= (ndi.minimum_filter(okm.astype(np.uint8), 8 * K + 1, mode=("nearest", "wrap")) > 0)   # no shore or biome edge within 4 px
    slope = ndi.maximum_filter(h, 4 * K + 1, mode=("nearest", "wrap")) - ndi.minimum_filter(h, 4 * K + 1, mode=("nearest", "wrap"))
    okm &= (slope < 7) & (np.abs(LAT) < 62)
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
def keep(name, b, landmask, names):
    """Crash sites never move once players have started there; only the name of the land around them follows the map."""
    f = out + "/data/crash_sites.json"
    if not os.path.exists(f) or "--new-sites" in sys.argv: return None
    s = json.load(open(f))["sites"][name]
    for q in s:
        x, y = int(q["u"] * W), int(q["v"] * H)
        assert landmask[y, x], (name, q)
        if names[b[y, x]] != q["biome"]: print("site", name, q["id"], q["biome"], "->", names[b[y, x]])
        q["biome"] = names[b[y, x]]
    return "kept", s
ge, se = keep("earth", be, land, E) or sites(be, he, land, E, ["grassland", "temperate_forest", "taiga", "savanna", "rainforest", "autumn_forest", "cherry_grove"], 5, 60)
go, so = keep("oruna", bo, lo, O) or sites(bo, ho, lo, O, ["amber_plains", "goldleaf_forest", "bloom_thicket", "crimson_grove"], 6, 60)

COL = {"ocean": "2f6fb0", "deep_ocean": "1d4a80", "coral_reef": "3fb7c0", "beach": "ead9a0", "grassland": "8fc25a", "temperate_forest": "3f8a3a", "taiga": "2f6650", "tundra": "b7c4b0", "ice_cap": "f2f7fb", "desert": "ecd08a", "savanna": "c3b256", "rainforest": "1f6e2c", "wetland": "5b7d52", "mountains": "8d8a86", "red_outback": "c8622f",
       "cherry_grove": "e39ab8", "autumn_forest": "c9772e", "redwood_forest": "2c5a38", "karst_forest": "3c7f4e", "canyonlands": "b5603a", "mangrove": "4a6b3c", "flower_meadow": "a6cf6a", "volcanic": "3d3a40",
       "kelp_forest": "2c6f78", "steppe": "c9b872", "scrubland": "9aa35c", "frozen_sea": "cfe6f2", "oasis": "6fae4a", "salt_flat": "f3efe6", "sea_shelf": "3a80bd",
       "mesa_lands": "a4553a", "bloom_thicket": "7b4ba0", "glow_marsh": "3a7f7a", "sky_isles": "9a7fd0", "hex_barrens": "4a4358", "crimson_grove": "b8323e", "glow_reef": "4fd0c0",
       "shallow_sea": "3fb3ac", "teal_deep": "1c6f78", "salt_shore": "f0dcc8", "amber_plains": "e08a3c", "goldleaf_forest": "e8b93a", "violet_highlands": "6b4a9a", "crystal_fields": "b04be8", "rust_desert": "c4502a", "domelands": "9c2f45", "pale_cap": "efe6f5"}
def save(name, b, h, names):
    h = np.where(h > SEA, np.maximum(SEA + 1, SEA + (h - SEA) * .84), h)   # keep peaks below y=230
    p = Image.fromarray(b.astype(np.uint8), "P"); pal = []
    for n in names: pal += [int(COL[n][i:i + 2], 16) for i in (0, 2, 4)]
    p.putpalette(pal + [0] * (768 - len(pal))); p.convert("RGB").save(f"{out}/maps/{name}_biomes.png")
    Image.fromarray(np.round(h).astype(np.uint8), "L").save(f"{out}/maps/{name}_height.png")
    p.convert("RGB").save(f"/tmp/{name}_preview.png")
save("earth", be, he, E); save("oruna", bo, ho, O)
json.dump({"version": 1, "size": [W, H], "sea_level": SEA, "metres_per_unit": 1, "source": "Coastline: Natural Earth. Elevation and land cover: NASA Blue Marble. All public domain.", "biome_index": {"earth": E, "oruna": O}, "biome_colors": COL}, open(out + "/data/maps.json", "w"), indent=1)
json.dump({"version": 1, "protect_radius_blocks": 24, "starter_ring": {"from_blocks": 24, "to_blocks": 64, "trees": 6, "exposed_ore_blocks": {"iron_ore": 12, "copper_ore": 8, "coal_like_ore": 8}, "food_plants": 6, "regrow_minutes": 10}, "sites": {"earth": se, "oruna": so}}, open(out + "/data/crash_sites.json", "w"), indent=1)
for n, b, names in (("earth", be, E), ("oruna", bo, O)):
    c = np.bincount(b.ravel(), minlength=len(names)) / b.size * 100; print(n, {k: round(float(v), 1) for k, v in zip(names, c)})
print("site gap px", ge, go)
