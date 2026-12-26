// Development only (scons dev=1): a quick picture of the land without the game, by walking rays through blocks.
#pragma once
#include "worldgen.h"
#include <atomic>
#include <thread>
#include <unordered_map>

namespace globe {
inline std::vector<uint8_t> dev_view(const Generator &g, double px, double py, double pz, float yaw, float pitch, int w, int h, int near_) {
	int c0x = int(std::floor(px / CS)), c0z = int(std::floor(pz / CS)), R = near_ / CS;
	int n = 2 * R + 1;
	std::vector<std::vector<uint16_t>> cols(size_t(n) * n);
	std::atomic<int> next{ 0 };
	auto run = [&](auto f) { std::vector<std::thread> t; next = 0; for (int i = 0; i < 4; i++) t.emplace_back(f); for (auto &x : t) x.join(); };
	run([&]() {
		for (int i; (i = next++) < n * n;) {
			int cx = c0x - R + i % n, cz = c0z - R + i / n;
			if ((cx - c0x) * (cx - c0x) + (cz - c0z) * (cz - c0z) > R * R || cz < 0 || cz >= g.D / CS) continue;
			cols[i].assign(size_t(CS) * CS * WH, 0);
			g.land(cols[i], imod(cx, g.W / CS) * CS, cz * CS);
		}
	});
	constexpr int FS = 8, FN = 640;
	int fx0 = int(std::floor(px / FS)) - FN / 2, fz0 = int(std::floor(pz / FS)) - FN / 2;
	std::vector<float> fh(FN * FN); std::vector<uint8_t> fc(FN * FN * 3), fd(FN * FN * 3);
	run([&]() { for (int z; (z = next++) < FN;) for (int x = 0; x < FN; x++) { int i = z * FN + x; g.far_sample((fx0 + x) * FS + 4, (fz0 + z) * FS + 4, FS, fh[i], &fc[i * 3], &fd[i * 3]); } });
	std::vector<uint8_t> out(size_t(w) * h * 3);
	float cy = std::cos(yaw), sy = std::sin(yaw), cp = std::cos(pitch), sp = std::sin(pitch);
	run([&]() {
		for (int j; (j = next++) < h;)
			for (int i = 0; i < w; i++) {
				float a = (i + 0.5f - w * 0.5f) / (h * 0.5f) * 0.70f, b = -(j + 0.5f - h * 0.5f) / (h * 0.5f) * 0.70f;
				float dy = b * cp + sp, f = cp - b * sp; // forward -z
				float dx = a * cy - f * sy, dz = -a * sy - f * cy;
				float l = 1 / std::sqrt(dx * dx + dy * dy + dz * dz);
				dx *= l; dy *= l; dz *= l;
				float r = 150 + 60 * (1 - dy), gg = 190 + 30 * (1 - dy), bl = 235, t = 0, wet = 0, wr = 1, wg = 1, wb = 1;
				if (g.kind == MOON) r = gg = bl = 14;
				int x = int(std::floor(px)), y = int(std::floor(py)), z = int(std::floor(pz)), face = 1;
				int ix = dx > 0 ? 1 : -1, iy = dy > 0 ? 1 : -1, iz = dz > 0 ? 1 : -1;
				float ax = std::fabs(1 / dx), ay = std::fabs(1 / dy), az = std::fabs(1 / dz);
				float tx = float(dx > 0 ? x + 1 - px : px - x) * ax, ty = float(dy > 0 ? y + 1 - py : py - y) * ay, tz = float(dz > 0 ? z + 1 - pz : pz - z) * az;
				bool hit = false;
				while (true) {
					int cx = (x >> 5) - c0x + R, cz = (z >> 5) - c0z + R;
					if (cx < 0 || cz < 0 || cx >= n || cz >= n || cols[cz * n + cx].empty()) break;
					if (y < 0 || (y >= WH && dy >= 0)) { hit = y < 0; break; }
					uint16_t id = y < WH ? cols[cz * n + cx][sidx(x & 31, y, z & 31)] : 0;
					if (id) {
						const BlockDef &d = REG[id];
						bool see = d.shape == SHAPE_LIQUID;
						if (d.wet && wet == 0) { }
						if (d.shape == SHAPE_CROSS || d.shape == SHAPE_FLAT) { // thin things: only their middle
							uint32_t q = hash3(int(i), int(j), id, 3);
							if ((q & 3) || (d.shape == SHAPE_FLAT && face != 1)) see = true;
						}
						if (see) { if (watery(d) && wet == 0) { wet = t; wr = 0.55f; wg = 0.75f; wb = 0.95f; } }
						else {
							float k = d.light ? 1.15f : (face == 1 ? (iy < 0 ? 1.0f : 0.45f) : (face == 0 ? 0.80f : 0.66f));
							k *= 0.94f + 0.12f * h01(hash3(x, y, z, 1));
							r = d.r * k; gg = d.g * k; bl = d.b * k; hit = true;
							break;
						}
					}
					if (tx < ty && tx < tz) { x += ix; t = tx; tx += ax; face = 0; }
					else if (ty < tz) { y += iy; t = ty; ty += ay; face = 1; }
					else { z += iz; t = tz; tz += az; face = 2; }
				}
				if (!hit)
					for (; t < 2500; t += 4) {
						int qx = int(std::floor((px + dx * t) / FS)) - fx0, qz = int(std::floor((pz + dz * t) / FS)) - fz0;
						float yy = float(py + dy * t);
						if (qx < 0 || qz < 0 || qx >= FN || qz >= FN || yy > 256) { if (dy > 0) break; if (qx < 0 || qz < 0 || qx >= FN || qz >= FN) break; continue; }
						int k = qz * FN + qx;
						if (yy <= fh[k] + 1) { bool top = yy > fh[k] - 5; const uint8_t *c = top ? &fc[k * 3] : &fd[k * 3]; float m = top ? 1.0f : 0.72f; r = c[0] * m; gg = c[1] * m; bl = c[2] * m; hit = true; break; }
					}
				if (wet > 0) { r *= wr; gg *= wg; bl = bl * wb + 20; }
				if (hit) { float k = std::min(1.0f, t / 2600); float fr = g.kind == MOON ? 14 : 200, fg = g.kind == MOON ? 14 : 214, fb = g.kind == MOON ? 14 : 235; r = lerpf(r, fr, k); gg = lerpf(gg, fg, k); bl = lerpf(bl, fb, k); }
				uint8_t *o = &out[(size_t(j) * w + i) * 3];
				o[0] = uint8_t(clampf(r, 0, 255)); o[1] = uint8_t(clampf(gg, 0, 255)); o[2] = uint8_t(clampf(bl, 0, 255));
			}
	});
	return out;
}
} // namespace globe
