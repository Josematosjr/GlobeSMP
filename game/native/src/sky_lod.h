// Floating islands seen from far away: every piece as a slab of its own, and no ground, because the clouds hide it.
#pragma once
#include "mesher.h"
#include "sky.h"

namespace globe {

// The colour of a place for globes, the map and the launcher: islands on a pale sea of clouds.
inline int sky_far(const Generator &g, int x, int z, float &h, uint8_t *rgb, uint8_t *side) {
	const SkyCol c = sky_at(g, x, z, false);
	uint8_t what = 255;
	h = float(CLOUD_HI);
	if (c.isle()) { h = c.top; what = SK_MAIN; }
	else for (int i = 0; i < c.n; i++) if (c.more[i].top > h) { h = c.more[i].top; what = c.more[i].what; }
	const double fx = x + 0.5, fz = z + 0.5;
	if (what == 255) {
		const float k = clampf(0.5f + g.n2(fx, fz, 1024, 1501) * 0.6f + g.n2(fx, fz, 256, 1502) * 0.35f, 0, 1);
		static const float A[3] = { 196, 190, 226 }, B[3] = { 246, 232, 244 };
		for (int i = 0; i < 3; i++) { rgb[i] = uint8_t(lerpf(A[i], B[i], k)); if (side) side[i] = rgb[i]; }
		return 0;
	}
	const uint8_t biome = what == SK_MAIN ? c.biome : c.more[0].biome;
	const BiomeDef &bd = g.biomes[biome];
	const float shade = 0.96f + 0.08f * h01(hash2(x, z, 99));
	if (side) Generator::tint(side, REG[bd.rock], 0.92f);
	if (what == SK_MAIN && c.wet > c.top) { Generator::tint(rgb, REG[g.water], shade); return 0; }
	if (what == SK_MAIN && (c.paint || c.top >= c.tower)) { Generator::tint(rgb, REG[c.paint ? c.paint : bd.tower], shade); return 0; }
	if (what == SK_ROCK) { Generator::tint(rgb, REG[bd.rock], shade); return 0; }
	int bot, top;
	uint16_t leaves = 0;
	if (what == SK_MAIN && sky_crown(g, x, z, bot, top, leaves)) { Generator::tint(rgb, REG[leaves], shade); return 0; }
	Generator::tint(rgb, REG[what == SK_ROOT ? (g.sky_moss ? g.sky_moss : g.sky_root) : bd.top], shade);
	return 0;
}

inline void mesh_sky_lod(const Generator &g, int bx, int bz, int step, int cells, Geo &out, float &ymin, float &ymax) {
	const int M = cells + 2;
	struct Cell { int16_t lo = 0, hi = -1; uint8_t top[3] = {}, side[3] = {}, under[3] = {}; uint8_t light = 0; bool on() const { return hi >= lo; } };
	constexpr int LAYERS = 4; // main islands, small ones, roots, crowns of the giant trees
	static thread_local std::vector<Cell> lay[LAYERS];
	bool any[LAYERS] = {};
	for (auto &l : lay) l.assign(size_t(M) * M, Cell());
	const bool small = step <= 16;
	const int level = step >= 64 ? 9 : step >= 32 ? 6 : step >= 16 ? 5 : (step >= 8 ? 3 : (step >= 4 ? 2 : 1)); // far land rises in coarser steps
	for (int z = 0; z < M; z++)
		for (int x = 0; x < M; x++) {
			const int i = x + z * M, wx = bx + (x - 1) * step + step / 2, wz = bz + (z - 1) * step + step / 2;
			if (wz < 0 || wz >= g.D) continue;
			const SkyCol whole = sky_at(g, wx, wz, false);
			SkySlab s[9];
			int n = 0;
			if (whole.isle()) s[n++] = { whole.bot, std::max(whole.top, whole.wet), whole.biome, SK_MAIN };
			if (small) for (int k = 0; k < whole.n; k++) if (whole.more[k].what != SK_BRIDGE) s[n++] = whole.more[k];
			const uint32_t q = hash2(imod(int(std::floor(wx / double(step * 2))), 1 << 20), int(std::floor(wz / double(step * 2))), 99); // trees stand as clumps of four cells
			const float shade = 0.96f + 0.02f * float(hash2(imod(int(std::floor(wx / double(step * 4))), 1 << 20), int(std::floor(wz / double(step * 2))), 98) % 5); // in patches, so that they join
			for (int k = 0; k < n; k++) {
				const int L = s[k].what == SK_MAIN ? 0 : (s[k].what == SK_MINI ? 1 : 2);
				Cell &c = lay[L][i];
				if (c.on() && c.hi - c.lo >= s[k].top - s[k].bot) continue;
				const BiomeDef &bd = g.biomes[s[k].biome];
				c.lo = s[k].bot; c.hi = s[k].top;
				if (L == 0) { if (c.lo <= CLOUD_HI) c.lo = CLOUD_LO; if (level > 1) c.hi = int16_t(c.hi / level * level + level / 2); }
				any[L] = true;
				if (s[k].what == SK_ROCK) { Generator::tint(c.top, REG[bd.rock], shade); memcpy(c.side, c.top, 3); memcpy(c.under, c.top, 3); continue; }
				if (L == 2) { Generator::tint(c.top, REG[g.sky_moss ? g.sky_moss : g.sky_root], shade); Generator::tint(c.side, REG[g.sky_root], shade); memcpy(c.under, c.side, 3); continue; }
				Generator::tint(c.top, REG[bd.top], shade);
				if (bd.strata.empty()) Generator::tint(c.side, REG[bd.rock], 0.95f); else g.far_layers(bd, c.lo, c.side);
				memcpy(c.under, c.side, 3);
				if (L == 0 && whole.top >= whole.tower && bd.tower) { Generator::tint(c.top, REG[bd.tower], shade); memcpy(c.side, c.top, 3); }
				else if (L == 0 && small) {
					const SkyCol &col = whole;
					if (col.wet > col.top) Generator::tint(c.top, REG[g.water], 1.0f);
					else if (col.paint) Generator::tint(c.top, REG[col.paint], shade);
					else if (bd.canopy > 0.01f && col.t > 0.04f && !col.clear && h01(mix32(q + 5)) < std::min(0.6f, bd.canopy * 2.2f)) { // ordinary trees: a taller cell in the colour of leaves
						for (const TreeDef &t : bd.trees) if (leafy(t.kind) && t.leaves) { Generator::tint(c.top, REG[t.leaves], shade); break; }
						c.hi = int16_t(c.hi + 5);
					}
				}
			}
			int bot, top;
			uint16_t leaves = 0;
			if (small && sky_crown(g, wx, wz, bot, top, leaves)) {
				Cell &c = lay[3][i];
				any[3] = true;
				const int coarse = level + 1; // crowns in steps, so that their cells join
				c.lo = int16_t(bot / coarse * coarse); c.hi = int16_t(std::max(top / coarse * coarse, c.lo + 1));
				Generator::tint(c.top, REG[leaves], shade); Generator::tint(c.side, REG[leaves], shade * 0.9f); Generator::tint(c.under, REG[leaves], 0.78f);
			}
		}
	ymin = 1e9f; ymax = -1e9f;
	const float S = float(step);
	float P[4][3];
	uint8_t A[4][4];
	auto col = [&](const uint8_t *rgb, int f) { for (int k = 0; k < 4; k++) { memcpy(A[k], rgb, 3); A[k][3] = uint8_t(f * 30); } };
	auto set = [&](int k, float a, float b, float e) { P[k][0] = a; P[k][1] = b; P[k][2] = e; };
	static const int F[4] = { 0, 1, 4, 5 };
	const int N4[4] = { 1, -1, M, -M };
	auto wall = [&](int f, float x0, float x1, float z0, float z1, float a, float b) {
		switch (f) {
			case 0: set(0, x1, a, z0); set(1, x1, b, z0); set(2, x1, b, z1); set(3, x1, a, z1); break;
			case 1: set(0, x0, a, z1); set(1, x0, b, z1); set(2, x0, b, z0); set(3, x0, a, z0); break;
			case 4: set(0, x0, a, z1); set(1, x1, a, z1); set(2, x1, b, z1); set(3, x0, b, z1); break;
			default: set(0, x1, a, z0); set(1, x0, a, z0); set(2, x0, b, z0); set(3, x1, b, z0);
		}
		out.quad(P, A, false);
	};
	static thread_local std::vector<uint8_t> done;
	for (int L = 0; L < LAYERS; L++) {
		if (!any[L]) continue;
		const std::vector<Cell> &v = lay[L];
		// level ground of one colour becomes one large quad, seen from above and from below
		for (int side = 0; side < 2; side++) {
			done.assign(size_t(M) * M, 0);
			auto same = [&](const Cell &a, const Cell &b) { return b.on() && (side ? a.lo == b.lo && !memcmp(a.under, b.under, 3) : a.hi == b.hi && !memcmp(a.top, b.top, 3)); };
			for (int z = 1; z <= cells; z++)
				for (int x = 1; x <= cells; x++) {
					const int i = x + z * M;
					const Cell &c = v[i];
					if (!c.on() || done[i]) continue;
					if (side && c.lo <= CLOUD_HI) continue; // the land itself ends inside the clouds
					int w = 1, d = 1;
					while (x + w <= cells && !done[i + w] && same(c, v[i + w])) w++;
					for (bool ok = true; ok && z + d <= cells;) {
						for (int k = 0; k < w && ok; k++) ok = !done[i + k + d * M] && same(c, v[i + k + d * M]);
						if (ok) d++;
					}
					for (int b = 0; b < d; b++) for (int a = 0; a < w; a++) done[i + a + b * M] = 1;
					const float X0 = (x - 1) * S, X1 = (x - 1 + w) * S, Z0 = (z - 1) * S, Z1 = (z - 1 + d) * S, lo = c.lo, hi = c.hi + 1.0f;
					ymin = std::min(ymin, lo); ymax = std::max(ymax, hi);
					if (side) { col(c.under, 3); set(0, X0, lo, Z0); set(1, X1, lo, Z0); set(2, X1, lo, Z1); set(3, X0, lo, Z1); }
					else { col(c.top, 2); set(0, X0, hi, Z0); set(1, X0, hi, Z1); set(2, X1, hi, Z1); set(3, X1, hi, Z0); }
					out.quad(P, A, false);
				}
		}
		// walls in a row of the same height as well
		struct Run { float a = 0, b = -1; const uint8_t *rgb = nullptr; int from = 0; };
		for (int k = 0; k < 4; k++) {
			const bool along_z = k < 2;
			for (int line = 1; line <= cells; line++) {
				Run run[2];
				auto flush = [&](Run &r, int to) {
					if (r.b <= r.a) return;
					col(r.rgb, F[k]);
					if (along_z) wall(F[k], (line - 1) * S, line * S, (r.from - 1) * S, to * S, r.a, r.b); else wall(F[k], (r.from - 1) * S, to * S, (line - 1) * S, line * S, r.a, r.b);
					r.b = r.a - 1;
				};
				for (int q = 1; q <= cells; q++) {
					const int i = along_z ? line + q * M : q + line * M;
					const Cell &c = v[i];
					Run want[2];
					if (c.on()) {
						const Cell &n = v[i + N4[k]];
						const float lo = c.lo, hi = c.hi + 1.0f;
						if (!n.on()) want[0] = { lo, hi, c.side, q };
						else {
							if (n.lo > c.lo && n.lo > CLOUD_HI) want[1] = { lo, std::min(hi, float(n.lo)), c.under, q };
							if (n.hi < c.hi) want[0] = { std::max(lo, n.hi + 1.0f), hi, hi - n.hi > S * 1.4f ? c.side : c.top, q };
						}
					}
					for (int e = 0; e < 2; e++) {
						if (L == 0 && !e && run[e].b > run[e].a && want[e].b > want[e].a && run[e].b == want[e].b && !memcmp(run[e].rgb, want[e].rgb, 3)) { run[e].a = std::min(run[e].a, want[e].a); continue; } // the lower end is inside the land
						if (run[e].b > run[e].a && want[e].b > want[e].a && run[e].a == want[e].a && run[e].b == want[e].b && !memcmp(run[e].rgb, want[e].rgb, 3)) continue;
						flush(run[e], q - 1);
						run[e] = want[e];
					}
				}
				flush(run[0], cells); flush(run[1], cells);
			}
		}
	}
	if (ymax < ymin) ymin = ymax = 0;
}
} // namespace globe
