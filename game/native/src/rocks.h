// Asteroid belts: bodies made of rocks that float in empty space. Where the rocks are, how large and of what kind comes
// from the seed alone, so client and server agree and nothing has to be stored but what players changed.
#pragma once
#include "mesher.h"

namespace globe {

constexpr int LN = 32; // cells per distant tile side

constexpr int ROCK_CELL = 192; // at most one rock in each square of this size
constexpr int GRIT = 6; // ore lies in lumps, at most one in each cube of this size

inline void place_rocks(Generator &g) {
	g.rocks.clear();
	const int n = g.W / ROCK_CELL;
	g.rock_grid.assign(size_t(n) * n, -1);
	float total = 0;
	for (auto &k : g.rock_kinds) total += k.share;
	if (total <= 0) return;
	for (int cz = 0; cz < n; cz++)
		for (int cx = 0; cx < n; cx++) {
			uint32_t h = hash2(cx, cz, g.seed ^ 0x51ED27u);
			auto roll = [&] { h = mix32(h + 0x9E3779B9u); return h01(h); };
			// fewer rocks towards the edge, so a belt thins out instead of ending
			const float ex = (cx + 0.5f) / n * 2 - 1, ez = (cz + 0.5f) / n * 2 - 1;
			if (roll() > g.rock_fill * (1.15f - 0.75f * (ex * ex + ez * ez))) continue;
			Rock r;
			float pick = roll() * total;
			int kind = 0;
			while (kind + 1 < int(g.rock_kinds.size()) && (pick -= g.rock_kinds[kind].share) > 0) kind++;
			const float big = roll();
			r.r = lerpf(g.rock_min, g.rock_max, big * big);
			r.kind = kind;
			r.rx = r.r * lerpf(0.85f, 1.1f, roll()); r.rz = r.r * lerpf(0.85f, 1.1f, roll()); r.ry = r.r * lerpf(0.62f, 0.85f, roll());
			const float side = std::max(0.0f, ROCK_CELL * 0.5f - r.r * 1.36f - 2), up = std::max(0.0f, 122.0f - r.ry * 1.3f);
			r.x = (cx + 0.5f) * ROCK_CELL + (roll() * 2 - 1) * side;
			r.z = (cz + 0.5f) * ROCK_CELL + (roll() * 2 - 1) * side;
			r.y = 128.0f + (roll() * 2 - 1) * up;
			r.flat = r.r >= 24 ? r.ry * lerpf(0.5f, 0.62f, roll()) : 999.0f; // large ones have level ground on top, where a ship can land
			r.seed = h;
			for (int i = 0; i < 6; i++) { // craters, not on the landing ground
				const float a = roll() * 6.2831853f, e = lerpf(-0.95f, r.flat < 900 ? 0.25f : 0.95f, roll()), c = std::sqrt(1 - e * e), s = lerpf(0.2f, 0.46f, roll() * roll());
				r.pit[i][0] = std::cos(a) * c * 1.06f; r.pit[i][1] = e * 1.06f; r.pit[i][2] = std::sin(a) * c * 1.06f; r.pit[i][3] = s;
			}
			r.hollow = r.r >= 34 && g.rock_kinds[kind].gem && roll() < g.rock_kinds[kind].hollow;
			if (g.rock_kinds[kind].gem) // groups of tall crystals all around, but not where a ship lands
				for (int i = 0, most = int(g.rock_kinds[kind].gems * 14 * lerpf(0.6f, 1.3f, roll())); i < most; i++) {
					const float a = roll() * 6.2831853f, e = lerpf(-0.8f, r.flat < 900 ? 0.32f : 0.95f, roll()), c = std::sqrt(1 - e * e), thick = clampf(r.r * 0.055f, 1.1f, 2.9f);
					const float dir[3] = { std::cos(a) * c, e, std::sin(a) * c };
					for (int j = 0; j < 4; j++) {
						Rock::Gem m;
						const float len = lerpf(1.08f, 1.36f, j ? roll() * 0.7f : 0.6f + 0.4f * roll()), wide = j ? 0.3f : 0.08f;
						const float size[3] = { r.rx, r.ry, r.rz }, mid[3] = { r.x, r.y, r.z };
						for (int q = 0; q < 3; q++) {
							const float lean = (roll() * 2 - 1) * wide;
							m.a[q] = mid[q] + (dir[q] + lean * 0.35f) * 0.78f * size[q];
							m.b[q] = mid[q] + (dir[q] + lean) * len * size[q];
						}
						m.r = thick * (j ? lerpf(0.5f, 0.85f, roll()) : 1.0f);
						r.gems.push_back(m);
					}
				}
			g.rock_grid[size_t(cz) * n + cx] = int16_t(g.rocks.size());
			g.rocks.push_back(r);
		}
}

// How deep a point lies in the rock, in blocks. Below 0 is outside.
inline float rock_depth(const Generator &g, const Rock &r, float x, float y, float z) {
	const float px = (x - r.x) / r.rx, py = (y - r.y) / r.ry, pz = (z - r.z) / r.rz;
	const float l2 = px * px + py * py + pz * pz;
	if (l2 > 1.9f) return -9;
	const float l = std::sqrt(l2);
	if (l < 0.5f) return (0.8f - l) * r.r;
	float R = 1.0f + 0.30f * g.n3(x, y, z, 32, r.seed) + 0.13f * g.n3(x, y, z, 11, r.seed + 1);
	float d = (R - l) * r.ry;
	if (d <= 0) return d;
	for (auto &c : r.pit) {
		const float a = px - c[0], b = py - c[1], e = pz - c[2], q = a * a + b * b + e * e;
		if (q < c[3] * c[3] * 2.3f) d = std::min(d, (std::sqrt(q) - c[3]) * r.ry);
	}
	const float top = r.y + r.flat + g.n3(x, 0, z, 24, r.seed + 2) * 2.2f;
	return std::min(d, top - y);
}

// Is this point in one of the tall crystals? They are thinner towards the tip.
inline bool rock_gem(const Rock &r, float x, float y, float z, float more = 0) {
	for (auto &m : r.gems) {
		const float d[3] = { m.b[0] - m.a[0], m.b[1] - m.a[1], m.b[2] - m.a[2] }, p[3] = { x - m.a[0], y - m.a[1], z - m.a[2] };
		const float t = (p[0] * d[0] + p[1] * d[1] + p[2] * d[2]) / (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]);
		if (t < 0 || t > 1) continue;
		const float a = p[0] - d[0] * t, b = p[1] - d[1] * t, c = p[2] - d[2] * t, w = m.r * std::min(1.0f, (1.06f - t) * 2.2f) + more;
		if (a * a + b * b + c * c < w * w) return true;
	}
	return false;
}

