// What the tutorial needs, in open ground around every crash site: boulders with ore, rocks, trees and food.
// The spots are chosen on ground that can be walked to from the pod, one after the other, so none covers another.
// Checked for every site with `-- --selftest starter`.
#pragma once
#include <array>
#include <mutex>
#include <unordered_map>
#include "voxel.h"

namespace globe {

struct StarterPlans {
	static constexpr int NEAR = 13, FAR = 46, N = 2 * FAR + 5, MID = N / 2;
	enum What { IRON, COPPER, COAL, ROCK, TREE, FOOD };
	struct Spot { int x, z, h; What what; uint32_t dice; }; // x, z from the crash site; h the ground there
	std::mutex m;
	std::unordered_map<uint64_t, std::shared_ptr<const std::vector<Spot>>> done;

	std::shared_ptr<const std::vector<Spot>> at(const Generator &g, int sx, int sz) {
		std::lock_guard<std::mutex> l(m);
		auto &p = done[uint64_t(uint32_t(sx)) << 32 | uint32_t(sz)];
		if (!p) p = std::make_shared<const std::vector<Spot>>(plan(g, sx, sz));
		return p;
	}
	static std::vector<Spot> plan(const Generator &g, int sx, int sz) {
		// height of dry, whole ground, or 0
		std::vector<int16_t> h(size_t(N) * N, 0);
		for (int z = 0; z < N; z++)
			for (int x = 0; x < N; x++) {
				const Surface s = g.surface(imod(sx + x - MID, g.W), std::min(g.D - 1, std::max(0, sz + z - MID)));
				if ((g.has_liquid && s.h < SEA + 1) || s.wet > int(s.h) || s.crack > 0.2f || s.volcano) continue;
				h[size_t(z) * N + x] = int16_t(s.h);
			}
		// walk out from the pod, one block up or down at a time
		std::vector<uint8_t> foot(h.size(), 0);
		std::vector<int> todo;
		for (int z = -4; z <= 4; z++) for (int x = -4; x <= 4; x++) { int i = (MID + z) * N + MID + x; if (h[i]) { foot[i] = 1; todo.push_back(i); } }
		while (!todo.empty()) {
			const int i = todo.back(), x = i % N, z = i / N;
			todo.pop_back();
			for (int k : { x > 0 ? i - 1 : i, x < N - 1 ? i + 1 : i, z > 0 ? i - N : i, z < N - 1 ? i + N : i })
				if (!foot[k] && h[k] && std::abs(h[k] - h[i]) <= 1) { foot[k] = 1; todo.push_back(k); }
		}
		static const What LIST[] = { IRON, ROCK, COAL, TREE, COPPER, IRON, TREE, ROCK, COAL, FOOD, TREE, IRON, COPPER, TREE, ROCK, FOOD, COAL, TREE, IRON, FOOD, COPPER, TREE, ROCK, FOOD, TREE, COAL, FOOD, FOOD };
		std::vector<Spot> out;
		Rng r{ hash2(sx, sz, g.seed ^ 2222) };
		for (What w : LIST) {
			const uint32_t dice = r.next();
			// good: level all around and well apart. If that finds nothing: any ground on foot, then any dry ground.
			for (int t = 0; t < 900; t++) {
				const int x = r.range(2 * FAR + 1) - FAR, z = r.range(2 * FAR + 1) - FAR, d2 = x * x + z * z, i = (MID + z) * N + MID + x;
				if (d2 < NEAR * NEAR || d2 > FAR * FAR || !h[i] || (t < 800 && !foot[i])) continue;
				const int apart = t < 500 ? 7 : 5;
				bool ok = true;
				for (const Spot &s : out) ok = ok && (s.x - x) * (s.x - x) + (s.z - z) * (s.z - z) >= apart * apart;
				if (t < 500) for (int a = -1; a <= 1; a++) for (int b = -1; b <= 1; b++) ok = ok && foot[i + a * N + b] && std::abs(h[i + a * N + b] - h[i]) <= 1;
				if (!ok) continue;
				out.push_back({ x, z, h[i], w, dice });
				break;
			}
		}
		return out;
	}
};

// Writes the parts that fall into one column. lx, lz: the crash site, seen from the column's corner.
inline void starter_ring(const Generator &g, std::vector<uint16_t> &b, int sx, int sz, int lx, int lz) {
	Generator::Brush w{ b };
	auto plan = g.starters->at(g, sx, sz);
	for (const StarterPlans::Spot &s : *plan) {
		const int x = lx + s.x, z = lz + s.z, h = s.h;
		if (x < -8 || z < -8 || x > CS + 8 || z > CS + 8) continue;
		const uint16_t rock = g.biomes[g.surface(imod(sx + s.x, g.W), sz + s.z).biome].quarry, under = g.biomes[g.surface(imod(sx + s.x, g.W), sz + s.z).biome].under;
		Rng r{ s.dice };
		if (s.what <= StarterPlans::ROCK) {
			const uint16_t ore = s.what == StarterPlans::IRON ? g.s_iron : (s.what == StarterPlans::COPPER ? g.s_copper : (s.what == StarterPlans::COAL ? g.s_coal : rock));
			auto set = [&](int dx, int y, int dz, uint16_t id) { if (uint16_t *c = w.cell(x + dx, y, z + dz)) *c = id; };
			for (int dz = -2; dz <= 2; dz++) // a patch of bare rock, sunk into the ground
				for (int dx = -2; dx <= 2; dx++)
					if (dx * dx + dz * dz <= 4) for (int y = h - 2; y <= h; y++) if (uint16_t *c = w.cell(x + dx, y, z + dz)) if (*c && REG[*c].solid) *c = rock;
			static const int SIDE[4][2] = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } };
			const int turn = r.range(4);
			for (int dz = -1; dz <= 1; dz++) for (int dx = -1; dx <= 1; dx++) for (int y = h + 1; y <= h + 3; y++) set(dx, y, dz, 0); // no trunk through it
			set(0, h + 1, 0, ore);
			for (int k = 0; k < 4; k++) set(SIDE[k][0], h + 1, SIDE[k][1], (k + turn) % 4 == 3 ? rock : ore);
			set(0, h + 2, 0, ore);
			set(SIDE[turn][0], h + 2, SIDE[turn][1], ore);
			set(SIDE[turn][0] + SIDE[(turn + 1) & 3][0], h + 1, SIDE[turn][1] + SIDE[(turn + 1) & 3][1], rock);
		} else {
			uint16_t *c = w.cell(x, h, z);
			if (c && !*c) *c = under;
			if (s.what == StarterPlans::TREE) {
				TreeDef t;
				t.kind = T_OAK; t.log = g.s_log; t.leaves = g.s_leaves;
				g.tree(w, x, h + 1, z, t, r);
			} else {
				if (uint16_t *a = w.cell(x, h + 1, z)) if (REG[*a].shape == SHAPE_CROSS) *a = 0;
				w.put(x, h + 1, z, g.s_food, false);
			}
		}
	}
}
} // namespace globe
