// Core voxel data: block registry, sections, columns, deterministic world generation.
// Nothing in this file touches Godot, so all of it is safe on worker threads.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

namespace globe {

constexpr int CS = 32; // column width
constexpr int SECS = 8; // sections per column
constexpr int WH = CS * SECS; // world height, 256
constexpr int SEA = 96;

enum Shape : uint8_t { SHAPE_AIR, SHAPE_CUBE, SHAPE_CROSS, SHAPE_LIQUID, SHAPE_FLAT, SHAPE_MODEL, SHAPE_BUSH, SHAPE_CROP }; // flat: a picture lying on the ground; model: see models.h; bush: a leafy box with twigs; crop: rows of plants

// Part of a model block, in blocks from the corner of its cell. need and not_: which neighbours must or must not be
// joined to it, one bit per face (0 +x, 1 -x, 2 +y, 3 -y, 4 +z, 5 -z), as the block stands in the world.
struct Box { float lo[3], hi[3]; uint8_t need = 0, not_ = 0; bool solid = true; };

struct BlockDef {
	uint8_t shape = SHAPE_AIR;
	bool solid = false;
	bool opaque = false; // hides neighbour faces and stops light
	bool window = false; // glass and painted windows
	bool sky_block = false; // casts sky shadow (opaque blocks and leaves)
	bool cover = false; // rain does not fall past it: a slab, a stair or glass as much as a full block
	bool shut = false; // fills one side of its cell, so it closes a room
	bool made = false; // nobody finds it in the wild: planks, bricks, furniture
	bool falls = false;
	bool wet = false; // plants that stand in water: the water goes on around them
	uint8_t wood = 0; // 1 a tree's trunk, 2 its leaves
	uint8_t light = 0;
	uint8_t level = 0; // liquids: 0 source, 1..7 flowing
	uint16_t top = 0, side = 0, bottom = 0; // texture layers
	uint16_t edge = 0; // turf: the sides of low steps, so that a gentle hill stays green
	bool ground = false; // natural ground, whose pictures reach into each other where two kinds meet
	uint8_t r = 255, g = 0, b = 255; // average colour seen from above
	// only for models
	bool dim = false; // light does not go through, though neighbours keep their faces
	bool pass = false; // people can open it, so it never locks anyone in
	bool step = false; // low enough parts are walked up without a jump
	bool cut = false; // drawn as its boxes, in the pictures of a full block
	bool thin = false; // a rug: something else may stand on it
	bool clear = false; // and that block has see-through parts
	bool join_solid = false, join_turn = false; // also joins full blocks; only joins the same way round
	bool look = false; // its front turns to an open side, whichever way it was put down
	bool weak = false; // a torch: water and sand sweep it away
	uint8_t turn = 0; // quarter turns, counter-clockwise from above
	uint16_t join = 0; // blocks with the same number connect
	uint16_t model = 0;
	uint32_t tint[2] = { 0xFFFFFF, 0xFFFFFF };
	std::vector<Box> boxes;
	bool full() const { return shape == SHAPE_CUBE || (shape == SHAPE_MODEL && !weak); } // keeps water and falling sand out
};

struct ModelDef; // models.h
struct Registry {
	std::vector<BlockDef> d;
	std::vector<std::shared_ptr<const ModelDef>> models;
	uint16_t water[8] = { 0 };
	std::vector<uint16_t> to_save, from_save;
	const BlockDef &operator[](uint16_t i) const { return d[i < d.size() ? i : 0]; }
};
extern Registry REG;
inline bool plantlike(const BlockDef &b) { return b.shape == SHAPE_CROSS || b.shape == SHAPE_FLAT || b.shape == SHAPE_BUSH || b.shape == SHAPE_CROP; }
inline bool watery(const BlockDef &b) { return b.shape == SHAPE_LIQUID || b.wet; }

// ---------------------------------------------------------------- storage
// Immutable once published. Edits clone, so worker threads can read without locks.
struct Section {
	uint16_t uniform = 0;
	std::vector<uint16_t> pal;
	std::vector<uint8_t> idx; // palette numbers, empty when uniform or wide
	bool half = false; // 16 kinds or fewer: two numbers per byte
	std::vector<uint16_t> wide;
	bool is_uniform() const { return idx.empty() && wide.empty(); }
	int index(int i) const { return half ? idx[i >> 1] >> ((i & 1) * 4) & 15 : idx[i]; }
	uint16_t get(int i) const {
		if (!idx.empty()) return pal[index(i)];
		if (!wide.empty()) return wide[i];
		return uniform;
	}
	// n blocks along x
	void row(int i, int n, uint16_t *dst) const {
		if (!idx.empty()) {
			const uint16_t *p = pal.data();
			const uint8_t *d = idx.data();
			if (half) for (int k = 0; k < n; k++) dst[k] = p[d[(i + k) >> 1] >> (((i + k) & 1) * 4) & 15];
			else for (int k = 0; k < n; k++) dst[k] = p[d[i + k]];
		} else if (!wide.empty()) memcpy(dst, &wide[i], n * 2);
		else std::fill(dst, dst + n, uniform);
	}
	static std::shared_ptr<const Section> pack(const uint16_t *src) {
		auto s = std::make_shared<Section>();
		constexpr int N = CS * CS * CS;
		int same = 1;
		while (same < N && src[same] == src[0]) same++;
		if (same == N) {
			s->uniform = src[0];
			return s;
		}
		s->pal.push_back(src[0]);
		thread_local std::vector<uint8_t> ix(N);
		uint16_t last = src[0];
		int last_i = 0;
		for (int i = 0; i < N; i++) {
			if (src[i] != last) {
				last = src[i];
				last_i = -1;
				for (size_t k = 0; k < s->pal.size(); k++)
					if (s->pal[k] == last) { last_i = int(k); break; }
				if (last_i < 0) {
					if (s->pal.size() == 256) {
						s->pal.clear();
						s->wide.assign(src, src + N);
						return s;
					}
					last_i = int(s->pal.size());
					s->pal.push_back(last);
				}
			}
			ix[i] = uint8_t(last_i);
		}
		s->pal.shrink_to_fit();
		s->half = s->pal.size() <= 16;
		if (s->half) {
			s->idx.resize(N / 2);
			for (int i = 0; i < N / 2; i++) s->idx[i] = uint8_t(ix[i * 2] | ix[i * 2 + 1] << 4);
		} else
			s->idx.assign(ix.begin(), ix.end());
		return s;
	}
	void unpack(uint16_t *dst) const { row(0, CS * CS * CS, dst); }
};
using SecPtr = std::shared_ptr<const Section>;

constexpr int GLOW_AT = 92; // the underside of a sea of clouds
inline int sidx(int x, int y, int z) { return x + z * CS + y * CS * CS; }

struct Column {
	SecPtr sec[SECS];
	uint8_t sky_top[CS * CS]; // highest block that shades the sky, 0 if none
	uint8_t liq_top[CS * CS]; // highest liquid, 0 if none
	// Only in worlds with a sea of clouds (sky.h), which glows upwards and downwards: how far open air goes straight up from it, and
	// after that how far straight down, and last the highest block under it that keeps rain out. Empty everywhere else.
	std::vector<uint8_t> glow;
	uint8_t cover_top[CS * CS]; // highest block that keeps rain out, 0 if none. Never below sky_top
	uint16_t get(int x, int y, int z) const {
		if (y < 0 || y >= WH) return 0;
		return sec[y >> 5]->get(sidx(x, y & 31, z));
	}
	void rescan(int x, int z) {
		int s = 0, l = 0, r = 0;
		for (int y = WH - 1; y > 0 && !s; y--) {
			const BlockDef &b = REG[get(x, y, z)];
			if (b.cover && !r) r = y;
			if (watery(b) && !l) l = y;
			if (b.sky_block) s = y;
		}
		sky_top[x + z * CS] = uint8_t(s);
		liq_top[x + z * CS] = uint8_t(l);
		cover_top[x + z * CS] = uint8_t(std::max(r, s));
		if (glow.empty()) return;
		int up = GLOW_AT, down = GLOW_AT;
		while (up < WH - 1 && !REG[get(x, up, z)].sky_block) up++;
		while (down > 1 && !REG[get(x, down - 1, z)].sky_block) down--;
		glow[x + z * CS] = uint8_t(up - 1);
		glow[x + z * CS + CS * CS] = uint8_t(down);
		int roof = GLOW_AT - 1;
		while (roof > 0 && !REG[get(x, roof, z)].cover) roof--;
		glow[x + z * CS + CS * CS * 2] = uint8_t(roof);
	}
	// The highest block that keeps rain out for somebody at this height: under the clouds the land above them does not count.
	int cover(int i, int y) const { return y < GLOW_AT && !glow.empty() ? glow[i + CS * CS * 2] : cover_top[i]; }
	// Which sections daylight reaches, one bit each.
	uint8_t lit() const {
		int lo = 255, up = 0, down = 255;
		for (uint8_t t : sky_top) lo = std::min(lo, int(t));
		if (!glow.empty()) for (int i = 0; i < CS * CS; i++) { up = std::max(up, int(glow[i])); down = std::min(down, int(glow[i + CS * CS])); }
		uint8_t o = 0;
		for (int s = 0; s < SECS; s++) if (lo < s * CS + CS - 1 || (s * CS <= up && s * CS + CS > down)) o |= uint8_t(1 << s);
		return o;
	}
	bool open(int x, int y, int z) const { // under the open sky, or facing the clouds
		const int i = x + z * CS;
		return y > sky_top[i] || (!glow.empty() && y <= glow[i] && y >= glow[i + CS * CS]);
	}
};
using ColPtr = std::shared_ptr<const Column>;

// ---------------------------------------------------------------- noise
inline uint32_t mix32(uint32_t h) {
	h ^= h >> 16; h *= 0x7feb352dU; h ^= h >> 15; h *= 0x846ca68bU; h ^= h >> 16;
	return h;
}
inline uint32_t hash2(int x, int z, uint32_t s) {
	return mix32(uint32_t(x) * 0x9E3779B1U ^ mix32(uint32_t(z) * 0x85EBCA77U ^ s));
}
inline uint32_t hash3(int x, int y, int z, uint32_t s) { return hash2(x, z, mix32(uint32_t(y) * 0xC2B2AE3DU ^ s)); }
inline float h01(uint32_t h) { return float(h >> 8) * (1.0f / 16777216.0f); }
inline int imod(int a, int m) { int r = a % m; return r < 0 ? r + m : r; }
inline float fade(float t) { return t * t * t * (t * (t * 6.0f - 15.0f) + 10.0f); }
inline float lerpf(float a, float b, float t) { return a + (b - a) * t; }
inline float clampf(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }
inline float smooth(float a, float b, float v) {
	float t = clampf((v - a) / (b - a), 0.0f, 1.0f);
	return t * t * (3.0f - 2.0f * t);
}

struct Rng {
	uint32_t s;
	uint32_t next() { s += 0x6D2B79F5U; return mix32(s); }
	int range(int n) { return n <= 0 ? 0 : int((uint64_t(next()) * uint32_t(n)) >> 32); }
	float f() { return h01(next()); }
};

} // namespace globe

#include "worldgen.h"
