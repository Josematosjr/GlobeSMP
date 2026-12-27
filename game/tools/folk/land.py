"""The finished land of a town as places to stand and ways between them, for plan.py."""
import heapq, json, math, os, subprocess, tempfile
import numpy as np
from numba import njit

HERE = os.path.dirname(os.path.abspath(__file__))
GODOT = os.environ.get("GODOT", "/home/claude/godot48")
H = 256
DX = np.array([1, -1, 0, 0, 1, 1, -1, -1]); DZ = np.array([0, 0, 1, -1, 1, -1, 1, -1])
FREE, FULL, LOW, PART, WATER, DOOR = 0, 1, 2, 3, 4, 5


def dump(ids, folder):
    """Lets the game write the land of these towns into a folder."""
    tool = os.path.join(folder, "unpack")
    subprocess.run(["g++", "-O2", "-std=c++17", "-o", tool, os.path.join(HERE, "unpack.cpp")], check=True)
    r = subprocess.run([GODOT, "--headless", "--path", os.path.join(HERE, "../../project"), "-s", "../tools/folk/dump.gd", "--", folder, *ids], capture_output=True, text=True)
    for l in (r.stdout + r.stderr).splitlines():
        if "ERROR" in l: print(l)
    subprocess.run([tool] + [os.path.join(folder, i + ".land") for i in ids], check=True)


def bodies(folder):
    """What somebody who walks meets in each kind of block, and how high its top is."""
    L = json.load(open(os.path.join(folder, "blocks.json")))
    kind, top, names, leaf = np.zeros(len(L), np.uint8), np.zeros(len(L), np.float32), [], np.zeros(len(L), bool)
    for i, b in enumerate(L):
        names.append(b["id"])
        leaf[i] = "leaves" in b["id"] or "awning" in b["id"]
        if b["shape"] == "liquid": kind[i] = WATER
        elif b["use"] == "door" : kind[i] = DOOR
        elif not b["solid"]: kind[i] = FREE
        elif b["shape"] == "model":
            q = [c for c in b["boxes"] if len(c) < 9 or c[8]]
            if not q: kind[i] = FREE; continue
            t, low = max(c[4] for c in q) / 16, min(c[1] for c in q) / 16
            if b["step"] and low == 0 and t > 0.5: kind[i], top[i] = LOW, 0.5           # stairs
            elif t <= 0.57 and low == 0: kind[i], top[i] = LOW, t
            else: kind[i] = PART
        else: kind[i], top[i] = FULL, 1
    return kind, top, names, leaf


@njit(cache=True)
def _nodes(K, T, W, D):
    """All places to stand: a number for each cell, or -1."""
    idx = np.full((D, W, H), -1, np.int32)
    out = []
    for z in range(D):
        for x in range(W):
            for y in range(2, H - 4):
                k = K[z, x, y]
                if K[z, x, y + 1] not in (0, 5): continue
                if k == 0 or k == 5:
                    if K[z, x, y - 1] != 1: continue
                    f = 0.0
                elif k == 2:
                    if T[z, x, y] > 0.2 and K[z, x, y + 2] not in (0, 5): continue
                    f = T[z, x, y]
                else: continue
                idx[z, x, y] = len(out)
                out.append((x, y, z, f))
    return idx, out


@njit(cache=True)
def _links(idx, N, K, W, D):
    L = np.full((len(N), 8), -1, np.int32)
    dx = (1, -1, 0, 0, 1, 1, -1, -1); dz = (0, 0, 1, -1, 1, -1, 1, -1)
    for i in range(len(N)):
        x, y, z = int(N[i, 0]), int(N[i, 1]), int(N[i, 2])
        h = N[i, 1] + N[i, 3]
        for k in range(8):
            a, c = x + dx[k], z + dz[k]
            if a < 0 or c < 0 or a >= W or c >= D: continue
            for t in (y, y + 1, y - 1):
                j = idx[c, a, t]
                if j < 0: continue
                g = N[j, 1] + N[j, 3]
                if abs(g - h) > 1.05: continue
                if g > h + 0.3 and K[z, x, y + 2] not in (0, 5): continue
                if h > g + 0.3 and K[c, a, t + 2] not in (0, 5): continue
                L[i, k] = j
                break
        for k in range(4, 8): # no short cuts over corners
            if L[i, k] < 0: continue
            if L[i, 0 if dx[k] > 0 else 1] < 0 or L[i, 2 if dz[k] > 0 else 3] < 0: L[i, k] = -1
    return L


@njit(cache=True)
def _parts(L, off):
    """Which nodes hang together. off: left out."""
    P = np.full(len(L), -1, np.int32)
    n = 0
    for s in range(len(L)):
        if P[s] >= 0 or off[s]: continue
        todo = [np.int64(s)]
        P[s] = n
        while todo:
            i = todo.pop()
            for k in range(4):
                j = L[i, k]
                if j >= 0 and P[j] < 0 and not off[j]:
                    P[j] = n
                    todo.append(np.int64(j))
        n += 1
    return P


