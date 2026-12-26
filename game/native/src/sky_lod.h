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
	for (int z = 0; z < M; z++)
		for (int x = 0; x < M; x++) {
			const int i = x + z * M, wx = bx + (x - 1) * step + step / 2, wz = bz + (z - 1) * step + step / 2;
			if (wz < 0 || wz >= g.D) continue;
			SkySlab s[7];
			const int n = sky_slabs(g, wx, wz, s, small);
			const uint32_t q = hash2(imod(wx, g.W), wz, 99);
			const float shade = 0.95f + 0.10f * h01(q);
			for (int k = 0; k < n; k++) {
				const int L = s[k].what == SK_MAIN ? 0 : (s[k].what == SK_MINI ? 1 : 2);
				Cell &c = lay[L][i];
				if (c.on() && c.hi - c.lo >= s[k].top - s[k].bot) continue;
				const BiomeDef &bd = g.biomes[s[k].biome];
				c.lo = s[k].bot; c.hi = s[k].top;
				any[L] = true;
				if (L == 2) { Generator::tint(c.top, REG[g.sky_moss ? g.sky_moss : g.sky_root], shade); Generator::tint(c.side, REG[g.sky_root], shade); memcpy(c.under, c.side, 3); continue; }
				Generator::tint(c.top, REG[bd.top], shade);
				if (bd.strata.empty()) Generator::tint(c.side, REG[bd.rock], 0.95f); else g.far_layers(bd, c.lo, c.side);
				memcpy(c.under, c.side, 3);
				if (L == 0 && small) {
					const SkyCol col = sky_at(g, wx, wz, false);
					if (col.wet > col.top) Generator::tint(c.top, REG[g.water], 1.0f);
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
				c.lo = int16_t(bot); c.hi = int16_t(top);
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
	for (int L = 0; L < LAYERS; L++) {
		if (!any[L]) continue;
		const std::vector<Cell> &v = lay[L];
		for (int z = 1; z <= cells; z++)
			for (int x = 1; x <= cells; x++) {
				const int i = x + z * M;
				const Cell &c = v[i];
				if (!c.on()) continue;
				const float lo = float(c.lo), hi = c.hi + 1.0f, X0 = (x - 1) * S, X1 = x * S, Z0 = (z - 1) * S, Z1 = z * S;
				ymin = std::min(ymin, lo); ymax = std::max(ymax, hi);
				// cells in a row at the same height become one quad: islands are often level
				const Cell &w = v[i - 1];
				if (!(x > 1 && w.on() && w.hi == c.hi && !memcmp(w.top, c.top, 3))) {
					int e = 1;
					while (x + e <= cells && v[i + e].on() && v[i + e].hi == c.hi && !memcmp(v[i + e].top, c.top, 3)) e++;
					const float XE = (x - 1 + e) * S;
					col(c.top, 2);
					set(0, X0, hi, Z0); set(1, X0, hi, Z1); set(2, XE, hi, Z1); set(3, XE, hi, Z0);
					out.quad(P, A, false);
				}
				col(c.under, 3);
				set(0, X0, lo, Z0); set(1, X1, lo, Z0); set(2, X1, lo, Z1); set(3, X0, lo, Z1);
				out.quad(P, A, false);
				auto wall = [&](int f, float a, float b) {
					switch (f) {
						case 0: set(0, X1, a, Z0); set(1, X1, b, Z0); set(2, X1, b, Z1); set(3, X1, a, Z1); break;
						case 1: set(0, X0, a, Z1); set(1, X0, b, Z1); set(2, X0, b, Z0); set(3, X0, a, Z0); break;
						case 4: set(0, X0, a, Z1); set(1, X1, a, Z1); set(2, X1, b, Z1); set(3, X0, b, Z1); break;
						default: set(0, X1, a, Z0); set(1, X0, a, Z0); set(2, X0, b, Z0); set(3, X1, b, Z0);
					}
					out.quad(P, A, false);
				};
				for (int k = 0; k < 4; k++) {
					const Cell &n = v[i + N4[k]];
					if (!n.on()) { col(c.side, F[k]); wall(F[k], lo, hi); continue; }
					if (n.lo > c.lo) { col(c.under, F[k]); wall(F[k], lo, std::min(hi, float(n.lo))); }
					if (n.hi < c.hi) { col(hi - n.hi > S * 1.4f ? c.side : c.top, F[k]); wall(F[k], std::max(lo, n.hi + 1.0f), hi); }
				}
			}
	}
	if (ymax < ymin) ymin = ymax = 0;
}
} // namespace globe
