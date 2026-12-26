// Who is told about whom, for the server: every player against every other and against the animals, 15 times a second.
#include "world.h"
#include <cmath>
#include <cstring>

using namespace godot;
namespace globe {

static double around(double d, double width) { // the short way round a world
	return width > 0 ? d - width * std::floor(d / width + 0.5) : d;
}

static PackedByteArray join(const uint8_t *text, const std::vector<std::pair<int, int>> &parts, int size) {
	PackedByteArray out;
	out.resize(size);
	uint8_t *to = out.ptrw();
	for (auto &p : parts) {
		memcpy(to, text + p.first, p.second - p.first);
		to += p.second - p.first;
	}
	return out;
}

// who: six numbers for each player, see server.gd states(). ends: where the text of each player ends. One answer for each player.
Array GlobeWorld::share_out(const PackedFloat64Array &who, const PackedByteArray &text, const PackedInt32Array &ends, int turn) {
	Array out;
	const int n = int(who.size() / 6);
	if (ends.size() != n || (n && ends[n - 1] > text.size())) return out;
	const double *w = who.ptr();
	const int *end = ends.ptr();
	std::vector<std::pair<int, int>> parts;
	for (int i = 0; i < n; i++) {
		const double *p = w + i * 6;
		parts.clear();
		int size = 0;
		for (int j = 0; j < n; j++) {
			const double *e = w + j * 6;
			if (j == i || ((int(e[5]) & 2) && !(int(p[5]) & 2))) continue;
			if (e[1] == p[1] && p[1] >= 0) {
				const double d = std::max(std::fabs(around(e[2] - p[2], p[4])), std::fabs(e[3] - p[3]));
				if (d > 4000 && turn % 15) continue; // hardly a dot: once a second is enough
				if (d > 200 && !(int(e[5]) & 1) && (turn + int64_t(e[0])) % 3) continue; // far away and on foot
			} else if (e[1] != p[1] && e[1] >= 0 && p[1] >= 0 && turn % 15) continue;
			const int from = j ? end[j - 1] : 0;
			parts.push_back({ from, end[j] });
			size += end[j] - from;
		}
		out.push_back(join(text.ptr(), parts, size));
	}
	return out;
}

// eyes: x and z of each player. at: x and z of each animal, whose text is always `size` bytes long.
Array GlobeWorld::share_near(const PackedFloat64Array &eyes, const PackedFloat64Array &at, const PackedByteArray &text, int size, double width, double r) {
	Array out;
	const int n = int(at.size() / 2);
	if (size <= 0 || int64_t(n) * size > text.size()) return out;
	std::vector<std::pair<int, int>> parts;
	for (int i = 0; i + 1 < int(eyes.size()); i += 2) {
		parts.clear();
		for (int j = 0; j < n; j++) {
			if (std::fabs(at[j * 2 + 1] - eyes[i + 1]) >= r || std::fabs(around(at[j * 2] - eyes[i], width)) >= r) continue;
			parts.push_back({ j * size, (j + 1) * size });
		}
		out.push_back(join(text.ptr(), parts, int(parts.size()) * size));
	}
	return out;
}
} // namespace globe
