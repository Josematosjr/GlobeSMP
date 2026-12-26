// The block layout of the station, built by tools/station/build.py and read from data/station.map.
#pragma once
#include "voxel.h"

namespace globe {

// The layout is a table of column starts (cz * width + cx), then for each column runs of
// { length low, length high, block number }, x first, then z, then y, the same order as sidx.
inline void station_column(const Generator &g, int cx, int cz, uint16_t *out) {
	const int n = g.W / CS;
	const size_t table = size_t(n * n + 1) * 4;
	if (cx < 0 || cz < 0 || cx >= n || cz >= n || g.layout.size() < table) return;
	auto start = [&](int i) { uint32_t v; memcpy(&v, &g.layout[size_t(i) * 4], 4); return table + v; };
	const size_t cells = size_t(CS) * CS * WH;
	const size_t end = std::min(start(cz * n + cx + 1), g.layout.size());
	size_t at = 0;
	for (size_t i = start(cz * n + cx); i + 3 <= end && at < cells; i += 3) {
		size_t run = std::min(size_t(g.layout[i] | g.layout[i + 1] << 8), cells - at);
		uint8_t k = g.layout[i + 2];
		std::fill(out + at, out + at + run, k < g.layout_ids.size() ? g.layout_ids[k] : uint16_t(0));
		at += run;
	}
}

} // namespace globe
