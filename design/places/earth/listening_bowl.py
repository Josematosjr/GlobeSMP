"""The Listening Bowl: a radio dish laid into a sinkhole, wide enough to lose a village in. The platform still hangs over it on three towers,
one cable has let go and gone through the mirror, and under the mirror, where nobody was meant to walk, it has become a garden."""
from land import *

p = Place("earth_listening_bowl", "The Listening Bowl", "earth", lat=18.277, lon=-66.699, shift=(30, 10), r=108, kind="industrial", loot="science", lights=14,
          text="We sent one message, three minutes long. The reply is still arriving.")
W, D, H, S = 176, 176, 112, 36
a = p.piece("bowl", W, H, D, sit="fixed", y=100 - S, base="stone"); a.either = True
V, r = p.num, rng("bowl"); C = 88; R = 52; WS, CO, GS = "white_steel", "old_concrete", "girder_steel"
g = Land(p, a, S, "bowl", lambda X, Z: 5 * noise2(W, D, 34, "lb"), edge=8, rough=22, soft=18, corner=46); X, Z = g.X, g.Z
q = np.hypot(X - C, Z - C); mir = 3 - 23 * (1 - (q / R) ** 2)          # the mirror, counted from the ground
g.F = np.where(q < R + 7, np.minimum(np.where(q < R + 1, np.minimum(mir - 7, 0), 1), 1), g.F); g.F = np.where((q >= R + 1) & (q < R + 7), 1, g.F); g.taken |= q < R + 7
ang = np.arctan2(Z - C, X - C); ring = (q >= R + 1.5) & (q < R + 5.5)
g.trail([(C + 4, 172), (C + 6, 158), (C + 2, 147)], 2, "path_stones"); by = g.plot(C + 10, 146, 30, 16, 1, y=S + 1); ly = g.plot(C - 36, 148, 18, 12, 1, y=S + 1)
g.done(grass="jungle_grass", clear=74); g.top(ring, "path_stones"); H0 = g.H.copy()
# the mirror: panels in two whites, mossy low down, with the holes the cable made
n5 = noise2(W, D, 5, "mh"); torn = (np.abs((X - C) * 0.8 - (Z - C) * 0.6 + 9) < 3.2 + 3 * n5) & ((X - C) * 0.6 + (Z - C) * 0.8 > 2) | (np.hypot(X - C + 20, Z - C + 14) < 5 + 4 * n5) | (n5 > 0.93)
for u, v in zip(*np.nonzero(q <= R + 0.6)):
    y = S + int(round(mir[u, v]))
    if torn[u, v]: continue
    a.v[u, y, v] = V("old_steel" if q[u, v] > R - 0.6 else "polished_marble" if (u // 5 + v // 5) % 2 else "plaster_white" if (u * 7 + v * 3) % 23 else "moss_block")
    if (u - C) % 13 == 0 and (v - C) % 13 == 0 and q[u, v] < R - 3: a.box(u, H0[u, v], v, u, y - 1, v, GS)
low = q < R - 1
for u, v in zip(*np.nonzero(low & (r.random((W, D)) < 0.42))):          # the garden below
    y = H0[u, v]
    if a.v[u, y + 1, v] == 1 and a.v[u, y, v] == V("jungle_grass"): a.v[u, y + 1, v] = V(("fern", "big_fern", "glow_shroom", "fern", "orchid", "coil_fern")[int(r.integers(6))])
for u, v in ((C - 20, C - 14), (C + 8, C + 24), (C + 18, C + 36)): a.tree(u, H0[u, v] + 1, v, 1.2, "mangrove_log", "mangrove_leaves", u)       # trees that found the holes
# the way under: steps from the rim path through a door in the edge
for t0 in (np.pi / 2 + 0.55, -np.pi / 2 - 0.3):
    for k in np.arange(0, 32, 0.5): e = R + 3 - k; y = S + 1 - max(0, k - 1) * 0.86; [a.box(i, round(y), j, i, round(y), j, CO) or a.box(i, round(y) + 1, j, i, round(y) + 4, j, "air") for s in (-1, 0, 1) for i, j in ((round(C + e * np.cos(t0) - s * np.sin(t0)), round(C + e * np.sin(t0) + s * np.cos(t0))),) if y > H0[i, j] - 1]
# three towers, the triangle they carry, and the ball under it
PY = S + 40; T = [np.pi / 2 + 0.95, np.pi / 2 + 0.95 + 2 * np.pi / 3, np.pi / 2 + 0.95 - 2 * np.pi / 3]; tw = [(round(C + 68 * np.cos(t)), round(C + 68 * np.sin(t))) for t in T]; hang = [(C + 13 * np.cos(t), PY, C + 13 * np.sin(t)) for t in T]
for k, (x, z) in enumerate(tw):
    y = g.y(min(W - 1, x), min(D - 1, z)); top = S + 66
    a.box(x - 4, y - 5, z - 4, x + 4, y + 2, z + 4, CO)
    for yy in range(y + 3, top + 1): e = 3 if yy < S + 30 else 2; a.walls(x - e, yy, z - e, x + e, yy, z + e, CO, 2 if e == 3 else 1)
    a.box(x - 1, y + 3, z - 1, x + 1, top, z + 1, "air") if k == 0 else None; a.box(x - 3, top + 1, z - 3, x + 3, top + 1, z + 3, "old_steel"); a.box(x, top + 2, z, x, top + 4, z, "red_wool")
    for s in (-1.6, 1.6): (a.line((x + s * np.sin(T[k]), top, z - s * np.cos(T[k])), (hang[k][0] + s * np.sin(T[k]), PY + 2, hang[k][2] - s * np.cos(T[k])), "polished_slate", 0.3) if not (k == 1 and s < 0) else None)
a.line((tw[1][0], S + 66, tw[1][1]), (tw[1][0] * 0.75 + C * 0.25, S + 6, tw[1][1] * 0.75 + C * 0.25), "polished_slate", 0.3); a.line((C - 8, S - 20, C + 8), (C + 20, S - 4, C + 38), "polished_slate", 0.5)       # the cable that let go
for i in range(3):
    A, B = hang[i], hang[(i + 1) % 3]
    for y in (PY, PY + 4): a.line((A[0], y, A[2]), (B[0], y, B[2]), GS, 0.5)
    for f in np.arange(0, 1, 0.2): a.line((A[0] + (B[0] - A[0]) * f, PY, A[2] + (B[2] - A[2]) * f), (A[0] + (B[0] - A[0]) * (f + 0.1), PY + 4, A[2] + (B[2] - A[2]) * (f + 0.1)), GS, 0.3)
a.cyl(C, PY, C, 7.6, PY, "metal_grate"); a.cyl(C, PY + 1, C, 7.6, PY + 1, "hazard_stripe", inner=6.8); a.cyl(C, PY - 1, C, 9, PY - 1, "old_steel", inner=8)
a.dome(C, PY - 9, C, 7.5, WS, up=False); a.dome(C, PY - 9, C, 6.4, "air", up=False); a.box(C - 5, PY - 12, C - 5, C + 5, PY - 12, C + 5, "metal_grate"); s_, X3, Y3, Z3 = a.near(C, PY - 9, C, 8); out = (X3 - C) ** 2 + (Y3 - PY + 9) ** 2 + (Z3 - C) ** 2 > 56; a.v[s_][out & (Y3 == PY - 12)] = 1
a.spiral(C + 2, C, PY - 12, PY, "metal_grate", 1, GS); a.box(C - 3, PY - 11, C - 3, C - 3, PY - 10, C - 3, "exchange_terminal"); a.box(C - 4, PY - 11, C + 1, C - 4, PY - 11, C + 2, "lumite_lamp"); a.box(C, PY - 22, C, C, PY - 16, C, "copper_block")
# the catwalk from the rim up to the platform, 0.5 up for each step
t0 = np.pi / 2; n = R + 3
for pas in (0, 1):
    for k in np.arange(0, n - 6, 0.34):
        e = n - k; y = S + 1 + round((PY - S - 1) * k / (n - 7)); u, v = C, round(C + e)
        if pas == 0: a.box(u - 1, y, v, u + 1, y, v, "metal_grate"); a.box(u - 2, y + 1, v, u - 2, y + 1, v, GS); a.box(u + 2, y + 1, v, u + 2, y + 1, v, GS)
        else: a.box(u - 1, y + 1, v, u + 1, y + 4, v, "air")
[a.line((C + s * 2, S + 12, C + n + 2), (C + s * 2, PY + 5, C + 7), "polished_slate", 0.3) or a.box(C + s * 3, S + 1, C + n + 1, C + s * 3, S + 13, C + n + 2, CO) for s in (-1, 1)]
# the control room, with the picture they sent on its wall, and the visitors' hut
x, z, y = C + 10, 146, by; a.room(x, y, z, x + 29, y + 7, z + 15, "plaster_white", "polished_slate", CO); a.box(x, y + 2, z, x + 29, y + 5, z, "glass"); [a.box(u, y + 1, z, u, y + 6, z, CO) for u in range(x, x + 30, 5)]; a.box(x, y + 1, z + 6, x, y + 3, z + 8, "air")
pic = ("1010101010101", "0110011001100", "0001110001000", "0011111000000", "0000100011111", "0001010000100", "0010001000100", "1111111111111", "0100000000010", "0011000001100", "0000111110000")
[a.box(x + 9 + j, y + 6 - i // 2, z + 15, x + 9 + j, y + 6 - i // 2, z + 15, ("container_blue", "yellow_wool", "red_wool", "green_wool", "purple_wool")[(i // 2) % 5]) for i, l in enumerate(pic) for j, c in enumerate(l) if c == "1" and i % 2 == 0]
[(a.box(u, y + 1, z + 3, u + 2, y + 1, z + 3, "polished_marble"), a.box(u + 1, y + 2, z + 3, u + 1, y + 2, z + 3, "exchange_terminal"), a.box(u + 1, y + 1, z + 5, u + 1, y + 1, z + 5, "blue_wool")) for u in (x + 4, x + 10, x + 16, x + 22)]; a.box(x + 23, y + 1, z + 9, x + 23, y + 6, z + 14, "plaster_white"); a.box(x + 23, y + 1, z + 11, x + 23, y + 3, z + 12, "air"); a.box(x + 23, y + 1, z + 9, x + 28, y + 6, z + 9, "plaster_white"); a.box(x + 26, y + 1, z + 10, x + 28, y + 3, z + 10, "bookshelf"); [a.box(u, y + 7, z + 6, u, y + 7, z + 6, "lamp") for u in range(x + 4, x + 28, 6)]
a.box(x + 20, y + 8, z + 8, x + 20, y + 11, z + 8, GS); reflector(a, (x + 20, y + 14, z + 8), (0.4, 1, -0.5), 5)
x, z, y = C - 36, 148, ly; a.room(x, y, z, x + 17, y + 5, z + 11, "clay", "spruce_planks"); a.box(x + 1, y + 5, z + 1, x + 16, y + 5, z + 10, "air"); a.hip(x, y + 6, z, x + 17, z + 11, "roof_tile_red", 1, 1); a.box(x + 17, y + 1, z + 5, x + 17, y + 3, z + 6, "air"); [a.box(u, y + 2, z, u + 1, y + 3, z, "cottage_window_lit") for u in (x + 3, x + 8, x + 13)]; a.box(x + 5, y + 1, z + 5, x + 11, y + 1, z + 6, "polished_marble"); a.cyl(x + 8, y + 2, z + 5, 1.6, y + 2, WS); a.box(x + 8, y + 4, z + 5, x + 8, y + 5, z + 5, "lamp"); a.box(x + 1, y + 1, z + 9, x + 1, y + 2, z + 10, "crate")
[(a.box(x + 18 + j, y, z + 5, x + 18 + j, y, z + 6, "path_stones"), a.box(x + 18 + j, y + 1, z + 5, x + 18 + j, y + 3, z + 6, "air")) for j in range(17)]
def wild(x, y, z, k):
    if k % 5 == 0: a.tree(x, y, z, 1.2, "mangrove_log", "mangrove_leaves", k)
    elif k % 5 < 3: a.palm(x, y, z, 7 + k % 6, k)
    else: a.box(x, y, z, x, y, z, "big_fern")
g.scatter(90, wild, gap=2); 
for u, v in zip(*np.nonzero(g.town & ~g.taken & ~g.road & (r.random((W, D)) < 0.2))): y = H0[u, v]; a.v[u, y + 1, v] = V(("fern", "tall_grass", "orchid", "big_fern")[(u + v * 3) % 4]) if a.v[u, y + 1, v] == 1 else a.v[u, y + 1, v]
for t in np.arange(0.3, 6.3, 0.7): u, v = round(C + (R + 6.4) * np.cos(t)), round(C + (R + 6.4) * np.sin(t)); a.lamp(u, g.y(u, v) + 1, v, 3, GS, "azure_lamp") if a.v[u, g.y(u, v) + 1, v] < 2 else None

p.chest(a, C - 2, PY - 11, C + 3, "science", "vault"); p.chest(a, C + 2, H0[C + 2, C + 3] + 1, C + 3, "wild", "chest"); p.chest(a, C + 10 + 28, by + 1, 146 + 13, "science", "chest"); p.chest(a, C - 36 + 2, ly + 1, 148 + 2, "settlement", "crate")
p.pad(78, 26, y=100, at=(4, 4))
