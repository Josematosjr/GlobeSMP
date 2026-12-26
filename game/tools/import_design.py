#!/usr/bin/env python3
"""Copies design/data and design/maps into the Godot project, packing maps into small raw files.
Usage: import_design.py <design folder> <project folder>"""
import gzip, hashlib, json, os, sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1], os.path.join(sys.argv[2], "data")
os.makedirs(dst, exist_ok=True)
h = hashlib.sha256()
for f in ["blocks", "items", "recipes", "planets", "animals", "tutorial", "rules", "intro", "crash_sites", "places", "info"]:
    d = json.load(open(f"{src}/data/{f}.json"))
    raw = json.dumps(d, separators=(",", ":"), sort_keys=True).encode()
    h.update(raw)
    open(f"{dst}/{f}.json", "wb").write(raw)
planets = json.load(open(f"{src}/data/planets.json"))["planets"]
for p in planets:
    if not p.get("height_map"):
        continue
    hm = np.asarray(Image.open(f"{src}/maps/{p['height_map']}").convert("L"), dtype=np.uint8)
    bm = np.asarray(Image.open(f"{src}/maps/{p['biome_map']}").convert("RGB"), dtype=np.int32)
    code = (bm[..., 0] << 16) | (bm[..., 1] << 8) | bm[..., 2]
    out = np.full(code.shape, 255, dtype=np.uint8)
    for i, b in enumerate(p["biomes"]):
        out[code == int(b["map_color"].lstrip("#"), 16)] = i
    assert (out != 255).all(), f"{p['id']}: {int((out == 255).sum())} map pixels match no biome"
    assert hm.shape == out.shape
    # An importable size header, then height bytes, then biome bytes.
    raw = np.array([hm.shape[1], hm.shape[0]], dtype="<u4").tobytes() + hm.tobytes() + out.tobytes()
    h.update(raw)
    open(f"{dst}/{p['id']}.map", "wb").write(gzip.compress(raw, 6, mtime=0))
    print(p["id"], hm.shape, len(raw))
for f in ["blocks", "items"]:   # pictures painted by design/tools/make_textures.py and make_items.py
    if os.path.exists(f"{src}/maps/{f}.art"):
        open(f"{dst}/{f}.art.map", "wb").write(open(f"{src}/maps/{f}.art", "rb").read())
print("content", h.hexdigest()[:16])