inline const Rock *rock_near(const Generator &g, int x, int z) {
	const int n = g.W / ROCK_CELL, cx = x / ROCK_CELL, cz = z / ROCK_CELL;
	if (x < 0 || z < 0 || cx >= n || cz >= n) return nullptr;
	const int i = g.rock_grid[size_t(cz) * n + cx];
	return i < 0 ? nullptr : &g.rocks[size_t(i)];
}

// The kind of stone at a depth, without ore: a crust, and two sorts of rock in broad veins.
inline uint16_t rock_stone(const Generator &g, const Rock &r, const RockKind &k, int x, int y, int z, float depth) {
	if (depth < 1.6f + g.n3(x, y, z, 8, r.seed + 3)) return k.crust;
	return g.n3(x, y * 2.0, z, 20, r.seed + 4) > 0.16f ? k.vein : k.rock;
}

inline void rock_column(const Generator &g, int cx, int cz, uint16_t *out) {
	const int bx = cx * CS, bz = cz * CS;
	const Rock *seen[4] = { nullptr, nullptr, nullptr, nullptr };
	for (int k = 0; k < 4; k++) {
		const Rock *r = rock_near(g, bx + (k & 1) * (CS - 1), bz + (k >> 1) * (CS - 1));
		if (!r || r == seen[0] || r == seen[1] || r == seen[2]) continue;
		seen[k] = r;
		const RockKind &kd = g.rock_kinds[size_t(r->kind)];
		const int x0 = std::max(0, int(r->x - r->rx * 1.4f) - bx), x1 = std::min(CS - 1, int(r->x + r->rx * 1.4f) + 1 - bx);
		const int z0 = std::max(0, int(r->z - r->rz * 1.4f) - bz), z1 = std::min(CS - 1, int(r->z + r->rz * 1.4f) + 1 - bz);
		const int y0 = std::max(1, int(r->y - r->ry * 1.4f)), y1 = std::min(WH - 8, int(r->y + r->ry * 1.4f) + 1);
		for (int lz = z0; lz <= z1; lz++)
			for (int lx = x0; lx <= x1; lx++) {
				const int x = bx + lx, z = bz + lz;
				int high = -1;
				for (int y = y0; y <= y1; y++) {
					const float d = rock_depth(g, *r, x + 0.5f, y + 0.5f, z + 0.5f);
					if (d < 5 && !r->gems.empty() && rock_gem(*r, x + 0.5f, y + 0.5f, z + 0.5f)) {
						out[sidx(lx, y, lz)] = kd.gem;
						continue;
					}
					if (d <= 0) continue;
					uint16_t id = 0;
					if (r->hollow) { // a room full of crystals in the middle
						const float px = (x - r->x) / r->rx, py = (y - r->y) / r->ry, pz = (z - r->z) / r->rz;
						const float l = std::sqrt(px * px + py * py + pz * pz) + 0.05f * g.n3(x, y, z, 6, r->seed + 7);
						if (l < 0.30f) { if (l > 0.25f && hash3(x, y, z, r->seed + 8) % 5 == 0) out[sidx(lx, y, lz)] = kd.gem; continue; }
						if (l < 0.345f) { out[sidx(lx, y, lz)] = kd.gem; continue; }
					}
					// tunnels
					if (r->r > 32 && d > 1 && std::fabs(g.n3(x, y * 1.3, z, 24, r->seed + 5)) < 0.075f && std::fabs(g.n3(x, y * 1.3, z, 24, r->seed + 6)) < 0.075f) continue;
					id = rock_stone(g, *r, kd, x, y, z, d);
					for (size_t o = 0; o < kd.ores.size(); o++) {
						const RockOre &q = kd.ores[o];
						if (d < q.deep) continue;
						const uint32_t s = r->seed + 0x1000u * uint32_t(o + 1);
						const int gx = x / GRIT, gy = (y + int(o) * 2) / GRIT, gz = z / GRIT;
						const uint32_t h = hash3(gx, gy, gz, s);
						if (h01(h) > q.share) continue;
						const float a = x % GRIT - 1.5f - float((h >> 8) & 1023) / 1023.0f * 2, b = (y + int(o) * 2) % GRIT - 1.5f - float((h >> 18) & 255) / 255.0f * 2, c = z % GRIT - 1.5f - float((h >> 4) & 255) / 255.0f * 2;
						if (a * a + b * b + c * c < q.size * q.size) { id = q.block; break; }
					}
					out[sidx(lx, y, lz)] = id;
					high = y;
				}
				// crystals that grow on the upper side, in groups
				if (high < 0 || !kd.gem || kd.gems <= 0) continue;
				const int qx = x / 20, qz = z / 20;
				const uint32_t h = hash2(qx, qz, r->seed + 9);
				if (h01(h) > kd.gems) continue;
				const float a = x - qx * 20 - 5 - float((h >> 8) & 255) / 255.0f * 9, c = z - qz * 20 - 5 - float((h >> 16) & 255) / 255.0f * 9, l = std::sqrt(a * a + c * c);
				const int tall = int(4.6f - l * 1.5f + h01(hash2(x, z, h)) * 2.4f);
				for (int y = high + 1; y <= std::min(WH - 2, high + tall); y++) out[sidx(lx, y, lz)] = kd.gem;
			}
	}
}