@njit(cache=True)
def _clear(L, off):
    """Steps to the nearest obstacle, 0 right beside one."""
    C = np.full(len(L), 99, np.int32)
    todo = []
    for i in range(len(L)):
        if off[i]: C[i] = 0; continue
        for k in range(8):
            if L[i, k] < 0 or off[L[i, k]]: C[i] = 0
        if C[i] == 0: todo.append(i)
    p = 0
    while p < len(todo):
        i = todo[p]; p += 1
        for k in range(8):
            j = L[i, k]
            if j >= 0 and C[j] > C[i] + 1:
                C[j] = C[i] + 1
                todo.append(np.int64(j))
    return C


@njit(cache=True)
def _search(N, L, C, off, s, t):
    n = len(N)
    G = np.full(n, 1e9, np.float32)
    F = np.full(n, -1, np.int32)
    done = np.zeros(n, np.uint8)
    heap = [(0.0, np.int64(s))]
    G[s] = 0
    tx, tz = N[t, 0], N[t, 2]
    while heap:
        f, i = heapq.heappop(heap)
        if i == t: break
        if done[i]: continue
        done[i] = 1
        for k in range(8):
            j = L[i, k]
            if j < 0 or (off[j] and j != t): continue
            q = G[i] + (1.4142 if k > 3 else 1.0) * (1.0 + 0.55 * max(0, 2 - C[j])) + 0.7 * abs(N[j, 1] + N[j, 3] - N[i, 1] - N[i, 3])
            if q < G[j] - 1e-4:
                G[j] = q; F[j] = i
                heapq.heappush(heap, (q + math.hypot(N[j, 0] - tx, N[j, 2] - tz), np.int64(j)))
    out = [np.int64(t)]
    if F[t] < 0 and s != t: return out[:0]
    while out[-1] != s: out.append(np.int64(F[out[-1]]))
    return out


