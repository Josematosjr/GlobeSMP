// Distant terrain: one height and one colour per cell, straight from the generator.
#pragma once
#include "mesher.h"

namespace globe {

constexpr int LN = 32; // cells per distant tile side
inline void mesh_lod(const Generator &g, int tx, int tz, int step, Geo &out, float &ymin, float &ymax) {
	const int M = LN + 2;
	std::vector<float> h(M * M);
	std::vector<uint8_t> c(M * M * 3);
	int bx = tx * LN * step, bz = tz * LN * step;
	for (int z = 0; z < M; z++)
		for (int x = 0; x < M; x++) g.far_sample(bx + (x - 1) * step + step / 2, bz + (z - 1) * step + step / 2, step, h[x + z * M], &c[(x + z * M) * 3]);
	ymin = 1e9f; ymax = -1e9f;
	const float S = float(step), sink = 0.45f;
	for (int z = 1; z <= LN; z++)
		for (int x = 1; x <= LN; x++) {
			int i = x + z * M;
			float y = h[i] + sink, X0 = (x - 1) * S, X1 = x * S, Z0 = (z - 1) * S, Z1 = z * S;
			// tiles overlap a little, so no gaps show between them when the planet curves
			const float lap = 0.05f * S;
			if (x == 1) X0 -= lap;
			if (x == LN) X1 += lap;
			if (z == 1) Z0 -= lap;
			if (z == LN) Z1 += lap;
			ymin = std::min(ymin, y); ymax = std::max(ymax, y);
			uint8_t A[4][4];
			auto col = [&](int f) { for (int k = 0; k < 4; k++) { memcpy(A[k], &c[i * 3], 3); A[k][3] = uint8_t(f * 30); } };
			float P[4][3];
			auto set = [&](int k, float a, float b, float e) { P[k][0] = a; P[k][1] = b; P[k][2] = e; };
			col(2);
			set(0, X0, y, Z0); set(1, X0, y, Z1); set(2, X1, y, Z1); set(3, X1, y, Z0);
			out.quad(P, A, false);
			auto side = [&](int f, int j, bool edge) {
				float lo = h[j] + sink;
				if (edge) lo = std::min(lo, y) - S * 1.5f - 3.0f;
				if (lo >= y) return;
				col(edge ? 2 : f); // skirts take the light of the ground, so seams stay unseen
				switch (f) {
					case 0: set(0, X1, lo, Z0); set(1, X1, y, Z0); set(2, X1, y, Z1); set(3, X1, lo, Z1); break;
					case 1: set(0, X0, lo, Z1); set(1, X0, y, Z1); set(2, X0, y, Z0); set(3, X0, lo, Z0); break;
					case 4: set(0, X0, lo, Z1); set(1, X1, lo, Z1); set(2, X1, y, Z1); set(3, X0, y, Z1); break;
					default: set(0, X1, lo, Z0); set(1, X0, lo, Z0); set(2, X0, y, Z0); set(3, X1, y, Z0);
				}
				out.quad(P, A, false);
			};
			side(0, i + 1, x == LN); side(1, i - 1, x == 1);
			side(4, i + M, z == LN); side(5, i - M, z == 1);
		}
}
} // namespace globe
