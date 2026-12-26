// Kept land: the original ground of a column, stored in the save, so new terrain never moves land under buildings.
// Bytes: 1 (format), palette size u16, palette of block numbers u16 (in saves: the save numbers), then runs of (length varint, palette index varint),
// going up each of the 1024 block stacks in turn. Little endian. Never change format 1: saves contain it.
#pragma once
#include <cstdint>
#include <vector>

namespace kept {

constexpr int STACKS = 32 * 32, HEIGHT = 256, CELLS = STACKS * HEIGHT;

inline void varint(std::vector<uint8_t> &o, uint32_t v) {
	while (v >= 128) { o.push_back(uint8_t(v) | 128); v >>= 7; }
	o.push_back(uint8_t(v));
}

// get(x, y, z) returns the save number of a block.
template <class F>
std::vector<uint8_t> encode(F get) {
	std::vector<uint16_t> pal;
	std::vector<uint8_t> runs;
	int last = -1, len = 0, last_i = 0;
	auto flush = [&] { if (len) { varint(runs, uint32_t(len)); varint(runs, uint32_t(last_i)); } };
	for (int s = 0; s < STACKS; s++)
		for (int y = 0; y < HEIGHT; y++) {
			int v = get(s & 31, y, s >> 5);
			if (v == last) { len++; continue; }
			flush();
			last = v; len = 1; last_i = -1;
			for (size_t k = 0; k < pal.size(); k++) if (pal[k] == v) { last_i = int(k); break; }
			if (last_i < 0) { last_i = int(pal.size()); pal.push_back(uint16_t(v)); }
		}
	flush();
	std::vector<uint8_t> o = { 1, uint8_t(pal.size()), uint8_t(pal.size() >> 8) };
	for (uint16_t p : pal) { o.push_back(uint8_t(p)); o.push_back(uint8_t(p >> 8)); }
	o.insert(o.end(), runs.begin(), runs.end());
	return o;
}

// put(cell index, save number) is called once for each of the CELLS blocks. False if the bytes are damaged.
template <class F>
bool decode(const uint8_t *d, size_t n, F put) {
	if (n < 3 || d[0] != 1) return false;
	size_t np = d[1] | size_t(d[2]) << 8, i = 3 + np * 2;
	if (np == 0 || i > n) return false;
	auto num = [&](uint32_t &v) {
		v = 0;
		for (int sh = 0; sh < 28; sh += 7) {
			if (i >= n) return false;
			uint8_t b = d[i++];
			v |= uint32_t(b & 127) << sh;
			if (!(b & 128)) return true;
		}
		return false;
	};
	int at = 0;
	while (i < n) {
		uint32_t len, p;
		if (!num(len) || !num(p) || p >= np || len == 0 || len > uint32_t(CELLS - at)) return false;
		uint16_t id = uint16_t(d[3 + p * 2] | d[4 + p * 2] << 8);
		for (uint32_t k = 0; k < len; k++, at++) put((at >> 8) + ((at & 255) << 10), id);
	}
	return at == CELLS;
}

} // namespace kept