class Land:
    def __init__(self, folder, id):
        self.info = json.load(open(os.path.join(folder, id + ".json")))
        head = np.fromfile(os.path.join(folder, id + ".vox"), np.int32, 4)
        self.W, self.D, self.ox, self.oz = map(int, head)
        self.V = np.fromfile(os.path.join(folder, id + ".vox"), np.uint16, offset=16).reshape(self.D, self.W, H)
        self.kind, self.top, self.names, leaf = bodies(folder)
        self.K = self.kind[self.V]
        T = self.top[self.V]
        self.idx, out = _nodes(self.K, T, self.W, self.D)
        self.N = np.array(out, np.float32)
        self.L = _links(self.idx, self.N, self.K, self.W, self.D)
        self.off = np.zeros(len(self.N), bool)
        # something of stone or wood above: indoors
        hard = (self.K == FULL) & ~leaf[self.V]
        up = np.cumsum(hard[:, :, ::-1], axis=2)[:, :, ::-1]
        n = self.N.astype(int)
        self.roofed = up[n[:, 2], n[:, 0], n[:, 1] + 2] - up[n[:, 2], n[:, 0], np.minimum(n[:, 1] + 26, H - 1)] > 0
        x, z = n[:, 0] + self.ox - self.info["x"], n[:, 2] + self.oz - self.info["z"]
        self.far = np.hypot(x, z)
        q = self.info["piece"]
        self.inside = (x >= q["dx"]) & (x < q["dx"] + q["w"]) & (z >= q["dz"]) & (z < q["dz"] + q["d"])
        self.refresh()

    def refresh(self):
        """After blocks were added: what hangs together now, and how much room there is."""
        P = _parts(self.L, self.off)
        good = (P >= 0) & ~self.roofed & self.inside
        self.main = np.bincount(P[good]).argmax()
        self.reach = P == self.main
        self.C = _clear(self.L, self.off)

    def node(self, x, z, y, far=3.0, room=0):
        """The nearest reachable place to stand."""
        best, bd = -1, 9e9
        r = int(far) + 1
        for dz in range(-r, r + 1):
            for dx in range(-r, r + 1):
                a, c = int(x) + dx, int(z) + dz
                if not (0 <= a < self.W and 0 <= c < self.D): continue
                e = math.hypot(a + 0.5 - x, c + 0.5 - z)
                if e > far or e >= bd: continue
                for t in range(max(2, int(y) - 1), int(y) + 2):
                    j = self.idx[c, a, t]
                    if j >= 0 and self.reach[j] and self.C[j] >= room: best, bd = j, e; break
        return best

    def height(self, x, z, y):
        """Height of the ground at a point near y, or None."""
        a, c = int(x), int(z)
        if not (0 <= a < self.W and 0 <= c < self.D): return None
        best = None
        for t in range(max(2, int(y) - 1), min(H - 4, int(y) + 3)):
            j = self.idx[c, a, t]
            if j >= 0 and not self.off[j]:
                h = float(self.N[j, 1] + self.N[j, 3])
                if abs(h - y) <= 1.1 and (best is None or abs(h - y) < abs(best - y)): best = h
        return best

    def fits(self, x, z, y, r=0.3):
        """Can a body stand here without touching a wall?"""
        h = [self.height(x + a, z + b, y) for a in (-r, r) for b in (-r, r)]
        return None not in h and max(h) - min(h) < 0.75 # on steep stairs people keep to the middle of each step

    def way(self, s, t, lane=0.0, start=None, end=None, smoothly=True):
        """Points [x, y, z] from node s to node t, kept to the right by lane blocks where there is room. None: no way."""
        if s < 0 or t < 0: return None
        c = _search(self.N, self.L, self.C, self.off, s, t)
        if not c: return None
        P = np.array([[self.N[i, 0] + 0.5, self.N[i, 1] + self.N[i, 3], self.N[i, 2] + 0.5] for i in c[::-1]])
        if start: P[0] = start
        if end: P = np.vstack([P[:-1], end]) if len(P) > 1 else np.array([P[0], end])
        d = np.r_[0, np.cumsum(np.hypot(np.diff(P[:, 0]), np.diff(P[:, 2])))]
        if d[-1] < 0.05: return [tuple(P[0]), tuple(P[-1])]
        u = np.linspace(0, d[-1], max(2, int(d[-1] / 0.5) + 1))
        Q = np.c_[np.interp(u, d, P[:, 0]), np.interp(u, d, P[:, 1]), np.interp(u, d, P[:, 2])]

        def smooth(Q, n):
            for _ in range(n):
                A = (Q[:-2] + Q[1:-1] * 2 + Q[2:]) / 4
                for i in range(1, len(Q) - 1):
                    if self.fits(A[i - 1, 0], A[i - 1, 2], Q[i, 1]): Q[i, 0], Q[i, 2] = A[i - 1, 0], A[i - 1, 2]
            return Q
        if smoothly: Q = smooth(Q, 6)
        if lane and smoothly and len(Q) > 8:
            T = np.gradient(Q[:, [0, 2]], axis=0)
            T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
            A = Q.copy()
            for i in range(1, len(Q) - 1):
                w = lane * min(1.0, i / 6, (len(Q) - 1 - i) / 6)
                while abs(w) > 0.1 and not self.fits(Q[i, 0] - T[i, 1] * w, Q[i, 2] + T[i, 0] * w, Q[i, 1], 0.45): w *= 0.6
                if abs(w) > 0.1: A[i, 0], A[i, 2] = Q[i, 0] - T[i, 1] * w, Q[i, 2] + T[i, 0] * w
            Q = smooth(A, 5)
        G = Q[:, 1].copy() # feet on the ground; a step is climbed just before it and left just after it
        for i in range(1, len(Q) - 1):
            h = [self.height(Q[i, 0] + e, Q[i, 2] + f, Q[i, 1]) for e, f in ((0, 0), (0.24, 0), (-0.24, 0), (0, 0.24), (0, -0.24))]
            h = [k for k in h if k is not None]
            if h: G[i] = max(h)
        for i in range(1, len(Q) - 1): Q[i, 1] = max(G[i - 1:i + 2])
        keep = [0]
        while keep[-1] < len(Q) - 1:
            i = keep[-1]; j = i + 1
            while j + 1 < len(Q) and j - i < 26:
                v = Q[j + 1] - Q[i]; l = math.hypot(v[0], v[2])
                m = Q[i + 1:j + 1] - Q[i]
                if l < 1e-6 or np.abs(m[:, 0] * v[2] - m[:, 2] * v[0]).max() / l > 0.09: break
                if np.abs(m[:, 1] - v[1] * np.arange(1, j - i + 1) / (j + 1 - i)).max() > 0.12: break
                j += 1
            keep.append(j)
        if smoothly and self.inside_wall(Q[keep]): return self.way(s, t, 0.0, start, end, False)
        return [tuple(round(float(k), 2) for k in q) for q in Q[keep]]

    def inside_wall(self, Q):
        for p, q in zip(Q, Q[1:]):
            for u in np.linspace(0, 1, max(2, int(np.hypot(q[0] - p[0], q[2] - p[2]) / 0.2))):
                a = p + (q - p) * u
                if self.K[int(a[2]), int(a[0]), int(a[1] + 0.85)] == FULL: return True
        return False


def long(w): return sum(math.hypot(p[0] - q[0], p[2] - q[2]) for p, q in zip(w, w[1:]))
