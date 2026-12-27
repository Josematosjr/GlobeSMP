// Distant terrain: one height and one colour per cell, straight from the generator.
#pragma once
#include "mesher.h"
#include "sky_lod.h"
#include "rocks.h"

namespace globe {
inline void mesh_lod(const Generator &g, int tx, int tz, int step, Geo &out, float &ymin, float &ymax, int cells = LN) {
	if (g.kind == BELT) return mesh_rocks(g, tx, tz, step, out, ymin, ymax);
	int bx = tx * LN * step, bz = tz * LN * step;
	step *= LN / cells; // fewer cells on the same ground, for planets seen from high up
	if (g.kind == SKY) return mesh_sky_lod(g, bx, bz, step, cells, out, ymin, ymax);
	const int M = cells + 2;
	struct Slab { int16_t lo = 0, hi = -1; uint8_t biome = 0; bool arch = false; }; // floating islands and arches, one layer
	std::vector<float> h(M * M);
	std::vector<uint8_t> c(M * M * 3), cliff(M * M * 3), lit(M * M);
	std::vector<Slab> slabs;
	std::vector<Over> overs;
	if (step <= 16) g.gather(bx - step, bz - step, bx + (cells + 1) * step, bz + (cells + 1) * step, overs);
	for (const Over &o : overs) if (o.kind != O_DOME) { slabs.resize(M * M); break; }
	for (int z = 0; z < M; z++)
		for (int x = 0; x < M; x++) {
			int i = x + z * M, wx = bx + (x - 1) * step + step / 2, wz = bz + (z - 1) * step + step / 2;
			lit[i] = uint8_t(g.far_sample(wx, wz, step, h[i], &c[i * 3], &cliff[i * 3]));
			for (const Over &o : overs) {
				int bot, top;
				if (!g.over_at(o, wx, wz, int(h[i]), bot, top)) continue;
				if (o.kind == O_DOME) {
					if (top > h[i]) { h[i] = float(top); const BlockDef &d = REG[g.biomes[o.biome].dome]; Generator::tint(&c[i * 3], d, 1.0f); Generator::tint(&cliff[i * 3], d, 0.95f); }
				} else if (top - bot >= slabs[i].hi - slabs[i].lo) slabs[i] = { int16_t(bot), int16_t(top), uint8_t(o.biome), o.kind == O_ARCH };
			}
		}
	ymin = 1e9f; ymax = -1e9f;
	const float S = float(step), sink = 0.45f;
	float X0, X1, Z0, Z1, P[4][3];
	uint8_t A[4][4];
	auto col = [&](const uint8_t *rgb, int f, int light = 0) { for (int k = 0; k < 4; k++) { memcpy(A[k], rgb, 3); A[k][3] = uint8_t(f * 30 + light); } }; // light 0 to 15, 16: water
	auto set = [&](int k, float a, float b, float e) { P[k][0] = a; P[k][1] = b; P[k][2] = e; };
	auto wall = [&](int f, float lo, float y) {
		switch (f) {
			case 0: set(0, X1, lo, Z0); set(1, X1, y, Z0); set(2, X1, y, Z1); set(3, X1, lo, Z1); break;
			case 1: set(0, X0, lo, Z1); set(1, X0, y, Z1); set(2, X0, y, Z0); set(3, X0, lo, Z0); break;
			case 4: set(0, X0, lo, Z1); set(1, X1, lo, Z1); set(2, X1, y, Z1); set(3, X0, y, Z1); break;
			default: set(0, X1, lo, Z0); set(1, X0, lo, Z0); set(2, X0, y, Z0); set(3, X1, y, Z0);
		}
		out.quad(P, A, false);
	};
	// Level water joins into larger quads, coloured at their corners. Not from high up, where the shapes of shallows show.
	std::vector<uint8_t> joined;
	const int JOIN = 4;
	if (step <= 16 && cells % JOIN == 0) {
		joined.assign(M * M, 0);
		for (int z = 1; z <= cells; z += JOIN)
			for (int x = 1; x <= cells; x += JOIN) {
				const int i = x + z * M;
				bool ok = true;
				for (int b = 0; b < JOIN && ok; b++) for (int a = 0; a < JOIN && ok; a++) ok = lit[i + a + b * M] == 16 && h[i + a + b * M] == h[i];
				if (!ok) continue;
				for (int b = 0; b < JOIN; b++) for (int a = 0; a < JOIN; a++) joined[i + a + b * M] = 1;
				const float lap = 0.05f * S, y = h[i] + sink, e = JOIN - 1;
				const float x0 = (x - 1) * S - (x == 1 ? lap : 0), x1 = (x + e) * S + (x + JOIN > cells ? lap : 0), z0 = (z - 1) * S - (z == 1 ? lap : 0), z1 = (z + e) * S + (z + JOIN > cells ? lap : 0);
				const int at[4] = { i, i + 3 * M, i + 3 + 3 * M, i + 3 };
				for (int k = 0; k < 4; k++) { memcpy(A[k], &c[at[k] * 3], 3); A[k][3] = 2 * 30 + 16; }
				set(0, x0, y, z0); set(1, x0, y, z1); set(2, x1, y, z1); set(3, x1, y, z0);
				out.quad(P, A, false);
			}
	}
	static const int F[4] = { 0, 1, 4, 5 };
	const int N4[4] = { 1, -1, M, -M };
	for (int z = 1; z <= cells; z++)
		for (int x = 1; x <= cells; x++) {
			int i = x + z * M;
			float y = h[i] + sink;
			X0 = (x - 1) * S; X1 = x * S; Z0 = (z - 1) * S; Z1 = z * S;
			if (!slabs.empty() && slabs[i].hi >= slabs[i].lo) {
				const Slab &s = slabs[i];
				const BiomeDef &bd = g.biomes[s.biome];
				float lo = float(s.lo), hi = s.hi + 1.0f;
				uint8_t rgb[3];
				Generator::tint(rgb, REG[s.arch ? bd.rock : bd.top], 1.0f); col(rgb, 2, REG[s.arch ? bd.rock : bd.top].light);
				set(0, X0, hi, Z0); set(1, X0, hi, Z1); set(2, X1, hi, Z1); set(3, X1, hi, Z0);
				out.quad(P, A, false);
				Generator::tint(rgb, REG[bd.rock], 0.92f); col(rgb, 3);
				set(0, X0, lo, Z0); set(1, X1, lo, Z0); set(2, X1, lo, Z1); set(3, X0, lo, Z1);
				out.quad(P, A, false);
				for (int k = 0; k < 4; k++) {
					const Slab &n = slabs[i + N4[k]];
					col(rgb, F[k]);
					if (n.hi < n.lo) { wall(F[k], lo, hi); continue; }
					if (n.lo > s.lo) wall(F[k], lo, std::min(hi, float(n.lo)));
					if (n.hi < s.hi) wall(F[k], std::max(lo, n.hi + 1.0f), hi);
				}
				ymax = std::max(ymax, hi);
			}
			// tiles overlap a little, so no gaps show between them when the planet curves
			const float lap = 0.05f * S;
			const bool edge[4] = { x == cells, x == 1, z == cells, z == 1 };
			if (edge[1]) X0 -= lap;
			if (edge[0]) X1 += lap;
			if (edge[3]) Z0 -= lap;
			if (edge[2]) Z1 += lap;
			ymin = std::min(ymin, y); ymax = std::max(ymax, y);
			col(&c[i * 3], 2, lit[i]);
			set(0, X0, y, Z0); set(1, X0, y, Z1); set(2, X1, y, Z1); set(3, X1, y, Z0);
			if (joined.empty() || !joined[i]) out.quad(P, A, false);
			for (int k = 0; k < 4; k++) {
				float lo = h[i + N4[k]] + sink;
				if (lo < y) { col(y - lo > S * 1.2f ? &cliff[i * 3] : &c[i * 3], F[k]); wall(F[k], lo, y); }
				if (edge[k]) { // skirts take the light of the ground, so seams stay unseen
					lo = std::min(lo, y);
					col(&c[i * 3], 2);
					wall(F[k], lo - S * 1.5f - 3.0f, lo);
				}
			}
		}
	for (auto &q : g.builders) q->mesh_far(g, bx, bz, cells * step, step, out, ymax);
}
} // namespace globe
