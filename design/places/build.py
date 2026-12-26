#!/usr/bin/env python3
"""build.py <earth|worlds> [name ...] [--look <folder>]: bakes places, all or only the named files."""
import importlib.util, os, sys, time
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit


def one(job):
    path, look = job
    kit.ALL.clear()
    t = time.time()
    s = importlib.util.spec_from_file_location("place_" + os.path.basename(path)[:-3], path)
    s.loader.exec_module(importlib.util.module_from_spec(s))
    out = []
    for p in kit.ALL:
        if not hasattr(p, "rec"): p.bake()
        out.append(p.rec)
        if look:
            os.makedirs(look, exist_ok=True)
            n = sum(q.w + q.d for q in p.pieces)
            for v in (0, 2): kit.preview(p, f"{look}/{p.id}_{v}.png", v, 2 if n > 500 else 4, p.more.get("look_ground", "grass_block"))
    print(f"  {os.path.basename(path)} {time.time() - t:.1f} s", flush=True)
    return out


class Rec:
    def __init__(self, r): self.rec, self.id = r, r["id"]


if __name__ == "__main__":
    a = sys.argv[1:]
    look = None
    if "--look" in a:
        i = a.index("--look"); look = a[i + 1]; del a[i:i + 2]
    folder = os.path.join(kit.HERE, a[0])
    names = a[1:] or sorted(f[:-3] for f in os.listdir(folder) if f.endswith(".py") and not f.startswith("_"))
    recs = []
    with ProcessPoolExecutor(max_workers=3) as ex:
        for r in ex.map(one, [(os.path.join(folder, n + ".py"), look) for n in names]): recs += r
    kit.ALL[:] = [Rec(r) for r in recs]
    kit.save_index(a[0])