// Rocks from afar: the same shapes in larger cells.
inline void mesh_rocks(const Generator &g, int tx, int tz, int step, Geo &out, float &ymin, float &ymax) {
	const int size = LN * step, x0 = tx * size, z0 = tz * size, s = step <= 4 ? 4 : (step <= 16 ? 8 : 16);
	ymin = 1e9f; ymax = -1e9f;
	static const int DIR[6][3] = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } };
	for (const Rock &r : g.rocks) {
		const float wide = std::max(r.rx, r.rz) * 1.4f;
		if (r.x + wide < x0 || r.x - wide > x0 + size || r.z + wide < z0 || r.z - wide > z0 + size) continue;
		const RockKind &kd = g.rock_kinds[size_t(r.kind)];
		auto cell = [&](float v) { return int(std::floor(v / s)); };
		const int ax = cell(r.x - wide) - 1, az = cell(r.z - wide) - 1, ay = std::max(0, cell(r.y - r.ry * 1.4f) - 1);
		const int nx = cell(r.x + wide) + 2 - ax, nz = cell(r.z + wide) + 2 - az, ny = std::min(WH / s, cell(r.y + r.ry * 1.4f) + 2) - ay;
		std::vector<float> d(size_t(nx) * nz * ny);
		auto at = [&](int x, int y, int z) -> float & { return d[size_t(y * nz + z) * nx + x]; };
		for (int y = 0; y < ny; y++) for (int z = 0; z < nz; z++) for (int x = 0; x < nx; x++) {
			const float px = (ax + x + 0.5f) * s, py = (ay + y + 0.5f) * s, pz = (az + z + 0.5f) * s;
			float &v = at(x, y, z);
			v = rock_depth(g, r, px, py, pz);
			if (v < 5 && !r.gems.empty() && s < 16 && rock_gem(r, px, py, pz, s * 0.28f)) v = 1000; // a crystal
		}
		for (int y = 0; y < ny; y++)
			for (int z = 1; z < nz - 1; z++)
				for (int x = 1; x < nx - 1; x++) {
					if (at(x, y, z) <= 0) continue;
					const int wx = (ax + x) * s, wy = (ay + y) * s, wz = (az + z) * s;
					if (wx < x0 || wz < z0 || wx >= x0 + size || wz >= z0 + size) continue; // the next tile has it
					uint8_t rgb[3];
					const bool gem = at(x, y, z) > 900;
					bool any = false;
					for (int f = 0; f < 6; f++) {
						const int j = y + DIR[f][1];
						if (j >= 0 && j < ny && at(x + DIR[f][0], j, z + DIR[f][2]) > 0) continue;
						if (!any) {
							any = true;
							const uint32_t h = hash3(wx, wy, wz, r.seed);
							Generator::tint(rgb, REG[gem ? kd.gem : g.n3(wx, wy, wz, 28, r.seed + 4) > 0.3f ? kd.rock : kd.crust], 0.9f + 0.14f * h01(h));
						}
						uint8_t A[4][4];
						for (int k = 0; k < 4; k++) { memcpy(A[k], rgb, 3); A[k][3] = uint8_t(f * 30 + (gem ? 11 : 0)); } // crystals shine
						const float X0 = float(wx - x0), Y0 = float(wy), Z0 = float(wz - z0), X1 = X0 + s, Y1 = Y0 + s, Z1 = Z0 + s;
						const float P[6][4][3] = {
							{ { X1, Y0, Z0 }, { X1, Y1, Z0 }, { X1, Y1, Z1 }, { X1, Y0, Z1 } }, { { X0, Y0, Z1 }, { X0, Y1, Z1 }, { X0, Y1, Z0 }, { X0, Y0, Z0 } },
							{ { X0, Y1, Z0 }, { X0, Y1, Z1 }, { X1, Y1, Z1 }, { X1, Y1, Z0 } }, { { X0, Y0, Z0 }, { X1, Y0, Z0 }, { X1, Y0, Z1 }, { X0, Y0, Z1 } },
							{ { X0, Y0, Z1 }, { X1, Y0, Z1 }, { X1, Y1, Z1 }, { X0, Y1, Z1 } }, { { X1, Y0, Z0 }, { X0, Y0, Z0 }, { X0, Y1, Z0 }, { X1, Y1, Z0 } } };
						float Q[4][3];
						memcpy(Q, P[f], sizeof(Q));
						out.quad(Q, A, false);
						ymin = std::min(ymin, Y0); ymax = std::max(ymax, Y1);
					}
				}
	}
	if (ymin > ymax) { ymin = 0; ymax = 0; }
}
} // namespace globe
